//
//  ConfigurationStaleGenerationTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing
@testable import SwiftUIConfiguration

/// Obsolete-generation delivery, exercised through the library's own emission sink.
///
/// A provider keeps its callback alive after a subscription is replaced, and can fire it from a
/// detached task that nothing cancels. These tests deliver both a stale value and a stale outer
/// failure that way, and await the delivery so an assertion cannot pass merely because the
/// delivery had not happened yet.
@Suite("Configuration Stale Generation Tests", .tags(.storage))
@MainActor
struct ConfigurationStaleGenerationTests {
    @Test("A really obsolete first generation cannot publish an externally delivered failure")
    func realObsoleteFirstGenerationCannotPublishOuterFailure() async throws {
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))

        // The first subscription is on generation 1, and the counter starts at 0 and increments
        // before use, so this is a token the storage really issued — not an arbitrary value.
        #expect(storage.accepts(generation: 1))
        let firstGenerationSink = ConfigurationEmissionSink(storage: storage, generation: 1)

        // Positive control: while generation 1 is current, this very sink really does publish.
        // Without it, the test below could pass simply because the sink never worked.
        await Task.detached {
            await firstGenerationSink.publish(.success("published-by-generation-1"))
        }.value
        #expect(storage.projection.value == "published-by-generation-1")
        let firstReceipt = try #require(storage.projection.lastUpdate)

        // A → B: a different reader reference replaces the subscription, so generation 1 becomes
        // obsolete and a new one starts.
        storage.reconcile(key: key, environment: await fixture.secondEnvironment())
        #expect(await fixture.waitForStart(targetCount: 2))
        #expect(!storage.accepts(generation: 1))

        // A → B → A: returning to the original reference starts a third generation, and the
        // contract now equals the original — only the generation token separates them.
        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 3))
        #expect(!storage.accepts(generation: 1))

        await fixture.emit(.success("current-value"))
        #expect(storage.projection.value == "current-value")
        let currentReceipt = try #require(storage.projection.lastUpdate)
        #expect(currentReceipt >= firstReceipt)

        // The genuinely obsolete sink, fired from a task nothing cancels, and awaited so the
        // assertions cannot pass because delivery had not happened yet.
        await Task.detached {
            await firstGenerationSink.publishOuterFailure(
                TestCustomError(message: "obsolete generation 1 failure")
            )
        }.value

        // The coherent snapshot must be untouched: value, phase, error and receipt.
        #expect(storage.projection.value == "current-value")
        #expect(storage.projection.error == nil)
        #expect(storage.projection.phase.isLive)
        #expect(storage.projection.lastUpdate == currentReceipt)
    }

    @Test("A sink bound to a token the storage never issued cannot publish")
    func unissuedTokenSinkCannotPublish() async throws {
        // This is a different case from a real obsolete generation: the counter starts at 0 and
        // increments, so a storage only ever issues generations 1, 2, 3 … A sink bound to 999
        // never belonged to this storage at all. The real obsolete-generation case is covered by
        // `realObsoleteFirstGenerationCannotPublishOuterFailure`; this one pins that an
        // unmatchable token is rejected too, without relying on the storage's counter.
        let fixture = ConfigurationLifecycleFixture<String>()
        let key = await fixture.makeDescriptor(defaultValue: "fallback")

        let storage = ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: await fixture.environment())
        #expect(await fixture.waitForStart(targetCount: 1))
        await fixture.emit(.success("current-value"))
        let currentReceipt = try #require(storage.projection.lastUpdate)

        let unissuedSink = ConfigurationEmissionSink(storage: storage, generation: 999)

        storage.reconcile(key: key, environment: await fixture.secondEnvironment())
        #expect(await fixture.waitForStart(targetCount: 2))
        await fixture.emit(.success("newer-value"))
        let newerReceipt = try #require(storage.projection.lastUpdate)

        // Both a stale value and a stale failure, from the same obsolete sink.
        await Task.detached {
            await unissuedSink.publish(.success("stale-value"))
            await unissuedSink.publishOuterFailure(TestCustomError(message: "stale failure"))
        }.value

        #expect(storage.projection.value == "newer-value")
        #expect(storage.projection.error == nil)
        #expect(storage.projection.lastUpdate == newerReceipt)
        // The stale deliveries must not have moved the receipt back to an older one.
        #expect(storage.projection.lastUpdate! > currentReceipt)
    }
}
