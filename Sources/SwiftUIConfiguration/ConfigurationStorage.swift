//
//  ConfigurationStorage.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import Foundation
import Observation

/// The observed state of one `@Configuration` property: its projection and its subscription.
@MainActor
@Observable
final class ConfigurationStorage<Value: Sendable> {
    /// The current snapshot.
    private(set) var projection: ConfigurationProjection<Value>

    @ObservationIgnored private var subscription: ConfigurationSubscription<Value>?

    @ObservationIgnored private var watchTask: Task<Void, Never>?

    @ObservationIgnored private var nextGeneration: UInt64 = 0

    /// The descriptor shown while no reader was available.
    @ObservationIgnored private var absentDescriptor: ConfigurationKey<Value>?

    /// Creates storage showing the declared default.
    init(defaultValue: Value) {
        self.projection = ConfigurationProjection(
            value: defaultValue,
            phase: .initial,
            lastUpdate: nil
        )
    }

    deinit {
        watchTask?.cancel()
    }

    /// Starts, keeps or restarts the subscription for the current descriptor and environment.
    ///
    /// The same descriptor, reader and effective context keep the running watch.
    func reconcile(key: ConfigurationKey<Value>, environment: ConfigurationEnvironment) {
        guard let reference = environment.reference else {
            exposeMissingReader(key: key)
            return
        }

        absentDescriptor = nil

        let context = ConfigurationSubscription.effectiveContext(of: key, environment: environment)

        if let existing = subscription,
            existing.matches(key: key, reference: reference, context: context)
        {
            return
        }

        restart(key: key, reference: reference, context: context)
    }

    /// Cancels any active subscription and exposes the declared default with no reader.
    private func exposeMissingReader(key: ConfigurationKey<Value>) {
        if let absent = absentDescriptor {
            if absent === key { return }
        } else if projection.phase.isMissingReader {
            return
        }

        invalidateAndCancel()
        absentDescriptor = key
        projection = ConfigurationProjection(
            value: key.defaultValue,
            phase: .missingReader,
            lastUpdate: nil
        )
    }

    /// Replaces the active subscription with a new one for the given contract.
    private func restart(
        key: ConfigurationKey<Value>,
        reference: ConfigurationReaderReference,
        context: ConfigurationContext
    ) {
        // Invalidate before cancelling, so a callback already in flight cannot publish.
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

        projection = ConfigurationProjection(
            value: key.defaultValue,
            phase: .initial,
            lastUpdate: nil
        )

        let reader = reference.reader
        let effectiveKey = subscription.effectiveKey
        let isSecret = key.isSecret
        let defaultValue = key.defaultValue
        let watch = key.watch

        // The sink holds the storage weakly, so the storage can deallocate and cancel the task.
        let sink = ConfigurationEmissionSink(storage: self, generation: generation)

        watchTask = Task {
            do {
                try await watch(reader, effectiveKey, isSecret, defaultValue) { result in
                    await sink.publish(result)
                }
            } catch is CancellationError {
                // A normal end of the watch, not a failure.
            } catch {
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

    /// Whether `generation` is the active subscription's; results of older ones are dropped.
    func accepts(generation: UInt64) -> Bool {
        subscription?.generation == generation
    }

    /// Applies an accepted result to the observed snapshot.
    func apply(_ result: Result<Value, any Error>) {
        switch result {
        case .success(let value):
            let receipt = Date()
            projection = ConfigurationProjection(value: value, phase: .live, lastUpdate: receipt)
        case .failure(let error):
            guard !(error is CancellationError) else { return }
            projection = ConfigurationProjection(
                value: projection.value,
                phase: .failed(error),
                lastUpdate: projection.lastUpdate
            )
        }
    }
}
