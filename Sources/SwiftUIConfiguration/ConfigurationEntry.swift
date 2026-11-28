//
//  ConfigurationEntry.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

/// Declares a configuration key descriptor property on `ConfigurationValues`.
///
/// Apply `@ConfigurationEntry` to a `ConfigurationKey<Value>` property in an extension of
/// `ConfigurationValues`. The key, default value, and flags live in the property's own
/// initializer, so the declared type is the single source of truth:
/// ```swift
/// extension ConfigurationValues {
///     @ConfigurationEntry
///     public var newCheckout: ConfigurationKey<Bool> = .init("features.new-checkout", default: false)
///
///     @ConfigurationEntry
///     public var currentCampaign: ConfigurationKey<String?> = .init("campaign.current")
/// }
/// ```
///
/// The expansion moves the initializer into a private static peer, leaving one descriptor
/// instance per property and a computed property that reads it.
///
/// Consume the declared configuration entry in a SwiftUI view with `@Configuration(\.entryName)`.
/// The value type is inferred from the key path, so it is not written twice:
/// ```swift
/// struct CheckoutView: View {
///     @Configuration(\.newCheckout) private var newCheckout
///     @Configuration(\.currentCampaign) private var campaign
/// }
/// ```
@attached(accessor)
@attached(peer, names: prefixed(__ConfigurationKey_))
public macro ConfigurationEntry() =
    #externalMacro(
        module: "SwiftUIConfigurationMacros",
        type: "ConfigurationEntryMacro"
    )
