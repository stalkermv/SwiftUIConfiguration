//
//  Fixture.swift
//  SwiftUIConfigurationMacroFixture
//

import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry("fixture.string", default: "hello")
    public var fixtureString: ConfigurationKey<String>

    @ConfigurationEntry("fixture.int", default: 42)
    public var fixtureInt: ConfigurationKey<Int>

    @ConfigurationEntry("fixture.optionalDouble", default: nil)
    public var fixtureOptionalDouble: ConfigurationKey<Double?>

    @ConfigurationEntry("fixture.secretToken", default: "secret", isSecret: true)
    public var fixtureSecretToken: ConfigurationKey<String>

    @ConfigurationEntry("fixture.tags", default: ["a", "b"])
    public var fixtureTags: ConfigurationKey<[String]>

    @ConfigurationEntry("fixture.qualifiedBool", default: true)
    public var fixtureQualifiedBool: ConfigurationKey<Swift.Bool>

    @ConfigurationEntry(
        "fixture.url",
        default: URL(string: "https://example.com")!,
        binding: SwiftUIConfiguration.ConfigurationBindings.string(as: URL.self)
    )
    public var fixtureURL: ConfigurationKey<URL>
}

@MainActor
public struct FixtureConsumer {
    @Configuration(\.fixtureString) public var stringValue: String
    @Configuration(\.fixtureInt) public var intValue: Int
    @Configuration(\.fixtureOptionalDouble) public var optionalDoubleValue: Double?
    @Configuration(\.fixtureSecretToken) public var secretTokenValue: String
    @Configuration(\.fixtureTags) public var tagsValue: [String]
    @Configuration(\.fixtureQualifiedBool) public var qualifiedBoolValue: Bool
    @Configuration(\.fixtureURL) public var urlValue: URL

    public init() {}
}
