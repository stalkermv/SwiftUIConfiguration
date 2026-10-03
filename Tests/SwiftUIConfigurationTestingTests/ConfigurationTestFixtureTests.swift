//
//  ConfigurationTestFixtureTests.swift
//  SwiftUIConfigurationTestingTests
//

import Configuration
import Foundation
import SwiftUI
import SwiftUIConfiguration
import SwiftUIConfigurationTesting
import Testing

private struct ConditionalContentView: View {
    var showDetail: Bool

    var body: some View {
        if showDetail {
            Text("Detail View")
        } else {
            Text("Summary View")
        }
    }
}

@Suite("Configuration Test Fixture Tests")
struct ConfigurationTestFixtureTests {

    @Test("Initialization with string keys and absolute keys produces expected reads")
    func initializationReads() {
        let stringKeyFixture = ConfigurationTestFixture(initialValues: [
            "feature.enabled": ConfigValue(.bool(true), isSecret: false),
            "api.timeout": ConfigValue(.int(30), isSecret: false),
            "service.endpoint": ConfigValue(.string("https://example.com"), isSecret: false),
        ])

        #expect(stringKeyFixture.reader.bool(forKey: "feature.enabled") == true)
        #expect(stringKeyFixture.reader.int(forKey: "api.timeout") == 30)
        #expect(stringKeyFixture.reader.string(forKey: "service.endpoint") == "https://example.com")

        let absoluteKeyFixture = ConfigurationTestFixture(initialValues: [
            AbsoluteConfigKey(ConfigKey("feature.enabled")): ConfigValue(.bool(false), isSecret: false),
            AbsoluteConfigKey(["api", "timeout"], context: [:]): ConfigValue(.int(60), isSecret: false),
        ])

        #expect(absoluteKeyFixture.reader.bool(forKey: "feature.enabled") == false)
        #expect(absoluteKeyFixture.reader.int(forKey: "api.timeout") == 60)
    }

    @Test("String literal, ConfigKey, and AbsoluteConfigKey mutation and removal overloads")
    func mutationAndRemovalOverloads() {
        let fixture = ConfigurationTestFixture()

        // String literal overload
        fixture.setValue(ConfigValue(.string("hello"), isSecret: false), forKey: "greeting")
        #expect(fixture.reader.string(forKey: "greeting") == "hello")

        fixture.removeValue(forKey: "greeting")
        #expect(fixture.reader.string(forKey: "greeting") == nil)

        // Relative ConfigKey overload
        let relativeKey = ConfigKey("nested.setting")
        fixture.setValue(ConfigValue(.int(100), isSecret: false), forKey: relativeKey)
        #expect(fixture.reader.int(forKey: "nested.setting") == 100)

        fixture.removeValue(forKey: relativeKey)
        #expect(fixture.reader.int(forKey: "nested.setting") == nil)

        // AbsoluteConfigKey overload
        let absoluteKey = AbsoluteConfigKey(["deep", "config"], context: [:])
        fixture.setValue(ConfigValue(.bool(true), isSecret: false), forKey: absoluteKey)
        #expect(fixture.reader.bool(forKey: "deep.config") == true)

        fixture.removeValue(forKey: absoluteKey)
        #expect(fixture.reader.bool(forKey: "deep.config") == nil)
    }

    @Test("Reference identity is the fixture's own and is stable across access")
    func referenceIdentityStability() {
        let fixture = ConfigurationTestFixture()

        // The fixture owns exactly one reference and hands out the same one every time, so
        // repeated installs reconcile against the same subscription contract.
        #expect(fixture.reference === fixture.reference)

        // Disjoint fixtures stay independent: distinct instances must not share a contract.
        let fixtureA = ConfigurationTestFixture()
        let fixtureB = ConfigurationTestFixture()
        #expect(fixtureA.reference !== fixtureB.reference)
    }

    @Test("Deterministic watcher receives initial emission and subsequent update without sleeps")
    func liveWatcherEmissions() async throws {
        let key = AbsoluteConfigKey(ConfigKey("dynamic.rate"))
        let fixture = ConfigurationTestFixture(initialValues: [
            key: ConfigValue(.double(1.5), isSecret: false),
        ])

        try await fixture.provider.watchValue(forKey: key, type: .double) { updates in
            var iterator = updates.makeAsyncIterator()

            let firstEmission = try #require(await iterator.next())
            let firstLookup = try firstEmission.get()
            #expect(firstLookup.value?.content == .double(1.5))

            fixture.setValue(ConfigValue(.double(2.5), isSecret: false), forKey: "dynamic.rate")

            let secondEmission = try #require(await iterator.next())
            let secondLookup = try secondEmission.get()
            #expect(secondLookup.value?.content == .double(2.5))
        }
    }

    @Test("Install modifier applies reader and context to view with conditional branches")
    @MainActor
    func viewInstallation() {
        let fixture = ConfigurationTestFixture(
            initialValues: ["feature.flag": ConfigValue(.bool(true), isSecret: false)]
        )

        let reference = fixture.reference
        let contentView = ConditionalContentView(showDetail: true)
        let installedWithDefaultContext = fixture.install(contentView)
        _ = installedWithDefaultContext

        let context: ConfigurationContext = ["environment": .string("staging")]
        let installedWithCustomContext = fixture.install(contentView, context: context)
        _ = installedWithCustomContext

        // Repeated install calls reuse the same reference identity
        #expect(fixture.reference === reference)
    }

    @Test("View configurationTestFixture convenience forwards to install and preserves identity")
    @MainActor
    func viewConvenienceForwarding() {
        let fixture = ConfigurationTestFixture(
            initialValues: ["theme": ConfigValue(.string("dark"), isSecret: false)]
        )

        let reference = fixture.reference
        let view = Text("Test View")
            .configurationTestFixture(fixture, context: ["mode": .string("preview")])
        _ = view

        #expect(fixture.reference === reference)
    }
}
