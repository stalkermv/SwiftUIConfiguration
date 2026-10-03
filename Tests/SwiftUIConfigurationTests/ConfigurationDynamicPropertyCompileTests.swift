//
//  ConfigurationDynamicPropertyCompileTests.swift
//  SwiftUIConfigurationTests
//
//  Compile-only isolation spike for @preconcurrency DynamicProperty conformance.
//

import SwiftUI
import Testing

@testable import SwiftUIConfiguration

@propertyWrapper
@MainActor
public struct DynamicPropertySpikeWrapper<Value: Sendable>: @preconcurrency DynamicProperty {
    private var value: Value

    public init(wrappedValue: Value) {
        self.value = wrappedValue
    }

    public var wrappedValue: Value {
        value
    }

    public mutating func update() {
        // Verifies that a @MainActor-isolated mutating update() method
        // satisfies @preconcurrency DynamicProperty in Swift 6 mode without warnings or errors.
    }
}

@Suite("DynamicProperty Conformance Spike")
struct DynamicPropertyCompileSpikeTests {
    @Test("Spike wrapper compiles and instantiates on MainActor")
    @MainActor
    func spikeWrapperCompiles() {
        var wrapper = DynamicPropertySpikeWrapper(wrappedValue: "test")
        wrapper.update()
        #expect(wrapper.wrappedValue == "test")
    }
}
