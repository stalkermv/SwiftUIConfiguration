//
//  ConfigurationPhase.swift
//  SwiftUIConfiguration
//

import Foundation

/// Errors representing configuration availability issues.
public enum ConfigurationAvailabilityError: Error, Sendable, Equatable {
    /// No `ConfigurationReaderReference` was found in the environment.
    case missingReader
}

/// The lifecycle phase of a configuration property.
///
/// The phase is deliberately non-generic: the observed value and its receipt timestamp
/// live exactly once in ``ConfigurationProjection``, so a phase can never disagree with
/// the value it is paired with.
///
/// A per-emission absence, conversion failure, or provider lookup failure is not
/// necessarily a failure. Optional and default-backed watches keep upstream fallback
/// semantics, so those cases produce a normal `.live` emission of `nil` or the declared
/// default. `.failed` is reserved for outer watch or setup failures and custom watch
/// callbacks that report an error.
public enum ConfigurationPhase: Sendable {
    /// The declared default is exposed before any asynchronous emission arrives.
    case initial
    /// A successful upstream emission has been accepted.
    case live
    /// A watch or setup failure occurred. The last successful value is retained.
    case failed(any Error)
    /// No reader reference is available in the environment.
    case unavailable(ConfigurationAvailabilityError)
}

extension ConfigurationPhase {
    /// Whether this phase reports that no reader is available.
    ///
    /// `ConfigurationPhase` is deliberately not `Equatable` — it carries an `any Error` — so
    /// this switches on the case instead of comparing.
    var isUnavailableMissingReader: Bool {
        if case .unavailable(.missingReader) = self { return true }
        return false
    }
}
