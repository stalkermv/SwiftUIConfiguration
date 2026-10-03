//
//  ConfigurationValueBinding.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

/// A typed watch capability that reads configuration values of `Value` from a `ConfigReader`.
///
/// A binding owns exactly one thing: how to watch a value. It exposes no identity, type, or
/// policy metadata, because subscription reconciliation is a function of the descriptor that
/// owns the binding, not of a self-reported identity string.
///
/// Built-in and conversion factories are declared as extensions of this type, so the factory
/// that matches your value shape is found through ordinary member lookup. Supply your own
/// watch operation with ``init(watch:)`` for values that need custom behavior:
///
/// ```swift
/// let binding = ConfigurationValueBinding<RemoteConfig> { reader, key, isSecret, fallback, yield in
///     try await reader.watchRequiredString(forKey: key, isSecret: isSecret) { updates in
///         for try await raw in updates {
///             await yield(.success(RemoteConfig(rawValue: raw)))
///         }
///     }
/// }
/// ```
///
/// - Important: This type deliberately does not constrain `Value` to `Equatable`. The value is
///   stored once inside a `ConfigurationProjection`, and each accepted emission publishes a new
///   snapshot.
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
    /// The operation runs until it is cancelled. Call `yield` once per upstream emission.
    /// Reporting a failure through `yield` moves the projection to `.failed` and retains the
    /// last successful value; throwing moves it to `.failed` as well.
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

// MARK: - Built-in bindings

// The ten built-in upstream value forms, each in a default-backed and an optional flavor.
//
// The default-backed factory is a property on the specialization whose `Value` is the concrete
// built-in type. The optional factory is a function on that same specialization that returns
// the optional specialization: `ConfigurationValueBinding<String?>` already means "a binding
// that emits `String?`", so the two never collide.

extension ConfigurationValueBinding where Value == String {
    /// Watches a string value, falling back to the declared default.
    public static var string: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == Int {
    /// Watches an integer value, falling back to the declared default.
    public static var int: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == Double {
    /// Watches a floating-point value, falling back to the declared default.
    public static var double: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchDouble(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == Bool {
    /// Watches a Boolean value, falling back to the declared default.
    public static var bool: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchBool(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == String? {
    /// Watches an optional String value with no declared default.
    ///
    /// The specialization on `Value == String?` selects this property, so it
    /// needs no `as:` argument. The converted `optionalString(as:)` overloads stay
    /// generic and remain reachable for every other converted type.
    public static var optionalString: ConfigurationValueBinding<String?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Int? {
    /// Watches an optional Int value with no declared default.
    ///
    /// The specialization on `Value == Int?` selects this property, so it
    /// needs no `as:` argument. The converted `optionalInt(as:)` overloads stay
    /// generic and remain reachable for every other converted type.
    public static var optionalInt: ConfigurationValueBinding<Int?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Double? {
    /// Watches an optional Double value with no declared default.
    ///
    /// The specialization on `Value == Double?` selects this property, so it
    /// needs no `as:` argument. The converted `optionalDouble(as:)` overloads stay
    /// generic and remain reachable for every other converted type.
    public static var optionalDouble: ConfigurationValueBinding<Double?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchDouble(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == Bool? {
    /// Watches an optional Bool value with no declared default.
    ///
    /// The specialization on `Value == Bool?` selects this property, so it
    /// needs no `as:` argument. The converted `optionalBool(as:)` overloads stay
    /// generic and remain reachable for every other converted type.
    public static var optionalBool: ConfigurationValueBinding<Bool?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchBool(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}
