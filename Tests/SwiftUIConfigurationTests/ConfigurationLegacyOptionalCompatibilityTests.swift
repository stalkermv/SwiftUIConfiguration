//
//  ConfigurationLegacyOptionalCompatibilityTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Compatibility behavior of the deprecated optional `default:` overloads.
///
/// Every ordinary test uses canonical construction, so this file is the one place the legacy
/// spelling appears. Its two facts are deliberate and must both hold: the deprecated overload
/// still seeds a descriptor's declared default, and that default is observed only before the
/// watch reports a live value — the upstream optional watcher reports an absent key as `nil`,
/// which is why a non-nil legacy fallback is not a real fallback.

@Suite("Legacy Optional Compatibility Tests", .tags(.descriptor))
struct ConfigurationLegacyOptionalCompatibilityTests {
    @Test("A legacy optional key keeps its declared initial default")
    func legacyInitialDefaultSurvives() {
        let descriptor: ConfigurationKey<String?> = .init(
            ConfigKey("legacy.string"),
            default: "declared"
        )

        #expect(descriptor.defaultValue == "declared")
    }

    @Test("A legacy optional key reports a live nil once the watch runs")
    func legacyInitialDefaultYieldsToLiveNil() async {
        // The declared default exists, but an absent key is what the optional watcher reports,
        // so the first emission is nil rather than the declared default.
        let descriptor: ConfigurationKey<String?> = .init(
            ConfigKey("legacy.string"),
            default: "declared"
        )

        #expect(
            await ConfigurationDescriptorTests.firstEmission(descriptor, in: [:])
                .isEmitting(nil)
        )
    }

    @Test("A legacy optional key still reads a present value")
    func legacyReadsPresentValue() async {
        let descriptor: ConfigurationKey<String?> = .init(
            ConfigKey("legacy.string"),
            default: "declared"
        )

        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                descriptor,
                in: ["legacy.string": .init(.string("live"), isSecret: false)]
            ).isEmitting("live")
        )
    }

    @Test("The legacy overloads and canonical spellings produce the same descriptor contract")
    func legacyAndCanonicalAgreeOnKey() {
        // Same key and same secret flag: only the initial default differs, which is the whole of
        // what the deprecated overload still contributes.
        let legacy: ConfigurationKey<Int?> = .init(ConfigKey("legacy.int"), default: 7)
        let canonical: ConfigurationKey<Int?> = .init(ConfigKey("legacy.int"))

        #expect(legacy.key.components == canonical.key.components)
        #expect(legacy.isSecret == canonical.isSecret)
        #expect(legacy.defaultValue == 7)
        #expect(canonical.defaultValue == nil)
    }
}