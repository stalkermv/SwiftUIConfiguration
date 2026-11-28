//
//  ConfigurationStorageTests.swift
//  SwiftUIConfigurationTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import Foundation
import Synchronization
import Testing

@testable import SwiftUIConfiguration

/// A watch that records each start, the key it was started with, and when it ends, and keeps the
/// yield callback of every start so a test can emit through it.
final class RecordingWatch<Value: Sendable>: Sendable {
    private let state = Mutex<(keys: [ConfigKey], yields: [ConfigurationYield<Value>], ended: Int)>(([], [], 0))
    private let endings: AsyncStream<Void>.Continuation
    private let starts: AsyncStream<Void>.Continuation
    let ended: AsyncStream<Void>
    private let started: AsyncStream<Void>

    init() {
        (ended, endings) = AsyncStream<Void>.makeStream()
        (started, starts) = AsyncStream<Void>.makeStream()
    }

    /// Waits until at least `count` watches have started.
    func waitForStarts(_ count: Int) async {
        for await _ in started where startedKeys.count >= count { return }
    }

    var startedKeys: [ConfigKey] { state.withLock { $0.keys } }
    var endedCount: Int { state.withLock { $0.ended } }

    func yield(fromStart index: Int) -> ConfigurationYield<Value> {
        state.withLock { $0.yields[index] }
    }

    func descriptor(_ key: ConfigKey = "test.key", default defaultValue: Value) -> ConfigurationKey<Value> {
        ConfigurationKey(key, default: defaultValue) { [self] _, key, _, _, yield in
            state.withLock {
                $0.keys.append(key)
                $0.yields.append(yield)
            }
            starts.yield()
            defer {
                state.withLock { $0.ended += 1 }
                endings.yield()
            }
            // Runs until the subscription is cancelled.
            let (never, _) = AsyncStream<Void>.makeStream()
            for await _ in never {}
        }
    }
}

@Suite("Configuration storage", .timeLimit(.minutes(1)))
@MainActor
struct ConfigurationStorageTests {
    private let reference = ConfigurationReaderReference(ConfigReader(provider: InMemoryProvider(values: [:])))

    @Test("Without a reader the default is shown, the phase is missingReader and no watch starts")
    func missingReader() {
        let watch = RecordingWatch<String>()
        let storage = ConfigurationStorage(defaultValue: "fallback")
        storage.reconcile(key: watch.descriptor(default: "fallback"), environment: ConfigurationEnvironment())

        #expect(storage.projection.value == "fallback")
        if case .missingReader = storage.projection.phase {} else { Issue.record("Expected .missingReader") }
        #expect(storage.projection.error == nil)
        #expect(watch.startedKeys.isEmpty)
    }

    @Test("A live value replaces the default and stamps lastUpdate")
    func liveValue() async throws {
        let watch = RecordingWatch<String>()
        let storage = ConfigurationStorage(defaultValue: "fallback")
        storage.reconcile(key: watch.descriptor(default: "fallback"), environment: ConfigurationEnvironment(reference: reference))
        #expect(storage.projection.phase.isLive == false)

        await watch.waitForStarts(1)
        try await watch.yield(fromStart: 0)(.success("live"))
        let live = await storage.projection { $0.phase.isLive }
        #expect(live.value == "live")
        #expect(live.lastUpdate != nil)
    }

    @Test("A failure keeps the last good value and its timestamp")
    func failureKeepsValue() async throws {
        let watch = RecordingWatch<String>()
        let storage = ConfigurationStorage(defaultValue: "fallback")
        storage.reconcile(key: watch.descriptor(default: "fallback"), environment: ConfigurationEnvironment(reference: reference))
        await watch.waitForStarts(1)
        let yield = watch.yield(fromStart: 0)

        try await yield(.success("good"))
        let good = await storage.projection { $0.phase.isLive }
        try await yield(.failure(TestError(message: "bad")))
        let failed = await storage.projection { $0.phase.isFailed }

        #expect(failed.value == "good")
        #expect(failed.lastUpdate == good.lastUpdate)
        #expect(failed.error as? TestError == TestError(message: "bad"))
    }

    @Test("Reconciling the same descriptor, reader and context keeps the watch")
    func sameContractKeepsWatch() async {
        let watch = RecordingWatch<String>()
        let descriptor = watch.descriptor(default: "fallback")
        let storage = ConfigurationStorage(defaultValue: "fallback")
        let environment = ConfigurationEnvironment(reference: reference, context: ["region": .string("eu")])

        storage.reconcile(key: descriptor, environment: environment)
        storage.reconcile(key: descriptor, environment: environment)
        storage.reconcile(key: descriptor, environment: environment)
        await watch.waitForStarts(1)
        #expect(watch.startedKeys.count == 1)
    }

    @Test("A new reader, context or descriptor restarts the watch with the effective key")
    func restarts() async {
        let watch = RecordingWatch<String>()
        let descriptor = watch.descriptor(ConfigKey("test.key", context: ["tier": .string("free")]), default: "")
        let storage = ConfigurationStorage(defaultValue: "")

        let otherReference = ConfigurationReaderReference(ConfigReader(provider: InMemoryProvider(values: [:])))
        let environments = [
            ConfigurationEnvironment(reference: reference),
            ConfigurationEnvironment(reference: reference, context: ["tier": .string("pro")]),
            ConfigurationEnvironment(reference: otherReference, context: ["tier": .string("pro")]),
        ]
        for (index, environment) in environments.enumerated() {
            storage.reconcile(key: descriptor, environment: environment)
            await watch.waitForStarts(index + 1)
        }
        storage.reconcile(key: watch.descriptor(default: ""), environment: ConfigurationEnvironment(reference: otherReference))
        await watch.waitForStarts(4)
        let keys = watch.startedKeys
        #expect(keys.count == 4)
        #expect(keys[0].context["tier"] == .string("free"))
        #expect(keys[1].context["tier"] == .string("pro"))

        for await _ in watch.ended where watch.endedCount == 3 { break }
        #expect(watch.endedCount == 3)
    }

    @Test("An obsolete generation's retained callback cannot overwrite the current one")
    func obsoleteGenerationIsRejected() async throws {
        let watch = RecordingWatch<String>()
        let first = watch.descriptor(default: "")
        let second = watch.descriptor(default: "")
        let storage = ConfigurationStorage(defaultValue: "")
        let environment = ConfigurationEnvironment(reference: reference)

        for (index, descriptor) in [first, second, first].enumerated() {
            storage.reconcile(key: descriptor, environment: environment)
            await watch.waitForStarts(index + 1)
        }

        try await watch.yield(fromStart: 0)(.success("stale"))
        try await watch.yield(fromStart: 0)(.failure(TestError(message: "stale")))
        #expect(storage.projection.phase.isLive == false)
        #expect(storage.projection.value == "")

        try await watch.yield(fromStart: 2)(.success("current"))
        #expect(await storage.projection { $0.phase.isLive }.value == "current")
    }

    @Test("Releasing the storage cancels its watch")
    func teardownCancelsWatch() async {
        let watch = RecordingWatch<String>()
        var storage: ConfigurationStorage<String>? = ConfigurationStorage(defaultValue: "")
        storage?.reconcile(key: watch.descriptor(default: ""), environment: ConfigurationEnvironment(reference: reference))
        await watch.waitForStarts(1)
        storage = nil

        for await _ in watch.ended { break }
        #expect(watch.endedCount == 1)
    }
}
