//
//  ConfigurationKey+RawString.swift
//  SwiftUIConfiguration
//

import Configuration

// Automatic construction for values whose raw representation is a configuration string: the
// scalar and optional-scalar and array and optional-array shapes, one family each.
//
// A string-backed enum resolves here without any extra declaration. A type that also conforms to
// `ExpressibleByConfigString` has two applicable string conversions; this family is not preferred
// over that one, and the resulting ambiguity is resolved by naming the conversion through an
// explicit `binding: .string(rawRepresentable:)` or `binding: .string(as:)`.

extension ConfigurationKey where Value: RawRepresentable, Value.RawValue == String {
    /// Creates a descriptor for a value converted from its `RawRepresentable<String>` raw value.
    public convenience init(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false
    ) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.string(rawRepresentable: Value.self)
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an optional value converted from its `RawRepresentable<String>` raw value.
    ///
    /// Absence is `nil`: the upstream optional watcher reports a missing or unconvertible key as
    /// `nil`, so this form declares no initial default.
    public convenience init<Converted: RawRepresentable & Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false
    ) where Value == Converted?, Converted.RawValue == String {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.optionalString(rawRepresentable: Converted.self)
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an array converted from `RawRepresentable<String>` raw values.
    ///
    /// Elements convert as a whole: one unconvertible element yields the declared default rather
    /// than a partially converted array.
    public convenience init<Converted: RawRepresentable & Sendable>(
        _ key: ConfigKey,
        default defaultValue: [Converted],
        isSecret: Bool = false
    ) where Value == [Converted], Converted.RawValue == String {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.stringArray(rawRepresentable: Converted.self)
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an optional array converted from `RawRepresentable<String>` raw values.
    ///
    /// Absence is `nil`: the upstream optional array watcher reports a missing key as `nil`, so
    /// this form declares no initial default.
    public convenience init<Converted: RawRepresentable & Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false
    ) where Value == [Converted]?, Converted.RawValue == String {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.optionalStringArray(rawRepresentable: Converted.self)
        )
    }
}