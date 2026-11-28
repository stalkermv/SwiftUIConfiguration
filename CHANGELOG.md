# Changelog

All notable changes to SwiftUIConfiguration will be documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

First tagged release, planned as 0.1.0. It replaces the untagged prototype previously on `main`.

### Added
- `@ConfigurationEntry` macro for declaring type-safe configuration keys on `ConfigurationValues`. The macro takes no arguments: the property's declared type and initializer carry the key, default, secret flag and binding.
- Built-in reader witnesses for standard types (`String`, `Int`, `Double`, `Bool`), arrays, byte chunks (`[UInt8]`, `[[UInt8]]`), and optional variants.
- Conversion binding support for `ExpressibleByConfigString`, `ExpressibleByConfigInt`, and `RawRepresentable` types.
- `@Configuration` dynamic property wrapper with `@MainActor` serialized storage, identity deduplication, and atomic lifecycle phase projection.
- Explicit `missingReader` availability error policy retaining fallback values safely without crashing.
- `SwiftUIConfigurationTesting` opt-in test library providing `ConfigurationTestFixture` and `ProviderCompatibilityTest`.
- Public `InfoPlistProvider` and `XcodeConfigProvider` libraries, backed by a package-only `PropertyListConfiguration` target that holds the shared immutable property-list tree and its decode and lookup path. That target is not a public product.
- Support for iOS 18, macOS 15, tvOS 18, watchOS 11, and visionOS 2.
- Strict concurrency enforcement (`-Xswiftc -strict-concurrency=complete`) across all targets and CI workflows.
- Documentation workflow builds a catalog for each public target.

### Changed
- Tools-version and CI toolchain require Swift 6.2.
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
- Replaced protocol-based `ConfigurationKey` declarations with `@ConfigurationEntry` and final-class `ConfigurationKey<Value>` descriptors.
