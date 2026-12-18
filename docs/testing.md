# Testing DockStop

Run `swift test` and `swift test -c release` from the repository root. Tests use XCTest, not the prototype's `assert` calls. They exercise geometry, mirrored and saved display resolution, instance conflicts and duplicate relaunch, orientation, permission wording, health classification and bounded retry without AppKit.

## Failure check

On Linux x86_64 with Swift 6.4.4, changing the guard in `Sources/DockStopCore/DisplayFilter.swift` from `point.y >= edge - 3` to `point.y >= edge - 2` produced these results. The mutation was then reverted.

| Command | Three-point rule | Temporary two-point rule |
| --- | --- | --- |
| `swift test` (mutated run used equivalent `swift test -c debug`) | Exit 0, 10 tests, 0 failures | Exit 1, 10 tests, 2 failures |
| `swift test -c release` | Exit 0, 10 tests, 0 failures | Exit 1, 10 tests, 2 failures |

Both mutated runs failed with `XCTAssertTrue failed` in `testBottomThresholdAndDisplayBoundary` and `testOffsetDisplayWithNegativeOrigin`. Optimized tests did not silently pass.

## Real multi-display acceptance — PENDING

Use the dedicated [physical Mac acceptance checklist](ACCEPTANCE-CHECKLIST.md).
It requires real displays and menu-closed trials; pure tests and compilation
do not establish whether Dock relocation is blocked.
