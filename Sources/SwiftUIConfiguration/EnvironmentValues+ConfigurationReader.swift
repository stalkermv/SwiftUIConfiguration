//
//  EnvironmentValues+ConfigurationReader.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation
import SwiftUI

/// An identity-bearing reference to an upstream `ConfigReader`.
public final class ConfigurationReaderReference: Sendable {
    /// The wrapped configuration reader.
    public let reader: ConfigReader
    /// A unique identifier representing the identity of this reader instance.
    public let id: UUID

    /// Creates a new configuration reader reference.
    /// - Parameters:
    ///   - reader: The upstream `ConfigReader`.
    ///   - id: The stable unique identifier. Defaults to a new `UUID`.
    public init(_ reader: ConfigReader, id: UUID = UUID()) {
        self.reader = reader
        self.id = id
    }
}

/// Internal combined environment container holding reader reference and context.
struct ConfigurationEnvironment: Sendable, Equatable {
    var reference: ConfigurationReaderReference?
    var context: ConfigurationContext = [:]

    static func == (lhs: ConfigurationEnvironment, rhs: ConfigurationEnvironment) -> Bool {
        lhs.reference?.id == rhs.reference?.id && lhs.context == rhs.context
    }
}

private struct ConfigurationEnvironmentKey: EnvironmentKey {
    static let defaultValue = ConfigurationEnvironment()
}

extension EnvironmentValues {
    var configurationEnvironment: ConfigurationEnvironment {
        get { self[ConfigurationEnvironmentKey.self] }
        set { self[ConfigurationEnvironmentKey.self] = newValue }
    }
}

extension View {
    /// Sets the configuration reader for this view hierarchy.
    /// - Parameter reference: The configuration reader reference.
    /// - Returns: A view configured with the given reader reference.
    public func configurationReader(_ reference: ConfigurationReaderReference) -> some View {
        transformEnvironment(\.configurationEnvironment) { env in
            env.reference = reference
        }
    }

    /// Merges contextual metadata into the configuration environment for this view hierarchy.
    /// - Parameter context: The configuration context dictionary to merge.
    /// - Returns: A view configured with the merged context.
    public func configurationContext(_ context: ConfigurationContext) -> some View {
        transformEnvironment(\.configurationEnvironment) { env in
            for (key, value) in context {
                env.context[key] = value
            }
        }
    }
}
