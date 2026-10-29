//
//  ConfigurationStrategyLifecycleTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import SwiftUI
import Testing

@testable import SwiftUIConfiguration

/// Mounted lifecycle proof for a strategy-built key.
///
/// The binding-level tests elsewhere prove the emission rules; these prove that a strategy key
/// behaves like any other key once it is actually mounted: it renders its non-`Equatable` fields
/// from a real reader, keeps its `State` across ordinary updates, survives a failure without losing
/// its last good value, starts exactly one watch, rejects an obsolete generation's late callback,
/// and releases its watch on teardown.
///
/// Serialized because these tests mount real windows.
@Suite(
    "Configuration Strategy Lifecycle Tests",
    .serialized,
    .tags(.integration)
)
@MainActor
struct ConfigurationStrategyLifecycleTests {
    @Test("A mounted strategy key renders live fields, phase and timestamp from a real reader")
    func mountedStrategyRendersLiveValue() async {
        let log = MountedStrategyBodyLog()
        let provider = MutableInMemoryProvider(initialValues: [
            AbsoluteConfigKey(stringLiteral: "mounted.retryPolicy"): ConfigValue(.int(750), isSecret: false)
        ])
        let reference = ConfigurationReaderReference(ConfigReader(provider: provider))

        let host = MountedConfigurationHost(
            rootView: MountedStrategyProbeView(log: log, generation: 0)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await log.waitForLatest { $0.milliseconds == 750 })
        #expect(log.latest?.attempts == 5)

        let live = log.latest
        #expect(live?.phase.isLive == true)
        #expect(live?.lastUpdate != nil)
    }

