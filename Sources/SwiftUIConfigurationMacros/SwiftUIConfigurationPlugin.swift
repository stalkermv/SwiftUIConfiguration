//
//  SwiftUIConfigurationPlugin.swift
//  SwiftUIConfigurationMacros
//

import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct SwiftUIConfigurationPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        ConfigurationEntryMacro.self
    ]
}