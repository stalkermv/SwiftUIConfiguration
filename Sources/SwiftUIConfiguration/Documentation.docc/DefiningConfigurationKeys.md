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

A key can hold any ``ConfigurationValue``:

- `String`, `Int`, `Double`, `Bool`, and arrays of them;
- `[UInt8]` and `[[UInt8]]`;
- `URL`, `UUID`, `Date` and `Duration`;
- a raw-value enum or an `ExpressibleByConfigString` / `ExpressibleByConfigInt` type that you
  mark as `ConfigurationValue` (see below);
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

A standard type such as `URL` needs nothing extra. A raw-value enum (with a `String`, `Int`,
`Double` or `Bool` raw value) or an `ExpressibleByConfigString` / `ExpressibleByConfigInt` type
becomes a ``ConfigurationValue`` with one line:

```swift
public enum ServerEnvironment: String, ConfigurationValue {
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

Use `parse:` for any other conversion. The closure's parameter type (any ``ConfigurationValue``,
such as `String`, `Int`, `Double` or `[String]`) decides which raw value is read. Always write the
parameter type out: in `{ .milliseconds($0) }` Swift may pick `Double`, and then an integer value
does not match and the default is used.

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

A type that is both a raw-value enum and `ExpressibleByConfigInt` (or `ExpressibleByConfigString`)
cannot be marked `ConfigurationValue`, because both conversions apply. Use `parse:` to name the one
you want:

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

For a type that needs its own way of reading, conform it to ``ConfigurationValue`` and implement
`_watch(_:forKey:isSecret:yield:)`.

## Topics

### Declarations
- ``ConfigurationValues``
- ``ConfigurationEntry()``

### Types
- ``ConfigurationKey``
- ``ConfigurationValue``
