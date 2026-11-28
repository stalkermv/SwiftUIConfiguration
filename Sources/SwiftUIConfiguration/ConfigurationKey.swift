//
//  ConfigurationKey.swift
//  SwiftUIConfiguration
//

import Foundation

/// A typed, immutable descriptor for one configuration value.
///
/// The descriptor holds the upstream key, the declared default, the secret flag and the binding
/// that watches the value. Subscriptions are matched by the descriptor's object identity, so each
/// descriptor needs one stable owner: declare it with `@ConfigurationEntry` on
/// ``ConfigurationValues`` (or as a `static let`). A descriptor created on every view update
/// restarts its subscription every time.
public final class ConfigurationKey<Value: Sendable>: Sendable {
    /// The hierarchical upstream configuration key.
    public let key: ConfigKey
    /// Whether this configuration value is secret.
    public let isSecret: Bool
    /// The fallback default value.
    public let defaultValue: Value
    /// The typed watch capability for this value.
    public let binding: ConfigurationValueBinding<Value>

    /// Creates a descriptor with a custom binding.
    ///
    /// Prefer the typed convenience initializers (built-in types, raw-value enums,
    /// `ExpressibleByConfigString`/`ExpressibleByConfigInt` types, or `parse:`). Use this one
    /// only for a watch they cannot express; see ``ConfigurationValueBinding/init(watch:)``.
    public init(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        binding: ConfigurationValueBinding<Value>
    ) {
        self.key = key
        self.defaultValue = defaultValue
        self.isSecret = isSecret
        self.binding = binding
    }
}

/// A callback used by configuration bindings to emit updated values or errors.
public typealias ConfigurationYield<Value: Sendable> =
    @Sendable (Result<Value, any Error>) async -> Void

/// A dictionary representing contextual metadata for configuration lookup.
public typealias ConfigurationContext = [String: ConfigContextValue]
