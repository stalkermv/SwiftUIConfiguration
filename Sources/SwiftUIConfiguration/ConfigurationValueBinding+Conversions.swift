//
//  ConfigurationValueBinding+Conversions.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// Converted factories for the eight upstream conversion families, each in a default-backed
// and an optional flavor: sixteen surfaces in total.
//
// `as:` and `rawRepresentable:` are deliberately distinct labels for the same underlying
// upstream call. A type conforming to both `ExpressibleByConfigString` and
// `RawRepresentable<String>` is therefore unambiguous: each label documents which upstream
// conversion it selects. Upstream spells both conversions `as:`, which cannot be called
// unambiguously when both conformances are present.

extension ConfigurationValueBinding {
    /// Watches a value parsed from its `ExpressibleByConfigString` description.
    public static func string<Converted: ExpressibleByConfigString & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<Converted> {
        ConfigurationValueBinding<Converted> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(
                forKey: key,
                as: type,
                isSecret: isSecret,
                default: defaultValue
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches an optional value parsed from its `ExpressibleByConfigString` description.
    public static func optionalString<Converted: ExpressibleByConfigString & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<Converted?> {
        ConfigurationValueBinding<Converted?> { reader, key, isSecret, _, yield in
            try await reader.watchString(
                forKey: key,
                as: type,
                isSecret: isSecret
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches a value converted from a `RawRepresentable<String>` raw value.
    public static func string<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<Converted> where Converted.RawValue == String {
        ConfigurationValueBinding<Converted> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(
                forKey: key,
                as: type,
                isSecret: isSecret,
                default: defaultValue
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches an optional value converted from a `RawRepresentable<String>` raw value.
    public static func optionalString<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<Converted?> where Converted.RawValue == String {
        ConfigurationValueBinding<Converted?> { reader, key, isSecret, _, yield in
            try await reader.watchString(
                forKey: key,
                as: type,
                isSecret: isSecret
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches a value parsed from its `ExpressibleByConfigInt` description.
    public static func int<Converted: ExpressibleByConfigInt & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<Converted> {
        ConfigurationValueBinding<Converted> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(
                forKey: key,
                as: type,
                isSecret: isSecret,
                default: defaultValue
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches an optional value parsed from its `ExpressibleByConfigInt` description.
    public static func optionalInt<Converted: ExpressibleByConfigInt & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<Converted?> {
        ConfigurationValueBinding<Converted?> { reader, key, isSecret, _, yield in
            try await reader.watchInt(
                forKey: key,
                as: type,
                isSecret: isSecret
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches a value converted from a `RawRepresentable<Int>` raw value.
    public static func int<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<Converted> where Converted.RawValue == Int {
        ConfigurationValueBinding<Converted> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(
                forKey: key,
                as: type,
                isSecret: isSecret,
                default: defaultValue
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    /// Watches an optional value converted from a `RawRepresentable<Int>` raw value.
    public static func optionalInt<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<Converted?> where Converted.RawValue == Int {
        ConfigurationValueBinding<Converted?> { reader, key, isSecret, _, yield in
            try await reader.watchInt(
                forKey: key,
                as: type,
                isSecret: isSecret
            ) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}
