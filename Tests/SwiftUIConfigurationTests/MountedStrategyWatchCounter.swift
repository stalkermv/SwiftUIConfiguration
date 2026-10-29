//
//  MountedStrategyWatchCounter.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

/// A mounted-watch counter for a non-`Equatable` strategy value.
///
/// The existing `MountedWatchCounter` is deliberately String-only, and the strategy surface is
/// exactly the case that cannot be `String`: a `RetryPolicy` carries a `Duration` and an `Int` and
/// offers no meaningful equality. This counter is generic over `Value: Sendable` instead of
/// narrowing to `Equatable`, and it records what a mounted lifecycle test needs:
///
///   * how many watches started, and how many are still active;
///   * the yield callback of *each* watch, keyed by its own token, so a late callback from an
///     obsolete generation can be invoked deliberately and its rejection observed;
///   * the emissions each token produced, so a stale one is identifiable rather than guessed at.
///
/// It wraps the strategy binding's own watch — not a stand-in — so a binding that terminates
/// quietly on cancellation is observed as a termination here.
actor MountedStrategyWatchCounter<Value: Sendable> {
    /// One entry per started watch, registered before any suspension.
    private struct LiveWatch {
        var isFinished: Bool
    }

    private(set) var startCount = 0
    private(set) var terminationCount = 0
    private(set) var activeCount = 0

    private var live: [UUID: LiveWatch] = [:]
    private var tokenOrder: [UUID] = []

    /// The yield callback each started watch was given, kept so a test can drive one directly.
    private var callbacks: [UUID: ConfigurationYield<Value>] = [:]

    /// Every emission, in order, tagged with the watch that produced it.
    private(set) var emissions: [(token: UUID, value: Value)] = []

    /// Every failure, in order, tagged with the watch that produced it.
    private(set) var failures: [(token: UUID, error: any Error)] = []

    /// The counts, for a failure message that explains what actually happened.
    var counts: (started: Int, terminated: Int, active: Int) {
        (startCount, terminationCount, activeCount)
    }

    /// The tokens that started, in start order.
    var tokens: [UUID] { tokenOrder }

    /// Builds a descriptor whose watch is driven by this counter.
    ///
    /// The strategy binding is reused unchanged, so the counter observes the production path; it
    /// only takes over when the watch ends and which callback it was handed.
    func makeDescriptor(
        key: String = "mounted.strategy.key",
        defaultValue: Value,
        strategy: ConfigurationKey<Value>
    ) -> ConfigurationKey<Value> {
        let underlying = strategy.binding
        return ConfigurationKey(
            ConfigKey(key),
            default: defaultValue,
            binding: ConfigurationValueBinding { [self] reader, key, isSecret, fallback, yield in
                try await self.run(
                    underlying: underlying,
                    reader: reader,
                    key: key,
                    isSecret: isSecret,
                    fallback: fallback,
                    yield: yield
                )
            }
        )
    }

    /// Counts a watch, then awaits the underlying strategy binding until it ends.
    ///
    /// The previous version spawned a child `Task` and parked on a continuation that only a
    /// cancellation could resume, which meant a watch that ended *by itself* — a parser stop
    /// token, or a finite provider finishing its sequence — could never be recorded as finished.
    /// Every mounted test then appeared to pass only because it cancelled on the way out. This
    /// version awaits the binding directly: a natural return arrives, the bookkeeping runs in a
    /// `defer`, and nothing suspends waiting to be told what to do.
    ///
    /// Cancellation still works, because the runtime cancels this binding's task and that
    /// propagates into the awaited watch.
    private func run(
        underlying: ConfigurationValueBinding<Value>,
        reader: ConfigReader,
        key: ConfigKey,
        isSecret: Bool,
        fallback: Value,
        yield: @escaping ConfigurationYield<Value>
    ) async throws {
        let token = UUID()
        live[token] = LiveWatch(isFinished: false)
        tokenOrder.append(token)
        callbacks[token] = yield
        startCount += 1
        activeCount += 1

        // Owned here so a `defer` can finish exactly this watch. Deferring on the token rather
        // than on "the counter" means two concurrent watches cannot decrement each other.
        defer { finishWatch(token: token) }

        try await underlying.watch(reader, key, isSecret, fallback) { result in
            switch result {
            case .success(let value):
                await self.record(value: value, token: token)
            case .failure(let error):
                await self.record(failure: error, token: token)
            }
            await yield(result)
        }
    }

    /// Appends one successful emission, tagged with the watch that produced it.
    fileprivate func record(value: Value, token: UUID) {
        emissions.append((token, value))
    }

    /// Appends one failure, tagged with the watch that produced it.
    fileprivate func record(failure: any Error, token: UUID) {
        failures.append((token, failure))
    }

    /// Resumes one watch and records its termination exactly once for that watch.
    ///
    /// Keyed by token, so finishing an already-finished or unknown token cannot decrement the
    /// accounting of whatever watch happens to be active.
    private func finishWatch(token: UUID) {
        guard var watch = live[token], !watch.isFinished else { return }
        watch.isFinished = true
        live[token] = watch

        activeCount -= 1
        terminationCount += 1
    }

    /// Finishes the watch that started at `index`.
    func finishWatch(atStartIndex index: Int) {
        guard index >= 0, index < tokenOrder.count else { return }
        finishWatch(token: tokenOrder[index])
    }

    /// Publishes a value through one watch's own retained callback.
    ///
    /// This is how an obsolete generation is exercised: the callback belongs to a specific token,
    /// so invoking an old one after a replacement models exactly the late emission the generation
    /// check exists to reject.
    func emitThroughCallback(atStartIndex index: Int, _ result: Result<Value, any Error>) async {
        guard index >= 0, index < tokenOrder.count else { return }
        await callbacks[tokenOrder[index]]?(result)
    }

    /// Waits for the given number of started watches.
    @discardableResult
    func waitForStarts(_ target: Int) async -> Bool {
        await waitUntil { self.startCount >= target }
    }

    /// Waits for the given number of terminated watches.
    @discardableResult
    func waitForTerminations(_ target: Int) async -> Bool {
        await waitUntil { self.terminationCount >= target }
    }

    /// Waits for the given number of emissions.
    @discardableResult
    func waitForEmissions(_ target: Int) async -> Bool {
        await waitUntil { self.emissions.count >= target }
    }

    /// Waits, with a bounded deadline, for `condition` to hold.
    ///
    /// A deadline check rather than a competing task: a task group returns whichever child finished
    /// first, and a cancelled child finishes immediately, so a racing timeout task would always win.
    private func waitUntil(_ condition: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while !condition() {
            if ContinuousClock.now >= deadline { return condition() }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }
}