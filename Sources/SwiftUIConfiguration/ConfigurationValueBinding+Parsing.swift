//
//  ConfigurationValueBinding+Parsing.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// Every converted value (a `parse:` closure, a raw-value enum, an `ExpressibleByConfigString` or
// `ExpressibleByConfigInt` type) goes through the loop below, so they all behave the same way:
//
//   * A missing key emits the descriptor's declared default (`nil` for an optional key).
//   * A value that fails to convert publishes `.failed` and keeps the last good value; the watch
//     continues, so a later valid value recovers.
//   * A secret key reports `SecretParseError` instead of the original error, so the raw value
//     never reaches the projection.
//   * A parser that throws `CancellationError` ends the watch quietly.

extension ConfigurationValueBinding {
    /// Watches a configuration string and converts each value with `parse`.
    static func parseString(
        _ parse: @escaping @Sendable (String) throws -> Value
    ) -> Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret) { updates in
                await parseUpdates(updates, isSecret: isSecret, fallback: fallback, parse: parse, yield: yield)
            }
        }
    }

    /// Watches a configuration integer and converts each value with `parse`.
    static func parseInt(
        _ parse: @escaping @Sendable (Int) throws -> Value
    ) -> Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret) { updates in
                await parseUpdates(updates, isSecret: isSecret, fallback: fallback, parse: parse, yield: yield)
            }
        }
    }

    private static func parseUpdates<Input>(
        _ updates: some AsyncSequence<Input?, Never>,
        isSecret: Bool,
        fallback: Value,
        parse: (Input) throws -> Value,
        yield: ConfigurationYield<Value>
    ) async {
        for await input in updates {
            guard !Task.isCancelled else { return }

            let result: Result<Value, any Error>
            if let input {
                do {
                    result = .success(try parse(input))
                } catch is CancellationError {
                    return
                } catch {
                    result = .failure(isSecret ? SecretParseError() : error)
                }
            } else {
                result = .success(fallback)
            }

            // Re-check after parsing: an emission must not publish into a torn-down storage.
            guard !Task.isCancelled else { return }
            await yield(result)
        }
    }
}

/// The failure a secret key reports in place of a conversion error.
///
/// It holds nothing (no raw input, key or underlying error), so neither its text nor reflection
/// over it can reveal the value it replaced.
struct SecretParseError: Error, CustomStringConvertible, LocalizedError {
    var description: String {
        "The configuration value could not be parsed."
    }

    var errorDescription: String? { description }
}

/// The failure reported when a raw configuration value has no matching `Value`.
///
/// Used by the automatic raw-value and `ExpressibleByConfig*` conversions. Secret keys never
/// surface it: the parse loop replaces it with ``SecretParseError``.
struct ConfigurationConversionError: Error, CustomStringConvertible, LocalizedError {
    let rawValue: String
    let typeName: String

    init(rawValue: some CustomStringConvertible, type: Any.Type) {
        self.rawValue = rawValue.description
        self.typeName = String(describing: type)
    }

    var description: String {
        "The configuration value \"\(rawValue)\" cannot be converted to \(typeName)."
    }

    var errorDescription: String? { description }
}

extension ConfigurationValueBinding {
    /// Watches a configuration string and converts it with a failable initializer.
    ///
    /// A string that `make` rejects is reported as a ``ConfigurationConversionError``.
    static func string(converting make: @escaping @Sendable (String) -> Value?) -> Self {
        parseString { raw in
            guard let value = make(raw) else {
                throw ConfigurationConversionError(rawValue: raw, type: Value.self)
            }
            return value
        }
    }

    /// Watches a configuration integer and converts it with a failable initializer.
    ///
    /// An integer that `make` rejects is reported as a ``ConfigurationConversionError``.
    static func int(converting make: @escaping @Sendable (Int) -> Value?) -> Self {
        parseInt { raw in
            guard let value = make(raw) else {
                throw ConfigurationConversionError(rawValue: raw, type: Value.self)
            }
            return value
        }
    }
}
