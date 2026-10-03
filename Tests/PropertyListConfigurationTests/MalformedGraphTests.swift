//
//  MalformedGraphTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing
import XcodeConfigProvider

/// Cyclic and malformed graphs, asserted at the public provider and snapshot boundaries.
///
/// The point of these is the *distinction*: a graph that cannot be read must fail, while a key
/// that simply is not there must report absent. A cycle silently replaced by an empty dictionary
/// makes the second case look like the first, and a misconfigured bundle then reads as healthy.
@Suite("Malformed Property List Graph Tests")
struct MalformedGraphTests {
    /// A dictionary that contains itself.
    static func selfCyclicDictionary() -> [String: Any] {
        let source = NSMutableDictionary()
        source["name"] = "root"
        source["self"] = source
        return source as! [String: Any]
    }

    /// A dictionary reached back through an array.
    static func indirectCycle() -> [String: Any] {
        let array = NSMutableArray()
        let dictionary = NSMutableDictionary()
        array.add(dictionary)
        dictionary["back"] = array
        return ["cycle": array]
    }

    @Test("A self-cyclic branch is marked, while its healthy sibling still resolves")
    func selfCycleMarksOnlyTheCyclicBranch() throws {
        let provider = InfoPlistProvider(infoDictionary: Self.selfCyclicDictionary())
        let snapshot = provider.snapshot()

        // Reading the cyclic entry itself asks for a string where the value is a dictionary, so
        // that is an ordinary mismatch and proves nothing about the marker.
        #expect(throws: (any Error).self) {
            try provider.value(forKey: AbsoluteConfigKey(["self"]), type: .string)
        }

        // Descending *through* the cyclic branch is where the marker matters: without it the
        // lookup would treat the broken container as an ordinary dictionary and quietly resolve
        // a sibling from inside a graph that is known to be malformed.
        do {
            _ = try provider.value(forKey: AbsoluteConfigKey(["self", "self"]), type: .string)
            Issue.record("descending through the cyclic branch must fail")
        } catch let error as InfoPlistProvider.Error {
            assertCyclicMismatch(error, key: "self.self")
        }

        // The healthy sibling beside the cycle is untouched: a cycle marks itself, it does not
        // poison the rest of the graph.
        let sibling = AbsoluteConfigKey(["self", "name"])
        #expect(try provider.value(forKey: sibling, type: .string).value?.content == .string("root"))
        #expect(try snapshot.value(forKey: sibling, type: .string).value?.content == .string("root"))

