//
//  MountedStrategyCounterCompletionTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// The counter must be able to finish without a host cancelling it.
///
/// The production bindings end their own watch: a parser stop token returns from the loop, and a
/// finite provider ends its updates sequence. Those completions are ordinary returns, and the
/// counter has to record them and release its bookkeeping without being told to. If it cannot, a
/// mounted test can only ever observe termination by cancelling, which is what makes an untested
/// counter look correct.
///
/// This suite runs against the counter directly — no window, no host cancel — so what it measures
/// is the counter's own completion handling.

@Suite("Mounted Strategy Counter Completion Tests", .serialized)
struct MountedStrategyCounterCompletionTests {
    /// A strategy whose parser stops the watch with a sentinel, the String source path.
    private struct StringStopStrategy: ConfigurationParseStrategy {
        typealias Input = String
        typealias Output = String

        static let stopToken = "stop"

        func parse(_ input: String) throws -> String {
            guard input != Self.stopToken else { throw CancellationError() }
            return input
        }
    }

    /// The Int source path's equivalent.
    private struct IntStopStrategy: ConfigurationParseStrategy {
        typealias Input = Int
        typealias Output = Int

        static let stopCode = -1

        func parse(_ input: Int) throws -> Int {
            guard input != Self.stopCode else { throw CancellationError() }
            return input
        }
    }

    /// Waits, with a bounded deadline, for the counter to record a termination on its own.
    ///
    /// The counter's termination count is the only honest signal here: the task is awaited after
    /// the observation, so a counter that cannot finish without a cancel shows up as a failure
    /// rather than as a hang.
    private static func waitForNaturalTermination<Payload: Sendable>(
        _ counter: MountedStrategyWatchCounter<Payload>,
        timeout: Duration
    ) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while ContinuousClock.now < deadline {
            if await counter.counts.terminated >= 1 { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return await counter.counts.terminated >= 1
    }

    @Test("The counter finishes on its own when a String parser stops the watch")
    func stringStopTerminatesCounter() async throws {
        let key = AbsoluteConfigKey(stringLiteral: "counter.stop.string")
        let provider = MutableInMemoryProvider(initialValues: [
            key: ConfigValue(.string("live"), isSecret: false)
        ])
        let counter = MountedStrategyWatchCounter<String>()
        let declared = ConfigurationKey<String>(
            ConfigKey("counter.stop.string"),
            default: "declared",
            strategy: StringStopStrategy()
        )
        let descriptor = await counter.makeDescriptor(
            key: "counter.stop.string",
            defaultValue: "declared",
            strategy: declared
        )

        let task = Task {
            try await descriptor.binding.watch(
                ConfigReader(providers: [provider]),
                descriptor.key,
                descriptor.isSecret,
                descriptor.defaultValue
            ) { _ in }
        }
        try await Task.sleep(for: .milliseconds(80))
        #expect(await counter.waitForStarts(1))

        provider.setValue(
            ConfigValue(.string(StringStopStrategy.stopToken), isSecret: false),
            forKey: key
        )

        // No host cancel here: only the parser can end this watch.
        //
        // Awaiting the task *first* would hang forever against a counter that cannot finish on its
        // own — which is the regression this suite catches — so the natural-termination claim is
        // observed under a bound, and the failure path releases the watch before the test exits.
        // The expect is evaluated before cleanup, so a counter that never ends still fails.
        let endedNaturally = await Self.waitForNaturalTermination(counter, timeout: .seconds(3))
        if !endedNaturally {
            task.cancel()
            _ = await task.result
            Issue.record("the counter did not finish when the watch ended on its own")
            return
        }
        _ = await task.result
        let counts = await counter.counts
        #expect(counts.active == 0)
    }

    @Test("The counter finishes on its own when an Int parser stops the watch")
    func intStopTerminatesCounter() async throws {
        let key = AbsoluteConfigKey(stringLiteral: "counter.stop.int")
        let provider = MutableInMemoryProvider(initialValues: [
            key: ConfigValue(.int(7), isSecret: false)
        ])
        let counter = MountedStrategyWatchCounter<Int>()
        let declared = ConfigurationKey<Int>(
            ConfigKey("counter.stop.int"),
            default: 0,
            strategy: IntStopStrategy()
        )
        let descriptor = await counter.makeDescriptor(
            key: "counter.stop.int",
            defaultValue: 0,
            strategy: declared
        )

        let task = Task {
            try await descriptor.binding.watch(
                ConfigReader(providers: [provider]),
                descriptor.key,
                descriptor.isSecret,
                descriptor.defaultValue
            ) { _ in }
        }
        try await Task.sleep(for: .milliseconds(80))
        #expect(await counter.waitForStarts(1))

        provider.setValue(
            ConfigValue(.int(IntStopStrategy.stopCode), isSecret: false),
            forKey: key
        )

        let endedNaturally = await Self.waitForNaturalTermination(counter, timeout: .seconds(3))
        if !endedNaturally {
            task.cancel()
            _ = await task.result
            Issue.record("the counter did not finish when the Int watch ended on its own")
            return
        }
        _ = await task.result
        let counts = await counter.counts
        #expect(counts.active == 0)
    }
}
