//
//  ConfigurationAutomaticFamilyTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Automatic conversions: raw-value enums and `ExpressibleByConfigString` /
/// `ExpressibleByConfigInt` types, scalar and optional.
///
/// Every assertion drives the real upstream watch, so a key wired to the wrong reader emits a
/// different value and fails.
@Suite("Configuration Automatic Family Tests", .tags(.descriptor))
struct ConfigurationAutomaticFamilyTests {
    @Test("ExpressibleByConfigString reads scalar and optional keys")
    func expressibleString() async {
        let values: [String: ConfigValue] = [
            "auto.textValue": .init(.string("live"), isSecret: false),
            "auto.optionalTextValue": .init(.string("live-optional"), isSecret: false),
        ]

        #expect(
            await ParseEmissions.first(AutomaticFamilyKeys.textValue, in: values)
                .isSuccess(TestExpressibleString(configString: "live")!)
        )
        #expect(
            await ParseEmissions.first(AutomaticFamilyKeys.optionalTextValue, in: values)
                .isSuccess(TestExpressibleString(configString: "live-optional"))
        )
    }

    @Test("ExpressibleByConfigInt reads scalar and optional keys")
    func expressibleInt() async {
        let values: [String: ConfigValue] = [
            "auto.integerValue": .init(.int(9), isSecret: false),
            "auto.optionalIntegerValue": .init(.int(8), isSecret: false),
        ]

        #expect(
            await ParseEmissions.first(AutomaticFamilyKeys.integerValue, in: values)
                .isSuccess(TestExpressibleInt(configInt: 9)!)
        )
        #expect(
            await ParseEmissions.first(AutomaticFamilyKeys.optionalIntegerValue, in: values)
                .isSuccess(TestExpressibleInt(configInt: 8))
        )
    }

    @Test("Raw-value enums read scalar and optional keys")
    func rawValues() async {
        let values: [String: ConfigValue] = [
            "auto.textMode": .init(.string("staging"), isSecret: false),
            "auto.optionalTextMode": .init(.string("production"), isSecret: false),
            "auto.integerMode": .init(.int(3), isSecret: false),
            "auto.optionalIntegerMode": .init(.int(1), isSecret: false),
        ]

        #expect(await ParseEmissions.first(AutomaticFamilyKeys.textMode, in: values).isSuccess(.staging))
        #expect(
            await ParseEmissions.first(AutomaticFamilyKeys.optionalTextMode, in: values)
                .isSuccess(.production)
        )
        #expect(await ParseEmissions.first(AutomaticFamilyKeys.integerMode, in: values).isSuccess(.high))
        #expect(
            await ParseEmissions.first(AutomaticFamilyKeys.optionalIntegerMode, in: values)
                .isSuccess(.low)
        )
    }

    @Test("A missing key emits the declared default, or nil for an optional key")
    func absence() async {
        let empty: [String: ConfigValue] = [:]

        #expect(await ParseEmissions.first(AutomaticFamilyKeys.textMode, in: empty).isSuccess(.development))
        #expect(await ParseEmissions.first(AutomaticFamilyKeys.integerMode, in: empty).isSuccess(.low))
        #expect(await ParseEmissions.first(AutomaticFamilyKeys.optionalTextValue, in: empty).isSuccess(nil))
        #expect(await ParseEmissions.first(AutomaticFamilyKeys.optionalIntegerValue, in: empty).isSuccess(nil))
        #expect(await ParseEmissions.first(AutomaticFamilyKeys.optionalTextMode, in: empty).isSuccess(nil))
        #expect(await ParseEmissions.first(AutomaticFamilyKeys.optionalIntegerMode, in: empty).isSuccess(nil))
    }

    @Test("Optional keys declare nil as their default value")
    func optionalDefaults() {
        #expect(AutomaticFamilyKeys.optionalTextValue.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalIntegerValue.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalTextMode.defaultValue == nil)
        #expect(AutomaticFamilyKeys.optionalIntegerMode.defaultValue == nil)
    }

    @Test("An unknown raw value is a conversion failure that names the value")
    func unknownRawValueFails() async throws {
        let values: [String: ConfigValue] = [
            "auto.textMode": .init(.string("qa"), isSecret: false),
            "auto.optionalIntegerMode": .init(.int(7), isSecret: false),
        ]

        let text = try #require(await ParseEmissions.first(AutomaticFamilyKeys.textMode, in: values).failure)
        #expect(text is ConfigurationConversionError)
        #expect(String(describing: text).contains("\"qa\""))

        let integer = try #require(
            await ParseEmissions.first(AutomaticFamilyKeys.optionalIntegerMode, in: values).failure
        )
        #expect(String(describing: integer).contains("\"7\""))
    }

    @Test("A secret key's conversion failure does not reveal the raw value")
    func secretConversionFailureIsMasked() async throws {
        let values: [String: ConfigValue] = [
            "auto.secretMode": .init(.string("hunter2"), isSecret: true)
        ]

        let error = try #require(await ParseEmissions.first(AutomaticFamilyKeys.secretMode, in: values).failure)
        #expect(error is SecretParseError)
        #expect(!String(describing: error).contains("hunter2"))
        #expect(!String(reflecting: error).contains("hunter2"))
        #expect(!error.localizedDescription.contains("hunter2"))
    }
}
