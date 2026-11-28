# Defining Configuration Keys

Create type-safe configuration key declarations for your application.

## Overview

In SwiftUIConfiguration, configuration entries are declared on `ConfigurationValues` using the
`@ConfigurationEntry` macro. The macro preserves the property's typed descriptor initializer in a
stable private peer and exposes that `ConfigurationKey<Value>` through a typed key path. The
declared value type picks the matching initializer, so the value type is written once.

### Declaring Entries with `@ConfigurationEntry`

Extend `ConfigurationValues` and apply the argument-free `@ConfigurationEntry` macro. The
property's initializer declares its upstream key, default and flags:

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

### Supported Value Types

Without any extra argument, a key can hold:

- `String`, `Int`, `Double`, `Bool`, and arrays of them;
- `[UInt8]` and `[[UInt8]]`;
- a raw-value enum whose `RawValue` is `String` or `Int`;
- a type conforming to `ExpressibleByConfigString` or `ExpressibleByConfigInt`, such as `URL`,
  `UUID`, `Date` or `Duration`;
- an optional of any of the above.

Any other type takes a `parse:` closure (see below).

### Optional Configuration Values

Optional configuration entries encode optionality directly in the `ConfigurationKey<T?>`
type. Give one no `default:` at all, and an absent key reads as `nil` from the very first emission:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    public var optionalKey: ConfigurationKey<String?> = .init("api.optionalKey")
}
```

A missing key reads as `nil`. For a non-optional value, declare a `default:` instead.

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

### Converted Values

A raw-value enum and a standard type such as `URL` need no extra argument:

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

An unknown raw value (say, `"qa"` for `ServerEnvironment`) is a conversion failure: `phase`
becomes `.failed` and the last good value stays.

Use `parse:` for any other conversion. The closure's parameter type (`String` or `Int`) decides
which raw value is read:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    public var retryDelay: ConfigurationKey<Duration> = .init(
        "api.retryDelayMilliseconds",
        default: .seconds(2),
        parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
    )

    @ConfigurationEntry
    public var launchDate: ConfigurationKey<Date?> = .init(
        "app.launchDate",
        parse: Date.ISO8601FormatStyle.iso8601.parse
    )
}
```

`parse:` also settles a type that matches two automatic conversions, for example an `Int` enum
that is also `ExpressibleByConfigInt`. Swift cannot choose between them, so name the one you
want:

```swift
extension ConfigurationValues {
    @ConfigurationEntry
    public var mode: ConfigurationKey<Mode> = .init(
        "app.mode",
        default: .compact,
        parse: { (raw: Int) in
            guard let mode = Mode(rawValue: raw) else { throw ModeError.unknown(raw) }
            return mode
        }
    )
}
```

For a watch that `parse:` cannot express, create a ``ConfigurationValueBinding`` with
``ConfigurationValueBinding/init(watch:)`` and pass it as `binding:`.

## Topics

### Declarations
- ``ConfigurationValues``
- ``ConfigurationEntry()``

### Types
- ``ConfigurationKey``
- ``ConfigurationValueBinding``
