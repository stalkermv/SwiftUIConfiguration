//
//  ConfigurationKey+FoundationStrategies.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// Construction from a Foundation `ParseStrategy`, through a private adapter.
//
// The point of this bridge is that a consumer who already has a Foundation parser does not write
// a wrapper type to use it: the adapter stays private, the parser stays the parser, and the
// `Sendable` requirements are stated once here rather than at every call site.
//
// Foundation's `ParseStrategy.parse(_:)` is synchronous and *throwing*, so the adapter rethrows it.
// That is what keeps a Foundation parser on exactly the same emission, recovery and cancellation
// policy as an owned one instead of a second, subtly different contract — including the ability to
// signal a quiet stop by throwing `CancellationError`, which a nonthrowing parser could not do.
//
// The four shapes mirror the owned constructors. The lifted forms constrain `Value ==
// ParseOutput?` alone: adding `ParseOutput == Value` on top of it describes the same type twice and
// exceeds the compiler's concrete-type nesting limit.

extension ConfigurationKey {
    /// Creates a descriptor whose value a Foundation strategy parses from a configuration string.
    public convenience init<Strategy: ParseStrategy & Sendable>(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        parseStrategy: Strategy
    ) where Strategy.ParseInput: Sendable, Strategy.ParseOutput == Value, Strategy.ParseInput == String {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .parseString(
                { try FoundationParseAdapter(parseStrategy).parse($0) }
            )
        )
    }

    /// Creates a descriptor whose optional value a Foundation strategy parses from a configuration string.
    ///
    /// A missing raw input produces outer `.none`; a present input parses to `.some(output)`.
    public convenience init<Strategy: ParseStrategy & Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        parseStrategy: Strategy
    ) where Strategy.ParseInput: Sendable, Strategy.ParseInput == String,
        Value == Strategy.ParseOutput?
    {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .parseString(
                { .some(try FoundationParseAdapter(parseStrategy).parse($0)) }
            )
        )
    }

    /// Creates a descriptor whose value a Foundation strategy parses from a configuration integer.
    public convenience init<Strategy: ParseStrategy & Sendable>(
        _ key: ConfigKey,
        default defaultValue: Value,
        isSecret: Bool = false,
        parseStrategy: Strategy
    ) where Strategy.ParseInput: Sendable, Strategy.ParseOutput == Value, Strategy.ParseInput == Int {
        self.init(
            key, default: defaultValue, isSecret: isSecret,
            binding: .parseInt(
                { try FoundationParseAdapter(parseStrategy).parse($0) }
            )
        )
    }

    /// Creates a descriptor whose optional value a Foundation strategy parses from a configuration integer.
    ///
    /// Absence is outer `.none` and a parsed value is `.some(output)`.
    public convenience init<Strategy: ParseStrategy & Sendable>(
        _ key: ConfigKey,
        isSecret: Bool = false,
        parseStrategy: Strategy
    ) where Strategy.ParseInput: Sendable, Strategy.ParseInput == Int,
        Value == Strategy.ParseOutput?
    {
        self.init(
            key, default: nil, isSecret: isSecret,
            binding: .parseInt(
                { .some(try FoundationParseAdapter(parseStrategy).parse($0)) }
            )
        )
    }
}

/// The private adapter that lets an owned strategy and a Foundation parser share one code path.
///
/// It exists so that `ConfigurationKey+Strategies.swift` and
/// `ConfigurationKey+FoundationStrategies.swift` select the same raw reader and the same emission
/// rules. Nothing about it is public: consumers name their Foundation strategy directly at the
/// constructor, and this type never appears in a signature or an error.
private struct FoundationParseAdapter<Strategy: ParseStrategy & Sendable>: Sendable {
    private let strategy: Strategy

    init(_ strategy: Strategy) {
        self.strategy = strategy
    }

    /// Foundation's parse is synchronous and throwing. The `throws` is not decoration: it is what
    /// lets a Foundation parser obey the same failure and cancellation rules as an owned one.
    func parse(_ input: Strategy.ParseInput) throws -> Strategy.ParseOutput {
        try strategy.parse(input)
    }
}