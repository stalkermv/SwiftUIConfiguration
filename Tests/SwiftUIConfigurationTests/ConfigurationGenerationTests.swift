//
//  ConfigurationGenerationTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Tests for the per-subscription generation token.
///
/// A generation token is what distinguishes one started subscription from another. Contract
/// equality alone cannot do this: after A → B → A the contract is equal to the original, yet a
/// callback captured from the first subscription must still be rejected.
@Suite("Configuration Generation Tests", .tags(.storage))
@MainActor
struct ConfigurationGenerationTests {
    @Test("A callback captured from a replaced subscription cannot publish")
    func staleCallbackCannotPublish() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")
        let firstReference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:]))
        )
        let secondReference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:]))
        )

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(
            key: key,
            environment: ConfigurationEnvironment(reference: firstReference, context: [:])
        )
        #expect(await fixture.waitForStart(targetCount: 1))
        let staleYield = await fixture.captureCurrentYield()
        #expect(staleYield != nil)

        storage.reconcile(
            key: key,
            environment: ConfigurationEnvironment(reference: secondReference, context: [:])
        )
        #expect(await fixture.waitForStart(targetCount: 2))
        await fixture.emit(.success("current-value"))

        if let staleYield {
            await staleYield(.success("stale-value"))
        }

        #expect(storage.projection.value == "current-value")
    }

    @Test("A stale callback cannot publish a stale error or timestamp after A → B → A")
    func staleCallbackCannotPublishAfterRoundTrip() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let keyA = await fixture.makeDescriptor(defaultValue: "a-default", key: "test.a")
        let keyB = await fixture.makeDescriptor(defaultValue: "b-default", key: "test.b")

        let storage = ConfigurationStorage(defaultValue: keyA.defaultValue)

        // Subscription A.
        storage.reconcile(key: keyA, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))
        let staleYieldFromA = await fixture.captureCurrentYield()

        // Subscription B replaces A.
        storage.reconcile(key: keyB, environment: await fixture.environment())
        #expect(await fixture.waitForTermination(targetCount: 1))
        #expect(await fixture.waitForStart(targetCount: 2))
        // Back to A: the contract is equal to the original, so a purely semantic identity
        // check would wrongly accept A's old callback here.
        storage.reconcile(key: keyA, environment: await fixture.environment())
        #expect(await fixture.waitForTermination(targetCount: 2))
        #expect(await fixture.waitForStart(targetCount: 3))
        await fixture.emit(.success("current-a-value"))
        let currentReceipt = try #require(storage.projection.lastUpdate)

        // The original subscription's callback fires much later, from an uncancelled task.
        let stale = try #require(staleYieldFromA)
        await Task.detached {
            await stale(.success("stale-a-value"))
        }.value

        #expect(storage.projection.value == "current-a-value")
        #expect(storage.projection.lastUpdate == currentReceipt)
        if case .live = storage.projection.phase {
        } else {
            Issue.record("A stale emission must not change the phase")
        }

        // A stale error is rejected on the same grounds.
        await Task.detached {
            await stale(.failure(TestCustomError(message: "stale failure")))
        }.value

        #expect(storage.projection.error == nil)
        #expect(storage.projection.value == "current-a-value")
        #expect(storage.projection.lastUpdate == currentReceipt)
    }

    @Test("Every started subscription receives a distinct generation")
    func generationsAreDistinct() {
        let key = TestKeys.stringKey
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:]))
        )
        let otherReference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:]))
        )

        let first = ConfigurationSubscription(
            key: key,
            reference: reference,
            context: [:],
            generation: 1
        )
        let second = ConfigurationSubscription(
            key: key,
            reference: otherReference,
            context: [:],
            generation: 2
        )

        #expect(first.generation != second.generation)
        // The contracts differ, so the storage must start a fresh subscription.
        #expect(!first.matches(key: key, reference: otherReference, context: [:]))
    }

    @Test("An outer watch failure is published under the same generation guard")
    func outerFailureIsPublishedAndGuarded() async {
        let expectedError = TestCustomError(message: "Setup failed")
        let fixture = ConfigurationLifecycleFixture<String>(setupError: expectedError)
        let key = await fixture.makeDescriptor(defaultValue: "fallback")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: await fixture.environment())

        #expect(await fixture.waitForTermination())
        // Termination is not publication: the storage publishes only once its own task has
        // caught the throw and crossed to the main actor. Waiting for the failed phase is the
        // deterministic signal; a fixed sleep would be a guess about scheduling.
        #expect(await Self.waitForFailedPhase(storage))

        #expect(storage.projection.value == "fallback")
        #expect(storage.projection.error as? TestCustomError == expectedError)
        #expect(storage.projection.lastUpdate == nil)
    }

    @Test("Storage teardown cancels the watch and does not self-retain")
    func storageTeardownCancelsWatch() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")
        let environment = await fixture.environment()

        do {
            let storage: ConfigurationStorage<String>? = ConfigurationStorage(
                defaultValue: key.defaultValue
            )
            storage?.reconcile(key: key, environment: environment)
            #expect(await fixture.waitForStart(targetCount: 1))
            #expect(await fixture.activeWatchersCount == 1)
            _ = storage
        }

        #expect(await fixture.waitForTermination(targetCount: 1))
        #expect(await fixture.activeWatchersCount == 0)
        #expect(await fixture.totalTerminatedCount == 1)
    }

    @Test("A stale callback fired from outside the owning task cannot publish after A → B → A")
    func externallyFiredStaleCallbackCannotPublish() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let keyA = await fixture.makeDescriptor(defaultValue: "a-default", key: "test.a")
        let keyB = await fixture.makeDescriptor(defaultValue: "b-default", key: "test.b")

        let storage = ConfigurationStorage(defaultValue: keyA.defaultValue)

        storage.reconcile(key: keyA, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        // Keep the first subscription's callback after that subscription is replaced. A real
        // provider holds one, and can fire it from a detached task that nothing cancelled.
        let staleFromA = await fixture.retainedYield(atStartIndex: 0)
        #expect(staleFromA != nil)

        storage.reconcile(key: keyB, environment: await fixture.secondEnvironment())
        #expect(await fixture.waitForStart(targetCount: 2))

        // Back to A. The contract now equals the original, so only the generation token can
        // reject the old callback.
        storage.reconcile(key: keyA, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 3))

        await fixture.emit(.success("current-value"))
        let currentReceipt = try #require(storage.projection.lastUpdate)

        // Fire the old callback from an unrelated, uncancelled task.
        let detached = Task.detached {
            await staleFromA?(.success("stale-value"))
        }
        await detached.value

        // Neither the value nor the receipt time may move.
        #expect(storage.projection.value == "current-value")
        #expect(storage.projection.lastUpdate == currentReceipt)
        #expect(storage.projection.error == nil)
    }

    @Test("An outer failure from a replaced subscription cannot resurrect the error")
    func staleOuterFailureCannotResurrectError() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        // The second subscription's watch throws after its start, and the throw is held so it can
        // be delivered late — as an outer failure from a task nobody has cancelled.
        await fixture.setSetupError(TestCustomError(message: "delayed failure"))
        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        // Recover onto a clean third subscription before the old failure is delivered.
        await fixture.setSetupError(nil)
        storage.reconcile(key: key, environment: await fixture.secondEnvironment())
        #expect(await fixture.waitForStart(targetCount: 2))
        await fixture.emit(.success("healthy-value"))
        let receipt = try #require(storage.projection.lastUpdate)

        // Now let every pending watch finish. The first watch's outer failure path is reached
        // from its own cancelled task; if the generation guard were missing it would overwrite a
        // healthy projection with a failure.
        await fixture.finishAllWatches()

        #expect(storage.projection.value == "healthy-value")
        #expect(storage.projection.lastUpdate == receipt)
        // A cancelled generation may not publish a failure either.
        if case .failed = storage.projection.phase {
            Issue.record("A stale generation published a failure into a live projection")
        }
    }


    /// Waits until `storage` reports a failed phase, bounded.
    ///
    /// - Returns: Whether the failed phase was observed before the deadline.
    static func waitForFailedPhase(
        _ storage: ConfigurationStorage<String>,
        timeout: Duration = .seconds(10)
    ) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while !storage.projection.phase.isFailed {
            if ContinuousClock.now >= deadline { return storage.projection.phase.isFailed }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }
}
