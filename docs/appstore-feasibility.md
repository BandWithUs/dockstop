# Mac App Store feasibility — PENDING

Apple requires App Sandbox for Mac App Store apps. Apple DTS [notes that sandboxed apps cannot use Accessibility APIs and suggests examining the specific use case](https://developer.apple.com/forums/thread/789663). This does not settle whether a sandboxed app can use the public [Core Graphics process tap](https://developer.apple.com/documentation/coregraphics/cgevent/tapcreateforpid(pid:place:options:eventsofinterest:callback:userinfo:)) for **active filtering** or whether App Review would accept it. A listen-only tap, a permission toggle or a successful build is not evidence of suppression. See the [release references](../baseline/v0.2/RELEASE-REFERENCES.md).

## Probe

`AppStoreProbe/DockStopProbe.xcodeproj` is a standalone Xcode app target with a local dependency on `DockStopCore`. It requests only `com.apple.security.app-sandbox = true`. Its bundle ID, `invalid.placeholder.dockstop.appstore-probe`, is for testing only. The probe does not share preferences or a signing identity with the baseline.

On explicit **Attach to Dock**, the probe snapshots the display geometry and allows the main display. It installs a `.defaultTap` with `CGEvent.tapCreateForPid` on the current `com.apple.dock` PID, subscribes only to `.mouseMoved`, and returns `nil` when the shared rule matches. It does not use AX or event-access preflight results to gate the attempt. Reopen the menu to see the tap creation result, attempted and current Dock PIDs, current enablement, `AXIsProcessTrusted`, `CGPreflightPostEventAccess`, `CGPreflightListenEventAccess`, mouse-move callbacks and suppressed-event counts. No input content or coordinates are retained or logged. The probe deliberately does not request permission, reattach automatically or recover a disabled tap; attach again after a Dock restart or display layout change.

## Run on a physical Mac

1. Use a test Mac with at least two extended displays. Leave separate Spaces enabled and put the Dock on the bottom. Quit other DockStop copies without replacing or re-signing the installed v0.2. Reproduce relocation to a non-main display with no filter running.
2. Build and inspect the **signed** probe from the repository root using Xcode 15 or newer:

   ```sh
   xcodebuild -project AppStoreProbe/DockStopProbe.xcodeproj -scheme DockStopProbe \
     -configuration Release -derivedDataPath build/probe build
   probe=build/probe/Build/Products/Release/DockStopProbe.app
   codesign --verify --strict --verbose=2 "$probe"
   codesign -d --entitlements :- "$probe"
   open "$probe"
   ```

   The project is configured for local ad-hoc signing. Confirm the signed entitlement is exactly App Sandbox before using the app as evidence. The CI build disables signing and is compile-only; do not use its output for the sandbox experiment.
3. With the probe detached, move the Dock to the main display and collect the initial diagnostics. Select **Attach to Dock**, inspect the result, then close the menu. Repeat the relocation attempt at an exposed edge with Option released. Check that the cursor reaches the edge and moves freely between displays. Reopen the menu to read diagnostics. Use detach and Option bypass as controls, returning the Dock to the main display between attempts.
4. Record the OS build, architecture, display arrangement, signed entitlements, signing method, permission state and category as shown by macOS, PIDs, tap creation and enablement, before/after counters, whether relocation was blocked and whether pointer movement stayed free. A successful tap with rising suppression counts but continued relocation does **not** pass. Note exact errors or `nil` if no error is returned. If a permitted Settings test is needed, use only the isolated probe identity on an authorized test machine. Do not reset TCC or disable sandboxing or other protections.

If the unsigned CI build passes, only compilation is established. If a signed sandbox probe works locally, App Review remains unverified. If it fails, record the exact stage and compare with the known unsandboxed control on the same Mac before attributing it to App Sandbox. If still unclear, prepare the probe and this question for Apple DTS: **Can a sandboxed Mac App Store app use a process-scoped, active Core Graphics mouse-move tap on Dock, and if so what public permission flow is supported?** No private entitlements, global taps or unsandboxed helpers are proposed.
