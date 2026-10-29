//
//  MountedStrategyReaderGenerationTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import SwiftUI
import Testing

@testable import SwiftUIConfiguration

/// Reader A → B → the *same* A, with one descriptor and one log.
///
/// Swapping the reader reference is what starts a new subscription generation, so this is the
/// shape the generation check exists for: A's watch is cancelled, B's replaces it, and when the
/// original A comes back it is a *new* subscription to a reader that has been away. The first A's
/// retained callback is then driven with a stale value, and the projection must not move.
///
/// One descriptor and one log throughout, so what the probe renders is the final generation's
/// state and nothing else. The assertions are structural — required-unwrap then compare, phase
/// matched case-by-case rather than by equality, and every arm checked rather than skipped with an
/// optional binding.
///
/// Serialized because these mount real windows.
@Suite(
    "Mounted Strategy Reader Generation Tests",
    .serialized,
    .tags(.integration)
)
@MainActor
struct MountedStrategyReaderGenerationTests {
    @Test("A → B → A: the final A is live, and the first A's late callback changes nothing")
    func readerRoundTrip() async throws {
        let log = MountedStrategyBodyLog()
        let counter = MountedStrategyWatchCounter<MountedRetryPolicy>()

        // Two distinct providers, so A and B really are different sources.
        let key = AbsoluteConfigKey(stringLiteral: "mounted.retryPolicy")
        let providerA = MutableInMemoryProvider(initialValues: [
            key: ConfigValue(.int(111), isSecret: false)
        ])
        let providerB = MutableInMemoryProvider(initialValues: [
            key: ConfigValue(.int(222), isSecret: false)
        ])
        let referenceA = ConfigurationReaderReference(ConfigReader(provider: providerA))
        let referenceB = ConfigurationReaderReference(ConfigReader(provider: providerB))

        // One descriptor for the whole sequence.
        let declared: ConfigurationKey<MountedRetryPolicy> = ConfigurationValues().mountedRetryPolicy
        let descriptor = await counter.makeDescriptor(
            key: "mounted.retryPolicy",
            defaultValue: declared.defaultValue,
            strategy: declared
        )

        let host = MountedConfigurationHost(
            rootView: MountedStrategyDescriptorProbe(log: log, descriptor: descriptor)
                .configurationReader(referenceA)
        )

        // Generation 1: reader A.
        await host.pumpLayout()
        #expect(await counter.waitForStarts(1))
        #expect(await log.waitForLatest { $0.milliseconds == 111 })
        let first = try #require(log.latest)
        let firstToken = try #require(await counter.tokens.first)

        // Generation 2: reader B.
        host.setRootView(
            MountedStrategyDescriptorProbe(log: log, descriptor: descriptor)
                .configurationReader(referenceB)
        )
        await host.pumpLayout()
        #expect(await counter.waitForStarts(2))
        #expect(await log.waitForLatest { $0.milliseconds == 222 })

        // Generation 3: reader A again.
        host.setRootView(
            MountedStrategyDescriptorProbe(log: log, descriptor: descriptor)
                .configurationReader(referenceA)
        )
        await host.pumpLayout()
        #expect(await counter.waitForStarts(3))

        // The final generation's live state, required rather than optionally read.
        let live = try #require(await log.waitForLatest { entry in
            entry.milliseconds == 111 && entry.phase.isLive
        } ? log.latest : nil)
        #expect(live.milliseconds == 111)
        #expect(live.attempts == 5)

        // Phase matched case by case: `ConfigurationPhase` is not `Equatable`, and comparing it
        // with `==` would not compile and would not mean anything if it did.
        switch live.phase {
        case .live:
            break
        default:
            Issue.record("expected a live phase, got \(live.phase)")
        }

        let liveUpdate = try #require(live.lastUpdate)
        let liveIdentifier = live.stateIdentifier

        // The first A's watch is gone: it terminated before generation 3 began.
        #expect(await counter.waitForTerminations(2))
        let beforeStale = await counter.counts
        #expect(beforeStale.active == 1)
        #expect(beforeStale.terminated == 2)

        // Drive generation 1's retained callback with a stale value.
        await counter.emitThroughCallback(
            atStartIndex: 0,
            .success(MountedRetryPolicy(milliseconds: 4_242, attempts: 99))
        )
        try await Task.sleep(for: .milliseconds(250))

        // Every field of the rendered state is exactly what it was. A nil comparison against the
        // stale value would prove nothing, so the stale values are named and each is excluded.
        let after = try #require(log.latest)
        #expect(after.milliseconds == 111)
        #expect(after.attempts == 5)
        #expect(after.milliseconds != 4_242)
        #expect(after.attempts != 99)
        #expect(after.stateIdentifier == liveIdentifier)
        #expect(after.lastUpdate == liveUpdate)

        switch after.phase {
        case .live:
            break
        default:
            Issue.record("a stale callback changed the phase, got \(after.phase)")
        }

        // The live generation is still the only one running.
        let counts = await counter.counts
        #expect(counts.active == 1)

        host.unmount()
        await host.pumpLayout()
        #expect(await counter.waitForTerminations(3))
        let finalCounts = await counter.counts
        #expect(finalCounts.active == 0)

        // Generation 1 is not the live one, so the sequence really was A, B, A.
        let tokens = await counter.tokens
        #expect(tokens.count == 3)
        #expect(tokens[0] == firstToken)
        #expect(tokens[0] != tokens[1])
        #expect(tokens[2] != tokens[0])
    }
}