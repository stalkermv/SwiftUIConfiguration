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

## Parsing Strategies

Standard types already convert themselves. `String`, `Int`, `Double`, `Bool`, their arrays, and
every type conforming to `ExpressibleByConfigString`, `ExpressibleByConfigInt`, or
`RawRepresentable` whose `RawValue` is `String` or `Int` — including `URL`, `UUID`, `Date`,
`Duration` and `FilePath` — need no extra declaration. A strategy is for the rest: when the raw
value needs something a standard converter will not do.

```swift
struct MillisecondsAsDuration: ConfigurationParseStrategy {
    func parse(_ input: Int) throws -> Duration {
        guard 1...60_000 ~= input else { throw DelayError.outOfRange(input) }
        return .milliseconds(input)
    }
}

enum DelayError: Error {
    case outOfRange(Int)
}

extension ConfigurationValues {
    @ConfigurationEntry
    var retryDelay: ConfigurationKey<Duration> = .init(
        "api.retryDelay",
        default: .seconds(2),
        strategy: MillisecondsAsDuration()
    )
}
```

A Foundation `ParseStrategy` goes straight in, with no wrapper type of yours:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    var launchDate: ConfigurationKey<Date> = .init(
        "app.launchDate",
        default: Date(timeIntervalSince1970: 0),
        parseStrategy: Date.ISO8601FormatStyle.iso8601
    )
}
```

`Output` need only be `Sendable`. It is not required to be `Equatable` or `Codable`, so a
strategy can produce a value richer than the library could otherwise compare.

### Runtime behavior

- An ordinary parse error belongs to one emission: the projection keeps its last good value and
  its `lastUpdate`, moves `phase` to `.failed`, and the same subscription keeps reading. A later
  valid value recovers without any re-subscription.
- A `CancellationError` from the parser ends the watch quietly, releasing the subscription with
  no failure published.
- `parse(_:)` is synchronous and bounded. Do not perform I/O or block inside it.
- For `isSecret: true` keys, a parser's own error is replaced with an opaque one that retains no
  input, default, key or underlying error, because such an error may carry the raw value in its
  text. Reader, provider and reporter failures are upstream's and are not sanitized here.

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

### Parsing Strategies
- ``ConfigurationParseStrategy``
- ``ConfigurationKey``

### Quick Start
- <doc:Getting-Started>
- <doc:Defining-Configuration-Keys>
- <doc:Testing-Configuration-Providers>

### Descriptors and Bindings
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
- ``ConfigurationYield``

### Environment Integration
- ``ConfigurationReaderReference``
- ``ConfigurationContext``

### Testing and Validation
- <doc:Testing-Configuration-Providers>
