//
//  ConfigurationValues.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

/// A container for configuration key descriptors.
///
/// Extend `ConfigurationValues` to declare configuration entries using the `@ConfigurationEntry` macro:
/// ```swift
/// extension ConfigurationValues {
///     @ConfigurationEntry
///     public var newCheckout: ConfigurationKey<Bool> = .init(
///         "features.new-checkout",
///         default: false
///     )
/// }
/// ```
public struct ConfigurationValues: Sendable {
    /// Creates a configuration values container.
    public init() {}
}
