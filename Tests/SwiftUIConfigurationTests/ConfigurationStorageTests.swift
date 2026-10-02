//
//  ConfigurationStorageTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing
@testable import SwiftUIConfiguration

@Suite("Configuration Storage Lifecycle Tests", .tags(.storage)) @MainActor
struct ConfigurationStorageTests {
    @Test("Initial default fallback and optional nil are immediate without I/O")
    func initialDefaultFallback() {
        let stringStorage = _ConfigurationStorage(defaultValue: "fallback")
        #expect(stringStorage.projection.value == "fallback")
        if case .initial(let val) = stringStorage.projection.phase {
            #expect(val == "fallback")
        } else {
            Issue.record("Expected initial phase")
        }
        #expect(stringStorage.projection.error == nil)
        #expect(stringStorage.projection.lastUpdate == nil)

        let optStorage = _ConfigurationStorage<String?>(defaultValue: nil)
        #expect(optStorage.projection.value == nil)
        if case .initial(let val) = optStorage.projection.phase {
            #expect(val == nil)
        } else {
            Issue.record("Expected initial phase")
        }
        #expect(optStorage.projection.error == nil)
        #expect(optStorage.projection.lastUpdate == nil)
    }

    @Test("Missing reader transitions to .unavailable(.missingReader) and starts no watch task")
    func missingReaderPolicy() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "fallback",
            binding: await fixture.makeBinding()
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        let emptyEnv = ConfigurationEnvironment(reference: nil, context: [:])

        storage.reconcile(key: key, environment: emptyEnv)

