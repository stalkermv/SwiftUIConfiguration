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
        default: URL(string: "https://api.example.com")!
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

## Converting Values

A key can hold any ``ConfigurationValue``: `String`, `Int`, `Double`, `Bool`, arrays of them,
`[UInt8]`, `[[UInt8]]`, `URL`, `UUID`, `Date`, `Duration`, and optionals of all of these.
Raw-value enums and `ExpressibleByConfigString` / `ExpressibleByConfigInt` types conform with
one line:

```swift
enum Mode: String, ConfigurationValue {
    case compact, expanded
}
```

For anything else, pass a `parse:` closure. Its parameter type (any ``ConfigurationValue``, such
as `String`, `Int`, `Double` or `[String]`) chooses the raw value that is read. Always write the
parameter type out: in `{ .milliseconds($0) }` Swift may pick `Double` and then an integer value
does not match.

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    var retryDelay: ConfigurationKey<Duration> = .init(
        "api.retryDelayMilliseconds",
        default: .seconds(2),
        parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
    )

    @ConfigurationEntry
    var launchDate: ConfigurationKey<Date> = .init(
        "app.launchDate",
        default: .distantPast,
        parse: Date.ISO8601FormatStyle.iso8601.parse
    )
}
```

A Foundation parse strategy is passed as its `parse` method. The value only needs to be
`Sendable`; it does not have to be `Equatable` or `Codable`.

### Runtime behavior

- A missing key emits the declared default (`nil` for an optional key) as a normal live value.
- A value that cannot be converted (a parser throws, or a raw value has no matching case) moves
  `phase` to `.failed`. The projection keeps its last good value and `lastUpdate`, and the
  subscription keeps reading, so a later valid value recovers.
- A parser that throws `CancellationError` ends the watch quietly, with no failure published.
- `parse` runs synchronously for every emission. Keep it fast and free of I/O.
- For `isSecret: true` keys, conversion errors are replaced with an opaque error that carries no
  raw value. Reader and provider failures come from upstream and are reported as they are.

## Topics

### Essentials
- <doc:GettingStarted>
- <doc:DefiningConfigurationKeys>
- <doc:TestingConfigurationProviders>

### Declaration and Values
- ``ConfigurationValues``
- ``ConfigurationEntry()``

### Property Wrapper
- ``Configuration``
- ``ConfigurationProjection``
- ``ConfigurationPhase``

### Descriptors
- ``ConfigurationKey``
- ``ConfigurationValue``
- ``ConfigurationArrayElement``
- ``ConfigurationYield``

### Environment Integration
- ``ConfigurationReaderReference``
- ``ConfigurationContext``
