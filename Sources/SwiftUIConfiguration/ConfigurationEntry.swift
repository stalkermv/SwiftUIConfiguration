//
//  ConfigurationEntry.swift
//  SwiftUIConfiguration
//

/// Declares a configuration key descriptor property on `ConfigurationValues`.
///
/// Use `@ConfigurationEntry` on a property in an extension of `ConfigurationValues`:
/// ```swift
/// extension ConfigurationValues {
///     @ConfigurationEntry("features.new-checkout", default: false)
///     public var newCheckout: ConfigurationKey<Bool>
///
///     @ConfigurationEntry("campaign.current", default: nil)
///     public var currentCampaign: ConfigurationKey<String?>
/// }
/// ```
///
/// Consume the declared configuration entry in a SwiftUI view with `@Configuration(\.entryName)`:
/// ```swift
/// struct CheckoutView: View {
///     @Configuration(\.newCheckout) private var newCheckout
///     @Configuration(\.currentCampaign) private var campaign
/// }
/// ```
///
/// - Parameters:
///   - key: The literal string configuration key path.
///   - defaultValue: The fallback value when configuration is unavailable or unset. Note that because this parameter is typed as `Any?`, leading-dot enum shorthands or empty collection literals without contextual types require explicit qualification or type annotations.
///   - isSecret: Whether the configuration value contains sensitive information. Defaults to `false`.
///   - binding: An optional explicit `ConfigurationValueBinding<Value>` witness. When omitted, the binding is automatically inferred for standard scalar, array, and byte types.
@attached(accessor)
public macro ConfigurationEntry(
    _ key: String,
    default defaultValue: Any?,
    isSecret: Bool = false,
    binding: Any? = nil
) = #externalMacro(
    module: "SwiftUIConfigurationMacros",
    type: "ConfigurationEntryMacro"
)
