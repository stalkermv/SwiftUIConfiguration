//
//  ConfigurationEnvironmentTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import SwiftUI
import Testing
@testable import SwiftUIConfiguration

@Suite("Configuration Environment Tests", .tags(.environment))
struct ConfigurationEnvironmentTests {
    @Test("Default environment values have no reader and empty context")
    func defaultEnvironmentState() {
        let envValues = EnvironmentValues()
        let configEnv = envValues.configurationEnvironment

        #expect(configEnv.reference == nil)
        #expect(configEnv.context.isEmpty)
    }

    @Test("Reader reference retains stable UUID identity")
    func readerReferenceIdentity() {
        let reader = TestHelpers.createConfigReader(values: [:])
        let fixedID = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let ref = ConfigurationReaderReference(reader, id: fixedID)

        #expect(ref.id == fixedID)
    }

    @Test("Environment equality compares reader UUID and context")
    func environmentEquality() {
        let reader = TestHelpers.createConfigReader(values: [:])
        let id1 = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let id2 = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!

        let ref1a = ConfigurationReaderReference(reader, id: id1)
        let ref1b = ConfigurationReaderReference(reader, id: id1)
        let ref2 = ConfigurationReaderReference(reader, id: id2)

        let env1a = ConfigurationEnvironment(reference: ref1a, context: ["a": .string("1")])
        let env1b = ConfigurationEnvironment(reference: ref1b, context: ["a": .string("1")])
        let env2 = ConfigurationEnvironment(reference: ref2, context: ["a": .string("1")])
        let envContextDiff = ConfigurationEnvironment(reference: ref1a, context: ["a": .string("2")])

        #expect(env1a == env1b)
        #expect(env1a != env2)
        #expect(env1a != envContextDiff)
    }

    @Test("Context merging precedence gives priority to environment over key context")
    @MainActor
    func contextPrecedence() {
        let keyContext: [String: ConfigContextValue] = [
            "env": .string("staging"),
            "region": .string("us-west")
        ]
        let envContext: [String: ConfigContextValue] = [
            "env": .string("production"),
            "cluster": .string("alpha")
        ]

        let key = ConfigurationKey(
            ConfigKey("service.url", context: keyContext),
            default: "https://default",
            binding: ConfigurationBindings.string
        )

        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(TestHelpers.createConfigReader(values: [:])),
            context: envContext
        )

        let storage = _ConfigurationStorage(defaultValue: key.defaultValue)
        storage.reconcile(key: key, environment: env)

        let identity = storage.currentIdentity
        #expect(identity != nil)
        #expect(identity?.effectiveContext["env"] == .string("production"))
        #expect(identity?.effectiveContext["region"] == .string("us-west"))
        #expect(identity?.effectiveContext["cluster"] == .string("alpha"))
    }
}
