//
//  MountedProbeViews.swift
//  SwiftUIConfigurationTests
//

import Configuration
import SwiftUI

@testable import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    var mountedGreeting: ConfigurationKey<String> = .init(
        "mounted.greeting", default: "declared-default")

    @ConfigurationEntry
    var mountedTimeout: ConfigurationKey<Int> = .init("mounted.timeout", default: 30)

    @ConfigurationEntry
    var mountedEndpoint: ConfigurationKey<URL> = .init(
        "mounted.endpoint",
        default: URL(string: "https://declared.example.com")!,
        binding: .string(as: URL.self)
    )

    @ConfigurationEntry
    var mountedOptionalEndpoint: ConfigurationKey<URL?> = .init(
        "mounted.optionalEndpoint",
        default: nil,
        binding: .optionalString(as: URL.self)
    )

    @ConfigurationEntry
    var mountedTags: ConfigurationKey<[String]> = .init("mounted.tags", default: ["declared"])

    @ConfigurationEntry
    var mountedOptionalGreeting: ConfigurationKey<String?> = .init(
        "mounted.optionalGreeting",
        default: nil
    )
}

/// Typed access to the entries declared above, so tests can read their defaults without
/// re-declaring a type the macro already owns.
enum TestMountedKeys {
    static var greeting: ConfigurationKey<String> { ConfigurationValues().mountedGreeting }
    static var timeout: ConfigurationKey<Int> { ConfigurationValues().mountedTimeout }
    static var endpoint: ConfigurationKey<URL> { ConfigurationValues().mountedEndpoint }
    static var optionalEndpoint: ConfigurationKey<URL?> {
        ConfigurationValues().mountedOptionalEndpoint
    }
    static var tags: ConfigurationKey<[String]> { ConfigurationValues().mountedTags }
    static var optionalGreeting: ConfigurationKey<String?> {
        ConfigurationValues().mountedOptionalGreeting
    }
}

/// Counters for one view's body evaluations, kept apart from what that body renders.
///
/// A parent's own re-render count and its child's render log are different facts: the parent
/// proving it re-ran five times says nothing about whether the child re-rendered, and conflating
/// them would let a child re-render masquerade as parent re-evaluation. They are separate
/// records for that reason.
///
/// Like ``BodyRenderLog`` this is a plain `@MainActor` class with no Observation conformance, so
/// recording from a body registers no dependency and cannot itself cause a re-render.
@MainActor
final class ParentBodyCounter {
    private(set) var renderCount: Int = 0

    /// Records one evaluation of the parent's own body.
    func record() {
        renderCount += 1
    }

    /// Waits until at least `count` parent body evaluations have happened.
    ///
    /// - Returns: Whether the count was reached before the deadline.
    @discardableResult
    func waitForRenders(atLeast count: Int) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while renderCount < count {
            if ContinuousClock.now >= deadline { return renderCount >= count }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }
}

/// A mounted view that renders the configured value and records each body evaluation.
///
/// The consumer properties are unannotated: `ConfigurationKey<Value>` on the key path is what
/// gives each one its type.
struct MountedProbeView: View {
    @Configuration(\.mountedGreeting) private var greeting
    @Configuration(\.mountedTimeout) private var timeout
    @Configuration(\.mountedEndpoint) private var endpoint
    @Configuration(\.mountedOptionalEndpoint) private var optionalEndpoint
    @Configuration(\.mountedTags) private var tags

    private let log: BodyRenderLog<String>
    private let projection: BodyRenderLog<String>
    private let parent: ParentBodyCounter?

    init(
        log: BodyRenderLog<String>,
        projection: BodyRenderLog<String> = BodyRenderLog<String>(),
        parent: ParentBodyCounter? = nil
    ) {
        self.log = log
        self.projection = projection
        self.parent = parent
    }

