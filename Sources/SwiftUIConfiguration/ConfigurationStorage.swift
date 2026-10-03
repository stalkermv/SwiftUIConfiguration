//
//  ConfigurationStorage.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation
import Observation

/// The observed storage that owns one mounted configuration subscription.
///
/// The snapshot is stored once. Value, phase, and receipt timestamp cannot drift apart
/// because they are a single ``ConfigurationProjection`` value.
///
/// Lifecycle bookkeeping — the active subscription, its task, and the next generation —
/// is `@ObservationIgnored`. Those change as a normal consequence of reconciliation and must
/// not invalidate a body that only reads the projection.
@MainActor
@Observable
final class ConfigurationStorage<Value: Sendable> {
    /// The current snapshot. Reading this property establishes observation.
    private(set) var projection: ConfigurationProjection<Value>

    /// The subscription currently in force, retained for as long as it is cached.
    @ObservationIgnored private var subscription: ConfigurationSubscription<Value>?

    /// The owned task bridging the synchronous wrapper lifecycle to the asynchronous watch.
    @ObservationIgnored private var watchTask: Task<Void, Never>?

    /// The generation handed to the next subscription started here.
    @ObservationIgnored private var nextGeneration: UInt64 = 0

    /// The descriptor this storage exposed while no reader was available.
    ///
    /// Retained rather than hashed: the absence path compares descriptors by object identity,
    /// and holding the reference keeps that identity valid while it is being compared.
    @ObservationIgnored private var absentDescriptor: ConfigurationKey<Value>?

    /// Creates storage positioned at the descriptor's declared default.
    init(defaultValue: Value) {
        self.projection = ConfigurationProjection(
            value: defaultValue,
            phase: .initial,
            lastUpdate: nil
        )
    }

    deinit {
        // Teardown must not leave a self-retaining task running.
        watchTask?.cancel()
    }

    /// Reconciles the mounted subscription against the current descriptor and environment.
    ///
    /// Equal reconciliation is a no-op: it neither resets a live or failed value nor starts a
    /// second watch.
    func reconcile(key: ConfigurationKey<Value>, environment: ConfigurationEnvironment) {
        guard let reference = environment.reference else {
            exposeMissingReader(key: key)
            return
        }

        // A reader is present again, so the absence contract no longer applies.
        absentDescriptor = nil

        let context = ConfigurationSubscription.effectiveContext(of: key, environment: environment)

        if let existing = subscription,
            existing.matches(key: key, reference: reference, context: context)
        {
            // Same contract, same reference, same effective context: keep the live watch and
            // the value it has already published. The stored subscription already retains the
            // same descriptor instance, so there is nothing to refresh.
            return
        }

        restart(key: key, reference: reference, context: context)
    }

    /// Cancels any active subscription and exposes the declared default with no reader.
    private func exposeMissingReader(key: ConfigurationKey<Value>) {
        // The contract in force while there is no reader still has to be compared. A storage
        // with no subscription has nothing else recording which descriptor it last exposed, so
        // without this the absence path cannot tell "same descriptor again" from "a different
        // descriptor arrived" — and a new declaration's default would silently never appear.
        //
        // Identity is the only comparison: the cached descriptor is retained, so its
        // `ObjectIdentifier` stays valid for exactly as long as this comparison matters.
        if let absent = absentDescriptor {
            if absent === key {
                // Same descriptor, still absent: repeated reconciliation must not churn.
                return
            }
        } else if projection.phase.isUnavailableMissingReader {
            // Already absent and already reporting that absence, with no descriptor to compare
            // against: nothing to change.
            return
        }

        invalidateAndCancel()
        absentDescriptor = key
        projection = ConfigurationProjection(
            value: key.defaultValue,
            phase: .unavailable(.missingReader),
            lastUpdate: nil
        )
    }

    /// Replaces the active subscription with a new one for the given contract.
    private func restart(
        key: ConfigurationKey<Value>,
        reference: ConfigurationReaderReference,
        context: ConfigurationContext
    ) {
        // Invalidate first, then cancel, then reset. Invalidating before cancelling guarantees
        // that a callback already in flight cannot publish into the new state.
        invalidateAndCancel()

        nextGeneration += 1
        let generation = nextGeneration
        let subscription = ConfigurationSubscription(
            key: key,
            reference: reference,
            context: context,
            generation: generation
        )
        self.subscription = subscription

        // The declared default is exposed synchronously, before any async emission.
        projection = ConfigurationProjection(
            value: key.defaultValue,
            phase: .initial,
            lastUpdate: nil
        )

        let reader = reference.reader
        let effectiveKey = subscription.effectiveKey
        let isSecret = key.isSecret
        let defaultValue = key.defaultValue
        let binding = key.binding

        // The sink holds the storage weakly, so this storage can still deallocate and cancel the
        // task in `deinit`. A strong binding would close the cycle — the task waits on the watch,
        // the watch waits on the task — and teardown would never run.
        let sink = ConfigurationEmissionSink(storage: self, generation: generation)

        watchTask = Task {
            do {
                try await binding.watch(reader, effectiveKey, isSecret, defaultValue) { result in
                    await sink.publish(result)
                }
            } catch is CancellationError {
                // Cancellation is a normal lifecycle transition, not a failure.
            } catch {
                // No `await`: the task already runs on the main actor's executor here, and the
                // compiler confirms the hop is unnecessary.
                sink.publishOuterFailure(error)
            }
        }
    }

    /// Invalidates the current subscription and cancels its task.
    private func invalidateAndCancel() {
        subscription = nil
        watchTask?.cancel()
        watchTask = nil
    }

    /// Whether a generation token still identifies the active subscription.
    ///
    /// Both emission callbacks and outer errors pass through here, so a cancelled or replaced
    /// subscription can publish neither, even when invoked later from an uncancelled task.
    func accepts(generation: UInt64) -> Bool {
        subscription?.generation == generation
    }

    /// Applies an accepted result to the observed snapshot.
    func apply(_ result: Result<Value, any Error>) {
        switch result {
        case .success(let value):
            // Every accepted emission is live and stamps its receipt time, including an equal
            // value or nil. lastUpdate is when the emission arrived, not when the value changed.
            let receipt = Date()
            projection = ConfigurationProjection(value: value, phase: .live, lastUpdate: receipt)
        case .failure(let error):
            guard !(error is CancellationError) else { return }
            // Failure retains the last successful value and its timestamp.
            projection = ConfigurationProjection(
                value: projection.value,
                phase: .failed(error),
                lastUpdate: projection.lastUpdate
            )
        }
    }
}
