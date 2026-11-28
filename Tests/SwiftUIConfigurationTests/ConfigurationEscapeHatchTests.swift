//
//  ConfigurationEscapeHatchTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// A type conforming to two automatic conversions has no single automatic answer, so the
/// automatic initializer is ambiguous for it. `parse:` names the conversion explicitly; these
/// tests prove both choices work and stay observably different.
@Suite("Configuration Escape Hatch Tests", .tags(.descriptor))
struct ConfigurationEscapeHatchTests {
    /// String-backed and `ExpressibleByConfigString`: the protocol path always resolves to
    /// `.other`, the raw path round-trips.
    enum DualString: String, ExpressibleByConfigString, Sendable, Equatable {
        case first = "first"
        case second = "second"
        case other = "raw-value"

        init?(configString: String) { self = .other }
        var description: String { rawValue }
    }

    /// Integer-backed and `ExpressibleByConfigInt`, with the same divergence.
    enum DualInt: Int, ExpressibleByConfigInt, Sendable, Equatable {
        case low = 1
        case high = 3

        init?(configInt: Int) { self = .high }
        var configInt: Int { rawValue }
    }

    struct UnknownValue: Error {}

    @Test("parse: resolves a dual string conformer either way")
    func dualString() async {
        let values = ["escape.dualString": ConfigValue(.string("second"), isSecret: false)]

        let viaExpressible = ConfigurationKey(
            "escape.dualString",
            default: DualString.first,
            parse: { (raw: String) in
                guard let value = DualString(configString: raw) else { throw UnknownValue() }
                return value
            }
        )
        #expect(await ParseEmissions.first(viaExpressible, in: values).isSuccess(.other))

        let viaRaw = ConfigurationKey(
            "escape.dualString",
            default: DualString.first,
            parse: { (raw: String) in
                guard let value = DualString(rawValue: raw) else { throw UnknownValue() }
                return value
            }
        )
        #expect(await ParseEmissions.first(viaRaw, in: values).isSuccess(.second))
    }

    @Test("parse: resolves a dual integer conformer either way")
    func dualInt() async {
        let values = ["escape.dualInt": ConfigValue(.int(1), isSecret: false)]

        let viaExpressible = ConfigurationKey(
            "escape.dualInt",
            default: DualInt.low,
            parse: { (raw: Int) in
                guard let value = DualInt(configInt: raw) else { throw UnknownValue() }
                return value
            }
        )
        #expect(await ParseEmissions.first(viaExpressible, in: values).isSuccess(.high))

        let viaRaw = ConfigurationKey(
            "escape.dualInt",
            default: DualInt.high,
            parse: { (raw: Int) in
                guard let value = DualInt(rawValue: raw) else { throw UnknownValue() }
                return value
            }
        )
        #expect(await ParseEmissions.first(viaRaw, in: values).isSuccess(.low))
    }

    @Test("The optional parse: form resolves a dual conformer and reports absence as nil")
    func optionalDual() async {
        let key: ConfigurationKey<DualString?> = .init(
            "escape.dualStringOptional",
            parse: { (raw: String) in
                guard let value = DualString(rawValue: raw) else { throw UnknownValue() }
                return value
            }
        )

        let present = ["escape.dualStringOptional": ConfigValue(.string("first"), isSecret: false)]
        #expect(await ParseEmissions.first(key, in: present).isSuccess(.first))
        #expect(await ParseEmissions.first(key, in: [:]).isSuccess(nil))
    }
}
