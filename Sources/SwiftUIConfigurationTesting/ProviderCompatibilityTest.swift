//
//  ProviderCompatibilityTest.swift
//  SwiftUIConfigurationTesting
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import ConfigurationTesting
import Foundation

/// A wrapper around upstream provider compatibility testing that verifies custom `ConfigProvider`
/// implementations conform to expected value retrieval, snapshot, and watching behaviors.
public struct ProviderCompatibilityTest: Sendable {
    /// The standard test dataset required for full upstream provider compatibility validation.
    ///
    /// This dataset contains 20 standard key-value pairs matching Apple's compatibility test
    /// expectations across all standard types and arrays. Each value is non-secret.
    public static let standardValues: [AbsoluteConfigKey: ConfigValue] = {
        let magic: [UInt8] = [0x6d, 0x61, 0x67, 0x69, 0x63]
        let magic2: [UInt8] = [0x6d, 0x61, 0x67, 0x69, 0x63, 0x32]

        return [
            AbsoluteConfigKey(ConfigKey("string")): ConfigValue(.string("Hello"), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.string")): ConfigValue(.string("Other Hello"), isSecret: false),
            AbsoluteConfigKey(ConfigKey("int")): ConfigValue(.int(42), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.int")): ConfigValue(.int(24), isSecret: false),
            AbsoluteConfigKey(ConfigKey("double")): ConfigValue(.double(3.14), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.double")): ConfigValue(.double(2.72), isSecret: false),
            AbsoluteConfigKey(ConfigKey("bool")): ConfigValue(.bool(true), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.bool")): ConfigValue(.bool(false), isSecret: false),
            AbsoluteConfigKey(ConfigKey("bytes")): ConfigValue(.bytes(magic), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.bytes")): ConfigValue(.bytes(magic2), isSecret: false),
            AbsoluteConfigKey(ConfigKey("stringy.array")): ConfigValue(.stringArray(["Hello", "World"]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.stringy.array")): ConfigValue(.stringArray(["Hello", "Swift"]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("inty.array")): ConfigValue(.intArray([42, 24]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.inty.array")): ConfigValue(.intArray([16, 32]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("doubly.array")): ConfigValue(.doubleArray([3.14, 2.72]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.doubly.array")): ConfigValue(.doubleArray([0.9, 1.8]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("booly.array")): ConfigValue(.boolArray([true, false]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.booly.array")): ConfigValue(.boolArray([false, true, true]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("byteChunky.array")): ConfigValue(.byteChunkArray([magic, magic2]), isSecret: false),
            AbsoluteConfigKey(ConfigKey("other.byteChunky.array")): ConfigValue(.byteChunkArray([magic, magic2, magic]), isSecret: false),
        ]
    }()

    private let provider: any ConfigProvider
    private let overrides: [String: ConfigContent]

    /// Creates a new provider compatibility test instance.
    /// - Parameters:
    ///   - provider: The `ConfigProvider` to test.
    ///   - overrides: Custom value overrides to apply during validation.
    public init(
        provider: any ConfigProvider,
        overrides: [String: ConfigContent] = [:]
    ) {
        self.provider = provider
        self.overrides = overrides
    }

    /// Runs the upstream compatibility test suite sequentially against the configured provider.
    ///
    /// The upstream suite executes value retrieval, fetch, watch, snapshot, and watch-snapshot
    /// validation phases. Value mismatches are recorded as Swift Testing `#expect` issues.
    /// If any phase encounters a thrown provider error or cancellation, the error is propagated
    /// immediately without attempting subsequent phases. The method does not return a Boolean.
    ///
    /// - Throws: An error thrown by the provider under test during execution.
    public func run() async throws {
        let compatibility = ConfigurationTesting.ProviderCompatTest(
            provider: provider,
            configuration: .init(overrides: overrides)
        )
        try await compatibility.runTest()
    }
}
