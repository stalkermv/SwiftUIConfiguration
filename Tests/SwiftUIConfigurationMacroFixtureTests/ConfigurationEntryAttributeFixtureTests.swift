//
//  ConfigurationEntryAttributeFixtureTests.swift
//  SwiftUIConfigurationMacroFixtureTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

@testable import SwiftUIConfiguration
import Testing

@available(macOS 26, *)
struct AvailableConfigurationDefault: RawRepresentable, ConfigurationValue, Equatable {
    let rawValue: String

    init(rawValue: String) {
        self.rawValue = rawValue
    }

    init() {
        self.init(rawValue: "gated")
    }
}

@MainActor
struct MainActorConfigurationDefault: Sendable, Equatable {
    let value: String

    init() {
        self.value = "actor"
    }
}

extension ConfigurationValues {
    @available(macOS 26, *)
    @ConfigurationEntry
    var availabilityGatedEntry: ConfigurationKey<AvailableConfigurationDefault> = .init(
        "fixture.availabilityGated",
        default: AvailableConfigurationDefault()
    )

    @MainActor
    @ConfigurationEntry
    var mainActorEntry: ConfigurationKey<MainActorConfigurationDefault> = .init(
        "fixture.mainActor",
        default: MainActorConfigurationDefault(),
        watch: {
            _, _, _, defaultValue, yield in
            try await yield(.success(defaultValue))
        }
    )
}

@available(macOS 26, *)
@MainActor
private struct AvailabilityConsumer {
    @Configuration(\.availabilityGatedEntry) var value

    init() {}
}

@MainActor
private struct MainActorConsumer {
    @Configuration(\.mainActorEntry) var value

    init() {}
}

@Suite("Configuration Entry Attribute Fixture Tests")
struct ConfigurationEntryAttributeFixtureTests {
    @Test("A gated initializer and consumer compile behind the propagated availability")
    @MainActor
    func availabilityGatedConsumer() {
        guard #available(macOS 26, *) else { return }

        let consumer = AvailabilityConsumer()
        #expect(consumer.value.rawValue == "gated")
    }

    @Test("An actor-sensitive initializer and unannotated consumer remain MainActor isolated")
    @MainActor
    func mainActorConsumer() {
        let consumer = MainActorConsumer()
        #expect(consumer.value.value == "actor")
    }
}
