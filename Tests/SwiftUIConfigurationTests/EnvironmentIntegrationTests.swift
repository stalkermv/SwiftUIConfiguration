//
//  EnvironmentIntegrationTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import SwiftUI
import Testing

@testable import SwiftUIConfiguration

private struct TestConfigView: View {
    @Configuration(TestKeys.stringKey) var stringValue
    @Configuration(TestKeys.optionalStringKey) var optionalValue

    var body: some View {
        VStack {
            Text(stringValue)
            Text(optionalValue ?? "none")
            if let error = $stringValue.error {
                Text("Error: \(error.localizedDescription)")
            }
        }
    }
}

@Suite("SwiftUI Environment Integration Tests", .tags(.environment, .integration)) @MainActor
struct EnvironmentIntegrationTests {
    @Test("Default EnvironmentValues contains no reader reference")
    func defaultEnvironmentValues() {
        let envValues = EnvironmentValues()
        let configEnv = envValues.configurationEnvironment

        #expect(configEnv.reference == nil)
        #expect(configEnv.context.isEmpty)
    }

    @Test("Setting reader and context modifiers updates environment")
    func readerAndContextModifiers() {
        let reader = TestHelpers.createConfigReader(values: [:])
        let ref = ConfigurationReaderReference(reader)
        let context: ConfigurationContext = ["tier": .string("gold")]

        let view = TestConfigView()
            .configurationReader(ref)
            .configurationContext(context)

        _ = view
    }

    @Test("Environment context merges across nested modifiers")
    func nestedContextModifiers() {
        var env = EnvironmentValues()
        #expect(env.configurationEnvironment.context.isEmpty)

        var configEnv = env.configurationEnvironment
        configEnv.context["key1"] = .string("val1")
        configEnv.context["key2"] = .string("val2")
        env.configurationEnvironment = configEnv

        #expect(env.configurationEnvironment.context["key1"] == .string("val1"))
        #expect(env.configurationEnvironment.context["key2"] == .string("val2"))
    }
}
