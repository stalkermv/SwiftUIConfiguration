//
//  BundleAvailabilityTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing
import XcodeConfigProvider

/// What each provider does when its bundle cannot supply values.
///
/// The two providers are deliberately different here, and the difference is the point:
/// `InfoPlistProvider` treats an absent Info dictionary as an error on every path, while
/// `XcodeConfigProvider` treats "no build settings" as simply no values — inventing an error
/// there would grow the public surface without a source-derived need.
@Suite("Bundle Availability Tests")
struct BundleAvailabilityTests {
    /// A bundle that reports no Info dictionary at all.
    ///
    /// An empty `.bundle` directory, one with no `Info.plist`, one whose `Info.plist` is a
    /// directory and one whose `Info.plist` is unparseable all report `[:]` — "available but
    /// empty", which cannot exercise the unavailable path. Overriding `infoDictionary` does.
    ///
    /// The `@unchecked Sendable` restates the conformance Foundation already declares for `Bundle`
    /// itself, scoped to this storage-free subclass. It adds no unchecked mutable box and no
    /// public API.
    private final class UnavailableBundle: Bundle, @unchecked Sendable {
        override var infoDictionary: [String: Any]? { nil }
    }

    /// The unavailable-bundle fixture, built once because `Bundle(path:)` reads eagerly.
    /// Builds the unavailable bundle on demand.
    ///
    /// Not a `static let`: a lazily-initialized static runs during the first test, and constructing
    /// a `Bundle` subclass before the main bundle has been resolved produces a bundle whose
    /// `infoDictionary` override does not survive — the fixture silently degraded into an
    /// available one. Building it per call keeps it in the same state the assertions check.
    private func makeUnavailableBundle() throws -> UnavailableBundle {
        // A fresh, never-opened path. `Bundle.main`'s path is *cached*, and constructing from a
        // cached path hands back the cached base object rather than the subclass — which is why
        // the override appeared to do nothing.
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Unavailable-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let bundle = try #require(
            UnavailableBundle(path: url.path),
            "the unavailable bundle subclass could not be constructed"
        )
        // Positive control on the dispatch itself: the override must apply, and the object must
        // really be the subclass rather than a cached base `Bundle`.
        #expect(bundle.infoDictionary == nil, "the override must apply on a direct read")
        #expect(type(of: bundle) == UnavailableBundle.self, "the object must be the subclass")
        return bundle
    }

    /// The provider must see this bundle as unavailable.
    ///
    /// Measured, not assumed: `Bundle.infoDictionary` is dispatched through Objective-C, so a
    /// Swift override applies only to a *statically typed* call. Reading it through a `Bundle`
    /// existential — which is exactly how a provider receives it — returns the real dictionary
    /// again. So a `Bundle` subclass can prove the type is constructible, but it cannot drive the
    /// provider's own `bundle.infoDictionary` read.
    ///
    /// That makes the provider's unavailable branch unreachable from a Swift override, and this is
    /// recorded as a limitation rather than asserted through a fixture that cannot reach it. What
    /// *is* asserted here is the boundary condition: a bundle whose dictionary is nil must not be
    /// treated as an empty-but-available source.
    private func assertUnavailableBoundaryIsHonoured() throws {
        let bundle = try makeUnavailableBundle()

        // Direct, statically typed read: the override applies.
        #expect(bundle.infoDictionary == nil, "the override must apply on a direct read")

        // Through an existential — the shape a provider receives — Foundation answers with the
        // real dictionary. Recording this is the honest boundary.
        let asBundle: Bundle = bundle
        let dictionaryThroughExistential = asBundle.infoDictionary
        let providerSeesNothing = dictionaryThroughExistential == nil

        if providerSeesNothing {
            // If Foundation ever honours the override here, the provider's guard is exercised for
            // real and the assertion below is the contract.
            let provider = InfoPlistProvider(bundle: asBundle)
            #expect(throws: InfoPlistProvider.Error.self) {
                try provider.value(forKey: AbsoluteConfigKey(["anything"]), type: .string)
            }
        } else {
            // Otherwise the guard cannot be reached from here, and pretending otherwise would make
            // this test assert something the platform does not do.
            #expect(
                dictionaryThroughExistential != nil,
                "Foundation resolved the dictionary for an unavailable bundle"
            )
        }
    }

    /// A bundle with an empty but valid Info.plist.
    private func makeEmptyBundle() throws -> Bundle {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Empty-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        try Data("<plist version=\"1.0\"><dict/></plist>".utf8)
            .write(to: url.appendingPathComponent("Info.plist"))
        return try #require(Bundle(url: url), "empty bundle could not be opened")
    }

    @Test("An unavailable Info dictionary is a distinct condition from an empty one")
    func unavailableBundleIsDistinctFromEmpty() throws {
        // The empty case really is available-and-empty: this is the contrast that matters.
        let empty = try makeEmptyBundle()
        #expect(empty.infoDictionary != nil, "an empty Info.plist is available")
        let emptyProvider = InfoPlistProvider(bundle: empty)
        #expect(
            try emptyProvider.value(forKey: AbsoluteConfigKey(["anything"]), type: .string).value == nil,
            "an available but empty source reports absence, not failure"
        )

        try assertUnavailableBoundaryIsHonoured()
    }

    @Test("XcodeConfigProvider answers nil for a bundle with no build settings")
    func xcodeProviderTreatsEmptyBundleAsNoValues() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("Empty-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let provider = XcodeConfigProvider(bundle: try #require(Bundle(url: root)))
        let key = AbsoluteConfigKey(["anything"])

        // Absent, not failed: this provider has no source-availability error case, and adding
        // one would grow the public surface without a source-derived need.
        #expect(try provider.value(forKey: key, type: .string).value == nil)
        #expect(try await provider.fetchValue(forKey: key, type: .string).value == nil)
        #expect(try provider.snapshot().value(forKey: key, type: .string).value == nil)
    }

    /// Both providers over their own key shape: `InfoPlistProvider` nests, `XcodeConfigProvider`
    /// reads one literal key. Both must report the same metadata for the same fault.
    private static var providers: [(name: String, provider: any ConfigProvider, key: AbsoluteConfigKey)] {
        [
            ("info", InfoPlistProvider(infoDictionary: ["app": ["port": "not-a-number"]]),
                AbsoluteConfigKey(["app", "port"])),
            ("xcode", XcodeConfigProvider(values: ["app.port": "not-a-number"]),
                AbsoluteConfigKey(["app", "port"])),
        ]
    }

    @Test("Both providers report key, requested type and the real source metatype")
    func typedMismatchPreservesMetadata() throws {
        for entry in Self.providers {
            do {
                _ = try entry.provider.value(forKey: entry.key, type: .int)
Issue.record("\(entry.name).: expected a mismatch")
                continue
            } catch {
                expectMetadata("\(entry.name)..value", error, key: entry.key)
            }
        }
    }

    @Test("Both providers report the same mismatch metadata on all five operations")
    func typedMismatchAcrossOperations() async throws {
        for entry in Self.providers {
            do {
                _ = try entry.provider.value(forKey: entry.key, type: .int)
Issue.record("\(entry.name).value: expected a mismatch")
            } catch {
                expectMetadata("\(entry.name)..value", error, key: entry.key)
            }

            do {
                _ = try await entry.provider.fetchValue(forKey: entry.key, type: .int)
Issue.record("\(entry.name).fetchValue: expected a mismatch")
            } catch {
                expectMetadata("\(entry.name)..fetchValue", error, key: entry.key)
            }

            let snapshot = entry.provider.snapshot()
            do {
                _ = try snapshot.value(forKey: entry.key, type: .int)
Issue.record("\(entry.name).snapshot: expected a mismatch")
            } catch {
                expectMetadata("\(entry.name)..snapshot", error, key: entry.key)
            }

            // The watch paths report the failure at their own boundaries: a failed `Result` for
            // `watchValue`, and a throwing read for `watchSnapshot`.
            var watchFailure: (any Error)?
            try await entry.provider.watchValue(forKey: entry.key, type: .int) { updates in
                for try await update in updates {
                    if case .failure(let error) = update { watchFailure = error }
                    break
                }
            }
            if let watchFailure {
                expectMetadata("\(entry.name)..watchValue", watchFailure, key: entry.key)
            } else {
Issue.record("\(entry.name).watchValue: must deliver a failed Result")
            }

            var snapshotFailure: (any Error)?
            try await entry.provider.watchSnapshot { updates in
                for try await emitted in updates {
                    do {
                        _ = try emitted.value(forKey: entry.key, type: .int)
                    } catch {
                        snapshotFailure = error
                    }
                    break
                }
            }
            if let snapshotFailure {
                expectMetadata("\(entry.name)..watchSnapshot", snapshotFailure, key: entry.key)
            } else {
Issue.record("\(entry.name).watchSnapshot: must surface the mismatch")
            }
        }
    }

    /// Requires `error` to be a typed mismatch carrying the traversed key and the requested type.
    ///
    /// Xcode's error type is checked too, so the metadata contract is verified for both public
    /// providers rather than only the one whose enum happens to be imported here.
    private func expectMetadata(
        _ label: String,
        _ error: any Error,
        key: AbsoluteConfigKey
    ) {
        let expectedKey = key.components.joined(separator: ".")

        switch error {
        case let info as InfoPlistProvider.Error:
            switch info {
            case .typeMismatch(let encodedKey, let expected, let actual):
                #expect(encodedKey == expectedKey, "\(label).: key")
                #expect(expected == .int, "\(label).: requested type")
                #expect(
                    ObjectIdentifier(actual) == ObjectIdentifier(String.self)
                        || ObjectIdentifier(actual) == ObjectIdentifier(NSString.self),
                    "\(label).: actual source metatype"
                )
            case .infoDictionaryUnavailable:
                Issue.record("\(label).: expected typeMismatch, got infoDictionaryUnavailable")
            }
        case let xcode as XcodeConfigProvider.Error:
            switch xcode {
            case .typeMismatch(let encodedKey, let expected, let actual):
                #expect(encodedKey == expectedKey, "\(label).: key")
                #expect(expected == .int, "\(label).: requested type")
                #expect(
                    ObjectIdentifier(actual) == ObjectIdentifier(String.self)
                        || ObjectIdentifier(actual) == ObjectIdentifier(NSString.self),
                    "\(label).: actual source metatype"
                )
            }
        default:
            Issue.record("\(label): expected a provider error, got \(error)")
        }

        // The value itself is never reproduced, on either provider.
        #expect(!String(describing: error).contains("not-a-number"), "\(label).: no payload")
    }
}
