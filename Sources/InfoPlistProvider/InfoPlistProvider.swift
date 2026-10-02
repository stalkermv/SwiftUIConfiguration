//
//  InfoPlistProvider.swift
//  SwiftUIConfiguration
//
//  Created by Valeriy Malishevskyi on 15.12.2025.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Configuration

/// A configuration provider that reads values from an application's Info.plist file.
///
/// Use this provider to bridge Xcode build settings, xcconfig values, or custom Info.plist
/// entries into the configuration system. The provider works on all Apple platforms and
/// supports nested dictionaries using dot-separated keys.
public struct InfoPlistProvider: ConfigProvider {

    /// Errors that can occur while reading Info.plist data.
    public enum Error: Swift.Error, Sendable {
        /// The requested bundle does not expose an info dictionary.
        case infoDictionaryUnavailable(bundleIdentifier: String?)
        /// The value for the specified key could not be converted to the requested type.
        case typeMismatch(key: String, expected: ConfigType, actual: Any.Type)
    }

    public let providerName: String = "InfoPlistProvider"

    private enum Source {
        final class BundleBox: @unchecked Sendable {
            let bundle: Bundle

            init(bundle: Bundle) {
                self.bundle = bundle
            }
        }

        final class DictionaryBox: @unchecked Sendable {
            let values: [String: Any]

            init(values: [String: Any]) {
                self.values = values
            }
        }

        case bundle(BundleBox)
        case dictionary(DictionaryBox)

        var infoDictionary: [String: Any]? {
            switch self {
            case .bundle(let box):
                return box.bundle.infoDictionary
            case .dictionary(let box):
                return box.values
            }
        }

        var bundleIdentifier: String? {
            switch self {
            case .bundle(let box):
                return box.bundle.bundleIdentifier
            case .dictionary:
                return nil
            }
        }
    }

    private let source: Source
    private let secretKeys: Set<String>

    /// Creates a provider backed by a specific bundle.
    /// - Parameters:
    ///   - bundle: The bundle whose Info.plist should be queried. Defaults to `.main`.
    ///   - secretKeys: Keys that should be marked as secrets to avoid logging raw values.
    public init(bundle: Bundle = .main, secretKeys: Set<String> = []) {
        self.source = .bundle(.init(bundle: bundle))
        self.secretKeys = secretKeys
    }

    /// Creates a provider backed by a custom Info.plist dictionary.
    /// - Parameters:
    ///   - infoDictionary: Dictionary that mirrors an Info.plist payload. Useful for tests.
    ///   - secretKeys: Keys that should be marked as secrets to avoid logging raw values.
    public init(infoDictionary: [String: Any], secretKeys: Set<String> = []) {
        self.source = .dictionary(.init(values: infoDictionary))
        self.secretKeys = secretKeys
    }

    public func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        try lookupValue(forKey: key, type: type)
    }

    public func fetchValue(forKey key: AbsoluteConfigKey, type: ConfigType) async throws -> LookupResult {
        try lookupValue(forKey: key, type: type)
    }

    public func watchValue<Return>(
        forKey key: AbsoluteConfigKey,
        type: ConfigType,
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Swift.Error>, Never>
        ) async throws -> Return
    ) async throws -> Return where Return : ~Copyable {
        try await watchValueFromValue(forKey: key, type: type, updatesHandler: updatesHandler)
    }

    public func snapshot() -> any ConfigSnapshot {
        Snapshot(
            bundleIdentifier: source.bundleIdentifier,
            storage: Snapshot.Storage(values: source.infoDictionary ?? [:]),
            secretKeys: secretKeys
        )
    }

    public func watchSnapshot<Return>(
        updatesHandler: nonisolated(nonsending) (_ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>) async throws -> Return
    ) async throws -> Return where Return : ~Copyable {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }

    private func lookupValue(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        let encodedKey = InfoPlistProvider.encodeKey(key)
        guard let values = source.infoDictionary else {
            throw Error.infoDictionaryUnavailable(bundleIdentifier: source.bundleIdentifier)
        }
        let object = InfoPlistProvider.object(in: values, components: ArraySlice(key.components))
        guard let object else {
            return .init(encodedKey: encodedKey, value: nil)
        }
        let configValue = try InfoPlistProvider.decode(
            object,
            expectedType: type,
            isSecret: secretKeys.contains(encodedKey),
            encodedKey: encodedKey
        )
        return .init(encodedKey: encodedKey, value: configValue)
    }

    private static func encodeKey(_ key: AbsoluteConfigKey) -> String {
        key.components.joined(separator: ".")
    }

    private static func object(in container: Any, components: ArraySlice<String>) -> Any? {
        guard let component = components.first else {
            return container
        }
        guard let dictionary = container as? [String: Any] else {
            return nil
        }
        guard let next = dictionary[component] else {
            return nil
        }
        return object(in: next, components: components.dropFirst())
    }

    private static func decode(
        _ object: Any,
        expectedType: ConfigType,
        isSecret: Bool,
        encodedKey: String
    ) throws -> ConfigValue {
        let content: ConfigContent
        switch expectedType {
        case .string:
            guard let value = object as? String else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .string(value)
        case .int:
            guard let number = object as? NSNumber else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .int(number.intValue)
        case .double:
            guard let number = object as? NSNumber else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .double(number.doubleValue)
        case .bool:
            guard let number = object as? NSNumber else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .bool(number.boolValue)
        case .bytes, .byteChunkArray:
            try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
        case .stringArray:
            guard let array = object as? [String] else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .stringArray(array)
        case .intArray:
            guard let array = object as? [NSNumber] else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .intArray(array.map(\.intValue))
        case .doubleArray:
            guard let array = object as? [NSNumber] else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .doubleArray(array.map(\.doubleValue))
        case .boolArray:
            guard let array = object as? [NSNumber] else {
                try throwMismatch(encodedKey: encodedKey, expected: expectedType, actual: object)
            }
            content = .boolArray(array.map(\.boolValue))
        }
        return ConfigValue(content, isSecret: isSecret)
    }

    private static func throwMismatch(
        encodedKey: String,
        expected: ConfigType,
        actual: Any
    ) throws -> Never {
        throw Error.typeMismatch(key: encodedKey, expected: expected, actual: Swift.type(of: actual))
    }
}

extension InfoPlistProvider {
    struct Snapshot: ConfigSnapshot {
        final class Storage: @unchecked Sendable {
            let values: [String: Any]

            init(values: [String: Any]) {
                self.values = values
            }
        }

        let providerName: String = "InfoPlistProvider"
        private let storage: Storage
        private let secretKeys: Set<String>

        init(bundleIdentifier: String?, storage: Storage, secretKeys: Set<String>) {
            self.storage = storage
            self.secretKeys = secretKeys
        }

        func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
            let encodedKey = InfoPlistProvider.encodeKey(key)
            guard let object = InfoPlistProvider.object(in: storage.values, components: ArraySlice(key.components)) else {
                return .init(encodedKey: encodedKey, value: nil)
            }
            let configValue = try InfoPlistProvider.decode(
                object,
                expectedType: type,
                isSecret: secretKeys.contains(encodedKey),
                encodedKey: encodedKey
            )
            return .init(encodedKey: encodedKey, value: configValue)
        }
    }
}

