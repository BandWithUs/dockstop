# DockStop

Native macOS menu-bar utility for keeping the bottom Dock on a chosen display without restricting pointer movement.

The [DockStay v0.2 baseline](baseline/v0.2/) archives the original handoff source and notes under the former product name. The supplied app binary is not tracked.

## Setup and diagnostics

1. Open DockStop. On first launch, **Settings & Diagnostics** shows the installed bundle ID, version, build and path, so you can authorize the right copy in **Privacy & Security → Accessibility** (also called **Device Control and Data Access** on some systems). DockStop never grants permission or resets entries for you. If authorization looks stale, verify the path, remove only the stale entry, re-add this copy and relaunch.
2. Set the Dock’s **Position on screen** to **Bottom** in Desktop & Dock settings. Left and right are unsupported. DockStop uses `CGEvent.tapCreateForPid` for `.mouseMoved` events only, targeting `com.apple.dock`; it never changes pointer movement.
3. Choose a display or follow the main display. Mirrored screens share a selection; duplicate display names are numbered. If a saved display is disconnected, DockStop temporarily uses the main display and restores the saved choice when it returns.
4. When the status says **Dock-only filter attached**, move the pointer to an exposed bottom edge of a different display with the menu closed. The live filtered counter should rise. Hold Option to bypass or choose **Pause** to detach. The counter does not prove relocation was prevented; check the Dock itself.

Relaunching the same edition brings its existing settings window forward. DockStop uses a [filter lock and running-app discovery](docs/BUILDING.md#edition-switching-and-instance-locks) to prevent conflicts with other copies. Quit legacy DockStay and the standalone App Store probe before testing DockStop: those independent builds do not participate in locking. DockStop detaches when it detects either, but cannot control a legacy or probe tap itself.

**Start DockStop at login** is off by default and uses macOS Login Items. Diagnostics show health, permissions and aggregate counts locally; no pointer coordinates or keystrokes are logged.

## Build and test

- With Swift 5.9 or newer, run `swift test` and `swift test -c release` on macOS or Linux for the pure filter, instance, health and display logic.
- On macOS with Xcode 15 or newer, run `scripts/build-dev.sh`. It runs XCTest and produces the locally ad-hoc signed `build/DockStopDev.app` under the `app.dockstop.dev` identity. This is a development build, not an upgrade to v0.2.
- The [App Sandbox probe](docs/appstore-feasibility.md) tests the Dock-only filter separately. In the VM test, neither the sandboxed probe nor the unsandboxed control could attach without permission. Testing with permission granted and physical displays is still pending.

## Distribution

- **Homebrew — free:** Install the Developer ID–signed, notarized Apple silicon
  build from the public [Homebrew tap](https://github.com/BandWithUs/homebrew-dockstop).

  ```sh
  brew tap bandwithus/dockstop && brew trust --cask bandwithus/dockstop/dockstop && brew install --cask dockstop
  ```

- **Mac App Store — $4.99 USD upfront, if feasible:** See the
  [listing draft](docs/appstore-listing.md) and
  [sandbox release gates](docs/appstore-feasibility.md#production-app-release-gates).
  The two editions use the same core features; there are no subscriptions,
  paywalls, accounts, or telemetry.

The Mac App Store edition is not available yet. See the
[source build and release guide](docs/BUILDING.md),
[compatibility matrix](docs/COMPATIBILITY-MATRIX.md), [test evidence](docs/testing.md),
and [physical Mac acceptance checklist](docs/ACCEPTANCE-CHECKLIST.md).
Both editions use `/Applications/DockStop.app`; remove the existing edition
from that location before [switching distribution channels](docs/BUILDING.md#edition-switching-and-instance-locks).

See [support](SUPPORT.md), [privacy](PRIVACY.md), [contributing](CONTRIBUTING.md),
and the [changelog](CHANGELOG.md). DockStop is licensed under the
[MIT License](LICENSE). See also the [project status](docs/STATUS.md)
and [backlog](docs/BACKLOG.md).
