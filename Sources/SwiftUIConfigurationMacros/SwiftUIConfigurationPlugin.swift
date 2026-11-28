//
//  SwiftUIConfigurationPlugin.swift
//  SwiftUIConfigurationMacros
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct SwiftUIConfigurationPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        ConfigurationEntryMacro.self
    ]
}