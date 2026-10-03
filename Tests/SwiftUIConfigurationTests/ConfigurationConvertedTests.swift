//
//  ConfigurationConvertedTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Converted-family coverage: all eight families, both policies, and a dual conformer.
@Suite("Configuration Converted Tests", .tags(.descriptor))
struct ConfigurationConvertedTests {
    @Test("Converted forms read through a real watch for all eight families")
    func convertedFormsWatch() async throws {
        let values: [String: ConfigValue] = [
            "convert.expressibleString": ConfigValue(.string("5"), isSecret: false),
            "convert.rawString": ConfigValue(.string("production"), isSecret: false),
            "convert.expressibleInt": ConfigValue(.int(9), isSecret: false),
            "convert.rawInt": ConfigValue(.int(3), isSecret: false),
            "convert.expressibleStringArray": ConfigValue(
                .stringArray(["1", "2"]),
                isSecret: false
            ),
            "convert.rawStringArray": ConfigValue(
                .stringArray(["production", "staging"]),
                isSecret: false
            ),
            "convert.expressibleIntArray": ConfigValue(.intArray([3, 4]), isSecret: false),
            "convert.rawIntArray": ConfigValue(.intArray([1, 3]), isSecret: false),
        ]

        let reader = ConfigReader(
            provider: InMemoryProvider(
                values: Dictionary(
                    uniqueKeysWithValues: values.map {
                        (AbsoluteConfigKey(stringLiteral: $0.key), $0.value)
                    }
                )
            )
        )

        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.expressibleString,
                reader: reader
            ).isEmitting(try #require(TestExpressibleString(configString: "5")))
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.rawString,
                reader: reader
            ).isEmitting(TestStringEnum.production)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.expressibleInt,
                reader: reader
            ).isEmitting(try #require(TestExpressibleInt(configInt: 9)))
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.rawInt,
                reader: reader
            ).isEmitting(TestIntEnum.high)
        )
        let expectedExpressibleStringArray: [TestExpressibleString] = [
            try #require(TestExpressibleString(configString: "1")),
            try #require(TestExpressibleString(configString: "2")),
        ]
        let expectedExpressibleIntArray: [TestExpressibleInt] = [
            try #require(TestExpressibleInt(configInt: 3)),
            try #require(TestExpressibleInt(configInt: 4)),
        ]
        let expectedRawIntArray: [TestIntEnum] = [TestIntEnum.low, TestIntEnum.high]
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.expressibleStringArray,
                reader: reader
            ).isEmitting(expectedExpressibleStringArray)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.rawStringArray,
                reader: reader
            ).isEmitting([TestStringEnum.production, TestStringEnum.staging])
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.expressibleIntArray,
                reader: reader
            ).isEmitting(expectedExpressibleIntArray)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.rawIntArray,
                reader: reader
            ).isEmitting(expectedRawIntArray)
        )
    }

    @Test("Converted optional forms report absence as nil")
    func convertedOptionalFormsWatch() async throws {
        let reader = ConfigReader(provider: InMemoryProvider(values: [:]))

        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.optionalRawString,
                reader: reader
            ).isEmitting(nil)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor: ConvertedKeys.optionalExpressibleIntArray,
                reader: reader
            ).isEmitting(nil)
        )
    }

    @Test("A dual conformer selects semantics by label, and both forms compile")
    func dualConformerSelectsByLabel() async throws {
        let values: [String: ConfigValue] = [
            "convert.dual": ConfigValue(.string("first"), isSecret: false)
        ]
        let reader = ConfigReader(
            provider: InMemoryProvider(
                values: [
                    AbsoluteConfigKey(stringLiteral: "convert.dual"): ConfigValue(
                        .string("first"), isSecret: false)
                ]
            )
        )

        // `rawRepresentable:` performs a raw-value round trip.
        let viaRaw = ConfigurationKey(
            ConfigKey("convert.dual"),
            default: TestDualConformer.other,
            binding: .string(rawRepresentable: TestDualConformer.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(descriptor: viaRaw, reader: reader)
                .isEmitting(TestDualConformer.first)
        )

        // `as:` parses the description, which this type defines differently.
        let viaExpressible = ConfigurationKey(
            ConfigKey("convert.dual"),
            default: TestDualConformer.other,
            binding: .string(as: TestDualConformer.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(descriptor: viaExpressible, reader: reader)
                .isEmitting(TestDualConformer(expressible: "raw-value"))
        )

        #expect(values.count == 1)
    }

    @Test("A custom watch binding is accepted by the descriptor")
    func customBindingIsAccepted() {
        let customBinding = ConfigurationValueBinding<String> { _, _, _, _, _ in }
        let descriptor = ConfigurationKey(
            ConfigKey("custom.binding"),
            default: "fallback",
            binding: customBinding
        )

        #expect(descriptor.defaultValue == "fallback")
    }

    @Test("KeyPath descriptor on ConfigurationValues matches an equivalent manual descriptor")
    func keyPathDescriptorMatchesManual() {
        let values = ConfigurationValues()
        let macroKey = values.serverTimeout
        let manualKey = ConfigurationKey(ConfigKey("server.timeout"), default: 30)

        #expect(macroKey.key.components == manualKey.key.components)
        #expect(macroKey.defaultValue == manualKey.defaultValue)
        #expect(macroKey.isSecret == manualKey.isSecret)
    }

    @Test("Macro-declared descriptors keep one identity across repeated access")
    func macroDescriptorIdentityIsStable() {
        let values = ConfigurationValues()

        // The macro stores each descriptor in a static peer, so repeated evaluation through
        // the key path returns the very same contract and never restarts a subscription.
        let first = values.serverTimeout
        let second = values.serverTimeout
        let third = ConfigurationValues()[keyPath: \.serverTimeout]

        #expect(first === second)
        #expect(second === third)
    }

    @Test("KeyPath-initialized wrapper exposes the declared default immediately")
    @MainActor
    func keyPathWrapperInitialization() {
        let wrapper = Configuration(\.serverTimeout)

        #expect(wrapper.wrappedValue == 30)
        #expect(wrapper.projectedValue.value == 30)
        #expect(wrapper.projectedValue.lastUpdate == nil)
        #expect(wrapper.projectedValue.error == nil)

        if case .initial = wrapper.projectedValue.phase {
        } else {
            Issue.record("Expected the initial phase before any emission")
        }
    }
}
