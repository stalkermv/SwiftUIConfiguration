//
//  StandardTypeKeys.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation

@testable import SwiftUIConfiguration

// Descriptors for the standard types Apple's own conformances already cover, built through the
// same automatic families with no per-type list anywhere in the library.
//
// `FilePath` is deliberately absent: `SystemPackage` is not a dependency of this package, and the
// private consumer package exercises it by declaring that dependency itself. Requiring it here
// would add a core dependency purely to spell one type name.

enum StandardTypeKeys {
    static let endpoint = ConfigurationKey(
        ConfigKey("standard.endpoint"),
        default: URL(string: "https://declared.example.com")!
    )

    static let optionalEndpoint: ConfigurationKey<URL?> =
        .init(ConfigKey("standard.optionalEndpoint"))

    static let identifier = ConfigurationKey(
        ConfigKey("standard.identifier"),
        default: UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")!
    )

    static let optionalIdentifier: ConfigurationKey<UUID?> =
        .init(ConfigKey("standard.optionalIdentifier"))

    static let date = ConfigurationKey(
        ConfigKey("standard.date"),
        default: Date(timeIntervalSince1970: 0)
    )

    static let optionalDate: ConfigurationKey<Date?> =
        .init(ConfigKey("standard.optionalDate"))

    static let timeout = ConfigurationKey(
        ConfigKey("standard.timeout"),
        default: Duration.seconds(30)
    )

    static let optionalTimeout: ConfigurationKey<Duration?> =
        .init(ConfigKey("standard.optionalTimeout"))

    static let endpointMirrors = ConfigurationKey<[URL]>(
        ConfigKey("standard.endpointMirrors"),
        default: []
    )
}