//
//  ConfigurationLifecycleFixture.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
@testable import SwiftUIConfiguration

/// Deterministic, actor-backed test fixture for configuration lifecycle testing.
actor ConfigurationLifecycleFixture<Value: Sendable> {
    private var startContinuations: [CheckedContinuation<Void, Never>] = []
    private var terminationContinuations: [CheckedContinuation<Void, Never>] = []
    private(set) var activeWatchersCount: Int = 0
    private(set) var totalStartedCount: Int = 0
    private(set) var totalTerminatedCount: Int = 0

    private var currentYield: (@Sendable (Result<Value, any Error>) async -> Void)?
    private var setupError: (any Error)?

    init(setupError: (any Error)? = nil) {
        self.setupError = setupError
    }

    func makeBinding(
        identity: String = "fixture",
        type: ConfigType = .string,
        policy: ConfigurationValuePolicy = .defaultValue
    ) -> ConfigurationValueBinding<Value> {
        ConfigurationValueBinding<Value>(
            identity: identity,
            type: type,
            policy: policy
        ) { [weak self] reader, key, isSecret, defaultValue, yield in
            if let self {
                try await self.runWatch(yield: yield)
            }
        }
    }

    private func runWatch(yield: @escaping ConfigurationYield<Value>) async throws {
        activeWatchersCount += 1
        totalStartedCount += 1
        currentYield = yield

        let startWaiters = startContinuations
        startContinuations.removeAll()
        for continuation in startWaiters {
            continuation.resume()
        }

        if let error = setupError {
            finishWatcher()
            throw error
        }

        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                terminationContinuations.append(continuation)
            }
        } onCancel: {
            Task { [weak self] in
                await self?.finishWatcher()
            }
        }
    }

    private func finishWatcher() {
        guard activeWatchersCount > 0 else { return }
        activeWatchersCount -= 1
        totalTerminatedCount += 1
        currentYield = nil
        let termWaiters = terminationContinuations
        terminationContinuations.removeAll()
        for continuation in termWaiters {
            continuation.resume()
        }
    }

    func waitForStart(targetCount: Int = 1) async {
        while totalStartedCount < targetCount {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                startContinuations.append(continuation)
            }
        }
    }

    func waitForTermination(targetCount: Int = 1) async {
        while totalTerminatedCount < targetCount {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                terminationContinuations.append(continuation)
            }
        }
    }

    func emit(_ result: Result<Value, any Error>) async {
        if let yield = currentYield {
            await yield(result)
        }
    }

    func getCurrentYield() -> ConfigurationYield<Value>? {
        currentYield
    }
}