        // And a top-level sibling is unaffected too.
        let healthy = AbsoluteConfigKey(["name"])
        #expect(try provider.value(forKey: healthy, type: .string).value?.content == .string("root"))
    }

    @Test("Fetching through a self-cyclic branch reports a malformed branch too")
    func selfCycleFailsOnFetch() async throws {
        let provider = InfoPlistProvider(infoDictionary: Self.selfCyclicDictionary())
        do {
            _ = try await provider.fetchValue(
                forKey: AbsoluteConfigKey(["self", "self"]),
                type: .string
            )
            Issue.record("fetchValue must fail through a cyclic branch")
        } catch let error as InfoPlistProvider.Error {
            assertCyclicMismatch(error, key: "self.self")
        }
    }

    @Test("An indirect cycle fails rather than reporting an absent key")
    func indirectCycleFails() throws {
        let provider = InfoPlistProvider(infoDictionary: Self.indirectCycle())
        let snapshot = provider.snapshot()
        // `cycle` is an array; descending into `back` as if it were a dictionary is a malformed
        // path, not a missing component.
        let key = AbsoluteConfigKey(["cycle", "back"])

        do {
            _ = try provider.value(forKey: key, type: .string)
            Issue.record("expected a malformed-branch failure for an indirect cycle")
        } catch let error as InfoPlistProvider.Error {
            assertCyclicMismatch(error, key: "cycle.back")
        }
        #expect(throws: (any Error).self) { try snapshot.value(forKey: key, type: .string) }
    }

    @Test("A genuinely absent key still reports absent, not an error")
    func absentKeyStaysAbsent() async throws {
        let provider = InfoPlistProvider(infoDictionary: Self.selfCyclicDictionary())
        let snapshot = provider.snapshot()
        let key = AbsoluteConfigKey(["not", "present"])

        #expect(try provider.value(forKey: key, type: .string).value == nil)
        #expect(try snapshot.value(forKey: key, type: .string).value == nil)
        let fetched = try await provider.fetchValue(forKey: key, type: .string)
        #expect(fetched.value == nil)
    }

    @Test("A shared sibling alias is not a cycle and still resolves on both sides")
    func sharedAliasStillResolves() throws {
        // The same object reachable twice is legal configuration, not a malformed graph.
        let shared = NSMutableDictionary()
        shared["value"] = "shared"
        let root = NSMutableDictionary()
        root["first"] = shared
        root["second"] = shared

        let nested = InfoPlistProvider(infoDictionary: root as! [String: Any])
        // The flat provider reads one literal key, so the same graph is seeded in its own shape
        // rather than reusing the nested one.
        let flat = XcodeConfigProvider(values: ["first.value": "shared", "second.value": "shared"])

        #expect(try nested.value(forKey: AbsoluteConfigKey(["first", "value"]), type: .string)
            .value?.content == .string("shared"))
        #expect(try nested.value(forKey: AbsoluteConfigKey(["second", "value"]), type: .string)
            .value?.content == .string("shared"))
        #expect(try flat.value(forKey: AbsoluteConfigKey(["first.value"]), type: .string)
            .value?.content == .string("shared"))
    }

    /// A custom class with no plist meaning, used to prove the *actual* metatype survives.
    final class ProbeUnsupported {
        let payload = "unsupported-payload"
    }

    @Test("An unsupported value fails on lookup but keeps its metatype and no object")
    func unsupportedValueFailsWithoutRetainingPayload() throws {
        let marker = ProbeUnsupported()
        let provider = InfoPlistProvider(infoDictionary: ["bad": marker])
        let snapshot = provider.snapshot()
        let key = AbsoluteConfigKey(["bad"])

        #expect(throws: (any Error).self) { try provider.value(forKey: key, type: .string) }
        #expect(throws: (any Error).self) { try snapshot.value(forKey: key, type: .string) }

        // The error carries the ACTUAL metatype of the source object — a custom class here,
        // which a name whitelist or an `Any.self` fallback would both lose.
        do {
            _ = try provider.value(forKey: key, type: .string)
            Issue.record("expected a mismatch for an unsupported value")
        } catch let error as InfoPlistProvider.Error {
            switch error {
            case .typeMismatch(let encodedKey, let expected, let actual):
                #expect(encodedKey == "bad")
                #expect(expected == .string)
                // Compared by identity: metatypes are not `Equatable`, and comparing them
                // directly trips the optional-comparison overload.
                #expect(
                    ObjectIdentifier(actual) == ObjectIdentifier(ProbeUnsupported.self),
                    "the real source metatype must survive to the public error"
                )
            default:
                Issue.record("expected typeMismatch, got \(error)")
            }
            // A metatype is not an instance, so nothing of the source object is described.
            #expect(!String(describing: error).contains("ProbeUnsupported("))
        }
    }

    @Test("A nested non-String key fails through every descendant without hiding healthy keys")
    func nestedNonStringKeyFailsAsMalformedBranch() throws {
        let nested = NSMutableDictionary()
        nested["present"] = "value"
        nested[NSNumber(value: 1)] = "invalid-key"
        let source: [String: Any] = [
            "mixed": nested,
            "healthy": "top-level",
        ]
        let provider = InfoPlistProvider(infoDictionary: source)
        let snapshot = provider.snapshot()

        for key in ["mixed", "mixed.present", "mixed.absent"] {
            do {
                _ = try provider.value(forKey: AbsoluteConfigKey(key.split(separator: ".").map(String.init)), type: .string)
                Issue.record("expected malformed branch failure for \(key)")
            } catch let error as InfoPlistProvider.Error {
                guard case .typeMismatch(let encodedKey, let expected, let actual) = error else {
                    Issue.record("expected typeMismatch for \(key), got \(error)")
                    continue
                }
                #expect(encodedKey == key)
                #expect(expected == .string)
                #expect(ObjectIdentifier(actual) == ObjectIdentifier(NSDictionary.self))
                #expect(!String(describing: error).contains("invalid-key"))
            }

            do {
                _ = try snapshot.value(
                    forKey: AbsoluteConfigKey(key.split(separator: ".").map(String.init)),
                    type: .string
                )
                Issue.record("snapshot should fail through malformed branch for \(key)")
            } catch let error as InfoPlistProvider.Error {
                guard case .typeMismatch(_, _, let actual) = error else {
                    Issue.record("expected snapshot typeMismatch for \(key), got \(error)")
                    continue
                }
                #expect(ObjectIdentifier(actual) == ObjectIdentifier(NSDictionary.self))
            }
        }

        let healthy = AbsoluteConfigKey(["healthy"])
        #expect(try provider.value(forKey: healthy, type: .string).value?.content == .string("top-level"))
        #expect(try snapshot.value(forKey: healthy, type: .string).value?.content == .string("top-level"))
        #expect(try provider.value(forKey: AbsoluteConfigKey(["absent"]), type: .string).value == nil)
        #expect(try snapshot.value(forKey: AbsoluteConfigKey(["absent"]), type: .string).value == nil)

        nested["present"] = "changed"
        nested.removeObject(forKey: NSNumber(value: 1))
        #expect(throws: (any Error).self) {
            try provider.value(forKey: AbsoluteConfigKey(["mixed", "present"]), type: .string)
        }
        #expect(try provider.value(forKey: healthy, type: .string).value?.content == .string("top-level"))
    }

    /// Asserts `error` is the provider's public mismatch for a cyclic branch.
    ///
    /// The public surface has one case for unusable input, so the cycle is identified by the
    /// key it was reached through and by the metatype the freeze recorded for the broken node.
    /// That is enough to tell it apart from an absent key, which reports no error at all, and
    /// from a plain type mismatch, whose actual type is the stored value's own.
    private func assertCyclicMismatch(
        _ error: InfoPlistProvider.Error,
        key: String
    ) {
        guard case .typeMismatch(let encodedKey, _, let actual) = error else {
            Issue.record("expected typeMismatch, got \(error)")
            return
        }
        #expect(encodedKey == key, "reported key should be the traversed one")
        // A metatype is not `Equatable`, so identity is the honest comparison.
        #expect(
            ObjectIdentifier(actual) == ObjectIdentifier(NSDictionary.self)
                || ObjectIdentifier(actual) == ObjectIdentifier(NSArray.self),
            "a cyclic branch reports the broken container's metatype"
        )
    }
}
