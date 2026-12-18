# DockStop compatibility matrix

Build and unit-test evidence is not runtime support. In particular, a
successful compile, passing tests, or a rising filter counter does not prove
Dock relocation is blocked.

| OS / architecture | Channel or scope | Evidence | Physical runtime |
| --- | --- | --- | --- |
| macOS 26.6.2 (25G83), arm64, Xcode 26.6 (17F113) | Local ad-hoc development app | Native source build and debug/release Swift tests | Pending |
| macOS 15, arm64 | CI configured for dev build and compile-only App Sandbox probe; release runner configured for arm64 | Community Developer ID signing, notarization, stapling and packaging not run | Pending |
| macOS 13 Ventura (deployment minimum), macOS 14 Sonoma, and other macOS builds, arm64 | Potential development/community runtime | Deployment target is macOS 13; no validation of that minimum | Pending per OS/build |
| macOS, Intel x86_64 | Local native source build path only; community ZIP/cask are arm64-only | No Intel macOS build verified here | Pending; no Intel support claim |
| Linux x86_64 | Pure Swift logic only; no app | Prior debug/release results in [testing](testing.md) | Not applicable |
| macOS version unrecorded, arm64 v0.2 artifact | Legacy DockStay, not the current DockStop build | Owner report only; see [baseline evidence](STATUS.md#baseline-audit) | Not current evidence |
| macOS 26.6.2 (25G83), arm64 VM | Ad-hoc signed App Sandbox probe and unsandboxed control | [Both tap attempts returned nil without permission](appstore-feasibility.md#observed-on-the-macos-vm--2026-12-18); sandbox feasibility remains inconclusive | Pending; no App Store support claim |

The intended setup is a bottom-positioned Dock, extended physical displays and
**Displays have separate Spaces** enabled. Left and right Dock positions are
unsupported; verify that the filter detaches in those modes. Single-display
behavior, scaled and stacked displays, mirroring, auto-hide, full-screen Spaces
and lifecycle recovery are not yet compatibility claims. Use the
[acceptance checklist](ACCEPTANCE-CHECKLIST.md) for each claimed configuration
and add evidence with exact OS build, architecture and app identity.
