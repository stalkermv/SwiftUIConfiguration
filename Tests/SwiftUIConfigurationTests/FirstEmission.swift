//
//  FirstEmission.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

/// The first emission a watch reported, kept separate from "no emission arrived".
///
/// The distinction matters: for an optional key an absent value is a successful `nil`
/// emission, not the absence of one. Collapsing both into a single optional would turn that
/// meaningful case into an indistinguishable `nil`.
struct FirstEmission<Value: Sendable>: Sendable {
    /// Whether the watch reported anything at all.
    let didEmit: Bool
    /// The reported value, meaningful only when `didEmit` is true.
    ///
    /// This is `Value?` and not `Value`: an optional watch legitimately emits `nil`, and
    /// storing that as a plain `Value` would make "emitted nil" indistinguishable from "never
    /// emitted", which is precisely the case these tests exist to tell apart.
    let value: Value?

    static func emitted(_ value: Value) -> FirstEmission {
        FirstEmission(didEmit: true, value: value)
    }

    /// Whether the watch reported exactly this value, comparing through the optional.
    static func emitted(_ value: Value?) -> FirstEmission where Value: Equatable {
        FirstEmission(didEmit: true, value: value)
    }

    static var none: FirstEmission {
        FirstEmission(didEmit: false, value: nil)
    }

    /// Whether the watch reported exactly this value.
    func isEmitting(_ expected: Value) -> Bool where Value: Equatable {
        guard didEmit, let value, value == expected else { return false }
        return true
    }
}

extension ConfigurationDescriptorTests {
    /// Runs a descriptor's own binding against a reader and reports its first emission.
    ///
    /// This drives the real upstream watch rather than inspecting a factory's metadata, so a
    /// binding wired to the wrong upstream method fails here.
    static func firstEmission<Value: Sendable & Equatable>(
        descriptor: ConfigurationKey<Value>,
        reader: ConfigReader
    ) async -> FirstEmission<Value> {
        // The yield callback reports emissions; it does not return them. Deliver the first
        // emission of any kind through an actor and wait for it, then cancel the watch.
        //
        // The first emission may legitimately be the declared default, a converted fallback, or
        // nil: upstream watches emit their fallback before any live value, so waiting for a
        // "successful" emission rather than the first one would simply hang.
        let collector = FirstEmissionCollector<Value>()
        let watch = Task {
            try await descriptor.binding.watch(
                reader,
                descriptor.key,
                descriptor.isSecret,
                descriptor.defaultValue
            ) { result in
                await collector.offer(result)
            }
        }

        // Let the watch task reach its first suspension before waiting, so the emission is
        // not missed by a collector that is registered too early.
        await Task.yield()

        let first = await collector.waitForFirst()
        watch.cancel()
        return first
    }

    static func firstEmission<Value: Sendable & Equatable>(
        _ descriptor: ConfigurationKey<Value>,
        in values: [String: ConfigValue]
    ) async -> FirstEmission<Value> {
        await firstEmission(
            descriptor: descriptor,
            reader: ConfigReader(provider: TestHelpers.createInMemoryProvider(values: values))
        )
    }
}

/// Captures the first emission a watch reports, then ignores further ones.
private actor FirstEmissionCollector<Value: Sendable> {
    private enum Outcome {
        case value(Value)
        case failure
    }

    private var first: Outcome?

    func offer(_ result: Result<Value, any Error>) {
        guard first == nil else { return }
        switch result {
        case .success(let value): first = .value(value)
        case .failure: first = .failure
        }
    }

    /// Waits for the first emission, with a bounded timeout so a watch that never emits fails
    /// the test instead of hanging the suite.
    ///
    /// The timeout is a deadline check rather than a competing task: a task group returns
    /// whichever child finished first, and a cancelled child finishes immediately, so a racing
    /// timeout task would always win.
    func waitForFirst() async -> FirstEmission<Value> {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while first == nil && ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        if case .value(let value) = first {
            return .emitted(value)
        }
        if case .failure = first {
            return .none
        }
        return .none
    }
}
