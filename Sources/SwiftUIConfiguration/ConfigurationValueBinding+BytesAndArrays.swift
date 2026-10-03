//
//  ConfigurationValueBinding+BytesAndArrays.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// The built-in byte-valued and collection-valued bindings.

extension ConfigurationValueBinding where Value == [UInt8] {
    /// Watches a byte sequence, falling back to the declared default.
    public static var bytes: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchBytes(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == [[UInt8]] {
    /// Watches an array of byte sequences, falling back to the declared default.
    public static var byteChunkArray: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == [String] {
    /// Watches a string array, falling back to the declared default.
    public static var stringArray: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchStringArray(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == [Int] {
    /// Watches an integer array, falling back to the declared default.
    public static var intArray: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchIntArray(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == [Double] {
    /// Watches a floating-point array, falling back to the declared default.
    public static var doubleArray: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchDoubleArray(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == [Bool] {
    /// Watches a Boolean array, falling back to the declared default.
    public static var boolArray: Self {
        Self { reader, key, isSecret, defaultValue, yield in
            try await reader.watchBoolArray(forKey: key, isSecret: isSecret, default: defaultValue) {
                updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

}

extension ConfigurationValueBinding where Value == [UInt8]? {
    /// Watches an optional byte sequence with no declared default.
    ///
    /// The specialization on `Value == [UInt8]?` selects this property, so it needs
    /// no `as:` argument. The converted `optionalBytes` families stay generic and remain
    /// reachable for every other converted element type.
    public static var optionalBytes: ConfigurationValueBinding<[UInt8]?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchBytes(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [[UInt8]]? {
    /// Watches an optional array of byte sequences with no declared default.
    ///
    /// The specialization on `Value == [[UInt8]]?` selects this property, so it needs
    /// no `as:` argument. The converted `optionalByteChunkArray` families stay generic and remain
    /// reachable for every other converted element type.
    public static var optionalByteChunkArray: ConfigurationValueBinding<[[UInt8]]?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [String]? {
    /// Watches an optional string array with no declared default.
    ///
    /// The specialization on `Value == [String]?` selects this property, so it needs
    /// no `as:` argument. The converted `optionalStringArray` families stay generic and remain
    /// reachable for every other converted element type.
    public static var optionalStringArray: ConfigurationValueBinding<[String]?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchStringArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Int]? {
    /// Watches an optional integer array with no declared default.
    ///
    /// The specialization on `Value == [Int]?` selects this property, so it needs
    /// no `as:` argument. The converted `optionalIntArray` families stay generic and remain
    /// reachable for every other converted element type.
    public static var optionalIntArray: ConfigurationValueBinding<[Int]?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchIntArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Double]? {
    /// Watches an optional floating-point array with no declared default.
    ///
    /// The specialization on `Value == [Double]?` selects this property, so it needs
    /// no `as:` argument. The converted `optionalDoubleArray` families stay generic and remain
    /// reachable for every other converted element type.
    public static var optionalDoubleArray: ConfigurationValueBinding<[Double]?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchDoubleArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Bool]? {
    /// Watches an optional Boolean array with no declared default.
    ///
    /// The specialization on `Value == [Bool]?` selects this property, so it needs
    /// no `as:` argument. The converted `optionalBoolArray` families stay generic and remain
    /// reachable for every other converted element type.
    public static var optionalBoolArray: ConfigurationValueBinding<[Bool]?> {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchBoolArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}
