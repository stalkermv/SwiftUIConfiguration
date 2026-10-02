//
//  XcodeConfigProvider.swift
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

/// A configuration provider that surfaces Xcode build settings exposed through
/// `Bundle.object(forInfoDictionaryKey:)`.
///
/// Use this provider to bridge `.xcconfig` values into your SwiftUI views without
/// manually synchronizing them with environment variables or JSON files.
public struct XcodeConfigProvider: ConfigProvider {

    /// Errors thrown by ``XcodeConfigProvider``.
    public enum Error: Swift.Error, Sendable {
        /// The value stored in the Info dictionary cannot be converted to the expected type.
        case typeMismatch(key: String, expected: ConfigType, actual: Any.Type)
    }

    public let providerName: String = "XcodeConfigProvider"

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

        func value(for key: String) -> Any? {
            switch self {
            case .bundle(let box):
                return box.bundle.object(forInfoDictionaryKey: key)
            case .dictionary(let box):
                return box.values[key]
            }
        }

        var infoDictionary: [String: Any] {
            switch self {
            case .bundle(let box):
                return box.bundle.infoDictionary ?? [:]
            case .dictionary(let box):
                return box.values
            }
        }
    }

    private let source: Source
    private let secretKeys: Set<String>

    /// Creates a provider that reads from the specified bundle's build settings.
    /// - Parameters:
    ///   - bundle: The bundle to interrogate. Defaults to `.main`.
    ///   - secretKeys: Keys that should be treated as secrets in diagnostic output.
    public init(bundle: Bundle = .main, secretKeys: Set<String> = []) {
        self.source = .bundle(.init(bundle: bundle))
        self.secretKeys = secretKeys
    }

    /// Creates a provider backed by a custom dictionary of build settings.
    ///
    /// This convenience initializer is handy for tests.
    /// - Parameters:
    ///   - values: Dictionary representing Info.plist entries.
    ///   - secretKeys: Keys that should be treated as secrets.
    public init(values: [String: Any], secretKeys: Set<String> = []) {
        self.source = .dictionary(.init(values: values))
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
        Snapshot(storage: Snapshot.Storage(values: source.infoDictionary), secretKeys: secretKeys)
    }

    public func watchSnapshot<Return>(
        updatesHandler: nonisolated(nonsending) (_ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>) async throws -> Return
    ) async throws -> Return where Return : ~Copyable {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }

    private func lookupValue(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        let encodedKey = XcodeConfigProvider.encodeKey(key)
        guard let object = source.value(for: encodedKey) else {
            return .init(encodedKey: encodedKey, value: nil)
        }
        let configValue = try XcodeConfigProvider.decode(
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

extension XcodeConfigProvider {
    struct Snapshot: ConfigSnapshot {
        final class Storage: @unchecked Sendable {
            let values: [String: Any]

            init(values: [String: Any]) {
                self.values = values
            }
        }

        let providerName: String = "XcodeConfigProvider"
        private let storage: Storage
        private let secretKeys: Set<String>

        init(storage: Storage, secretKeys: Set<String>) {
            self.storage = storage
            self.secretKeys = secretKeys
        }

        func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
            let encodedKey = XcodeConfigProvider.encodeKey(key)
            guard let object = storage.values[encodedKey] else {
                return .init(encodedKey: encodedKey, value: nil)
            }
            let configValue = try XcodeConfigProvider.decode(
                object,
                expectedType: type,
                isSecret: secretKeys.contains(encodedKey),
                encodedKey: encodedKey
            )
            return .init(encodedKey: encodedKey, value: configValue)
        }
    }
}

