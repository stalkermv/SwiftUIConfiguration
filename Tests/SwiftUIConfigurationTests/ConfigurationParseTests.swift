//
//  ConfigurationParseTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// `parse:` keys: string and integer inputs, Foundation parsers, optional keys, failure and
/// recovery, secret masking and the quiet stop on `CancellationError`.
@Suite("Configuration Parse Tests", .tags(.descriptor))
struct ConfigurationParseTests {
    struct TooLong: Error, CustomStringConvertible {
        let input: String
        var description: String { "too long: \(input)" }
    }

    static let shortName = ConfigurationKey<String>(
        "parse.shortName",
        default: "none",
        parse: { (raw: String) in
            guard raw.count <= 5 else { throw TooLong(input: raw) }
            return raw.uppercased()
        }
    )

    static let retryDelay = ConfigurationKey<Duration>(
        "parse.retryDelay",
        default: .seconds(2),
        parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
    )

    static let launchDate = ConfigurationKey<Date>(
        "parse.launchDate",
        default: .distantPast,
        parse: Date.ISO8601FormatStyle.iso8601.parse
    )

    static let optionalLaunchDate = ConfigurationKey<Date?>(
        "parse.optionalLaunchDate",
        parse: Date.ISO8601FormatStyle.iso8601.parse
    )

    static let optionalRetryDelay = ConfigurationKey<Duration?>(
        "parse.optionalRetryDelay",
        parse: { (milliseconds: Int) in .milliseconds(milliseconds) }
    )

    static let secretToken = ConfigurationKey<String>(
        "parse.secretToken",
        default: "none",
        isSecret: true,
        parse: { (raw: String) in throw TooLong(input: raw) }
    )

    @Test("A string parser converts the raw value")
    func stringParser() async {
        let values = ["parse.shortName": ConfigValue(.string("abc"), isSecret: false)]
        #expect(await ParseEmissions.first(Self.shortName, in: values).isSuccess("ABC"))
    }

    @Test("An integer parser converts the raw value")
    func intParser() async {
        let values = ["parse.retryDelay": ConfigValue(.int(750), isSecret: false)]
        #expect(await ParseEmissions.first(Self.retryDelay, in: values).isSuccess(.milliseconds(750)))
    }

    @Test("A Foundation parse strategy can be passed directly")
    func foundationParser() async throws {
        let values = ["parse.launchDate": ConfigValue(.string("2026-01-02T03:04:05Z"), isSecret: false)]
        let expected = try Date.ISO8601FormatStyle.iso8601.parse("2026-01-02T03:04:05Z")
        #expect(await ParseEmissions.first(Self.launchDate, in: values).isSuccess(expected))

        let invalid = ["parse.launchDate": ConfigValue(.string("yesterday"), isSecret: false)]
        #expect(await ParseEmissions.first(Self.launchDate, in: invalid).failure != nil)
    }

    @Test("A missing key emits the declared default, or nil for an optional key")
    func absence() async {
        #expect(await ParseEmissions.first(Self.shortName, in: [:]).isSuccess("none"))
        #expect(await ParseEmissions.first(Self.retryDelay, in: [:]).isSuccess(.seconds(2)))
        #expect(await ParseEmissions.first(Self.optionalLaunchDate, in: [:]).isSuccess(nil))
        #expect(await ParseEmissions.first(Self.optionalRetryDelay, in: [:]).isSuccess(nil))
        #expect(Self.optionalLaunchDate.defaultValue == nil)
    }

