# Project status

## Baseline audit

- **Verified from the handoff on Linux:** all six archived text/source files match byte for byte. The excluded executable is arm64 Mach-O; SHA-256 is `b7b44ae1b1cfc40b8cb7504e15f752eb7a25777f2908e2e72a0a99f2928c4f66`, matching [BASELINE.json](../baseline/v0.2/BASELINE.json). This checks the supplied artifact, not the installed copy or whether rebuilding is binary-identical.
- **Verified from source:** v0.2 uses an active `CGEvent.tapCreateForPid` tap on `com.apple.dock` with a mouse-move-only mask. It drops eligible events delivered to Dock, not globally, and never moves the pointer or alters coordinates. It gates attachment on AX trust, uses the selected UUID or falls back to the main display, and polls every three seconds for permission and Dock PID changes. Its original `swiftc -O`/assert self-test is not reliable.
- **Owner-reported, not independently reproduced:** v0.2 prevented migration on a three-display Mac after removing and re-adding the installed app in input-control Settings and restarting. The permission identity mismatch's OS root cause and reproducibility are unknown.
- **Verified on Linux:** extracted pure geometry and display-resolution tests pass in debug and release and fail in both configurations when the threshold is broken. See [testing and the acceptance checklist](testing.md).
- **Pending:** macOS runtime confirmation, pointer and relocation behavior on hardware, permission/identity behavior across builds, sandbox feasibility and App Review. CI builds and unit tests cannot settle those questions.

## Compatibility evidence

| Configuration | Status |
| --- | --- |
| Linux x86_64, Swift 6.4.4 | Pure tests only, debug and release |
| Supplied arm64 v0.2 on owner's extended-display Mac | Owner report only; OS version/build unrecorded |
| New macOS development app; macOS 13 deployment target | Build via macOS CI; runtime and minimum supported OS pending |
| Signed sandboxed probe on a physical Mac | Pending; unsigned CI probe is compile-only |
| Intel, different macOS builds, scaling/mirroring/full-screen Spaces | Pending; no compatibility claim |

## Build identities

The product is now **DockStop**. The installed DockStay v0.2 app (`local.stevem.dockstay`) and its archive are unchanged. `invalid.placeholder.dockstop.dev` and `invalid.placeholder.dockstop.appstore-probe` are separate local test placeholders. Production identities remain [undecided](DECISIONS-NEEDED.md).

A rename that ships a new bundle/signing identity must be treated as a new permission entry; the old grant does not automatically carry over. Coordinate the controlled upgrade with the owner: quit the old copy, verify the new signed app and have the owner grant permission to it, test the actual filter, and leave the old entry in place unless the owner chooses to remove it. Do not replace or re-sign the installed prototype during development. Automatic duplicate/cross-edition enforcement is still [backlogged](BACKLOG.md).
