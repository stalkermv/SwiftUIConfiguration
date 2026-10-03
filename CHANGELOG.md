# Changelog

All notable changes to SwiftUIConfiguration will be documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Added
- `@ConfigurationEntry` macro for declaring type-safe configuration keys on `ConfigurationValues`. The macro takes no arguments: the property's declared type and initializer carry the key, default, secret flag and binding.
- Built-in reader witnesses for standard types (`String`, `Int`, `Double`, `Bool`), arrays, byte chunks (`[UInt8]`, `[[UInt8]]`), and optional variants.
- Conversion binding support for `ExpressibleByConfigString`, `ExpressibleByConfigInt`, and `RawRepresentable` types.
- `@Configuration` dynamic property wrapper with `@MainActor` serialized storage, identity deduplication, and atomic lifecycle phase projection.
- Explicit `missingReader` availability error policy retaining fallback values safely without crashing.
- `SwiftUIConfigurationTesting` opt-in test library providing `ConfigurationTestFixture` and `ProviderCompatibilityTest`.
- Package-only `PropertyListConfiguration` target holding the shared immutable property-list tree and its decode and lookup path, used by both public providers. Not a public product.
- Strict concurrency enforcement (`-Xswiftc -strict-concurrency=complete`) across all targets and CI workflows.
- Documentation workflow builds a catalog for each public target.

### Changed
- Migrated tools-version and CI toolchain to Swift 6.2.
- Upstream dependency now uses `from: "1.2.1"`, accepting compatible newer releases.
- `ConfigurationKey<Value>` is now a final class, so descriptor identity is meaningful and a
  subscription is keyed on the descriptor object. Descriptors must be owned stably; one built per
  read restarts the subscription each time.
- Moved binding factories from the standalone `ConfigurationBindings` namespace onto
  `ConfigurationValueBinding` itself, so a binding lives next to the value it produces.
- Removed caller-supplied `id:` from `ConfigurationReaderReference`; identity is the object's own.
- Optional built-in bindings are properties on their optional specialization, coexisting with the
  generic `as:` and `rawRepresentable:` conversion factories.
- Property-list providers freeze their source at construction and share one lookup path, so
  secrecy and decoding cannot differ between a provider and its snapshot.
- Property-list values convert losslessly or fail: out-of-range integers are refused rather than
  wrapped, and integers `Double` cannot represent exactly are rejected rather than rounded.
- Six package traits (`JSON`, `Logging`, `Reloading`, `CommandLineArguments`, `YAML`,
  `PropertyList`) mirror the upstream ones and are forwarded conditionally; only `JSON` is a
  default, and `Reloading` enables `Logging`.
- Transitioned primary installation workflow to local path dependencies (`.package(path: "../SwiftUIConfiguration")`).
- Replaced protocol-based `ConfigurationKey` declarations with `@ConfigurationEntry` and final-class `ConfigurationKey<Value>` descriptors.

## [0.1.0] - 2025-10-02

### Initial Release 🎉

First public release of SwiftUIConfiguration!

#### Added
- `@Configuration` property wrapper for SwiftUI
- `ConfigurationKey` protocol for type-safe keys
- Support for String, Int, Double, Bool types
- Support for Optional types (String?, Int?, etc.)
- Support for Array types ([String], [Int], etc.)
- Projected value with error, loading state, and last update
- `.configurationReader(_:)` view modifier
- Environment integration
- Secret handling with `isSecret` flag
- Comprehensive test suite
- Complete documentation (DocC + README)
- GitHub Actions CI/CD

#### Notes
- Built on Apple's [swift-configuration](https://github.com/apple/swift-configuration)
- Requires Swift 6.2+ and latest OS versions
- MIT Licensed
