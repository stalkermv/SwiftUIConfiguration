//
//  ConfigurationValueBinding+Parsing.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// The strategy bindings' typed watch loops.
//
// Each loop owns its `for await` over one of Apple's optional reader overloads — the same
// `watchString`/`watchInt` calls the existing `.optionalString`/`.optionalInt` bindings make, with
// no declared default — and decides the binding's whole emission policy itself.
//
// Owning the loop is the point. Composing a parse closure *into* another binding's yield callback
// cannot end the underlying subscription: a `return` from that callback returns from the callback,
// while the enclosing watch keeps consuming the provider. A parser that signals "stop" would then
// silence one emission and nothing more, and the subscription would keep its resource and keep
// parsing. Here, returning from the loop ends the binding's watch, which ends the updates sequence
// upstream.
//
// Three rules shape every branch, and each is checked where it can be:
//
//   * Cancellation is checked before parsing, after parsing, and immediately before *every* yield.
//     An emission that begins after the task is cancelled would publish into a torn-down storage,
//     so the guard sits between the decision to publish and the publish itself.
//   * A parser-thrown `CancellationError` returns from the loop quietly: no failure is published.
//     Any other thrown error publishes one failure and the loop continues on the same subscription.
//   * Absence — a missing key, a wrong source type, or a provider error the reader collapsed — is
//     what the optional overloads report. It resolves against the binding's own declared default,
//     which is the only value whose type matches `Output`: a default-backed key emits its default,
//     and a lifted key's default is `nil`, so absence stays outer `.none`.
//
// An outer watch or setup failure is not a parse failure. It propagates untouched, and it is never
// masked, because masking is this library's promise about its own parse errors only.

extension ConfigurationValueBinding {
    /// Watches a configuration string and parses each value with `parse`.
    ///
    /// - Parameter parse: Converts one raw string into the binding's value.
    ///
    /// Secret masking reads the `isSecret` the runtime hands this binding's watch, which is the
    /// descriptor's own flag — there is no second source for it here.
    internal static func parseString<Output: Sendable>(
        _ parse: @escaping @Sendable (String) throws -> Output
    ) -> ConfigurationValueBinding<Output> {
        ConfigurationValueBinding<Output> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret) { updates in
                for await input in updates {
                    guard !Task.isCancelled else { return }

                    guard let input else {
                        // Absence emits the declared default and stays a successful emission.
                        if Task.isCancelled { return }
                        await yield(.success(defaultValue))
                        continue
                    }

                    let parsed: Output
                    do {
                        parsed = try parse(input)
                    } catch is CancellationError {
                        // The parser asked for a quiet stop. Return ends this watch, which ends the
                        // updates sequence above it.
                        return
                    } catch {
                        if Task.isCancelled { return }
                        await yield(.failure(isSecret ? SecretParseError() : error))
                        continue
                    }

                    if Task.isCancelled { return }
                    await yield(.success(parsed))
                }
            }
        }
    }

    /// Watches a configuration integer and parses each value with `parse`.
    ///
    /// Identical in policy to ``parseString(_:)``; it exists separately because the reader exposes
    /// a distinct integer overload rather than one generic reader.
    internal static func parseInt<Output: Sendable>(
        _ parse: @escaping @Sendable (Int) throws -> Output
    ) -> ConfigurationValueBinding<Output> {
        ConfigurationValueBinding<Output> { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret) { updates in
                for await input in updates {
                    guard !Task.isCancelled else { return }

                    guard let input else {
                        if Task.isCancelled { return }
                        await yield(.success(defaultValue))
                        continue
                    }

                    let parsed: Output
                    do {
                        parsed = try parse(input)
                    } catch is CancellationError {
                        return
                    } catch {
                        if Task.isCancelled { return }
                        await yield(.failure(isSecret ? SecretParseError() : error))
                        continue
                    }

                    if Task.isCancelled { return }
                    await yield(.success(parsed))
                }
            }
        }
    }
}

/// The failure a secret key reports in place of a parser's own error.
///
/// It retains no raw input, no default, no key, no strategy and no underlying error, so neither its
/// text nor reflection over it can expose what it replaced. A non-secret key keeps its original
/// error untouched, and this type says nothing about upstream watch, setup or reporter failures,
/// which keep their existing contracts.
private struct SecretParseError: Error, CustomStringConvertible, LocalizedError {
    var description: String {
        "The configuration value could not be parsed."
    }

    var errorDescription: String? { description }
}