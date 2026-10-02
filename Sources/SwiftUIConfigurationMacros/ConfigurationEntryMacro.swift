//
//  ConfigurationEntryMacro.swift
//  SwiftUIConfigurationMacros
//

import SwiftCompilerPlugin
import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

@main
struct SwiftUIConfigurationPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        ConfigurationEntryMacro.self
    ]
}

struct ConfigurationEntryDiagnostic: DiagnosticMessage {
    let message: String
    let diagnosticID: MessageID
    let severity: DiagnosticSeverity

    init(message: String, id: String, severity: DiagnosticSeverity = .error) {
        self.message = message
        self.diagnosticID = MessageID(domain: "SwiftUIConfigurationMacros", id: id)
        self.severity = severity
    }
}

public struct ConfigurationEntryMacro: AccessorMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        guard let varDecl = declaration.as(VariableDeclSyntax.self) else {
            context.diagnose(Diagnostic(
                node: Syntax(declaration),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry can only be applied to 'var' properties",
                    id: "notAVariable"
                )
            ))
            return []
        }

        if varDecl.bindingSpecifier.text != "var" {
            context.diagnose(Diagnostic(
                node: Syntax(varDecl.bindingSpecifier),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry can only be applied to 'var' properties",
                    id: "notAVar"
                )
            ))
            return []
        }

        if varDecl.modifiers.contains(where: { $0.name.text == "static" || $0.name.text == "class" }) {
            context.diagnose(Diagnostic(
                node: Syntax(varDecl.modifiers),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry cannot be applied to static properties",
                    id: "staticProperty"
                )
            ))
            return []
        }

        guard varDecl.bindings.count == 1, let binding = varDecl.bindings.first else {
            context.diagnose(Diagnostic(
                node: Syntax(varDecl.bindings),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry requires a single variable declaration",
                    id: "multipleBindings"
                )
            ))
            return []
        }

        if let initializer = binding.initializer {
            context.diagnose(Diagnostic(
                node: Syntax(initializer),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry properties must not have an initial value",
                    id: "hasInitializer"
                )
            ))
            return []
        }

        guard let typeAnnotation = binding.typeAnnotation else {
            context.diagnose(Diagnostic(
                node: Syntax(binding),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry requires an explicit type annotation",
                    id: "missingTypeAnnotation"
                )
            ))
            return []
        }

        guard let valueType = extractGenericValueType(from: typeAnnotation.type) else {
            context.diagnose(Diagnostic(
                node: Syntax(typeAnnotation.type),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry property type must be 'ConfigurationKey<...>'",
                    id: "invalidPropertyType"
                )
            ))
            return []
        }

        guard case .argumentList(let arguments) = node.arguments, !arguments.isEmpty else {
            context.diagnose(Diagnostic(
                node: Syntax(node),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry requires a key and 'default:' argument",
                    id: "missingArguments"
                )
            ))
            return []
        }

        guard let keyArg = arguments.first,
              let stringLiteral = keyArg.expression.as(StringLiteralExprSyntax.self),
              !stringLiteral.segments.contains(where: { $0.is(ExpressionSegmentSyntax.self) }) else {
            let errorNode = arguments.first.map { Syntax($0.expression) } ?? Syntax(node)
            context.diagnose(Diagnostic(
                node: errorNode,
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry requires a string literal key",
                    id: "nonLiteralKey"
                )
            ))
            return []
        }

        let keyExpr = keyArg.expression.trimmed

        guard let defaultArg = arguments.first(where: { $0.label?.text == "default" }) else {
            context.diagnose(Diagnostic(
                node: Syntax(node),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry requires a 'default:' argument",
                    id: "missingDefaultArgument"
                )
            ))
            return []
        }

        let defaultExpr = defaultArg.expression.trimmed

        let isSecretArg = arguments.first(where: { $0.label?.text == "isSecret" })
        let isSecretExpr = isSecretArg?.expression.trimmed.description ?? "false"

        let bindingArg = arguments.first(where: { $0.label?.text == "binding" })
        let bindingExprString: String

        if let explicitBinding = bindingArg?.expression.trimmed {
            bindingExprString = explicitBinding.description
        } else if let inferredWitness = inferBindingWitness(for: valueType) {
            bindingExprString = "SwiftUIConfiguration.ConfigurationBindings.\(inferredWitness)"
        } else {
            context.diagnose(Diagnostic(
                node: Syntax(typeAnnotation.type),
                message: ConfigurationEntryDiagnostic(
                    message: "@ConfigurationEntry cannot infer binding for type '\(valueType.trimmedDescription)'; specify an explicit 'binding:' argument",
                    id: "unsupportedTypeWithoutBinding"
                )
            ))
            return []
        }

        let accessor: AccessorDeclSyntax = """
        get {
            SwiftUIConfiguration.ConfigurationKey(
                ConfigKey(\(keyExpr)),
                default: \(defaultExpr),
                isSecret: \(raw: isSecretExpr),
                binding: \(raw: bindingExprString)
            )
        }
        """

        return [accessor]
    }

    private static func extractGenericValueType(from type: TypeSyntax) -> TypeSyntax? {
        let trimmed = type.trimmed
        if let ident = trimmed.as(IdentifierTypeSyntax.self) {
            if ident.name.text == "ConfigurationKey",
               let args = ident.genericArgumentClause?.arguments,
               args.count == 1,
               let first = args.first,
               case .type(let argType) = first.argument {
                return argType.trimmed
            }
        }
        if let member = trimmed.as(MemberTypeSyntax.self) {
            if member.name.text == "ConfigurationKey",
               let args = member.genericArgumentClause?.arguments,
               args.count == 1,
               let first = args.first,
               case .type(let argType) = first.argument {
                return argType.trimmed
            }
        }
        return nil
    }

    private static func inferBindingWitness(for type: TypeSyntax) -> String? {
        let (nonOptType, isOuterOptional) = unwrapOptional(type)

        if let scalar = isSimpleScalar(nonOptType) {
            switch scalar {
            case "String":
                return isOuterOptional ? "optionalString" : "string"
            case "Int":
                return isOuterOptional ? "optionalInt" : "int"
            case "Double":
                return isOuterOptional ? "optionalDouble" : "double"
            case "Bool":
                return isOuterOptional ? "optionalBool" : "bool"
            default:
                return nil
            }
        }

        let (elemType, isArray) = unwrapArray(nonOptType)
        if isArray {
            let (_, isElemOpt) = unwrapOptional(elemType)
            if isElemOpt {
                return nil
            }

            if let scalar = isSimpleScalar(elemType) {
                switch scalar {
                case "String":
                    return isOuterOptional ? "optionalStringArray" : "stringArray"
                case "Int":
                    return isOuterOptional ? "optionalIntArray" : "intArray"
                case "Double":
                    return isOuterOptional ? "optionalDoubleArray" : "doubleArray"
                case "Bool":
                    return isOuterOptional ? "optionalBoolArray" : "boolArray"
                default:
                    return nil
                }
            }

            if isUInt8(elemType) {
                return isOuterOptional ? "optionalBytes" : "bytes"
            }

            let (innerElemType, isInnerArray) = unwrapArray(elemType)
            if isInnerArray {
                let (_, isInnerElemOpt) = unwrapOptional(innerElemType)
                if isInnerElemOpt {
                    return nil
                }
                if isUInt8(innerElemType) {
                    return isOuterOptional ? "optionalByteChunkArray" : "byteChunkArray"
                }
            }

            return nil
        }

        return nil
    }

    private static func unwrapOptional(_ type: TypeSyntax) -> (wrapped: TypeSyntax, isOptional: Bool) {
        let trimmed = type.trimmed
        if let opt = trimmed.as(OptionalTypeSyntax.self) {
            return (opt.wrappedType.trimmed, true)
        }
        if let ident = trimmed.as(IdentifierTypeSyntax.self),
           ident.name.text == "Optional",
           let args = ident.genericArgumentClause?.arguments,
           args.count == 1,
           let first = args.first,
           case .type(let argType) = first.argument {
            return (argType.trimmed, true)
        }
        if let member = trimmed.as(MemberTypeSyntax.self),
           member.name.text == "Optional",
           let args = member.genericArgumentClause?.arguments,
           args.count == 1,
           let first = args.first,
           case .type(let argType) = first.argument {
            return (argType.trimmed, true)
        }
        return (trimmed, false)
    }

    private static func unwrapArray(_ type: TypeSyntax) -> (element: TypeSyntax, isArray: Bool) {
        let trimmed = type.trimmed
        if let arr = trimmed.as(ArrayTypeSyntax.self) {
            return (arr.element.trimmed, true)
        }
        if let ident = trimmed.as(IdentifierTypeSyntax.self),
           ident.name.text == "Array",
           let args = ident.genericArgumentClause?.arguments,
           args.count == 1,
           let first = args.first,
           case .type(let argType) = first.argument {
            return (argType.trimmed, true)
        }
        if let member = trimmed.as(MemberTypeSyntax.self),
           member.name.text == "Array",
           let args = member.genericArgumentClause?.arguments,
           args.count == 1,
           let first = args.first,
           case .type(let argType) = first.argument {
            return (argType.trimmed, true)
        }
        return (trimmed, false)
    }

    private static func isSimpleScalar(_ type: TypeSyntax) -> String? {
        let trimmed = type.trimmed
        if let ident = trimmed.as(IdentifierTypeSyntax.self),
           ident.genericArgumentClause == nil {
            let name = ident.name.text
            if ["String", "Int", "Double", "Bool"].contains(name) {
                return name
            }
        }
        if let member = trimmed.as(MemberTypeSyntax.self),
           member.genericArgumentClause == nil {
            let name = member.name.text
            if ["String", "Int", "Double", "Bool"].contains(name) {
                return name
            }
        }
        return nil
    }

    private static func isUInt8(_ type: TypeSyntax) -> Bool {
        let trimmed = type.trimmed
        if let ident = trimmed.as(IdentifierTypeSyntax.self),
           ident.genericArgumentClause == nil {
            return ident.name.text == "UInt8"
        }
        if let member = trimmed.as(MemberTypeSyntax.self),
           member.genericArgumentClause == nil {
            return member.name.text == "UInt8"
        }
        return false
    }
}
