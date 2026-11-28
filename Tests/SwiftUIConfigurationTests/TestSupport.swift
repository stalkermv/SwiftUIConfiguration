//
//  TestSupport.swift
//  SwiftUIConfigurationTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import Foundation
import Observation
import Testing

@testable import SwiftUIConfiguration

enum TestMode: String, ConfigurationValue, Equatable {
    case development, staging, production
}

enum TestLevel: Int, ConfigurationValue, Equatable {
    case low = 1, high = 3
}

struct TestName: ExpressibleByConfigString, ConfigurationValue, Equatable {
    let configString: String
    var description: String { configString }
    init?(configString: String) {
        guard !configString.isEmpty else { return nil }
        self.configString = configString
    }
}

struct TestCount: ExpressibleByConfigInt, ConfigurationValue, Equatable {
    let configInt: Int
    var description: String { "\(configInt)" }
    init?(configInt: Int) {
        guard configInt >= 0 else { return nil }
        self.configInt = configInt
    }
}

struct TestError: Error, Equatable {
    let message: String
}

/// The watch closure of a test descriptor.
typealias TestWatch<Value: Sendable> =
    @Sendable (ConfigReader, ConfigKey, Bool, Value, @escaping ConfigurationYield<Value>) async throws -> Void

func makeReader(_ values: [String: ConfigValue]) -> ConfigReader {
    ConfigReader(
        provider: InMemoryProvider(
            values: Dictionary(uniqueKeysWithValues: values.map { (AbsoluteConfigKey(stringLiteral: $0.key), $0.value) })
        )
    )
}

/// Collects the results a descriptor's watch reports, in order.
final class Emissions<Value: Sendable> {
    private var iterator: AsyncStream<Result<Value, any Error>>.Iterator
    let task: Task<Void, any Error>

    init(_ descriptor: ConfigurationKey<Value>, reader: ConfigReader) {
        let (stream, continuation) = AsyncStream<Result<Value, any Error>>.makeStream()
        self.iterator = stream.makeAsyncIterator()
        self.task = Task {
            defer { continuation.finish() }
            try await descriptor.watch(reader, descriptor.key, descriptor.isSecret, descriptor.defaultValue) {
                continuation.yield($0)
            }
        }
    }

    deinit { task.cancel() }

    /// The next reported result, or `nil` once the watch has ended.
    func next() async -> Result<Value, any Error>? {
        await iterator.next()
    }

    /// The first result a descriptor reports for `values`.
    static func first(
        _ descriptor: ConfigurationKey<Value>,
        in values: [String: ConfigValue]
    ) async -> Result<Value, any Error>? {
        let emissions = Emissions(descriptor, reader: makeReader(values))
        return await emissions.next()
    }
}

extension Result {
    var value: Success? { try? get() }

    var error: Failure? {
        if case .failure(let error) = self { return error }
        return nil
    }
}

extension ConfigurationStorage {
    /// Waits until the projection satisfies `predicate`.
    func projection(
        where predicate: (ConfigurationProjection<Value>) -> Bool
    ) async -> ConfigurationProjection<Value> {
        while !predicate(projection) {
            await withCheckedContinuation { continuation in
                withObservationTracking {
                    _ = projection
                } onChange: {
                    continuation.resume()
                }
            }
        }
        return projection
    }
}

extension ConfigurationPhase {
    var isLive: Bool {
        if case .live = self { return true }
        return false
    }

    var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }
}
