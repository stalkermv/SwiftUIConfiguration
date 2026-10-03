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
        let configEnv = EnvironmentValues().configurationEnvironment

        #expect(configEnv.reference == nil)
        #expect(configEnv.context.isEmpty)
    }

    @Test("Reader reference identity is the object's own")
    func readerReferenceIdentity() {
        let reader = TestHelpers.createConfigReader(values: [:])
        let reference = ConfigurationReaderReference(reader)

        // One reference is stably the same reference.
        #expect(reference === reference)

        // Two references over the same reader are still two references: identity, not the
        // wrapped reader's contents, is what a subscription is keyed on.
        let other = ConfigurationReaderReference(reader)
        #expect(reference !== other)
    }

    @Test("Environment equality compares reader reference identity and context")
    func environmentEquality() {
        let reader = TestHelpers.createConfigReader(values: [:])
        let reference = ConfigurationReaderReference(reader)

        let same = ConfigurationEnvironment(reference: reference, context: ["a": .string("1")])
        let sameAgain = ConfigurationEnvironment(reference: reference, context: ["a": .string("1")])
        let differentReference = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(reader),
            context: ["a": .string("1")]
        )
        let differentContext = ConfigurationEnvironment(
            reference: reference, context: ["a": .string("2")])

        #expect(same == sameAgain)
        #expect(same != differentReference)
        #expect(same != differentContext)

        // Context uses upstream value equality, so equal dictionaries do not churn a
        // subscription even when the dictionaries are distinct instances.
        let equalButDistinctContext = ConfigurationEnvironment(
            reference: reference,
            context: ["a": .string("1")]
        )
        #expect(same == equalButDistinctContext)
    }

    @Test("Context merging precedence gives priority to environment over key context")
    @MainActor
    func contextPrecedence() {
        let keyContext: ConfigurationContext = [
            "env": .string("staging"),
            "region": .string("us-west"),
        ]
        let envContext: ConfigurationContext = [
            "env": .string("production"),
            "cluster": .string("alpha"),
        ]

        let key = ConfigurationKey(
            ConfigKey("service.url", context: keyContext),
            default: "https://default"
        )

        let env = ConfigurationEnvironment(
            reference: ConfigurationReaderReference(TestHelpers.createConfigReader(values: [:])),
            context: envContext
        )

        // The effective context is the descriptor's key context merged under the environment's,
        // so an environment entry wins while an unmatched key entry survives.
        let effective = ConfigurationSubscription.effectiveContext(of: key, environment: env)

        #expect(effective["env"] == .string("production"))
        #expect(effective["region"] == .string("us-west"))
        #expect(effective["cluster"] == .string("alpha"))
    }
}
