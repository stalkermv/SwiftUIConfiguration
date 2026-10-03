//
//  ConfigurationValueBinding+ArrayConversions.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// MARK: - Converted array bindings

// Converted arrays use whole-array upstream semantics: an element conversion failure yields
// the declared default for the whole array, never a partially converted result.

extension ConfigurationValueBinding {
    /// Watches an array whose elements are parsed from `ExpressibleByConfigString` descriptions.
    public static func stringArray<Converted: ExpressibleByConfigString & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]> {
        ConfigurationValueBinding<[Converted]> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchStringArray(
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

    /// Watches an optional array whose elements are parsed from `ExpressibleByConfigString` descriptions.
    public static func optionalStringArray<Converted: ExpressibleByConfigString & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]?> {
        ConfigurationValueBinding<[Converted]?> { reader, key, isSecret, _, yield in
            try await reader.watchStringArray(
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

    /// Watches an array whose elements are converted from `RawRepresentable<String>` raw values.
    public static func stringArray<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]> where Converted.RawValue == String {
        ConfigurationValueBinding<[Converted]> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchStringArray(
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

    /// Watches an optional array whose elements are converted from `RawRepresentable<String>` raw values.
    public static func optionalStringArray<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]?> where Converted.RawValue == String {
        ConfigurationValueBinding<[Converted]?> { reader, key, isSecret, _, yield in
            try await reader.watchStringArray(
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

    /// Watches an array whose elements are parsed from `ExpressibleByConfigInt` descriptions.
    public static func intArray<Converted: ExpressibleByConfigInt & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]> {
        ConfigurationValueBinding<[Converted]> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchIntArray(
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

    /// Watches an optional array whose elements are parsed from `ExpressibleByConfigInt` descriptions.
    public static func optionalIntArray<Converted: ExpressibleByConfigInt & Sendable>(
        as type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]?> {
        ConfigurationValueBinding<[Converted]?> { reader, key, isSecret, _, yield in
            try await reader.watchIntArray(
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

    /// Watches an array whose elements are converted from `RawRepresentable<Int>` raw values.
    public static func intArray<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]> where Converted.RawValue == Int {
        ConfigurationValueBinding<[Converted]> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchIntArray(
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

    /// Watches an optional array whose elements are converted from `RawRepresentable<Int>` raw values.
    public static func optionalIntArray<Converted: RawRepresentable & Sendable>(
        rawRepresentable type: Converted.Type
    ) -> ConfigurationValueBinding<[Converted]?> where Converted.RawValue == Int {
        ConfigurationValueBinding<[Converted]?> { reader, key, isSecret, _, yield in
            try await reader.watchIntArray(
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
