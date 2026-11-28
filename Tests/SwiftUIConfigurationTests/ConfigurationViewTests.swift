//
//  ConfigurationViewTests.swift
//  SwiftUIConfigurationTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import AppKit
import Configuration
import SwiftUI
import Testing

@testable import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    var testTimeout: ConfigurationKey<Int> = .init("test.timeout", default: 30)

    @ConfigurationEntry
    var testRegionName: ConfigurationKey<String> = .init("test.region", default: "none")
}

/// Hosts a SwiftUI view in a window and reports every value its body renders.
@MainActor
final class ViewHost<Value: Sendable> {
    let renders: AsyncStream<Value>
    let report: AsyncStream<Value>.Continuation
    private let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
        styleMask: [.titled], backing: .buffered, defer: false
    )

    init() {
        (renders, report) = AsyncStream<Value>.makeStream()
        window.isReleasedWhenClosed = false
    }

    func show(_ view: some View) {
        window.contentView = NSHostingView(rootView: view)
        window.orderFront(nil)
        window.contentView?.layoutSubtreeIfNeeded()
    }

    /// Waits for the first rendered value that satisfies `predicate`.
    func render(where predicate: (Value) -> Bool) async -> Value? {
        for await value in renders where predicate(value) { return value }
        return nil
    }

    func close() {
        window.contentView = nil
        window.close()
    }
}

private struct TimeoutProbe: View {
    @Configuration(\.testTimeout) private var timeout
    let report: AsyncStream<Int>.Continuation

    var body: some View {
        let _ = report.yield(timeout)
        Text("\(timeout)")
    }
}

private struct RegionProbe: View {
    @Configuration(\.testRegionName) private var region
    let report: AsyncStream<String>.Continuation

    var body: some View {
        let _ = report.yield(region)
        Text(region)
    }
}

@Suite("Configuration in views", .serialized, .timeLimit(.minutes(1)))
@MainActor
struct ConfigurationViewTests {
    @Test("Macro-declared entries keep one descriptor and expose their default immediately")
    func declaredEntries() {
        let values = ConfigurationValues()
        #expect(values.testTimeout === values.testTimeout)
        #expect(values.testTimeout.key == ConfigKey("test.timeout"))

        let wrapper = Configuration(\.testTimeout)
        #expect(wrapper.wrappedValue == 30)
        #expect(wrapper.projectedValue.lastUpdate == nil)
        if case .initial = wrapper.projectedValue.phase {} else { Issue.record("Expected .initial") }
    }

    @Test("A view reads the injected reader and follows live updates")
    func liveUpdates() async {
        let key = AbsoluteConfigKey(stringLiteral: "test.timeout")
        let provider = MutableInMemoryProvider(initialValues: [key: .init(.int(15), isSecret: false)])
        let host = ViewHost<Int>()
        defer { host.close() }

        host.show(TimeoutProbe(report: host.report).configurationReader(ConfigurationReaderReference(ConfigReader(provider: provider))))
        #expect(await host.render { $0 == 15 } == 15)

        provider.setValue(.init(.int(45), isSecret: false), forKey: key)
        #expect(await host.render { $0 == 45 } == 45)
    }

    @Test("Context modifiers merge, and the inner value wins")
    func contextMerge() async {
        let provider = InMemoryProvider(values: [
            AbsoluteConfigKey(["test", "region"], context: ["region": .string("eu"), "tier": .string("pro")]):
                .init(.string("eu-pro"), isSecret: false),
        ])
        let host = ViewHost<String>()
        defer { host.close() }

        host.show(
            RegionProbe(report: host.report)
                .configurationContext(["region": .string("eu")])
                .configurationContext(["region": .string("us"), "tier": .string("pro")])
                .configurationReader(ConfigurationReaderReference(ConfigReader(provider: provider)))
        )
        #expect(await host.render { $0 == "eu-pro" } == "eu-pro")
    }
}
