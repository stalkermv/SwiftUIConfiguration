//
//  ConfigurationLifecycleFixture.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

/// A deterministic, actor-backed watch used by the storage lifecycle tests.
///
/// The fixture lets a test drive a subscription by hand: it counts starts and terminations,
/// publishes values through the yield callback the storage handed it, and keeps the last yield
/// reachable so a test can replay a stale callback after the subscription was replaced.
///
/// Every wait here is bounded and reports whether the condition was reached, so a lifecycle
/// regression fails its test with a useful message instead of hanging the suite.
actor ConfigurationLifecycleFixture<Value: Sendable> {
    /// One entry per started watch, keyed by its own token.
    ///
    /// Per-token ownership is what makes finishing idempotent for *that* watch. A single shared
    /// slot cannot express two overlapping watches, and a global decrement on a duplicate token
    /// would silently corrupt whichever watch is currently live.
    private struct LiveWatch {
        /// The continuation parked in this watch, once it has installed one.
        var continuation: CheckedContinuation<Void, Never>?
        /// The yield callback this watch was given, retained even after it finishes so a test can
        /// fire a stale callback later.
        var yield: ConfigurationYield<Value>?
        /// Whether this watch has already been finished.
        var isFinished: Bool
    }

    private var live: [UUID: LiveWatch] = [:]
    private var tokenOrder: [UUID] = []

    private(set) var totalStartedCount: Int = 0
    private(set) var totalTerminatedCount: Int = 0
    private(set) var activeWatchersCount: Int = 0
    private(set) var capturedYield: ConfigurationYield<Value>?

    /// The error, if any, that a watch should throw right after it starts.
    private let setupError: (any Error)?

    /// The error a watch throws, held so a test can change it between subscriptions.
    private var pendingSetupError: (any Error)?

    /// This fixture's single reader reference, so repeated `environment(context:)` calls agree.
    private let readerReference = ConfigurationReaderReference(
        ConfigReader(provider: InMemoryProvider(values: [:]))
    )

    init(setupError: (any Error)? = nil) {
        self.setupError = setupError
        self.pendingSetupError = setupError
    }

    /// Makes every subsequent watch throw `error` immediately.
    ///
    /// Used to produce a *later* outer failure from an older, still-uncancelled subscription.
    func setSetupError(_ error: (any Error)?) {
        pendingSetupError = error
    }

    /// A descriptor whose watch is driven by this fixture.
    func makeDescriptor(
        defaultValue: Value,
        key: String = "fixture.key"
    ) -> ConfigurationKey<Value> {
        ConfigurationKey(ConfigKey(key), default: defaultValue, binding: makeBinding())
    }

    /// An environment carrying this fixture's reader.
    ///
    /// The reader reference is built once and reused, so two calls differing only in `context`
    /// exercise context comparison rather than reference replacement. Use
    /// ``secondEnvironment()`` when a test needs a genuinely different reference.
    func environment(context: ConfigurationContext = [:]) -> ConfigurationEnvironment {
        ConfigurationEnvironment(reference: readerReference, context: context)
    }

    /// A second, independent reader reference, for testing reference replacement.
    func secondEnvironment(context: ConfigurationContext = [:]) -> ConfigurationEnvironment {
        ConfigurationEnvironment(
            reference: ConfigurationReaderReference(
                ConfigReader(provider: InMemoryProvider(values: [:]))),
            context: context
        )
    }

    /// The bare watch capability, for building a descriptor that differs from
    /// ``makeDescriptor(defaultValue:key:)`` in something other than its default.
    func makeBinding() -> ConfigurationValueBinding<Value> {
        ConfigurationValueBinding<Value> { [self] _, _, _, _, yield in
            try await runWatch(yield: yield)
        }
    }

    /// The current counts, for a failure message that explains what actually happened.
    var counts: (started: Int, terminated: Int, active: Int) {
        (totalStartedCount, totalTerminatedCount, activeWatchersCount)
    }

    private func runWatch(yield: @escaping ConfigurationYield<Value>) async throws {
        let token = UUID()
        // Register before any suspension, so a finish can tell "unknown token" from "mine".
        live[token] = LiveWatch(continuation: nil, yield: yield, isFinished: false)
        tokenOrder.append(token)
        activeWatchersCount += 1
        totalStartedCount += 1
        // The current callback is the newest live watch's, never cleared by an older one.
        capturedYield = yield
        retainedYields.append(yield)

        if let error = pendingSetupError {
            finish(token: token)
            throw error
        }

        await withTaskCancellationHandler {
            // Cancellation can be requested before this continuation is installed. Checking
            // inside the body closes that window: without it, a watch cancelled at exactly
            // this point would park forever with nobody left to resume it.
            if Task.isCancelled {
                finish(token: token)
                return
            }
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                // A finish that already ran leaves this watch marked finished; parking here
                // would never be resumed, so resume immediately instead.
                guard live[token]?.isFinished == false else {
                    continuation.resume()
                    return
                }
                live[token]?.continuation = continuation
                if Task.isCancelled {
                    finish(token: token)
                }
            }
        } onCancel: {
            Task { [weak self] in
                await self?.finish(token: token)
            }
        }
    }

    private func finish(token: UUID) {
        guard var watch = live[token], !watch.isFinished else {
            // Unknown or already finished. Touching nothing is the point: a duplicate finish for
            // an old token must not decrement the accounting of a watch that is still running,
            // and must not clear the current callback that a newer watch owns.
            return
        }
        watch.isFinished = true
        activeWatchersCount -= 1
        totalTerminatedCount += 1

        if let continuation = watch.continuation {
            watch.continuation = nil
            live[token] = watch
            continuation.resume()
            return
        }
        live[token] = watch
    }

    /// Waits until at least `targetCount` watches have started.
    ///
    /// - Returns: `true` when the count was reached before the deadline.
    @discardableResult
    func waitForStart(targetCount: Int = 1) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while totalStartedCount < targetCount {
            if ContinuousClock.now >= deadline { return false }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }

    /// Waits until at least `targetCount` watches have terminated.
    ///
    /// - Returns: `true` when the count was reached before the deadline.
    @discardableResult
    func waitForTermination(targetCount: Int = 1) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while totalTerminatedCount < targetCount {
            if ContinuousClock.now >= deadline { return false }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }

    /// Publishes a result through the yield callback the active watch was given.
    func emit(_ result: Result<Value, any Error>) async {
        await capturedYield?(result)
    }

    /// Returns the yield callback the active watch was given, for stale-callback tests.
    func captureCurrentYield() -> ConfigurationYield<Value>? {
        capturedYield
    }

    /// Retains the yield callback for a specific watch, addressed by its start index.
    ///
    /// A test needs the callback from an *older* subscription, after it has been replaced, so it
    /// can fire it later from outside the task that owns it. That is precisely the case the
    /// generation guard exists for, and it cannot be reproduced by using the current callback.
    func retainedYield(atStartIndex index: Int) -> ConfigurationYield<Value>? {
        guard index >= 0, index < retainedYields.count else { return nil }
        return retainedYields[index]
    }

    /// Every yield callback in start order.
    private var retainedYields: [ConfigurationYield<Value>] = []

    /// Finishes every watch that has started and not yet finished.
    ///
    /// Used to let cancelled subscriptions run their own teardown — including the outer-failure
    /// path — at a moment the test chooses, so the generation guard is exercised against a
    /// delivery that arrives after the storage has already moved on.
    func finishAllWatches() {
        for token in live.keys where live[token]?.isFinished == false {
            finish(token: token)
        }
    }

    /// Finishes the watch that started at `index`, addressing one specific overlapping watch.
    func finishWatch(atStartIndex index: Int) {
        guard index >= 0, index < tokenOrder.count else { return }
        finish(token: tokenOrder[index])
    }

    /// The number of started watches that have not yet been finished.
    var liveWatchCount: Int {
        live.values.filter { !$0.isFinished }.count
    }
}
