//
//  ConfigurationDescriptorConstructionTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Descriptor construction: custom bindings and macro-declared entries.
@Suite("Configuration Descriptor Construction Tests", .tags(.descriptor))
struct ConfigurationDescriptorConstructionTests {
    @Test("A custom watch binding is accepted by the descriptor")
    func customBindingIsAccepted() {
        let customBinding = ConfigurationValueBinding<String> { _, _, _, _, _ in }
        let descriptor = ConfigurationKey(
            ConfigKey("custom.binding"),
            default: "fallback",
            binding: customBinding
        )

        #expect(descriptor.defaultValue == "fallback")
    }

    @Test("KeyPath descriptor on ConfigurationValues matches an equivalent manual descriptor")
    func keyPathDescriptorMatchesManual() {
        let values = ConfigurationValues()
        let macroKey = values.serverTimeout
        let manualKey = ConfigurationKey(ConfigKey("server.timeout"), default: 30)

        #expect(macroKey.key.components == manualKey.key.components)
        #expect(macroKey.defaultValue == manualKey.defaultValue)
        #expect(macroKey.isSecret == manualKey.isSecret)
    }

    @Test("Macro-declared descriptors keep one identity across repeated access")
    func macroDescriptorIdentityIsStable() {
        let values = ConfigurationValues()

        // The macro stores each descriptor in a static peer, so repeated evaluation through
        // the key path returns the very same contract and never restarts a subscription.
        let first = values.serverTimeout
        let second = values.serverTimeout
        let third = ConfigurationValues()[keyPath: \.serverTimeout]

        #expect(first === second)
        #expect(second === third)
    }

    @Test("KeyPath-initialized wrapper exposes the declared default immediately")
    @MainActor
    func keyPathWrapperInitialization() {
        let wrapper = Configuration(\.serverTimeout)

        #expect(wrapper.wrappedValue == 30)
        #expect(wrapper.projectedValue.value == 30)
        #expect(wrapper.projectedValue.lastUpdate == nil)
        #expect(wrapper.projectedValue.error == nil)

        if case .initial = wrapper.projectedValue.phase {
        } else {
            Issue.record("Expected the initial phase before any emission")
        }
    }
}
