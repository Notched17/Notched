// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import Notched

@Suite("WheelPager")
struct WheelPagerTests {
    let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test func wheelDownGoesForwardAndUpGoesBack() {
        var pager = WheelPager()
        #expect(pager.handle(deltaX: 0, deltaY: -3, isDirectionInverted: false, now: start) == 1)
        #expect(pager.handle(deltaX: 0, deltaY: 3, isDirectionInverted: false, now: start + 1) == -1)
    }

    @Test func naturalScrollingKeepsThePhysicalDirection() {
        var pager = WheelPager()
        #expect(pager.handle(deltaX: 0, deltaY: 3, isDirectionInverted: true, now: start) == 1)
    }

    @Test func sidewaysUsesTheHorizontalDelta() {
        var pager = WheelPager()
        #expect(pager.handle(deltaX: -4, deltaY: 1, isDirectionInverted: false, now: start) == 1)
        #expect(pager.handle(deltaX: 4, deltaY: 0, isDirectionInverted: false, now: start + 1) == -1)
    }

    @Test func oneSpinPagesOncePerInterval() {
        var pager = WheelPager()
        #expect(pager.handle(deltaX: 0, deltaY: -1, isDirectionInverted: false, now: start) == 1)
        #expect(pager.handle(deltaX: 0, deltaY: -1, isDirectionInverted: false, now: start + 0.1) == nil)
        #expect(pager.handle(deltaX: 0, deltaY: -1, isDirectionInverted: false, now: start + WheelPager.interval) == 1)
    }

    @Test func zeroDeltaDoesNothing() {
        var pager = WheelPager()
        #expect(pager.handle(deltaX: 0, deltaY: 0, isDirectionInverted: false, now: start) == nil)
    }

    @Test func verticalWheelLeavesScrollingTabsAlone() {
        #expect(!WheelPager.pages(deltaX: 0, deltaY: -2, overBar: false))
        #expect(WheelPager.pages(deltaX: 0, deltaY: -2, overBar: true))
        #expect(WheelPager.pages(deltaX: -2, deltaY: 0, overBar: false))
        #expect(!WheelPager.pages(deltaX: 0, deltaY: 0, overBar: true))
    }

    @Test func onlyWheelsPage() {
        #expect(WheelPager.isWheel(precise: false, hasPhase: false))
        #expect(!WheelPager.isWheel(precise: true, hasPhase: true))
        #expect(!WheelPager.isWheel(precise: true, hasPhase: false))
    }
}
