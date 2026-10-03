//
//  ConfigurationEntryDiagnosticTests.swift
//  SwiftUIConfigurationMacroTests
//

import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import SwiftUIConfigurationMacros
import XCTest

/// Diagnostic tests for `@ConfigurationEntry`.
///
/// These cover the domain checks the macro itself owns. Constraints the compiler already
/// enforces for accessor macros — a `let` binding, or several bindings in one declaration —
/// are compiler diagnostics and are exercised as negative compilation cases elsewhere, not
/// duplicated here.
final class ConfigurationEntryDiagnosticTests: XCTestCase {
    private let testMacros: [String: Macro.Type] = [
        "ConfigurationEntry": ConfigurationEntryMacro.self
    ]

    func testMissingInitializerIsDiagnosed() {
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
                    message: "'@ConfigurationEntry' requires an initializer declaring the key and default value.",
                    line: 2,
                    column: 5
                )
            ],
            macros: testMacros
        )
    }

    func testMissingTypeAnnotationIsDiagnosed() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            var timeout = ConfigurationKey("api.timeout", default: 30)
            """,
            expandedSource: """
            var timeout = ConfigurationKey("api.timeout", default: 30)
            """,
            diagnostics: [
                DiagnosticSpec(
                    message:
                        "'@ConfigurationEntry' requires an explicit 'ConfigurationKey<Value>' type annotation.",
                    line: 2,
                    column: 5
                )
            ],
            macros: testMacros
        )
    }

    func testWrongPropertyTypeIsDiagnosed() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            var timeout: Int = .init("api.timeout", default: 30)
            """,
            expandedSource: """
            var timeout: Int = .init("api.timeout", default: 30)
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@ConfigurationEntry' requires the property type to be 'ConfigurationKey<Value>'.",
                    line: 2,
                    column: 14
                )
            ],
            macros: testMacros
        )
    }

    func testStaticPropertyIsDiagnosed() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            static var timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
            """,
            expandedSource: """
            static var timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@ConfigurationEntry' cannot be applied to a 'static' property.",
                    line: 2,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testLazyPropertyIsDiagnosed() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            lazy var timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
            """,
            expandedSource: """
            lazy var timeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@ConfigurationEntry' cannot be applied to a 'lazy' property.",
                    line: 2,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }

    func testPackageAccessIsPreserved() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            package var internal_: ConfigurationKey<Int> = .init("api.internal", default: 1)
            """,
            expandedSource: """
            package var internal_: ConfigurationKey<Int> {
                get {
                    Self.__ConfigurationKey_internal_
                }
            }

            private static let __ConfigurationKey_internal_: ConfigurationKey<Int> = .init("api.internal", default: 1)
            """,
            macros: testMacros
        )
    }

    func testNonVariableDeclarationIsDiagnosed() {
        assertMacroExpansion(
            """
            @ConfigurationEntry
            func timeout() -> Int { 0 }
            """,
            expandedSource: """
            func timeout() -> Int { 0 }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@ConfigurationEntry' can only be applied to a 'var' property.",
                    line: 1,
                    column: 1
                )
            ],
            macros: testMacros
        )
    }
}
