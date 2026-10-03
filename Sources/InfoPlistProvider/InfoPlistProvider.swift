//
//  InfoPlistProvider.swift
//  InfoPlistProvider
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Configuration
import PropertyListConfiguration

/// A configuration provider that reads values from an application's Info.plist file.
///
/// Use this provider to bridge Xcode build settings, xcconfig values, or custom Info.plist
/// entries into the configuration system. The provider works on all Apple platforms and
/// supports nested dictionaries using dot-separated keys: a `server` dictionary containing
/// `timeout` is read as `server.timeout`.
///
/// - Important: Values are frozen when the provider is created. Mutating the source dictionary
///   afterwards does not change what this provider returns. That is a deliberate correction: the
///   previous behaviour let an existing snapshot observe a later mutation, so two reads of an
///   unchanged key could disagree.
public struct InfoPlistProvider: ConfigProvider {
    /// Errors that can occur while reading Info.plist data.
    public enum Error: Swift.Error, Sendable {
        /// The requested bundle does not expose an info dictionary.
        case infoDictionaryUnavailable(bundleIdentifier: String?)
        /// The value for the specified key could not be converted to the requested type.
        ///
        /// `actual` is the *type* of the value found, never the value: a mismatching value may be
        /// the secret this provider was asked to protect, and an error is not a safe place for it.
        case typeMismatch(key: String, expected: ConfigType, actual: Any.Type)
    }

    public let providerName: String = "InfoPlistProvider"

    /// The shared frozen tree plus the secrecy decision.
    private let lookup: FrozenPropertyListLookup

    /// Whether the source bundle actually exposed an Info.plist.
    ///
    /// Recorded separately from an empty tree: an unavailable bundle and an empty Info.plist both
    /// yield no values, but only the former is an error, and that distinction has to survive
    /// into the snapshot as well.
    private let isSourceAvailable: Bool

    /// The bundle identifier reported in ``Error/infoDictionaryUnavailable(bundleIdentifier:)``.
    private let bundleIdentifier: String?

    /// Creates a provider backed by a specific bundle.
    ///
    /// - Parameters:
    ///   - bundle: The bundle whose Info.plist should be queried. Defaults to `.main`.
    ///   - secretsSpecifier: Decides which keys are secret. The specifier receives the dot-joined
    ///     provider key — so a reader prefix is included — and the decoded content, never a raw
    ///     plist object.
    public init(
        bundle: Bundle = .main,
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        // `infoDictionary` is read raw rather than localized: an Info.plist build setting must
        // not change meaning with the user's language.
        let dictionary = bundle.infoDictionary
        self.bundleIdentifier = bundle.bundleIdentifier
        self.isSourceAvailable = dictionary != nil
        let list = dictionary.map { FrozenPropertyList(values: $0) } ?? FrozenPropertyList()
        self.lookup = FrozenPropertyListLookup(list, secretsSpecifier: secretsSpecifier)
    }

    /// Creates a provider backed by a custom Info.plist dictionary.
    ///
    /// - Parameters:
    ///   - infoDictionary: A dictionary mirroring an Info.plist payload. Nested dictionaries are
    ///     read by component, exactly as they are from a bundle.
    ///   - secretsSpecifier: Decides which keys are secret.
    public init(
        infoDictionary: [String: Any],
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        self.bundleIdentifier = nil
        self.isSourceAvailable = true
        self.lookup = FrozenPropertyListLookup(
            FrozenPropertyList(values: infoDictionary),
            secretsSpecifier: secretsSpecifier
        )
    }

    /// Creates a provider treating `secretKeys` as secret.
    ///
    /// - Parameters:
    ///   - bundle: The bundle whose Info.plist should be queried. Defaults to `.main`.
    ///   - secretKeys: Keys to mark secret. Deliberately has no default, so this call cannot be
    ///     ambiguous with the specifier overload, and existing `secretKeys:` call sites keep
    ///     working unchanged.
    public init(bundle: Bundle = .main, secretKeys: Set<String>) {
        self.init(bundle: bundle, secretsSpecifier: .specific(secretKeys))
    }

