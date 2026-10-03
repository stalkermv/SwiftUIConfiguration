//
//  Configuration.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation
import SwiftUI

/// A property wrapper that reads configuration values from the environment and subscribes to live updates.
///
/// Use `@Configuration` with a key path on `ConfigurationValues` to read a declared entry:
/// ```swift
/// struct ContentView: View {
///     @Configuration(\.apiEndpoint) var endpoint
///
///     var body: some View {
///         Text("Endpoint: \(endpoint.absoluteString)")
///     }
/// }
/// ```
///
/// The value type is inferred from the key path, so it is declared once — on the key.
/// The wrapper can also be built directly from a descriptor:
///
/// Access additional metadata such as lifecycle phase and errors using the projected value:
/// ```swift
/// struct StatusView: View {
///     @Configuration(\.apiKey) var apiKey
///
///     var body: some View {
///         if let error = $apiKey.error {
///             Text("Error: \(error.localizedDescription)")
///         }
///     }
/// }
/// ```
@propertyWrapper
@MainActor
public struct Configuration<Value: Sendable>: @preconcurrency DynamicProperty {
    private let key: ConfigurationKey<Value>
    @Environment(\.configurationEnvironment) private var environment
    @State private var storage: ConfigurationStorage<Value>

    /// Creates a property wrapper bound to the configuration key descriptor located at the given key path.
    ///
    /// The key path is evaluated once per wrapper construction on a clean `ConfigurationValues()` container,
    /// and the resulting `ConfigurationKey` descriptor is stored directly for subsequent reconciliation updates.
    /// Descriptors are not globally cached or registered in a shared registry.
    ///
    /// - Parameter keyPath: The key path to a `ConfigurationKey` descriptor on `ConfigurationValues`.
    public init(
        _ keyPath: KeyPath<ConfigurationValues, ConfigurationKey<Value>>
    ) {
        self.init(ConfigurationValues()[keyPath: keyPath])
    }

    /// Creates a property wrapper bound to the given configuration key descriptor.
    /// - Parameter key: The typed configuration key descriptor.
    public init(_ key: ConfigurationKey<Value>) {
        self.key = key
        self._storage = State(initialValue: ConfigurationStorage(defaultValue: key.defaultValue))
    }

    /// The current configuration value, falling back to the declared default before live emissions.
    public var wrappedValue: Value {
        storage.projection.value
    }

    /// The projection providing lifecycle phase, error, and timestamp metadata.
    public var projectedValue: ConfigurationProjection<Value> {
        storage.projection
    }

    /// Updates storage when the SwiftUI environment or view state changes.
    public mutating func update() {
        storage.reconcile(key: key, environment: environment)
    }
}
