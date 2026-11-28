//
//  ConfigurationKey+Parsing.swift
//  SwiftUIConfiguration
//

import Configuration

// Keys whose value is converted from a configuration string or integer by a closure.
//
// The closure's parameter type picks the raw reader: `(String) throws -> Value` reads a string,
// `(Int) throws -> Value` reads an integer. A Foundation parser can be passed directly
// (`Date.ISO8601FormatStyle.iso8601.parse`); a closure literal needs its parameter type spelled
// out (`{ (raw: Int) in ... }`) when the body alone does not decide it.
//
// A thrown error moves the projection to `.failed` and keeps the last good value; throwing
// `CancellationError` ends the watch quietly. Secret keys never expose the raw value in errors.

extension ConfigurationKey {
    /// Creates a descriptor whose value is parsed from a configuration string.
    ///
    /// ```swift
    /// let launchDate = ConfigurationKey<Date>(
    ///     "app.launchDate",
    ///     default: .distantPast,
    ///     parse: Date.ISO8601FormatStyle.iso8601.parse
    /// )
    /// ```
    public convenience init(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        parse: @escaping @Sendable (String) throws -> Value
    ) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .parseString(parse))
    }

    /// Creates a descriptor whose value is parsed from a configuration integer.
    ///
    /// ```swift
    /// let retryDelay = ConfigurationKey<Duration>(
    ///     "api.retryDelayMilliseconds",
    ///     default: .seconds(2),
    ///     parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
    /// )
    /// ```
    public convenience init(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        parse: @escaping @Sendable (Int) throws -> Value
    ) {
        self.init(key, default: defaultValue, isSecret: isSecret, binding: .parseInt(parse))
    }

    /// Creates a descriptor for an optional value parsed from a configuration string.
    ///
    /// A missing key reads as `nil`.
    public convenience init<Wrapped: Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        parse: @escaping @Sendable (String) throws -> Wrapped
    ) where Value == Wrapped? {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .parseString { .some(try parse($0)) }
        )
    }

    /// Creates a descriptor for an optional value parsed from a configuration integer.
    ///
    /// A missing key reads as `nil`.
    public convenience init<Wrapped: Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        parse: @escaping @Sendable (Int) throws -> Wrapped
    ) where Value == Wrapped? {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .parseInt { .some(try parse($0)) }
        )
    }
}
