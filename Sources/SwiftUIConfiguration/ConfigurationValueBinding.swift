//
//  ConfigurationValueBinding.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

/// A typed watch operation that reads values of `Value` from a `ConfigReader`.
///
/// The convenience initializers on ``ConfigurationKey`` pick a binding for you. Create one
/// yourself with ``init(watch:)`` only when a value needs a watch that those initializers cannot
/// express, and pass it to ``ConfigurationKey/init(_:default:isSecret:binding:)``:
///
/// ```swift
/// let binding = ConfigurationValueBinding<RemoteConfig> { reader, key, isSecret, fallback, yield in
///     try await reader.watchString(forKey: key, isSecret: isSecret) { updates in
///         for await raw in updates {
///             await yield(.success(raw.map(RemoteConfig.init) ?? fallback))
///         }
///     }
/// }
/// ```
///
/// `Value` does not need to be `Equatable`: every accepted emission publishes a new snapshot.
public struct ConfigurationValueBinding<Value: Sendable>: Sendable {
    /// The operation that performs the watch and forwards emissions to the yield callback.
    let watch:
        @Sendable (
            ConfigReader,
            ConfigKey,
            Bool,
            Value,
            @escaping ConfigurationYield<Value>
        ) async throws -> Void

    /// Creates a binding from a custom watch operation.
    ///
    /// The operation receives the reader, the effective key, the secret flag and the declared
    /// default, and runs until it is cancelled. Call `yield` once per upstream emission.
    /// Reporting a failure through `yield` moves the projection to `.failed` and keeps the last
    /// successful value; throwing moves it to `.failed` as well and ends the watch.
    public init(
        watch:
            @escaping @Sendable (
                ConfigReader,
                ConfigKey,
                Bool,
                Value,
                @escaping ConfigurationYield<Value>
            ) async throws -> Void
    ) {
        self.watch = watch
    }
}

/// Forwards every element of an upstream update sequence as a successful emission.
func forward<Value: Sendable>(
    _ updates: some AsyncSequence<Value, Never>,
    to yield: ConfigurationYield<Value>
) async {
    for await value in updates {
        await yield(.success(value))
    }
}

// MARK: - Built-in scalar bindings

extension ConfigurationValueBinding where Value == String {
    static var string: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Int {
    static var int: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Double {
    static var double: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchDouble(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Bool {
    static var bool: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchBool(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == String? {
    static var optionalString: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Int? {
    static var optionalInt: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Double? {
    static var optionalDouble: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchDouble(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Bool? {
    static var optionalBool: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchBool(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}
