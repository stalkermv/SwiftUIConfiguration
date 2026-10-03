//
//  MountedWatchCounterTests.swift
//  SwiftUIConfigurationTests
//

import Configuration
import Foundation
import Testing

@testable import SwiftUIConfiguration

/// Counterexamples for the mounted watch counter's own accounting.
///
/// These exist because the counter is what the mounted suite's "exactly one active watch"
/// claims rest on. If the counter can corrupt its own counts, every mounted assertion built on it
/// becomes unfalsifiable — so its failure modes are pinned here directly, without mounting
/// anything.
@Suite("Mounted Watch Counter Tests", .tags(.integration))
struct MountedWatchCounterTests {
    @Test("Finishing one watch twice cannot disturb another live watch")
    func duplicateFinishDoesNotDisturbSibling() async {
        let fixture = MountedWatchCounter()

        // Two overlapping watches, exactly as a replaced subscription leaves behind. Each runs in
        // its own task because a watch suspends until it is finished.
        let first = Task { await fixture.startWatch() }
        let second = Task { await fixture.startWatch() }
        #expect(await fixture.waitForStarts(2))
        #expect(await fixture.counts.active == 2)

        // Finish the first, then finish it again. The duplicate must be a no-op rather than
        // decrementing whatever watch is now active.
        await fixture.finishWatch(atStartIndex: 0)
        let afterFirstFinish = await fixture.counts
        #expect(afterFirstFinish.terminated == 1)
        #expect(afterFirstFinish.active == 1)

        await fixture.finishWatch(atStartIndex: 0)
        let afterDuplicateFinish = await fixture.counts

        // Nothing moved: the sibling is untouched and the accounting still balances.
        #expect(afterDuplicateFinish.active == 1)
        #expect(afterDuplicateFinish.terminated == 1)

        await fixture.finishWatch(atStartIndex: 1)
        #expect(await fixture.waitForStarts(2))
        let final = await fixture.counts
        #expect(final.active == 0)
        #expect(final.started == final.terminated)

        first.cancel()
        second.cancel()
    }

    @Test("Cancelling a watch before it parks still terminates it exactly once")
    func cancellationBeforeRegistrationTerminatesOnce() async {
        let fixture = MountedWatchCounter()

        // Start and cancel in the same turn, so cancellation races the continuation install.
        let task = Task { await fixture.startWatch() }
        task.cancel()

        #expect(await fixture.waitForStarts(1))
        #expect(await fixture.waitForTerminations(1))

        // A watch cancelled before it ever parked is still recorded exactly once, and the
        // accounting balances rather than leaving a phantom active watch behind.
        let afterCancel = await fixture.counts
        #expect(afterCancel.active == 0)
        #expect(afterCancel.terminated == afterCancel.started)

        // A later finish for the same token cannot resurrect or double-count it.
        await fixture.finishWatch(atStartIndex: 0)
        let afterDuplicate = await fixture.counts
        #expect(afterDuplicate.active == 0)
        #expect(afterDuplicate.terminated == afterCancel.terminated)
    }

    @Test("Finishing an unknown watch changes nothing")
    func unknownFinishIsIgnored() async {
        let fixture = MountedWatchCounter()
        let task = Task { await fixture.startWatch() }
        #expect(await fixture.waitForStarts(1))

        let before = await fixture.counts

        // An index that never started must not decrement the live watch's accounting.
        await fixture.finishWatch(atStartIndex: 7)

        let after = await fixture.counts
        #expect(after.active == before.active)
        #expect(after.terminated == before.terminated)

        await fixture.finishWatch(atStartIndex: 0)
        #expect(await fixture.waitForTerminations(1))
        let final = await fixture.counts
        #expect(final.active == 0)
        #expect(final.started == final.terminated)

        task.cancel()
    }
}
