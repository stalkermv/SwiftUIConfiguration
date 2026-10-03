//
//  ConfigurationEntryMacro.swift
//  SwiftUIConfigurationMacros
//

import SwiftSyntax
import SwiftSyntaxMacros

/// Declares one configuration entry on `ConfigurationValues`.
///
/// The declaration carries everything the descriptor needs — key, default, secret flag, and
/// binding — in its own explicitly typed initializer:
///
/// ```swift
/// extension ConfigurationValues {
///     @ConfigurationEntry
///     public var apiTimeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)
/// }
/// ```
///
/// Expansion moves that initializer into one private static peer and turns the property into a
/// computed getter over the peer, so every read returns the same descriptor instance. Nothing is
/// inferred from the initializer's spelling: type aliases, qualified types, enum shorthands and
/// empty collection literals are resolved by Swift, not by parsing the value.
public struct ConfigurationEntryMacro: PeerMacro, AccessorMacro {
    /// The name prefix S3 fixes for the generated descriptor peer.
    static let peerPrefix = "__ConfigurationKey_"

    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // This role reports: it is the one that can explain a rejected declaration once.
        guard let parsed = ParsedConfigurationEntry(declaration, in: context) else {
            return []
        }

        let storageAttributes = parsed.storageAttributes.map { "\($0)\n" }.joined()
        return [
            """
            \(raw: storageAttributes)private static let \(raw: parsed.peerName): \(raw: parsed.descriptorType) = \(raw: parsed.descriptorInitializer)
            """
        ]
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        // Validation is the same as the peer role's, but silent here: both roles expand for one
        // attribute, so diagnosing in both would double every message.
        guard let parsed = ParsedConfigurationEntry(declaration, in: context, reporting: false) else {
            // No getter. Referring to a peer that was never generated would not compile, and the
            // peer role has already explained why the declaration was rejected.
            return []
        }

        return [
            """
            get {
                Self.\(raw: parsed.peerName)
            }
            """
        ]
    }
}

/// A validated `@ConfigurationEntry` declaration, or nothing.
///
/// Validation lives here rather than in a separate parser type because a parsed entry is the only
/// thing an expansion needs: there is no second operation for a namespace to host. Constructing
/// one *is* the validation, so no caller can obtain expansion inputs without having run every
/// check.
///
/// One failure is deliberately *not* diagnosed here. `MacroExpansionContext.lexicalContext`
/// supplies the enclosing declarations, but with their member lists stripped out — so the macro
/// can see that it sits inside a generic type, and can reject that, while it cannot see that a
/// sibling member already uses the generated peer name. Detecting that collision is the
/// compiler's job, because the collision can equally come from another file, which no macro
/// role can see. Diagnosing it from partial evidence would risk rejecting a valid declaration.
///
/// - Parameter reporting: Whether this initializer emits diagnostics. The peer role passes `true`
///   and reports once; the accessor role passes `false`, because diagnosing there as well would
///   double every message for a declaration that only failed once.
struct ParsedConfigurationEntry {
    /// The property's name, used to derive the peer name.
    let propertyName: String
    /// The declared descriptor type, copied verbatim.
    let descriptorType: String
    /// The declared initializer, copied verbatim.
    let descriptorInitializer: String
    /// Standard declaration attributes whose semantics apply to the generated storage peer.
    let storageAttributes: [String]

    /// The name of the private static peer that owns the single descriptor instance.
    var peerName: String {
        "\(ConfigurationEntryMacro.peerPrefix)\(propertyName)"
    }

