# Getting Started

Integrate SwiftUIConfiguration into your SwiftUI app.

## Overview

SwiftUIConfiguration makes it easy to use configuration values in SwiftUI applications by providing a macro-first declaration syntax on `ConfigurationValues` and a `@Configuration` property wrapper that connects to Apple's Swift Configuration library.

### Installation

Add SwiftUIConfiguration to your `Package.swift`:

```swift
dependencies: [
    .package(path: "../SwiftUIConfiguration")
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [
            .product(name: "SwiftUIConfiguration", package: "SwiftUIConfiguration")
        ]
    )
]
```

> Note: `SwiftUIConfiguration` re-exports Apple's upstream `Configuration` module, providing both SwiftUI and core configuration APIs through a single product dependency. (Future public package release via Git URL is pending initial publication.)

### Setting Up Configuration in Your App

Configure your `ConfigReader` and inject a `ConfigurationReaderReference` at the app root:

```swift
import SwiftUI
import Configuration
import SwiftUIConfiguration

@main
struct MyApp: App {
    let readerReference: ConfigurationReaderReference

    init() {
        let config = ConfigReader(providers: [
            // 1. Environment variables (highest priority)
            EnvironmentVariablesProvider(),
            // 2. In-memory defaults (fallback)
            InMemoryProvider(values: [
                "api.endpoint": "https://api.production.com",
                "api.timeout": 30
            ])
        ])
        self.readerReference = ConfigurationReaderReference(config)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .configurationReader(readerReference)
                .configurationContext(["region": .string("us-east")])
        }
    }
}
```

### Declaring and Using Configuration in Views

Declare entries on `ConfigurationValues` and consume them with key paths:

```swift
import SwiftUI
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry("api.endpoint", default: "https://api.default.com")
    public var apiEndpoint: ConfigurationKey<String>

    @ConfigurationEntry("api.timeout", default: 30)
    public var apiTimeout: ConfigurationKey<Int>
}

struct ContentView: View {
    @Configuration(\.apiEndpoint) var apiEndpoint
    @Configuration(\.apiTimeout) var timeout

    var body: some View {
        VStack(spacing: 16) {
            Text("Endpoint: \(apiEndpoint)")
            Text("Timeout: \(timeout)s")
        }
    }
}
```

### Handling Errors and Projection State

Use the projected value (`$`) to inspect lifecycle state, errors, and update times:

```swift
struct ConfigStatusView: View {
    @Configuration(\.apiEndpoint) var endpoint

    var body: some View {
        VStack {
            Text("Endpoint: \(endpoint)")

            switch $endpoint.phase {
            case .initial:
                Text("Using initial default")
            case .live(let value, let updatedAt):
                Text("Live updated: \(updatedAt.formatted())")
            case .failed(let lastValue, let error):
                Text("Error: \(error.localizedDescription) (current: \(lastValue))")
                    .foregroundColor(.red)
            case .unavailable(let error):
                Text("Reader unavailable: \(error == .missingReader ? "Missing Reader" : "Error")")
                    .foregroundColor(.orange)
            }

            if let lastUpdate = $endpoint.lastUpdate {
                Text("Last updated: \(lastUpdate.formatted())")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}
```

## Topics

### Setting Up Your App
- <doc:Defining-Configuration-Keys>

### Declaration and Values
- ``ConfigurationValues``
- ``ConfigurationEntry(_:default:isSecret:binding:)``

### Reading Configuration
- ``Configuration``
- ``ConfigurationProjection``
- ``ConfigurationPhase``

### Environment Integration
- ``ConfigurationReaderReference``
- ``ConfigurationContext``
