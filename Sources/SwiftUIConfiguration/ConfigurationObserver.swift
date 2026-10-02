//
//  ConfigurationObserver.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation
import SwiftUI

/// Errors representing configuration availability issues.
public enum ConfigurationAvailabilityError: Error, Sendable, Equatable {
    /// No `ConfigurationReaderReference` was found in the environment.
    case missingReader
}

/// The lifecycle phase of a configuration property.
public enum ConfigurationPhase<Value: Sendable>: Sendable {
    /// Initial phase displaying the declared fallback value before any watch emission.
    case initial(Value)
    /// Live phase displaying an actively observed configuration value.
    case live(Value, updatedAt: Date)
    /// Failed phase retaining the last valid value along with the encountered error.
    case failed(lastValue: Value, error: any Error)
    /// Unavailable phase indicating a missing reader in the environment.
    case unavailable(ConfigurationAvailabilityError)
}

/// Projection metadata for an observed configuration property.
public struct ConfigurationProjection<Value: Sendable>: Sendable {
    /// The current configuration value.
    public let value: Value
    /// The current phase of the configuration lifecycle.
    public let phase: ConfigurationPhase<Value>
    /// The active error if the phase is `.failed` or `.unavailable`.
    public var error: (any Error)? {
        switch phase {
        case .failed(_, let error):
            return error
        case .unavailable(let error):
            return error
        case .initial, .live:
            return nil
        }
    }
    /// The timestamp of the last successful update.
    public let lastUpdate: Date?

    /// Creates a configuration projection.
    public init(
        value: Value,
        phase: ConfigurationPhase<Value>,
        lastUpdate: Date? = nil
    ) {
        self.value = value
        self.phase = phase
        self.lastUpdate = lastUpdate
    }
}

/// Unique identity used to detect whether configuration watcher needs to be restarted.
struct ConfigurationIdentity: Hashable, Sendable {
    let key: ConfigKey
    let bindingIdentity: String
    let bindingType: ConfigType
    let bindingPolicy: ConfigurationValuePolicy
    let readerID: UUID?
    let effectiveContext: ConfigurationContext
}

/// Storage controller managing the lifecycle, task ownership, and projection state for `@Configuration`.
@MainActor
final class _ConfigurationStorage<Value: Sendable>: ObservableObject {
    @Published private(set) var projection: ConfigurationProjection<Value>
    private(set) var currentIdentity: ConfigurationIdentity?
    private var currentTask: Task<Void, Never>?

    init(defaultValue: Value) {
        self.projection = ConfigurationProjection(
            value: defaultValue,
            phase: .initial(defaultValue),
            lastUpdate: nil
        )
    }

    deinit {
        currentTask?.cancel()
    }

    func reconcile(key: ConfigurationKey<Value>, environment: ConfigurationEnvironment) {
        var effectiveContext = key.key.context
        for (k, v) in environment.context {
            effectiveContext[k] = v
        }
        let effectiveKey = ConfigKey(key.key.components, context: effectiveContext)
        let identity = ConfigurationIdentity(
            key: effectiveKey,
            bindingIdentity: key.binding.identity,
            bindingType: key.binding.type,
            bindingPolicy: key.binding.policy,
            readerID: environment.reference?.id,
            effectiveContext: effectiveContext
        )

        guard identity != currentIdentity else { return }

        currentTask?.cancel()
        currentTask = nil
        currentIdentity = identity

        guard let reference = environment.reference else {
            projection = ConfigurationProjection(
                value: key.defaultValue,
                phase: .unavailable(.missingReader),
                lastUpdate: nil
            )
            return
        }

        projection = ConfigurationProjection(
            value: key.defaultValue,
            phase: .initial(key.defaultValue),
            lastUpdate: nil
        )

        let reader = reference.reader
        let isSecret = key.isSecret
        let defaultValue = key.defaultValue
        let binding = key.binding

        currentTask = Task { [weak self, reader, effectiveKey, isSecret, defaultValue, binding, identity] in
            do {
                try await binding.watch(reader, effectiveKey, isSecret, defaultValue) { [weak self] result in
                    guard !Task.isCancelled else { return }
                    await self?.consume(result: result, identity: identity)
                }
            } catch is CancellationError {
                // Cancellation is normal lifecycle transition
            } catch {
                guard !Task.isCancelled else { return }
                self?.consume(result: .failure(error), identity: identity)
            }
        }
    }

    @MainActor
    func consume(result: Result<Value, any Error>, identity: ConfigurationIdentity) {
        guard currentIdentity == identity else { return }
        switch result {
        case .success(let value):
            let now = Date()
            projection = ConfigurationProjection(
                value: value,
                phase: .live(value, updatedAt: now),
                lastUpdate: now
            )
        case .failure(let error):
            if error is CancellationError {
                return
            }
            projection = ConfigurationProjection(
                value: projection.value,
                phase: .failed(lastValue: projection.value, error: error),
                lastUpdate: projection.lastUpdate
            )
        }
    }
}
