import Configuration
import Foundation

extension ConfigurationValue where Self: RawRepresentable, RawValue: ConfigurationValue {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Self?>
    ) async throws {
        try await RawValue._watch(reader, forKey: key, isSecret: isSecret) { result in
            try await yield(try converted(result, isSecret: isSecret, Self.init(rawValue:)))
        }
    }
}

extension ConfigurationValue where Self: ExpressibleByConfigString {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Self?>
    ) async throws {
        try await String._watch(reader, forKey: key, isSecret: isSecret) { result in
            try await yield(try converted(result, isSecret: isSecret, Self.init(configString:)))
        }
    }
}

extension ConfigurationValue where Self: ExpressibleByConfigInt {
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Self?>
    ) async throws {
        try await Int._watch(reader, forKey: key, isSecret: isSecret) { result in
            try await yield(try converted(result, isSecret: isSecret, Self.init(configInt:)))
        }
    }
}

extension URL: ConfigurationValue {}
extension UUID: ConfigurationValue {}
extension Date: ConfigurationValue {
    /// Reads an ISO 8601 string.
    ///
    /// Newer swift-configuration versions also read a Unix timestamp, which would make both
    /// default `_watch` implementations apply. Naming the string reading here keeps one
    /// behaviour on every supported version.
    public static func _watch(
        _ reader: ConfigReader, forKey key: ConfigKey, isSecret: Bool,
        yield: @escaping ConfigurationYield<Date?>
    ) async throws {
        try await String._watch(reader, forKey: key, isSecret: isSecret) { result in
            try await yield(try converted(result, isSecret: isSecret, Date.init(configString:)))
        }
    }
}
extension Duration: ConfigurationValue {}

/// Converts a present raw value with a failable initializer.
///
/// A missing value stays `nil`; a value the initializer rejects becomes a failure.
func converted<Raw, Value>(
    _ result: Result<Raw?, any Error>,
    isSecret: Bool,
    _ make: (Raw) -> Value?
) throws -> Result<Value?, any Error> {
    try parsed(result, isSecret: isSecret) { raw in
        guard let value = make(raw) else {
            throw ConfigurationConversionError(rawValue: raw, type: Value.self)
        }
        return value
    }
}

/// Parses a present raw value, masking the error for secret keys.
///
/// A parser that throws `CancellationError` ends the watch: the error is rethrown instead of
/// being reported.
func parsed<Raw, Value>(
    _ result: Result<Raw?, any Error>,
    isSecret: Bool,
    _ parse: (Raw) throws -> Value
) throws -> Result<Value?, any Error> {
    guard case .success(let raw) = result else { return result.map { _ in nil } }
    guard let raw else { return .success(nil) }
    do {
        return .success(try parse(raw))
    } catch let error as CancellationError {
        throw error
    } catch {
        return .failure(isSecret ? SecretParseError() : error)
    }
}

/// The failure a secret key reports in place of a conversion error. It holds nothing, so it
/// cannot reveal the raw value.
struct SecretParseError: Error, CustomStringConvertible, LocalizedError {
    var description: String { "The configuration value could not be parsed." }
    var errorDescription: String? { description }
}

/// The failure reported when a raw value has no matching value of the key's type.
struct ConfigurationConversionError: Error, CustomStringConvertible, LocalizedError {
    let rawValue: String
    let typeName: String

    init(rawValue: Any, type: Any.Type) {
        self.rawValue = String(describing: rawValue)
        self.typeName = String(describing: type)
    }

    var description: String {
        "The configuration value \"\(rawValue)\" cannot be converted to \(typeName)."
    }

    var errorDescription: String? { description }
}
