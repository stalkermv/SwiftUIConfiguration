//
//  ConfigurationStandardTypeTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Coverage for the standard types Apple's own conformances already cover.
///
/// These need no entry in the library: `URL`, `UUID`, `Date` and `Duration` are already
/// `ExpressibleByConfigString` or `ExpressibleByConfigInt`, so the automatic families resolve them.
/// The assertions pin Apple's own conversion semantics, which the library must not restate.
@Suite("Configuration Standard Type Tests", .tags(.descriptor))
struct ConfigurationStandardTypeTests {
    @Test("URL converts from a root string and keeps its declared default")
    func urlRootString() async {
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.endpoint,
                in: ["standard.endpoint": .init(.string("https://live.example.com/path"), isSecret: false)]
            ).isEmitting(URL(string: "https://live.example.com/path")!)
        )

        // An absent key falls back to the declared default rather than nil: this key is
        // default-backed, so the default is the value.
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.endpoint,
                in: [:]
            ).isEmitting(URL(string: "https://declared.example.com")!)
        )
    }

    @Test("An optional URL reports absence as nil")
    func optionalURLAbsence() async {
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.optionalEndpoint,
                in: [:]
            ).isEmitting(nil)
        )
    }

    @Test("UUID converts from its string form")
    func uuidString() async {
        let identifier = "E621E1F8-C36C-495A-93FC-0C247A3E6E5F"
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.identifier,
                in: ["standard.identifier": .init(.string(identifier), isSecret: false)]
            ).isEmitting(UUID(uuidString: identifier)!)
        )
    }

    @Test("Date converts from ISO8601")
    func dateISO8601() async {
        let iso = "2026-10-03T12:00:00Z"
        let expected = try? Date.ISO8601FormatStyle.iso8601.parse(iso)
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.date,
                in: ["standard.date": .init(.string(iso), isSecret: false)]
            ).isEmitting(expected ?? Date(timeIntervalSince1970: 0))
        )
    }

    @Test("Duration converts from integer seconds")
    func durationSeconds() async {
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.timeout,
                in: ["standard.timeout": .init(.int(45), isSecret: false)]
            ).isEmitting(.seconds(45))
        )
    }

    @Test("An optional Duration reports absence as nil")
    func optionalDurationAbsence() async {
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.optionalTimeout,
                in: [:]
            ).isEmitting(nil)
        )
    }

    @Test("A URL array converts elementwise and accepts an empty array")
    func urlArray() async {
        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.endpointMirrors,
                in: [
                    "standard.endpointMirrors": .init(
                        .stringArray(["https://a.example.com", "https://b.example.com"]),
                        isSecret: false
                    )
                ]
            ).isEmitting([
                URL(string: "https://a.example.com")!,
                URL(string: "https://b.example.com")!,
            ])
        )

        #expect(
            await ConfigurationDescriptorTests.firstEmission(
                StandardTypeKeys.endpointMirrors,
                in: ["standard.endpointMirrors": .init(.stringArray([]), isSecret: false)]
            ).isEmitting([URL]())
        )
    }
}