# Defining Configuration Keys

Create type-safe configuration key declarations for your application.

## Overview

In SwiftUIConfiguration, configuration entries are declared on `ConfigurationValues` using the
`@ConfigurationEntry` macro. The macro preserves the property's typed descriptor initializer in a
stable private peer and exposes that `ConfigurationKey<Value>` through a typed key path. Swift's
type checker selects the appropriate `ConfigurationValueBinding` witness from the initializer and
declared value type.

### Declaring Entries with `@ConfigurationEntry`

Extend `ConfigurationValues` and apply the argument-free `@ConfigurationEntry` macro. The
property's typed initializer is the single declaration of its upstream key, default, flags, and
binding:

```swift
import Foundation
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    public var apiEndpoint: ConfigurationKey<String> = .init(
        "api.endpoint",
        default: "https://api.example.com"
    )

    @ConfigurationEntry
    public var port: ConfigurationKey<Int> = .init("server.port", default: 8080)

    @ConfigurationEntry
    public var betaEnabled: ConfigurationKey<Bool> = .init(
        "features.betaEnabled",
        default: false
    )
}
```

### Built-in Binding Selection

When the `binding:` argument is omitted, the declared `ConfigurationKey<T>` type selects the
built-in reader witness. Swift type-checks the initializer against that declared type, so type
aliases, qualified types, enum shorthand, and empty collection literals keep their normal Swift
context:

| Declared Type `T` | Inferred Binding Witness |
|---|---|
| `String`, `Int`, `Double`, `Bool` | `.string`, `.int`, `.double`, `.bool` |
| `String?`, `Int?`, `Double?`, `Bool?` (or `Optional<T>`) | `.optionalString`, `.optionalInt`, `.optionalDouble`, `.optionalBool` |
| `[String]`, `[Int]`, `[Double]`, `[Bool]` (or `Array<T>`) | `.stringArray`, `.intArray`, `.doubleArray`, `.boolArray` |
| `[String]?`, `[Int]?`, etc. (or `Optional<Array<T>>`) | `.optionalStringArray`, `.optionalIntArray`, etc. |
| `[UInt8]`, `[[UInt8]]` | `.bytes`, `.byteChunkArray` |
| `[UInt8]?`, `[[UInt8]]?` (or `Optional<...>`) | `.optionalBytes`, `.optionalByteChunkArray` |

> **Note:** Array types with optional elements, such as `[String?]` or `[Int?]`, cannot be automatically inferred and require an explicit `binding:` argument.

### Optional Configuration Values

Optional configuration entries encode optionality directly in the `ConfigurationKey<T?>` type with `default: nil`:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    public var optionalKey: ConfigurationKey<String?> = .init(
        "api.optionalKey",
        default: nil
    )
}
```

### Secret Values

Mark sensitive configuration values with `isSecret: true`:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    public var privateKey: ConfigurationKey<String> = .init(
        "auth.privateKey",
        default: "",
        isSecret: true
    )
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
    @ConfigurationEntry
    public var serverEnvironment: ConfigurationKey<ServerEnvironment> = .init(
        "server.environment",
        default: ServerEnvironment.staging,
        binding: .string(rawRepresentable: ServerEnvironment.self)
    )

    @ConfigurationEntry
    public var apiURL: ConfigurationKey<URL> = .init(
        "api.url",
        default: URL(string: "https://example.com")!,
        binding: .string(as: URL.self)
    )
}
```

The macro does not parse or infer the initializer's spelling. The declaration's
`ConfigurationKey<Value>` type and initializer are checked by Swift together, so normal contextual
typing applies. Use an explicit conversion factory when the value is not one of the built-in
reader types; choose `rawRepresentable:` for a `RawRepresentable` enum and `as:` for an
`ExpressibleByConfigString` or `ExpressibleByConfigInt` conversion.

### Manual Descriptor Escape Hatch

For dynamic descriptors, code generators, or custom test harnesses, you can still construct `ConfigurationKey` descriptors directly without using macros:

```swift
let manualKey = ConfigurationKey(
    ConfigKey("api.customEndpoint"),
    default: "https://custom.example.com",
    binding: .string
)
```

## Topics

### Declarations
- ``ConfigurationValues``
- ``ConfigurationEntry()``

### Types
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
