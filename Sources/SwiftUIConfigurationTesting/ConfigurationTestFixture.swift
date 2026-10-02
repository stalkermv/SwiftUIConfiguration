//
//  ConfigurationTestFixture.swift
//  SwiftUIConfigurationTesting
//

import Configuration
import Foundation
import SwiftUI
import SwiftUIConfiguration

/// A test fixture that manages a mutable in-memory configuration provider, reader,
/// and identity reference for deterministic testing and SwiftUI preview environments.
public struct ConfigurationTestFixture: Sendable {
    /// The underlying mutable in-memory configuration provider.
    public let provider: MutableInMemoryProvider

    /// The configuration reader constructed over `provider`.
    public let reader: ConfigReader

    /// A stable reference to `reader` with caller-controlled identity.
    public let reference: ConfigurationReaderReference

    /// Creates a new configuration test fixture with absolute key initial values.
    /// - Parameters:
    ///   - name: An optional name for the provider, used in debugging and logging.
    ///   - initialValues: A dictionary mapping absolute configuration keys to their initial values.
    ///   - referenceID: The stable identity for the reader reference. Defaults to a new `UUID`.
    public init(
        name: String? = nil,
        initialValues: [AbsoluteConfigKey: ConfigValue] = [:],
        referenceID: UUID = UUID()
    ) {
        let provider = MutableInMemoryProvider(name: name, initialValues: initialValues)
        let reader = ConfigReader(provider: provider)
        self.provider = provider
        self.reader = reader
        self.reference = ConfigurationReaderReference(reader, id: referenceID)
    }

    /// Creates a new configuration test fixture with string key initial values.
    /// - Parameters:
    ///   - name: An optional name for the provider, used in debugging and logging.
    ///   - initialValues: A dictionary mapping string keys to their initial values.
    ///   - referenceID: The stable identity for the reader reference. Defaults to a new `UUID`.
    public init(
        name: String? = nil,
        initialValues: [String: ConfigValue],
        referenceID: UUID = UUID()
    ) {
        var convertedValues: [AbsoluteConfigKey: ConfigValue] = [:]
        convertedValues.reserveCapacity(initialValues.count)
        for (key, value) in initialValues {
            convertedValues[AbsoluteConfigKey(ConfigKey(key))] = value
        }
        self.init(name: name, initialValues: convertedValues, referenceID: referenceID)
    }

    /// Sets or removes a value for an absolute configuration key.
    /// - Parameters:
    ///   - value: The configuration value to store, or `nil` to remove the value.
    ///   - key: The absolute configuration key.
    public func setValue(_ value: ConfigValue?, forKey key: AbsoluteConfigKey) {
        provider.setValue(value, forKey: key)
    }

    /// Sets or removes a value for a relative configuration key.
    /// - Parameters:
    ///   - value: The configuration value to store, or `nil` to remove the value.
    ///   - key: The relative configuration key.
    public func setValue(_ value: ConfigValue?, forKey key: ConfigKey) {
        setValue(value, forKey: AbsoluteConfigKey(key))
    }

    /// Sets or removes a value for a dot-separated string configuration key.
    /// - Parameters:
    ///   - value: The configuration value to store, or `nil` to remove the value.
    ///   - key: The dot-separated string key path.
    public func setValue(_ value: ConfigValue?, forKey key: String) {
        setValue(value, forKey: AbsoluteConfigKey(ConfigKey(key)))
    }

    /// Removes the value stored for an absolute configuration key.
    /// - Parameter key: The absolute configuration key.
    public func removeValue(forKey key: AbsoluteConfigKey) {
        setValue(nil, forKey: key)
    }

    /// Removes the value stored for a relative configuration key.
    /// - Parameter key: The relative configuration key.
    public func removeValue(forKey key: ConfigKey) {
        setValue(nil, forKey: key)
    }

    /// Removes the value stored for a dot-separated string configuration key.
    /// - Parameter key: The dot-separated string key path.
    public func removeValue(forKey key: String) {
        setValue(nil, forKey: key)
    }

    /// Installs this fixture's reader reference and contextual metadata onto a SwiftUI view hierarchy.
    /// - Parameters:
    ///   - content: The root content view to configure.
    ///   - context: Optional contextual configuration metadata.
    /// - Returns: A view configured with this fixture's reader reference and context.
    @MainActor
    @SwiftUI.ViewBuilder
    public func install<Content: SwiftUI.View>(
        _ content: Content,
        context: ConfigurationContext = [:]
    ) -> some SwiftUI.View {
        content
            .configurationReader(reference)
            .configurationContext(context)
    }
}
