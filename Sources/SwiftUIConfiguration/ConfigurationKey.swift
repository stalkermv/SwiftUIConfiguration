//
//  ConfigurationKey.swift
//  SwiftUIConfiguration
//

import Foundation

/// A typed, immutable descriptor for one configuration value.
///
/// The descriptor is the entire subscription contract: the upstream key, the declared default,
/// the secret flag, and the binding that knows how to watch it. Reconciliation compares
/// descriptors by object identity, so a descriptor must have one stable owner for the life of
/// its subscriptions — a macro declaration's private static peer, or a `static let` a consumer
/// declares. Building a descriptor inline for every read constructs a new contract each time and
/// restarts the subscription on every render.
///
/// - Note: This is a `final class` rather than a `struct` so that identity has one unambiguous
///   owner: reconciliation compares `ObjectIdentifier(descriptor)`, which is only meaningful for
///   a reference. The class is immutable — every stored property is a `let` — so it satisfies
///   checked `Sendable` without an unchecked escape hatch.
public final class ConfigurationKey<Value: Sendable>: Sendable {
    /// The hierarchical upstream configuration key.
    public let key: ConfigKey
    /// Whether this configuration value is secret.
    public let isSecret: Bool
    /// The fallback default value.
    public let defaultValue: Value
    /// The typed watch capability for this value.
    public let binding: ConfigurationValueBinding<Value>

    /// Creates a typed configuration key descriptor.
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