    @Test("An optional parser wraps a present value")
    func optionalPresent() async {
        let values = ["parse.optionalRetryDelay": ConfigValue(.int(5), isSecret: false)]
        #expect(
            await ParseEmissions.first(Self.optionalRetryDelay, in: values).isSuccess(.milliseconds(5))
        )
    }

    @Test("A non-secret parse failure keeps the parser's own error")
    func nonSecretFailure() async throws {
        let values = ["parse.shortName": ConfigValue(.string("much-too-long"), isSecret: false)]
        let error = try #require(await ParseEmissions.first(Self.shortName, in: values).failure)
        #expect((error as? TooLong)?.input == "much-too-long")
    }

    @Test("A secret parse failure reports a masked error")
    func secretFailureIsMasked() async throws {
        let values = ["parse.secretToken": ConfigValue(.string("s3cr3t-value"), isSecret: true)]
        let error = try #require(await ParseEmissions.first(Self.secretToken, in: values).failure)
        #expect(error is SecretParseError)
        #expect(!String(describing: error).contains("s3cr3t-value"))
        #expect(!String(reflecting: error).contains("s3cr3t-value"))
        #expect(!error.localizedDescription.contains("s3cr3t-value"))
    }

    @Test("A failure keeps the watch alive and a later valid value recovers")
    func failureThenRecovery() async throws {
        let key = AbsoluteConfigKey(stringLiteral: "parse.shortName")
        let provider = MutableInMemoryProvider(initialValues: [
            key: ConfigValue(.string("much-too-long"), isSecret: false)
        ])
        let recorder = ParseEmissions<String>()
        let task = recorder.watch(Self.shortName, reader: ConfigReader(provider: provider))
        defer { task.cancel() }

        #expect(await recorder.wait(count: 1))
        provider.setValue(ConfigValue(.string("ok"), isSecret: false), forKey: key)
        #expect(await recorder.wait(count: 2))

        let results = await recorder.results
        #expect(results.first?.failure != nil)
        #expect(results.last?.isSuccess("OK") == true)
    }

    @Test("A parser that throws CancellationError ends the watch without a failure")
    func cancellationStopsQuietly() async throws {
        let key = ConfigurationKey<String>(
            "parse.stop",
            default: "none",
            parse: { (raw: String) in
                guard raw != "stop" else { throw CancellationError() }
                return raw
            }
        )
        let values = ["parse.stop": ConfigValue(.string("stop"), isSecret: false)]
        let recorder = ParseEmissions<String>()
        let task = recorder.watch(key, reader: TestHelpers.createConfigReader(values: values))

        // The watch returns on its own: no cancel from the test, no emission recorded.
        try await task.value
        #expect(await recorder.results.isEmpty)
    }

    @Test("A failed emission keeps the last good value in the projection")
    @MainActor
    func failedPhaseKeepsValue() {
        let storage = ConfigurationStorage(defaultValue: "declared")
        storage.apply(.success("good"))
        let goodUpdate = storage.projection.lastUpdate

        storage.apply(.failure(TooLong(input: "x")))

        #expect(storage.projection.value == "good")
        #expect(storage.projection.lastUpdate == goodUpdate)
        #expect(storage.projection.error is TooLong)
        guard case .failed = storage.projection.phase else {
            Issue.record("Expected the failed phase")
            return
        }
    }
}

/// Records the results a descriptor's binding reports.
actor ParseEmissions<Value: Sendable> {
    private(set) var results: [ParseResult<Value>] = []

    func record(_ result: Result<Value, any Error>) {
        results.append(ParseResult(result: result))
    }

    /// Starts the descriptor's own binding against `reader`.
    nonisolated func watch(_ descriptor: ConfigurationKey<Value>, reader: ConfigReader) -> Task<Void, any Error> {
        Task {
            try await descriptor.binding.watch(
                reader,
                descriptor.key,
                descriptor.isSecret,
                descriptor.defaultValue
            ) { result in
                await self.record(result)
            }
        }
    }

    /// Waits, with a bounded deadline, until at least `count` results have arrived.
    func wait(count: Int) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while results.count < count && ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        return results.count >= count
    }

    /// Runs a descriptor against an in-memory reader and returns its first result.
    static func first(
        _ descriptor: ConfigurationKey<Value>,
        in values: [String: ConfigValue]
    ) async -> ParseResult<Value> {
        let recorder = ParseEmissions<Value>()
        let task = recorder.watch(descriptor, reader: TestHelpers.createConfigReader(values: values))
        defer { task.cancel() }
        guard await recorder.wait(count: 1), let first = await recorder.results.first else {
            return ParseResult(result: .failure(NoEmission()))
        }
        return first
    }

    struct NoEmission: Error {}
}

/// One reported result, with helpers for assertions.
struct ParseResult<Value: Sendable>: Sendable {
    let result: Result<Value, any Error>

    var failure: (any Error)? {
        if case .failure(let error) = result { return error }
        return nil
    }

    func isSuccess(_ expected: Value) -> Bool where Value: Equatable {
        if case .success(let value) = result { return value == expected }
        return false
    }
}
