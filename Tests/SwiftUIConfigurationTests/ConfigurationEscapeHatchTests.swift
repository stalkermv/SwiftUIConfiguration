//
//  ConfigurationEscapeHatchTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Positive controls for the explicit escape hatches.
///
/// A value conforming to two automatic protocols has no single automatic answer, so the automatic
/// initializer is ambiguous for it and a developer must name the conversion. These tests prove
/// both named spellings work and stay observably different, which is what makes the ambiguity
/// controls in the private negative package meaningful: the escape hatch is not a formality.

@Suite("Configuration Escape Hatch Tests", .tags(.descriptor))
struct ConfigurationEscapeHatchTests {
    /// A string-backed type that is also `ExpressibleByConfigString`, converting differently for
    /// each: the protocol path always resolves to `.other`, while the raw path round-trips.
    enum DualString: String, ExpressibleByConfigString, Sendable, Equatable {
        case first = "first"
        case second = "second"
        case other = "raw-value"

        init?(configString: String) { self = .other }
        var description: String { rawValue }
    }

    /// An integer-backed type that is also `ExpressibleByConfigInt`, with the same divergence.
    enum DualInt: Int, ExpressibleByConfigInt, Sendable, Equatable {
        case low = 1
        case high = 3

        init?(configInt: Int) { self = .high }
        var configInt: Int { rawValue }
    }

    @Test("The designated binding initializer resolves a dual string conformer by label")
    func designatedBindingResolvesByLabel() async {
        let values = ["escape.dualString": ConfigValue(.string("second"), isSecret: false)]

        // `as:` selects the ExpressibleByConfigString path, which always resolves to `.other`.
        let viaExpressible = ConfigurationKey(
            ConfigKey("escape.dualString"),
            default: DualString.first,
            binding: .string(as: DualString.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(viaExpressible, in: values)
                .isEmitting(.other)
        )

        // `rawRepresentable:` selects the raw path, which round-trips to `.second`.
        let viaRaw = ConfigurationKey(
            ConfigKey("escape.dualString"),
            default: DualString.first,
            binding: .string(rawRepresentable: DualString.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(viaRaw, in: values).isEmitting(.second)
        )
    }

    @Test("The designated binding initializer resolves a dual integer conformer by label")
    func designatedBindingResolvesIntegerByLabel() async {
        let values = ["escape.dualInt": ConfigValue(.int(1), isSecret: false)]

        let viaExpressible = ConfigurationKey(
            ConfigKey("escape.dualInt"),
            default: DualInt.low,
            binding: .int(as: DualInt.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(viaExpressible, in: values)
                .isEmitting(.high)
        )

        let viaRaw = ConfigurationKey(
            ConfigKey("escape.dualInt"),
            default: DualInt.high,
            binding: .int(rawRepresentable: DualInt.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(viaRaw, in: values).isEmitting(.low)
        )
    }

    @Test("Optional forms of both escape hatches also resolve by label")
    func optionalEscapeHatches() async {
        let values = ["escape.dualStringOptional": ConfigValue(.string("first"), isSecret: false)]

        let viaExpressible: ConfigurationKey<DualString?> = ConfigurationKey(
            ConfigKey("escape.dualStringOptional"),
            default: nil,
            binding: .optionalString(as: DualString.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(viaExpressible, in: values)
                .isEmitting(.other)
        )

        let viaRaw: ConfigurationKey<DualString?> = ConfigurationKey(
            ConfigKey("escape.dualStringOptional"),
            default: nil,
            binding: .optionalString(rawRepresentable: DualString.self)
        )
        #expect(
            await ConfigurationDescriptorTests.firstEmission(viaRaw, in: values).isEmitting(.first)
        )
    }
}