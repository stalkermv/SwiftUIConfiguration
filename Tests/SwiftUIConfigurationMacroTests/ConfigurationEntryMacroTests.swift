//
//  ConfigurationEntryMacroTests.swift
//  SwiftUIConfigurationMacroTests
//

import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import SwiftUIConfigurationMacros
import XCTest

/// Expansion tests for `@ConfigurationEntry`.
///
/// The macro owns the key's storage, not its parsing: the declaration's own initializer
/// carries the key, default value, and flags, and the expansion relocates it into a private
/// static peer. These tests pin that relocation, because the peer is what keeps one descriptor
/// instance per property.
final class ConfigurationEntryMacroTests: XCTestCase {
    private let testMacros: [String: Macro.Type] = [
        "ConfigurationEntry": ConfigurationEntryMacro.self
    ]

    func testScalarExpansionMovesInitializerIntoStaticPeer() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var timeout: ConfigurationKey<Int> {
                    get {
                        Self.__ConfigurationKey_timeout
                    }
                }

                private static let __ConfigurationKey_timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
            }
            """,
            macros: testMacros
        )
    }

    func testPublicAccessIsPreserved() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                public var apiEndpoint: ConfigurationKey<String> = .init("api.endpoint", default: "https://example.com")
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                public var apiEndpoint: ConfigurationKey<String> {
                    get {
                        Self.__ConfigurationKey_apiEndpoint
                    }
                }

                private static let __ConfigurationKey_apiEndpoint: ConfigurationKey<String> = .init("api.endpoint", default: "https://example.com")
            }
            """,
            macros: testMacros
        )
    }

    func testSecretFlagIsDeclaredInTheInitializer() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var token: ConfigurationKey<String> = .init("api.token", default: "", isSecret: true)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var token: ConfigurationKey<String> {
                    get {
                        Self.__ConfigurationKey_token
                    }
                }

                private static let __ConfigurationKey_token: ConfigurationKey<String> = .init("api.token", default: "", isSecret: true)
            }
            """,
            macros: testMacros
        )
    }

    func testExplicitInitializerIsCopiedVerbatim() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var endpoint: ConfigurationKey<URL> = .init(ConfigKey("api.url", context: ["region": "eu"]), default: URL(string: "https://eu.example.com")!, binding: .string(as: URL.self))
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var endpoint: ConfigurationKey<URL> {
                    get {
                        Self.__ConfigurationKey_endpoint
                    }
                }

                private static let __ConfigurationKey_endpoint: ConfigurationKey<URL> = .init(ConfigKey("api.url", context: ["region": "eu"]), default: URL(string: "https://eu.example.com")!, binding: .string(as: URL.self))
            }
            """,
            macros: testMacros
        )
    }

    func testQualifiedDescriptorTypeIsPreserved() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var qualified: SwiftUIConfiguration.ConfigurationKey<String> = .init("api.qualified", default: "x")
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var qualified: SwiftUIConfiguration.ConfigurationKey<String> {
                    get {
                        Self.__ConfigurationKey_qualified
                    }
                }

                private static let __ConfigurationKey_qualified: SwiftUIConfiguration.ConfigurationKey<String> = .init("api.qualified", default: "x")
            }
            """,
            macros: testMacros
        )
    }

    /// A qualified *value* type and a typealias are opaque to the macro.
    ///
    /// The macro inspects only the descriptor's own spelling, never `Value`, so a
    /// module-qualified type and a typealias both pass through verbatim and are resolved by Swift.
    func testQualifiedValueTypeAndTypealiasAreNotInspected() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var qualified: ConfigurationKey<Swift.URL> = .init("api.url", default: Swift.URL(string: "https://example.com")!)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var qualified: ConfigurationKey<Swift.URL> {
                    get {
                        Self.__ConfigurationKey_qualified
                    }
                }

                private static let __ConfigurationKey_qualified: ConfigurationKey<Swift.URL> = .init("api.url", default: Swift.URL(string: "https://example.com")!)
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var aliased: ConfigurationKey<Endpoint> = .init("api.alias", default: Endpoint.local)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var aliased: ConfigurationKey<Endpoint> {
                    get {
                        Self.__ConfigurationKey_aliased
                    }
                }

                private static let __ConfigurationKey_aliased: ConfigurationKey<Endpoint> = .init("api.alias", default: Endpoint.local)
            }
            """,
            macros: testMacros
        )
    }

    func testOptionalTypeAndNilDefault() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var campaign: ConfigurationKey<String?> = .init("campaign.current", default: nil)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var campaign: ConfigurationKey<String?> {
                    get {
                        Self.__ConfigurationKey_campaign
                    }
                }

                private static let __ConfigurationKey_campaign: ConfigurationKey<String?> = .init("campaign.current", default: nil)
            }
            """,
            macros: testMacros
        )
    }

    /// An empty collection default has no contextual type at the call site, so it must be
    /// copied verbatim rather than inferred or rewritten.
    func testEmptyCollectionDefaultIsCopiedVerbatim() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var tags: ConfigurationKey<[String]> = .init("api.tags", default: [])
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var tags: ConfigurationKey<[String]> {
                    get {
                        Self.__ConfigurationKey_tags
                    }
                }

                private static let __ConfigurationKey_tags: ConfigurationKey<[String]> = .init("api.tags", default: [])
            }
            """,
            macros: testMacros
        )
    }

    /// A leading-dot enum default is already resolved by the property's declared type, so the
    /// macro must not qualify or rewrite it.
    func testLeadingDotEnumDefaultIsCopiedVerbatim() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @ConfigurationEntry
                var mode: ConfigurationKey<Mode> = .init("api.mode", default: .fast)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                var mode: ConfigurationKey<Mode> {
                    get {
                        Self.__ConfigurationKey_mode
                    }
                }

                private static let __ConfigurationKey_mode: ConfigurationKey<Mode> = .init("api.mode", default: .fast)
            }
            """,
            macros: testMacros
        )
    }

    func testStoragePeerCarriesAvailabilityAndMainActor() {
        assertMacroExpansion(
            """
            extension ConfigurationValues {
                @available(macOS 26, *)
                @MainActor
                @ConfigurationEntry
                var gated: ConfigurationKey<Int> = .init("api.gated", default: 30)
            }
            """,
            expandedSource: """
            extension ConfigurationValues {
                @available(macOS 26, *)
                @MainActor
                var gated: ConfigurationKey<Int> {
                    get {
                        Self.__ConfigurationKey_gated
                    }
                }

                @available(macOS 26, *)
                @MainActor
                private static let __ConfigurationKey_gated: ConfigurationKey<Int> = .init("api.gated", default: 30)
            }
            """,
            macros: testMacros
        )
    }
}
