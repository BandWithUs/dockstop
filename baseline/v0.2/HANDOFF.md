# DockStay: coding-agent handoff

## Start here

Turn the included working macOS prototype into a release-quality product with a paid Mac App Store edition and a free open-source edition available from GitHub and Homebrew. Preserve its defining behavior: stop the Dock moving to other displays on bottom-edge hover **without restricting, moving, or warping the mouse pointer**. Keep “Displays have separate Spaces” enabled.

The owner confirmed this implementation working on December 18, 2026 after a stale permission entry was removed, the installed app was re-added to Device Control and Data Access, and the app was restarted. This is one user report on one physical setup, not broad compatibility validation. The installed executable was byte-for-byte identical to the included baseline build when this handoff was prepared.

Proceed with engineering work. Do not create public repositories, publish binaries, choose a final price, submit to Apple, change signing identities on the user's machine, or spend money without the owner's instruction for that action. Do not request access to secrets in chat. Use existing secure CI secrets and local signing identities when authorized and available.

## Distribution model

| Channel | Required result |
| --- | --- |
| GitHub | Public source with reproducible free local build instructions. |
| Homebrew | Free community edition, initially via an owner-controlled tap. Prefer a cask for a signed/notarized prebuilt app. Source builds must also remain available from GitHub. |
| Mac App Store | Paid app, conditional on sandbox compatibility and App Review. Proposed default: one-time purchase for convenient installation, updates and support, with the same core functionality as the community edition. Confirm price and final packaging with the owner. |

Do not invent a feature paywall, subscription, account system, telemetry, online activation, or license server. Selling a convenient store distribution of open-source software is the intended starting model. MIT is the prototype's stated license; retain it provisionally and confirm the final license/copyright holder before publication. MIT also permits third-party redistribution and sale. Distinguish source licensing from product-name/icon trademark rights.

## Included baseline

- `Sources/main.swift`: complete native AppKit menu-bar implementation.
- `build.sh`: minimal local build and ad-hoc signing script.
- `Baseline/DockStay.app`: exact current prototype, locally ad-hoc signed, arm64 only.
- `README.md`: prototype mechanics and limits, not final public marketing copy.
- `BASELINE.json`: executable hash and verification metadata.

This package contains no signing certificates, credentials, account information, cached SDK modules or machine-specific build cache. The local identifier `local.stevem.dockstay` is a prototype identifier, not an approved production identifier or verified name reservation.

## Implementation to preserve

- `CGEvent.tapCreateForPid` attaches a `.defaultTap` filter to the running process whose bundle ID is `com.apple.dock`.
- The event mask includes only `.mouseMoved`. The callback returns `nil` for eligible Dock-directed hover events, otherwise returns the original event.
- It **does not** install a global HID/session event tap, modify event coordinates, move the cursor, suppress clicks, suppress drags, or subscribe to keyboard events.
- The filter applies in the last three points of exposed bottom edges on non-selected displays. Travel to an adjacent display below an edge is preserved.
- Option bypasses filtering temporarily. Pause and Quit are available.
- Allowed display is stored by display UUID. Missing selection falls back to the main display while retaining the saved UUID.
- A three-second timer checks permission and reattaches after Dock PID changes.
- Current prototype does not forcibly return the Dock to a display after wake/startup. Do not claim it does.

User's setup at successful test: LG ULTRAFINE selected, Built-in Retina Display and S27C900P also connected. Do not hard-code these names. Actual OS coverage is not established; the source declares macOS 13 minimum but must be tested before that becomes a release claim.

## First milestone: prove the App Store route

Read `RELEASE-REFERENCES.md`. Apple's current rules require Mac App Store apps to be sandboxed. Apple DTS separately states that sandboxed apps cannot use Accessibility APIs, while noting alternative paths may exist depending on the use case. The baseline calls `AXIsProcessTrusted()` as a gate and uses a filtering Core Graphics process tap. A public API alone does not establish sandbox compatibility or App Review acceptance.

1. Preserve the working unsandboxed baseline and create a minimal sandboxed test target in Xcode.
2. Exercise the actual process-scoped **filtering** tap on a physical multi-display Mac, not merely listen-only event monitoring. Verify tap creation, live callbacks, suppression, and untouched cursor motion.
3. Investigate the appropriate supported permission APIs for this operation; do not assume the prototype's AX trust gate is correct for a sandboxed edition. A successful permission toggle or build is not proof the tap works.
4. Record entitlements, signing method, OS/build, permission category, tap creation result, and live before/after observations. Keep diagnostics to state and counters, without keystrokes or pointer-coordinate logs.
5. If unclear, prepare a minimal reproducible example and a precise question for Apple DTS. Prepare review notes accurately describing the API and user-visible functionality.
6. Produce a feasibility report: supported and demonstrated; demonstrated locally but review uncertain; or blocked with the exact API/entitlement error. Do not equate local success with review approval.

