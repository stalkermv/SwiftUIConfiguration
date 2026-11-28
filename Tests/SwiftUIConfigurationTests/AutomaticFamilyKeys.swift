//
//  AutomaticFamilyKeys.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

/// Descriptors for the automatic conversions (raw-value enums and `ExpressibleByConfig*` types),
/// built without an explicit binding or parser.
enum AutomaticFamilyKeys {
    static let textValue = ConfigurationKey<TestExpressibleString>(
        "auto.textValue",
        default: TestExpressibleString(configString: "seed")!
    )

    static let optionalTextValue: ConfigurationKey<TestExpressibleString?> =
        .init("auto.optionalTextValue")

    static let integerValue = ConfigurationKey<TestExpressibleInt>(
        "auto.integerValue",
        default: TestExpressibleInt(configInt: 0)!
    )

    static let optionalIntegerValue: ConfigurationKey<TestExpressibleInt?> =
        .init("auto.optionalIntegerValue")

    static let textMode = ConfigurationKey<TestStringEnum>(
        "auto.textMode",
        default: TestStringEnum.development
    )

    static let optionalTextMode: ConfigurationKey<TestStringEnum?> =
        .init("auto.optionalTextMode")

    static let integerMode = ConfigurationKey<TestIntEnum>(
        "auto.integerMode",
        default: TestIntEnum.low
    )

    static let optionalIntegerMode: ConfigurationKey<TestIntEnum?> =
        .init("auto.optionalIntegerMode")

    static let secretMode = ConfigurationKey<TestStringEnum>(
        "auto.secretMode",
        default: TestStringEnum.development,
        isSecret: true
    )
}
