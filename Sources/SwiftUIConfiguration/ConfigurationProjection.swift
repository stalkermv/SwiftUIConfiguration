//
//  ConfigurationProjection.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Foundation

/// The value of a `@Configuration` property together with its phase and update time.
///
/// Every received value, even an equal one, produces a new projection.
public struct ConfigurationProjection<Value: Sendable>: Sendable {
    /// The current configuration value.
    public let value: Value
    /// The current lifecycle phase.
    public let phase: ConfigurationPhase
    /// When the last value was received, or `nil` before the first one. A failure keeps it.
    public let lastUpdate: Date?

    /// The error of a `.failed` phase; `nil` for every other phase.
    public var error: (any Error)? {
        if case .failed(let error) = phase { return error }
        return nil
    }

    init(value: Value, phase: ConfigurationPhase, lastUpdate: Date?) {
        self.value = value
        self.phase = phase
        self.lastUpdate = lastUpdate
    }
}
