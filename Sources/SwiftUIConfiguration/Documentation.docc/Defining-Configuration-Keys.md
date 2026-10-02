# Defining Configuration Keys

Create type-safe configuration key declarations for your application.

## Overview

In SwiftUIConfiguration, configuration entries are declared on `ConfigurationValues` using the `@ConfigurationEntry` macro. The macro derives the appropriate `ConfigurationValueBinding` witness from the declared type and produces a `ConfigurationKey<Value>` descriptor that is consumed with a typed key path.

### Declaring Entries with `@ConfigurationEntry`

Extend `ConfigurationValues` and apply `@ConfigurationEntry`:

```swift
import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry("api.endpoint", default: "https://api.example.com")
    public var apiEndpoint: ConfigurationKey<String>

    @ConfigurationEntry("server.port", default: 8080)
    public var port: ConfigurationKey<Int>

    @ConfigurationEntry("features.betaEnabled", default: false)
    public var betaEnabled: ConfigurationKey<Bool>
}
```

### Binding Inference Matrix

When the `binding:` argument is omitted, `@ConfigurationEntry` automatically infers the built-in reader witness from the declared `ConfigurationKey<T>` type:

| Declared Type `T` | Inferred Binding Witness |
|---|---|
| `String`, `Int`, `Double`, `Bool` | `.string`, `.int`, `.double`, `.bool` |
| `String?`, `Int?`, `Double?`, `Bool?` (or `Optional<T>`) | `.optionalString`, `.optionalInt`, `.optionalDouble`, `.optionalBool` |
| `[String]`, `[Int]`, `[Double]`, `[Bool]` (or `Array<T>`) | `.stringArray`, `.intArray`, `.doubleArray`, `.boolArray` |
| `[String]?`, `[Int]?`, etc. (or `Optional<Array<T>>`) | `.optionalStringArray`, `.optionalIntArray`, etc. |
| `[UInt8]`, `[[UInt8]]` | `.bytes`, `.byteChunkArray` |
| `[UInt8]?`, `[[UInt8]]?` (or `Optional<...>`) | `.optionalBytes`, `.optionalByteChunkArray` |

The syntax-only inference also recognizes module-qualified spellings for standard types, such as `Swift.Bool`, `Swift.String`, `Swift.Int`, `Swift.Double`, `Swift.Optional<String>`, `Swift.Array<String>`, `[Swift.String]`, `[Swift.UInt8]`, and `Swift.Array<Swift.Array<Swift.UInt8>>`.

> **Note:** Array types with optional elements, such as `[String?]` or `[Int?]`, cannot be automatically inferred and require an explicit `binding:` argument.

### Optional Configuration Values

Optional configuration entries encode optionality directly in the `ConfigurationKey<T?>` type with `default: nil`:

```swift
extension ConfigurationValues {
    @ConfigurationEntry("api.optionalKey", default: nil)
    public var optionalKey: ConfigurationKey<String?>
}
```

### Secret Values

Mark sensitive configuration values with `isSecret: true`:

```swift
extension ConfigurationValues {
    @ConfigurationEntry("auth.privateKey", default: "", isSecret: true)
    public var privateKey: ConfigurationKey<String>
}
```

Secret values are:
- Redacted in logs;
- Protected in debugging tools and access reports.

### Custom Bindings and Type Conversions

For types outside the built-in matrix—such as conversions conforming to `ExpressibleByConfigString`, `ExpressibleByConfigInt`, or `RawRepresentable`—supply an explicit `binding:` argument:

```swift
enum ServerEnvironment: String, Sendable {
    case staging
    case production
}

extension ConfigurationValues {
    @ConfigurationEntry(
        "server.environment",
        default: ServerEnvironment.staging,
        binding: SwiftUIConfiguration.ConfigurationBindings.string(as: ServerEnvironment.self)
    )
    public var serverEnvironment: ConfigurationKey<ServerEnvironment>

    @ConfigurationEntry(
        "api.url",
        default: URL(string: "https://example.com")!,
        binding: SwiftUIConfiguration.ConfigurationBindings.string(as: URL.self)
    )
    public var apiURL: ConfigurationKey<URL>
}
```

### Contextual Typing Caveat (`Any?`)

The macro parameter is declared as `default: Any?` to accept arbitrary literals without losing type information in the expanded code. Because `Any?` does not supply contextual type information at the attribute call site, shorthand expressions must include explicit type annotations:

- Use `ServerEnvironment.production` instead of `.production`
- Use `[String]()` or `[] as [String]` instead of `[]` for empty collection literals
- Use qualified binding factories such as `SwiftUIConfiguration.ConfigurationBindings.string(as: URL.self)`

### Manual Descriptor Escape Hatch

For dynamic descriptors, code generators, or custom test harnesses, you can still construct `ConfigurationKey` descriptors directly without using macros:

```swift
let manualKey = ConfigurationKey(
    ConfigKey("api.customEndpoint"),
    default: "https://custom.example.com",
    binding: ConfigurationBindings.string
)
```

## Topics

### Declarations
- ``ConfigurationValues``
- ``ConfigurationEntry(_:default:isSecret:binding:)``

### Types
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
- ``ConfigurationBindings``
- ``ConfigurationValuePolicy``
