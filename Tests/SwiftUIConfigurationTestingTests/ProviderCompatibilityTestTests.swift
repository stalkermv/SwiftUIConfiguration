//
//  ProviderCompatibilityTestTests.swift
//  SwiftUIConfigurationTestingTests
//

import Configuration
import Foundation
import SwiftUIConfigurationTesting
import Testing

private struct InjectedProviderError: Error, Equatable {}

private struct ThrowingValueProvider: ConfigProvider, ConfigSnapshot {
    var providerName: String { "ThrowingValueProvider" }

    func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        throw InjectedProviderError()
    }

    func fetchValue(forKey key: AbsoluteConfigKey, type: ConfigType) async throws -> LookupResult {
        throw InjectedProviderError()
    }

    func snapshot() -> any ConfigSnapshot {
        self
    }

    func watchValue<Return: ~Copyable>(
        forKey key: AbsoluteConfigKey,
        type: ConfigType,
        updatesHandler handler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Error>, Never>
        ) async throws -> Return
    ) async throws -> Return {
        try await watchValueFromValue(forKey: key, type: type, updatesHandler: handler)
    }

    func watchSnapshot<Return: ~Copyable>(
        updatesHandler: nonisolated(nonsending) (_ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>) async throws -> Return
    ) async throws -> Return {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }
}

@Suite("Provider Compatibility Test Tests")
struct ProviderCompatibilityTestTests {

    @Test("Standard dataset contains all 20 expected type and content entries")
    func standardValuesCompleteness() {
        let dataset = ProviderCompatibilityTest.standardValues
        #expect(dataset.count == 20)

        let magic: [UInt8] = [0x6d, 0x61, 0x67, 0x69, 0x63]
        let magic2: [UInt8] = [0x6d, 0x61, 0x67, 0x69, 0x63, 0x32]

        let expectedEntries: [(String, ConfigContent)] = [
            ("string", .string("Hello")),
            ("other.string", .string("Other Hello")),
            ("int", .int(42)),
            ("other.int", .int(24)),
            ("double", .double(3.14)),
            ("other.double", .double(2.72)),
            ("bool", .bool(true)),
            ("other.bool", .bool(false)),
            ("bytes", .bytes(magic)),
            ("other.bytes", .bytes(magic2)),
            ("stringy.array", .stringArray(["Hello", "World"])),
            ("other.stringy.array", .stringArray(["Hello", "Swift"])),
            ("inty.array", .intArray([42, 24])),
            ("other.inty.array", .intArray([16, 32])),
            ("doubly.array", .doubleArray([3.14, 2.72])),
            ("other.doubly.array", .doubleArray([0.9, 1.8])),
            ("booly.array", .boolArray([true, false])),
            ("other.booly.array", .boolArray([false, true, true])),
            ("byteChunky.array", .byteChunkArray([magic, magic2])),
            ("other.byteChunky.array", .byteChunkArray([magic, magic2, magic])),
        ]

        for (keyString, expectedContent) in expectedEntries {
            let key = AbsoluteConfigKey(ConfigKey(keyString))
            guard let value = dataset[key] else {
                Issue.record("Missing expected key: \(keyString)")
                continue
            }
            #expect(value.content == expectedContent, "Mismatch for key: \(keyString)")
            #expect(!value.isSecret, "Value for key \(keyString) should not be marked secret")
        }
    }

    @Test("Running compatibility test over seeded MutableInMemoryProvider succeeds")
    func runCompatibilityWithStandardValues() async throws {
        let provider = MutableInMemoryProvider(initialValues: ProviderCompatibilityTest.standardValues)
        let compatibilityTest = ProviderCompatibilityTest(provider: provider)

        try await compatibilityTest.run()
    }

    @Test("Overrides are forwarded to upstream compatibility runner")
    func overridesForwarding() async throws {
        var values = ProviderCompatibilityTest.standardValues
        // Replace the standard "Hello" string in the provider seed with "Custom Hello".
        // Upstream ProviderCompatTest expects "Hello" by default; it only passes when
        // the override ("Custom Hello") reaches all 5 validation phases.
        values[AbsoluteConfigKey(ConfigKey("string"))] = ConfigValue(.string("Custom Hello"), isSecret: false)

        let provider = MutableInMemoryProvider(initialValues: values)
        let compatibilityTest = ProviderCompatibilityTest(
            provider: provider,
            overrides: ["string": .string("Custom Hello")]
        )

        try await compatibilityTest.run()
    }

    @Test("Thrown error in value phase propagates immediately without catching")
    func failureInjectionPropagation() async {
        let throwingProvider = ThrowingValueProvider()
        let compatibilityTest = ProviderCompatibilityTest(provider: throwingProvider)

        await #expect(throws: InjectedProviderError.self) {
            try await compatibilityTest.run()
        }
    }
}
