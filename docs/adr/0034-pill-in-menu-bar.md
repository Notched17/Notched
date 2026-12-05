# ADR-0034: The pill can sit inside the menu bar

- Status: **accepted 5 Dec 2026**
- Amends: ADR-0002 (click-through) for expanded islands; NotchGeometry's pill placement.

## Context

On displays without a notch the island is a pill floating 6 pt below the menu bar. It covers whatever is just under the menu bar (tab strips, toolbars), which can't be clicked while it is there. Charlie asked for an option to put it up in the menu bar instead.

While looking at this we also found why song-change alerts blocked clicks: the island panel is always as big as the tallest expanded island, and while expanded it took every click in that rect, including the empty space around a short alert.

## Decision

- **`PillPosition`** (`belowMenuBar`, the default, or `inMenuBar`), in Settings › Appearance › Displays without a notch. A notch ignores it.
- **In the menu bar** the pill is the menu bar's height minus 2 pt above and below (never taller than the usual 32 pt, never shorter than 20 pt), centred where a notch would be. It "hangs from the top" like a notch (`NotchGeometry.hangsFromTop`): its hot zones reach the screen's top row and the top-edge pointer watcher runs, so a pointer thrown at the top lands on it. Expanding grows down from there, over the menu bar's middle.
- **The expanded island only takes the mouse over itself.** While expanded, the panel ignores the mouse unless the pointer is inside the island's hot zone; the pointer watcher (now also running while any island is expanded) flips it as the pointer arrives, and the hosting view's tracking area as it leaves. An alert that opens away from the pointer lets every click through.

## Consequences

- The pill covers the middle of the menu bar, which is usually empty; very long app menus or many status items could reach under it.
- A mouse-moved monitor runs while an island is expanded on any display (it already ran all the time on notched ones). It costs nothing while the pointer is still and stops when the island collapses.
