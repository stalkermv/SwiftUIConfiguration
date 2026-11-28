//
//  ConvertedKeys.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    var serverTimeout: ConfigurationKey<Int> =
        .init("server.timeout", default: 30)

    @ConfigurationEntry
    var serverName: ConfigurationKey<String> =
        .init("server.name", default: "local")

    @ConfigurationEntry
    var optionalDebug: ConfigurationKey<Bool?> =
        .init("server.optionalDebug")

    @ConfigurationEntry
    var secretKey: ConfigurationKey<String> =
        .init("server.secretKey", default: "top-secret", isSecret: true)
}
