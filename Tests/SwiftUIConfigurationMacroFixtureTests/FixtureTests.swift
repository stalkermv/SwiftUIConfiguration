//
//  FixtureTests.swift
//  SwiftUIConfigurationMacroFixtureTests
//

import Foundation
import SwiftUIConfiguration
import SwiftUIConfigurationMacroFixture
import Testing

/// Tests for the cross-module public macro and wrapper fixture.
///
/// This fixture is the compile-time and runtime proof that a consumer outside the library module
/// can declare entries with `@ConfigurationEntry` and read them with `@Configuration` without
/// repeating a type annotation. Nothing here may inspect anything the public API does not expose.
@Suite("SwiftUIConfiguration Macro Fixture Tests")
struct FixtureTests {
    @Test("Macro-expanded entries produce descriptors with the declared key, default, and secret flag")
    func configurationValuesDescriptors() {
        let values = ConfigurationValues()

        #expect(values.fixtureString.key.components == ["fixture", "string"])
        #expect(values.fixtureString.defaultValue == "hello")
        #expect(values.fixtureString.isSecret == false)

        #expect(values.fixtureInt.key.components == ["fixture", "int"])
        #expect(values.fixtureInt.defaultValue == 42)
        #expect(values.fixtureInt.isSecret == false)

        #expect(values.fixtureOptionalDouble.key.components == ["fixture", "optionalDouble"])
        #expect(values.fixtureOptionalDouble.defaultValue == nil)
        #expect(values.fixtureOptionalDouble.isSecret == false)

        #expect(values.fixtureSecretToken.key.components == ["fixture", "secretToken"])
        #expect(values.fixtureSecretToken.defaultValue == "secret")
        #expect(values.fixtureSecretToken.isSecret == true)

        #expect(values.fixtureTags.key.components == ["fixture", "tags"])
        #expect(values.fixtureTags.defaultValue == ["a", "b"])

        #expect(values.fixtureQualifiedBool.key.components == ["fixture", "qualifiedBool"])
        #expect(values.fixtureQualifiedBool.defaultValue == true)

        #expect(values.fixtureURL.key.components == ["fixture", "url"])
        #expect(values.fixtureURL.defaultValue == URL(string: "https://example.com")!)

        #expect(values.fixtureOptionalURL.key.components == ["fixture", "optionalURL"])
        #expect(values.fixtureOptionalURL.defaultValue == nil)

        #expect(values.fixtureAliasedURL.key.components == ["fixture", "aliasedURL"])
        #expect(values.fixtureAliasedURL.defaultValue == URL(string: "https://alias.example.com")!)

        #expect(values.fixtureMode.key.components == ["fixture", "mode"])
        #expect(values.fixtureMode.defaultValue == .compact)
    }

    @Test("Each entry keeps one descriptor identity across repeated access")
    func descriptorIdentityIsStable() {
        let values = ConfigurationValues()

        // The descriptor peer is static, so repeated reads — including through a fresh
        // container — return the same object. Subscription reconciliation depends on this.
        #expect(values.fixtureString === ConfigurationValues().fixtureString)
        #expect(values.fixtureInt === ConfigurationValues().fixtureInt)
        #expect(values.fixtureURL === ConfigurationValues().fixtureURL)
        #expect(values.fixtureTags === ConfigurationValues().fixtureTags)

        // Distinct entries are distinct contracts.
        #expect(values.fixtureString !== values.fixtureInt)
    }

    @Test("A consumer reads every declared default before any reader is present")
    @MainActor
    func fixtureConsumerInitialization() {
        let consumer = FixtureConsumer()

        #expect(consumer.stringValue == "hello")
        #expect(consumer.intValue == 42)
        #expect(consumer.optionalDoubleValue == nil)
        #expect(consumer.secretTokenValue == "secret")
        #expect(consumer.tagsValue == ["a", "b"])
        #expect(consumer.qualifiedBoolValue == true)
        #expect(consumer.urlValue == URL(string: "https://example.com")!)
        #expect(consumer.optionalURLValue == nil)
        #expect(consumer.aliasedURLValue == URL(string: "https://alias.example.com")!)
        #expect(consumer.modeValue == .compact)

        // The projection reports the same snapshot the wrapped value reads.
        #expect(consumer.$stringValue.value == "hello")
        #expect(consumer.$optionalDoubleValue.value == nil)
        #expect(consumer.$optionalURLValue.value == nil)
        #expect(consumer.$urlValue.value == URL(string: "https://example.com")!)
    }
}
