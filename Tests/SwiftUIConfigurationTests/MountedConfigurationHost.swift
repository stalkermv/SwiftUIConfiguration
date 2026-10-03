//
//  MountedConfigurationHost.swift
//  SwiftUIConfigurationTests
//

import AppKit
import Configuration
import Observation
import SwiftUI

/// A record of what a mounted view's body actually rendered.
///
/// This is test telemetry, not UI state, and it must never participate in observation: the
/// views call ``record(_:)`` from `body`, and an observable write from inside a body would
/// invalidate whatever was being rendered — the view would re-render, record again, and spin.
/// It is therefore a plain `@MainActor` class with no `@Observable` conformance, so nothing a
/// body reads or writes here registers a dependency.
@MainActor
final class BodyRenderLog<Value: Sendable> {
    private(set) var values: [Value] = []
    private(set) var renderCount: Int = 0

    /// Appends one body evaluation's rendered value.
    func record(_ value: Value) {
        values.append(value)
        renderCount += 1
    }

    /// The most recent rendered value, or `nil` before the first render.
    var latest: Value? {
        values.last
    }

    /// Waits until at least `count` renders have happened.
    ///
    /// - Returns: Whether the count was reached before the deadline.
    @discardableResult
    func waitForRenders(atLeast count: Int) async -> Bool {
        await waitUntil { self.renderCount >= count }
    }

    /// Waits until the most recent render matches the caller's predicate.
    ///
    /// - Returns: Whether a matching render was seen before the deadline.
    @discardableResult
    func waitForValue(_ value: Value, where isMatch: (Value) -> Bool) async -> Bool {
        await waitUntil { self.latest.map(isMatch) ?? false }
    }

    /// Polls a condition until it holds or the deadline passes.
    private func waitUntil(_ condition: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while !condition() {
            if ContinuousClock.now >= deadline { return condition() }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }
}

extension BodyRenderLog {
    /// Waits until the most recent render satisfies the caller's predicate.
    ///
    /// Separate from the two-argument form because a predicate-only caller has no `Value` to
    /// pass, and inventing one would make the wait meaningless for a generic log.
    @discardableResult
    func waitForValue(where isMatch: (Value) -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while !(latest.map(isMatch) ?? false) {
            if ContinuousClock.now >= deadline { return latest.map(isMatch) ?? false }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }
}

extension BodyRenderLog where Value: Equatable {
    /// Convenience for a value type that is `Equatable`.
    @discardableResult
    func waitForValue(_ value: Value) async -> Bool {
        await waitForValue(value) { $0 == value }
    }
}

/// A window that owns a mounted hosting view for the duration of a test.
///
/// The window and its hosting view are retained for the test's lifetime: releasing them would
/// tear down the view tree, which is the opposite of what these tests need.
@MainActor
final class MountedConfigurationHost {
    let window: NSWindow
    let hostingView: NSHostingView<AnyView>

    init(rootView: some View) {
        let erased = AnyView(rootView)
        hostingView = NSHostingView(rootView: erased)
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        // ARC is the window's sole lifetime owner, so AppKit must not also release it.
        // `isReleasedWhenClosed` defaults to true, which hands the release to AppKit's own
        // close path; that release races the owner's, and the process takes an
        // `EXC_BAD_ACCESS` in `objc_release` when the pending drain lands in a later turn —
        // which is the next test. Setting it false keeps the release with the strong owner
        // that already retains `window`, and still lets `unmount()` tear the tree down.
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        window.orderFront(nil)
        hostingView.layoutSubtreeIfNeeded()
    }

    /// Lets SwiftUI run an update and layout pass without blocking.
    func pumpLayout() async {
        await Task.yield()
        hostingView.layoutSubtreeIfNeeded()
        await Task.yield()
    }

    /// Replaces the mounted root view, keeping the same window and therefore the same context.
    func setRootView(_ rootView: some View) {
        hostingView.rootView = AnyView(rootView)
    }

    /// Tears the mounted view tree down and closes the window.
    ///
    /// Detaching the content view removes the window's own reference, but the hosting view still
    /// holds its `rootView`, and that is what keeps the SwiftUI tree — and with it every
    /// `@Configuration` storage and its live subscription — alive. Clearing the root view is what
    /// actually destroys the tree, letting those storages deinitialize and cancel their watches.
    func unmount() {
        window.contentView = nil
        hostingView.rootView = AnyView(EmptyView())
        window.close()
    }

    /// Runs one update pass so an already-unmounted tree finishes tearing down.
    ///
    /// SwiftUI tears the tree down on its own update pass, not synchronously at the assignment,
    /// so a test that unmounts and immediately asserts needs this turn to let that happen.
    func settle() async {
        await pumpLayout()
    }
}
