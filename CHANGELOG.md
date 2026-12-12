# Changelog

All notable changes to this project are documented in this file.

## Unreleased

First tagged release, planned as 0.1.0. It replaces the untagged prototype previously on `main`.

### Added

- `@ConfigurationEntry` macro for declaring typed entries on `ConfigurationValues`. The property's type and initializer carry the key, the default and the secret flag.
- `@Configuration(\.entry)` property wrapper. It shows the declared default immediately, follows live updates and exposes `phase`, `error` and `lastUpdate` through its projected value.
- `ConfigurationValue`, implemented by `String`, `Int`, `Double`, `Bool`, arrays of them, `[UInt8]`, `[[UInt8]]`, `URL`, `UUID`, `Date` and `Duration`. Raw-value enums and `ExpressibleByConfigString` / `ExpressibleByConfigInt` types conform with one line. Every key can also be optional. `Date` reads an ISO 8601 string on every supported swift-configuration version; version 1.6 also converts timestamps, which made the conformance ambiguous.
- `parse:` initializers for any other value, reading any `ConfigurationValue` as input. Foundation parse strategies can be passed as their `parse` method.
- `ConfigurationReaderReference`, `View.configurationReader(_:)` and `View.configurationContext(_:)`.
- `SwiftUIConfigurationTesting` product with `ConfigurationTestFixture` and `ProviderCompatibilityTest`.

### Behavior

- A missing key reports the declared default (`nil` for an optional entry) as a live value.
- A value that cannot be converted reports `.failed` and keeps the last good value; a later valid value recovers. Errors for secret entries never contain the raw value.
- Without a reader in the environment an entry reports `.missingReader` and starts no watch.

### Changed since the prototype

- `ConfigurationKey` is a final class; subscriptions are matched by descriptor identity, so each descriptor needs one stable owner.
- `@ConfigurationEntry` takes no arguments, and `@Configuration` is created from a key path only.
- Requires Swift 6.2 and swift-configuration 1.2.1 or newer. The macro target accepts swift-syntax from 600.0.0 up to, but not including, 700.0.0.
