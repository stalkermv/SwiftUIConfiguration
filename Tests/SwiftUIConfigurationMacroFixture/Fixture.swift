//
//  Fixture.swift
//  SwiftUIConfigurationMacroFixture
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    public var fixtureString: ConfigurationKey<String> = .init("fixture.string", default: "hello")

    @ConfigurationEntry
    public var fixtureInt: ConfigurationKey<Int> = .init("fixture.int", default: 42)

    @ConfigurationEntry
    public var fixtureOptionalDouble: ConfigurationKey<Double?> = .init(
        "fixture.optionalDouble"
    )

    @ConfigurationEntry
    public var fixtureSecretToken: ConfigurationKey<String> = .init(
        "fixture.secretToken",
        default: "secret",
        isSecret: true
    )

    @ConfigurationEntry
    public var fixtureTags: ConfigurationKey<[String]> = .init("fixture.tags", default: ["a", "b"])

    @ConfigurationEntry
    public var fixtureQualifiedBool: ConfigurationKey<Swift.Bool> = .init(
        "fixture.qualifiedBool",
        default: true
    )

    @ConfigurationEntry
    public var fixtureURL: ConfigurationKey<URL> = .init(
        "fixture.url",
        default: URL(string: "https://example.com")!
    )

    @ConfigurationEntry
    public var fixtureOptionalURL: ConfigurationKey<URL?> = .init(
        "fixture.optionalURL"
    )
}

/// A public alias for a descriptor value type, proving the macro does not inspect `Value`.
public typealias FixtureEndpointAlias = URL

extension ConfigurationValues {
    @ConfigurationEntry
    public var fixtureAliasedURL: ConfigurationKey<FixtureEndpointAlias> = .init(
        "fixture.aliasedURL",
        default: URL(string: "https://alias.example.com")!
    )
}

/// An enum default written as a leading-dot shorthand, which only type-checks because the
/// property's declared type supplies the context.
public enum FixtureDisplayMode: String, ConfigurationValue {
    case compact
    case expanded
}

extension ConfigurationValues {
    @ConfigurationEntry
    public var fixtureMode: ConfigurationKey<FixtureDisplayMode> = .init(
        "fixture.mode",
        default: .compact
    )
}

/// A cross-module consumer that reads each declared entry through the public property wrapper.
@MainActor
public struct FixtureConsumer {
    @Configuration(\.fixtureString) public var stringValue
    @Configuration(\.fixtureInt) public var intValue
    @Configuration(\.fixtureOptionalDouble) public var optionalDoubleValue
    @Configuration(\.fixtureSecretToken) public var secretTokenValue
    @Configuration(\.fixtureTags) public var tagsValue
    @Configuration(\.fixtureQualifiedBool) public var qualifiedBoolValue
    @Configuration(\.fixtureURL) public var urlValue
    @Configuration(\.fixtureOptionalURL) public var optionalURLValue
    @Configuration(\.fixtureAliasedURL) public var aliasedURLValue
    @Configuration(\.fixtureMode) public var modeValue

    public init() {}
}