        #expect(storage.projection.value == "fallback")
        if case .unavailable(let err) = storage.projection.phase {
            #expect(err == .missingReader)
        } else {
            Issue.record("Expected unavailable missingReader phase")
        }
        #expect(storage.projection.error as? ConfigurationAvailabilityError == .missingReader)
        #expect(await fixture.totalStartedCount == 0)
    }

    @Test("Initial watch emission and repeated success update value, live phase, and timestamp")
    func initialEmissionAndRepeatedSuccess() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "initial-default",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)

        await fixture.waitForStart()
        #expect(await fixture.activeWatchersCount == 1)

        // First emission
        await fixture.emit(.success("live-1"))
        #expect(storage.projection.value == "live-1")
        #expect(storage.projection.error == nil)
        let firstUpdate = storage.projection.lastUpdate
        #expect(firstUpdate != nil)
        if case .live(let val, let timestamp) = storage.projection.phase {
            #expect(val == "live-1")
            #expect(timestamp == firstUpdate)
        } else {
            Issue.record("Expected live phase")
        }

        // Second emission
        await fixture.emit(.success("live-2"))
        #expect(storage.projection.value == "live-2")
        #expect(storage.projection.error == nil)
        if case .live(let val, _) = storage.projection.phase {
            #expect(val == "live-2")
        } else {
            Issue.record("Expected live phase")
        }
    }

    @Test("Watch setup failure retains last value and publishes .failed")
    func setupFailure() async {
        let expectedError = TestCustomError(message: "Setup failed")
        let fixture = ConfigurationLifecycleFixture<String>(setupError: expectedError)
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "fallback",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)

        await fixture.waitForTermination()

        #expect(storage.projection.value == "fallback")
        if case .failed(let lastVal, let err) = storage.projection.phase {
            #expect(lastVal == "fallback")
            #expect((err as? TestCustomError) == expectedError)
        } else {
            Issue.record("Expected failed phase with setup error")
        }
        #expect((storage.projection.error as? TestCustomError) == expectedError)
    }

    @Test("Custom mid-stream .failure retains last valid value and publishes .failed")
    func midStreamFailureRetainsLastValue() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "initial",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)
        await fixture.waitForStart()

        // Successful emission first
        await fixture.emit(.success("valid-value"))
        #expect(storage.projection.value == "valid-value")
        let validUpdateTimestamp = storage.projection.lastUpdate
        #expect(validUpdateTimestamp != nil)

        // Failure emission
        let customError = TestCustomError(message: "Network drop")
        await fixture.emit(.failure(customError))

        #expect(storage.projection.value == "valid-value")
        #expect(storage.projection.lastUpdate == validUpdateTimestamp)
        if case .failed(let lastVal, let err) = storage.projection.phase {
            #expect(lastVal == "valid-value")
            #expect((err as? TestCustomError) == customError)
        } else {
            Issue.record("Expected failed phase")
        }
        #expect((storage.projection.error as? TestCustomError) == customError)
    }

    @Test("Successful emission after failure clears error and returns to .live")
    func recoveryAfterFailure() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "initial",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)
        await fixture.waitForStart()

        // Emit failure
        let error = TestCustomError(message: "Transient failure")
        await fixture.emit(.failure(error))
        #expect(storage.projection.error != nil)

        // Emit recovery success
        await fixture.emit(.success("recovered"))
        #expect(storage.projection.value == "recovered")
        #expect(storage.projection.error == nil)
        if case .live(let val, _) = storage.projection.phase {
            #expect(val == "recovered")
        } else {
            Issue.record("Expected live phase after recovery")
        }
    }

    @Test("Optional missing nil success differs from watch failure in phase")
    func optionalNilVsFailure() async {
        let fixture = ConfigurationLifecycleFixture<String?>()
        let key = ConfigurationKey(
            ConfigKey("test.optional"),
            default: nil,
            binding: await fixture.makeBinding(type: .string, policy: .optional)
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        let storage = _ConfigurationStorage<String?>(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)
        await fixture.waitForStart()

        // 1. Successful nil emission (key missing or cleared)
        await fixture.emit(.success(nil))
        #expect(storage.projection.value == nil)
        #expect(storage.projection.error == nil)
        if case .live(let val, _) = storage.projection.phase {
            #expect(val == nil)
        } else {
            Issue.record("Expected live nil phase")
        }

        // 2. Failure emission on optional key
        let error = TestCustomError(message: "Provider crashed")
        await fixture.emit(.failure(error))
        #expect(storage.projection.value == nil)
        #expect(storage.projection.error != nil)
        if case .failed(let lastVal, let err) = storage.projection.phase {
            #expect(lastVal == nil)
            #expect((err as? TestCustomError) == error)
        } else {
            Issue.record("Expected failed phase with nil lastValue")
        }
    }

    @Test("Optional array emission and missing-value behavior")
    func optionalArrayEmission() async {
        let fixture = ConfigurationLifecycleFixture<[String]?>()
        let key = ConfigurationKey(
            ConfigKey("test.optional.array"),
            default: nil,
            binding: await fixture.makeBinding(type: .stringArray, policy: .optional)
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        let storage = _ConfigurationStorage<[String]?>(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)
        await fixture.waitForStart()

        // Success with array
        await fixture.emit(.success(["alpha", "beta"]))
        #expect(storage.projection.value == ["alpha", "beta"])
        if case .live(let val, _) = storage.projection.phase {
            #expect(val == ["alpha", "beta"])
        } else {
            Issue.record("Expected live array phase")
        }

        // Missing value returns nil
        await fixture.emit(.success(nil))
        #expect(storage.projection.value == nil)
        if case .live(let val, _) = storage.projection.phase {
            #expect(val == nil)
        } else {
            Issue.record("Expected live nil array phase")
        }
    }

    @Test("Fixed-UUID reader replacement cancels old stream and starts new stream")
    func readerReplacementLifecycle() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "default",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let id1 = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let id2 = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!

        let env1 = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader, id: id1),
            context: [:]
        )
        let env2 = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader, id: id2),
            context: [:]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env1)
        await fixture.waitForStart(targetCount: 1)
        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.totalStartedCount == 1)

        // Replace reader reference
        storage.reconcile(key: key, environment: env2)
        await fixture.waitForTermination(targetCount: 1)
        await fixture.waitForStart(targetCount: 2)

        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.totalStartedCount == 2)
        #expect(await fixture.totalTerminatedCount == 1)
    }

    @Test("Repeated reconciliation with equal identity starts exactly one watcher")
    func duplicateReconcileDeduplication() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "default",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let id = UUID(uuidString: "12345678-1234-1234-1234-1234567890ab")!
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader, id: id),
            context: ["env": .string("test")]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)
        await fixture.waitForStart()

        // Call reconcile multiple times with identical key and environment
        storage.reconcile(key: key, environment: env)
        storage.reconcile(key: key, environment: env)

        #expect(await fixture.activeWatchersCount == 1)
        #expect(await fixture.totalStartedCount == 1)
        #expect(await fixture.totalTerminatedCount == 0)
    }

    @Test("Canceled identity cannot publish into replacement identity")
    func canceledIdentityCannotPublish() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "default",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let id1 = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let id2 = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!

        let env1 = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader, id: id1),
            context: [:]
        )
        let env2 = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader, id: id2),
            context: [:]
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env1)
        await fixture.waitForStart(targetCount: 1)

        let staleYield = await fixture.getCurrentYield()
        #expect(staleYield != nil)

        // Switch to identity 2
        storage.reconcile(key: key, environment: env2)
        await fixture.waitForStart(targetCount: 2)

        // Emit into new identity
        await fixture.emit(.success("identity-2-value"))
        #expect(storage.projection.value == "identity-2-value")

        // Try emitting from old identity yield callback
        if let staleYield {
            await staleYield(.success("stale-value"))
        }

        // Storage projection must NOT be overwritten by stale identity
        #expect(storage.projection.value == "identity-2-value")
    }

    @Test("Storage deallocation cancels and terminates the fixture stream")
    func storageDeallocationTeardown() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = ConfigurationKey(
            ConfigKey("test.key"),
            default: "default",
            binding: await fixture.makeBinding()
        )

        let reader = TestHelpers.createConfigReader(values: [:])
        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: [:]
        )

        do {
            let storage: _ConfigurationStorage<String>? = _ConfigurationStorage(defaultValue: key.defaultValue)
            storage?.reconcile(key: key, environment: env)
            await fixture.waitForStart(targetCount: 1)
            #expect(await fixture.activeWatchersCount == 1)
            // deallocate storage when leaving scope
            _ = storage
        }

        await fixture.waitForTermination(targetCount: 1)
        #expect(await fixture.activeWatchersCount == 0)
        #expect(await fixture.totalTerminatedCount == 1)
    }
}
