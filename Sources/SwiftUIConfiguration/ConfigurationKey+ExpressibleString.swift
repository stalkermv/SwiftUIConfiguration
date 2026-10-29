//
//  ConfigurationKey+ExpressibleString.swift
//  SwiftUIConfiguration
//

import Configuration

// Automatic construction for values Apple already parses from a configuration string: the scalar
// and optional-scalar and array and optional-array shapes, one family each.
//
// Apple supplies the witness and the parse rule, so a conformer needs no list here: `URL`,
// `UUID`, `Date` and `SystemPackage.FilePath` resolve through these initializers unchanged, as
// does any custom `ExpressibleByConfigString`.
//
// The constraint is what selects the binding, and it does so at construction. Nothing is inferred
// inside a generic watch body, and no family is preferred over another: a value conforming to more
// than one of the automatic protocols has no applicable single answer here and must say which
// conversion it wants through an explicit `binding:`.

extension ConfigurationKey where Value: ExpressibleByConfigString {
    /// Creates a descriptor for a value parsed from its `ExpressibleByConfigString` description.
    public convenience init(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false
    ) {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.string(as: Value.self)
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an optional value parsed from its `ExpressibleByConfigString` description.
    ///
    /// Absence is `nil`: the upstream optional watcher reports a missing or unconvertible key as
    /// `nil`, so this form declares no initial default.
    public convenience init<Converted: ExpressibleByConfigString & Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false
    ) where Value == Converted? {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.optionalString(as: Converted.self)
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an array whose elements parse as `ExpressibleByConfigString` values.
    ///
    /// Elements convert as a whole: one unparseable element yields the declared default rather
    /// than a partially converted array.
    public convenience init<Converted: ExpressibleByConfigString & Sendable>(
        _ key: ConfigKey,
        default defaultValue: [Converted],
        isSecret: Bool = false
    ) where Value == [Converted] {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.stringArray(as: Converted.self)
        )
    }
}

extension ConfigurationKey {
    /// Creates a descriptor for an optional array whose elements parse as `ExpressibleByConfigString` values.
    ///
    /// Absence is `nil`: the upstream optional array watcher reports a missing key as `nil`, so
    /// this form declares no initial default.
    public convenience init<Converted: ExpressibleByConfigString & Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false
    ) where Value == [Converted]? {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: ConfigurationValueBinding<Value>.optionalStringArray(as: Converted.self)
        )
    }
}