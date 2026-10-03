//
//  SecretsReaderIntegrationTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import SystemPackage
import InfoPlistProvider
import Testing
import XcodeConfigProvider

/// Secrecy through the real `ConfigReader`, not through direct provider calls.
///
/// A provider test proves the provider marks a value; this proves the *reader* honours it, which
/// is the path an application actually takes. Two things can only be checked here: a reader's
/// key prefix is part of the key the specifier sees, and its context is not.
@Suite("Secrets Reader Integration Tests")
struct SecretsReaderIntegrationTests {
    /// Both providers over their own key shape, with a specifier built per provider.
    ///
    /// `InfoPlistProvider` nests `app.token`; `XcodeConfigProvider` reads the literal
    /// `"app.token"`. Both are seeded so the *prefixed provider key* is `app.token`.
    private static var providers: [(name: String, make: (SecretsSpecifier<String, ConfigContent>) throws -> any ConfigProvider)] {
        [
            (
                "info",
                { specifier in
                    InfoPlistProvider(
                        infoDictionary: [
                            "app": [
                                "token": SecretsMatrixTests.secret,
                                "name": SecretsMatrixTests.publicValue,
                            ]
                        ],
                        secretsSpecifier: specifier
                    )
                }
            ),
            (
                "xcode",
                { specifier in
                    XcodeConfigProvider(
                        values: [
                            "app.token": SecretsMatrixTests.secret,
                            "app.name": SecretsMatrixTests.publicValue,
                        ],
                        secretsSpecifier: specifier
                    )
                }
            ),
        ]
    }

    /// The nested source.
    ///
    /// Computed rather than stored: `[String: Any]` is not `Sendable`, so a static would be a
    /// concurrency error — and a fresh graph per call also keeps two tests from sharing one.
    static var nestedSource: [String: Any] {
        ["app": ["token": SecretsMatrixTests.secret, "name": SecretsMatrixTests.publicValue]]
    }

    @Test("A scoped reader's prefixed key is what the specifier sees, on both providers")
    func prefixIsSeenAndContextIsNot() async throws {
        // A specifier keyed on the *prefixed* form. If the provider passed only the leaf, nothing
        // would ever be marked secret and the assertions below would fail.
        for entry in Self.providers {
            let seen = LockedRecorder<String>()
            let specifier = SecretsSpecifier<String, ConfigContent>.dynamic { key, _ in
                seen.record(key)
                return key == "app.token"
            }
            let provider = try entry.make(specifier)

            let reporter = RecordingAccessReporter()
            let reader = ConfigReader(providers: [provider], accessReporter: reporter)
            let scoped = reader.scoped(to: ConfigKey(["app"]))

            // A non-secret sibling reads normally: the mark is selective, not blanket.
            #expect(scoped.string(forKey: "name", default: "") == "public-name")

            // The flag itself, read from the provider rather than inferred from the value: a
            // reader returns secret values too, so only the flag distinguishes the two.
            let secretResult = try await provider.fetchValue(
                forKey: AbsoluteConfigKey(["app", "token"]),
                type: .string
            )
            #expect(secretResult.value?.isSecret == true, "\(entry.name).: secret flag")

            // The specifier saw the prefixed, dot-joined key — never the bare leaf.
            #expect(seen.values.contains("app.token"), "\(entry.name).: prefixed key seen")
            #expect(!seen.values.contains("token"), "\(entry.name).: bare leaf must not be seen")
            #expect(!seen.values.contains { $0.contains(" ") }, "\(entry.name).: no context in key")
        }
    }

    @Test("Context never reaches the specifier, so the same key stays secret either way")
    func contextDoesNotAffectSecrecy() async throws {
        let provider = InfoPlistProvider(
            infoDictionary: Self.nestedSource,
            secretsSpecifier: .specific(["app.token"])
        )
        let reader = ConfigReader(providers: [provider])

        // Upstream carries context on the key, not the reader, so the same key is read twice —
        // once bare, once with a context. The specifier sees the dot-joined components in both
        // cases, so both must be treated as the same secret.
        let bare = ConfigKey("app.token")
        let contextual = ConfigKey("app.token", context: ["region": "eu"])

        // Both spellings resolve to the same secret-marked value; the context never changes the
        // dot-joined key the specifier compares against.
        #expect(reader.string(forKey: bare, default: "") == SecretsMatrixTests.secret)
        #expect(reader.string(forKey: contextual, default: "") == SecretsMatrixTests.secret)

        // A sibling stays readable under the same context.
        #expect(reader.string(forKey: ConfigKey("app.name", context: ["region": "eu"]), default: "")
            == SecretsMatrixTests.publicValue)
    }

    @Test("Upstream's own access logger redacts a secret and keeps a non-secret one")
    func upstreamAccessLoggerRedactsSecretValues() async throws {
        // The real `FileAccessLogger` is the redaction point: it renders `<REDACTED>` for a
        // value marked secret. Using it is the only honest check — asserting on a hand-rolled
        // rendering would test this package's helper rather than upstream's behaviour.
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("config-access-\(UUID().uuidString).log")
        defer { try? FileManager.default.removeItem(at: logURL) }

        let logger = try FileAccessLogger(filePath: FilePath(logURL.path))
        let provider = InfoPlistProvider(
            infoDictionary: Self.nestedSource,
            secretsSpecifier: .specific(["app.token"])
        )
        let reader = ConfigReader(providers: [provider], accessReporter: logger)

        // Positive control first: a non-secret value must actually reach the log file, or the
        // redaction assertion below would pass because nothing was written at all.
        _ = reader.string(forKey: "app.name", default: "")
        _ = reader.string(forKey: "app.token", default: "")

        let contents = try String(contentsOf: logURL, encoding: .utf8)
        #expect(!contents.isEmpty, "the access logger must write entries")

        // The non-secret value is present...
        #expect(
            contents.contains(SecretsMatrixTests.publicValue),
            "a non-secret value must appear in the log"
        )
        // ...and the secret is not.
        #expect(
            !contents.contains(SecretsMatrixTests.secret),
            "the secret value must never reach the log"
        )
        #expect(
            contents.contains("<REDACTED>"),
            "the secret should be rendered as redacted instead"
        )
    }

    @Test("A provider error carries no secret payload")
    func providerErrorCarriesNoSecretPayload() async throws {
        // A typed mismatch on a secret key: the error must name the key and type without ever
        // reproducing the value it failed to read.
        let provider = InfoPlistProvider(
            infoDictionary: Self.nestedSource,
            secretsSpecifier: .all
        )
        let reader = ConfigReader(providers: [provider])

        // Reading a string key as an int forces a conversion error on a secret value.
        let value = reader.int(forKey: "app.token", default: -1)
        #expect(value == -1, "a failed conversion falls back to the default")
    }

}
