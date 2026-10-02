# Testing Configuration Providers and Views

Use `SwiftUIConfigurationTesting` to validate custom `ConfigProvider` implementations and drive SwiftUI configuration tests deterministically.

## Overview

The `SwiftUIConfigurationTesting` library product provides opt-in test support for two primary tasks:

1. **SwiftUI Lifecycle & Preview Testing**: Use `ConfigurationTestFixture` to seed test values, inject a stable ``ConfigurationReaderReference``, and mutate configuration values dynamically in unit tests and SwiftUI previews without manually wiring readers or environment plumbing.
2. **Provider Compatibility Verification**: Use `ProviderCompatibilityTest` and its comprehensive `ProviderCompatibilityTest.standardValues` dataset to validate custom `ConfigProvider` adapters against Apple's official compatibility test suite.

The product is an opt-in test dependency that depends on upstream `Configuration` and `ConfigurationTesting`. It is not linked into the production `SwiftUIConfiguration` runtime target.

### Adding as a Test Dependency

Add `SwiftUIConfigurationTesting` to your test target's dependencies in `Package.swift`:

```swift
.testTarget(
    name: "MyAppTests",
    dependencies: [
        "MyApp",
        .product(name: "SwiftUIConfigurationTesting", package: "SwiftUIConfiguration")
    ]
)
```

`SwiftUIConfigurationTesting` re-exports upstream `Configuration` types (`ConfigValue`, `ConfigContent`, `AbsoluteConfigKey`, `ConfigProvider`), so your test files can name those types directly without extra import statements.

---

## Driving SwiftUI Views with `ConfigurationTestFixture`

`ConfigurationTestFixture` encapsulates a thread-safe `MutableInMemoryProvider`, a `ConfigReader`, and a `ConfigurationReaderReference` with stable identity.

### Seeding Values and Installing on Views

You can initialize a fixture with dictionary string keys or explicit `AbsoluteConfigKey` instances:

```swift
import SwiftUI
import SwiftUIConfigurationTesting
import Testing

@Suite("Settings View Tests")
struct SettingsViewTests {
    @Test("SettingsView renders feature flags from test fixture")
    @MainActor
    func testSettingsView() {
        let fixture = ConfigurationTestFixture(initialValues: [
            "features.betaAccess": ConfigValue(.bool(true), isSecret: false),
            "api.timeout": ConfigValue(.int(60), isSecret: false)
        ])

        let view = SettingsView()
            .configurationTestFixture(fixture, context: ["env": .string("test")])

        // Verify view setup or execute snapshot assertions
        _ = view
    }
}
```

### Dynamic Updates in Async Tests

`ConfigurationTestFixture` allows changing values dynamically during test execution. Active watchers receive updates immediately:

```swift
@Test("Live configuration updates reflect in test watcher")
func dynamicUpdateTest() async throws {
    let fixture = ConfigurationTestFixture(initialValues: [
        "network.retryCount": ConfigValue(.int(3), isSecret: false)
    ])

    #expect(fixture.reader.int(forKey: "network.retryCount") == 3)

    // Update value dynamically
    fixture.setValue(ConfigValue(.int(5), isSecret: false), forKey: "network.retryCount")
    #expect(fixture.reader.int(forKey: "network.retryCount") == 5)

    // Remove value
    fixture.removeValue(forKey: "network.retryCount")
    #expect(fixture.reader.int(forKey: "network.retryCount") == nil)
}
```

---

## Validating Custom Providers with `ProviderCompatibilityTest`

If you are authoring a custom `ConfigProvider` adapter (such as a database, JSON backend, or daemon connection), you must verify it satisfies the full lifecycle contract defined by `swift-configuration`.

### Running Compatibility Tests

Populate your backend with `ProviderCompatibilityTest.standardValues` and run `ProviderCompatibilityTest`:

```swift
import SwiftUIConfigurationTesting
import Testing

@Suite("Custom Provider Compatibility")
struct CustomProviderTests {
    @Test("Custom provider passes standard compatibility test suite")
    func validateProvider() async throws {
        // Seed your custom provider with the standard dataset
        let provider = MyCustomProvider()
        for (key, value) in ProviderCompatibilityTest.standardValues {
            provider.store(key: key, value: value)
        }

        // Run the complete upstream compatibility suite
        let compatibility = ProviderCompatibilityTest(provider: provider)
        try await compatibility.run()
    }
}
```

`run()` executes Apple's official 5-phase compatibility suite sequentially:
1. Synchronous value lookup (`value(forKey:type:)`)
2. Asynchronous value fetching (`fetchValue(forKey:type:)`)
3. Value stream watching (`watchValue(forKey:type:updatesHandler:)`)
4. Snapshot generation (`snapshot()`)
5. Snapshot watching (`watchSnapshot(updatesHandler:)`)

Value mismatches are recorded as Swift Testing issues via `#expect`; only thrown provider errors or cancellation propagate as throws from `run()`. The method does not catch failures to return a Boolean.

---

## Architectural Scope and Boundaries

- **Upstream Reuse**: `SwiftUIConfigurationTesting` delegates directly to Apple's `ConfigurationTesting.ProviderCompatTest` and `MutableInMemoryProvider`. It does not fork or implement a competing provider protocol.
- **Pure Swift Configuration**: The library does not ship Firebase Remote Config, OpenFeature, or persistence (Core Data / SwiftData) backends. Adapters for third-party services can be implemented as external packages and tested using `ProviderCompatibilityTest`.
- **No Custom Environment Keys**: Fixture installation uses the canonical `ConfigurationReaderReference` and `ConfigurationContext` environment modifiers, ensuring exact parity with production runtime behavior.
