//
//  ConfigurationKey+Builtins.swift
//  SwiftUIConfiguration
//

import Foundation

// Initializers for the ten built-in value forms with a declared default. The optional forms
// live in `ConfigurationKey+OptionalBuiltins.swift`.

extension ConfigurationKey where Value == String {
    /// Creates a descriptor for a string value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: String, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .string)
    }
}

extension ConfigurationKey where Value == Int {
    /// Creates a descriptor for an integer value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: Int, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .int)
    }
}

extension ConfigurationKey where Value == Double {
    /// Creates a descriptor for a floating-point value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: Double, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .double)
    }
}

extension ConfigurationKey where Value == Bool {
    /// Creates a descriptor for a Boolean value with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: Bool, isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .bool)
    }
}

extension ConfigurationKey where Value == [UInt8] {
    /// Creates a descriptor for a byte sequence with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [UInt8], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .bytes)
    }
}

extension ConfigurationKey where Value == [[UInt8]] {
    /// Creates a descriptor for an array of byte sequences with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [[UInt8]], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .byteChunkArray)
    }
}

extension ConfigurationKey where Value == [String] {
    /// Creates a descriptor for a string array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [String], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .stringArray)
    }
}

extension ConfigurationKey where Value == [Int] {
    /// Creates a descriptor for an integer array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Int], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .intArray)
    }
}

extension ConfigurationKey where Value == [Double] {
    /// Creates a descriptor for a floating-point array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Double], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .doubleArray)
    }
}

extension ConfigurationKey where Value == [Bool] {
    /// Creates a descriptor for a Boolean array with a declared default.
    public convenience init(_ key: ConfigKey, default defaultValue: [Bool], isSecret: Bool = false) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .boolArray)
    }
}