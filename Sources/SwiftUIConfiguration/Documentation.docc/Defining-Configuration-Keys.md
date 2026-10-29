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

Optional configuration entries encode optionality directly in the `ConfigurationKey<T?>`
type. Give one no `default:` at all, and an absent key reads as `nil` from the very first emission:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    public var optionalKey: ConfigurationKey<String?> = .init("api.optionalKey")
}
```

There is a reason to keep the two apart. A key that was never configured reports `nil`, because
there is no value to report; a key whose *parser* returned `nil` reports a live value that happens
to be absent. When a strategy's `Output` is itself optional, the lifted key becomes
`ConfigurationKey<T??>`, and those three states stay distinguishable. This is optional lifting
of an optional `Output`; a default-backed key whose `Output` is non-optional gains no extra
layer. The older `default: nil` spelling still compiles but is deprecated.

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

A `RawRepresentable` enum needs no `binding:` when its `RawValue` is `String` or `Int`, and neither
does a standard type — `URL` is already
`ExpressibleByConfigString`, so the declared type selects the converter:

```swift
public enum ServerEnvironment: String, Sendable {
    case staging
    case production
}

extension ConfigurationValues {
    @ConfigurationEntry
    public var serverEnvironment: ConfigurationKey<ServerEnvironment> = .init(
        "server.environment",
        default: .staging
    )

    @ConfigurationEntry
    public var apiURL: ConfigurationKey<URL> = .init(
        "api.url",
        default: URL(string: "https://example.com")!
    )
}
```

Name a `binding:` explicitly when a type qualifies for more than one automatic conversion and
Swift cannot choose between them, or when supplying a custom parser watch or unsupported raw shape.
For example, a type that is both `ExpressibleByConfigInt` and `RawRepresentable` with an `Int` raw
value has two applicable integer conversions:

```swift
public enum Mode: Int, Sendable, ExpressibleByConfigInt {
    case compact = 1
    case expanded = 2

    public init?(configInt: Int) {
        self.init(rawValue: configInt)
    }

    public var configInt: Int { rawValue }
}

extension ConfigurationValues {
    @ConfigurationEntry
    public var mode: ConfigurationKey<Mode> = .init(
        "app.mode",
        default: .compact,
        binding: .int(rawRepresentable: Mode.self)
    )
}
```

The macro does not parse or infer the initializer's spelling. The declaration's
`ConfigurationKey<Value>` type and initializer are checked by Swift together, so normal contextual
typing applies.

### Manual Descriptor Escape Hatch

For dynamic descriptors, code generators, or custom test harnesses, you can still construct `ConfigurationKey` descriptors directly without using macros:

```swift
let manualKey = ConfigurationKey(
    ConfigKey("api.customEndpoint"),
    default: "https://custom.example.com"
)
```

## Topics

### Declarations
- ``ConfigurationValues``
- ``ConfigurationEntry()``

### Types
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
