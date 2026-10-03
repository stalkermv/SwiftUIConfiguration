//
//  MountedConfigurationEnvironmentTests.swift
//  SwiftUIConfigurationTests
//

import AppKit
import Configuration
import SwiftUI
import Testing

@testable import SwiftUIConfiguration

// Mounted tests for reader presence: absence, removal and recovery.
//
// These share a suite because they share one mechanism — a parent that installs or removes the
// reader during its own body evaluation — and the child must keep its identity across that change,
// so the assertions are about environment removal rather than unmounting.
//
// Serialized for the same reason as the rest of the mounted suite: one AppKit window server and
// one process-wide main-actor run loop. Every wait is asserted.

@Suite(
    "Mounted Configuration Environment Tests",
    .serialized,
    .tags(.integration)
)
@MainActor
struct MountedConfigurationEnvironmentTests {
    @Test("Removing the reader cancels the watch and exposes the declared default")
    func readerRemovalUnmountsSubscription() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor()
        let log = BodyRenderLog<String>()
        let projectionLog = BodyRenderLog<String>()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))
        let presence = MountedReaderPresence(reference: reference)
        let mounts = MountIdentityRecorder()

        let host = MountedConfigurationHost(
            rootView: MountedReaderPresenceView(
                presence: presence,
                descriptor: descriptor,
                log: log,
                projection: projectionLog,
                mounts: mounts
            )
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))

        // Emit a live value first. Asserting only `contains(defaultValue)` would be vacuous here,
        // because the default is already in the log before removal does anything.
        await fixture.emit(.success("live-before-removal"))
        #expect(await log.waitForValue("live-before-removal"))

        // Remove the reader through the parent's body, leaving the child mounted.
        presence.reference = nil
        await host.pumpLayout()

        #expect(await fixture.waitForTerminations(1))
        #expect(await fixture.activeCount == 0)

        // The child kept its identity: only the environment value changed, so the original
        // mount is still the one holding the subscription. A remount would construct the child

        // The declared default is exposed again, and the absence is visible in the projection.
        #expect(await log.waitForValue(descriptor.defaultValue))
        #expect(await projectionLog.waitForValue { $0.contains("missingReader") })
        // The child kept its `@State` identity throughout: only the environment value changed,
        // so the original mount is the one that lost the subscription. A remount would have
        // constructed the child again and raised this count.
        #expect(mounts.stayedMounted)
    }

    @Test("Injecting a reader after absence recovers the subscription")
    func readerInjectionRecoversSubscription() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor()
        let log = BodyRenderLog<String>()
        let projectionLog = BodyRenderLog<String>()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))
        let presence = MountedReaderPresence()
        let mounts = MountIdentityRecorder()

        let host = MountedConfigurationHost(
            rootView: MountedReaderPresenceView(
                presence: presence,
                descriptor: descriptor,
                log: log,
                projection: projectionLog,
                mounts: mounts
            )
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await log.waitForValue(descriptor.defaultValue))
        #expect(await projectionLog.waitForValue { $0.contains("missingReader") })
        // No reader means no watch at all.
        #expect(await fixture.counts.started == 0)

        presence.reference = reference
        await host.pumpLayout()

        #expect(await fixture.waitForStarts(1))
        await fixture.emit(.success("recovered"))
        #expect(await log.waitForValue("recovered"))
        // Recovery changed the environment, not the mount: the same child storage now holds the
        // subscription, which is why exactly one watch is active rather than a rebuilt tree.
        #expect(mounts.stayedMounted)
    }

    @Test("A changed descriptor while the reader is absent exposes the new default")
    func changedDescriptorWhileAbsentExposesNewDefault() async {
        let fixture = MountedWatchCounter()
        let first = await fixture.makeDescriptor(key: "absent.first", defaultValue: "first-default")
        let second = await fixture.makeDescriptor(key: "absent.second", defaultValue: "second-default")
        let log = BodyRenderLog<String>()
        let presence = MountedReaderPresence()
        let mounts = MountIdentityRecorder()

        let state = MountedSwapableDescriptorState(
            descriptor: first,
            presence: presence,
            log: log,
            projection: BodyRenderLog<String>(),
            mounts: mounts
        )
        let host = MountedConfigurationHost(
            rootView: MountedSwapableDescriptorView(state: state)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await log.waitForValue("first-default"))

        // The environment has no reader, so the contract change must still reach the body.
        state.swap(to: second)
        await host.pumpLayout()
        #expect(await log.waitForValue("second-default"))
        // Still no watch: nothing to subscribe to.
        #expect(await fixture.counts.started == 0)
    }

    @Test("Tearing down the mounted view cancels the watch")
    func teardownCancelsWatch() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))

        do {
            let host = MountedConfigurationHost(
                rootView: MountedDescriptorView(descriptor: descriptor, log: BodyRenderLog<String>())
                    .configurationReader(reference)
            )

            await host.pumpLayout()
            #expect(await fixture.waitForStarts(1))
            #expect(await fixture.activeCount == 1)
            host.unmount()
            await host.settle()
        }

        // The host, its window and its hosting view are all out of scope here, so the mounted
        // tree — and with it the `@Configuration` storage — can deinitialize and cancel.
        #expect(await fixture.waitForTerminations(1))
        #expect(await fixture.activeCount == 0)

        let counts = await fixture.counts
        #expect(counts.started == counts.terminated)
    }
}
