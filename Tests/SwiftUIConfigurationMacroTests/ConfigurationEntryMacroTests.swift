//
//  ConfigurationEntryMacroTests.swift
//  SwiftUIConfigurationMacroTests
//

import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest
import SwiftUIConfigurationMacros

final class ConfigurationEntryMacroTests: XCTestCase {
    private let testMacros: [String: Macro.Type] = [
        "ConfigurationEntry": ConfigurationEntryMacro.self
    ]

    // MARK: - Expansion Tests

    func testScalarExpansions() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            var timeout: ConfigurationKey<Int>
            """,
            expandedSource: """
            var timeout: ConfigurationKey<Int> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.timeout"),
                        default: 30,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.int
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.host", default: "localhost")
            public var host: ConfigurationKey<String>
            """,
            expandedSource: """
            public var host: ConfigurationKey<String> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.host"),
                        default: "localhost",
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.string
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("metrics.sampleRate", default: 0.5)
            var sampleRate: ConfigurationKey<Double>
            """,
            expandedSource: """
            var sampleRate: ConfigurationKey<Double> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("metrics.sampleRate"),
                        default: 0.5,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.double
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("feature.enabled", default: false)
            var isEnabled: ConfigurationKey<Bool>
            """,
            expandedSource: """
            var isEnabled: ConfigurationKey<Bool> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("feature.enabled"),
                        default: false,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.bool
                    )
                }
            }
            """,
            macros: testMacros
        )
    }

    func testOptionalAndDesugaredExpansions() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.optionalInt", default: nil)
            var optionalInt: ConfigurationKey<Int?>
            """,
            expandedSource: """
            var optionalInt: ConfigurationKey<Int?> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.optionalInt"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalInt
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.optionalString", default: nil)
            var optionalString: ConfigurationKey<Optional<String>>
            """,
            expandedSource: """
            var optionalString: ConfigurationKey<Optional<String>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.optionalString"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalString
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.optionalDouble", default: nil)
            var optionalDouble: ConfigurationKey<Double?>
            """,
            expandedSource: """
            var optionalDouble: ConfigurationKey<Double?> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.optionalDouble"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalDouble
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.optionalBool", default: nil)
            var optionalBool: ConfigurationKey<Optional<Bool>>
            """,
            expandedSource: """
            var optionalBool: ConfigurationKey<Optional<Bool>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.optionalBool"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalBool
                    )
                }
            }
            """,
            macros: testMacros
        )
    }

    func testModuleQualifiedTypeExpansions() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedOptional", default: nil)
            var qualifiedOptional: ConfigurationKey<Swift.Optional<String>>
            """,
            expandedSource: """
            var qualifiedOptional: ConfigurationKey<Swift.Optional<String>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedOptional"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalString
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedArray", default: ["alpha"])
            var qualifiedArray: ConfigurationKey<Swift.Array<String>>
            """,
            expandedSource: """
            var qualifiedArray: ConfigurationKey<Swift.Array<String>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedArray"),
                        default: ["alpha"],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.stringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedElemArray", default: ["beta"])
            var qualifiedElemArray: ConfigurationKey<[Swift.String]>
            """,
            expandedSource: """
            var qualifiedElemArray: ConfigurationKey<[Swift.String]> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedElemArray"),
                        default: ["beta"],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.stringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedOptionalArray", default: nil)
            var qualifiedOptionalArray: ConfigurationKey<Swift.Optional<Swift.Array<Swift.String>>>
            """,
            expandedSource: """
            var qualifiedOptionalArray: ConfigurationKey<Swift.Optional<Swift.Array<Swift.String>>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedOptionalArray"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalStringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedBytes", default: [0x01])
            var qualifiedBytes: ConfigurationKey<[Swift.UInt8]>
            """,
            expandedSource: """
            var qualifiedBytes: ConfigurationKey<[Swift.UInt8]> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedBytes"),
                        default: [0x01],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.bytes
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedByteChunks", default: [[0x01]])
            var qualifiedByteChunks: ConfigurationKey<Swift.Array<Swift.Array<Swift.UInt8>>>
            """,
            expandedSource: """
            var qualifiedByteChunks: ConfigurationKey<Swift.Array<Swift.Array<Swift.UInt8>>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedByteChunks"),
                        default: [[0x01]],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.byteChunkArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("api.qualifiedInt", default: 42)
            var qualifiedInt: ConfigurationKey<Swift.Int>
            """,
            expandedSource: """
            var qualifiedInt: ConfigurationKey<Swift.Int> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.qualifiedInt"),
                        default: 42,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.int
                    )
                }
            }
            """,
            macros: testMacros
        )
    }

    func testSecretAndExplicitBindingExpansions() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("auth.token", default: "default-secret", isSecret: true)
            var token: ConfigurationKey<String>
            """,
            expandedSource: """
            var token: ConfigurationKey<String> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("auth.token"),
                        default: "default-secret",
                        isSecret: true,
                        binding: SwiftUIConfiguration.ConfigurationBindings.string
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry(
                "api.url",
                default: URL(string: "https://example.com")!,
                binding: SwiftUIConfiguration.ConfigurationBindings.string(as: URL.self)
            )
            var url: ConfigurationKey<URL>
            """,
            expandedSource: """
            var url: ConfigurationKey<URL> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("api.url"),
                        default: URL(string: "https://example.com")!,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.string(as: URL.self)
                    )
                }
            }
            """,
            macros: testMacros
        )
    }

    func testArrayAndByteExpansions() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("security.hosts", default: ["example.com"])
            var hosts: ConfigurationKey<[String]>
            """,
            expandedSource: """
            var hosts: ConfigurationKey<[String]> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("security.hosts"),
                        default: ["example.com"],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.stringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("security.hostsDesugared", default: ["example.com"])
            var hostsDesugared: ConfigurationKey<Array<String>>
            """,
            expandedSource: """
            var hostsDesugared: ConfigurationKey<Array<String>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("security.hostsDesugared"),
                        default: ["example.com"],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.stringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("security.optionalHosts", default: nil)
            var optionalHosts: ConfigurationKey<[String]?>
            """,
            expandedSource: """
            var optionalHosts: ConfigurationKey<[String]?> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("security.optionalHosts"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalStringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("security.optionalHostsDesugared", default: nil)
            var optionalHostsDesugared: ConfigurationKey<Optional<Array<String>>>
            """,
            expandedSource: """
            var optionalHostsDesugared: ConfigurationKey<Optional<Array<String>>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("security.optionalHostsDesugared"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalStringArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("data.bytes", default: [0x01, 0x02])
            var bytes: ConfigurationKey<[UInt8]>
            """,
            expandedSource: """
            var bytes: ConfigurationKey<[UInt8]> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("data.bytes"),
                        default: [0x01, 0x02],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.bytes
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("data.optionalBytes", default: nil)
            var optionalBytes: ConfigurationKey<[UInt8]?>
            """,
            expandedSource: """
            var optionalBytes: ConfigurationKey<[UInt8]?> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("data.optionalBytes"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalBytes
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("data.chunks", default: [[0x01], [0x02]])
            var chunks: ConfigurationKey<[[UInt8]]>
            """,
            expandedSource: """
            var chunks: ConfigurationKey<[[UInt8]]> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("data.chunks"),
                        default: [[0x01], [0x02]],
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.byteChunkArray
                    )
                }
            }
            """,
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("data.optionalChunks", default: nil)
            var optionalChunks: ConfigurationKey<Optional<[[UInt8]]>>
            """,
            expandedSource: """
            var optionalChunks: ConfigurationKey<Optional<[[UInt8]]>> {
                get {
                    SwiftUIConfiguration.ConfigurationKey(
                        ConfigKey("data.optionalChunks"),
                        default: nil,
                        isSecret: false,
                        binding: SwiftUIConfiguration.ConfigurationBindings.optionalByteChunkArray
                    )
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - Diagnostic Tests

    func testDiagnosticsForNonVar() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            let timeout: ConfigurationKey<Int>
            """,
            expandedSource: """
            let timeout: ConfigurationKey<Int>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry can only be applied to 'var' properties",
                    line: 2,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForStaticProperty() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            static var timeout: ConfigurationKey<Int>
            """,
            expandedSource: """
            static var timeout: ConfigurationKey<Int>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry cannot be applied to static properties",
                    line: 2,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForMultipleBindings() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            var timeout: ConfigurationKey<Int>, other: ConfigurationKey<Int>
            """,
            expandedSource: """
            var timeout: ConfigurationKey<Int>, other: ConfigurationKey<Int>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "accessor macro can only be applied to a single variable",
                    line: 1,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForInitializer() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            var timeout: ConfigurationKey<Int> = someDefaultKey
            """,
            expandedSource: """
            var timeout: ConfigurationKey<Int> = someDefaultKey
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry properties must not have an initial value",
                    line: 2,
                    column: 36
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForMissingTypeAnnotation() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            var timeout
            """,
            expandedSource: """
            var timeout
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry requires an explicit type annotation",
                    line: 2,
                    column: 5
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForInvalidPropertyType() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout", default: 30)
            var timeout: Int
            """,
            expandedSource: """
            var timeout: Int
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry property type must be 'ConfigurationKey<...>'",
                    line: 2,
                    column: 14
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForMissingArguments() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            var timeout: ConfigurationKey<Int>
            """,
            expandedSource: """
            var timeout: ConfigurationKey<Int>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry requires a key and 'default:' argument",
                    line: 1,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForMissingDefault() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.timeout")
            var timeout: ConfigurationKey<Int>
            """,
            expandedSource: """
            var timeout: ConfigurationKey<Int>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry requires a 'default:' argument",
                    line: 1,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForNonLiteralKey() {
        assertMacroExpansion(
            """
            @ConfigurationEntry(dynamicKey, default: 30)
            var timeout: ConfigurationKey<Int>
            """,
            expandedSource: """
            var timeout: ConfigurationKey<Int>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry requires a string literal key",
                    line: 1,
                    column: 21
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForInterpolatedKey() {
        assertMacroExpansion(
            #"""
            @ConfigurationEntry("api.\(environment)", default: 30)
            var timeout: ConfigurationKey<Int>
            """#,
            expandedSource: #"""
            var timeout: ConfigurationKey<Int>
            """#,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry requires a string literal key",
                    line: 1,
                    column: 21
                )
            ],
            macros: testMacros
        )
    }

    func testDiagnosticsForUnsupportedTypeWithoutBinding() {
        assertMacroExpansion(
            """
            @ConfigurationEntry("api.url", default: URL(string: "https://example.com")!)
            var url: ConfigurationKey<URL>
            """,
            expandedSource: """
            var url: ConfigurationKey<URL>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry cannot infer binding for type 'URL'; specify an explicit 'binding:' argument",
                    line: 2,
                    column: 10
                )
            ],
            macros: testMacros
        )

        assertMacroExpansion(
            """
            @ConfigurationEntry("tags", default: [])
            var tags: ConfigurationKey<[String?]>
            """,
            expandedSource: """
            var tags: ConfigurationKey<[String?]>
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ConfigurationEntry cannot infer binding for type '[String?]'; specify an explicit 'binding:' argument",
                    line: 2,
                    column: 11
                )
            ],
            macros: testMacros
        )
    }

    // MARK: - Contextual Typing Documentation
    // Note: The macro declaration takes `default: Any?` to accept arbitrary literals
    // and expressions. Because `Any?` does not supply contextual typing at the attribute site,
    // shorthand expressions like `.production` or `[]` must be explicitly typed:
    // e.g. `default: MyMode.production` or `default: [String]()` (or `default: [] as [String]`).
    // This is checked by the Swift compiler on the generated code, not by the macro itself.
}
