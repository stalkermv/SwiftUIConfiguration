//
//  Configuration.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation
import SwiftUI

/// A property wrapper that reads configuration values from the environment and subscribes to live updates.
///
/// Use `@Configuration` with a key path on `ConfigurationValues` or a `ConfigurationKey` descriptor to access configuration values in your SwiftUI views:
/// ```swift
/// struct ContentView: View {
///     @Configuration(\.apiEndpoint) var endpoint: URL
///
///     var body: some View {
///         Text("Endpoint: \(endpoint.absoluteString)")
///     }
/// }
/// ```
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
    @StateObject private var storage: _ConfigurationStorage<Value>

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
        self._storage = StateObject(wrappedValue: _ConfigurationStorage(defaultValue: key.defaultValue))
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
