//
//  XcodeConfigProvider.swift
//  XcodeConfigProvider
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Configuration
import PropertyListConfiguration

/// A configuration provider that surfaces Xcode build settings exposed through
/// `Bundle.object(forInfoDictionaryKey:)`.
///
/// Use this provider to bridge `.xcconfig` values into your SwiftUI views without manually
/// synchronizing them with environment variables or JSON files.
///
/// - Important: This provider looks up a *flat* key. A configuration key with components
///   `["api", "timeout"]` is read as the literal Info.plist key `"api.timeout"`, not by walking a
///   nested dictionary. That is what `object(forInfoDictionaryKey:)` does, and it is why this
///   provider and `InfoPlistProvider` can disagree about the same key when one Info.plist holds
///   both a literal `"api.timeout"` entry and a nested `api` → `timeout` dictionary.
///
/// - Important: Values are frozen when the provider is created, so a later change to the bundle
///   cannot make an existing snapshot disagree with an earlier read.
public struct XcodeConfigProvider: ConfigProvider {
    /// Errors thrown by ``XcodeConfigProvider``.
    public enum Error: Swift.Error, Sendable {
        /// The value stored in the Info dictionary cannot be converted to the expected type.
        ///
        /// `actual` is the *type* of the value found, never the value: a mismatching value may be
        /// a secret this provider was asked to protect, and an error is not a safe place for it.
        case typeMismatch(key: String, expected: ConfigType, actual: Any.Type)
    }

    public let providerName: String = "XcodeConfigProvider"

    /// The frozen tree, keyed by the flat key this provider reads.
    private let lookup: FrozenPropertyListLookup

    /// Creates a provider that reads from the specified bundle's build settings.
    ///
    /// - Parameters:
    ///   - bundle: The bundle to interrogate. Defaults to `.main`.
    ///   - secretsSpecifier: Decides which keys are secret. The specifier receives the dot-joined
    ///     provider key and the decoded content.
    public init(
        bundle: Bundle = .main,
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        self.lookup = FrozenPropertyListLookup(
            Self.freezeBuildSettings(bundle),
            secretsSpecifier: secretsSpecifier,
            resolvesFlatKeys: true
        )
    }

    /// Creates a provider backed by a custom dictionary of build settings.
    ///
    /// The dictionary form mirrors the flat, literal key lookup above, so a test can express the
    /// same shape a bundle produces.
    ///
    /// - Parameters:
    ///   - values: Dictionary representing Info.plist entries, read by literal dot-joined key.
    ///   - secretsSpecifier: Decides which keys are secret.
    public init(
        values: [String: Any],
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        self.lookup = FrozenPropertyListLookup(
            FrozenPropertyList(values: values),
            secretsSpecifier: secretsSpecifier,
            resolvesFlatKeys: true
        )
    }

    /// Creates a provider treating `secretKeys` as secret.
    ///
    /// - Parameters:
    ///   - bundle: The bundle to interrogate. Defaults to `.main`.
    ///   - secretKeys: Keys to mark secret. Required, so this call cannot be ambiguous with the
    ///     specifier overload.
    public init(bundle: Bundle = .main, secretKeys: Set<String>) {
        self.init(bundle: bundle, secretsSpecifier: .specific(secretKeys))
    }

    /// Creates a provider treating `secretKeys` as secret, over a dictionary.
    public init(values: [String: Any], secretKeys: Set<String>) {
        self.init(values: values, secretsSpecifier: .specific(secretKeys))
    }

    /// Freezes the bundle's build settings as flat literal keys.
    ///
    /// Both sources are snapshotted, because `Bundle.object(forInfoDictionaryKey:)` — the API
    /// this provider mirrors — resolves a localization when one exists and otherwise falls back
    /// to the raw value. Reading `localizedInfoDictionary` alone would lose every key that has no
    /// localized variant, which is most of an ordinary build.
    ///
    /// `localizedInfoDictionary` supplies the overrides; the raw `infoDictionary` supplies
    /// everything else, so a bundle with no localization at all still works.
    private static func freezeBuildSettings(_ bundle: Bundle) -> FrozenPropertyList {
        // The key set is the union of both sources, but each value is read through
        // `object(forInfoDictionaryKey:)` — the API this provider mirrors. That is what
        // resolves a localization when one exists and falls back to the raw value otherwise, so
        // it is the only faithful way to snapshot a bundle. Reading the two dictionaries and
        // merging them would be an inferred approximation of that rule.
        let raw = bundle.infoDictionary ?? [:]
        let localized = bundle.localizedInfoDictionary ?? [:]
        var keys: Set<String> = []
        for (key, _) in raw { keys.insert(key) }
        for (key, _) in localized { keys.insert(key) }

        var flat: [String: Any] = [:]
        for key in keys {
            // Only string keys can be reached by a dotted literal lookup; a key of any other
            // type is genuinely unaddressable and is skipped.
            guard let value = bundle.object(forInfoDictionaryKey: key) else { continue }
            flat[key] = value
        }

        return FrozenPropertyList(values: flat)
    }

    public func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        try Self.resolveThrough(lookup, key: key, type: type)
    }

    public func fetchValue(
        forKey key: AbsoluteConfigKey,
        type: ConfigType
    ) async throws -> LookupResult {
        try Self.resolveThrough(lookup, key: key, type: type)
    }

    /// Resolves `key` through `lookup`, translating a shared failure into this provider's error.
    ///
    /// Shared by the provider and its snapshot so neither reports the shared error directly or
    /// diverges in how a real one is reported.
    static func resolveThrough(
        _ lookup: FrozenPropertyListLookup,
        key: AbsoluteConfigKey,
        type: ConfigType
    ) throws -> LookupResult {
        do {
            return try lookup.value(forKey: key, type: type)
        } catch let failure as FrozenLookupError {
            // A cyclic or otherwise malformed graph and a wrong-typed value both surface as the
            // existing public ``Error/typeMismatch(key:expected:actual:)``: S3 already allows
            // that case for unusable input and no new public case is warranted. The metatype is
            // the real one the freeze recorded, not a reconstructed name or `Any.self`.
            let sourceType: Any.Type
            switch failure {
            case .typeMismatch(let type): sourceType = type
            case .malformedBranch(let type): sourceType = type
            }
            throw Error.typeMismatch(
                key: FrozenPropertyListLookup.encode(key),
                expected: type,
                actual: sourceType
            )
        }
    }

    public func watchValue<Return>(
        forKey key: AbsoluteConfigKey,
        type: ConfigType,
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Swift.Error>, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try await watchValueFromValue(forKey: key, type: type, updatesHandler: updatesHandler)
    }

    public func snapshot() -> any ConfigSnapshot {
        Snapshot(lookup: lookup)
    }

    public func watchSnapshot<Return>(
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }
}

extension XcodeConfigProvider {
    /// A point-in-time view over the same frozen tree and lookup the provider holds.
    ///
    /// No source-availability error exists here because a bundle with no build settings simply
    /// yields no values — which is the same observable outcome as an absent key, and inventing a
    /// distinct error for it would grow the public error surface without a source-derived need.
    struct Snapshot: ConfigSnapshot {
        let providerName: String = "XcodeConfigProvider"

        private let lookup: FrozenPropertyListLookup

        init(lookup: FrozenPropertyListLookup) {
            self.lookup = lookup
        }

        func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
            try XcodeConfigProvider.resolveThrough(lookup, key: key, type: type)
        }
    }
}
