// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import CompilerPluginSupport
import PackageDescription

/// The traits enabled when a consumer does not ask for anything else.
let defaultTraits: Set<String> = [
    "JSON"
]

// Six traits mirror the upstream `Configuration` traits one-for-one and are forwarded
// conditionally, so the core library builds with every optional upstream feature switched off.
// `Reloading` enables `Logging`, as it does upstream.
var traits: Set<Trait> = [
    .trait(
        name: "JSON",
        description: "Adds support for parsing JSON configuration files."
    ),
    .trait(
        name: "Logging",
        description: "Adds support for swift-log integration."
    ),
    .trait(
        name: "Reloading",
        description: "Adds support for reloading built-in provider variants.",
        enabledTraits: ["Logging"]
    ),
    .trait(
        name: "CommandLineArguments",
        description: "Adds support for parsing command line arguments."
    ),
    .trait(
        name: "YAML",
        description: "Adds support for parsing YAML configuration files."
    ),
    .trait(
        name: "PropertyList",
        description: "Adds support for parsing property list configuration files."
    ),
]

// Only JSON is on by default; every other upstream feature is opt-in.
traits.insert(.default(enabledTraits: defaultTraits))

let package = Package(
    name: "SwiftUIConfiguration",
    defaultLocalization: "en",
    platforms: [.iOS(.v18), .macOS(.v15), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2)],
    products: [
        .library(
            name: "SwiftUIConfiguration",
            targets: ["SwiftUIConfiguration"]
        ),
        .library(
            name: "InfoPlistProvider",
            targets: ["InfoPlistProvider"]
        ),
        .library(
            name: "XcodeConfigProvider",
            targets: ["XcodeConfigProvider"]
        ),
        .library(
            name: "SwiftUIConfigurationTesting",
            targets: ["SwiftUIConfigurationTesting"]
        ),
    ],
    traits: traits,
    dependencies: [
        // Each upstream trait is forwarded from the matching local trait, never enabled
        // unconditionally.
        .package(
            url: "https://github.com/apple/swift-configuration.git",
            from: "1.2.1",
            traits: [
                .trait(name: "JSON", condition: .when(traits: ["JSON"])),
                .trait(name: "Logging", condition: .when(traits: ["Logging", "Reloading"])),
                .trait(name: "Reloading", condition: .when(traits: ["Reloading"])),
                .trait(
                    name: "CommandLineArguments",
                    condition: .when(traits: ["CommandLineArguments"])
                ),
                .trait(name: "YAML", condition: .when(traits: ["YAML"])),
                .trait(name: "PropertyList", condition: .when(traits: ["PropertyList"])),
            ]
        ),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "602.0.0"),
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.0.0"),
    ],
    targets: [
        .macro(
            name: "SwiftUIConfigurationMacros",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "SwiftUIConfiguration",
            dependencies: [
                .product(name: "Configuration", package: "swift-configuration"),
                "SwiftUIConfigurationMacros",
            ]
        ),
        // Shared by both property-list providers; not a public product.
        .target(
            name: "PropertyListConfiguration",
            dependencies: [
                .product(name: "Configuration", package: "swift-configuration")
            ]
        ),
        .target(
            name: "InfoPlistProvider",
            dependencies: [
                "PropertyListConfiguration",
                .product(name: "Configuration", package: "swift-configuration")
            ]
        ),
        .target(
            name: "XcodeConfigProvider",
            dependencies: [
                "PropertyListConfiguration",
                .product(name: "Configuration", package: "swift-configuration")
            ]
        ),
        .target(
            name: "SwiftUIConfigurationTesting",
            dependencies: [
                "SwiftUIConfiguration",
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "ConfigurationTesting", package: "swift-configuration"),
            ]
        ),
        .testTarget(
            name: "SwiftUIConfigurationTests",
            dependencies: ["SwiftUIConfiguration"]
        ),
        .testTarget(
            name: "SwiftUIConfigurationTestingTests",
            dependencies: [
                "SwiftUIConfigurationTesting",
                "SwiftUIConfiguration",
            ]
        ),
        .testTarget(
            name: "SwiftUIConfigurationMacroTests",
            dependencies: [
                "SwiftUIConfiguration",
                "SwiftUIConfigurationMacros",
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "SwiftUIConfigurationMacroFixture",
            dependencies: ["SwiftUIConfiguration"],
            path: "Tests/SwiftUIConfigurationMacroFixture"
        ),
        .testTarget(
            name: "SwiftUIConfigurationMacroFixtureTests",
            dependencies: ["SwiftUIConfigurationMacroFixture", "SwiftUIConfiguration"],
            path: "Tests/SwiftUIConfigurationMacroFixtureTests"
        ),
        .testTarget(
            name: "PropertyListConfigurationTests",
            dependencies: [
                "PropertyListConfiguration",
                "InfoPlistProvider",
                "XcodeConfigProvider",
                "SwiftUIConfigurationTesting",
            ],
            resources: [.copy("Fixtures/BundleFixture.bundle")]
        ),
        .testTarget(
            name: "InfoPlistProviderTests",
            dependencies: [
                "InfoPlistProvider",
                "PropertyListConfiguration",
            ]
        ),
        .testTarget(
            name: "XcodeConfigProviderTests",
            dependencies: [
                "XcodeConfigProvider",
                "PropertyListConfiguration",
            ]
        ),
    ]
)
