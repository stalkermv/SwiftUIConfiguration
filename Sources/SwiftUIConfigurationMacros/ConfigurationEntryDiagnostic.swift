//
//  ConfigurationEntryDiagnostic.swift
//  SwiftUIConfigurationMacros
//

import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

/// A diagnostic emitted by `@ConfigurationEntry`.
///
/// The macro owns the domain checks it can actually make: it sees one declaration, its
/// annotation, and its initializer. Constraints the compiler already enforces for accessor
/// macros — an immutable binding, or more than one binding in the declaration — are the
/// compiler's own diagnostics and are deliberately not restated here.
enum ConfigurationEntryDiagnostic: String {
    case notAVariable
    case unsupportedModifier
    case multipleBindings
    case existingAccessor
    case missingInitializer
    case missingTypeAnnotation
    case wrongPropertyType
    case unsupportedEnclosingContext

    /// The message shown for this diagnostic.
    var text: String {
        switch self {
        case .notAVariable:
            return "'@ConfigurationEntry' can only be applied to a 'var' property."
        case .unsupportedModifier:
            return "'@ConfigurationEntry' cannot be applied to a static, class, lazy, weak or unowned property."
        case .multipleBindings:
            return "'@ConfigurationEntry' requires a single 'var' declaration."
        case .existingAccessor:
            return "'@ConfigurationEntry' cannot be applied to a property that already has a getter or setter."
        case .missingInitializer:
            return "'@ConfigurationEntry' requires an initializer declaring the key and default value."
        case .missingTypeAnnotation:
            return "'@ConfigurationEntry' requires an explicit 'ConfigurationKey<Value>' type annotation."
        case .wrongPropertyType:
            return "'@ConfigurationEntry' requires the property type to be 'ConfigurationKey<Value>'."
        case .unsupportedEnclosingContext:
            return "'@ConfigurationEntry' cannot be used inside a generic type, because the "
                + "generated descriptor is stored as a static property and Swift does not allow "
                + "static stored properties in a generic type. Declare the entry in a "
                + "non-generic extension of 'ConfigurationValues' instead."
        }
    }

    /// The message shown for this diagnostic, naming `modifier` where one applies.
    func text(forModifier modifier: String) -> String {
        "'@ConfigurationEntry' cannot be applied to a '\(modifier)' property."
    }

    /// Emits this diagnostic anchored at `node`.
    ///
    /// The id is derived from the case alone, so two identical problems in two files produce the
    /// same id without any shared state between expansions.
    func emit<Node: SyntaxProtocol>(at node: Node, in context: some MacroExpansionContext) {
        emit(node, text: text, in: context)
    }

    /// Emits the modifier-specific variant of this diagnostic anchored at `node`.
    func emit<Node: SyntaxProtocol>(
        _ node: Node,
        modifier: String,
        in context: some MacroExpansionContext
    ) {
        emit(node, text: text(forModifier: modifier), in: context)
    }

    private func emit<Node: SyntaxProtocol>(
        _ node: Node,
        text: String,
        in context: some MacroExpansionContext
    ) {
        context.diagnose(
            Diagnostic(
                node: Syntax(node),
                message: Message(text: text, id: rawValue)
            )
        )
    }

    /// Emits the message anchored at `node`.
    func emit<Node: SyntaxProtocol>(_ node: Node, in context: some MacroExpansionContext) {
        emit(at: node, in: context)
    }

    /// A `DiagnosticMessage` carrying this diagnostic's text and id.
    ///
    /// Ids are scoped by `MessageID` to the macro's own domain, so Swift can deduplicate a
    /// repeated message without the macro caching anything between files.
    private struct Message: DiagnosticMessage {
        let text: String
        let id: String

        init(text: String, id: String) {
            self.text = text
            self.id = id
        }

        var message: String { text }
        var diagnosticID: MessageID { MessageID(domain: "SwiftUIConfigurationMacros", id: id) }
        var severity: DiagnosticSeverity { .error }
    }
}
