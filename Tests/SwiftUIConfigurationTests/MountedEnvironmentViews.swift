//
//  MountedEnvironmentViews.swift
//  SwiftUIConfigurationTests
//

import Configuration
import SwiftUI

@testable import SwiftUIConfiguration

/// Observable state carrying the reader a mounted subtree should observe.
///
/// The reference is *optional* on purpose, and the whole subtree is installed through one
/// internal environment modifier that is always present. An earlier version returned a different
/// erased concrete type depending on whether a reader existed (`AnyView(child)` versus
/// `AnyView(child.configurationReader(…))`), which lets SwiftUI remount the child — and then the
/// test would have been measuring teardown and remount rather than environment removal.
///
/// Recording whether the child ever remounts is how that regression would be caught.
@MainActor
@Observable
final class MountedReaderPresence {
    /// The reader to install, or `nil` to install none.
    var reference: ConfigurationReaderReference?

    /// Context the subtree should observe, so a context change can ride the same modifier.
    var context: ConfigurationContext

    init(reference: ConfigurationReaderReference? = nil, context: ConfigurationContext = [:]) {
        self.reference = reference
        self.context = context
    }

    /// Whether a reader is currently installed.
    var isReaderPresent: Bool { reference != nil }

    /// Records each time a child holding `@State` storage is created.
    ///
    /// A remount re-runs the initializer, so this is direct evidence about identity.
    let mounts = MountIdentityRecorder()
}

/// Tracks a child's `@State` identity token, which is how a remount is detected.
///
/// `@State` storage is created once per mount and preserved across re-renders, so a token that
/// changes means SwiftUI tore the view down and built it again — which would make an
/// "environment removal" test pass for the wrong reason.
@MainActor
final class MountIdentityRecorder {
    private(set) var mountCount: Int = 0
    private var firstToken: UUID?

    /// Records the token the child reported this body evaluation.
    func record(_ token: UUID) {
        if firstToken == nil {
            firstToken = token
            mountCount = 1
        } else if firstToken != token {
            mountCount += 1
        }
    }

    /// Whether every recorded token so far has been the same one.
    var stayedMounted: Bool {
        mountCount == 1
    }
}

/// Installs a reader and context into the environment.
///
/// This is the library's own environment value, reached through the test's `@testable` access,
/// rather than a new public API that exists only to let a test remove a reader.
private struct MountedConfigurationEnvironmentModifier: ViewModifier {
    let reference: ConfigurationReaderReference?
    let context: ConfigurationContext

    func body(content: Content) -> some View {
        content.transformEnvironment(\.configurationEnvironment) { environment in
            environment.reference = reference
            for (key, value) in context {
                environment.context[key] = value
            }
        }
    }
}

/// A parent that changes the reader its subtree observes, in one structural path.
///
/// The child is always the same view with the same descriptor and the same position in the tree.
/// Only the environment value changes, which is exactly the transition under test.
@MainActor
struct MountedReaderPresenceView: View {
    let presence: MountedReaderPresence
    let descriptor: ConfigurationKey<String>
    let log: BodyRenderLog<String>
    let projection: BodyRenderLog<String>
    let mounts: MountIdentityRecorder

    var body: some View {
        MountedDescriptorView(descriptor: descriptor, log: log, projection: projection, mounts: mounts)
            .modifier(
                MountedConfigurationEnvironmentModifier(
                    reference: presence.reference,
                    context: presence.context
                )
            )
    }
}

/// One reading of a mounted view's projection, captured as a typed record.
///
/// A `String(describing:)` of the phase would collapse the distinctions this test needs — an
/// absent value from a failed one, or two receipts that differ by microseconds — into an opaque
/// string. Reading the fields into a `Sendable` record keeps every fact comparable.
struct ProjectionReading: Sendable, Equatable {
    /// Which lifecycle phase the storage reported.
    let phase: String
    /// Whether an error was exposed, and its description when there was one.
    let error: String?
    /// The receipt time, which moves even when the value does not.
    let lastUpdate: Date?
    /// The wrapped value, present so a projection-only consumer can be shown not reading it.
    let value: String?
}

/// A mounted consumer that reads *only* the projection.
///
/// `body` never touches `value`. It exists to prove that a consumer interested in phase, error and
/// receipt time is invalidated when those change — even on an emission whose value is equal to the
/// one already shown, where nothing about the rendered text would move.
struct MountedProjectionView<Value: Sendable>: View {
    @Configuration private var value: Value
    private let readings: BodyRenderLog<ProjectionReading>

    init(
        descriptor: ConfigurationKey<Value>,
        readings: BodyRenderLog<ProjectionReading>
    ) {
        self._value = Configuration(descriptor)
        self.readings = readings
    }

    var body: some View {
        let projection = $value
        readings.record(
            ProjectionReading(
                phase: Self.describe(projection.phase),
                error: projection.error.map { "\($0)" },
                lastUpdate: projection.lastUpdate,
                // Deliberately not read: the rendered text below does not use the wrapped value
                // either, so a value-only change cannot be what drove this re-render.
                value: nil
            )
        )
        return Text(Self.describe(projection.phase))
    }

    /// A stable, comparable name for each phase.
    private static func describe(_ phase: ConfigurationPhase) -> String {
        switch phase {
        case .initial: return "initial"
        case .live: return "live"
        case .failed: return "failed"
        case .missingReader: return "missingReader"
        }
    }
}

/// Observable state for ``MountedSwapableDescriptorView``.
@MainActor
@Observable
final class MountedSwapableDescriptorState {
    var descriptor: ConfigurationKey<String>
    let presence: MountedReaderPresence
    let log: BodyRenderLog<String>
    let projection: BodyRenderLog<String>
    let mounts: MountIdentityRecorder

    init(
        descriptor: ConfigurationKey<String>,
        presence: MountedReaderPresence,
        log: BodyRenderLog<String>,
        projection: BodyRenderLog<String>,
        mounts: MountIdentityRecorder
    ) {
        self.descriptor = descriptor
        self.presence = presence
        self.log = log
        self.projection = projection
        self.mounts = mounts
    }

    func swap(to newDescriptor: ConfigurationKey<String>) {
        descriptor = newDescriptor
    }
}

/// A parent that reconstructs its child from an observed descriptor, with the reader
/// installation decided in the same body evaluation.
@MainActor
struct MountedSwapableDescriptorView: View {
    let state: MountedSwapableDescriptorState

    var body: some View {
        MountedDescriptorView(
            descriptor: state.descriptor,
            log: state.log,
            projection: state.projection,
            mounts: state.mounts
        )
        .modifier(
            MountedConfigurationEnvironmentModifier(
                reference: state.presence.reference,
                context: state.presence.context
            )
        )
    }
}
