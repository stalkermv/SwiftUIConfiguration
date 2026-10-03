//
//  InfoPlistProviderTests.swift
//
//  Created by Valeriy Malishevskyi on 15.12.2025.
//

import Foundation
import Configuration
import PropertyListConfiguration
import Testing
@testable import InfoPlistProvider

extension Tag {
    @Tag static var providers: Self
}

@Suite("InfoPlistProvider Value Access", .tags(.providers))
struct InfoPlistProviderValueTests {
    private let provider = InfoPlistProvider(
        infoDictionary: [
            "API_ENDPOINT": "https://example.com",
            "API_PORT": NSNumber(value: 8080),
            "API_TIMEOUT": NSNumber(value: 2.5),
            "API_ENABLED": NSNumber(value: true),
            "ALLOWED_HOSTS": ["api.example.com", "cdn.example.com"],
            "RETRY_DELAYS": [NSNumber(value: 1), NSNumber(value: 3), NSNumber(value: 5)],
            "FLAGS": [NSNumber(value: true), NSNumber(value: false)],
        ],
        secretKeys: ["API_ENDPOINT"]
    )

    @Test("Reads string values")
    func readsStringValue() throws {
        let reader = ConfigReader(provider: provider)
        let endpoint = reader.string(forKey: "API_ENDPOINT", default: "fallback")
        #expect(endpoint == "https://example.com")
    }

    @Test("Reads numeric values")
    func readsNumericValues() {
        let reader = ConfigReader(provider: provider)
        #expect(reader.int(forKey: "API_PORT", default: 0) == 8080)
        #expect(reader.double(forKey: "API_TIMEOUT", default: 0.0) == 2.5)
    }

    @Test("Reads boolean values")
    func readsBooleanValues() {
        let reader = ConfigReader(provider: provider)
        #expect(reader.bool(forKey: "API_ENABLED", default: false))
    }

    @Test("Reads array values")
    func readsArrayValues() {
        let reader = ConfigReader(provider: provider)
        let hosts = reader.stringArray(forKey: "ALLOWED_HOSTS", default: [])
        #expect(hosts == ["api.example.com", "cdn.example.com"])

        let delays = reader.intArray(forKey: "RETRY_DELAYS", default: [])
        #expect(delays == [1, 3, 5])

        let flags = reader.boolArray(forKey: "FLAGS", default: [])
        #expect(flags == [true, false])
    }

    @Test("Missing keys fall back to defaults")
    func missingKeysUseDefaults() {
        let reader = ConfigReader(provider: provider)
        let missing = reader.string(forKey: "MISSING_KEY", default: "default")
        #expect(missing == "default")
    }

    @Test("Type mismatch throws descriptive error")
    func typeMismatchThrows() {
        let key = AbsoluteConfigKey(["API_PORT"])
        do {
            _ = try provider.value(forKey: key, type: .string)
            Issue.record("Expected value(forKey:type:) to throw")
        } catch let error as InfoPlistProvider.Error {
            switch error {
            case .typeMismatch(let encodedKey, let expected, _):
                #expect(encodedKey == "API_PORT")
                #expect(expected == .string)
            default:
                Issue.record("Unexpected InfoPlistProvider error: \(error)")
            }
            // The port is secret, so it must not appear in the message either way.
            #expect(!String(describing: error).contains("8080"))
        } catch {
            Issue.record("Expected InfoPlistProvider.Error.typeMismatch, got \(error)")
        }
    }

    @Test("Secret keys propagate metadata")
    func secretKeysMarkValues() throws {
        let key = AbsoluteConfigKey(["API_ENDPOINT"])
        let result = try provider.value(forKey: key, type: .string)
        #expect(result.value?.isSecret == true)
    }
}

