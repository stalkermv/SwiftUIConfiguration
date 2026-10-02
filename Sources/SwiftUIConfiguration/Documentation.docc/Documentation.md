# ``SwiftUIConfiguration``

SwiftUI integration for Apple's Swift Configuration library.

## Overview

SwiftUIConfiguration brings the power of [swift-configuration](https://github.com/apple/swift-configuration) 1.2.0 to SwiftUI applications. It provides a macro-first declaration syntax and a declarative `@Configuration` property wrapper that connects `ConfigurationValues` key paths and typed `ConfigurationKey` descriptors to `ConfigReader` through the SwiftUI environment.

### Quick Start

Declare your configuration entries on `ConfigurationValues`:

```swift
import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry("api.timeout", default: 30)
    public var apiTimeout: ConfigurationKey<Int>

    @ConfigurationEntry(
        "api.endpoint",
        default: URL(string: "https://api.example.com")!,
        binding: SwiftUIConfiguration.ConfigurationBindings.string(as: URL.self)
    )
    public var apiEndpoint: ConfigurationKey<URL>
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
- ``ConfigurationEntry(_:default:isSecret:binding:)``

### Property Wrapper
- ``Configuration``
- ``ConfigurationProjection``
- ``ConfigurationPhase``
- ``ConfigurationAvailabilityError``

### Descriptors and Bindings
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
- ``ConfigurationBindings``
- ``ConfigurationValuePolicy``
- ``ConfigurationYield``

### Environment Integration
- ``ConfigurationReaderReference``
- ``ConfigurationContext``

### Testing and Validation
- <doc:Testing-Configuration-Providers>
