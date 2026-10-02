# Changelog

All notable changes to SwiftUIConfiguration will be documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Added
- `@ConfigurationEntry` macro for declaring type-safe configuration keys on `ConfigurationValues` with compile-time binding inference.
- Built-in reader witnesses for standard types (`String`, `Int`, `Double`, `Bool`), arrays, byte chunks (`[UInt8]`, `[[UInt8]]`), and optional variants.
- Conversion binding support for `ExpressibleByConfigString`, `ExpressibleByConfigInt`, and `RawRepresentable` types.
- `@Configuration` dynamic property wrapper with `@MainActor` serialized storage, identity deduplication, and atomic lifecycle phase projection.
- Explicit `missingReader` availability error policy retaining fallback values safely without crashing.
- `SwiftUIConfigurationTesting` opt-in test library providing `ConfigurationTestFixture` and `ProviderCompatibilityTest`.
- Validated external adapter packages for Firebase Remote Config (`SwiftUIConfigurationFirebase`) and OpenFeature (`SwiftUIConfigurationOpenFeature`).
- Strict concurrency enforcement (`-Xswiftc -strict-concurrency=complete`) across all targets and CI workflows.
- Clean DocC documentation catalog with zero build warnings.

### Changed
- Migrated tools-version and CI toolchain to Swift 6.2.
- Transitioned primary installation workflow to local path dependencies (`.package(path: "../SwiftUIConfiguration")`).
- Replaced protocol-based `ConfigurationKey` declarations with `@ConfigurationEntry` and struct-based `ConfigurationKey<Value>` descriptors.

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

