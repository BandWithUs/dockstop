# DockStop

Native macOS menu-bar utility for keeping the bottom Dock on a chosen display without restricting pointer movement.

The [DockStay v0.2 baseline](baseline/v0.2/) archives the original handoff source and notes under the former product name. The supplied app binary is not tracked.

## Build and test

- With Swift 5.9 or newer, run `swift test` and `swift test -c release` on macOS or Linux for the pure filter and display logic.
- On macOS with Xcode 15 or newer, run `scripts/build-dev.sh`. It runs XCTest and produces the locally ad-hoc signed `build/DockStopDev.app` under the `app.dockstop.dev` identity. This is a development build, not an upgrade to v0.2. Quit other copies before testing it.
- The [App Sandbox probe](docs/appstore-feasibility.md) tests the Dock-only filtering operation separately from the development app. Actual sandbox and hardware results are pending.

See the [project status](docs/STATUS.md), [backlog](docs/BACKLOG.md), and [test evidence and physical Mac acceptance checklist](docs/testing.md).