Do not bypass sandboxing, disable SIP, inject into Dock/WindowServer, use undocumented entitlements, camouflage behavior, or rely on an external unsandboxed helper the reviewer has not been told about. Do not turn a listen-only tap into the claimed solution: prevention requires event suppression. If the App Store route fails, keep the community release viable and present the owner with the evidence before changing the commercial plan.

An existing Mac App Store utility with similar behavior is a useful research lead, not evidence of its internal implementation or that our exact approach is permitted.

## Product engineering

Keep one shared core, with explicit build configurations for development, community and store distribution. Prefer a small Xcode project with AppKit/SwiftUI UI and testable Swift modules; a Swift Package for geometry/decisions is fine. Avoid unnecessary services or dependencies.

Suggested components: display discovery/preferences, pure hover eligibility logic, Dock process/tap lifecycle, permission state, menu/settings UI, and distribution configuration. Keep event callbacks fast, nonblocking and free of UI/file/network work.

### Fixes required before release

1. **Tests currently give false confidence:** `build.sh` compiles with `swiftc -O`, then invokes self-tests that use `assert`. Swift disables those assertions in optimized builds. Replace with proper tests or explicit failing checks and prove an intentional test failure produces a nonzero exit. Previous “tests passed” output is not adequate release evidence.
2. **Single instance:** we observed two copies running from the development and installed paths. Enforce a single active instance for each edition, detect conflicting editions, and never run two filters simultaneously. Opening an existing app should reveal its UI rather than start another filter. Use stable, distinct development/community/store identifiers and stable display names to make permission entries distinguishable.
3. **Permission identity:** Settings showed a toggle on while `AXIsProcessTrusted()` was false. Removing/re-adding the installed app and restarting resolved it. Treat this as an observed identity/authorization mismatch; the exact OS root cause was not established. Stable production code signing/designated requirements, install location and identifiers are important. Rebuild/re-sign can change development trust. Never silently reset TCC or change permissions for unrelated apps.
4. Distinguish missing permission, stale/ineffective authorization, no Dock process, tap creation failure, disabled tap, paused, and attached. Show useful diagnostics and installed version/path. “Permission on” and “filter attached” are separate states.
5. Check `CGEvent.tapIsEnabled`; surface unexpected tap loss rather than claiming active. Re-enable or retry responsibly with bounded backoff. Ensure a blocked main thread cannot leave the app claiming a working filter.
6. Prevent process reattachment/permission polling from spinning or flashing prompts. Use lifecycle notifications where helpful; idle CPU should be negligible.
7. Explain that the system permission is broad even though our implementation only filters Dock hover. Account for OS wording differences (Accessibility vs Device Control and Data Access); verify later labels rather than hard-coding an untested OS mapping.
8. Onboarding should show permission state, let the user choose the display, and explain one initial move to that display's bottom edge. Provide a short live test with attached/filtered counters. Do not promise prevention until verified.
9. Offer opt-in start at login using the supported system service; no silent launch-agent installation. Quit must remove the tap and stop all owned activity.
10. Handle display disconnect/reconnect, duplicate display names, mirrored displays, Retina scaling, negative origins, offset and vertically stacked screens. Test rather than infer behavior from display names.
11. Keep bottom-Dock support explicit. Detect unsupported left/right orientation and explain it; do not silently fall back to pointer constraints.
12. Diagnose automatic hiding, full-screen Spaces, wake, Dock restart and hot-plug behavior. State limitations accurately. Never interfere with normal clicks, drags, scrolling or other apps' hover behavior.

## Release and packaging

### GitHub/community

- Create source-build instructions that work with a documented Xcode/Command Line Tools version. Keep local build signing separate from production signing. Record actual minimum OS and architectures validated.
- Provide versioned releases with source, a Developer ID-signed/hardened-runtime/notarized community app and an appropriate stapled distribution container, checksums and release notes. Validate Gatekeeper on a clean Mac. Don't tell users to disable protections or strip quarantine as the normal installation route.
- Build universal arm64/x86_64 only if both are actually tested; otherwise clearly document the supported architecture.
- Supply a standard MIT LICENSE after copyright ownership is confirmed, third-party notices, contribution guidance, bug-report template, privacy statement, and concise support policy.
- Community updates can initially use versioned GitHub releases/Homebrew. Defer an in-app updater until needed; never embed one in the store target.
- No secrets or machine-specific paths in source or CI. Test pull requests without release credentials; isolate signing/notarization to protected release jobs, pin third-party actions and avoid exposing credentials to untrusted PR code.

