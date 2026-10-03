//
//  SecretRecording.swift
//  PropertyListConfigurationTests
//

import Configuration
import Foundation
import Synchronization
import Testing

/// A checked, lock-backed recorder for values a *synchronous* closure has to observe.
///
/// `SecretsSpecifier.dynamic` is a synchronous `@Sendable` closure, so it cannot `await` an
/// actor. It can, however, take a lock: the box below is genuinely `Sendable` — its mutable
/// state is guarded by a `Mutex` rather than escaped with `@unchecked` — and it completes the
/// record before the closure returns, so there is no fire-and-forget race for a later assertion
/// to lose.
final class LockedRecorder<Value: Sendable>: Sendable {
    /// The guarded storage.
    ///
    /// `Mutex` is a checked, checked-sendable primitive: the compiler rejects any attempt to read
    /// or write `items` without holding the lock, so this conformance is enforced rather than
    /// asserted with `@unchecked`.
    private let storage = Mutex<[Value]>([])

    /// Appends `value`.
    func record(_ value: Value) {
        storage.withLock { $0.append(value) }
    }

    /// Everything recorded so far.
    var values: [Value] {
        storage.withLock { $0 }
    }
}

/// An access reporter that keeps every event, so a test can inspect what the reader reported.
///
/// This is upstream's own `AccessReporter` protocol, implemented exactly: events arrive
/// synchronously on the calling thread, so the same locked storage is used and nothing is
/// deferred.
final class RecordingAccessReporter: AccessReporter {
    private let storage = LockedRecorder<AccessEvent>()

    func report(_ event: AccessEvent) {
        storage.record(event)
    }

    /// Every reported event, in order.
    var events: [AccessEvent] {
        storage.values
    }
}
