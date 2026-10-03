//
//  ConfigurationStorageTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Storage lifecycle tests against the observed ``ConfigurationStorage``.
///
/// These drive the storage directly rather than through a mounted view: the mounted suite proves
/// the same invariants reach a real `body`, and this suite proves each transition in isolation.
@Suite("Configuration Storage Lifecycle Tests", .tags(.storage))
@MainActor
struct ConfigurationStorageTests {
    @Test("Initial default fallback and optional nil are immediate without I/O")
    func initialDefaultFallback() {
        let stringStorage = ConfigurationStorage(defaultValue: "fallback")
        #expect(stringStorage.projection.value == "fallback")
        #expect(stringStorage.projection.phase.isInitial)
        #expect(stringStorage.projection.error == nil)
        #expect(stringStorage.projection.lastUpdate == nil)

        let optionalStorage = ConfigurationStorage<String?>(defaultValue: nil)
        #expect(optionalStorage.projection.value == nil)
        #expect(optionalStorage.projection.phase.isInitial)
        #expect(optionalStorage.projection.error == nil)
        #expect(optionalStorage.projection.lastUpdate == nil)
    }

    @Test("Missing reader transitions to .unavailable(.missingReader) and starts no watch")
    func missingReaderPolicy() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: ConfigurationEnvironment(reference: nil, context: [:]))

        #expect(storage.projection.value == "fallback")
        #expect(storage.projection.phase.isUnavailableMissingReader)
        #expect(storage.projection.error != nil)

        let counts = await fixture.counts
        #expect(counts.started == 0)
        #expect(counts.active == 0)
    }

    @Test("Injecting a reader after absence recovers into a live subscription")
    func readerInjectionAfterAbsence() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: ConfigurationEnvironment(reference: nil, context: [:]))
        #expect(storage.projection.phase.isUnavailableMissingReader)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.success("recovered"))
        #expect(storage.projection.value == "recovered")
        #expect(storage.projection.phase.isLive)
    }

    @Test("Initial watch emission and repeated success update value, live phase, and timestamp")
    func liveEmissions() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.success("first"))
        #expect(storage.projection.value == "first")
        #expect(storage.projection.phase.isLive)
        let firstReceipt = try #require(storage.projection.lastUpdate)

        await fixture.emit(.success("second"))
        #expect(storage.projection.value == "second")
        let secondReceipt = try #require(storage.projection.lastUpdate)

        // lastUpdate is the receipt time of the last successful emission, not the time the
        // value last changed, so a second receipt is never earlier than the first.
        #expect(secondReceipt >= firstReceipt)
    }

    @Test("An equal successful emission is still a live receipt")
    func equalEmissionStillReceipts() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "same")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.success("value"))
        let firstReceipt = try #require(storage.projection.lastUpdate)

        // An equal value still updates the receipt: deduplication is not a correctness fix here,
        // and the snapshot is not Equatable, so every accepted emission notifies observation.
        await fixture.emit(.success("value"))
        #expect(storage.projection.value == "value")
        let secondReceipt = try #require(storage.projection.lastUpdate)
        #expect(secondReceipt >= firstReceipt)
    }

    @Test("Watch setup failure retains the declared default and publishes .failed")
    func setupFailure() async {
        let expected = TestCustomError(message: "setup")
        let fixture = ConfigurationLifecycleFixture<String>(setupError: expected)
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForTermination(targetCount: 1))

        #expect(storage.projection.value == "fallback")
        #expect(storage.projection.error as? TestCustomError == expected)
        #expect(storage.projection.phase.isFailed)
        #expect(storage.projection.lastUpdate == nil)
    }

    @Test("Custom mid-stream failure retains the last successful value and timestamp")
    func midStreamFailure() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.success("good"))
        let receipt = try #require(storage.projection.lastUpdate)

        await fixture.emit(.failure(TestCustomError(message: "mid")))
        #expect(storage.projection.value == "good")
        #expect(storage.projection.error as? TestCustomError == TestCustomError(message: "mid"))
        // Failure retains the timestamp of the last success rather than stamping the failure.
        #expect(storage.projection.lastUpdate == receipt)
    }

    @Test("A successful emission after failure clears the error and returns to .live")
    func recoveryAfterFailure() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.failure(TestCustomError(message: "x")))
        #expect(storage.projection.error != nil)

        await fixture.emit(.success("recovered"))
        #expect(storage.projection.value == "recovered")
        #expect(storage.projection.error == nil)
        #expect(storage.projection.phase.isLive)
    }

    @Test("An optional nil emission is a live value, not a failure")
    func optionalNilIsLive() async {
        let fixture = ConfigurationLifecycleFixture<String?>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.success(nil))
        #expect(storage.projection.value == nil)
        #expect(storage.projection.phase.isLive)
        #expect(storage.projection.error == nil)
    }

    @Test("Replacing the reader reference cancels the old watch and starts exactly one new one")
    func readerReplacement() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)

        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        // A second, independently built reference is a different contract: identity, not
        // contents, is what distinguishes them.
        storage.reconcile(key: key, environment: await fixture.secondEnvironment())
        #expect(await fixture.waitForTermination(targetCount: 1))
        #expect(await fixture.waitForStart(targetCount: 2))

        let counts = await fixture.counts
        #expect(counts.started == 2)
        #expect(counts.active == 1)
    }

    @Test("Repeated equal reconciliation starts exactly one watch and keeps the live value")
    func repeatedEqualReconciliation() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")
        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        let environment = await fixture.environment()

        storage.reconcile(key: key, environment: environment)
        #expect(await fixture.waitForStart(targetCount: 1))

        await fixture.emit(.success("live-value"))

        for _ in 0..<5 {
            storage.reconcile(key: key, environment: await fixture.environment())
        }

        let counts = await fixture.counts
        #expect(counts.started == 1)
        // An equal reconcile must not reset a live value back to the declared default.
        #expect(storage.projection.value == "live-value")
    }

    @Test("Storage teardown cancels the watch without self-retaining")
    func teardownCancelsWatch() async {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")

        do {
            let storage: ConfigurationStorage<String>? = ConfigurationStorage(
                defaultValue: key.defaultValue)
            // Both waits are bounded, so a teardown that never cancels fails with a message
            // rather than stalling the suite.
            storage?.reconcile(key: key, environment: await fixture.environment())
            #expect(await fixture.waitForStart(targetCount: 1))
            #expect(await fixture.waitForStart(targetCount: 1))
        }

        // The only strong reference is gone, so deinit must cancel the owned task.
        #expect(await fixture.waitForTermination(targetCount: 1))
        let counts = await fixture.counts
        #expect(counts.active == 0)
    }
}

extension ConfigurationPhase {
    /// Whether this phase is `.initial`.
    ///
    /// `ConfigurationPhase` is deliberately not `Equatable` — it carries an `any Error` — so
    /// these predicates switch on the case instead of comparing.
    var isInitial: Bool {
        if case .initial = self { return true }
        return false
    }

    /// Whether this phase is `.live`.
    var isLive: Bool {
        if case .live = self { return true }
        return false
    }

    /// Whether this phase is `.failed`.
    var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }

    /// Whether this phase is `.unavailable(.missingReader)`.
    var isUnavailableMissingReader: Bool {
        if case .unavailable(.missingReader) = self { return true }
        return false
    }
}
