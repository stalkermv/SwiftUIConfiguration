# SwiftUIConfiguration

[![Tests](https://github.com/stalkermv/SwiftUIConfiguration/actions/workflows/tests.yml/badge.svg)](https://github.com/stalkermv/SwiftUIConfiguration/actions/workflows/tests.yml)
[![Swift 6.2+](https://img.shields.io/badge/Swift-6.2+-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/platforms-macOS%20%7C%20iOS%20%7C%20tvOS%20%7C%20watchOS%20%7C%20visionOS-lightgrey.svg)](https://developer.apple.com)

SwiftUI integration for Apple's [Swift Configuration](https://github.com/apple/swift-configuration) 1.2.1 library.

- 📚 **Documentation** - Available inline and via DocC
- 💻 **Examples** - See [examples below](#examples)
- 🚀 **Contributions** - Welcome! See [CONTRIBUTING.md](CONTRIBUTING.md)
- 🪪 **License** - MIT License, see [LICENSE](LICENSE)

## Overview

SwiftUIConfiguration provides a declarative `@Configuration` property wrapper and macro-first declaration syntax that brings type-safe configuration management to SwiftUI applications. It connects SwiftUI views to Apple's `swift-configuration` `ConfigReader` through sendable key descriptors and typed reader witnesses, with deterministic lifecycle management, identity deduplication, and rich projection state.

## Features

- ✅ **Macro-First Declarations** - `@ConfigurationEntry` declares type-safe entries on `ConfigurationValues`; Swift selects built-in bindings from the typed initializer.
- ✅ **SwiftUI Property Wrapper** - `@Configuration(\.keyPath)` reads cached/fallback values immediately and observes live updates.
- ✅ **Standard & Conversion Types** - `String`, `Int`, `Double`, `Bool`, `[UInt8]`, `[[UInt8]]`, and their arrays, plus `ExpressibleByConfigString`, `ExpressibleByConfigInt`, and `RawRepresentable` conversions.
- ✅ **Optional Semantics** - Carried explicitly by `ConfigurationKey<Wrapped?>` with `default: nil`.
- ✅ **Deterministic Projection** - `$key` exposes explicit `phase`, `value`, `error`, and `lastUpdate` receipt times.
- ✅ **Reader & Context Injection** - `ConfigurationReaderReference` with stable identity and merged hierarchical context.
- ✅ **Lifecycle & Task Safety** - `@MainActor` serialized storage, automatic subscription cancellation, and stale-identity rejection.
- ✅ **Descriptor Escape Hatch** - Generic `ConfigurationKey<Value>` and `ConfigurationValueBinding` witnesses remain fully supported for custom types and manual descriptor creation.

## Requirements

- Swift 6.2+
- macOS 15.0+ / iOS 18.0+ / tvOS 18.0+ / watchOS 11.0+ / visionOS 2.0+
- [Swift Configuration](https://github.com/apple/swift-configuration) 1.2.1+

## Installation

### Local Path Dependency (Primary)

Add to your `Package.swift`:

```swift
dependencies: [
    .package(path: "../SwiftUIConfiguration")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "SwiftUIConfiguration", package: "SwiftUIConfiguration")
        ]
    ),
    .testTarget(
        name: "YourAppTests",
        dependencies: [
            "YourApp",
            .product(name: "SwiftUIConfigurationTesting", package: "SwiftUIConfiguration")
        ]
    )
]
```

> **Note on Upstream Module:** `SwiftUIConfiguration` re-exports Apple's upstream `Configuration` module and requires swift-configuration 1.2.1 or newer, exposing `ConfigReader`, `ConfigKey`, `ConfigValue`, and `ConfigProvider` without requiring a direct `swift-configuration` package dependency.
>
> **Package Publication:** The repository is configured for local path development. Remote repository URLs and published version releases are pending initial public release.

## Quick Start

### 1. Declare Configuration Entries

Extend `ConfigurationValues` with `@ConfigurationEntry`:

```swift
import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    public var apiTimeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)

    @ConfigurationEntry
    public var experimentalFeature: ConfigurationKey<Bool?> = .init(
        "features.experimental",
        default: nil
    )

    @ConfigurationEntry
    public var apiKey: ConfigurationKey<String> = .init("api.key", default: "", isSecret: true)

    @ConfigurationEntry
    public var allowedHosts: ConfigurationKey<[String]> =
        .init("security.allowedHosts", default: ["api.example.com"])

    // A converted type names its binding explicitly:
    @ConfigurationEntry
    public var apiEndpoint: ConfigurationKey<URL> = .init(
        "api.endpoint",
        default: URL(string: "https://api.example.com")!,
        binding: .string(as: URL.self)
    )
}
```

> **Note on Types:** the type is declared once, on the property. Because the initializer is
> type-checked against that declared type, enum shorthands, empty collections and converted
> values all resolve normally — there is no untyped attribute parameter to work around.

#### Manual Descriptor Escape Hatch

You can also construct `ConfigurationKey` descriptors directly without macro expansion:

```swift
let manualEndpoint = ConfigurationKey(
    ConfigKey("api.endpoint"),
    default: URL(string: "https://api.example.com")!,
    binding: .string(as: URL.self)
)
```

### 2. Provide Configuration in the View Hierarchy

Create a `ConfigurationReaderReference` at your composition root and inject it using the `.configurationReader(_:)` modifier:

```swift
import SwiftUI
import Configuration
import SwiftUIConfiguration

@main
struct MyApp: App {
    let readerReference: ConfigurationReaderReference

    init() {
        let reader = ConfigReader(providers: [
            EnvironmentVariablesProvider(),
            InMemoryProvider(values: [
                "api.endpoint": "https://api.production.com",
                "api.timeout": 15
            ])
        ])
        self.readerReference = ConfigurationReaderReference(reader)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .configurationReader(readerReference)
                .configurationContext(["environment": .string("production")])
        }
    }
}
```

### 3. Use `@Configuration` in Views

Consume entries using key paths on `ConfigurationValues` (or pass manual descriptors):

```swift
struct ContentView: View {
    @Configuration(\.apiEndpoint) private var endpoint
    @Configuration(\.apiTimeout) private var timeout
    @Configuration(\.experimentalFeature) private var experimental

    var body: some View {
        VStack(spacing: 16) {
            Text("Endpoint: \(endpoint.absoluteString)")
            Text("Timeout: \(timeout)s")
            if let experimental {
                Text("Experimental feature: \(experimental ? "Enabled" : "Disabled")")
            } else {
                Text("Experimental feature not configured")
            }
        }
    }
}
```

## Projection and Lifecycle State

Access lifecycle and diagnostic metadata using the projected value (`$` prefix):

```swift
struct StatusView: View {
    @Configuration(\.apiKey) private var apiKey

    var body: some View {
        VStack {
            Text("API Key: \(apiKey.isEmpty ? "Not set" : "***")")

            switch $apiKey.phase {
            case .initial:
                Text("Using initial default value")
            case .live:
                Text("Live value: \($apiKey.value)")
            case .failed(let error):
                Text("Update failed: \(error.localizedDescription) (retaining: \($apiKey.value))")
                    .foregroundColor(.red)
            case .unavailable(let error):
                Text("Configuration unavailable: \(error == .missingReader ? "Missing Reader" : "Error")")
                    .foregroundColor(.orange)
            }

            if let lastUpdate = $apiKey.lastUpdate {
                Text("Last updated: \(lastUpdate.formatted())")
                    .font(.caption)
            }
        }
    }
}
```

## Missing-Reader Policy

When no `ConfigurationReaderReference` is installed in the view hierarchy, `@Configuration`:
- Retains its declared default (`nil` for optional keys) immediately so views render without crashing;
- Transitions phase to `.unavailable(.missingReader)`;
- Starts no watch tasks and performs zero I/O.

## Testing with `SwiftUIConfigurationTesting`

The `SwiftUIConfigurationTesting` library provides deterministic test support for SwiftUI views and custom `ConfigProvider` authors:

### 1. Driving Views with `ConfigurationTestFixture`

Use `ConfigurationTestFixture` to seed test values, inject a stable `ConfigurationReaderReference`, and test live updates without manual plumbing:

```swift
import SwiftUI
import SwiftUIConfigurationTesting
import Testing

@Suite("Settings View Tests")
struct SettingsViewTests {
    @Test("SettingsView renders feature flags from test fixture")
    @MainActor
    func testSettingsView() {
        let fixture = ConfigurationTestFixture(initialValues: [
            "features.betaAccess": ConfigValue(.bool(true), isSecret: false),
            "api.timeout": ConfigValue(.int(60), isSecret: false)
        ])

        let view = SettingsView()
            .configurationTestFixture(fixture, context: ["env": .string("test")])

        _ = view
    }
}
```

### 2. Validating Custom Providers with `ProviderCompatibilityTest`

Validate custom `ConfigProvider` implementations against Apple's upstream compatibility suite:

```swift
@Test("Custom provider passes compatibility suite")
func testProviderCompatibility() async throws {
    let provider = MyCustomProvider()
    for (key, value) in ProviderCompatibilityTest.standardValues {
        provider.store(key: key, value: value)
    }

    let compatibility = ProviderCompatibilityTest(provider: provider)
    try await compatibility.run()
}
```

## External Adapters

Vendor SDK adapters are maintained as independent sibling packages in this workspace to keep the core runtime dependency graph minimal and pure:

- **Firebase Remote Config Adapter** (`../SwiftUIConfigurationFirebase`):
  Provides `FirebaseRemoteConfigProvider` connecting [Firebase Remote Config](https://firebase.google.com/docs/remote-config) (Firebase iOS SDK 12.17.0) to Apple's `ConfigProvider` protocol and `ConfigReader`.
- **OpenFeature Adapter** (`../SwiftUIConfigurationOpenFeature`):
  Provides `OpenFeatureConfigProvider` connecting the [OpenFeature Swift SDK](https://github.com/open-feature/swift-sdk) (0.5.0) to Apple's `ConfigProvider` protocol and `ConfigReader`.

Both adapters consume `SwiftUIConfiguration` via local path dependencies (`.package(path: "../SwiftUIConfiguration")`) and are validated against `SwiftUIConfigurationTesting`'s `ProviderCompatibilityTest`.

## Coverage Matrix

| Feature / Area | Status | Description |
|---|---|---|
| Macro declarations (`@ConfigurationEntry`) | ✅ Implemented (Core) | Type-safe entries on `ConfigurationValues` with automatic binding inference |
| `String`, `Int`, `Double`, `Bool` | ✅ Implemented (Core) | Full default and optional reader binding support and inference |
| `[String]`, `[Int]`, `[Double]`, `[Bool]` | ✅ Implemented (Core) | Built-in array and optional-array bindings and inference |
| `[UInt8]`, `[[UInt8]]` | ✅ Implemented (Core) | Byte array and byte chunk bindings and inference |
| `ExpressibleByConfigString` | ✅ Implemented (Core) | Typed string conversions (`URL`, `FilePath`, custom types) |
| `ExpressibleByConfigInt` | ✅ Implemented (Core) | Typed integer conversions |
| `RawRepresentable<String>`, `RawRepresentable<Int>` | ✅ Implemented (Core) | Enum and raw representable conversions |
| Dynamic `@Configuration` property wrapper | ✅ Implemented (Core) | Key path and descriptor initializers on `@MainActor` |
| `ConfigurationReaderReference` & Context | ✅ Implemented (Core) | Reference injection and merged context hierarchy |
| Lifecycle state machine (`ConfigurationPhase`) | ✅ Implemented (Core) | `.initial`, `.live`, `.failed`, and `.unavailable` |
| Manual `ConfigurationKey` descriptor API | ✅ Implemented (Core) | Stable escape hatch for custom adapters and code generators |
| Testing product (`SwiftUIConfigurationTesting`) | ✅ Implemented (Core) | Opt-in `ConfigurationTestFixture` and `ProviderCompatibilityTest` |
| Firebase Remote Config adapter | ❌ Not verified here | Sibling package `SwiftUIConfigurationFirebase` (`FirebaseRemoteConfigProvider`) — external, not validated in this repository |
| OpenFeature provider adapter | ❌ Not verified here | Sibling package `SwiftUIConfigurationOpenFeature` (`OpenFeatureConfigProvider`) — external, not validated in this repository |
| Required-value preflight | ❌ Out of core | Validate required values through Apple's upstream required-read APIs; this package does not add a second SwiftUI wrapper |
| Vendor SDK bundling | ❌ Out of core | Core depends solely on SwiftUI and Apple's `swift-configuration` |
| Secret storage / Encryption | ❌ Out of core | `isSecret` metadata flags values for diagnostic redaction; not a secure vault |
| Persistence ownership | ❌ Out of core | Adapters bridge existing storage backends; core does not own DB lifecycles |

## Migration Notes

These are the breaking changes from the argument-based entry API.

- **`@ConfigurationEntry` takes no arguments.** Move the key, default, secret flag and binding
  into the property's own initializer:

  ```swift
  // Before
  @ConfigurationEntry("api.timeout", default: 30, isSecret: true)
  var apiTimeout: ConfigurationKey<Int>

  // After
  @ConfigurationEntry
  var apiTimeout: ConfigurationKey<Int> = .init("api.timeout", default: 30, isSecret: true)
  ```

- **The binding namespace moved.** `ConfigurationBindings.string(as:)` becomes a factory on the
  binding type itself, `.string(as: URL.self)`, so the binding's owner is the value it produces.

- **Descriptors are reference types.** `ConfigurationKey<Value>` is a final class so identity is
  meaningful: a subscription is keyed on the descriptor object. Two descriptors with equal fields
  are still two contracts. **Own them stably** — a `static let`, a stored property, or the
  generated static peer. Building one inside `body` or an initializer that runs per read creates a
  new contract each time and restarts the subscription every time.

- **Optional values are carried by the type.** Use `ConfigurationKey<String?>` with
  `default: nil` rather than a separate optional spelling.

- **Reader references own identity.** `ConfigurationReaderReference` no longer takes a
  caller-supplied `id:`; two references over the same reader are still two references. Keep one
  reference alive for as long as its subscriptions should live.

- **Values freeze at provider construction.** A property-list provider snapshots its source when
  it is created, so mutating the source afterwards is not observed. This is deliberate: an
  earlier snapshot could disagree with a later read of an unchanged key.

- **Numbers are converted losslessly, or not at all.** An integer that `Double` cannot represent
  exactly is rejected rather than rounded, and a value outside the signed range is refused
  rather than wrapped. `Bool` converts to `1`/`0` and back; any non-zero number is `true`, which
  makes `NaN` true. Bytes come from `Data` in a property list — there is no base64 or hex step.

- **Traits are opt-in per feature.** Six traits mirror the upstream ones and are forwarded
  conditionally; only `JSON` is on by default. The core library builds with every optional
  upstream feature switched off.

- **No required-value wrapper.** A value that must exist before first use is validated through
  Apple's upstream required-read APIs at startup, not by a second SwiftUI wrapper.
- **Upstream Re-Export:** `SwiftUIConfiguration` re-exports the upstream `Configuration` module, so `ConfigKey` is available without separate import statements.

## License

SwiftUIConfiguration is available under the MIT license. See [LICENSE](LICENSE) for details.
