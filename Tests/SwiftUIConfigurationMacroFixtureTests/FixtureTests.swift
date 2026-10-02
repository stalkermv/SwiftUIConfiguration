//
//  FixtureTests.swift
//  SwiftUIConfigurationMacroFixtureTests
//

import Foundation
import SwiftUIConfiguration
import SwiftUIConfigurationMacroFixture
import Testing

@Suite("SwiftUIConfiguration Macro Fixture Tests")
struct FixtureTests {
    @Test("ConfigurationValues macro-expanded properties produce expected descriptors")
    func configurationValuesDescriptors() {
        let values = ConfigurationValues()

        #expect(values.fixtureString.key.components == ["fixture", "string"])
        #expect(values.fixtureString.defaultValue == "hello")
        #expect(values.fixtureString.isSecret == false)
        #expect(values.fixtureString.binding.identity == "string")
        #expect(values.fixtureString.binding.type == .string)
        #expect(values.fixtureString.binding.policy == .defaultValue)

        #expect(values.fixtureInt.key.components == ["fixture", "int"])
        #expect(values.fixtureInt.defaultValue == 42)
        #expect(values.fixtureInt.isSecret == false)
        #expect(values.fixtureInt.binding.identity == "int")
        #expect(values.fixtureInt.binding.type == .int)
        #expect(values.fixtureInt.binding.policy == .defaultValue)

        #expect(values.fixtureOptionalDouble.key.components == ["fixture", "optionalDouble"])
        #expect(values.fixtureOptionalDouble.defaultValue == nil)
        #expect(values.fixtureOptionalDouble.isSecret == false)
        #expect(values.fixtureOptionalDouble.binding.identity == "optionalDouble")
        #expect(values.fixtureOptionalDouble.binding.type == .double)
        #expect(values.fixtureOptionalDouble.binding.policy == .optional)

        #expect(values.fixtureSecretToken.key.components == ["fixture", "secretToken"])
        #expect(values.fixtureSecretToken.defaultValue == "secret")
        #expect(values.fixtureSecretToken.isSecret == true)
        #expect(values.fixtureSecretToken.binding.identity == "string")
        #expect(values.fixtureSecretToken.binding.type == .string)
        #expect(values.fixtureSecretToken.binding.policy == .defaultValue)

        #expect(values.fixtureTags.key.components == ["fixture", "tags"])
        #expect(values.fixtureTags.defaultValue == ["a", "b"])
        #expect(values.fixtureTags.isSecret == false)
        #expect(values.fixtureTags.binding.identity == "stringArray")
        #expect(values.fixtureTags.binding.type == .stringArray)
        #expect(values.fixtureTags.binding.policy == .defaultValue)

        #expect(values.fixtureQualifiedBool.key.components == ["fixture", "qualifiedBool"])
        #expect(values.fixtureQualifiedBool.defaultValue == true)
        #expect(values.fixtureQualifiedBool.isSecret == false)
        #expect(values.fixtureQualifiedBool.binding.identity == "bool")
        #expect(values.fixtureQualifiedBool.binding.type == .bool)
        #expect(values.fixtureQualifiedBool.binding.policy == .defaultValue)

        #expect(values.fixtureURL.key.components == ["fixture", "url"])
        #expect(values.fixtureURL.defaultValue == URL(string: "https://example.com")!)
        #expect(values.fixtureURL.isSecret == false)
        #expect(values.fixtureURL.binding.identity == "string(as:URL)")
        #expect(values.fixtureURL.binding.type == .string)
        #expect(values.fixtureURL.binding.policy == .defaultValue)
    }

    @Test("Consumer with @Configuration key path properties initializes with default values")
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

        #expect(consumer.$stringValue.value == "hello")
        #expect(consumer.$optionalDoubleValue.value == nil)
        #expect(consumer.$qualifiedBoolValue.value == true)
    }
}
