//
//  ConfigurationSubscription.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import Foundation

/// What one running watch was started with.
struct ConfigurationSubscription<Value: Sendable>: Sendable {
    let key: ConfigurationKey<Value>
    let reference: ConfigurationReaderReference
    /// The descriptor's context merged with the environment's.
    let context: ConfigurationContext
    /// Distinguishes this subscription from every other one, including an earlier one with
    /// the same descriptor, reader and context.
    let generation: UInt64

    /// The descriptor's key with the effective context.
    var effectiveKey: ConfigKey {
        ConfigKey(key.key.components, context: context)
    }

    /// Whether the subscription was started with this descriptor, reader and context.
    func matches(
        key candidateKey: ConfigurationKey<Value>,
        reference candidateReference: ConfigurationReaderReference,
        context candidateContext: ConfigurationContext
    ) -> Bool {
        key === candidateKey && reference === candidateReference && context == candidateContext
    }
}

extension ConfigurationSubscription {
    /// The descriptor's context with the environment's context on top.
    static func effectiveContext(
        of key: ConfigurationKey<Value>,
        environment: ConfigurationEnvironment
    ) -> ConfigurationContext {
        key.key.context.merging(environment.context) { _, environment in environment }
    }
}
