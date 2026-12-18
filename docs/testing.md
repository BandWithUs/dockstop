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

Use a physical Mac, a bottom-positioned Dock and extended displays, with “Displays have separate Spaces” enabled. Record OS build, hardware, display arrangement/scales, Dock settings, build identity and pass/fail for each check. Keep the menu closed during live observation and reopen it to read diagnostics. Never test with two filters running or overwrite the installed v0.2. Follow the separate [sandbox protocol](appstore-feasibility.md) for the probe.

- With the filter off, reproduce relocation to another display by hovering at its bottom edge. With the filter on, start on the chosen screen, repeat the same movement and confirm both prevention and a rising counter. A rising counter without prevention is not a pass.
- Confirm the pointer still reaches the physical edge and crosses displays normally, including unguarded segments with a display below. Check ordinary clicks, drags, scrolling and other apps' hover behavior. Confirm holding Option allows relocation and releasing it restores prevention.
- Exercise absent/denied, granted, revoked and stale authorization, then re-grant and relaunch. Use a dedicated test identity; do not reset system permissions. Compare displayed attachment and enablement to actual filtering.
- Relaunch the same edition with its settings window closed: it should reveal the original window without leaving a second instance. Start a different edition: only the original may report attached. With legacy DockStay already running, verify the new build refuses attachment. Quit the legacy app before testing the filter.
- With a filter attached, verify restart of the Dock, sleep/wake, display disconnect/reconnect (including the saved display disappearing and returning), Retina/scaling, negative origins, stacked and mirrored setups, auto-hide and full-screen Spaces. Verify left and right each detach the tap and that returning to Bottom resumes filtering.
- Verify Quit removes the menu item and filter, then test opt-in login registration and removal in System Settings on a dedicated test install.
- Retest each packaged channel and a controlled update: preferences, permission identity and single-filter behavior must hold. Verify no cursor modification, global tap, content logging or network activity.
