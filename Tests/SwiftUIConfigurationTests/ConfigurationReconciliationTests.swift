//
//  ConfigurationReconciliationTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

@Suite("Configuration Reconciliation Tests", .tags(.storage))
@MainActor
struct ConfigurationReconciliationTests {
    @Test("Reconciling the same contract repeatedly starts exactly one watch")
    func repeatedEqualReconciliationKeepsOneWatch() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")
        let environment = await fixture.environment()

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: environment)
        #expect(await fixture.waitForStart())
        storage.reconcile(key: key, environment: environment)
        storage.reconcile(key: key, environment: environment)
        storage.reconcile(key: key, environment: await fixture.environment())

        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.totalStartedCount == 1)
        #expect(await fixture.totalTerminatedCount == 0)
    }

    @Test("Equal reconciliation preserves a live value instead of resetting it")
    func repeatedEqualReconciliationPreservesLiveValue() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")
        let environment = await fixture.environment()

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: environment)
        #expect(await fixture.waitForStart())
        await fixture.emit(.success("live-value"))

        storage.reconcile(key: key, environment: environment)

        #expect(storage.projection.value == "live-value")
        #expect(await fixture.totalStartedCount == 1)
        if case .live = storage.projection.phase {
        } else {
            Issue.record("Equal reconciliation must not reset a live value")
        }
    }

    @Test("An equal effective context keeps the existing subscription")
    func equalContextKeepsSubscription() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(
            key: key, environment: await fixture.environment(context: ["env": .string("a")]))
        #expect(await fixture.waitForStart())
        // A separately constructed but equal context dictionary must compare equal, because the
        // comparison uses upstream `ConfigContextValue` equality rather than serialization.
        storage.reconcile(
            key: key, environment: await fixture.environment(context: ["env": .string("a")]))

        #expect(await fixture.totalStartedCount == 1)
        #expect(await fixture.totalTerminatedCount == 0)
    }

    @Test("A changed effective context restarts the subscription")
    func changedContextRestartsSubscription() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(
            key: key, environment: await fixture.environment(context: ["env": .string("a")]))
        #expect(await fixture.waitForStart())
        storage.reconcile(
            key: key, environment: await fixture.environment(context: ["env": .string("b")]))
        #expect(await fixture.waitForTermination())
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(await fixture.totalStartedCount == 2)
        #expect(await fixture.activeWatchersCount == 1)
    }

    @Test("A new descriptor is a new contract and restarts the subscription")
    func newDescriptorRestartsSubscription() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let first = await fixture.makeDescriptor(defaultValue: "default", key: "test.key")
        let second = ConfigurationKey(
            ConfigKey("test.key"),
            default: "different-default",
            binding: await fixture.makeBinding()
        )

        let storage = ConfigurationStorage(defaultValue: first.defaultValue)
        storage.reconcile(key: first, environment: await fixture.environment())
        #expect(await fixture.waitForStart())
        // Same key, same reader, same context: only the descriptor identity differs.
        storage.reconcile(key: second, environment: await fixture.environment())
        #expect(await fixture.waitForTermination())
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(await fixture.totalStartedCount == 2)
        #expect(await fixture.activeWatchersCount == 1)
        // A changed contract renders its new declared default immediately.
        #expect(storage.projection.value == "different-default")
    }

    @Test("Changing only the secret flag is a new contract")
    func secretFlagChangeRestartsSubscription() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let plain = await fixture.makeDescriptor(defaultValue: "default", key: "test.key")
        let secret = ConfigurationKey(
            ConfigKey("test.key"),
            default: "default",
            isSecret: true,
            binding: await fixture.makeBinding()
        )

        let storage = ConfigurationStorage(defaultValue: plain.defaultValue)
        storage.reconcile(key: plain, environment: await fixture.environment())
        #expect(await fixture.waitForStart())
        storage.reconcile(key: secret, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(await fixture.totalStartedCount == 2)
    }

    @Test("Changing only the custom watch closure is a new contract")
    func customClosureChangeRestartsSubscription() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let first = await fixture.makeDescriptor(defaultValue: "default", key: "test.key")
        let second = await fixture.makeDescriptor(defaultValue: "default", key: "test.key")

        #expect(first !== second)

        let storage = ConfigurationStorage(defaultValue: first.defaultValue)
        storage.reconcile(key: first, environment: await fixture.environment())
        #expect(await fixture.waitForStart())
        storage.reconcile(key: second, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(await fixture.totalStartedCount == 2)
    }

    @Test("Replacing the reader reference cancels the old watch and starts a new one")
    func readerReplacementLifecycle() async {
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
        #expect(await fixture.activeWatchersCount == 1)

        storage.reconcile(
            key: key,
            environment: ConfigurationEnvironment(reference: secondReference, context: [:])
        )
        #expect(await fixture.waitForTermination(targetCount: 1))
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.totalStartedCount == 2)
        #expect(await fixture.totalTerminatedCount == 1)
    }

    @Test("Removing the reader cancels the watch and exposes the declared default")
    func readerRemovalExposesDefault() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "declared-default")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart())
        await fixture.emit(.success("live-value"))
        #expect(storage.projection.value == "live-value")

        storage.reconcile(key: key, environment: ConfigurationEnvironment(reference: nil, context: [:]))
        #expect(await fixture.waitForTermination())
        #expect(await fixture.activeWatchersCount == 0)
        #expect(storage.projection.value == "declared-default")
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)
        #expect(storage.projection.lastUpdate == nil)
    }

    @Test("Injecting a reader after absence recovers the subscription")
    func readerInjectionRecovers() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: ConfigurationEnvironment(reference: nil, context: [:]))
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart())
        await fixture.emit(.success("recovered"))

        #expect(storage.projection.value == "recovered")
        #expect(storage.projection.error == nil)
        if case .live = storage.projection.phase {
        } else {
            Issue.record("Expected the live phase after injection")
        }
    }

    @Test("Repeated equal reconciliation while absent does not churn state")
    func repeatedReconciliationWhileAbsentIsStable() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "default")
        let absent = ConfigurationEnvironment(reference: nil, context: [:])

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: absent)
        storage.reconcile(key: key, environment: absent)
        storage.reconcile(key: key, environment: absent)

        #expect(storage.projection.value == "default")
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)
        #expect(await fixture.totalStartedCount == 0)
    }

    @Test("A different descriptor while absent exposes the new default without a watch")
    func differentDescriptorWhileAbsentExposesItsDefault() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let first = await fixture.makeDescriptor(defaultValue: "default-a", key: "absent.a")
        let second = await fixture.makeDescriptor(defaultValue: "default-b", key: "absent.b")
        let absent = ConfigurationEnvironment(reference: nil, context: [:])

        let storage = ConfigurationStorage(defaultValue: first.defaultValue)

        // Absent with the first descriptor: its default is what the view can show.
        storage.reconcile(key: first, environment: absent)
        #expect(storage.projection.value == "default-a")
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)
        #expect(await fixture.totalStartedCount == 0)

        // The same descriptor again is a no-op, not a reset.
        storage.reconcile(key: first, environment: absent)
        #expect(storage.projection.value == "default-a")
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)

        // A genuinely different descriptor is a new declaration. While the reader is still
        // absent there is nothing to watch, but the new default must become visible
        // immediately — otherwise a changed declaration silently keeps rendering the old one.
        storage.reconcile(key: second, environment: absent)
        #expect(storage.projection.value == "default-b")
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)
        #expect(await fixture.totalStartedCount == 0)

        // Only then does a reader arrive, and it subscribes to the descriptor now in force.
        storage.reconcile(key: second, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))
        #expect(await fixture.activeWatchersCount == 1)

        await fixture.emit(.success("live-b"))
        #expect(storage.projection.value == "live-b")
    }
}
