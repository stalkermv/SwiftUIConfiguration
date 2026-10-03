// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import CompilerPluginSupport
import PackageDescription

/// The traits enabled when a consumer does not ask for anything else.
let defaultTraits: Set<String> = [
    "JSON"
]

// Six named traits mirror the upstream `Configuration` traits one-for-one, so a consumer can
// turn an upstream feature on here without editing this manifest. Each one forwards
// conditionally: nothing is requested unconditionally, so the core library keeps building with
// every optional upstream feature switched off.
//
// `Reloading` enables `Logging` because upstream declares the same dependency, so the local
// trait mirrors it rather than leaving a local trait whose upstream edge quietly does nothing.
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

// JSON is the single local default, mirroring the common configuration-file case. It is
// deliberately narrow: every other upstream feature stays opt-in, so a consumer who does not ask
// for YAML, logging or reloading does not pay for compiling them.
//
// The default is a member of the trait set rather than a separate argument, which is how this
// tools version expresses "these traits are on unless told otherwise".
traits.insert(.default(enabledTraits: defaultTraits))

let package = Package(
    name: "SwiftUIConfiguration",
    defaultLocalization: "en",
    platforms: [.iOS(.v18), .macOS(.v15), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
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
        // Forwarded rather than requested unconditionally: an unconditional `.defaults` edge
        // would enable upstream's optional features with no way for a consumer to turn them off.
        // `JSON` is the only local default, mirroring the common configuration-file case.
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
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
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
        // Package-only: the frozen plist tree and its decode/lookup path are shared by both
        // public providers, but are not themselves a public product. Each provider keeps one
        // unconditional `Configuration` edge, which is also what `PropertyListConfiguration`
        // needs, so it is declared here and not repeated on the providers.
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
            // The localized Bundle fixture ships as a resource: without it the raw-vs-localized
            // contrast could not be proven at all.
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
