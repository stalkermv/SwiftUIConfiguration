// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "SwiftUIConfiguration",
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
    dependencies: [
        .package(url: "https://github.com/apple/swift-configuration.git", from: "1.2.0", traits: [.defaults]),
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
        .target(
            name: "InfoPlistProvider",
            dependencies: [
                .product(name: "Configuration", package: "swift-configuration")
            ]
        ),
        .target(
            name: "XcodeConfigProvider",
            dependencies: [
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
            name: "InfoPlistProviderTests",
            dependencies: ["InfoPlistProvider"]
        ),
        .testTarget(
            name: "XcodeConfigProviderTests",
            dependencies: ["XcodeConfigProvider"]
        ),
    ]
)
