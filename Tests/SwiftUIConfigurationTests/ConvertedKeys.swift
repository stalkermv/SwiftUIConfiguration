//
//  ConvertedKeys.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

/// Descriptors for the eight converted families, in both their default and optional flavors.
///
/// Each descriptor owns a stable static identity, which is what makes a subscription survive
/// repeated reconciliation.
enum ConvertedKeys {
    // MARK: ExpressibleByConfigString

    static let expressibleString = ConfigurationKey(
        ConfigKey("convert.expressibleString"),
        default: TestExpressibleString(configString: "0")!,
        binding: .string(as: TestExpressibleString.self)
    )

    static let optionalExpressibleString = ConfigurationKey(
        ConfigKey("convert.expressibleString"),
        default: TestExpressibleString?.none,
        binding: .optionalString(as: TestExpressibleString.self)
    )

    static let expressibleStringArray = ConfigurationKey(
        ConfigKey("convert.expressibleStringArray"),
        default: [TestExpressibleString](),
        binding: .stringArray(as: TestExpressibleString.self)
    )

    static let optionalExpressibleStringArray = ConfigurationKey(
        ConfigKey("convert.expressibleStringArray"),
        default: [TestExpressibleString]?.none,
        binding: .optionalStringArray(as: TestExpressibleString.self)
    )

    // MARK: RawRepresentable<String>

    static let rawString = ConfigurationKey(
        ConfigKey("convert.rawString"),
        default: TestStringEnum.development,
        binding: .string(rawRepresentable: TestStringEnum.self)
    )

    static let optionalRawString = ConfigurationKey(
        ConfigKey("convert.rawString"),
        default: TestStringEnum?.none,
        binding: .optionalString(rawRepresentable: TestStringEnum.self)
    )

    static let rawStringArray = ConfigurationKey(
        ConfigKey("convert.rawStringArray"),
        default: [TestStringEnum](),
        binding: .stringArray(rawRepresentable: TestStringEnum.self)
    )

    static let optionalRawStringArray = ConfigurationKey(
        ConfigKey("convert.rawStringArray"),
        default: [TestStringEnum]?.none,
        binding: .optionalStringArray(rawRepresentable: TestStringEnum.self)
    )

    // MARK: ExpressibleByConfigInt

    static let expressibleInt = ConfigurationKey(
        ConfigKey("convert.expressibleInt"),
        default: TestExpressibleInt(configInt: 0)!,
        binding: .int(as: TestExpressibleInt.self)
    )

    static let optionalExpressibleInt = ConfigurationKey(
        ConfigKey("convert.expressibleInt"),
        default: TestExpressibleInt?.none,
        binding: .optionalInt(as: TestExpressibleInt.self)
    )

    static let expressibleIntArray = ConfigurationKey(
        ConfigKey("convert.expressibleIntArray"),
        default: [TestExpressibleInt](),
        binding: .intArray(as: TestExpressibleInt.self)
    )

    static let optionalExpressibleIntArray = ConfigurationKey(
        ConfigKey("convert.expressibleIntArray"),
        default: [TestExpressibleInt]?.none,
        binding: .optionalIntArray(as: TestExpressibleInt.self)
    )

    // MARK: RawRepresentable<Int>

    static let rawInt = ConfigurationKey(
        ConfigKey("convert.rawInt"),
        default: TestIntEnum.low,
        binding: .int(rawRepresentable: TestIntEnum.self)
    )

    static let optionalRawInt = ConfigurationKey(
        ConfigKey("convert.rawInt"),
        default: TestIntEnum?.none,
        binding: .optionalInt(rawRepresentable: TestIntEnum.self)
    )

    static let rawIntArray = ConfigurationKey(
        ConfigKey("convert.rawIntArray"),
        default: [TestIntEnum](),
        binding: .intArray(rawRepresentable: TestIntEnum.self)
    )

    static let optionalRawIntArray = ConfigurationKey(
        ConfigKey("convert.rawIntArray"),
        default: [TestIntEnum]?.none,
        binding: .optionalIntArray(rawRepresentable: TestIntEnum.self)
    )
}

extension ConfigurationValues {
    @ConfigurationEntry
    var serverTimeout: ConfigurationKey<Int> =
        .init("server.timeout", default: 30)

    @ConfigurationEntry
    var serverName: ConfigurationKey<String> =
        .init("server.name", default: "local")

    @ConfigurationEntry
    var optionalDebug: ConfigurationKey<Bool?> =
        .init("server.optionalDebug", default: nil)

    @ConfigurationEntry
    var secretKey: ConfigurationKey<String> =
        .init("server.secretKey", default: "top-secret", isSecret: true)
}
