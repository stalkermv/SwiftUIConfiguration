//
//  ConfigurationKey+OptionalBuiltins.swift
//  SwiftUIConfiguration
//

import Foundation

// Initializers for the ten built-in optional value forms. A missing key reads as `nil`.

extension ConfigurationKey where Value == String? {
    /// Creates a descriptor for an optional string value.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<String?>.optionalString)
    }
}

extension ConfigurationKey where Value == Int? {
    /// Creates a descriptor for an optional integer value.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Int?>.optionalInt)
    }
}

extension ConfigurationKey where Value == Double? {
    /// Creates a descriptor for an optional floating-point value.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Double?>.optionalDouble)
    }
}

extension ConfigurationKey where Value == Bool? {
    /// Creates a descriptor for an optional Boolean value.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Bool?>.optionalBool)
    }
}

extension ConfigurationKey where Value == [UInt8]? {
    /// Creates a descriptor for an optional byte sequence.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<[UInt8]?>.optionalBytes)
    }
}

extension ConfigurationKey where Value == [[UInt8]]? {
    /// Creates a descriptor for an optional array of byte sequences.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<[[UInt8]]?>.optionalByteChunkArray)
    }
}

extension ConfigurationKey where Value == [String]? {
    /// Creates a descriptor for an optional string array.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<[String]?>.optionalStringArray)
    }
}

extension ConfigurationKey where Value == [Int]? {
    /// Creates a descriptor for an optional integer array.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Int]?>.optionalIntArray)
    }
}

extension ConfigurationKey where Value == [Double]? {
    /// Creates a descriptor for an optional floating-point array.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Double]?>.optionalDoubleArray)
    }
}

extension ConfigurationKey where Value == [Bool]? {
    /// Creates a descriptor for an optional Boolean array.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Bool]?>.optionalBoolArray)
    }
}