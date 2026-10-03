//
//  ConfigurationLifecycleFixtureTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Counterexamples for the lifecycle fixture's own accounting.
///
/// The fixture drives every storage-level lifecycle test, so a fixture that can corrupt its own
/// counts makes all of them unfalsifiable. These pin its failure modes directly.
@Suite("Configuration Lifecycle Fixture Tests", .tags(.storage))
struct ConfigurationLifecycleFixtureTests {
    @Test("A duplicate finish does not disturb another live watch")
    func duplicateFinishDoesNotDisturbSibling() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")

        // Two overlapping watches, as a replaced subscription leaves behind.
        let first = Task {
            try? await descriptor.binding.watch(
                ConfigReader(provider: InMemoryProvider(values: [:])),
                descriptor.key, false, descriptor.defaultValue, { _ in }
            )
        }
        let second = Task {
            try? await descriptor.binding.watch(
                ConfigReader(provider: InMemoryProvider(values: [:])),
                descriptor.key, false, descriptor.defaultValue, { _ in }
            )
        }
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(await fixture.liveWatchCount == 2)

        await fixture.finishWatch(atStartIndex: 0)
        #expect(await fixture.totalTerminatedCount == 1)
        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.liveWatchCount == 1)

        // The duplicate must move nothing at all.
        await fixture.finishWatch(atStartIndex: 0)
        #expect(await fixture.totalTerminatedCount == 1)
        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.liveWatchCount == 1)

        // Ending an obsolete watch must not disable the newer one.
        #expect(await fixture.captureCurrentYield() != nil)

        await fixture.finishWatch(atStartIndex: 1)
        #expect(await fixture.waitForTermination(targetCount: 2))
        #expect(await fixture.activeWatchersCount == 0)
        let balanced = await fixture.counts
        #expect(balanced.started == balanced.terminated)

        first.cancel()
        second.cancel()
    }

    @Test("A setup failure terminates its own watch exactly once")
    func setupFailureTerminatesOnce() async throws {
        let fixture = ConfigurationLifecycleFixture<String>(
            setupError: TestCustomError(message: "setup"))
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")

        _ = Task {
            try? await descriptor.binding.watch(
                ConfigReader(provider: InMemoryProvider(values: [:])),
                descriptor.key, false, descriptor.defaultValue, { _ in }
            )
        }

        #expect(await fixture.waitForStart(targetCount: 1))
        #expect(await fixture.waitForTermination(targetCount: 1))
        #expect(await fixture.activeWatchersCount == 0)

        // A second finish for that token cannot double-count it.
        await fixture.finishWatch(atStartIndex: 0)
        #expect(await fixture.totalTerminatedCount == 1)
        let balanced = await fixture.counts
        #expect(balanced.started == balanced.terminated)
    }

    @Test("Cancelling before registration still terminates exactly once")
    func cancellationBeforeRegistrationTerminatesOnce() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")

        let task = Task {
            try? await descriptor.binding.watch(
                ConfigReader(provider: InMemoryProvider(values: [:])),
                descriptor.key, false, descriptor.defaultValue, { _ in }
            )
        }
        task.cancel()

        #expect(await fixture.waitForStart(targetCount: 1))
        #expect(await fixture.waitForTermination(targetCount: 1))

        let counts = await fixture.counts
        #expect(counts.active == 0)
        #expect(counts.terminated == counts.started)

        await fixture.finishWatch(atStartIndex: 0)
        let afterDuplicate = await fixture.counts
        #expect(afterDuplicate.terminated == counts.terminated)
        #expect(afterDuplicate.active == 0)
    }

    @Test("Finishing an unknown watch changes nothing")
    func unknownFinishIsIgnored() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")

        let task = Task {
            try? await descriptor.binding.watch(
                ConfigReader(provider: InMemoryProvider(values: [:])),
                descriptor.key, false, descriptor.defaultValue, { _ in }
            )
        }
        #expect(await fixture.waitForStart(targetCount: 1))

        let before = await fixture.counts
        await fixture.finishWatch(atStartIndex: 9)
        let after = await fixture.counts

        #expect(after.active == before.active)
        #expect(after.terminated == before.terminated)

        await fixture.finishWatch(atStartIndex: 0)
        #expect(await fixture.waitForTermination(targetCount: 1))
        let final = await fixture.counts
        #expect(final.active == 0)
        #expect(final.started == final.terminated)

        task.cancel()
    }
}
