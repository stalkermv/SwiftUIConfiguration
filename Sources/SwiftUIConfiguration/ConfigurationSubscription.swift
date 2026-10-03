//
//  ConfigurationSubscription.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

/// The identity of one configuration subscription contract.
///
/// Every component is retained rather than reduced to a hash or a string, so reconciliation
/// can compare `ObjectIdentifier` values while keeping the descriptor and reference alive.
/// A subscription stays alive exactly as long as the storage that started it.
struct ConfigurationSubscription<Value: Sendable>: Sendable {
    /// The descriptor whose contract defines this subscription.
    let key: ConfigurationKey<Value>
    /// The reader reference supplying the upstream reader.
    let reference: ConfigurationReaderReference
    /// The context actually used for lookup: environment context overriding descriptor context.
    let context: ConfigurationContext

    /// A monotonic token that distinguishes this subscription from every other.
    ///
    /// Semantic identity alone is not sufficient: after A → B → A the contract is equal to
    /// the original, yet any callback still in flight from the original subscription must be
    /// rejected. Only a distinct token per started subscription does that.
    let generation: UInt64

    /// The effective upstream key: the descriptor's key with the effective context applied.
    var effectiveKey: ConfigKey {
        ConfigKey(key.key.components, context: context)
    }

    /// Whether this subscription matches a candidate contract, ignoring generation.
    ///
    /// Comparing this way keeps the descriptor and reference retained, so `ObjectIdentifier`
    /// and reference identity stay valid for as long as the comparison result matters.
    func matches(
        key candidateKey: ConfigurationKey<Value>,
        reference candidateReference: ConfigurationReaderReference,
        context candidateContext: ConfigurationContext
    ) -> Bool {
        ObjectIdentifier(key) == ObjectIdentifier(candidateKey)
            && reference === candidateReference
            && context == candidateContext
    }
}

extension ConfigurationSubscription {
    /// Combines a descriptor's own context with the environment context.
    ///
    /// The environment context wins, so an environment-level context overrides a context
    /// baked into the descriptor's key.
    static func effectiveContext(
        of key: ConfigurationKey<Value>,
        environment: ConfigurationEnvironment
    ) -> ConfigurationContext {
        var context = key.key.context
        for (name, value) in environment.context {
            context[name] = value
        }
        return context
    }
}