    var body: some View {
        let rendered = greeting
        // Reading the projection here is the point of this view: a consumer that reads only the
        // value must still be invalidated when the phase, error or receipt time changes.
        let phase = String(describing: $greeting.phase)

        // Every inferred type is interpolated into the recorded string, so the log entry itself is
        // the evidence that String, Int, URL, URL? and the array all resolved from their key
        // paths without a property annotation anywhere in this view.
        let summary =
            "\(rendered)|\(timeout)|\(endpoint.absoluteString)|\(String(describing: optionalEndpoint))|\(tags.joined(separator: ","))"
        log.record(summary)
        projection.record(phase)
        parent?.record()
        return Text(summary)
    }
}

/// A mounted view bound to a descriptor supplied directly, for watch-count assertions.
struct MountedDescriptorView: View {
    @Configuration private var value: String
    private let log: BodyRenderLog<String>
    private let projection: BodyRenderLog<String>?
    private let mounts: MountIdentityRecorder?

    init(
        descriptor: ConfigurationKey<String>,
        log: BodyRenderLog<String>,
        projection: BodyRenderLog<String>? = nil,
        mounts: MountIdentityRecorder? = nil
    ) {
        self._value = Configuration(descriptor)
        self.log = log
        self.projection = projection
        self.mounts = mounts
    }

    /// Identity token created once per mount and destroyed on teardown.
    ///
    /// `@State` storage survives re-renders but not a remount, so its value is direct evidence:
    /// if it changes across an environment change, the view was rebuilt rather than updated.
    @State private var mountToken = UUID()

    var body: some View {
        let rendered = value
        log.record(rendered)
        // Recording the phase is what makes a reader-removal or recovery change visible to a
        // mounted body: the rendered default looks the same before and after, so the value alone
        // cannot distinguish "never had a reader" from "lost one".
        projection?.record(String(describing: $value.phase))
        mounts?.record(mountToken)
        return Text(rendered)
    }
}

/// An owner that can swap the descriptor handed to a mounted view.
///
/// The descriptor is stored here rather than inside the view, so a swap is a genuinely
/// different contract instead of a re-render of an identical one.
@MainActor
@Observable
final class MountedDescriptorState {
    var descriptor: ConfigurationKey<String>
    let log: BodyRenderLog<String>

    init(descriptor: ConfigurationKey<String>, log: BodyRenderLog<String>) {
        self.descriptor = descriptor
        self.log = log
    }

    func swap(to newDescriptor: ConfigurationKey<String>) {
        descriptor = newDescriptor
    }
}

/// A parent that reads its observed descriptor in `body` and reconstructs the child from it.
///
/// Reading `state.descriptor` in the parent's body is what establishes the update dependency: a
/// swap therefore reconstructs the child with a genuinely different contract.
@MainActor
struct MountedDescriptorSwapView: View {
    let state: MountedDescriptorState

    var body: some View {
        MountedDescriptorView(descriptor: state.descriptor, log: state.log)
    }
}

/// Observable state for ``MountedParentRevisionView``.
@MainActor
@Observable
final class MountedParentRevisionState {
    let descriptor: ConfigurationKey<String>
    let log: BodyRenderLog<String>
    let parent: ParentBodyCounter
    private(set) var revision: Int = 0

    init(
        descriptor: ConfigurationKey<String>,
        log: BodyRenderLog<String>,
        parent: ParentBodyCounter = ParentBodyCounter()
    ) {
        self.descriptor = descriptor
        self.log = log
        self.parent = parent
    }

    /// Advances the observed revision, forcing one genuine parent body evaluation.
    func advance() {
        revision += 1
    }
}

/// A parent whose body reads an observed value while the child's contract stays fixed.
///
/// This is what makes "equal parent re-renders keep exactly one watch" a real claim: the
/// parent's body genuinely runs again, the child keeps its identity and storage, and the child's
/// descriptor, reference and effective context are unchanged.
@MainActor
struct MountedParentRevisionView: View {
    let state: MountedParentRevisionState

    var body: some View {
        // Read in body to establish the dependency, and recorded so the parent evaluation is
        // counted separately from the child's. Deliberately not applied as `.id`: a new identity
        // would destroy the child's `@State` and restart the subscription, which is a new
        // contract rather than an equal parent re-render.
        let revision = state.revision
        state.parent.record()
        _ = revision

        return MountedDescriptorView(descriptor: state.descriptor, log: state.log)
    }
}
