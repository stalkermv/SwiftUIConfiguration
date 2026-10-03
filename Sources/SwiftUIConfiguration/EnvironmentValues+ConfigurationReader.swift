//
//  EnvironmentValues+ConfigurationReader.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation
import SwiftUI

/// An identity-bearing reference to an upstream `ConfigReader`.
///
/// The reference is the identity a subscription is keyed on, so its identity is the object's own:
/// two references wrapping the same `ConfigReader` are different references, and two references
/// wrapping different readers are different references. There is deliberately no caller-supplied
/// identifier — a string or `UUID` discriminator would let two distinct readers compare equal, and
/// an equal-looking comparison that kept a stale subscription alive is worse than a restart.
///
/// Keep one reference for as long as its subscriptions should live, typically as a property on
/// the app or root owner.
public final class ConfigurationReaderReference: Sendable {
    /// The wrapped configuration reader.
    public let reader: ConfigReader

    /// Creates a configuration reader reference.
    /// - Parameter reader: The upstream `ConfigReader` this reference stands for.
    public init(_ reader: ConfigReader) {
        self.reader = reader
    }
}

/// Internal combined environment container holding reader reference and context.
struct ConfigurationEnvironment: Sendable, Equatable {
    var reference: ConfigurationReaderReference?
    var context: ConfigurationContext = [:]

    /// Compares by reader reference identity and by upstream context value equality.
    ///
    /// The reference is retained for the comparison so its `ObjectIdentifier` stays valid.
    static func == (lhs: ConfigurationEnvironment, rhs: ConfigurationEnvironment) -> Bool {
        switch (lhs.reference, rhs.reference) {
        case (nil, nil):
            return lhs.context == rhs.context
        case (let left?, let right?):
            return left === right && lhs.context == rhs.context
        default:
            return false
        }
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
    ///
    /// Merging is additive and later declarations win, so a nested view can override one key
    /// without restating the rest of its ancestors' context.
    ///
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
