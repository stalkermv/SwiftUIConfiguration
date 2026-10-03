//
//  XcodeConfigProviderTests.swift
//
//  Created by Valeriy Malishevskyi on 15.12.2025.
//

import Foundation
import Configuration
import PropertyListConfiguration
import Testing
@testable import XcodeConfigProvider

extension Tag {
    @Tag static var providers: Self
}

@Suite("XcodeConfigProvider Value Access", .tags(.providers))
struct XcodeConfigProviderValueTests {
    private let provider = XcodeConfigProvider(
        values: [
            "BASE_URL": "https://example.com",
            "MAX_RETRIES": NSNumber(value: 5),
            "REQUEST_TIMEOUT": NSNumber(value: 1.5),
            "FEATURE_FLAG": NSNumber(value: true),
            "AVAILABLE_REGIONS": ["us-east-1", "eu-central-1"],
            "RETRY_WINDOWS": [NSNumber(value: 1), NSNumber(value: 2)],
            "FLAG_SEQUENCE": [NSNumber(value: true), NSNumber(value: false)],
        ],
        secretKeys: ["BASE_URL"]
    )

    @Test("Reads scalar values")
    func readsScalarValues() {
        let reader = ConfigReader(provider: provider)
        #expect(reader.string(forKey: "BASE_URL", default: "") == "https://example.com")
        #expect(reader.int(forKey: "MAX_RETRIES", default: 0) == 5)
        #expect(reader.double(forKey: "REQUEST_TIMEOUT", default: 0.0) == 1.5)
        #expect(reader.bool(forKey: "FEATURE_FLAG", default: false))
    }

    @Test("Reads array values")
    func readsArrayValues() {
        let reader = ConfigReader(provider: provider)
        #expect(reader.stringArray(forKey: "AVAILABLE_REGIONS", default: []) == ["us-east-1", "eu-central-1"])
        #expect(reader.intArray(forKey: "RETRY_WINDOWS", default: []) == [1, 2])
        #expect(reader.boolArray(forKey: "FLAG_SEQUENCE", default: []) == [true, false])
    }

    @Test("Missing keys return defaults")
    func missingKeys() {
        let reader = ConfigReader(provider: provider)
        let fallback = reader.string(forKey: "UNKNOWN_KEY", default: "fallback")
        #expect(fallback == "fallback")
    }

    @Test("Type mismatch throws descriptive error")
    func typeMismatchThrows() {
        let key = AbsoluteConfigKey(["MAX_RETRIES"])
        do {
            _ = try provider.value(forKey: key, type: .string)
            Issue.record("Expected value(forKey:type:) to throw")
        } catch let error as XcodeConfigProvider.Error {
            // The provider's own public case, carrying key and requested type. `actual` is the
            // source type, never the value: the port is secret and must not reach a message.
            switch error {
            case .typeMismatch(let encodedKey, let expected, _):
                #expect(encodedKey == "MAX_RETRIES")
                #expect(expected == .string)
            }
            #expect(!String(describing: error).contains("5"))
        } catch {
            Issue.record("Expected XcodeConfigProvider.Error.typeMismatch, got \(error)")
        }
    }

    @Test("Secret metadata is preserved")
    func secretMetadataPropagates() throws {
        let key = AbsoluteConfigKey(["BASE_URL"])
        let result = try provider.value(forKey: key, type: .string)
        #expect(result.value?.isSecret == true)
    }
}

