//
//  ConfigurationEmissionSink.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Foundation

/// Delivers a watch's results to its storage.
///
/// It holds the storage weakly and is bound to one subscription generation, so a result that
/// arrives after the storage was released or the subscription was replaced is dropped.
struct ConfigurationEmissionSink<Value: Sendable>: Sendable {
    private weak var storage: ConfigurationStorage<Value>?
    private let generation: UInt64

    init(storage: ConfigurationStorage<Value>, generation: UInt64) {
        self.storage = storage
        self.generation = generation
    }

    /// Applies a result if its subscription is still the active one.
    @MainActor
    func publish(_ result: Result<Value, any Error>) {
        guard let storage, storage.accepts(generation: generation) else { return }
        storage.apply(result)
    }

    /// Applies an error thrown by the watch itself, under the same rule.
    @MainActor
    func publishOuterFailure(_ error: any Error) {
        guard let storage, storage.accepts(generation: generation) else { return }
        guard !Task.isCancelled, !(error is CancellationError) else { return }
        storage.apply(.failure(error))
    }
}
