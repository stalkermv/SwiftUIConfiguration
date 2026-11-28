//
//  ConfigurationKey+Conversions.swift
//  SwiftUIConfiguration
//

import Configuration

// Keys for values that already know how to convert themselves from a configuration string or
// integer: raw-value enums and `ExpressibleByConfigString` / `ExpressibleByConfigInt` types
// (`URL`, `Duration`, `Date`, ...).
//
// A raw value that does not convert moves the projection to `.failed` and keeps the last good
// value, exactly like a `parse:` closure that throws.
//
// A type that matches two of these families (say, `enum Mode: String, ExpressibleByConfigString`)
// is ambiguous here. Pick the conversion explicitly with `parse:`.

extension ConfigurationKey where Value: RawRepresentable, Value.RawValue == String {
    /// Creates a descriptor for a value converted from its string raw value.
    public convenience init(_ key: ConfigKey, default defaultValue: Value, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .string(converting: { Value(rawValue: $0) })
        )
    }
}

extension ConfigurationKey where Value: RawRepresentable, Value.RawValue == Int {
    /// Creates a descriptor for a value converted from its integer raw value.
    public convenience init(_ key: ConfigKey, default defaultValue: Value, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .int(converting: { Value(rawValue: $0) })
        )
    }
}

extension ConfigurationKey where Value: ExpressibleByConfigString {
    /// Creates a descriptor for a value parsed from its `ExpressibleByConfigString` form.
    public convenience init(_ key: ConfigKey, default defaultValue: Value, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .string(converting: { Value(configString: $0) })
        )
    }
}

extension ConfigurationKey where Value: ExpressibleByConfigInt {
    /// Creates a descriptor for a value parsed from its `ExpressibleByConfigInt` form.
    public convenience init(_ key: ConfigKey, default defaultValue: Value, isSecret: Bool = false) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .int(converting: { Value(configInt: $0) })
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an optional value converted from its string raw value.
    ///
    /// A missing key reads as `nil`.
    public convenience init<Wrapped: RawRepresentable & Sendable>(_ key: ConfigKey, isSecret: Bool = false)
    where Value == Wrapped?, Wrapped.RawValue == String {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .string(converting: { Wrapped(rawValue: $0).map { .some($0) } })
        )
    }

    /// Creates a descriptor for an optional value converted from its integer raw value.
    ///
    /// A missing key reads as `nil`.
    public convenience init<Wrapped: RawRepresentable & Sendable>(_ key: ConfigKey, isSecret: Bool = false)
    where Value == Wrapped?, Wrapped.RawValue == Int {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .int(converting: { Wrapped(rawValue: $0).map { .some($0) } })
        )
    }

    /// Creates a descriptor for an optional value parsed from its `ExpressibleByConfigString` form.
    ///
    /// A missing key reads as `nil`.
    public convenience init<Wrapped: ExpressibleByConfigString & Sendable>(_ key: ConfigKey, isSecret: Bool = false)
    where Value == Wrapped? {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .string(converting: { Wrapped(configString: $0).map { .some($0) } })
        )
    }

    /// Creates a descriptor for an optional value parsed from its `ExpressibleByConfigInt` form.
    ///
    /// A missing key reads as `nil`.
    public convenience init<Wrapped: ExpressibleByConfigInt & Sendable>(_ key: ConfigKey, isSecret: Bool = false)
    where Value == Wrapped? {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .int(converting: { Wrapped(configInt: $0).map { .some($0) } })
        )
    }
}
