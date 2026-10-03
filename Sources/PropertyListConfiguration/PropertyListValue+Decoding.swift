//
//  PropertyListValue+Decoding.swift
//  PropertyListConfiguration
//

import Configuration

extension PropertyListValue {
    /// Decodes this value as `type`.
    ///
    /// The conversions mirror `PropertyListSnapshot` in swift-configuration 1.2.1 where that
    /// implementation is sound, and are stricter where it is not:
    ///
    /// - Upstream reads integers with `NSNumber.intValue`, which wraps an unsigned value above
    ///   `Int.max` to a negative one. That is silent truncation, so this uses an exact check and
    ///   keeps a value that does not fit in `Int` unsigned rather than wrapping it. Where a
    ///   requested type genuinely cannot represent the value, the decode fails.
    /// - `Bool` converts to `1`/`0` and back, and `NaN != 0` is therefore `true`, matching
    ///   upstream's `getBoolIsh`.
    ///
    /// - Throws: ``DecodeError`` when this value cannot be read as `type`.
    package func decoded(as type: ConfigType) throws -> ConfigContent {
        switch type {
        case .string:
            guard case .string(let string) = self else { throw DecodeError.mismatch }
            return .string(string)

        case .bool:
            guard let number = self.number else { throw DecodeError.mismatch }
            return .bool(number.boolValue)

        case .int:
            guard let number = self.number else { throw DecodeError.mismatch }
            guard let int = number.exactlyRepresentableAsInt else { throw DecodeError.mismatch }
            return .int(int)

        case .double:
            guard let number = self.number,
                let exact = number.exactlyRepresentableAsDouble
            else { throw DecodeError.mismatch }
            return .double(exact)

        case .bytes:
            guard case .data(let data) = self else { throw DecodeError.mismatch }
            return .bytes([UInt8](data))

        case .byteChunkArray:
            guard case .array(let elements) = self else { throw DecodeError.mismatch }
            // Every element must be data; a mixed array is rejected whole rather than partially
            // decoded, so a caller never sees a silently shortened chunk list.
            return .byteChunkArray(try elements.map { element in
                guard case .data(let data) = element else { throw DecodeError.mismatch }
                return [UInt8](data)
            })

        case .stringArray:
            guard case .array(let elements) = self else { throw DecodeError.mismatch }
            return .stringArray(try elements.map { element in
                guard case .string(let string) = element else { throw DecodeError.mismatch }
                return string
            })

        case .intArray:
            guard case .array(let elements) = self else { throw DecodeError.mismatch }
            return .intArray(try elements.map { element in
                guard let number = element.number,
                    let int = number.exactlyRepresentableAsInt
                else { throw DecodeError.mismatch }
                return int
            })

        case .doubleArray:
            guard case .array(let elements) = self else { throw DecodeError.mismatch }
            return .doubleArray(try elements.map { element in
                guard let number = element.number,
                    let exact = number.exactlyRepresentableAsDouble
                else { throw DecodeError.mismatch }
                return exact
            })

        case .boolArray:
            guard case .array(let elements) = self else { throw DecodeError.mismatch }
            return .boolArray(try elements.map { element in
                guard let number = element.number else { throw DecodeError.mismatch }
                return number.boolValue
            })
        }
    }

    /// This value read as a plist number, or `nil` when it is not one.
    ///
    /// Booleans stay distinct from integers here because upstream converts them through
    /// different paths, and conflating them would turn `true` into `1` before any conversion ran.
    package var number: FrozenNumber? {
        switch self {
        case .bool(let bool): .bool(bool)
        case .int(let int): .int(int)
        case .uint(let uint): .uint(uint)
        case .double(let double): .double(double)
        default: nil
        }
    }
}

/// A plist number, keeping booleans, signed, unsigned and floating values distinct.
///
/// The distinction is load-bearing: an unsigned value above `Int.max` must not be read through a
/// signed conversion, and a `Bool` must not be read as `1` before any conversion runs.
package enum FrozenNumber: Sendable, Equatable {
    case bool(Bool)
    case int(Int)
    case uint(UInt64)
    case double(Double)

    /// The value as a `Double` only when the conversion is exact.
    ///
    /// Upstream `getDoubleIsh` uses `Double(exactly:)`, and so does this: an integer above
    /// 2^53 that is not a power of two cannot be represented as a `Double` without rounding,
    /// and a caller asking for that conversion must be told so rather than handed a rounded
    /// value that looks correct. Powers of two stay exact and therefore succeed.
    var exactlyRepresentableAsDouble: Double? {
        switch self {
        case .bool(let bool): bool ? 1 : 0
        case .int(let int): Double(exactly: int)
        case .uint(let uint): Double(exactly: uint)
        case .double(let double): double
        }
    }

    /// The value as a `Bool`, matching upstream `getBoolIsh`: any non-zero number is `true`, so
    /// `NaN` is `true` because `NaN != 0` evaluates to `true`.
    var boolValue: Bool {
        switch self {
        case .bool(let bool): bool
        case .int(let int): int != 0
        case .uint(let uint): uint != 0
        case .double(let double): double != 0
        }
    }

    /// The value as an `Int` only when it is exactly representable.
    ///
    /// Upstream uses `Int(exactly:)` for doubles and `NSNumber.intValue` for boxed integers. The
    /// latter is the lossy step: `NSNumber(value: UInt64.max).intValue` is `-1`. This refuses
    /// instead of wrapping, which is the only honest answer for a value `Int` cannot hold.
    var exactlyRepresentableAsInt: Int? {
        switch self {
        case .bool(let bool): bool ? 1 : 0
        case .int(let int): int
        case .uint(let uint): Int(exactly: uint)
        case .double(let double): Int(exactly: double)
        }
    }
}

extension PropertyListValue {
    /// A frozen value that cannot be read as the requested configuration type.
    ///
    /// Deliberately carries no value payload: a secret must never reach an error message, and the
    /// providers translate this into their own public errors carrying key and type only.
    package enum DecodeError: Error, Sendable, Equatable {
        case mismatch
    }
}