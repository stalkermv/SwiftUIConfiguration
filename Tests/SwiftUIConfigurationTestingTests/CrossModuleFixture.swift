//
//  CrossModuleFixture.swift
//  SwiftUIConfigurationTestingTests
//

import SwiftUI
import SwiftUIConfigurationTesting

// Compile-only verification: importing only SwiftUI and SwiftUIConfigurationTesting
// provides ConfigValue, ConfigContent, AbsoluteConfigKey, and ConfigProvider
// via the @_exported import Configuration boundary.
private func verifyCrossModuleExportedTypes(
    value: ConfigValue,
    content: ConfigContent,
    key: AbsoluteConfigKey,
    provider: any ConfigProvider
) {
    _ = value
    _ = content
    _ = key
    _ = provider
}

private struct CrossModuleConsumerView: View {
    let fixture = ConfigurationTestFixture()

    var body: some View {
        Text("CrossModule Consumer")
            .configurationTestFixture(fixture)
    }
}

// Compile-only proof that string-literal call sites with both arguments as string literals
// resolve to ConfigValue and explicit String overload without ambiguity:
private func verifyLiteralOverloadResolution(fixture: ConfigurationTestFixture) {
    fixture.setValue("value", forKey: "feature.enabled")
    fixture.removeValue(forKey: "feature.enabled")
}

