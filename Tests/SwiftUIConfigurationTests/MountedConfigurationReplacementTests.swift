//
//  MountedConfigurationReplacementTests.swift
//  SwiftUIConfigurationTests
//

import AppKit
import Configuration
import SwiftUI
import Testing
@testable import SwiftUIConfiguration

// Mounted tests for replacing the contract while the owner is retained.
//
// These all act on a view that is already mounted and never remounted: the reader reference or
// context in the environment changes, and the subscription underneath has to react. That is a
// different transition from appearing or disappearing, so it lives in its own suite.
//
// Serialized for the same reason as the rest of the mounted suite. Every wait is asserted.

@Suite(
    "Mounted Configuration Replacement Tests",
    .serialized,
    .tags(.integration)
)
@MainActor
struct MountedConfigurationReplacementTests {
    @Test("Replacing the reader reference restarts the subscription on the retained owner")
    func mountedReferenceSwapRestartsSubscription() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")
        let log = BodyRenderLog<String>()
        let projection = BodyRenderLog<String>()
        let mounts = MountIdentityRecorder()

        let first = ConfigurationReaderReference(ConfigReader(provider: InMemoryProvider(values: [:])))
        let second = ConfigurationReaderReference(ConfigReader(provider: InMemoryProvider(values: [:])))
        let presence = MountedReaderPresence(reference: first)

        let host = MountedConfigurationHost(
            rootView: MountedReaderPresenceView(
                presence: presence,
                descriptor: descriptor,
                log: log,
                projection: projection,
                mounts: mounts
            )
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))
        await fixture.emit(.success("live-from-first"))
        #expect(await log.waitForValue("live-from-first"))

        // A different reference is a different contract: the old watch ends, a new one starts,
        // and the storage resets to the declared default before that watch can emit.
        presence.reference = second
        await host.pumpLayout()

        #expect(await fixture.waitForTerminations(1))
        #expect(await fixture.waitForStarts(2))
        #expect(await fixture.activeCount == 1)
        #expect(await log.waitForValue("default"))
        // The replacement happened on the mounted owner, not by rebuilding it: the child's
        // `@State` identity token is unchanged, so this is an environment swap rather than a
        // teardown that happened to look like one.
        #expect(mounts.stayedMounted)
    }

    @Test("Changing the effective context restarts, while an equal context does not")
    func mountedContextSwapAndEqualContextDedup() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")
        let log = BodyRenderLog<String>()
        let mounts = MountIdentityRecorder()
        let presence = MountedReaderPresence(
            reference: ConfigurationReaderReference(
                ConfigReader(provider: InMemoryProvider(values: [:]))),
            context: ["env": .string("staging")]
        )

        let host = MountedConfigurationHost(
            rootView: MountedReaderPresenceView(
                presence: presence,
                descriptor: descriptor,
                log: log,
                projection: BodyRenderLog<String>(),
                mounts: mounts
            )
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))
        await fixture.emit(.success("live-value"))
        #expect(await log.waitForValue("live-value"))

        // An equal but distinct context dictionary must not restart the subscription, and must
        // not reset the live value the body is already showing.
        presence.context = ["env": .string("staging")]
        await host.pumpLayout()

        #expect(await fixture.startCount == 1)
        #expect(await fixture.terminationCount == 0)
        #expect(log.latest == "live-value")
        #expect(mounts.stayedMounted)

        // A genuinely different context is a different contract.
        presence.context = ["env": .string("production")]
        await host.pumpLayout()

        #expect(await fixture.waitForTerminations(1))
        #expect(await fixture.waitForStarts(2))
        #expect(await fixture.activeCount == 1)
        #expect(await log.waitForValue("default"))
        #expect(mounts.stayedMounted)
    }

    @Test("A stale callback from an obsolete generation cannot publish on the retained owner")
    func mountedStaleCallbackCannotPublish() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor(defaultValue: "default")
        let log = BodyRenderLog<String>()
        let projection = BodyRenderLog<String>()
        let mounts = MountIdentityRecorder()

        let first = ConfigurationReaderReference(ConfigReader(provider: InMemoryProvider(values: [:])))
        let second = ConfigurationReaderReference(ConfigReader(provider: InMemoryProvider(values: [:])))
        let presence = MountedReaderPresence(reference: first)

        let host = MountedConfigurationHost(
            rootView: MountedReaderPresenceView(
                presence: presence,
                descriptor: descriptor,
                log: log,
                projection: projection,
                mounts: mounts
            )
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))

        // Keep generation A's callback after A has been replaced.
        let staleFromA = await fixture.retainedYield(atStartIndex: 0)
        #expect(staleFromA != nil)

        presence.reference = second
        await host.pumpLayout()
        #expect(await fixture.waitForStarts(2))

        // Back to A: the contract now equals the original, so only the generation token can
        // tell the retained callback apart from the current one.
        presence.reference = first
        await host.pumpLayout()
        #expect(await fixture.waitForStarts(3))

        await fixture.emit(.success("current-value"))
        #expect(await log.waitForValue("current-value"))
        let rendersBeforeStale = log.renderCount

        // Fire the obsolete callback from an uncancelled detached task, and wait for it to
        // finish, so the assertion cannot pass simply because delivery had not happened yet.
        await Task.detached {
            await staleFromA?(.success("stale-value"))
        }.value

        // The detached task above has already returned, so delivery is not in flight. Pump one
        // more update pass: had the stale emission been accepted, the body would re-render now.
        await host.pumpLayout()
        #expect(log.renderCount == rendersBeforeStale)
        #expect(log.latest == "current-value")
        #expect(mounts.stayedMounted)
    }
}
