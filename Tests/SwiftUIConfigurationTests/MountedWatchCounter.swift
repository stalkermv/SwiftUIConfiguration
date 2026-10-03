//
//  MountedWatchCounter.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

/// A watch that records how many subscriptions the mounted views start and end.
///
/// It is the mounted-suite counterpart to `ConfigurationLifecycleFixture`, and it is what makes
/// "exactly one active watch" an assertion about the mounted view tree rather than about a
/// storage object in isolation.
///
/// Every wait is bounded and reports whether it was satisfied, so a timeout fails the test that
/// asked for it rather than silently passing.
actor MountedWatchCounter {
    /// One entry per watch, registered before any suspension so that a later finish for a
    /// different token cannot disturb this one.
    private struct LiveWatch {
        /// The continuation parked in this watch, once it has installed one.
        var continuation: CheckedContinuation<Void, Never>?
        /// Whether this watch has already been finished.
        var isFinished: Bool
    }

    private(set) var startCount: Int = 0
    private(set) var terminationCount: Int = 0
    private(set) var activeCount: Int = 0

    /// Every started watch that has not yet been finished, keyed by its own token.
    ///
    /// Keying by token is what makes finishing idempotent *per watch*: a duplicate finish for
    /// token A looks up A, finds it already finished, and returns — it cannot fall through to a
    /// shared counter and decrement the accounting of whatever watch is currently active.
    private var live: [UUID: LiveWatch] = [:]

    /// The most recent yield callback handed to a watch, so a test can drive a real emission
    /// through the mounted subscription rather than asserting on bookkeeping alone.
    private var capturedYield: ConfigurationYield<String>?

    /// The optional watch's yield callback, kept separately so neither overwrites the other.
    private var capturedOptionalYield: ConfigurationYield<String?>?

    /// Watch tokens in start order, so a test can address one specific watch by index.
    private var tokenOrder: [UUID] = []

    /// Builds a string descriptor whose watch is driven by this counter.
    func makeDescriptor(
        key: String = "mounted.key",
        defaultValue: String = "declared-default"
    ) -> ConfigurationKey<String> {
        ConfigurationKey(
            ConfigKey(key),
            default: defaultValue,
            binding: ConfigurationValueBinding { [self] _, _, _, _, yield in
                await self.runWatch(yield: yield)
            }
        )
    }

    /// The counts, for a failure message that explains what actually happened.
    var counts: (started: Int, terminated: Int, active: Int) {
        (startCount, terminationCount, activeCount)
    }

    /// Starts a watch that suspends until it is finished or cancelled.
    ///
    /// This is the counter's own entry point, used both by ``makeDescriptor(key:defaultValue:)``
    /// and by the counterexample tests that need to overlap watches deliberately. It is not a
    /// test-only hook: it is the same watch the descriptor drives.
    func startWatch() async {
        await runWatch(yield: { _ in })
    }

    /// Suspends until this watch is cancelled.
    private func runWatch(yield: @escaping ConfigurationYield<String>) async {
        let token = UUID()
        capturedYield = yield
        // Register before any suspension point. A finish can only be a no-op for this token if
        // the token is already known, so the entry has to exist before cancellation can arrive.
        live[token] = LiveWatch(continuation: nil, isFinished: false)
        tokenOrder.append(token)
        retainedYields.append(yield)
        startCount += 1
        activeCount += 1

        await withTaskCancellationHandler {
            // Cancellation may already have been requested before this body runs.
            if Task.isCancelled {
                finishWatch(token: token)
                return
            }
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                // Cancellation can land between the check above and here.
                guard !Task.isCancelled, live[token]?.isFinished == false else {
                    continuation.resume()
                    return
                }
                live[token]?.continuation = continuation
            }
        } onCancel: { [self] in
            Task { await self.finishWatch(token: token) }
        }
    }

    /// Resumes one watch and records its termination exactly once for that watch.
    ///
    /// Finishing an already-finished token, or an unknown one, does nothing at all — in
    /// particular it never touches the global counts, because doing so would let a duplicate or
    /// stale finish corrupt an unrelated watch that happens to be running.
    private func finishWatch(token: UUID) {
        guard var watch = live[token], !watch.isFinished else { return }
        watch.isFinished = true
        live[token] = watch

        activeCount -= 1
        terminationCount += 1

        if let continuation = watch.continuation {
            live[token] = nil
            continuation.resume()
        }
    }

    /// Publishes a value through the yield callback the mounted watch was given.
    func emit(_ result: Result<String, any Error>) async {
        await capturedYield?(result)
    }

    /// Finishes a watch by its start index, for tests that need to overlap two watches.
    ///
    /// Indexes start at zero in start order, so a test can target one specific watch rather than
    /// whichever one happens to be most recent.
    func finishWatch(atStartIndex index: Int) {
        guard index >= 0, index < tokenOrder.count else { return }
        finishWatch(token: tokenOrder[index])
    }

    /// Waits for the given number of started subscriptions.
    ///
    /// - Returns: Whether the count was reached before the deadline.
    @discardableResult
    func waitForStarts(_ target: Int) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while startCount < target {
            if ContinuousClock.now >= deadline { return startCount >= target }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }

    /// Waits for the given number of terminated subscriptions.
    ///
    /// - Returns: Whether the count was reached before the deadline.
    @discardableResult
    func waitForTerminations(_ target: Int) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while terminationCount < target {
            if ContinuousClock.now >= deadline { return terminationCount >= target }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }

    /// An optional-typed descriptor whose watch is driven by this counter.
    func makeOptionalDescriptor(
        key: String = "mounted.optional.key"
    ) -> ConfigurationKey<String?> {
        let binding = ConfigurationValueBinding<String?> { [self] _, _, _, _, yield in
            await self.runOptionalWatch(yield: yield)
        }
        return ConfigurationKey(ConfigKey(key), default: nil, binding: binding)
    }

    /// The optional counterpart of ``runWatch(yield:)``.
    private func runOptionalWatch(yield: @escaping ConfigurationYield<String?>) async {
        let token = UUID()
        live[token] = LiveWatch(continuation: nil, isFinished: false)
        tokenOrder.append(token)
        retainedOptionalYields.append(yield)
        startCount += 1
        activeCount += 1
        capturedOptionalYield = yield

        await withTaskCancellationHandler {
            if Task.isCancelled {
                finishWatch(token: token)
                return
            }
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                guard live[token]?.isFinished == false else {
                    continuation.resume()
                    return
                }
                live[token]?.continuation = continuation
                if Task.isCancelled {
                    finishWatch(token: token)
                }
            }
        } onCancel: { [self] in
            Task { await self.finishWatch(token: token) }
        }
    }

    /// Publishes a value through the optional watch's yield callback.
    func emitOptional(_ result: Result<String?, any Error>) async {
        await capturedOptionalYield?(result)
    }

    /// The yield callback a specific watch was given, retained after that watch finished.
    ///
    /// A real provider keeps its callback alive too, and can fire it from a detached task that
    /// nothing cancelled. That is the case a generation guard exists for, and it cannot be
    /// reproduced with the currently-live callback.
    func retainedYield(atStartIndex index: Int) -> ConfigurationYield<String>? {
        guard index >= 0, index < retainedYields.count else { return nil }
        return retainedYields[index]
    }

    /// Every string watch's yield callback, in start order.
    private var retainedYields: [ConfigurationYield<String>] = []

    /// Every optional watch's yield callback, in start order.
    private var retainedOptionalYields: [ConfigurationYield<String?>] = []
}
