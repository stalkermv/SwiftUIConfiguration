//
//  ConfigurationEmissionSink.swift
//  SwiftUIConfiguration
//

import Foundation

/// The one route an accepted emission takes into a mounted subscription's storage.
///
/// A watch operation receives a `@Sendable` yield callback that can be invoked from a context
/// outliving the task that started it — including an uncancelled detached task that fires after
/// the subscription was replaced, or after the mounted storage was torn down. That callback is
/// handed a sink rather than the storage itself, and the sink holds the storage weakly, so a late
/// emission finds nothing and is dropped instead of resurrecting a storage that should be gone.
///
/// A generation token guards the remaining case: the storage is still alive, but the
/// subscription that produced this emission has been replaced.
struct ConfigurationEmissionSink<Value: Sendable>: Sendable {
    /// The storage this sink forwards to, held weakly.
    ///
    /// It is weak because the storage owns the task awaiting the watch, and the watch is what
    /// invokes this sink. A strong reference here would close that cycle and make every storage
    /// self-retaining, so `deinit` would never run and teardown would never cancel.
    private weak var storage: ConfigurationStorage<Value>?

    /// The subscription generation this sink is bound to.
    private let generation: UInt64

    init(storage: ConfigurationStorage<Value>, generation: UInt64) {
        self.storage = storage
        self.generation = generation
    }

    /// The storage, or `nil` once it has been deallocated.
    @MainActor
    var target: ConfigurationStorage<Value>? { storage }

    /// Forwards an emission, rejecting it when the subscription generation no longer matches.
    ///
    /// Semantic identity alone cannot decide this: after A → B → A the contract is equal to the
    /// original, yet the late emission must still be dropped.
    @MainActor
    func publish(_ result: Result<Value, any Error>) {
        guard let storage, storage.accepts(generation: generation) else { return }
        storage.apply(result)
    }

    /// Forwards an error raised outside the emission callback, under the same guard.
    @MainActor
    func publishOuterFailure(_ error: any Error) {
        guard let storage, storage.accepts(generation: generation) else { return }
        guard !Task.isCancelled else { return }
        guard !(error is CancellationError) else { return }
        storage.apply(.failure(error))
    }
}
