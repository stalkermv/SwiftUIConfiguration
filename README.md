# SwiftUIConfiguration

[![Tests](https://github.com/stalkermv/SwiftUIConfiguration/actions/workflows/tests.yml/badge.svg)](https://github.com/stalkermv/SwiftUIConfiguration/actions/workflows/tests.yml)
[![Swift 6.2+](https://img.shields.io/badge/Swift-6.2+-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/platforms-macOS%20%7C%20iOS%20%7C%20tvOS%20%7C%20watchOS%20%7C%20visionOS-lightgrey.svg)](https://developer.apple.com)

SwiftUI integration for Apple's [Swift Configuration](https://github.com/apple/swift-configuration).
Declare typed configuration entries once, read them in views with `@Configuration`, and get live
updates from any `ConfigReader`.

## Requirements

- Swift 6.2+
- iOS 18 / macOS 15 / tvOS 18 / watchOS 11 / visionOS 2
- [swift-configuration](https://github.com/apple/swift-configuration) 1.2.1+

## Installation

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/stalkermv/SwiftUIConfiguration.git", from: "0.1.0")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "SwiftUIConfiguration", package: "SwiftUIConfiguration")
        ]
    )
]
```

`SwiftUIConfiguration` re-exports Apple's `Configuration` module, so `ConfigReader`, `ConfigKey`
and the providers are available without a separate import.

The package also has a test helper product, `SwiftUIConfigurationTesting` (see
[Testing](#testing)). To use optional swift-configuration features such as YAML files, add
`swift-configuration` to your package with the traits you need.

## Usage

### 1. Declare entries

```swift
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    var apiTimeout: ConfigurationKey<Int> = .init("api.timeout", default: 30)

    @ConfigurationEntry
    var apiEndpoint: ConfigurationKey<URL> = .init(
        "api.endpoint",
        default: URL(string: "https://api.example.com")!
    )

    // An optional entry has no default. A missing key reads as nil.
    @ConfigurationEntry
    var experimentalFeature: ConfigurationKey<Bool?> = .init("features.experimental")

    @ConfigurationEntry
    var apiKey: ConfigurationKey<String> = .init("api.key", default: "", isSecret: true)
}
```

Subscriptions are matched by descriptor identity, so each `ConfigurationKey` needs a single
stable owner: a `@ConfigurationEntry` property (or a `static let`), never a key created inside
`body`.

### 2. Provide a reader

```swift
@main
struct MyApp: App {
    let reader = ConfigurationReaderReference(
        ConfigReader(providers: [
            EnvironmentVariablesProvider(),
            InMemoryProvider(values: ["api.timeout": 15])
        ])
    )

    var body: some Scene {
        WindowGroup {
            ContentView()
                .configurationReader(reader)
                .configurationContext(["environment": .string("production")])
        }
    }
}
```

Keep the `ConfigurationReaderReference` alive for as long as the views should stay subscribed,
for example as a property of the app.

### 3. Read values in views

```swift
struct ContentView: View {
    @Configuration(\.apiEndpoint) private var endpoint
    @Configuration(\.apiTimeout) private var timeout

    var body: some View {
        Text("\(endpoint.absoluteString), timeout \(timeout)s")
    }
}
```

The view shows the declared default right away and updates whenever the reader reports a new
value.

## Converting Values

A key can hold `String`, `Int`, `Double`, `Bool`, arrays of them, `[UInt8]`, `[[UInt8]]`, `URL`,
`UUID`, `Date`, `Duration`, and optionals of all of these. Raw-value enums and types that conform
to `ExpressibleByConfigString` or `ExpressibleByConfigInt` need one line, `ConfigurationValue`:

```swift
enum Mode: String, ConfigurationValue {
    case compact, expanded
}

extension ConfigurationValues {
    @ConfigurationEntry
    var mode: ConfigurationKey<Mode> = .init("app.mode", default: .compact)
}
```

For anything else, pass a `parse:` closure. Its parameter type (`String`, `Int`, `Double`,
`[String]`, ...) chooses which raw value is read, so always write it out. A Foundation parse
strategy can be passed as its `parse` method:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    var retryDelay: ConfigurationKey<Duration> = .init(
        "api.retryDelayMilliseconds",
        default: .seconds(2),
        parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
    )

    @ConfigurationEntry
    var launchDate: ConfigurationKey<Date?> = .init(
        "app.launchDate",
        parse: Date.ISO8601FormatStyle.iso8601.parse
    )
}
```

Without the annotation, `{ .milliseconds($0) }` would read a `Double`, and an integer value would
not match.

`parse:` is also how you handle a type that is both a raw-value enum and `ExpressibleByConfigInt`
(or `ExpressibleByConfigString`): such a type cannot be marked `ConfigurationValue`, so name the
conversion you want.

If a value cannot be converted (the parser throws, or a raw value has no matching case), the
entry keeps its last good value and its phase becomes `.failed`; a later valid value recovers.
For secret entries the error never contains the raw value.

## Phase and Errors

The projected value (`$name`) exposes the current `phase`, `error` and `lastUpdate`:

```swift
struct StatusView: View {
    @Configuration(\.apiTimeout) private var timeout

    var body: some View {
        switch $timeout.phase {
        case .initial:
            Text("Default: \(timeout)s")
        case .live:
            Text("Timeout: \(timeout)s")
        case .failed(let error):
            Text("Keeping \(timeout)s: \(error.localizedDescription)")
        case .missingReader:
            Text("No configuration reader in the environment")
        }
    }
}
```

Without a reader in the environment, an entry shows its declared default, reports
`.missingReader` and starts no watch.

## Naming

The `@Configuration` property wrapper shadows the upstream `Configuration` module name, so in a
file that imports `SwiftUIConfiguration` write `ConfigReader`, not `Configuration.ConfigReader`.
`ConfigurationKey` is this package's typed entry; it wraps the upstream `ConfigKey`.

## Testing

Add `SwiftUIConfigurationTesting` to your test target:

```swift
.testTarget(
    name: "YourAppTests",
    dependencies: [
        "YourApp",
        .product(name: "SwiftUIConfigurationTesting", package: "SwiftUIConfiguration")
    ]
)
```

`ConfigurationTestFixture` wraps a mutable in-memory provider and a reader reference. Install it
on a view (in a preview or a test host) and change values while the view is running:

```swift
let fixture = ConfigurationTestFixture(initialValues: [
    "api.timeout": ConfigValue(.int(60), isSecret: false)
])

#Preview {
    ContentView()
        .configurationTestFixture(fixture)
}

@Test func timeoutUpdates() {
    #expect(fixture.reader.int(forKey: "api.timeout") == 60)
    fixture.setValue(ConfigValue(.int(5), isSecret: false), forKey: "api.timeout")
    #expect(fixture.reader.int(forKey: "api.timeout") == 5)
}
```

`ProviderCompatibilityTest` runs Apple's provider compatibility suite against your own
`ConfigProvider`. See the DocC article "Testing Configuration Providers and Views".

## Adapters

Providers for third-party services live in their own packages. They depend only on
`swift-configuration`, so they work with any `ConfigReader`, and with this package in SwiftUI
apps:

- [SwiftUIConfigurationFirebase](https://github.com/stalkermv/SwiftUIConfigurationFirebase):
  Firebase Remote Config provider. It has no Firebase dependency itself; the
  `SwiftUIConfigurationFirebaseSDK` package connects it to the Firebase iOS SDK (12.17.0+).
- SwiftUIConfigurationOpenFeature: OpenFeature provider for the
  [OpenFeature Swift SDK](https://github.com/open-feature/swift-sdk) 0.7.0+ (not available on
  visionOS).

Providers for Info.plist values and Xcode build settings (`InfoPlistProvider`,
`XcodeConfigProvider`) are coming as separate packages.

## License

MIT. See [LICENSE](LICENSE).
