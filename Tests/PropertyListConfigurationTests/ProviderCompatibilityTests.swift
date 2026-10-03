//
//  ProviderCompatibilityTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import SwiftUIConfigurationTesting
import Testing
import XcodeConfigProvider

/// Runs the unmodified upstream compatibility harness against both providers.
///
/// The harness itself is upstream's, unmodified: this file only seeds the exact 20-key payload in
/// each provider's own representation and asserts, as a preflight, that all 20 keys are present
/// and all 10 absent keys are missing. Running the harness against a mis-seeded provider would
/// otherwise report failures that look like provider bugs.
@Suite("Provider Compatibility Tests")
struct ProviderCompatibilityTests {
    /// The keys the harness expects to be absent. Deliberately not seeded anywhere.
    static let absentKeys = [
        "absent.string", "absent.int", "absent.double", "absent.bool", "absent.bytes",
        "absent.string.array", "absent.int.array", "absent.double.array",
        "absent.bool.array", "absent.byteChunk.array",
    ]

    @Test("InfoPlistProvider passes the unmodified upstream compatibility harness")
    func infoPlistProviderPassesUpstreamHarness() async throws {
        let provider = InfoPlistProvider(infoDictionary: CompatibilityFixture.nestedSource())
        try await assertFixtureSeededCorrectly(provider: provider, typeFor: Self.type(ofEntry:))

        try await ProviderCompatibilityTest(provider: provider).run()
    }

    @Test("XcodeConfigProvider passes the unmodified upstream compatibility harness")
    func xcodeConfigProviderPassesUpstreamHarness() async throws {
        let provider = XcodeConfigProvider(values: CompatibilityFixture.flatSource())
        try await assertFixtureSeededCorrectly(provider: provider, typeFor: Self.type(ofEntry:))

        try await ProviderCompatibilityTest(provider: provider).run()
    }

    /// The config type each standard entry must be requested as.
    private static func type(ofEntry entry: CompatibilityFixture.Entry) -> ConfigType {
        switch entry {
        case .string, .otherString: return .string
        case .int, .otherInt: return .int
        case .double, .otherDouble: return .double
        case .bool, .otherBool: return .bool
        case .bytes, .otherBytes: return .bytes
        case .stringyArray, .otherStringyArray: return .stringArray
        case .intyArray, .otherIntyArray: return .intArray
        case .doublyArray, .otherDoublyArray: return .doubleArray
        case .boolyArray, .otherBoolyArray: return .boolArray
        case .byteChunkyArray, .otherByteChunkyArray: return .byteChunkArray
        }
    }
}

/// Asserts the fixture really seeded 20 present keys and left 10 absent ones missing.
///
/// Running the harness before this would produce failures that look like provider defects but
/// are really a fixture bug, so the check runs first and fails loudly on its own.
private func assertFixtureSeededCorrectly(
    provider: any ConfigProvider,
    typeFor: (CompatibilityFixture.Entry) -> ConfigType
) async throws {
    var missing: [String] = []
    for entry in CompatibilityFixture.Entry.allCases {
        let result = try await provider.fetchValue(
            forKey: entry.absoluteKey,
            type: typeFor(entry)
        )
        if result.value == nil {
            missing.append(entry.flatKey)
        }
    }
    #expect(missing.isEmpty, "fixture did not seed: \(missing)")

    var unexpectedlyPresent: [String] = []
    for key in ProviderCompatibilityTests.absentKeys {
        let result = try await provider.fetchValue(
            forKey: AbsoluteConfigKey([key]),
            type: .string
        )
        if result.value != nil {
            unexpectedlyPresent.append(key)
        }
    }
    #expect(unexpectedlyPresent.isEmpty, "fixture seeded absent keys: \(unexpectedlyPresent)")
}