### Homebrew

- Start with a separate `homebrew-tap` repository controlled by the eventual project owner. Use a standard cask for the free prebuilt `.app`, a fixed version, real release URL, SHA-256, homepage, supported OS/architecture constraints and minimal caveats about permissions.
- Example intended installation (placeholders, not a published command): `brew install --cask OWNER/tap/dockstay`.
- Keep app signing identity stable over upgrades. Homebrew must not modify TCC, grant input-control access automatically, install hidden login agents or clear permission databases. Test install/upgrade/uninstall and coexistence with the paid edition.
- Source building from GitHub satisfies the source-build requirement. A separate Homebrew source formula is optional; don't confuse a source formula with a binary app cask. A custom tap avoids assuming immediate acceptance into the main Homebrew cask repository.

### Paid Mac App Store

- Only proceed after the sandbox milestone. Build the store edition with required sandboxing and distribution signing/provisioning in Xcode. Keep Developer ID/community entitlements out of it.
- Use a paid upfront listing as the proposed starting model; the owner chooses the amount. Do not add StoreKit purchases unless the product plan actually needs them.
- Prepare app icon, screenshots, accurate description, privacy policy, support URL, minimum OS, permission explanation, and review notes with a reproducible two-display test. Capture screenshots from the shipping app.
- Use App Store updates for the store edition. Do not install/download external code to unlock functionality. Keep installation self-contained and any start-at-login opt-in.
- Prepare App Store Connect metadata and archives for review; owner authorization is required before public submission/release.

## Validation and acceptance criteria

- Proper tests exercise selected vs blocked displays, edge threshold and exact boundaries, Option bypass, offset/negative coordinates, stacked adjacency and exposed segments. Include failure cases and dynamic display changes.
- A real integration run proves a tap targets the current Dock PID, is enabled, receives appropriate events and stops relocation. The same run must confirm the pointer can reach the actual screen edge and cross displays normally.
- Test with the menu closed; menus can alter Dock behavior. Reopen it to inspect refreshed counters afterward.
- Test permission absent, manually denied, granted, revoked while running, stale code identity, and re-grant/restart. Don't auto-grant or broadly reset permissions.
- Test one running instance after double-opening, Dock restart, sleep/wake, unplug/replug, allowed-display loss/return, auto-hide, full screen and Option bypass.
- Verify no mouse/keyboard event content is logged, no keyboard event types subscribed, no network requests, and no cursor warp or location modification code path.
- Test each shipping channel as packaged, not just an Xcode debug executable. Confirm updates preserve preference and permission behavior.
- Produce an honest release checklist and compatibility matrix. User confirmation of v0.2 establishes a baseline; do not replace it with a different interception strategy without regression testing.

## Deliverables expected from the next agent

1. Sandbox/App Store feasibility report with a minimal reproducer and evidence.
2. Refactored app and meaningful tests, retaining the working filter behavior.
3. Production-quality onboarding, permission diagnostics, single-instance handling and display selection.
4. Reproducible source build and a protected community release pipeline.
5. Homebrew tap/cask ready for the owner's repository and actual release URLs/checksums.
6. A store archive/configuration and draft listing/review materials, if feasible.
7. A short owner decision list: GitHub owner/repo, production bundle-ID namespace, copyright holder, final license, final product name/icon, Developer Team, support/privacy URLs and paid price. Implement independent work before requesting these values; use visibly labeled placeholders until provided.

## Suggested first prompt to the coding agent

> Read HANDOFF.md and RELEASE-REFERENCES.md in full. Audit the included baseline before modifying it. Preserve the Dock-only process event tap and unrestricted pointer behavior. First prove whether the actual filtering operation works in an appropriately sandboxed Mac App Store target; do not assume public API means store-compatible. Then fix the optimized-assert self-test issue, add single-instance handling and permission diagnostics, and prepare a free GitHub/Homebrew community release and a paid store edition if feasible. Keep source and shared behavior aligned, introduce no paywalls or subscriptions without asking, and don't publish, submit, or change system security settings without explicit authorization. Report observed evidence separately from hypotheses.
