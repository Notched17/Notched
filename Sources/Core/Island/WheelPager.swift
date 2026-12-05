// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Turns a mouse's scroll wheel into paging through the expanded island's
/// cards and tabs, the mouse's counterpart to the trackpad swipe
/// (`SwipeRecognizer`). Pure, so it is unit-tested.
///
/// A wheel has no gesture phases, and one spin sends many events, so it pages
/// at most once per `interval`. Down and right go forward, up and left back,
/// in the direction the wheel physically turned whatever the scrolling preference.
struct WheelPager {
    /// The shortest time between two pages while the wheel keeps turning.
    static let interval: TimeInterval = 0.28

    private var lastPage: Date?

    /// Whether a scroll event comes from a wheel (no phases, no precise deltas)
    /// rather than a trackpad or Magic Mouse, which swipe instead.
    static func isWheel(precise: Bool, hasPhase: Bool) -> Bool {
        !precise && !hasPhase
    }

    /// Whether the island takes this wheel event to page. Sideways scrolling
    /// (Shift-scroll, a tilting wheel) always pages. Up and down page only over
    /// the bar of page dots and tabs, so lists, lyrics and the Home activity
    /// list keep scrolling as usual.
    static func pages(deltaX: CGFloat, deltaY: CGFloat, overBar: Bool) -> Bool {
        if abs(deltaX) > abs(deltaY) { return true }
        return deltaY != 0 && overBar
    }

    /// One wheel event: the page offset to move by, if it's time to move.
    mutating func handle(deltaX: CGFloat, deltaY: CGFloat, isDirectionInverted: Bool, now: Date) -> Int? {
        let sideways = abs(deltaX) > abs(deltaY)
        let delta = sideways ? deltaX : deltaY
        guard delta != 0 else { return nil }
        if let lastPage, now.timeIntervalSince(lastPage) < Self.interval { return nil }
        lastPage = now
        // As the device turned: a wheel turned down (or right) reports a negative delta.
        let device = isDirectionInverted ? -delta : delta
        return device < 0 ? 1 : -1
    }
}
