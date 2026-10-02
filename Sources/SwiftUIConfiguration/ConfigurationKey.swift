//
//  ConfigurationKey.swift
//  SwiftUIConfiguration
//

import Foundation

/// Policy defining whether a configuration key provides a default value or is optional.
public enum ConfigurationValuePolicy: Sendable, Hashable {
    case defaultValue
    case optional
}

/// A callback used by configuration bindings to emit updated values or errors.
public typealias ConfigurationYield<Value: Sendable> =
    @Sendable (Result<Value, any Error>) async -> Void

/// A typed witness for watching configuration values from a `ConfigReader`.
public struct ConfigurationValueBinding<Value: Sendable>: Sendable {
    /// A stable string identifier for this binding.
    public let identity: String
    /// The configuration type expected by this binding.
    public let type: ConfigType
    /// The value policy (default or optional).
    public let policy: ConfigurationValuePolicy
    /// The internal watch closure.
    internal let watch: @Sendable (
        ConfigReader,
        ConfigKey,
        Bool,
        Value,
        @escaping ConfigurationYield<Value>
    ) async throws -> Void

    /// Creates a typed configuration value binding.
    public init(
        identity: String,
        type: ConfigType,
        policy: ConfigurationValuePolicy,
        watch: @escaping @Sendable (
            ConfigReader,
            ConfigKey,
            Bool,
            Value,
            @escaping ConfigurationYield<Value>
        ) async throws -> Void
    ) {
        self.identity = identity
        self.type = type
        self.policy = policy
        self.watch = watch
    }
}

/// A typed, Sendable key descriptor used to access configuration values.
public struct ConfigurationKey<Value: Sendable>: Sendable {
    /// The hierarchical upstream configuration key.
    public let key: ConfigKey
    /// Whether this configuration value is secret.
    public let isSecret: Bool
    /// The fallback default value.
    public let defaultValue: Value
    /// The typed reader binding used to watch this value.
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

/// A dictionary representing contextual metadata for configuration lookup.
public typealias ConfigurationContext = [String: ConfigContextValue]
