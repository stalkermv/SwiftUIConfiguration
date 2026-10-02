//
//  ConfigurationDescriptorTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing
@testable import SwiftUIConfiguration

@Suite("Configuration Descriptor Tests", .tags(.descriptor))
struct ConfigurationDescriptorTests {
    @Test("Descriptor preserves key path components and context")
    func keyPathAndContextPreservation() {
        let key = ConfigKey(["server", "timeout"], context: ["env": "prod"])
        let descriptor = ConfigurationKey(
            key,
            default: 30,
            binding: ConfigurationBindings.int
        )

        #expect(descriptor.key.components == ["server", "timeout"])
        #expect(descriptor.key.context["env"] == .string("prod"))
        #expect(descriptor.defaultValue == 30)
        #expect(descriptor.isSecret == false)
        #expect(descriptor.binding.identity == "int")
        #expect(descriptor.binding.type == .int)
        #expect(descriptor.binding.policy == .defaultValue)
    }

    @Test("Secret metadata is preserved")
    func secretMetadataPreservation() {
        let descriptor = ConfigurationKey(
            ConfigKey("auth.token"),
            default: "empty",
            isSecret: true,
            binding: ConfigurationBindings.string
        )

        #expect(descriptor.isSecret == true)
        #expect(descriptor.defaultValue == "empty")
        #expect(descriptor.binding.type == .string)
    }

    @Test("Built-in scalar binding identities and policies")
    func scalarBindings() {
        #expect(ConfigurationBindings.string.identity == "string")
        #expect(ConfigurationBindings.string.type == .string)
        #expect(ConfigurationBindings.string.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalString.identity == "optionalString")
        #expect(ConfigurationBindings.optionalString.type == .string)
        #expect(ConfigurationBindings.optionalString.policy == .optional)

        #expect(ConfigurationBindings.int.identity == "int")
        #expect(ConfigurationBindings.int.type == .int)
        #expect(ConfigurationBindings.int.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalInt.identity == "optionalInt")
        #expect(ConfigurationBindings.optionalInt.type == .int)
        #expect(ConfigurationBindings.optionalInt.policy == .optional)

        #expect(ConfigurationBindings.double.identity == "double")
        #expect(ConfigurationBindings.double.type == .double)
        #expect(ConfigurationBindings.double.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalDouble.identity == "optionalDouble")
        #expect(ConfigurationBindings.optionalDouble.type == .double)
        #expect(ConfigurationBindings.optionalDouble.policy == .optional)

        #expect(ConfigurationBindings.bool.identity == "bool")
        #expect(ConfigurationBindings.bool.type == .bool)
        #expect(ConfigurationBindings.bool.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalBool.identity == "optionalBool")
        #expect(ConfigurationBindings.optionalBool.type == .bool)
        #expect(ConfigurationBindings.optionalBool.policy == .optional)
    }

    @Test("Built-in byte and array binding identities and policies")
    func byteAndArrayBindings() {
        #expect(ConfigurationBindings.bytes.identity == "bytes")
        #expect(ConfigurationBindings.bytes.type == .bytes)
        #expect(ConfigurationBindings.bytes.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalBytes.identity == "optionalBytes")
        #expect(ConfigurationBindings.optionalBytes.type == .bytes)
        #expect(ConfigurationBindings.optionalBytes.policy == .optional)

        #expect(ConfigurationBindings.byteChunkArray.identity == "byteChunkArray")
        #expect(ConfigurationBindings.byteChunkArray.type == .byteChunkArray)
        #expect(ConfigurationBindings.byteChunkArray.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalByteChunkArray.identity == "optionalByteChunkArray")
        #expect(ConfigurationBindings.optionalByteChunkArray.type == .byteChunkArray)
        #expect(ConfigurationBindings.optionalByteChunkArray.policy == .optional)

        #expect(ConfigurationBindings.stringArray.identity == "stringArray")
        #expect(ConfigurationBindings.stringArray.type == .stringArray)
        #expect(ConfigurationBindings.stringArray.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalStringArray.identity == "optionalStringArray")
        #expect(ConfigurationBindings.optionalStringArray.type == .stringArray)
        #expect(ConfigurationBindings.optionalStringArray.policy == .optional)

        #expect(ConfigurationBindings.intArray.identity == "intArray")
        #expect(ConfigurationBindings.intArray.type == .intArray)
        #expect(ConfigurationBindings.intArray.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalIntArray.identity == "optionalIntArray")
        #expect(ConfigurationBindings.optionalIntArray.type == .intArray)
        #expect(ConfigurationBindings.optionalIntArray.policy == .optional)

        #expect(ConfigurationBindings.doubleArray.identity == "doubleArray")
        #expect(ConfigurationBindings.doubleArray.type == .doubleArray)
        #expect(ConfigurationBindings.doubleArray.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalDoubleArray.identity == "optionalDoubleArray")
        #expect(ConfigurationBindings.optionalDoubleArray.type == .doubleArray)
        #expect(ConfigurationBindings.optionalDoubleArray.policy == .optional)

        #expect(ConfigurationBindings.boolArray.identity == "boolArray")
        #expect(ConfigurationBindings.boolArray.type == .boolArray)
        #expect(ConfigurationBindings.boolArray.policy == .defaultValue)

        #expect(ConfigurationBindings.optionalBoolArray.identity == "optionalBoolArray")
        #expect(ConfigurationBindings.optionalBoolArray.type == .boolArray)
        #expect(ConfigurationBindings.optionalBoolArray.policy == .optional)
    }

