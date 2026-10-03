//
//  SourceMutationTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing
import XcodeConfigProvider

/// Immutability of a frozen provider and its snapshots under mutation of the source graph.
///
/// The freeze happens at construction, so the interesting question is not "does it copy once"
/// but "does anything reachable afterwards still observe the original objects". Each case mutates
/// a *different* mutable container, because a dictionary-only test would miss a retained array or
/// a retained `Data` buffer.
@Suite("Source Mutation Tests")
struct SourceMutationTests {
    /// A mutable container that reports its own destruction.
    ///
    /// Used to prove the source object is genuinely released rather than merely not read: if the
    /// provider retained it, `deinit` would not run while the provider is alive.
    private final class LifetimeProbe {
        let payload = "probe-payload"

        /// Records this instance's own destruction.
        ///
        /// A counter owned per instance rather than a shared static, so a stale total from an
        /// earlier test cannot make a retained object look released.
        private let ledger: LifetimeLedger

        init(ledger: LifetimeLedger) {
            self.ledger = ledger
        }

        deinit {
            ledger.record()
        }
    }

    /// Counts destructions for one test.
    private final class LifetimeLedger: Sendable {
        private let storage = LockedRecorder<Bool>()
        private let released = LockedRecorder<Bool>()

        func record() {
            storage.record(true)
        }

        var count: Int {
            storage.values.count
        }
    }

    @Test("Both providers and their snapshots are unchanged by mutating the source dictionary")
    func sourceDictionaryMutationIsIgnored() async throws {
        let source = NSMutableDictionary()
        source["greeting"] = "before"
        let nested = NSMutableDictionary()
        nested["name"] = "before"
        source["nested"] = nested
        let array = NSMutableArray()
        array.add("first")
        source["array"] = array

        // Both providers are built from the *same* graph, and both snapshots are taken *before*
        // any mutation. Constructing either afterwards would make the assertions vacuous.
        let infoProvider = InfoPlistProvider(infoDictionary: source as! [String: Any])
        let infoSnapshot = infoProvider.snapshot()
        let xcodeProvider = XcodeConfigProvider(values: source as! [String: Any])
        let xcodeSnapshot = xcodeProvider.snapshot()

        // Mutate every mutable container the source graph is built from.
        source["greeting"] = "after"
        source["added"] = "new"
        nested["name"] = "after"
        array.add("second")
        array.removeAllObjects()

        let greeting = AbsoluteConfigKey(["greeting"])
        let nestedName = AbsoluteConfigKey(["nested", "name"])

        // Both providers still answer from their own frozen copy...
        #expect(try infoProvider.value(forKey: greeting, type: .string).value?.content == .string("before"))
        #expect(try xcodeProvider.value(forKey: greeting, type: .string).value?.content == .string("before"))
        // ...and neither reports the key added after construction.
        #expect(try infoProvider.value(forKey: AbsoluteConfigKey(["added"]), type: .string).value == nil)
        #expect(try xcodeProvider.value(forKey: AbsoluteConfigKey(["added"]), type: .string).value == nil)

        // The snapshots taken *before* the mutation are unchanged too.
        #expect(try infoSnapshot.value(forKey: greeting, type: .string).value?.content == .string("before"))
        #expect(try xcodeSnapshot.value(forKey: greeting, type: .string).value?.content == .string("before"))
        #expect(try infoSnapshot.value(forKey: nestedName, type: .string).value?.content == .string("before"))

        // And a snapshot taken *after* the mutation is frozen from the same original values —
        // it reads the provider's frozen graph, not the mutated source.
        let afterInfoSnapshot = infoProvider.snapshot()
        let afterXcodeSnapshot = xcodeProvider.snapshot()
        #expect(try afterInfoSnapshot.value(forKey: greeting, type: .string).value?.content == .string("before"))
        #expect(try afterXcodeSnapshot.value(forKey: greeting, type: .string).value?.content == .string("before"))
        #expect(try afterInfoSnapshot.value(forKey: AbsoluteConfigKey(["added"]), type: .string).value == nil)
    }

    @Test("A watch snapshot emitted after mutation still reports the frozen values")
    func watchSnapshotAfterMutationIsFrozen() async throws {
        let source = NSMutableDictionary()
        source["greeting"] = "before"

        let infoProvider = InfoPlistProvider(infoDictionary: source as! [String: Any])
        let xcodeProvider = XcodeConfigProvider(values: source as! [String: Any])

        // Mutate *before* the watch is ever started, so the emitted snapshot is produced after
        // the source has already changed. Watching first and mutating afterwards would only prove
        // the snapshot was captured earlier.
        source["greeting"] = "after"

        for provider in [infoProvider as any ConfigProvider, xcodeProvider] {
            let seen = LockedRecorder<String>()
            try await provider.watchSnapshot { updates in
                for try await emitted in updates {
                    if let result = try? emitted.value(
                        forKey: AbsoluteConfigKey(["greeting"]),
                        type: .string
                    ) {
                        seen.record(result.value?.content.asString ?? "")
                    }
                    break
                }
            }
            #expect(seen.values == ["before"], "a snapshot emitted after mutation is still frozen")
        }
    }

