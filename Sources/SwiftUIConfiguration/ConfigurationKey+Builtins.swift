//
//  ConfigurationKey+Builtins.swift
//  SwiftUIConfiguration
//

import Foundation

// Constrained convenience initializers for the built-in upstream value forms, each in a default-backed and
// an optional flavor. The constraint on each initializer is what selects the typed reader witness
// at construction, so no inference happens inside a generic watch.

extension ConfigurationKey where Value == String {
    /// Creates a descriptor for a string value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: String, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .string)
    }
}

extension ConfigurationKey where Value == String? {
    /// Creates a descriptor for an optional string value. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: String?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<String?>.optionalString)
    }
}

extension ConfigurationKey where Value == Int {
    /// Creates a descriptor for an integer value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: Int, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .int)
    }
}

extension ConfigurationKey where Value == Int? {
    /// Creates a descriptor for an optional integer value. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: Int?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Int?>.optionalInt)
    }
}

extension ConfigurationKey where Value == Double {
    /// Creates a descriptor for a floating-point value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: Double, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .double)
    }
}

extension ConfigurationKey where Value == Double? {
    /// Creates a descriptor for an optional floating-point value. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: Double?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Double?>.optionalDouble)
    }
}

extension ConfigurationKey where Value == Bool {
    /// Creates a descriptor for a Boolean value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: Bool, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .bool)
    }
}

extension ConfigurationKey where Value == Bool? {
    /// Creates a descriptor for an optional Boolean value. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: Bool?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Bool?>.optionalBool)
    }
}

extension ConfigurationKey where Value == [UInt8] {
    /// Creates a descriptor for a byte sequence with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [UInt8], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .bytes)
    }
}

extension ConfigurationKey where Value == [UInt8]? {
    /// Creates a descriptor for an optional byte sequence. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: [UInt8]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[UInt8]?>.optionalBytes)
    }
}

extension ConfigurationKey where Value == [[UInt8]] {
    /// Creates a descriptor for an array of byte sequences with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [[UInt8]], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .byteChunkArray)
    }
}

extension ConfigurationKey where Value == [[UInt8]]? {
    /// Creates a descriptor for an optional array of byte sequences. Pass `nil` as the default.
    public convenience init(
        _ key: ConfigKey, default defaultValue: [[UInt8]]?, isSecret: Bool = false
    ) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[[UInt8]]?>.optionalByteChunkArray)
    }
}

extension ConfigurationKey where Value == [String] {
    /// Creates a descriptor for a string array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [String], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .stringArray)
    }
}

extension ConfigurationKey where Value == [String]? {
    /// Creates a descriptor for an optional string array. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: [String]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[String]?>.optionalStringArray)
    }
}

extension ConfigurationKey where Value == [Int] {
    /// Creates a descriptor for an integer array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Int], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .intArray)
    }
}

extension ConfigurationKey where Value == [Int]? {
    /// Creates a descriptor for an optional integer array. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Int]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Int]?>.optionalIntArray)
    }
}

extension ConfigurationKey where Value == [Double] {
    /// Creates a descriptor for a floating-point array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Double], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .doubleArray)
    }
}

extension ConfigurationKey where Value == [Double]? {
    /// Creates a descriptor for an optional floating-point array. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Double]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Double]?>.optionalDoubleArray)
    }
}

extension ConfigurationKey where Value == [Bool] {
    /// Creates a descriptor for a Boolean array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Bool], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .boolArray)
    }
}

extension ConfigurationKey where Value == [Bool]? {
    /// Creates a descriptor for an optional Boolean array. Pass `nil` as the default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Bool]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Bool]?>.optionalBoolArray)
    }
}