    @Test("Conversion binding factories produce expected identities and types")
    func conversionBindings() {
        let stringConv = ConfigurationBindings.string(as: TestExpressibleString.self)
        #expect(stringConv.type == .string)
        #expect(stringConv.policy == .defaultValue)
        #expect(stringConv.identity == "string(as:TestExpressibleString)")

        let optStringConv = ConfigurationBindings.optionalString(as: TestExpressibleString.self)
        #expect(optStringConv.type == .string)
        #expect(optStringConv.policy == .optional)
        #expect(optStringConv.identity == "optionalString(as:TestExpressibleString)")

        let intConv = ConfigurationBindings.int(as: TestExpressibleInt.self)
        #expect(intConv.type == .int)
        #expect(intConv.policy == .defaultValue)
        #expect(intConv.identity == "int(as:TestExpressibleInt)")

        let optIntConv = ConfigurationBindings.optionalInt(as: TestExpressibleInt.self)
        #expect(optIntConv.type == .int)
        #expect(optIntConv.policy == .optional)
        #expect(optIntConv.identity == "optionalInt(as:TestExpressibleInt)")

        let rawStringConv = ConfigurationBindings.string(as: TestStringEnum.self)
        #expect(rawStringConv.type == .string)
        #expect(rawStringConv.policy == .defaultValue)
        #expect(rawStringConv.identity == "string(as:TestStringEnum)")

        let optRawStringConv = ConfigurationBindings.optionalString(as: TestStringEnum.self)
        #expect(optRawStringConv.type == .string)
        #expect(optRawStringConv.policy == .optional)
        #expect(optRawStringConv.identity == "optionalString(as:TestStringEnum)")

        let rawIntConv = ConfigurationBindings.int(as: TestIntEnum.self)
        #expect(rawIntConv.type == .int)
        #expect(rawIntConv.policy == .defaultValue)
        #expect(rawIntConv.identity == "int(as:TestIntEnum)")

        let optRawIntConv = ConfigurationBindings.optionalInt(as: TestIntEnum.self)
        #expect(optRawIntConv.type == .int)
        #expect(optRawIntConv.policy == .optional)
        #expect(optRawIntConv.identity == "optionalInt(as:TestIntEnum)")
    }

    @Test("Custom binding maintains provided invariants")
    func customBindingInvariants() {
        let customBinding = ConfigurationValueBinding<String>(
            identity: "custom-witness",
            type: .string,
            policy: .defaultValue
        ) { _, _, _, _, _ in }

        #expect(customBinding.identity == "custom-witness")
        #expect(customBinding.type == .string)
        #expect(customBinding.policy == .defaultValue)
    }

    @Test("KeyPath descriptor on ConfigurationValues matches manual descriptor")
    func keyPathDescriptorMatchesManual() {
        let values = ConfigurationValues()
        let macroKey = values.serverTimeout
        let manualKey = ConfigurationKey(
            ConfigKey("server.timeout"),
            default: 30,
            binding: ConfigurationBindings.int
        )

        #expect(macroKey.key.components == manualKey.key.components)
        #expect(macroKey.defaultValue == manualKey.defaultValue)
        #expect(macroKey.isSecret == manualKey.isSecret)
        #expect(macroKey.binding.identity == manualKey.binding.identity)
        #expect(macroKey.binding.type == manualKey.binding.type)
        #expect(macroKey.binding.policy == manualKey.binding.policy)
    }

    @Test("KeyPath initialized Configuration wrapper initializes correctly")
    @MainActor
    func keyPathWrapperInitialization() {
        let wrapper = Configuration(\.serverTimeout)
        #expect(wrapper.wrappedValue == 30)
        switch wrapper.projectedValue.phase {
        case .initial(let val):
            #expect(val == 30)
        default:
            Issue.record("Expected initial phase")
        }
    }
}

extension ConfigurationValues {
    @ConfigurationEntry("server.timeout", default: 30)
    var serverTimeout: ConfigurationKey<Int>

    @ConfigurationEntry("server.name", default: "local")
    var serverName: ConfigurationKey<String>

    @ConfigurationEntry("server.optionalDebug", default: nil)
    var optionalDebug: ConfigurationKey<Bool?>

    @ConfigurationEntry("server.secretKey", default: "top-secret", isSecret: true)
    var secretKey: ConfigurationKey<String>
}