    @Test("A mounted strategy key keeps its State identity across ordinary updates")
    func mountedStrategyKeepsStateIdentity() async {
        let log = MountedStrategyBodyLog()
        let host = MountedConfigurationHost(
            rootView: MountedStrategyProbeView(log: log, generation: 0)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(log.entries.isEmpty == false)

        host.setRootView(MountedStrategyProbeView(log: log, generation: 1))
        await host.pumpLayout()
        host.setRootView(MountedStrategyProbeView(log: log, generation: 2))
        await host.pumpLayout()

        // The identifier lives in `@State`, so ordinary body re-evaluations must not replace it.
        #expect(log.entries.count >= 3)
        #expect(log.stateIdentifierIsStable)
    }

    @Test("A mounted strategy key keeps its value on failure and recovers afterwards")
    func mountedStrategyRecoversFromFailure() async throws {
        let log = MountedStrategyBodyLog()
        let key = AbsoluteConfigKey(stringLiteral: "mounted.retryPolicy")
        let provider = MutableInMemoryProvider(initialValues: [
            key: ConfigValue(.int(750), isSecret: false)
        ])
        let reference = ConfigurationReaderReference(ConfigReader(provider: provider))

        let host = MountedConfigurationHost(
            rootView: MountedStrategyProbeView(log: log, generation: 0)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await log.waitForLatest { $0.milliseconds == 750 })

        // Required, not optionally read: a nil timestamp would make every later comparison pass
        // for the wrong reason.
        let good = try #require(log.latest)
        let goodUpdate = try #require(good.lastUpdate)
        let identifier = good.stateIdentifier

        // An out-of-range delay fails this emission. The projection keeps the last good value and
        // its timestamp exactly, and reports the failed phase.
        provider.setValue(ConfigValue(.int(999_999), isSecret: false), forKey: key)
        #expect(await log.waitForLatest { $0.phase.isFailed })

        let failed = try #require(log.latest)
        #expect(failed.milliseconds == good.milliseconds)
        #expect(failed.attempts == good.attempts)
        #expect(failed.lastUpdate == goodUpdate)
        #expect(failed.stateIdentifier == identifier)

        // Recovery on the same subscription, with a strictly later timestamp.
        try await Task.sleep(for: .milliseconds(5))
        provider.setValue(ConfigValue(.int(250), isSecret: false), forKey: key)
        #expect(await log.waitForLatest { $0.milliseconds == 250 && $0.phase.isLive })

        let recovered = try #require(log.latest)
        let recoveredUpdate = try #require(recovered.lastUpdate)
        #expect(recoveredUpdate > goodUpdate)
        #expect(recovered.stateIdentifier == identifier)
        #expect(log.stateIdentifierIsStable)
    }

    @Test("A strategy binding starts exactly one watch and terminates it on teardown")
    func strategyWatchStartsOnceAndTerminates() async throws {
        let declared: ConfigurationKey<MountedRetryPolicy> = ConfigurationValues().mountedRetryPolicy
        let counter = MountedStrategyWatchCounter<MountedRetryPolicy>()

        // The mounted entry points at the counter's descriptor, so the view tree's subscription
        // really runs the production strategy binding.
        let descriptor = await counter.makeDescriptor(
            key: "mounted.retryPolicy",
            defaultValue: declared.defaultValue,
            strategy: declared
        )
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:]))
        )

        let host = MountedConfigurationHost(
            rootView: MountedStrategyDescriptorProbe(
                log: MountedStrategyBodyLog(),
                descriptor: descriptor
            )
            .configurationReader(reference)
        )

        await host.pumpLayout()
        #expect(await counter.waitForStarts(1))

        // Repeated layout passes must not restart the subscription: a new watch per pass would be
        // a defect, not a refresh.
        await host.pumpLayout()
        await host.pumpLayout()
        let afterPumps = await counter.counts
        #expect(afterPumps.started == 1)
        #expect(afterPumps.active == 1)

        host.unmount()
        await host.pumpLayout()
        #expect(await counter.waitForTerminations(1))
        let afterUnmount = await counter.counts
        #expect(afterUnmount.active == 0)
    }

    @Test("An obsolete generation's retained callback cannot overwrite the current one")
    func obsoleteGenerationIsRejected() async throws {
        let declared: ConfigurationKey<MountedRetryPolicy> = ConfigurationValues().mountedRetryPolicy
        let counter = MountedStrategyWatchCounter<MountedRetryPolicy>()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:]))
        )

        // One log for the whole A → B → A sequence, so the final rendered value is observable.
        let log = MountedStrategyBodyLog()

        // Generation A.
        let firstA = await counter.makeDescriptor(
            key: "mounted.retryPolicy",
            defaultValue: declared.defaultValue,
            strategy: declared
        )
        let host = MountedConfigurationHost(
            rootView: MountedStrategyDescriptorProbe(
                log: MountedStrategyBodyLog(),
                descriptor: firstA
            )
            .configurationReader(reference)
        )
        await host.pumpLayout()
        #expect(await counter.waitForStarts(1))

        // Generation B replaces it, then generation A returns. The final subscription is the
        // second A, and only its callback is live.
        let generationB = await counter.makeDescriptor(
            key: "mounted.retryPolicy",
            defaultValue: declared.defaultValue,
            strategy: declared
        )
        host.setRootView(
            MountedStrategyDescriptorProbe(
                log: log,
                descriptor: generationB
            )
            .configurationReader(reference)
        )
        await host.pumpLayout()
        #expect(await counter.waitForStarts(2))

        let finalA = await counter.makeDescriptor(
            key: "mounted.retryPolicy",
            defaultValue: declared.defaultValue,
            strategy: declared
        )
        host.setRootView(
            MountedStrategyDescriptorProbe(
                log: log,
                descriptor: finalA
            )
            .configurationReader(reference)
        )
        await host.pumpLayout()
        #expect(await counter.waitForStarts(3))

        // Drive the *first* A's retained callback with a stale value. The counter records that
        // the callback was invoked, tagged with its own obsolete token — what must not change is
        // what the mounted projection shows, because the generation check rejects the late result.
        await counter.emitThroughCallback(
            atStartIndex: 0,
            .success(MountedRetryPolicy(milliseconds: 4_242, attempts: 99))
        )
        try await Task.sleep(for: .milliseconds(200))

        // The projection still shows the current generation's value, not the stale one.
        #expect(log.latest?.milliseconds != 4_242)
        #expect(log.stateIdentifierIsStable)

        // The counter's own record is unaffected: the callback under test is the mounted
        // subscription's, so invoking it bypasses the counter's recording wrapper entirely. That
        // is why the check that matters is the projection's, asserted above.

        let counts = await counter.counts
        #expect(counts.active == 1)

        host.unmount()
        await host.pumpLayout()
        #expect(await counter.waitForTerminations(3))
        let finalCounts = await counter.counts
        #expect(finalCounts.active == 0)
    }
}

/// A probe bound to a descriptor the test supplied, so the counter's watch is the mounted one.
///
/// The wrapper accepts a descriptor directly, so no environment override is needed to point a view
/// at a descriptor other than the macro's static peer.
struct MountedStrategyDescriptorProbe: View {
    @Configuration var retryPolicy: MountedRetryPolicy
    @State private var stateIdentifier = UUID()

    let log: MountedStrategyBodyLog
    let descriptor: ConfigurationKey<MountedRetryPolicy>

    init(log: MountedStrategyBodyLog, descriptor: ConfigurationKey<MountedRetryPolicy>) {
        self.log = log
        self.descriptor = descriptor
        _retryPolicy = Configuration(descriptor)
    }

    var body: some View {
        let _ = log.record(
            milliseconds: retryPolicy.milliseconds,
            attempts: retryPolicy.attempts,
            phase: $retryPolicy.phase,
            lastUpdate: $retryPolicy.lastUpdate,
            stateIdentifier: stateIdentifier
        )

        Text("milliseconds: \(retryPolicy.milliseconds)")
    }
}