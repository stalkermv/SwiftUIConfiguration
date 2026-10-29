//
//  ConfigurationKey+Strategies.swift
//  SwiftUIConfiguration
//

import Configuration

// Construction from an owned ``ConfigurationParseStrategy``.
//
// The strategy's own associated types select the raw reader here, at concrete construction: a
// `String` input reads through `watchString`, an `Int` input through `watchInt`. Nothing is
// inferred inside a generic watch, and no strategy is preferred over another — a value that needs
// an explicit conversion still names it through `binding:`.
//
// The four shapes are spelled out rather than derived from one another because each lifted form
// has to wrap its output in `.some(_:)`, and hiding that behind a shared helper would be the
// optional-flattening mistake this API is careful about.

extension ConfigurationKey {
    /// Creates a descriptor whose value an owned strategy parses from a configuration string.
    public convenience init<Strategy: ConfigurationParseStrategy>(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        strategy: Strategy
    ) where Strategy.Output == Value, Strategy.Input == String {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .parseString({ try strategy.parse($0) })
        )
    }

    /// Creates a descriptor whose optional value an owned strategy parses from a configuration string.
    ///
    /// A missing raw input produces outer `.none`; a present input parses to `.some(output)`. The
    /// two are never flattened, so for a strategy whose `Output` is itself optional, the key is
    /// `ConfigurationKey<T??>` and absence stays distinguishable from a parsed `nil`.
    public convenience init<Strategy: ConfigurationParseStrategy>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        strategy: Strategy
    ) where Value == Strategy.Output?, Strategy.Input == String {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .parseString({ .some(try strategy.parse($0)) })
        )
    }

    /// Creates a descriptor whose value an owned strategy parses from a configuration integer.
    public convenience init<Strategy: ConfigurationParseStrategy>(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        strategy: Strategy
    ) where Strategy.Output == Value, Strategy.Input == Int {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .parseInt({ try strategy.parse($0) })
        )
    }

    /// Creates a descriptor whose optional value an owned strategy parses from a configuration integer.
    ///
    /// Absence is outer `.none` and a parsed value is `.some(output)`; neither is collapsed into
    /// the other.
    public convenience init<Strategy: ConfigurationParseStrategy>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        strategy: Strategy
    ) where Value == Strategy.Output?, Strategy.Input == Int {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .parseInt({ .some(try strategy.parse($0)) })
        )
    }
}