    /// Creates a provider treating `secretKeys` as secret, over a dictionary.
    public init(infoDictionary: [String: Any], secretKeys: Set<String>) {
        self.init(infoDictionary: infoDictionary, secretsSpecifier: .specific(secretKeys))
    }

    public func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        try validateSource()
        return try Self.resolveThrough(lookup, key: key, type: type)
    }

    public func fetchValue(
        forKey key: AbsoluteConfigKey,
        type: ConfigType
    ) async throws -> LookupResult {
        try validateSource()
        return try Self.resolveThrough(lookup, key: key, type: type)
    }

    public func watchValue<Return>(
        forKey key: AbsoluteConfigKey,
        type: ConfigType,
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Swift.Error>, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try validateSource()
        return try await watchValueFromValue(forKey: key, type: type, updatesHandler: updatesHandler)
    }


    /// Resolves `key` through `lookup`, translating a shared failure into this provider's error.
    ///
    /// Used by both the provider and its snapshot so neither can report the shared error
    /// directly or diverge in how they report a real one.
    static func resolveThrough(
        _ lookup: FrozenPropertyListLookup,
        key: AbsoluteConfigKey,
        type: ConfigType
    ) throws -> LookupResult {
        do {
            return try lookup.value(forKey: key, type: type)
        } catch let failure as FrozenLookupError {
            throw Self.publicError(for: failure, key: key, type: type)
        }
    }

    /// The provider's own error for a shared lookup failure.
    ///
    /// A cyclic or otherwise malformed graph and a wrong-typed value both surface as the
    /// existing public ``Error/typeMismatch(key:expected:actual:)``; S3 already allows that case
    /// for unusable input, and no new public case is warranted. The metatype is the real one the
    /// freeze recorded, so an arbitrary custom source type survives without its instance being
    /// retained — and because it is a metatype, no value reaches the message.
    static func publicError(
        for failure: FrozenLookupError,
        key: AbsoluteConfigKey,
        type: ConfigType
    ) -> Error {
        let sourceType: Any.Type
        switch failure {
        case .typeMismatch(let type): sourceType = type
        case .malformedBranch(let type): sourceType = type
        }
        return .typeMismatch(
            key: FrozenPropertyListLookup.encode(key),
            expected: type,
            actual: sourceType
        )
    }



    public func snapshot() -> any ConfigSnapshot {
        Snapshot(lookup: lookup, isSourceAvailable: isSourceAvailable,
                 bundleIdentifier: bundleIdentifier)
    }

    public func watchSnapshot<Return>(
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }

    /// Reports the same unavailable-bundle error every lookup path uses.
    private func validateSource() throws {
        guard isSourceAvailable else {
            throw Error.infoDictionaryUnavailable(bundleIdentifier: bundleIdentifier)
        }
    }
}

extension InfoPlistProvider {
    /// A point-in-time view over the same frozen tree and the same lookup the provider holds.
    ///
    /// Sharing the lookup is deliberate: secrecy and decoding cannot drift between the provider
    /// and its snapshot, because there is only one implementation of each.
    struct Snapshot: ConfigSnapshot {
        let providerName: String = "InfoPlistProvider"

        private let lookup: FrozenPropertyListLookup
        private let isSourceAvailable: Bool
        private let bundleIdentifier: String?

        init(
            lookup: FrozenPropertyListLookup,
            isSourceAvailable: Bool,
            bundleIdentifier: String?
        ) {
            self.lookup = lookup
            self.isSourceAvailable = isSourceAvailable
            self.bundleIdentifier = bundleIdentifier
        }

        func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
            // Reported, not swallowed: a snapshot of an unavailable bundle must fail the same way
            // the provider does, or a caller could not tell the two apart.
            guard isSourceAvailable else {
                throw InfoPlistProvider.Error.infoDictionaryUnavailable(
                    bundleIdentifier: bundleIdentifier
                )
            }
            return try InfoPlistProvider.resolveThrough(lookup, key: key, type: type)
        }
    }
}
