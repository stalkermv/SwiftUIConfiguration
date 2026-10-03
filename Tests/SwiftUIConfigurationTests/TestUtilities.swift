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

/// A type conforming to both conversion protocols, each of which converts it differently.
///
/// `as:` uses `ExpressibleByConfigString`, which here parses the description; `rawRepresentable:`
/// uses `RawRepresentable`, which round-trips the raw value. Keeping the two conversions
/// observably different is what makes the dual-conformance test meaningful: if both labels
/// resolved to the same overload, the test could not tell them apart.
enum TestDualConformer: String, ExpressibleByConfigString, Sendable, Equatable {
    case first = "first"
    case second = "second"
    case other = "raw-value"

    /// Parses an upstream string, deliberately resolving differently from the raw value.
    ///
    /// `"first"` is not a raw value of this type, so the protocol path falls back to the case
    /// whose description matches, which is `.other`. That divergence from `rawRepresentable:`
    /// is exactly what the dual-conformance test asserts.
    init(expressible: String) {
        self = .other
    }

    init?(configString: String) {
        self = .other
    }

    var description: String { rawValue }
}

struct TestCustomError: Error, Sendable, Equatable {
    let message: String
}

// MARK: - Reusable Test Keys

enum TestKeys {
    static let stringKey = ConfigurationKey(
        ConfigKey("test.string"),
        default: "default"
    )

    static let optionalStringKey = ConfigurationKey(
        ConfigKey("test.optional.string"),
        default: nil as String?
    )

    static let intKey = ConfigurationKey(
        ConfigKey("test.int"),
        default: 42
    )

    static let optionalIntKey = ConfigurationKey(
        ConfigKey("test.optional.int"),
        default: nil as Int?
    )

    static let doubleKey = ConfigurationKey(
        ConfigKey("test.double"),
        default: 3.14
    )

    static let optionalDoubleKey = ConfigurationKey(
        ConfigKey("test.optional.double"),
        default: nil as Double?
    )

    static let boolKey = ConfigurationKey(
        ConfigKey("test.bool"),
        default: false
    )

    static let optionalBoolKey = ConfigurationKey(
        ConfigKey("test.optional.bool"),
        default: nil as Bool?
    )

    static let bytesKey = ConfigurationKey(
        ConfigKey("test.bytes"),
        default: [1, 2, 3] as [UInt8]
    )

    static let optionalBytesKey = ConfigurationKey(
        ConfigKey("test.optional.bytes"),
        default: nil as [UInt8]?
    )

    static let byteChunkArrayKey = ConfigurationKey(
        ConfigKey("test.bytechunk.array"),
        default: [[1, 2], [3, 4]] as [[UInt8]]
    )

    static let optionalByteChunkArrayKey = ConfigurationKey(
        ConfigKey("test.optional.bytechunk.array"),
        default: nil as [[UInt8]]?
    )

    static let stringArrayKey = ConfigurationKey(
        ConfigKey("test.string.array"),
        default: ["a", "b"]
    )

    static let optionalStringArrayKey = ConfigurationKey(
        ConfigKey("test.optional.string.array"),
        default: nil as [String]?
    )

    static let intArrayKey = ConfigurationKey(
        ConfigKey("test.int.array"),
        default: [10, 20]
    )

    static let optionalIntArrayKey = ConfigurationKey(
        ConfigKey("test.optional.int.array"),
        default: nil as [Int]?
    )

    static let doubleArrayKey = ConfigurationKey(
        ConfigKey("test.double.array"),
        default: [1.1, 2.2]
    )

    static let optionalDoubleArrayKey = ConfigurationKey(
        ConfigKey("test.optional.double.array"),
        default: nil as [Double]?
    )

    static let boolArrayKey = ConfigurationKey(
        ConfigKey("test.bool.array"),
        default: [true, false]
    )

    static let optionalBoolArrayKey = ConfigurationKey(
        ConfigKey("test.optional.bool.array"),
        default: nil as [Bool]?
    )

    static let secretKey = ConfigurationKey(
        ConfigKey("test.secret"),
        default: "secret-default",
        isSecret: true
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
            createInMemoryProvider(values: secondary),
        ])
    }
}
