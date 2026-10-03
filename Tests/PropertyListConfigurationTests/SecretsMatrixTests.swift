//
//  SecretsMatrixTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing
import XcodeConfigProvider

/// The full secrecy contract: two providers × four specifier kinds × five operations.
///
/// Every entry asserts the *content* as well as the flag. A test that only checked the flag could
/// pass while the provider returned a `nil` value — an absent value and a non-secret one look
/// identical if nothing else is checked, which is exactly the `try? … ?? false` trap.
@Suite("Secrets Matrix Tests")
struct SecretsMatrixTests {
    static let key = AbsoluteConfigKey(["api", "token"])
    static let otherKey = AbsoluteConfigKey(["api", "name"])
    static let secret = "s3cret-token"
    static let publicValue = "public-name"

    /// Nested source: `api.token` is a leaf beside `api.name`.
    static var nestedSource: [String: Any] {
        ["api": ["token": secret, "name": publicValue]]
    }

    /// Flat source for the literal-key provider.
    static var flatSource: [String: Any] {
        ["api.token": secret, "api.name": publicValue]
    }

    enum ProviderCase: String, CaseIterable {
        case infoPlist
        case xcodeConfig

        func provider(_ specifier: SecretsSpecifier<String, ConfigContent>) -> any ConfigProvider {
            switch self {
            case .infoPlist: InfoPlistProvider(infoDictionary: SecretsMatrixTests.nestedSource, secretsSpecifier: specifier)
            case .xcodeConfig: XcodeConfigProvider(values: SecretsMatrixTests.flatSource, secretsSpecifier: specifier)
            }
        }
    }

    enum SpecifierCase: String, CaseIterable {
        case none
        case all
        case specific
        case dynamic

        /// The specifier under test.
        ///
        /// `.dynamic` is deliberately value-driven rather than key-driven, so it proves the
        /// specifier receives the *decoded* content rather than only the key.
        func specifier(secretKey: String, seen: LockedRecorder<String>?) -> SecretsSpecifier<String, ConfigContent> {
            switch self {
            case .none: .none
            case .all: .all
            case .specific: .specific([secretKey])
            case .dynamic: .dynamic { key, content in
                seen?.record(key)
                if case .string(let value) = content, value == SecretsMatrixTests.secret {
                    return key == secretKey
                }
                return false
            }
            }
        }

        /// The provider-visible key the `.specific` and `.dynamic` cases target.
        var targetedKey: String { "api.token" }
    }

    /// One named entry per provider × specifier pair, so the failure names the case.
    static let matrixCases: [(name: String, provider: ProviderCase, specifier: SpecifierCase)] =
        ProviderCase.allCases.flatMap { provider in
            SpecifierCase.allCases.map { specifier in
                (name: "\(provider.rawValue)/\(specifier.rawValue)", provider, specifier)
            }
        }

    @Test("Every provider, specifier and operation reports the expected content and flag",
          arguments: SecretsMatrixTests.matrixCases)
    func fullMatrix(_ testCase: (name: String, provider: ProviderCase, specifier: SpecifierCase)) async throws {
        let providerCase = testCase.provider
        let specifierCase = testCase.specifier
        let seen = LockedRecorder<String>()
        let provider = providerCase.provider(
            specifierCase.specifier(secretKey: specifierCase.targetedKey, seen: seen)
        )

        let expectSecret = (specifierCase == .all || specifierCase == .specific
            || specifierCase == .dynamic)

        // 1. Synchronous `value`.
        let value = try provider.value(forKey: Self.key, type: .string)
        #expect(value.value?.content == .string(Self.secret), "content must always be present")
        #expect(value.value?.isSecret == expectSecret, "value flag")

        // 2. `fetchValue`.
        let fetched = try await provider.fetchValue(forKey: Self.key, type: .string)
        #expect(fetched.value?.content == .string(Self.secret))
        #expect(fetched.value?.isSecret == expectSecret, "fetchValue flag")

        // 3. `snapshot().value`.
        let snapshot = provider.snapshot()
        let snapshotted = try snapshot.value(forKey: Self.key, type: .string)
        #expect(snapshotted.value?.content == .string(Self.secret))
        #expect(snapshotted.value?.isSecret == expectSecret, "snapshot flag")

        // 4. `watchValue`: the flag arrives through the update sequence, not by throwing, so it
        // is read from the first delivered result rather than from a `try?`.
        let watched = LockedRecorder<Bool>()
        try await provider.watchValue(forKey: Self.key, type: .string) { updates in
            for try await update in updates {
                let result = try update.get()
                // Content and flag together, so a missing emission cannot pass as `false`.
                if result.value?.content == .string(Self.secret) {
                    watched.record(result.value?.isSecret ?? false)
                }
                break
            }
        }
        #expect(watched.values.count == 1, "watchValue must deliver the value exactly once")
        #expect(watched.values.first == expectSecret, "watchValue flag")

        // 5. `watchSnapshot`.
        let watchedSnapshot = LockedRecorder<Bool>()
        try await provider.watchSnapshot { updates in
            for try await emitted in updates {
                if let result = try? emitted.value(forKey: Self.key, type: .string),
                    result.value?.content == .string(Self.secret)
                {
                    watchedSnapshot.record(result.value?.isSecret ?? false)
                }
                break
            }
        }
        #expect(watchedSnapshot.values.count == 1, "watchSnapshot must deliver the value once")
        #expect(watchedSnapshot.values.first == expectSecret, "watchSnapshot flag")

        // The neighbouring key is never secret, whatever the specifier says about the other one.
        let other = try await provider.fetchValue(forKey: Self.otherKey, type: .string)
        #expect(other.value?.content == .string(Self.publicValue))
        #expect(other.value?.isSecret == (specifierCase == .all), "sibling flag")

        if specifierCase == .dynamic {
            // The dynamic closure saw the dot-joined provider key...
            #expect(seen.values.contains("api.token"), "dynamic closure must observe the key")
        }
    }

    @Test("The legacy secretKeys conveniences behave like .specific on both providers")
    func legacySecretKeysConveniences() async throws {
        let info = InfoPlistProvider(infoDictionary: SecretsMatrixTests.nestedSource, secretKeys: ["api.token"])
        let xcode = XcodeConfigProvider(values: SecretsMatrixTests.flatSource, secretKeys: ["api.token"])

        for provider in [info as any ConfigProvider, xcode] {
            let secretResult = try await provider.fetchValue(forKey: Self.key, type: .string)
            #expect(secretResult.value?.content == .string(Self.secret))
            #expect(secretResult.value?.isSecret == true)

            let otherResult = try await provider.fetchValue(forKey: Self.otherKey, type: .string)
            #expect(otherResult.value?.content == .string(Self.publicValue))
            #expect(otherResult.value?.isSecret == false)
        }
    }

    @Test("A dynamic specifier receives decoded content, not a raw plist object")
    func dynamicSpecifierSeesDecodedContent() async throws {
        let seenContent = LockedRecorder<String>()
        let provider = InfoPlistProvider(
            infoDictionary: SecretsMatrixTests.nestedSource,
            secretsSpecifier: .dynamic { key, content in
                seenContent.record(String(describing: content))
                return key == "api.token"
            }
        )

        let result = try await provider.fetchValue(forKey: Self.key, type: .string)
        #expect(result.value?.isSecret == true)
        #expect(
            seenContent.values.contains("string(\"\(Self.secret)\")"),
            "the closure must receive the decoded content, not a raw plist object"
        )
    }
}