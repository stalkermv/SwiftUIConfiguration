//
//  ConfigurationValues.swift
//  SwiftUIConfiguration
//

/// A container for configuration key descriptors.
///
/// Extend `ConfigurationValues` to declare configuration entries using the `@ConfigurationEntry` macro:
/// ```swift
/// extension ConfigurationValues {
///     @ConfigurationEntry("features.new-checkout", default: false)
///     public var newCheckout: ConfigurationKey<Bool>
/// }
/// ```
public struct ConfigurationValues: Sendable {
    /// Creates a configuration values container.
    public init() {}
}
