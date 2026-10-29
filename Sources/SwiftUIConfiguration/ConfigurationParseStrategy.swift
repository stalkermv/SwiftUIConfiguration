//
//  ConfigurationParseStrategy.swift
//  SwiftUIConfiguration
//

/// A parsing strategy that turns a raw configuration value into a domain value.
///
/// The strategy is the smallest useful contract for custom conversion: it names the raw input it
/// consumes and the value it produces, and it does so without inheriting `Codable` or `Hashable`
/// requirements the converted value may not satisfy. A strategy produces the value and nothing
/// else — no inverse conversion, no serialization of the declared default, and no optional
/// flattening. A lifted optional key keeps `.none` and `.some(.none)` distinct.
///
/// ```swift
/// enum HTTPStrategyError: Error {
///     case notHTTPS
/// }
///
/// struct HTTPStrategy: ConfigurationParseStrategy {
///     func parse(_ input: String) throws -> URL {
///         guard let url = URL(string: input), url.scheme == "https" else {
///             throw HTTPStrategyError.notHTTPS
///         }
///         return url
///     }
/// }
/// ```
///
/// - Important: `parse(_:)` is synchronous, bounded and nonblocking. This protocol adds no
///   execution actor, detached task or scheduler. Asynchronous or unbounded conversion belongs in
///   an explicit low-level `binding:` rather than here.
public protocol ConfigurationParseStrategy<Input, Output>: Sendable {
    /// The raw configuration value this strategy consumes.
    ///
    /// The descriptor constructors cover `String` and `Int`. Other raw kinds keep their explicit
    /// bindings.
    associatedtype Input: Sendable

    /// The value this strategy produces.
    ///
    /// This need not be `Equatable` or `Codable`: a strategy may produce any `Sendable` value.
    associatedtype Output: Sendable

    /// Converts one raw value into the domain value.
    ///
    /// Throwing an ordinary error marks this emission failed and retains the last successful
    /// value; the watch then continues with the next emission. Throwing `CancellationError`
    /// terminates this watch quietly instead.
    func parse(_ input: Input) throws -> Output
}