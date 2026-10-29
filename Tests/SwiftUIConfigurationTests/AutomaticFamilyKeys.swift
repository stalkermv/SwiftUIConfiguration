//
//  AutomaticFamilyKeys.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

// Descriptors for the sixteen automatic construction families, built through the constrained
// initializers alone — no explicit `binding:` — with the exact positive declarations P4 names.
//
// Each descriptor owns a stable static identity, which is what lets it stand in for a
// macro-declared entry in a subscription.

// MARK: ExpressibleByConfigString

enum AutomaticFamilyKeys {
    static let textValue = ConfigurationKey<TestExpressibleString>(
        "auto.textValue",
        default: TestExpressibleString(configString: "seed")!
    )

    static let optionalTextValue: ConfigurationKey<TestExpressibleString?> =
        .init("auto.optionalTextValue")

    static let textValues = ConfigurationKey<[TestExpressibleString]>(
        "auto.textValues",
        default: []
    )

    static let optionalTextValues: ConfigurationKey<[TestExpressibleString]?> =
        .init("auto.optionalTextValues")

    // MARK: ExpressibleByConfigInt

    static let integerValue = ConfigurationKey<TestExpressibleInt>(
        "auto.integerValue",
        default: TestExpressibleInt(configInt: 0)!
    )

    static let optionalIntegerValue: ConfigurationKey<TestExpressibleInt?> =
        .init("auto.optionalIntegerValue")

    static let integerValues = ConfigurationKey<[TestExpressibleInt]>(
        "auto.integerValues",
        default: []
    )

    static let optionalIntegerValues: ConfigurationKey<[TestExpressibleInt]?> =
        .init("auto.optionalIntegerValues")

    // MARK: RawRepresentable<String>

    static let textMode = ConfigurationKey<TestStringEnum>(
        "auto.textMode",
        default: TestStringEnum.development
    )

    static let optionalTextMode: ConfigurationKey<TestStringEnum?> =
        .init("auto.optionalTextMode")

    static let textModes = ConfigurationKey<[TestStringEnum]>(
        "auto.textModes",
        default: []
    )

    static let optionalTextModes: ConfigurationKey<[TestStringEnum]?> =
        .init("auto.optionalTextModes")

    // MARK: RawRepresentable<Int>

    static let integerMode = ConfigurationKey<TestIntEnum>(
        "auto.integerMode",
        default: TestIntEnum.low
    )

    static let optionalIntegerMode: ConfigurationKey<TestIntEnum?> =
        .init("auto.optionalIntegerMode")

    static let integerModes = ConfigurationKey<[TestIntEnum]>(
        "auto.integerModes",
        default: []
    )

    static let optionalIntegerModes: ConfigurationKey<[TestIntEnum]?> =
        .init("auto.optionalIntegerModes")
}