//
//  EnvironmentValues+ConfigurationReader.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 02.10.2025.
//

import Configuration
import Foundation
import SwiftUI

/// A reference to a `ConfigReader`, injected with `View.configurationReader(_:)`.
///
/// Views restart their subscriptions when they get a different reference, so keep one reference
/// for as long as the views should stay subscribed, for example as a property of the app.
public final class ConfigurationReaderReference: Sendable {
    /// The wrapped configuration reader.
    public let reader: ConfigReader

    /// Creates a reference to `reader`.
    public init(_ reader: ConfigReader) {
        self.reader = reader
    }
}

/// The reader reference and context a view hierarchy provides.
struct ConfigurationEnvironment: Sendable, Equatable {
    var reference: ConfigurationReaderReference?
    var context: ConfigurationContext = [:]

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

extension EnvironmentValues {
    @Entry var configurationEnvironment = ConfigurationEnvironment()
}

extension View {
    /// Sets the configuration reader for this view hierarchy.
    public func configurationReader(_ reference: ConfigurationReaderReference) -> some View {
        transformEnvironment(\.configurationEnvironment) { env in
            env.reference = reference
        }
    }

    /// Adds context values for configuration lookups in this view hierarchy.
    ///
    /// Contexts merge; a value set closer to the view wins.
    public func configurationContext(_ context: ConfigurationContext) -> some View {
        transformEnvironment(\.configurationEnvironment) { env in
            for (key, value) in context {
                env.context[key] = value
            }
        }
    }
}
