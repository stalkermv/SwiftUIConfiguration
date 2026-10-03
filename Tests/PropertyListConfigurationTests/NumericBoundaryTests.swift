//
//  NumericBoundaryTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing

/// Numeric boundaries, with the signed/unsigned distinction preserved.
///
/// Upstream `PropertyListSnapshot` in swift-configuration 1.2.1 reads boxed integers through
/// `NSNumber.intValue`, which *wraps*: `NSNumber(value: UInt64.max).intValue` is `-1`. That is
/// silent truncation and it is reproduced here as a documented limitation, not as intended
/// behaviour. A value this package cannot represent in `Int` is kept unsigned, and a request for
/// `Int` fails rather than returning a wrong sign.
@Suite("Numeric Boundary Tests")
struct NumericBoundaryTests {
    private func read(_ value: Any, as type: ConfigType) throws -> ConfigContent? {
        try InfoPlistProvider(infoDictionary: ["v": value])
            .value(forKey: AbsoluteConfigKey(["v"]), type: type).value?.content
    }

    @Test("UInt64.max does not wrap to a negative Int")
    func unsignedMaximumDoesNotWrap() throws {
        let value = NSNumber(value: UInt64.max)

        // Reading it as Int must fail rather than return -1. This is the specific regression:
        // upstream's `intValue` returns -1 here.
        #expect(throws: (any Error).self) { try self.read(value, as: .int) }

        // As a Double it must also refuse: 2^64-1 is not exactly representable, and upstream
        // `getDoubleIsh` uses `Double(exactly:)` for this reason. Widening it here would hand
        // back a silently rounded value that looks correct.
        #expect(throws: (any Error).self) { try self.read(value, as: .double) }
    }

    @Test("A value just above Int.max is not wrapped")
    func justAboveSignedRange() throws {
        let value = NSNumber(value: UInt64(Int.max) + 1)

        #expect(throws: (any Error).self) { try self.read(value, as: .int) }
        // Int.max + 1 is 2^63, a power of two and therefore exactly representable as a Double,
        // so the widening succeeds while the narrowing refuses.
        #expect(try read(UInt64(Int.max) + 1, as: .double) == .double(9_223_372_036_854_775_808))
    }

    @Test("An exactly representable positive unsigned converts to Double")
    func exactUnsignedToDouble() throws {
        // 2^53 is the largest magnitude where every integer is exactly representable as a
        // Double, so this conversion must succeed.
        #expect(try read(NSNumber(value: UInt64(1) << 53), as: .double) == .double(9_007_199_254_740_992))
        #expect(try read(UInt64(1) << 53, as: .double) == .double(9_007_199_254_740_992))
    }

    @Test("Signed extremes survive intact")
    func signedExtremesSurvive() throws {
        #expect(try read(Int64.max, as: .int) == .int(Int(Int64.max)))
        #expect(try read(Int64.min, as: .int) == .int(Int(Int64.min)))
        #expect(try read(Int8.min, as: .int) == .int(-128))
        #expect(try read(Int8.max, as: .int) == .int(127))
    }

    @Test("Fractional, infinite and NaN doubles are refused for Int")
    func inexactDoublesRefusedForInt() throws {
        #expect(try read(3.0, as: .int) == .int(3))
        #expect(throws: (any Error).self) { try self.read(3.5, as: .int) }
        #expect(throws: (any Error).self) { try self.read(Double.nan, as: .int) }
        #expect(throws: (any Error).self) { try self.read(Double.infinity, as: .int) }
        #expect(throws: (any Error).self) { try self.read(-Double.infinity, as: .int) }
        #expect(throws: (any Error).self) { try self.read(Double.greatestFiniteMagnitude, as: .int) }
    }

    @Test("Boolean conversion matches upstream, including NaN")
    func booleanConversionMatchesUpstream() throws {
        #expect(try read(true, as: .int) == .int(1))
        #expect(try read(false, as: .int) == .int(0))
        #expect(try read(true, as: .double) == .double(1))
        #expect(try read(0, as: .bool) == .bool(false))
        #expect(try read(5, as: .bool) == .bool(true))
        // `NaN != 0` is true, so NaN is a true boolean here — matching upstream `getBoolIsh`.
        #expect(try read(Double.nan, as: .bool) == .bool(true))
    }

    @Test("Numeric boundaries hold through arrays as well as scalars")
    func numericBoundariesInArrays() throws {
        #expect(try read([Int64.min, 0, Int64.max], as: .intArray)
            == .intArray([Int(Int64.min), 0, Int(Int64.max)]))
        #expect(try read([true, false], as: .intArray) == .intArray([1, 0]))
        #expect(try read([true, false], as: .boolArray) == .boolArray([true, false]))
        #expect(try read([Double.nan, 1.5], as: .boolArray) == .boolArray([true, true]))
        // One out-of-range element rejects the whole array rather than wrapping just that entry.
        #expect(throws: (any Error).self) {
            try self.read([1, NSNumber(value: UInt64.max)], as: .intArray)
        }
    }
    @Test("Exact and inexact Double conversions are distinguished for signed and unsigned")
    func doubleConversionIsExactOrRefused() throws {
        // Powers of two are exactly representable as a Double, so they must succeed. The point
        // is not "everything above 2^53 is lossy" — it is that the *inexact* ones must fail.
        #expect(try read(UInt64(1) << 53, as: .double) == .double(9_007_199_254_740_992))
        #expect(try read(UInt64(1) << 63, as: .double) == .double(9_223_372_036_854_775_808))

        // 2^53 + 1 is the classic case: the same magnitude as 2^53, but not exactly
        // representable. Upstream's own double conversion refuses it, so this package must too.
        let justPastExact = UInt64(1) << 53 | 1
        // Signed and unsigned spellings of the same magnitude must agree on the outcome.
        #expect(throws: (any Error).self) { try self.read(Int64(justPastExact), as: .double) }
        #expect(throws: (any Error).self) { try self.read(UInt64(justPastExact), as: .double) }

        // Signed side, same rule: Int64.max is not exactly representable and must fail, while
        // Int64.min is -2^63 — a power of two — so it IS exact and must succeed. This is the
        // case that shows the rule is exactness, not magnitude.
        #expect(throws: (any Error).self) { try self.read(Int64.max, as: .double) }
        #expect(try read(Int64.min, as: .double) == .double(-9_223_372_036_854_775_808))

        // Exactly-representable signed values still convert.
        #expect(try read(Int(1) << 62, as: .double) == .double(4_611_686_018_427_387_904))
        #expect(try read(Int(42), as: .double) == .double(42))
    }

    @Test("Double arrays apply the same exactness rule per element")
    func doubleArrayExactnessPerElement() throws {
        #expect(try read([1, 2, 3], as: .doubleArray) == .doubleArray([1, 2, 3]))
        // One inexact element rejects the whole array rather than rounding just that entry.
        #expect(throws: (any Error).self) {
            try self.read([1.0, NSNumber(value: UInt64.max)], as: .doubleArray)
        }
        #expect(throws: (any Error).self) {
            try self.read([NSNumber(value: Int64.max), 1.0], as: .doubleArray)
        }
        // A power of two inside an array is fine.
        #expect(try read([NSNumber(value: UInt64(1) << 53)], as: .doubleArray)
            == .doubleArray([9_007_199_254_740_992]))
    }
}
