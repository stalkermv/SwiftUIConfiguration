//
//  MountedConfigurationViewTests.swift
//  SwiftUIConfigurationTests
//

import AppKit
import Configuration
import SwiftUI
import Testing

@testable import SwiftUIConfiguration

// Mounted SwiftUI tests.
//
// These mount a real `NSHostingView` in a retained `NSWindow` and read body-render telemetry.
// Constructing a `View` value or rendering one image proves nothing about a live subscription,
// so the host stays alive for each test and the telemetry is the evidence.
//
// The suite is serialized because every test drives the shared AppKit window server and the
// process-wide main-actor run loop. Official Swift Testing states that a suite's tests and
// sub-suites run serially, which is the behavior relied on here.
//
// Every wait is asserted. A bounded wait that timed out is a failed test, never a silent pass.

@Suite(
    "Mounted Configuration View Tests",
    .serialized,
    .tags(.integration)
)
@MainActor
struct MountedConfigurationViewTests {
    @Test("A provider mutation reaches the rendered body")
    func providerMutationReachesBody() async {
        let log = BodyRenderLog<String>()
        let provider = MutableInMemoryProvider(initialValues: [:])
        let reference = ConfigurationReaderReference(ConfigReader(provider: provider))

        let host = MountedConfigurationHost(
            rootView: MountedProbeView(log: log)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        // The declared default renders before any emission arrives. The probe records one
        // composite entry per body evaluation, so the greeting leads the entry.
        let declared = TestMountedKeys.greeting.defaultValue
        #expect(await log.waitForValue { $0.hasPrefix(declared + "|") })

        provider.setValue(ConfigValue(.string("live"), isSecret: false), forKey: "mounted.greeting")

        #expect(await log.waitForValue { $0.hasPrefix("live|") })
        #expect(log.renderCount >= 2)
    }

    @Test("Inferred String, Int, URL, URL? and array consumers render their declared values")
    func inferredConsumerTypesRender() async {
        // No property in this view carries a type annotation: each type comes from the key path's
        // `ConfigurationKey<Value>`. Rendering proves the inference reached a real body.
        let log = BodyRenderLog<String>()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))

        let host = MountedConfigurationHost(
            rootView: MountedProbeView(log: log).configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()

        // One recorded entry carries all five inferred types, separated so a single missing value
        // identifies which inference failed.
        #expect(
            await log.waitForValue { value in
                value.hasPrefix("declared-default|30|https://declared.example.com|nil|declared")
            })
    }

    @Test("A projection-only consumer observes initial to live, recovery, and equal receipts")
    func projectionOnlyConsumerObservesPhase() async throws {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor(defaultValue: "held")
        let readings = BodyRenderLog<ProjectionReading>()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))

        let host = MountedConfigurationHost(
            rootView: MountedProjectionView(descriptor: descriptor, readings: readings)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))
        #expect(await readings.waitForValue { $0.phase == "initial" })

        // A live emission moves the phase even though the value never changes from the default.
        await fixture.emit(.success("held"))
        #expect(await readings.waitForValue { $0.phase == "live" })

        // An equal emission is still accepted, so the receipt time advances again.
        let beforeEqual = try #require(readings.latest?.lastUpdate)
        await fixture.emit(.success("held"))
        #expect(await readings.waitForValue { ($0.lastUpdate ?? .distantPast) > beforeEqual })

        // A failure is visible to a consumer that never reads the value, and recovery clears it.
        await fixture.emit(.failure(TestCustomError(message: "boom")))
        #expect(await readings.waitForValue { $0.phase == "failed" })
        #expect(await readings.waitForValue { $0.error?.contains("boom") == true })

        await fixture.emit(.success("held"))
        #expect(await readings.waitForValue { $0.phase == "live" })
        #expect(await readings.waitForValue { $0.error == nil })
    }

    @Test("An optional nil emission becomes live with a receipt in a projection-only consumer")
    func optionalNilBecomesLiveInProjectionOnlyConsumer() async {
        let fixture = MountedWatchCounter()
        // An optional-typed descriptor, so a nil emission is a real value rather than a failure.
        let descriptor = await fixture.makeOptionalDescriptor()
        let readings = BodyRenderLog<ProjectionReading>()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))

        let host = MountedConfigurationHost(
            rootView: MountedProjectionView(descriptor: descriptor, readings: readings)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))
        #expect(await readings.waitForValue { $0.phase == "initial" })

        // nil is a real value for an optional watch: live, with a receipt, and no error. Only a
        // consumer reading the projection can tell this from a missing emission.
        await fixture.emitOptional(.success(nil))
        #expect(await readings.waitForValue { $0.phase == "live" })
        #expect(await readings.waitForValue { $0.lastUpdate != nil })
        #expect(await readings.waitForValue { $0.error == nil })
    }

    @Test("Equal parent re-renders keep exactly one active watch")
    func equalParentRerendersKeepOneWatch() async {
        let fixture = MountedWatchCounter()
        let descriptor = await fixture.makeDescriptor()
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))
        let log = BodyRenderLog<String>()
        let state = MountedParentRevisionState(descriptor: descriptor, log: log)

        let host = MountedConfigurationHost(
            rootView: MountedParentRevisionView(state: state)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))

        // Count the parent's own body evaluations, separately from the child's renders: proving
        // the parent re-ran must not depend on the child having re-rendered.
        let parentRenders = state.parent.renderCount
        let childRenders = log.renderCount

        // Five observed revisions, each asserted to produce one real parent body evaluation.
        for expected in (parentRenders + 1)...(parentRenders + 5) {
            state.advance()
            await host.pumpLayout()
            #expect(await state.parent.waitForRenders(atLeast: expected))
        }

        #expect(state.parent.renderCount >= parentRenders + 5)

        // The contract never changed: same descriptor, same reference, same effective context.
        // Exactly one watch is still active, none was terminated, and the child kept its state.
        #expect(await fixture.startCount == 1)
        #expect(await fixture.activeCount == 1)
        #expect(await fixture.terminationCount == 0)
        // A separate assertion, not a substitute for the parent count.
        #expect(log.renderCount >= childRenders)
    }

    @Test("A changed descriptor renders its new default immediately and starts a new watch")
    func descriptorSwapRendersNewDefault() async {
        let fixture = MountedWatchCounter()
        let first = await fixture.makeDescriptor(key: "mounted.first")
        let second = await fixture.makeDescriptor(
            key: "mounted.second",
            defaultValue: "second-default"
        )
        let reference = ConfigurationReaderReference(
            ConfigReader(provider: InMemoryProvider(values: [:])))
        let state = MountedDescriptorState(descriptor: first, log: BodyRenderLog<String>())
        let log = state.log

        let host = MountedConfigurationHost(
            rootView: MountedDescriptorSwapView(state: state)
                .configurationReader(reference)
        )
        defer { host.unmount() }

        await host.pumpLayout()
        #expect(await fixture.waitForStarts(1))
        #expect(await log.waitForValue(first.defaultValue))

        // The parent's body reads `state.descriptor`, so this swap reconstructs the child with a
        // genuinely different contract rather than only flipping stored state.
        state.swap(to: second)
        await host.pumpLayout()

        // The changed contract exposes its declared default without waiting for a watch.
        #expect(await log.waitForValue("second-default"))
        #expect(await fixture.waitForStarts(2))
        #expect(await fixture.activeCount == 1)
        #expect(await fixture.terminationCount == 1)
    }
}
