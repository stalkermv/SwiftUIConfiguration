//
//  MountedStrategyProbeView.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import SwiftUI

@testable import SwiftUIConfiguration

// A mounted view that renders a strategy-built key's non-Equatable fields plus its live phase.
//
// The value cannot be compared, so the view renders each field as text and reports the projection's
// phase and timestamp. That is deliberate: a probe requiring `Equatable` would force the very
// conformance the strategy surface exists to avoid, and would then be testing a weaker claim than
// the one slice B needs.

extension ConfigurationValues {
    @ConfigurationEntry
    var mountedRetryPolicy: ConfigurationKey<MountedRetryPolicy> = .init(
        "mounted.retryPolicy",
        default: MountedRetryPolicy(milliseconds: 250, attempts: 5),
        strategy: MountedRetryPolicyStrategy()
    )
}

/// A retry policy declared in the test target, so the mounted probe does not depend on the
/// private consumer package.
struct MountedRetryPolicy: Sendable {
    let milliseconds: Int
    let attempts: Int

    func backoff(beforeAttempt attempt: Int) -> Int {
        guard attempt > 1 else { return milliseconds }
        return milliseconds / attempt
    }
}

/// Parses a raw millisecond count into a ``MountedRetryPolicy``.
struct MountedRetryPolicyStrategy: ConfigurationParseStrategy {
    func parse(_ input: Int) throws -> MountedRetryPolicy {
        guard 1...60_000 ~= input else { throw MountedRetryPolicyError(input) }
        return MountedRetryPolicy(milliseconds: input, attempts: 5)
    }
}

struct MountedRetryPolicyError: Error {
    /// The rejected millisecond count.
    let milliseconds: Int

    init(_ milliseconds: Int) {
        self.milliseconds = milliseconds
    }
}

/// The body telemetry one probe view records per evaluation.
///
/// Deliberately a plain `@MainActor` class with no observable conformance: the view records from
/// `body`, and an observable write from inside a body would invalidate whatever was being
/// rendered, spinning the view. Nothing here participates in observation.
@MainActor
final class MountedStrategyBodyLog {
    /// One entry per body evaluation.
    struct Entry {
        let milliseconds: Int
        let attempts: Int
        let phase: ConfigurationPhase
        let lastUpdate: Date?
        let stateIdentifier: UUID
    }

    private(set) var entries: [Entry] = []
    private(set) var stateIdentifiers: [UUID] = []

    func record(
        milliseconds: Int,
        attempts: Int,
        phase: ConfigurationPhase,
        lastUpdate: Date?,
        stateIdentifier: UUID
    ) {
        entries.append(
            Entry(
                milliseconds: milliseconds,
                attempts: attempts,
                phase: phase,
                lastUpdate: lastUpdate,
                stateIdentifier: stateIdentifier
            )
        )
        stateIdentifiers.append(stateIdentifier)
    }

    /// The most recent render, or `nil` before the first one.
    var latest: Entry? { entries.last }

    /// Whether the `State`-owned identifier survived every recorded body.
    var stateIdentifierIsStable: Bool {
        Set(stateIdentifiers).count <= 1
    }

    /// Waits for the most recent render to satisfy `predicate`, with a bounded deadline.
    @discardableResult
    func waitForLatest(where predicate: (Entry) -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while !(latest.map(predicate) ?? false) {
            if ContinuousClock.now >= deadline { return latest.map(predicate) ?? false }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }
}

/// A probe that reads a strategy key through the public wrapper and reports its own body state.
struct MountedStrategyProbeView: View {
    @Configuration(\.mountedRetryPolicy) private var retryPolicy
    @Configuration(\.mountedRetryPolicy) private var projectedRetryPolicy
    @State private var stateIdentifier = UUID()

    let log: MountedStrategyBodyLog
    let generation: Int

    var body: some View {
        let _ = log.record(
            milliseconds: retryPolicy.milliseconds,
            attempts: retryPolicy.attempts,
            phase: $projectedRetryPolicy.phase,
            lastUpdate: $projectedRetryPolicy.lastUpdate,
            stateIdentifier: stateIdentifier
        )

        VStack(alignment: .leading) {
            Text("milliseconds: \(retryPolicy.milliseconds)")
            Text("attempts: \(retryPolicy.attempts)")
            Text("first backoff: \(retryPolicy.backoff(beforeAttempt: 1))")
            Text("generation: \(generation)")
        }
    }
}