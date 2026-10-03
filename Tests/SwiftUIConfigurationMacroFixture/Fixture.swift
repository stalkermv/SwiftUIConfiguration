//
//  Fixture.swift
//  SwiftUIConfigurationMacroFixture
//

import Foundation
import SwiftUIConfiguration

// A cross-module fixture for the public `@ConfigurationEntry` macro and the public
// `@Configuration` wrapper. It exists to prove both compile and behave as declared from a
// module that sees only the package's public API.

extension ConfigurationValues {
    @ConfigurationEntry
    public var fixtureString: ConfigurationKey<String> = .init("fixture.string", default: "hello")

    @ConfigurationEntry
    public var fixtureInt: ConfigurationKey<Int> = .init("fixture.int", default: 42)

    @ConfigurationEntry
    public var fixtureOptionalDouble: ConfigurationKey<Double?> = .init(
        "fixture.optionalDouble",
        default: nil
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
        default: URL(string: "https://example.com")!,
        binding: .string(as: URL.self)
    )

    @ConfigurationEntry
    public var fixtureOptionalURL: ConfigurationKey<URL?> = .init(
        "fixture.optionalURL",
        default: nil,
        binding: .optionalString(as: URL.self)
    )
}

/// A public alias for a descriptor value type, proving the macro does not inspect `Value`.
///
/// The entry declares `ConfigurationKey<EndpointAlias>`; the alias is opaque to the macro and
/// resolves through Swift.
public typealias FixtureEndpointAlias = URL

extension ConfigurationValues {
    @ConfigurationEntry
    public var fixtureAliasedURL: ConfigurationKey<FixtureEndpointAlias> = .init(
        "fixture.aliasedURL",
        default: URL(string: "https://alias.example.com")!,
        binding: .string(as: URL.self)
    )
}

/// An enum default written as a leading-dot shorthand, which only type-checks because the
/// property's declared type supplies the context.
public enum FixtureDisplayMode: String, Sendable {
    case compact
    case expanded
}

extension ConfigurationValues {
    @ConfigurationEntry
    public var fixtureMode: ConfigurationKey<FixtureDisplayMode> = .init(
        "fixture.mode",
        default: .compact,
        binding: .string(rawRepresentable: FixtureDisplayMode.self)
    )
}

/// A cross-module consumer that reads each declared entry through the public property wrapper.
///
/// No property here carries a type annotation: `ConfigurationKey<Value>` on the entry determines
/// the consumer's type, so the type is written exactly once.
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
