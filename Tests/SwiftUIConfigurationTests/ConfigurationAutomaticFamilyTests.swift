//
//  ConfigurationAutomaticFamilyTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Coverage for the sixteen automatic construction families.
///
/// Every descriptor here is built through a constrained initializer with no explicit `binding:`,
/// and every assertion drives the real upstream watch rather than reading a self-reported label:
/// a family wired to the wrong upstream method emits a different type or value and fails.
@Suite("Configuration Automatic Family Tests", .tags(.descriptor))
struct ConfigurationAutomaticFamilyTests {
    // MARK: ExpressibleByConfigString

    @Test("ExpressibleByConfigString reads all four shapes")
    func expressibleStringFamilies() async {
        let values: [String: ConfigValue] = [
            "auto.textValue": .init(.string("live"), isSecret: false),
            "auto.optionalTextValue": .init(.string("live-optional"), isSecret: false),
            "auto.textValues": .init(.stringArray(["a", "b"]), isSecret: false),
            "auto.optionalTextValues": .init(.stringArray(["c"]), isSecret: false),
        ]

        #expect(
            await Self.first(AutomaticFamilyKeys.textValue, in: values)
                .isEmitting(TestExpressibleString(configString: "live")!)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextValue, in: values)
                .isEmitting(TestExpressibleString(configString: "live-optional"))
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.textValues, in: values)
                .isEmitting([
                    TestExpressibleString(configString: "a")!,
                    TestExpressibleString(configString: "b")!,
                ])
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextValues, in: values)
                .isEmitting([TestExpressibleString(configString: "c")!])
        )
    }

    // MARK: ExpressibleByConfigInt

    @Test("ExpressibleByConfigInt reads all four shapes")
    func expressibleIntFamilies() async {
        let values: [String: ConfigValue] = [
            "auto.integerValue": .init(.int(9), isSecret: false),
            "auto.optionalIntegerValue": .init(.int(8), isSecret: false),
            "auto.integerValues": .init(.intArray([1, 2]), isSecret: false),
            "auto.optionalIntegerValues": .init(.intArray([3]), isSecret: false),
        ]

        #expect(
            await Self.first(AutomaticFamilyKeys.integerValue, in: values)
                .isEmitting(TestExpressibleInt(configInt: 9)!)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerValue, in: values)
                .isEmitting(TestExpressibleInt(configInt: 8))
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.integerValues, in: values)
                .isEmitting([
                    TestExpressibleInt(configInt: 1)!,
                    TestExpressibleInt(configInt: 2)!,
                ])
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerValues, in: values)
                .isEmitting([TestExpressibleInt(configInt: 3)!])
        )
    }

    // MARK: RawRepresentable<String>

    @Test("RawRepresentable<String> reads all four shapes")
    func rawStringFamilies() async {
        let values: [String: ConfigValue] = [
            "auto.textMode": .init(.string("staging"), isSecret: false),
            "auto.optionalTextMode": .init(.string("production"), isSecret: false),
            "auto.textModes": .init(.stringArray(["development", "production"]), isSecret: false),
            "auto.optionalTextModes": .init(.stringArray(["staging"]), isSecret: false),
        ]

        #expect(await Self.first(AutomaticFamilyKeys.textMode, in: values).isEmitting(.staging))
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextMode, in: values).isEmitting(.production)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.textModes, in: values)
                .isEmitting([TestStringEnum.development, TestStringEnum.production])
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextModes, in: values).isEmitting([.staging])
        )
    }

    // MARK: RawRepresentable<Int>

    @Test("RawRepresentable<Int> reads all four shapes")
    func rawIntFamilies() async {
        let values: [String: ConfigValue] = [
            "auto.integerMode": .init(.int(3), isSecret: false),
            "auto.optionalIntegerMode": .init(.int(1), isSecret: false),
            "auto.integerModes": .init(.intArray([1, 2, 3]), isSecret: false),
            "auto.optionalIntegerModes": .init(.intArray([3, 1]), isSecret: false),
        ]

        #expect(await Self.first(AutomaticFamilyKeys.integerMode, in: values).isEmitting(.high))
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerMode, in: values).isEmitting(.low)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.integerModes, in: values)
                .isEmitting([TestIntEnum.low, TestIntEnum.medium, TestIntEnum.high])
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerModes, in: values)
                .isEmitting([TestIntEnum.high, TestIntEnum.low])
        )
    }

    // MARK: Canonical optional absence

    @Test("Canonical optional families report absence as nil on every shape")
    func canonicalOptionalAbsence() async {
        // A reader with no values at all: absence, not a wrong-type read, is what these assert.
        let empty: [String: ConfigValue] = [:]

        #expect(await Self.first(AutomaticFamilyKeys.optionalTextValue, in: empty).isEmitting(nil))
        #expect(await Self.first(AutomaticFamilyKeys.optionalIntegerValue, in: empty).isEmitting(nil))
        #expect(await Self.first(AutomaticFamilyKeys.optionalTextMode, in: empty).isEmitting(nil))
        #expect(await Self.first(AutomaticFamilyKeys.optionalIntegerMode, in: empty).isEmitting(nil))
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextValues, in: empty).isEmitting(nil)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerValues, in: empty).isEmitting(nil)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextModes, in: empty).isEmitting(nil)
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerModes, in: empty).isEmitting(nil)
        )
    }

    @Test("Canonical optional families report an empty array as an empty array")
    func canonicalOptionalEmptyArray() async {
        // A present-but-empty array is a real value and must not collapse into nil.
        let values: [String: ConfigValue] = [
            "auto.optionalTextValues": .init(.stringArray([]), isSecret: false),
            "auto.optionalIntegerValues": .init(.intArray([]), isSecret: false),
            "auto.optionalTextModes": .init(.stringArray([]), isSecret: false),
            "auto.optionalIntegerModes": .init(.intArray([]), isSecret: false),
        ]

        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextValues, in: values)
                .isEmitting([TestExpressibleString]())
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerValues, in: values)
                .isEmitting([TestExpressibleInt]())
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalTextModes, in: values)
                .isEmitting([TestStringEnum]())
        )
        #expect(
            await Self.first(AutomaticFamilyKeys.optionalIntegerModes, in: values)
                .isEmitting([TestIntEnum]())
        )
    }

    @Test("Canonical optional families declare nil as their default value")
    func canonicalOptionalDefaults() {
        // Absence is nil from the descriptor's own contract, not only after a watch runs.
        #expect(AutomaticFamilyKeys.optionalTextValue.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalIntegerValue.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalTextMode.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalIntegerMode.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalTextValues.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalIntegerValues.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalTextModes.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalIntegerModes.defaultValue == nil)
    }

    private static func first<Value: Sendable & Equatable>(
        _ descriptor: ConfigurationKey<Value>,
        in values: [String: ConfigValue]
    ) async -> FirstEmission<Value> {
        await ConfigurationDescriptorTests.firstEmission(descriptor, in: values)
    }
}