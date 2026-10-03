//
//  FrozenPropertyList.swift
//  PropertyListConfiguration
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// A fully frozen property-list graph, built once at provider construction.
///
/// Freezing is what makes the providers safe to hand across concurrency: the graph is copied
/// into Swift value types at construction, so a later mutation of the source dictionary, array
/// or data cannot be observed by a provider or snapshot that was already built.
///
/// Construction does not fail. A cyclic graph freezes into `.unsupported`, and a malformed or
/// unsupported leaf freezes into ``PropertyListValue/unsupported(typeName:)``. Both surface as a
/// deterministic lookup failure rather than a recursion crash or a trap, and the *whole* offending
/// container is replaced so a partially-copied graph can never be observed.
package struct FrozenPropertyList: Sendable {
    /// The frozen top-level dictionary, empty when the source was not a dictionary.
    package let root: [String: PropertyListValue]

    /// Creates an empty graph, used when a provider has no source values at all.
    package init() {
        self.root = [:]
    }

    /// Freezes a `[String: Any]` graph.
    ///
    /// - Parameters:
    ///   - values: The source graph. Not retained.
    package init(values: [String: Any]) {
        // Bridged once, at the boundary. `[String: Any]` from a plist always bridges to a real
        // NSDictionary, so this cannot trap; nested values are reached through the same
        // accessors and never through a forced bridge.
        self.root = Self.freezeDictionary(values as NSDictionary, path: [])
    }

    /// Freezes a dictionary reachable through `NSDictionary`/`NSArray` accessors.
    package init(dictionary: NSDictionary) {
        self.root = Self.freezeDictionary(dictionary, path: [])
    }

    // MARK: - Freezing

    /// Freezes one dictionary level.
    ///
    /// `path` holds the dictionaries on the current branch. A dictionary that is already on the
    /// path is a cycle; a dictionary merely seen elsewhere is an alias, which is legal and is
    /// frozen independently. Distinguishing the two is why the whole *path* is threaded rather
    /// than a global set of visited objects.
    private static func freezeDictionary(
        _ dictionary: NSDictionary,
        path: [ObjectIdentifier]
    ) -> [String: PropertyListValue] {
        let identifier = ObjectIdentifier(dictionary)
        guard !path.contains(identifier) else { return [:] }

        var result: [String: PropertyListValue] = [:]
        let nested = path + [identifier]
        for case let key as String in dictionary.allKeys {
            guard let value = dictionary.object(forKey: key) else { continue }
            result[key] = freeze(value, path: nested, cyclicPath: nested)
        }
        return result
    }

    /// Freezes one value of any type.
    private static func freeze(
        _ value: Any,
        path: [ObjectIdentifier],
        cyclicPath: [ObjectIdentifier]
    ) -> PropertyListValue {
        switch value {
        case let string as String:
            return .string(string)

        case let data as Data:
            return .data(data)

        case let number as NSNumber:
            // A plist Boolean bridges to `__NSCFBoolean`, which is an `NSNumber` that must be
            // classified as a Bool *before* its numeric value is read, or `true` becomes `1`.
            return freezeNumber(number)

        case let dictionary as NSDictionary:
            if cyclicPath.contains(ObjectIdentifier(dictionary)) {
                return .unsupported(reason: .cyclicDictionary, sourceType: NSDictionary.self)
            }
            // A nested dictionary with even one non-String key is not addressable through the
            // provider's component lookup. Preserve the whole branch as unreadable instead of
            // dropping that key and exposing a partial dictionary that looks healthy.
            guard dictionary.allKeys.allSatisfy({ $0 is String }) else {
                return .unsupported(reason: .unsupportedType, sourceType: NSDictionary.self)
            }
            return .dictionary(freezeDictionary(dictionary, path: path))

        case let array as NSArray:
            if cyclicPath.contains(ObjectIdentifier(array)) {
                return .unsupported(reason: .cyclicArray, sourceType: NSArray.self)
            }
            return freezeArray(array, path: path)

        default:
            // Unsupported leaf: keep only its type name. The object is not retained, so an
            // arbitrary payload — including a secret — does not outlive this call.
            // The metatype of the source value, not its instance: holding a metatype keeps no
            // payload alive, so an unsupported — possibly secret-bearing — object is dropped.
            return .unsupported(reason: .unsupportedType, sourceType: Swift.type(of: value))
        }
    }

    /// Freezes one array, using the same path rule as dictionaries.
    private static func freezeArray(
        _ array: NSArray,
        path: [ObjectIdentifier]
    ) -> PropertyListValue {
        let identifier = ObjectIdentifier(array)
        guard !path.contains(identifier) else {
            return .unsupported(reason: .cyclicArray, sourceType: NSArray.self)
        }

        let nested = path + [identifier]
        // `NSArray` exposes its elements as `Any` through subscripting; `allObjects` only
        // exists on the mutable subclass, and a plist array is not guaranteed to be one.
        var elements: [PropertyListValue] = []
        elements.reserveCapacity(array.count)
        for index in 0..<array.count {
            elements.append(freeze(array.object(at: index), path: nested, cyclicPath: nested))
        }
        return .array(elements)
    }

    /// Classifies an `NSNumber` into a lossless frozen number.
    ///
    /// Identity against `kCFBooleanTrue`/`kCFBooleanFalse` comes first, because Foundation
    /// bridges a plist Boolean to `NSNumber` and a cast to `Bool`, `Int` or `Double` all
    /// succeed. Only after that is `CFNumberGetType` consulted, so a 1-byte integer is not read
    /// as a character.
    ///
    /// Unsigned integers are read through `uintValue` and kept unsigned. Upstream 1.2.1 uses
    /// `intValue` here, which wraps `UInt64.max` to `-1`; that is silent truncation, so this
    /// package refuses to reproduce it. A value above `Int.max` freezes as `.uint` and later
    /// fails a request for `Int` rather than wrapping.
    private static func freezeNumber(_ number: NSNumber) -> PropertyListValue {
        #if canImport(CoreFoundation)
        if CFGetTypeID(number) == CFBooleanGetTypeID() {
            return .bool(number.boolValue)
        }

        let cfNumber = number as CFNumber
        switch CFNumberGetType(cfNumber) {
        case .sInt8Type, .charType, .sInt16Type, .shortType, .sInt32Type, .intType, .sInt64Type,
            .longLongType, .nsIntegerType, .longType, .cfIndexType:
            return freezeSignedInteger(number)
        case .float32Type, .floatType, .float64Type, .doubleType, .cgFloatType:
            // A double-typed NSNumber is not proof of a floating source: storing an integer in
            // `[String: Any]` widens it, so `2^53` arrives here typed as a double. The boxed
            // `stringValue` still renders the exact integer, which is what separates a widened
            // integer from a genuinely fractional value, and keeps the exact Double conversion
            // applicable to the former.
            // Decided on the boxed *text*: it has no exponent notation, unlike `String(Double)`,
            // and a value stored as an integer keeps that text even when the bridge widened it
            // to a double. Anything with a decimal point or exponent is genuinely floating.
            if !number.stringValue.contains(".")
                && !number.stringValue.contains("e")
                && !number.stringValue.contains("E")
            {
                return freezeSignedInteger(number)
            }
            return .double(number.doubleValue)
        default:
            // A CFNumber type this package does not classify keeps its numeric reading rather
            // than being dropped, matching upstream's permissive fallback.
            return .double(number.doubleValue)
        }
        #else
        return .double(number.doubleValue)
        #endif
    }

    /// Freezes a signed integer, falling back to unsigned rather than wrapping.
    ///
    /// `intValue` is the lossy step this avoids: for a boxed value whose magnitude exceeds
    /// `Int.max` it returns a negative number. Reading through `stringValue` and parsing keeps
    /// every magnitude distinguishable and decides the sign from the text itself.
    private static func freezeSignedInteger(_ number: NSNumber) -> PropertyListValue {
        // Decide by the boxed magnitude, not by a round-trip through `Double`: that round trip
        // is itself lossy above 2^53, so it would reject perfectly good Int64 values.
        //
        // A plist integer is signed, so the signed reading is the honest one whenever it
        // round-trips. Only a value whose magnitude genuinely exceeds Int64.max falls through to
        // the unsigned reading, and only a value beyond that keeps a floating representation.
        // Compare against the boxed text, which has no exponent notation. Comparing the
        // *numeric* value would be wrong: `int64Value` wraps 2^63 to a negative number, so a
        // magnitude check would wrongly accept the wrong sign.
        let asInt64 = number.int64Value
        // The text must match AND the value must fit `Int`: `Int64.min` is representable on
        // every supported platform, but the unsigned magnitudes above `Int.max` are not, and
        // they are handled by the unsigned branch below.
        if String(asInt64) == number.stringValue,
            let asInt = Int(exactly: asInt64)
        {
            return .int(asInt)
        }

        let asUInt64 = number.uint64Value
        if String(asUInt64) == number.stringValue {
            return .uint(asUInt64)
        }

        // Beyond both: keep a floating reading rather than inventing an integer, so a later
        // request for Int or an exact Double still fails instead of returning a wrong value.
        return .double(number.doubleValue)
    }
}