    @Test("Mutating source Data and String buffers after construction changes nothing")
    func sourceDataMutationIsIgnored() async throws {
        // `NSMutableData`, not `Data`: `Data.resetBytes` is copy-on-write and would leave the
        // source untouched, so it cannot prove the provider copied rather than retained a
        // reference.
        // Seeded from `Data`, not `NSMutableData(bytes:length:)`: that initializer reads through
        // an `inferred [Int]` and does not store the literal it is given, so the "original" bytes
        // had to be measured rather than assumed.
        let payload = NSMutableData(data: Data([0x01, 0x02, 0x03]))
        let mutableString = NSMutableString(string: "before")

        let infoProvider = InfoPlistProvider(
            infoDictionary: [
                "bytes": payload,
                "mutable": mutableString,
            ]
        )
        let infoSnapshot = infoProvider.snapshot()
        let xcodeProvider = XcodeConfigProvider(
            values: [
                "bytes": payload,
                "mutable": mutableString,
            ]
        )
        let xcodeSnapshot = xcodeProvider.snapshot()

        let original: [UInt8] = [0x01, 0x02, 0x03]
        // Positive control: the source really does hold these bytes before any mutation, so a
        // later mismatch is a real aliasing failure rather than a bad expectation.
        #expect([UInt8](payload as Data) == original, "seed control")

        // Overwrite both source buffers in place, through the same objects.
        payload.resetBytes(in: NSRange(location: 0, length: original.count))
        mutableString.setString("after")
        payload.length = 1

        // The bytes are read through the providers directly rather than through a reader
        // convenience: the point is which *value* the provider answers with, and comparing the
        // decoded content keeps the assertion on the bytes rather than on a default.
        for provider in [infoProvider as any ConfigProvider, xcodeProvider] {
            let bytes = try provider.value(forKey: AbsoluteConfigKey(["bytes"]), type: .bytes)
            #expect(bytes.value?.content == .bytes(original), "frozen bytes must survive the reset")
            let text = try provider.value(forKey: AbsoluteConfigKey(["mutable"]), type: .string)
            #expect(text.value?.content == .string("before"))
        }

        // The snapshots taken before the mutation keep the original bytes and text.
        for snapshot in [infoSnapshot, xcodeSnapshot] {
            let bytes = try snapshot.value(forKey: AbsoluteConfigKey(["bytes"]), type: .bytes)
            #expect(bytes.value?.content == .bytes(original))
            let string = try snapshot.value(forKey: AbsoluteConfigKey(["mutable"]), type: .string)
            #expect(string.value?.content == .string("before"))
        }
    }

    @Test("watchSnapshot keeps reporting the frozen values after source mutation")
    func watchSnapshotIsUnaffectedByMutation() async throws {
        let source = NSMutableDictionary()
        source["greeting"] = "before"

        let provider = InfoPlistProvider(infoDictionary: source as! [String: Any])

        let seen = LockedRecorder<String>()
        try await provider.watchSnapshot { updates in
            for try await emitted in updates {
                if let result = try? emitted.value(
                    forKey: AbsoluteConfigKey(["greeting"]),
                    type: .string
                ) {
                    seen.record(result.value?.content.asString ?? "")
                }
                break
            }
        }

        // Mutating after the watch delivered must not change what it reported, and the provider
        // still answers from its own frozen copy.
        source["greeting"] = "after"

        #expect(seen.values == ["before"])
        #expect(
            try provider.value(forKey: AbsoluteConfigKey(["greeting"]), type: .string)
                .value?.content == .string("before")
        )
    }

    @Test("An unsupported source object is released, keeping only its metatype")
    func unsupportedSourceObjectIsReleased() throws {
        let ledger = LifetimeLedger()

        // The probe is created and consumed *inside* the closure, so once the provider is built the
        // only thing that could still retain it is the provider itself. Keeping a live `let` in
        // this scope would retain it regardless and prove nothing.
        weak var weakProbe: LifetimeProbe?
        let provider: InfoPlistProvider = {
            var source: [String: Any] = [:]
            let probe = LifetimeProbe(ledger: ledger)
            weakProbe = probe
            source["bad"] = probe
            return InfoPlistProvider(infoDictionary: source)
        }()

        // The type survives as metadata on the frozen value...
        do {
            _ = try provider.value(forKey: AbsoluteConfigKey(["bad"]), type: .string)
            Issue.record("expected a mismatch for an unsupported value")
        } catch let error as InfoPlistProvider.Error {
            switch error {
            case .typeMismatch(_, _, let actual):
                #expect(
                    ObjectIdentifier(actual) == ObjectIdentifier(LifetimeProbe.self),
                    "the real source metatype must survive"
                )
            default:
                Issue.record("expected typeMismatch, got \(error)")
            }
        }

        // ...but the instance does not: a metatype retains no object.
        assertReleased(weakProbe)
        #expect(ledger.count >= 1, "the source instance must actually be deallocated")
    }

    /// Asserts `object` has been deallocated.
    ///
    /// Release here is immediate rather than asynchronous — nothing outside this scope retains
    /// the probe — so a live weak reference means the provider is genuinely holding it.
    private func assertReleased(_ object: AnyObject?) {
        #expect(object == nil, "the source instance was not released")
    }
}
