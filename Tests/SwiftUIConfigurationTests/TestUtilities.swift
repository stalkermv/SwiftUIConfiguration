//
//  TestUtilities.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import SwiftUI
import Testing
@testable import SwiftUIConfiguration

// MARK: - Test Tags

extension Tag {
    @Tag static var descriptor: Self
    @Tag static var storage: Self
    @Tag static var environment: Self
    @Tag static var providers: Self
    @Tag static var security: Self
    @Tag static var integration: Self
    @Tag static var types: Self
}

// MARK: - Test Custom Types

enum TestStringEnum: String, Sendable, Equatable {
    case development
    case staging
    case production
}

enum TestIntEnum: Int, Sendable, Equatable {
    case low = 1
    case medium = 2
    case high = 3
}

struct TestExpressibleString: ExpressibleByConfigString, Sendable, Equatable {
    let configString: String

    var description: String {
        configString
    }

    init?(configString: String) {
        self.configString = configString
    }
}

struct TestExpressibleInt: ExpressibleByConfigInt, Sendable, Equatable {
    let configInt: Int

    var description: String {
        "\(configInt)"
    }

    init?(configInt: Int) {
        self.configInt = configInt
    }
}

struct TestCustomError: Error, Sendable, Equatable {
    let message: String
}

// MARK: - Reusable Test Keys

enum TestKeys {
    static let stringKey = ConfigurationKey(
        ConfigKey("test.string"),
        default: "default",
        binding: ConfigurationBindings.string
    )

    static let optionalStringKey = ConfigurationKey(
        ConfigKey("test.optional.string"),
        default: nil,
        binding: ConfigurationBindings.optionalString
    )

    static let intKey = ConfigurationKey(
        ConfigKey("test.int"),
        default: 42,
        binding: ConfigurationBindings.int
    )

    static let optionalIntKey = ConfigurationKey(
        ConfigKey("test.optional.int"),
        default: nil,
        binding: ConfigurationBindings.optionalInt
    )

    static let doubleKey = ConfigurationKey(
        ConfigKey("test.double"),
        default: 3.14,
        binding: ConfigurationBindings.double
    )

    static let optionalDoubleKey = ConfigurationKey(
        ConfigKey("test.optional.double"),
        default: nil,
        binding: ConfigurationBindings.optionalDouble
    )

    static let boolKey = ConfigurationKey(
        ConfigKey("test.bool"),
        default: false,
        binding: ConfigurationBindings.bool
    )

    static let optionalBoolKey = ConfigurationKey(
        ConfigKey("test.optional.bool"),
        default: nil,
        binding: ConfigurationBindings.optionalBool
    )

    static let bytesKey = ConfigurationKey(
        ConfigKey("test.bytes"),
        default: [1, 2, 3] as [UInt8],
        binding: ConfigurationBindings.bytes
    )

    static let optionalBytesKey = ConfigurationKey(
        ConfigKey("test.optional.bytes"),
        default: nil as [UInt8]?,
        binding: ConfigurationBindings.optionalBytes
    )

    static let byteChunkArrayKey = ConfigurationKey(
        ConfigKey("test.bytechunk.array"),
        default: [[1, 2], [3, 4]] as [[UInt8]],
        binding: ConfigurationBindings.byteChunkArray
    )

    static let optionalByteChunkArrayKey = ConfigurationKey(
        ConfigKey("test.optional.bytechunk.array"),
        default: nil as [[UInt8]]?,
        binding: ConfigurationBindings.optionalByteChunkArray
    )

    static let stringArrayKey = ConfigurationKey(
        ConfigKey("test.string.array"),
        default: ["a", "b"],
        binding: ConfigurationBindings.stringArray
    )

    static let optionalStringArrayKey = ConfigurationKey(
        ConfigKey("test.optional.string.array"),
        default: nil,
        binding: ConfigurationBindings.optionalStringArray
    )

    static let intArrayKey = ConfigurationKey(
        ConfigKey("test.int.array"),
        default: [10, 20],
        binding: ConfigurationBindings.intArray
    )

    static let optionalIntArrayKey = ConfigurationKey(
        ConfigKey("test.optional.int.array"),
        default: nil,
        binding: ConfigurationBindings.optionalIntArray
    )

    static let doubleArrayKey = ConfigurationKey(
        ConfigKey("test.double.array"),
        default: [1.1, 2.2],
        binding: ConfigurationBindings.doubleArray
    )

    static let optionalDoubleArrayKey = ConfigurationKey(
        ConfigKey("test.optional.double.array"),
        default: nil,
        binding: ConfigurationBindings.optionalDoubleArray
    )

    static let boolArrayKey = ConfigurationKey(
        ConfigKey("test.bool.array"),
        default: [true, false],
        binding: ConfigurationBindings.boolArray
    )

    static let optionalBoolArrayKey = ConfigurationKey(
        ConfigKey("test.optional.bool.array"),
        default: nil,
        binding: ConfigurationBindings.optionalBoolArray
    )

    static let secretKey = ConfigurationKey(
        ConfigKey("test.secret"),
        default: "secret-default",
        isSecret: true,
        binding: ConfigurationBindings.string
    )
}

// MARK: - Test Helpers

enum TestHelpers {
    static func createInMemoryProvider(values: [String: ConfigValue]) -> InMemoryProvider {
        let mapped = Dictionary(
            uniqueKeysWithValues: values.map { key, value in
                (AbsoluteConfigKey(stringLiteral: key), value)
            }
        )
        return InMemoryProvider(values: mapped)
    }

    static func createConfigReader(values: [String: ConfigValue]) -> ConfigReader {
        ConfigReader(provider: createInMemoryProvider(values: values))
    }

    static func createMultiProviderReader(
        primary: [String: ConfigValue],
        secondary: [String: ConfigValue]
    ) -> ConfigReader {
        ConfigReader(providers: [
            createInMemoryProvider(values: primary),
            createInMemoryProvider(values: secondary)
        ])
    }
}
