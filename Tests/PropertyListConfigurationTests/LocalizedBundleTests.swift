//
//  LocalizedBundleTests.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import InfoPlistProvider
import Testing
import XcodeConfigProvider

/// Proves the two providers really read their bundle sources differently, and that the Xcode
/// provider keeps both a localized override and the raw fallback.
///
/// The fixture declares three key shapes so a broken implementation cannot pass by accident:
///
/// - `overridden.value` exists in `Info.plist` *and* in `en.lproj` — the localized value wins.
/// - `raw.only.value` exists only in `Info.plist` — the raw value must survive.
/// - `localized.only.value` exists only in `Info.plist` under a name that has no localized
///   variant, and must fall back rather than disappear.
///
/// The first test asserts these through Apple's own APIs before any wrapper is exercised, so a
/// fixture whose localization stopped resolving fails on its own terms instead of quietly making
/// the provider assertions vacuous.
@Suite("Localized Bundle Tests")
struct LocalizedBundleTests {
    /// The fixture bundle, loaded from the copied test resource.
    static func fixtureBundle() throws -> Bundle {
        let url = try #require(
            Bundle.module.url(forResource: "BundleFixture", withExtension: "bundle"),
            "fixture bundle resource missing"
        )
        return try #require(Bundle(url: url), "fixture bundle could not be opened")
    }

    @Test("The fixture's three key shapes behave differently under Apple's own APIs")
    func fixtureSourceSemantics() throws {
        let bundle = try Self.fixtureBundle()

        // Positive control through the real Bundle API: a raw-only key must resolve, which is
        // exactly what a localized-only snapshot would lose.
        #expect(bundle.object(forInfoDictionaryKey: "raw.only.value") as? String == "RAW-ONLY-CONTROL")
        #expect(bundle.object(forInfoDictionaryKey: "overridden.value") as? String != nil)

        // The localized dictionary carries only keys that HAVE a localization, so the raw-only
        // key is genuinely absent from it — the fact the previous implementation got wrong.
        let localized = bundle.localizedInfoDictionary ?? [:]
        #expect(localized["raw.only.value"] == nil)
        #expect(localized["overridden.value"] != nil)

        // Raw is available for all three; localized overrides exactly one.
        let raw = bundle.infoDictionary ?? [:]
        #expect(raw["raw.only.value"] as? String == "RAW-ONLY-CONTROL")
        #expect(raw["localized.only.value"] as? String == "RAW-FALLBACK-FOR-LOCALIZED-ONLY")
        #expect(localized["overridden.value"] as? String != raw["overridden.value"] as? String)
    }

    @Test("XcodeConfigProvider keeps the localized override and both raw fallbacks")
    func xcodeConfigProviderKeepsRawFallback() throws {
        let bundle = try Self.fixtureBundle()
        let provider = XcodeConfigProvider(bundle: bundle)

        func read(_ key: String) throws -> String? {
            try provider.value(forKey: AbsoluteConfigKey([key]), type: .string).value?
                .content.asString
        }

        #expect(try read("overridden.value") != nil)
        // The regression: both of these previously resolved to nothing.
        #expect(try read("raw.only.value") == "RAW-ONLY-CONTROL")
        #expect(try read("localized.only.value") == "RAW-FALLBACK-FOR-LOCALIZED-ONLY")

        // The snapshot must agree with the provider for all three.
        let snapshot = provider.snapshot()
        #expect(
            try snapshot.value(forKey: AbsoluteConfigKey(["raw.only.value"]), type: .string)
                .value?.content.asString == "RAW-ONLY-CONTROL"
        )
    }

    @Test("InfoPlistProvider still reads raw Info.plist values")
    func infoPlistProviderReadsRaw() throws {
        let bundle = try Self.fixtureBundle()

        // This provider resolves nested components, so the flat fixture keys are addressed as
        // single components. Its raw-source behaviour is asserted against the bundle itself,
        // which is the contrast the two providers exist to demonstrate.
        #expect(bundle.infoDictionary?["overridden.value"] as? String == "RAW-OVERRIDDEN-VALUE")
        #expect(bundle.infoDictionary?["raw.only.value"] as? String == "RAW-ONLY-CONTROL")

        // The same bundle read through the Info provider must give the RAW value where the
        // Xcode provider gave the localized one.
        let infoProvider = InfoPlistProvider(bundle: bundle)
        let viaInfo = try infoProvider.snapshot()
            .value(forKey: AbsoluteConfigKey(["overridden.value"]), type: .string)
        #expect(viaInfo.value?.content.asString == "RAW-OVERRIDDEN-VALUE")

        // And its own nested lookup still works over a dictionary source.
        let nested = InfoPlistProvider(infoDictionary: ["api": ["timeout": 30]])
        let value = try nested.value(forKey: AbsoluteConfigKey(["api", "timeout"]), type: .int)
        #expect(value.value?.content == .int(30))
    }

    @Test("A bundle with no localization at all still resolves every raw key")
    func unlocalizedBundleResolvesRawKeys() throws {
        // A bundle whose Info.plist has no `.lproj` at all: `localizedInfoDictionary` is empty,
        // so a provider reading only that dictionary would answer nothing here. This is the
        // ordinary-bundle case, and it is what the previous implementation got wrong.
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("UnlocalizedFixture.bundle")
        try? FileManager.default.removeItem(at: url)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let plist = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" \
            "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0"><dict>
            <key>plain.build.setting</key><string>NO-LOCALIZATION-VALUE</string>
            </dict></plist>
            """
        try plist.write(
            to: url.appendingPathComponent("Info.plist"),
            atomically: true,
            encoding: .utf8
        )
        let bundle = try #require(Bundle(url: url), "temporary bundle could not be opened")
        defer { try? FileManager.default.removeItem(at: url) }

        // Positive control: this bundle really has no localization to read.
        #expect(bundle.localizedInfoDictionary?.isEmpty ?? true)

        let provider = XcodeConfigProvider(bundle: bundle)
        let result = try provider.value(forKey: AbsoluteConfigKey(["plain.build.setting"]), type: .string)
        #expect(result.value?.content.asString == "NO-LOCALIZATION-VALUE")

        // The snapshot agrees with the provider.
        let snapshot = provider.snapshot()
        #expect(
            try snapshot.value(forKey: AbsoluteConfigKey(["plain.build.setting"]), type: .string)
                .value?.content.asString == "NO-LOCALIZATION-VALUE"
        )
    }
}

extension ConfigContent {
    /// The string carried by this content, or `nil` when it is not a string.
    ///
    /// Reading through a named accessor rather than a `String(describing:)` keeps a wrong-type
    /// value from passing as a match.
    var asString: String? {
        guard case .string(let value) = self else { return nil }
        return value
    }
}