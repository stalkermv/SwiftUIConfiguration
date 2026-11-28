//
//  View+ConfigurationTestFixture.swift
//  SwiftUIConfigurationTesting
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import SwiftUI
import SwiftUIConfiguration

public extension SwiftUI.View {
    /// Configures this view hierarchy with a configuration test fixture and optional context.
    /// - Parameters:
    ///   - fixture: The test fixture providing configuration values.
    ///   - context: Optional contextual configuration metadata.
    /// - Returns: A view configured with the test fixture's reader reference and context.
    @MainActor
    @SwiftUI.ViewBuilder
    func configurationTestFixture(
        _ fixture: ConfigurationTestFixture,
        context: ConfigurationContext = [:]
    ) -> some SwiftUI.View {
        fixture.install(self, context: context)
    }
}
