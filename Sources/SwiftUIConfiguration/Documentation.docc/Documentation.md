# ``SwiftUIConfiguration``

SwiftUI integration for Apple's Swift Configuration library.

## Overview

SwiftUIConfiguration brings the power of [swift-configuration](https://github.com/apple/swift-configuration) 1.2.1 and newer to SwiftUI applications. It provides a macro-first declaration syntax and a declarative `@Configuration` property wrapper that connects `ConfigurationValues` key paths and typed `ConfigurationKey` descriptors to `ConfigReader` through the SwiftUI environment.

### Quick Start

Declare your configuration entries on `ConfigurationValues`:

```swift
import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    public var apiTimeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)

    @ConfigurationEntry
    public var apiEndpoint: ConfigurationKey<URL> = .init(
        "api.endpoint",
        default: URL(string: "https://api.example.com")!,
        binding: .string(as: URL.self)
    )
}
```

Inject a configuration reader into your SwiftUI scene or view tree:

```swift
import SwiftUI
import Configuration
import SwiftUIConfiguration

@main
struct MyApp: App {
    let readerRef = ConfigurationReaderReference(
        ConfigReader(providers: [
            EnvironmentVariablesProvider(),
            InMemoryProvider(values: [
                "api.endpoint": "https://api.production.com",
                "api.timeout": 30
            ])
        ])
    )

    var body: some Scene {
        WindowGroup {
            ContentView()
                .configurationReader(readerRef)
                .configurationContext(["tier": .string("production")])
        }
    }
}
```

Read configuration values in views using key paths:

```swift
struct ContentView: View {
    @Configuration(\.apiEndpoint) var endpoint
    @Configuration(\.apiTimeout) var timeout

    var body: some View {
        VStack {
            Text("API: \(endpoint.absoluteString)")
            Text("Timeout: \(timeout)s")
        }
    }
}
```

## Topics

### Essentials
- <doc:Getting-Started>
- <doc:Defining-Configuration-Keys>

### Declaration and Values
- ``ConfigurationValues``
- ``ConfigurationEntry()``

### Property Wrapper
- ``Configuration``
- ``ConfigurationProjection``
- ``ConfigurationPhase``
- ``ConfigurationAvailabilityError``

### Descriptors and Bindings
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
- ``ConfigurationYield``

### Environment Integration
- ``ConfigurationReaderReference``
- ``ConfigurationContext``

### Testing and Validation
- <doc:Testing-Configuration-Providers>