    init?(
        _ declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext,
        reporting: Bool = true
    ) {
        func reject(_ diagnostic: ConfigurationEntryDiagnostic, _ node: some SyntaxProtocol) {
            guard reporting else { return }
            diagnostic.emit(node, in: context)
        }

        guard let varDecl = declaration.as(VariableDeclSyntax.self) else {
            reject(.notAVariable, Syntax(declaration))
            return nil
        }

        guard varDecl.bindingSpecifier.text == "var" else {
            reject(.notAVariable, Syntax(varDecl.bindingSpecifier))
            return nil
        }

        if let modifier = varDecl.modifiers.first(where: Self.isForbiddenModifier) {
            if reporting {
                ConfigurationEntryDiagnostic.unsupportedModifier.emit(
                    Syntax(varDecl.modifiers),
                    modifier: modifier.name.text,
                    in: context
                )
            }
            return nil
        }

        guard varDecl.bindings.count == 1, let binding = varDecl.bindings.first else {
            reject(.multipleBindings, Syntax(varDecl.bindings))
            return nil
        }

        if let accessorBlock = binding.accessorBlock {
            reject(.existingAccessor, Syntax(accessorBlock))
            return nil
        }

        guard let initializer = binding.initializer else {
            reject(.missingInitializer, Syntax(binding))
            return nil
        }

        guard let typeAnnotation = binding.typeAnnotation else {
            reject(.missingTypeAnnotation, Syntax(binding))
            return nil
        }

        guard Self.isConfigurationKeyType(typeAnnotation.type) else {
            reject(.wrongPropertyType, Syntax(typeAnnotation.type))
            return nil
        }

        // The descriptor peer is a static stored property, and Swift rejects those inside a
        // generic type. `lexicalContext` carries each enclosing declaration with its members
        // stripped, which is exactly enough: the generic parameter clause survives.
        if let generic = Self.enclosingGenericParameterClause(in: context) {
            reject(.unsupportedEnclosingContext, Syntax(generic))
            return nil
        }

        self.propertyName = binding.pattern.trimmedDescription
        self.descriptorType = typeAnnotation.type.trimmed.description
        self.descriptorInitializer = initializer.value.trimmed.description
        self.storageAttributes = varDecl.attributes.compactMap(Self.storageAttribute)
    }

    /// The generic parameter clause of the nearest enclosing type declaration, if it has one.
    ///
    /// `lexicalContext` is ordered innermost-first, so the first type declaration carrying a
    /// generic parameter clause is the one that makes the expansion illegal. Function, closure,
    /// extension and property contexts in the same list are skipped: none of them can make a
    /// static stored property illegal on their own.
    private static func enclosingGenericParameterClause(
        in context: some MacroExpansionContext
    ) -> GenericParameterClauseSyntax? {
        for entry in context.lexicalContext {
            // Each declaration kind spells the clause on its own node type, so they are read
            // one by one. Struct, class, enum and actor all reject a static stored property
            // inside a generic clause, which is exactly this check.
            if let typeDecl = entry.as(StructDeclSyntax.self),
                let clause = typeDecl.genericParameterClause
            {
                return clause
            }
            if let typeDecl = entry.as(ClassDeclSyntax.self),
                let clause = typeDecl.genericParameterClause
            {
                return clause
            }
            if let typeDecl = entry.as(EnumDeclSyntax.self),
                let clause = typeDecl.genericParameterClause
            {
                return clause
            }
            if let typeDecl = entry.as(ActorDeclSyntax.self),
                let clause = typeDecl.genericParameterClause
            {
                return clause
            }
        }
        return nil
    }

    /// Modifiers the macro cannot honour on a descriptor property.
    ///
    /// `static` and `class` would move the descriptor off the instance; `lazy` conflicts with
    /// the generated computed property; `weak` and `unowned` are meaningless on a computed key.
    private static func isForbiddenModifier(_ modifier: DeclModifierSyntax) -> Bool {
        ["static", "class", "lazy", "weak", "unowned"].contains(modifier.name.text)
    }

    /// Returns a standard declaration attribute that must also guard generated storage.
    private static func storageAttribute(_ element: AttributeListSyntax.Element) -> String? {
        guard case .attribute(let attribute) = element else { return nil }
        let name = attribute.attributeName.trimmedDescription
        guard name == "available" || name == "MainActor" else { return nil }
        return attribute.trimmedDescription
    }

    /// Whether the annotation is a `ConfigurationKey<Value>`, spelled with or without a module
    /// prefix.
    ///
    /// Only the base name is inspected: a qualified spelling names the same type, and the generic
    /// argument is deliberately not examined so type aliases stay opaque.
    private static func isConfigurationKeyType(_ type: TypeSyntax) -> Bool {
        let trimmed = type.trimmed
        if let identifier = trimmed.as(IdentifierTypeSyntax.self) {
            return identifier.name.text == "ConfigurationKey"
                && identifier.genericArgumentClause?.arguments.count == 1
        }
        if let member = trimmed.as(MemberTypeSyntax.self) {
            return member.name.text == "ConfigurationKey"
                && member.genericArgumentClause?.arguments.count == 1
        }
        return false
    }
}
