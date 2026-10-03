//
//  DecodeBoundaryTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing

/// Decoding boundaries, checked against the upstream `PropertyListSnapshot` semantics.
///
/// The point of these is the *rejection* cases: a provider that quietly truncates an
/// out-of-range integer or half-decodes a mixed array is worse than one that fails, because the
/// caller cannot tell a coerced value from a real one.
@Suite("Property List Decode Boundaries")
struct DecodeBoundaryTests {
    private func provider(_ values: [String: Any]) -> InfoPlistProvider {
        InfoPlistProvider(infoDictionary: values)
    }

    private func decode(_ values: [String: Any], _ key: [String], _ type: ConfigType) throws -> ConfigContent? {
        try provider(values).value(forKey: AbsoluteConfigKey(key), type: type).value?.content
    }

    @Test("All ten config types decode from native plist values")
    func decodesAllTenTypes() throws {
        let source: [String: Any] = [
            "s": "text",
            "i": 7,
            "d": 1.25,
            "b": true,
            "by": Data([0x01, 0x02]),
            "sa": ["a", "b"],
            "ia": [1, 2],
            "da": [1.5, 2.5],
            "ba": [true, false],
            "ca": [Data([0x01]), Data([0x02, 0x03])],
        ]

        #expect(try decode(source, ["s"], .string) == .string("text"))
        #expect(try decode(source, ["i"], .int) == .int(7))
        #expect(try decode(source, ["d"], .double) == .double(1.25))
        #expect(try decode(source, ["b"], .bool) == .bool(true))
        #expect(try decode(source, ["by"], .bytes) == .bytes([0x01, 0x02]))
        #expect(try decode(source, ["sa"], .stringArray) == .stringArray(["a", "b"]))
        #expect(try decode(source, ["ia"], .intArray) == .intArray([1, 2]))
        #expect(try decode(source, ["da"], .doubleArray) == .doubleArray([1.5, 2.5]))
        #expect(try decode(source, ["ba"], .boolArray) == .boolArray([true, false]))
        #expect(try decode(source, ["ca"], .byteChunkArray) == .byteChunkArray([[0x01], [0x02, 0x03]]))
    }

    @Test("An empty array is valid for every requested array type")
    func emptyArrayIsValidForEveryArrayType() throws {
        let source: [String: Any] = ["empty": [Any]()]

        #expect(try decode(source, ["empty"], .stringArray) == .stringArray([]))
        #expect(try decode(source, ["empty"], .intArray) == .intArray([]))
        #expect(try decode(source, ["empty"], .doubleArray) == .doubleArray([]))
        #expect(try decode(source, ["empty"], .boolArray) == .boolArray([]))
        #expect(try decode(source, ["empty"], .byteChunkArray) == .byteChunkArray([]))
    }

    @Test("A mixed array is rejected whole, not partially decoded")
    func mixedArrayIsRejectedWhole() throws {
        // Dropping the offending element would leave a shorter array that still looks valid.
        #expect(throws: (any Error).self) {
            try decode(["mixed": ["a", 2]], ["mixed"], .stringArray)
        }
        #expect(throws: (any Error).self) {
            try decode(["mixed": [1, "b"]], ["mixed"], .intArray)
        }
        #expect(throws: (any Error).self) {
            try decode(["mixed": [Data([1]), "b"]], ["mixed"], .byteChunkArray)
        }
    }

    @Test("Numeric conversions are lossless and reject what they cannot represent")
    func numericConversionsAreLossless() throws {
        #expect(try decode(["v": 3.0], ["v"], .int) == .int(3))
        // Fractional and out-of-range doubles are rejected rather than truncated, which is what
        // NSNumber.intValue would have done silently.
        #expect(throws: (any Error).self) { try decode(["v": 3.5], ["v"], .int) }
        #expect(throws: (any Error).self) { try decode(["v": Double.nan], ["v"], .int) }
        #expect(throws: (any Error).self) { try decode(["v": Double.infinity], ["v"], .int) }
        #expect(throws: (any Error).self) { try decode(["v": Double.greatestFiniteMagnitude], ["v"], .int) }
    }

    @Test("Booleans convert to 1 and 0, and any non-zero number is true")
    func booleanConversionsMatchUpstream() throws {
        #expect(try decode(["v": true], ["v"], .int) == .int(1))
        #expect(try decode(["v": false], ["v"], .int) == .int(0))
        #expect(try decode(["v": true], ["v"], .double) == .double(1))
        #expect(try decode(["v": false], ["v"], .double) == .double(0))
        #expect(try decode(["v": 5], ["v"], .bool) == .bool(true))
        #expect(try decode(["v": 0], ["v"], .bool) == .bool(false))
        // NaN != 0 evaluates to true upstream, so NaN is a true boolean here too.
        #expect(try decode(["v": Double.nan], ["v"], .bool) == .bool(true))
        #expect(try decode(["v": Double.infinity], ["v"], .bool) == .bool(true))
    }

    @Test("Large and negative integers survive intact")
    func largeIntegersSurvive() throws {
        #expect(try decode(["v": Int64.max], ["v"], .int) == .int(Int(Int64.max)))
        #expect(try decode(["v": Int64.min], ["v"], .int) == .int(Int(Int64.min)))
        #expect(try decode(["v": Int8.min], ["v"], .int) == .int(-128))
    }

    @Test("Bytes and byte chunks come from Data, never from a string encoding")
    func bytesComeFromData() throws {
        // There is no base64 or hex step anywhere: a plist stores bytes as Data, so a string
        // that merely looks like base64 must fail rather than being decoded.
        #expect(throws: (any Error).self) { try decode(["v": "AAEC"], ["v"], .bytes) }
    }

    @Test("A value of the wrong shape is a mismatch, not a silent nil")
    func wrongShapeIsMismatch() throws {
        #expect(throws: (any Error).self) { try decode(["v": "text"], ["v"], .int) }
        #expect(throws: (any Error).self) { try decode(["v": 1], ["v"], .stringArray) }
        #expect(throws: (any Error).self) { try decode(["v": "text"], ["v"], .bytes) }
        // An absent key, by contrast, really is absent.
        #expect(try decode([:], ["missing"], .string) == nil)
    }
}
