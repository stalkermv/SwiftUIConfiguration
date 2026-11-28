//
//  ConfigurationParseTests.swift
//  SwiftUIConfigurationTests
//
//  Created by Valeriy Malishevskyi on 28.11.2026.
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

@Suite("Parsed values", .timeLimit(.minutes(1)))
struct ConfigurationParseTests {
    struct TooLong: Error {
        let input: String
    }

    static let shortName = ConfigurationKey<String>(
        "parse.name", default: "none",
        parse: { (raw: String) in
            guard raw.count <= 5 else { throw TooLong(input: raw) }
            return raw.uppercased()
        }
    )

    @Test("parse: reads any raw value type")
    func rawTypes() async {
        let delay = ConfigurationKey<Duration>("k", default: .seconds(2), parse: { (ms: Int) in .milliseconds(ms) })
        let ratio = ConfigurationKey<String>("k", default: "", parse: { (value: Double) in "\(Int(value * 100))%" })
        let hosts = ConfigurationKey<Set<String>>("k", default: [], parse: { (list: [String]) in Set(list) })

        #expect(await Emissions.first(Self.shortName, in: ["parse.name": .init(.string("abc"), isSecret: false)])?.value == "ABC")
        #expect(await Emissions.first(delay, in: ["k": .init(.int(750), isSecret: false)])?.value == .milliseconds(750))
        #expect(await Emissions.first(ratio, in: ["k": .init(.double(0.25), isSecret: false)])?.value == "25%")
        #expect(await Emissions.first(hosts, in: ["k": .init(.stringArray(["a", "b", "a"]), isSecret: false)])?.value == ["a", "b"])
        #expect(await Emissions.first(delay, in: [:])?.value == .seconds(2))
    }

    @Test("A Foundation parse strategy can be passed directly")
    func foundationParser() async throws {
        let date = ConfigurationKey<Date>("k", default: .distantPast, parse: Date.ISO8601FormatStyle.iso8601.parse)
        let optional = ConfigurationKey<Date?>("k", parse: Date.ISO8601FormatStyle.iso8601.parse)
        let expected = try Date.ISO8601FormatStyle.iso8601.parse("2026-01-02T03:04:05Z")

        #expect(await Emissions.first(date, in: ["k": .init(.string("2026-01-02T03:04:05Z"), isSecret: false)])?.value == expected)
        #expect(await Emissions.first(date, in: ["k": .init(.string("yesterday"), isSecret: false)])?.error != nil)
        #expect(optional.defaultValue == nil)
        #expect(await Emissions.first(optional, in: [:])?.value == .some(nil))
    }

    @Test("An unannotated closure can read a different raw type than intended")
    func unannotatedClosure() async {
        // `.milliseconds(_:)` accepts integers and doubles; Swift picks `Double`, so an integer
        // value does not match and the default is used.
        let unannotated = ConfigurationKey<Duration>("k", default: .seconds(1), parse: { .milliseconds($0) })
        #expect(await Emissions.first(unannotated, in: ["k": .init(.int(750), isSecret: false)])?.value == .seconds(1))
    }

    @Test("A parse failure keeps the parser's error, or a masked one for a secret key")
    func failures() async throws {
        let error = try #require(
            await Emissions.first(Self.shortName, in: ["parse.name": .init(.string("much-too-long"), isSecret: false)])?.error
        )
        #expect((error as? TooLong)?.input == "much-too-long")

        let secret = ConfigurationKey<String>("k", default: "", isSecret: true, parse: { (raw: String) in throw TooLong(input: raw) })
        let masked = try #require(await Emissions.first(secret, in: ["k": .init(.string("s3cr3t"), isSecret: true)])?.error)
        #expect(masked is SecretParseError)
        #expect(!String(reflecting: masked).contains("s3cr3t"))
    }

    @Test("The watch survives a failure and recovers on the next valid value")
    func recovery() async throws {
        let key = AbsoluteConfigKey(stringLiteral: "parse.name")
        let provider = MutableInMemoryProvider(initialValues: [key: .init(.string("much-too-long"), isSecret: false)])
        let emissions = Emissions(Self.shortName, reader: ConfigReader(provider: provider))

        #expect(await emissions.next()?.error != nil)
        provider.setValue(.init(.string("ok"), isSecret: false), forKey: key)
        #expect(await emissions.next()?.value == "OK")
    }

    @Test("A parser that throws CancellationError ends the watch without a failure")
    func cancellationEndsWatch() async {
        let key = ConfigurationKey<String>("k", default: "", parse: { (_: String) -> String in throw CancellationError() })
        let emissions = Emissions(key, reader: makeReader(["k": .init(.string("stop"), isSecret: false)]))

        #expect(await emissions.next() == nil)
        await #expect(throws: CancellationError.self) { try await emissions.task.value }
    }

    @Test("parse: picks one conversion for a type that has two")
    func dualConformer() async {
        enum Dual: String, ExpressibleByConfigString, Sendable {
            case first, second, other
            init?(configString: String) { self = .other }
            var description: String { rawValue }
        }
        let viaRaw = ConfigurationKey<Dual>("k", default: .first, parse: { (raw: String) in Dual(rawValue: raw) ?? .first })
        let viaString = ConfigurationKey<Dual>("k", default: .first, parse: { (raw: String) in Dual(configString: raw) ?? .first })
        let values: [String: ConfigValue] = ["k": .init(.string("second"), isSecret: false)]

        #expect(await Emissions.first(viaRaw, in: values)?.value == .second)
        #expect(await Emissions.first(viaString, in: values)?.value == .other)
    }
}
