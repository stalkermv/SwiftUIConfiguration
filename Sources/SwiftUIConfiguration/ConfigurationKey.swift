//
//  ConfigurationKey.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 02.10.2025.
//

import Configuration
import Foundation

/// A typed descriptor for one configuration value: its key, default and secret flag.
///
/// Declare descriptors with `@ConfigurationEntry` on ``ConfigurationValues``. Subscriptions are
/// matched by descriptor identity, so each descriptor needs one stable owner (a
/// `@ConfigurationEntry` property or a `static let`), never one created in `body`.
///
/// ```swift
/// extension ConfigurationValues {
///     @ConfigurationEntry
///     var timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
///
///     @ConfigurationEntry
///     var betaEnabled: ConfigurationKey<Bool?> = .init("features.beta")
///
///     @ConfigurationEntry
///     var retryDelay: ConfigurationKey<Duration> = .init(
///         "api.retryDelayMilliseconds",
///         default: .seconds(2),
///         parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
///     )
/// }
/// ```
public final class ConfigurationKey<Value: Sendable>: Sendable {
    /// The upstream configuration key.
    public let key: ConfigKey
    /// Whether the value is secret.
    public let isSecret: Bool
    /// The value used while no value has been read, and when the key is missing.
    public let defaultValue: Value

    /// Watches the value and reports each emission.
    let watch:
        @Sendable (ConfigReader, ConfigKey, Bool, Value, @escaping ConfigurationYield<Value>) async throws -> Void

    init(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        watch: @escaping @Sendable (
            ConfigReader, ConfigKey, Bool, Value, @escaping ConfigurationYield<Value>
        ) async throws -> Void
    ) {
        self.key = key
        self.defaultValue = defaultValue
        self.isSecret = isSecret
        self.watch = watch
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for a value with a default. A missing key reads as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: Value, isSecret: Bool = false)
    where Value: ConfigurationValue {
        self.init(key, default: defaultValue, isSecret: isSecret) { reader, key, isSecret, fallback, yield in
            try await Value._watch(reader, forKey: key, isSecret: isSecret) { result in
                try await yield(result.map { $0 ?? fallback })
            }
        }
    }

    /// Creates a descriptor for an optional value. A missing key reads as `nil`.
    public convenience init<Wrapped: ConfigurationValue>(_ key: ConfigKey, isSecret: Bool = false)
    where Value == Wrapped? {
        self.init(key, default: nil, isSecret: isSecret) { reader, key, isSecret, _, yield in
            try await Wrapped._watch(reader, forKey: key, isSecret: isSecret, yield: yield)
        }
    }

    /// Creates a descriptor for a value parsed from a raw configuration value.
    ///
    /// The closure's parameter type chooses the raw value that is read, so always write it out:
    /// `{ (milliseconds: Int) in ... }`. A Foundation parser can be passed directly, for example
    /// `Date.ISO8601FormatStyle.iso8601.parse`. A thrown error reports a failure and keeps the
    /// last good value; throwing `CancellationError` ends the watch.
    public convenience init<Raw: ConfigurationValue>(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        parse: @escaping @Sendable (Raw) throws -> Value
    ) {
        self.init(key, default: defaultValue, isSecret: isSecret) { reader, key, isSecret, fallback, yield in
            try await Raw._watch(reader, forKey: key, isSecret: isSecret) { result in
                try await yield(try parsed(result, isSecret: isSecret, parse).map { $0 ?? fallback })
            }
        }
    }

    /// Creates a descriptor for an optional value parsed from a raw configuration value.
    ///
    /// A missing key reads as `nil`. See ``init(_:default:isSecret:parse:)``.
    public convenience init<Raw: ConfigurationValue, Wrapped: Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        parse: @escaping @Sendable (Raw) throws -> Wrapped
    ) where Value == Wrapped? {
        self.init(key, default: nil, isSecret: isSecret) { reader, key, isSecret, _, yield in
            try await Raw._watch(reader, forKey: key, isSecret: isSecret) { result in
                try await yield(try parsed(result, isSecret: isSecret, parse))
            }
        }
    }
}

/// A dictionary of context values for configuration lookups.
public typealias ConfigurationContext = [String: ConfigContextValue]
