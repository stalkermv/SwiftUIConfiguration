//
//  CrossModuleFixture.swift
//  SwiftUIConfigurationTestingTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import SwiftUI
import SwiftUIConfigurationTesting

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

private func verifyLiteralOverloadResolution(fixture: ConfigurationTestFixture) {
    fixture.setValue("value", forKey: "feature.enabled")
    fixture.removeValue(forKey: "feature.enabled")
}

