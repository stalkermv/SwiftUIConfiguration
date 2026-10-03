//
//  CompatibilityFixture.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
@testable import SwiftUIConfigurationTesting

/// Converts the shared `standardValues` payload into native Foundation inputs.
///
/// Both providers take plist-shaped data, but they read it differently: ``XcodeConfigProvider``
/// looks up one literal dot-joined key, while ``InfoPlistProvider`` walks nested dictionaries.
/// The table below is the exact mapping under test — no key is special-cased, and no `absent.*`
/// key is seeded, so the harness also proves absence.
enum CompatibilityFixture {
    /// The flat key and nested dictionary path for each standard value.
    ///
    /// Kept as data rather than derived from the key string so the two representations cannot
    /// drift: deriving both from one string would re-introduce the "reinterpret the description"
    /// mistake the upstream key decoder exists to prevent.
    enum Entry: CaseIterable {
        case string
        case otherString
        case int
        case otherInt
        case double
        case otherDouble
        case bool
        case otherBool
        case bytes
        case otherBytes
        case stringyArray
        case otherStringyArray
        case intyArray
        case otherIntyArray
        case doublyArray
        case otherDoublyArray
        case boolyArray
        case otherBoolyArray
        case byteChunkyArray
        case otherByteChunkyArray

        /// The key the upstream harness looks up.
        var flatKey: String {
            switch self {
            case .string: return "string"
            case .otherString: return "other.string"
            case .int: return "int"
            case .otherInt: return "other.int"
            case .double: return "double"
            case .otherDouble: return "other.double"
            case .bool: return "bool"
            case .otherBool: return "other.bool"
            case .bytes: return "bytes"
            case .otherBytes: return "other.bytes"
            case .stringyArray: return "stringy.array"
            case .otherStringyArray: return "other.stringy.array"
            case .intyArray: return "inty.array"
            case .otherIntyArray: return "other.inty.array"
            case .doublyArray: return "doubly.array"
            case .otherDoublyArray: return "other.doubly.array"
            case .boolyArray: return "booly.array"
            case .otherBoolyArray: return "other.booly.array"
            case .byteChunkyArray: return "byteChunky.array"
            case .otherByteChunkyArray: return "other.byteChunky.array"
            }
        }

        /// The nested path ``InfoPlistProvider`` walks.
        var nestedPath: [String] {
            switch self {
            case .string: return ["string"]
            case .otherString: return ["other", "string"]
            case .int: return ["int"]
            case .otherInt: return ["other", "int"]
            case .double: return ["double"]
            case .otherDouble: return ["other", "double"]
            case .bool: return ["bool"]
            case .otherBool: return ["other", "bool"]
            case .bytes: return ["bytes"]
            case .otherBytes: return ["other", "bytes"]
            case .stringyArray: return ["stringy", "array"]
            case .otherStringyArray: return ["other", "stringy", "array"]
            case .intyArray: return ["inty", "array"]
            case .otherIntyArray: return ["other", "inty", "array"]
            case .doublyArray: return ["doubly", "array"]
            case .otherDoublyArray: return ["other", "doubly", "array"]
            case .boolyArray: return ["booly", "array"]
            case .otherBoolyArray: return ["other", "booly", "array"]
            case .byteChunkyArray: return ["byteChunky", "array"]
            case .otherByteChunkyArray: return ["other", "byteChunky", "array"]
            }
        }

        /// The harness key this entry supplies.
        ///
        /// Built the same way `ProviderCompatibilityTest.standardValues` builds its own keys, so
        /// the dot-separated string is decoded into components identically on both sides.
        var absoluteKey: AbsoluteConfigKey {
            AbsoluteConfigKey(ConfigKey(flatKey))
        }
    }

    /// The Foundation value for `entry`, taken from the shared `standardValues` payload.
    ///
    /// Bytes become `Data` and byte chunks become `[Data]`, because that is how a plist stores
    /// them; no base64 or hex round-trip is involved anywhere.
    static func foundationValue(for entry: Entry) -> Any {
        // A missing entry must fail loudly rather than seed an empty string: a silent fallback
        // would make an array entry look like a scalar and surface as a confusing type mismatch
        // inside the harness rather than as the fixture bug it is.
        guard let value = standardValues[entry.absoluteKey] else {
            preconditionFailure("standardValues has no entry for \(entry.flatKey)")
        }
        let content = value.content
        switch content {
        case .bytes(let bytes):
            return Data(bytes)
        case .byteChunkArray(let chunks):
            return chunks.map { Data($0) }
        case .string(let string):
            return string
        case .int(let int):
            return int
        case .double(let double):
            return double
        case .bool(let bool):
            return bool
        case .stringArray(let values):
            return values
        case .intArray(let values):
            return values
        case .doubleArray(let values):
            return values
        case .boolArray(let values):
            return values
        }
    }

    /// Seeds nested dictionaries along `path`, merging shared prefixes.
    ///
    /// The merge is the point: `other.string` and `other.int` must end up in one `other`
    /// dictionary rather than one overwriting the other.
    static func nestedSource() -> [String: Any] {
        var root: [String: Any] = [:]
        for entry in Entry.allCases {
            insert(
                foundationValue(for: entry),
                at: entry.nestedPath,
                in: &root
            )
        }
        return root
    }

    /// Seeds one literal dot-joined key per entry.
    static func flatSource() -> [String: Any] {
        var flat: [String: Any] = [:]
        for entry in Entry.allCases {
            flat[entry.flatKey] = foundationValue(for: entry)
        }
        return flat
    }

    /// Inserts `value` at `path`, creating intermediate dictionaries as needed.
    ///
    /// The merge is the point of this helper: `other.string` and `other.int` must end up in one
    /// `other` dictionary rather than one replacing the other.
    private static func insert(_ value: Any, at path: [String], in root: inout [String: Any]) {
        guard let key = path.first else { return }
        if path.count == 1 {
            root[key] = value
            return
        }
        var child = root[key] as? [String: Any] ?? [:]
        insert(value, at: Array(path.dropFirst()), in: &child)
        root[key] = child
    }
}

private let standardValues = ProviderCompatibilityTest.standardValues
