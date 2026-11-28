//
//  Configuration.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 02.10.2025.
//

import Configuration
import Foundation
import SwiftUI

/// A property wrapper that reads a configuration value and follows its live updates.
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
/// The projected value exposes the phase, error and last update time:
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

    /// Creates a property wrapper for the entry at `keyPath` on ``ConfigurationValues``.
    public init(
        _ keyPath: KeyPath<ConfigurationValues, ConfigurationKey<Value>>
    ) {
        self.init(ConfigurationValues()[keyPath: keyPath])
    }

    /// Creates a property wrapper for `key`. Internal, so views always use a declared entry.
    init(_ key: ConfigurationKey<Value>) {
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
