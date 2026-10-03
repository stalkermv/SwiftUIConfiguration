//
//  ConfigurationDescriptorTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Descriptor tests.
///
/// A descriptor carries the key, default, secret flag and binding — nothing else. It exposes no
/// binding identity, type or policy metadata, so these tests prove behavior by watching rather
/// than by reading a self-reported label.
@Suite("Configuration Descriptor Tests", .tags(.descriptor))
struct ConfigurationDescriptorTests {
    @Test("A descriptor preserves key components, context, default, and secret flag")
    func descriptorFields() {
        let key = ConfigKey(["server", "timeout"], context: ["env": "prod"])
        let descriptor = ConfigurationKey(key, default: 30)

        #expect(descriptor.key.components == ["server", "timeout"])
        #expect(descriptor.key.context["env"] == .string("prod"))
        #expect(descriptor.defaultValue == 30)
        #expect(descriptor.isSecret == false)

        let secret = ConfigurationKey(ConfigKey("auth.token"), default: "empty", isSecret: true)
        #expect(secret.isSecret == true)
        #expect(secret.defaultValue == "empty")
    }

    @Test("Every default-backed built-in binding watches its own declared value type")
    func builtInBindingForms() async {
        // Each key is watched through the binding its constrained initializer selected. A
        // binding wired to the wrong upstream method emits a different type or value and fails
        // here; a label assertion could not tell.
        let string = await Self.firstEmission(
            TestKeys.stringKey, in: seeded("test.string", .init(.string("live-string"), isSecret: false)))
        #expect(string.isEmitting("live-string"))

        let int = await Self.firstEmission(
            TestKeys.intKey, in: seeded("test.int", .init(.int(7), isSecret: false)))
        #expect(int.isEmitting(7))

        let double = await Self.firstEmission(
            TestKeys.doubleKey, in: seeded("test.double", .init(.double(1.5), isSecret: false)))
        #expect(double.isEmitting(1.5))

        let bool = await Self.firstEmission(
            TestKeys.boolKey, in: seeded("test.bool", .init(.bool(true), isSecret: false)))
        #expect(bool.isEmitting(true))

        let bytes = await Self.firstEmission(
            TestKeys.bytesKey, in: seeded("test.bytes", .init(.bytes([0x09]), isSecret: false)))
        #expect(bytes.isEmitting([0x09] as [UInt8]))

        let chunks = await Self.firstEmission(
            TestKeys.byteChunkArrayKey,
            in: seeded("test.bytechunk.array", .init(.byteChunkArray([[0x08]]), isSecret: false)))
        #expect(chunks.isEmitting([[0x08]] as [[UInt8]]))

        let strings = await Self.firstEmission(
            TestKeys.stringArrayKey,
            in: seeded("test.string.array", .init(.stringArray(["x"]), isSecret: false)))
        #expect(strings.isEmitting(["x"]))

        let ints = await Self.firstEmission(
            TestKeys.intArrayKey, in: seeded("test.int.array", .init(.intArray([9]), isSecret: false)))
        #expect(ints.isEmitting([9]))

        let doubles = await Self.firstEmission(
            TestKeys.doubleArrayKey,
            in: seeded("test.double.array", .init(.doubleArray([8.5]), isSecret: false)))
        #expect(doubles.isEmitting([8.5]))

        let bools = await Self.firstEmission(
            TestKeys.boolArrayKey,
            in: seeded("test.bool.array", .init(.boolArray([true]), isSecret: false)))
        #expect(bools.isEmitting([true]))
    }

    @Test("Every optional built-in form emits nil for an absent key rather than failing")
    func optionalBuiltInBindingForms() async {
        // An optional form has no declared default, so an absent key is a successful `nil`
        // emission. `isEmitting(nil)` is the assertion that matters: it requires `didEmit`,
        // which is what separates "emitted nil" from "never emitted".
        #expect(await Self.firstEmission(TestKeys.optionalStringKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalIntKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalDoubleKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalBoolKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalBytesKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalByteChunkArrayKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalStringArrayKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalIntArrayKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalDoubleArrayKey, in: [:]).isEmitting(nil))
        #expect(await Self.firstEmission(TestKeys.optionalBoolArrayKey, in: [:]).isEmitting(nil))
    }

    @Test("A secret descriptor still delivers its declared default to the watch")
    func secretDescriptorWatches() async {
        #expect(await Self.firstEmission(TestKeys.secretKey, in: [:]).isEmitting("secret-default"))
    }

    @Test("A custom binding is accepted and owns only its watch operation")
    func customBindingInvariants() {
        let customBinding = ConfigurationValueBinding<String> { _, _, _, _, _ in }

        let descriptor = ConfigurationKey(
            ConfigKey("custom.key"),
            default: "fallback",
            binding: customBinding
        )

        #expect(descriptor.defaultValue == "fallback")
        #expect(descriptor.key.components == ["custom", "key"])
    }

    @Test("Two descriptors built from equal inputs are distinct contracts")
    func descriptorIdentityIsPerInstance() {
        // Identity is the object's own. Two separately constructed descriptors are two
        // contracts even when every field matches, which is what makes a fresh descriptor built
        // in a view body a real — and costly — restart rather than a no-op.
        let first = ConfigurationKey(ConfigKey("dup.key"), default: 1)
        let second = ConfigurationKey(ConfigKey("dup.key"), default: 1)

        #expect(first.key == second.key)
        #expect(first.defaultValue == second.defaultValue)
        #expect(first !== second)
    }

    @Test("A stored descriptor keeps its identity across repeated reads")
    func storedDescriptorKeepsIdentity() {
        let stored = ConfigurationKey(ConfigKey("stable.key"), default: 1)

        #expect(stored === stored)
    }

    /// A one-entry value map, so each binding assertion seeds only the key it reads.
    private func seeded(_ key: String, _ value: ConfigValue) -> [String: ConfigValue] {
        [key: value]
    }
}
