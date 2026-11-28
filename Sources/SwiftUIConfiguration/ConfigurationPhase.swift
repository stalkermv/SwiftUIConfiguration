//
//  ConfigurationPhase.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Foundation

/// The lifecycle phase of a configuration property.
///
/// A missing key is not a failure: it produces a normal `.live` emission of the declared
/// default (or `nil` for an optional key). A value that cannot be converted to the key's type is
/// a failure: the phase becomes `.failed`, the last good value and its `lastUpdate` are kept,
/// and the watch keeps running, so a later valid value recovers. A failing watch or setup also
/// reports `.failed`.
public enum ConfigurationPhase: Sendable {
    /// The declared default is shown; no value has been read yet.
    case initial
    /// A value has been read.
    case live
    /// A conversion, watch or setup failure occurred. The last successful value is retained.
    case failed(any Error)
    /// No configuration reader is available in the environment.
    ///
    /// Attach one with `View.configurationReader(_:)`. The declared default is exposed.
    case missingReader
}

extension ConfigurationPhase {
    /// Whether this is the `.missingReader` phase.
    var isMissingReader: Bool {
        if case .missingReader = self { return true }
        return false
    }
}
