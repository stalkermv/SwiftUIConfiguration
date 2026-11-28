//
//  ConfigurationValueTests.swift
//  SwiftUIConfigurationTests
//
//  Created by Valeriy Malishevskyi on 28.11.2026.
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

@Suite("Configuration values", .timeLimit(.minutes(1)))
struct ConfigurationValueTests {
    private func first<Value: Sendable & Equatable>(
        _ key: ConfigurationKey<Value>, _ content: ConfigContent?, isSecret: Bool = false
    ) async -> Result<Value, any Error>? {
        await Emissions.first(key, in: content.map { ["k": ConfigValue($0, isSecret: isSecret)] } ?? [:])
    }

    @Test("Every built-in value reads with a default, and falls back to it when missing")
    func builtInValues() async {
        #expect(await first(ConfigurationKey("k", default: ""), .string("a"))?.value == "a")
        #expect(await first(ConfigurationKey("k", default: 0), .int(7))?.value == 7)
        #expect(await first(ConfigurationKey("k", default: 0.0), .double(1.5))?.value == 1.5)
        #expect(await first(ConfigurationKey("k", default: false), .bool(true))?.value == true)
        #expect(await first(ConfigurationKey<[UInt8]>("k", default: []), .bytes([1, 2]))?.value == [1, 2])
        #expect(await first(ConfigurationKey<[[UInt8]]>("k", default: []), .byteChunkArray([[1], [2]]))?.value == [[1], [2]])
        #expect(await first(ConfigurationKey<[String]>("k", default: []), .stringArray(["a"]))?.value == ["a"])
        #expect(await first(ConfigurationKey<[Int]>("k", default: []), .intArray([1, 2]))?.value == [1, 2])
        #expect(await first(ConfigurationKey<[Double]>("k", default: []), .doubleArray([0.5]))?.value == [0.5])
        #expect(await first(ConfigurationKey<[Bool]>("k", default: []), .boolArray([true]))?.value == [true])

        #expect(await first(ConfigurationKey("k", default: 30), nil)?.value == 30)
        #expect(await first(ConfigurationKey("k", default: 30), .string("wrong type"))?.value == 30)
    }

    @Test("Optional values read nil when missing")
    func optionalValues() async {
        let int: ConfigurationKey<Int?> = .init("k")
        let bytes: ConfigurationKey<[UInt8]?> = .init("k")
        let mode: ConfigurationKey<TestMode?> = .init("k")

        #expect(int.defaultValue == nil)
        #expect(await first(int, .int(3))?.value == 3)
        #expect(await first(int, nil)?.value == .some(nil))
        #expect(await first(bytes, nil)?.value == .some(nil))
        #expect(await first(mode, .string("staging"))?.value == .staging)
        #expect(await first(mode, nil)?.value == .some(nil))
    }

    @Test("Raw-value enums and ExpressibleByConfig types convert")
    func conversions() async {
        #expect(await first(ConfigurationKey("k", default: TestMode.development), .string("production"))?.value == .production)
        #expect(await first(ConfigurationKey("k", default: TestLevel.low), .int(3))?.value == .high)
        #expect(await first(ConfigurationKey("k", default: TestName(configString: "x")!), .string("name"))?.value?.configString == "name")
        #expect(await first(ConfigurationKey("k", default: TestCount(configInt: 0)!), .int(4))?.value?.configInt == 4)
    }

    @Test("URL, UUID, Date and Duration convert")
    func standardTypes() async throws {
        let url = try #require(URL(string: "https://default.example"))
        let uuid = UUID()
        #expect(await first(ConfigurationKey("k", default: url), .string("https://live.example"))?.value?.absoluteString == "https://live.example")
        #expect(await first(ConfigurationKey("k", default: uuid), .string("E621E1F8-C36C-495A-93FC-0C247A3E6E5F"))?.value?.uuidString == "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")
        #expect(await first(ConfigurationKey("k", default: Date.distantPast), .string("2026-01-02T03:04:05Z"))?.value == Date(timeIntervalSince1970: 1_767_323_045))
        #expect(await first(ConfigurationKey("k", default: Duration.seconds(1)), .int(30))?.value == .seconds(30))
        #expect(await first(ConfigurationKey<URL?>("k"), nil)?.value == .some(nil))
    }

    @Test("An unknown raw value is a failure that names the value")
    func conversionFailure() async throws {
        let error = try #require(await first(ConfigurationKey("k", default: TestMode.development), .string("qa"))?.error)
        #expect(error is ConfigurationConversionError)
        #expect(String(describing: error).contains("\"qa\""))
        #expect(await first(ConfigurationKey("k", default: TestCount(configInt: 0)!), .int(-1))?.error != nil)
    }

    @Test("A secret key's conversion failure does not reveal the raw value")
    func secretConversionFailure() async throws {
        let key = ConfigurationKey("k", default: TestMode.development, isSecret: true)
        let error = try #require(await first(key, .string("hunter2"), isSecret: true)?.error)
        #expect(error is SecretParseError)
        #expect(!String(describing: error).contains("hunter2"))
        #expect(!String(reflecting: error).contains("hunter2"))
        #expect(!error.localizedDescription.contains("hunter2"))
    }
}
