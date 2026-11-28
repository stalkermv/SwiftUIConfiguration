//
//  ConfigurationValue.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 28.11.2026.
//

import Configuration
import Foundation

/// A callback that receives each value, or error, a watch produces.
///
/// Throwing from the callback ends the watch.
public typealias ConfigurationYield<Value: Sendable> =
    @Sendable (Result<Value, any Error>) async throws -> Void

/// A type that a ``ConfigurationKey`` can hold.
///
/// The library provides conformances for `String`, `Int`, `Double`, `Bool`, arrays of them,
/// `[UInt8]`, `[[UInt8]]`, `URL`, `UUID`, `Date` and `Duration`. Raw-value enums and types that
/// conform to `ExpressibleByConfigString` or `ExpressibleByConfigInt` conform with a single line:
///
/// ```swift
/// enum Mode: String, ConfigurationValue {
///     case compact, expanded
/// }
/// ```
///
/// A raw value that does not convert (for example `"wide"` for `Mode`) is reported as a failure.
///
/// For any other type, use a `parse:` initializer on ``ConfigurationKey``. Implement
/// `_watch(_:forKey:isSecret:yield:)` yourself only for a type that needs its own way of
/// reading.
public protocol ConfigurationValue: Sendable {
    /// Watches the value for `key`, reporting `nil` when the key is missing.
    static func _watch(
        _ reader: ConfigReader,
        forKey key: ConfigKey,
        isSecret: Bool,
        yield: @escaping ConfigurationYield<Self?>
    ) async throws
}

/// A type that can be the element of an array ``ConfigurationValue``.
///
/// `String`, `Int`, `Double`, `Bool`, `UInt8` (so `[UInt8]` reads bytes) and `[UInt8]` (so
/// `[[UInt8]]` reads byte chunks) conform.
public protocol ConfigurationArrayElement: Sendable {
    /// Watches an array of this element for `key`, reporting `nil` when the key is missing.
    static func _watchArray(
        _ reader: ConfigReader,
        forKey key: ConfigKey,
        isSecret: Bool,
        yield: @escaping ConfigurationYield<[Self]?>
    ) async throws
}

/// Forwards every element of an upstream update sequence as a successful emission.
func forward<Value: Sendable>(
    _ updates: some AsyncSequence<Value, Never>,
    to yield: ConfigurationYield<Value>
) async throws {
    for await value in updates {
        try Task.checkCancellation()
        try await yield(.success(value))
    }
}

// MARK: - Built-in values

extension String: ConfigurationValue, ConfigurationArrayElement {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<String?>
    ) async throws {
        try await reader.watchString(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }

    public static func _watchArray(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[String]?>
    ) async throws {
        try await reader.watchStringArray(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }
}

extension Int: ConfigurationValue, ConfigurationArrayElement {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Int?>
    ) async throws {
        try await reader.watchInt(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }

    public static func _watchArray(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[Int]?>
    ) async throws {
        try await reader.watchIntArray(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }
}

extension Double: ConfigurationValue, ConfigurationArrayElement {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Double?>
    ) async throws {
        try await reader.watchDouble(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }

    public static func _watchArray(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[Double]?>
    ) async throws {
        try await reader.watchDoubleArray(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }
}

extension Bool: ConfigurationValue, ConfigurationArrayElement {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Bool?>
    ) async throws {
        try await reader.watchBool(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }

    public static func _watchArray(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[Bool]?>
    ) async throws {
        try await reader.watchBoolArray(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }
}

extension UInt8: ConfigurationArrayElement {
    public static func _watchArray(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[UInt8]?>
    ) async throws {
        try await reader.watchBytes(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }
}

extension Array: ConfigurationArrayElement where Element == UInt8 {
    public static func _watchArray(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[[UInt8]]?>
    ) async throws {
        try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret) { try await forward($0, to: yield) }
    }
}

// Swift allows a single conditional conformance of `Array` to a protocol, so every array kind
// goes through its element.
extension Array: ConfigurationValue where Element: ConfigurationArrayElement {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<[Element]?>
    ) async throws {
        try await Element._watchArray(reader, forKey: key, isSecret: isSecret, yield: yield)
    }
}
