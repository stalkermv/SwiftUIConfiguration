//
//  ConfigurationProjection.swift
//  SwiftUIConfiguration
//

import Foundation

/// An immutable, coherent snapshot of an observed configuration value.
///
/// The value, phase, and receipt timestamp are stored exactly once so that
/// `wrappedValue` and `projectedValue` can never disagree.
///
/// - Note: This type intentionally does not conform to `Equatable`. `Value` is only
///   `Sendable`, and requiring `Equatable` would narrow the public API. Every accepted
///   emission therefore notifies observation, including equal-value emissions, which is
///   the documented behavior: `lastUpdate` is the receipt time of the last successful
///   emission, not the time of the last distinct value change.
public struct ConfigurationProjection<Value: Sendable>: Sendable {
    /// The current configuration value.
    public let value: Value
    /// The current lifecycle phase.
    public let phase: ConfigurationPhase
    /// The receipt time of the last successful emission, or `nil` before the first one.
    ///
    /// Failure does not clear this: a failed watch retains the value and timestamp of
    /// the last successful emission.
    public let lastUpdate: Date?

    /// The error implied by the current phase, derived from the phase alone.
    ///
    /// There is no separately stored error, so a consumer cannot observe contradictory
    /// metadata. `.failed` and `.unavailable` report their associated error;
    /// `.initial` and `.live` report `nil`.
    public var error: (any Error)? {
        switch phase {
        case .failed(let error):
            return error
        case .unavailable(let availabilityError):
            return availabilityError
        case .initial, .live:
            return nil
        }
    }

    /// Creates a projection.
    ///
    /// This initializer is internal on purpose: consumers cannot construct a snapshot
    /// whose phase and value contradict each other. There is no separate error
    /// parameter, because the error is computed from the phase.
    init(value: Value, phase: ConfigurationPhase, lastUpdate: Date?) {
        self.value = value
        self.phase = phase
        self.lastUpdate = lastUpdate
    }
}
