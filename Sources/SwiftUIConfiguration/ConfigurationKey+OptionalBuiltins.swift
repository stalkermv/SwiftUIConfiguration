//
//  ConfigurationKey+OptionalBuiltins.swift
//  SwiftUIConfiguration
//

import Foundation

// Constrained convenience initializers for the ten built-in upstream optional value forms.
//
// Each optional value form is declared twice. The canonical initializer takes only the key and
// declares no initial default: the upstream optional watch reports an absent key as `nil`, so a
// canonical key reads as `nil` from its very first emission. The second overload keeps the older
// `default:` spelling source-compatible but deprecated; it still seeds a descriptor's declared
// default, which only the initial phase observes before the watch reports a live `nil`.
//
// The two are separate overloads rather than one initializer with a `nil` default because a
// defaulted parameter would make the non-nil spelling equally canonical and hide the difference.

extension ConfigurationKey where Value == String? {
    /// Creates a descriptor for an optional string value.
    public convenience init(_ key: ConfigKey, isSecret: Bool = false) {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<String?>.optionalString)
    }

    /// Creates a descriptor for an optional string value with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: String?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional integer value with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: Int?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional floating-point value with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: Double?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional Boolean value with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: Bool?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional byte sequence with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: [UInt8]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional array of byte sequences with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(
        _ key: ConfigKey, default defaultValue: [[UInt8]]?, isSecret: Bool = false
    ) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional string array with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: [String]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional integer array with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: [Int]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional floating-point array with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: [Double]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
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

    /// Creates a descriptor for an optional Boolean array with an initial default.
    @available(
        *, deprecated,
        message: "Use init(_:isSecret:) for a nil optional value; use a nonoptional key for a default-backed value, or supply an explicit custom binding."
    )
    public convenience init(_ key: ConfigKey, default defaultValue: [Bool]?, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<[Bool]?>.optionalBoolArray)
    }
}