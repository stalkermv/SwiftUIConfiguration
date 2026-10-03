//
//  PropertyListValue.swift
//  PropertyListConfiguration
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// A frozen property-list value.
///
/// This is the only storage the providers keep. Everything is a Swift value type, so a
/// `PropertyListValue` is `Sendable` with no unchecked escape hatch, and a provider built from
/// one cannot be affected by later mutation of whatever produced it.
///
/// A value that is not a supported plist type is preserved as ``unsupported(reason:)`` holding
/// only the *type name*. The original object is deliberately dropped: keeping it would retain an
/// arbitrary object graph — and for a secret value, the secret itself — for the lifetime of the
/// provider.
package enum PropertyListValue: Sendable, Equatable {
    /// Equality compares the frozen content, treating two unreadable values as equal only when
    /// their reason *and* their source metatype match. A metatype is compared with `ObjectIdentifier`
    /// so no `Equatable` conformance is required of it.
    public static func == (lhs: PropertyListValue, rhs: PropertyListValue) -> Bool {
        switch (lhs, rhs) {
        case (.string(let l), .string(let r)): l == r
        case (.bool(let l), .bool(let r)): l == r
        case (.int(let l), .int(let r)): l == r
        case (.uint(let l), .uint(let r)): l == r
        case (.double(let l), .double(let r)): l == r
        case (.data(let l), .data(let r)): l == r
        case (.array(let l), .array(let r)): l == r
        case (.dictionary(let l), .dictionary(let r)): l == r
        case let (.unsupported(lr, lt), .unsupported(rr, rt)):
            lr == rr && ObjectIdentifier(lt) == ObjectIdentifier(rt)
        default: false
        }
    }
    case string(String)
    case bool(Bool)
    case int(Int)
    /// An unsigned integer above `Int.max`, kept unsigned rather than wrapped.
    case uint(UInt64)
    case double(Double)
    case data(Data)
    case array([PropertyListValue])
    case dictionary([String: PropertyListValue])

    /// A value that cannot be read as configuration data.
    ///
    /// `sourceType` is the metatype of the value the freeze encountered. Holding a metatype
    /// retains no instance and no object graph — it is a compile-time fact about the source — so
    /// this case cannot keep a payload alive, and it carries the *actual* type rather than a name
    /// reconstructed by guessing.
    case unsupported(reason: UnsupportedReason, sourceType: Any.Type)

    /// Why a value could not be frozen.
    ///
    /// `Equatable` is not derived: the payload is a metatype, and identity of the *reason* is
    /// what a test compares, not identity of the type.
    package enum UnsupportedReason: Sendable, CustomStringConvertible {
        /// The Foundation type is not one this package can decode.
        case unsupportedType
        /// A dictionary on this path was already being frozen: the graph is cyclic.
        case cyclicDictionary
        /// An array on this path was already being frozen: the graph is cyclic.
        case cyclicArray

        package var description: String {
            switch self {
            case .unsupportedType: "unsupportedType"
            case .cyclicDictionary: "cyclicDictionary"
            case .cyclicArray: "cyclicArray"
            }
        }
    }
}

extension PropertyListValue {
    /// The type name reported when this value cannot be decoded.
    /// The actual metatype of the frozen source value.
    ///
    /// A metatype is not an instance: storing one retains nothing and keeps no object graph
    /// alive, so this can describe an arbitrary source type — including a custom class — without
    /// holding any of it.
    var sourceType: Any.Type {
        switch self {
        case .string: String.self
        case .bool: Bool.self
        case .int, .uint, .double: NSNumber.self
        case .data: Data.self
        case .array: NSArray.self
        case .dictionary: NSDictionary.self
        case .unsupported(_, let type): type
        }
    }

    /// Whether this value is one this package refuses to decode.
    ///
    /// A lookup that reaches one of these must fail rather than report the key as absent:
    /// "the graph is malformed" and "there is no such key" are different answers, and collapsing
    /// them would hide a broken configuration behind an apparently empty one.
    var isUnreadable: Bool {
        if case .unsupported = self { return true }
        return false
    }
}