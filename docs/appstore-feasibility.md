# Mac App Store feasibility — PENDING

Apple requires App Sandbox for Mac App Store apps. Apple DTS [notes that sandboxed apps cannot use Accessibility APIs and suggests examining the specific use case](https://developer.apple.com/forums/thread/789663). This does not settle whether a sandboxed app can use the public [Core Graphics process tap](https://developer.apple.com/documentation/coregraphics/cgevent/tapcreateforpid(pid:place:options:eventsofinterest:callback:userinfo:)) for **active filtering** or whether App Review would accept it. A listen-only tap, a permission toggle or a successful build is not evidence of suppression. See the [release references](../baseline/v0.2/RELEASE-REFERENCES.md).

## Probe

The probe bypasses the production app's instance-lock and Accessibility
preconditions so it can isolate an attempted tap creation. A successful
probe alone is not evidence that the full sandboxed app works.

`AppStoreProbe/DockStopProbe.xcodeproj` is a standalone Xcode app target with a local dependency on `DockStopCore`. It requests only `com.apple.security.app-sandbox = true`. Its bundle ID, `app.dockstop.appstore-probe`, is for testing only. The probe does not share preferences or a signing identity with the baseline.

On explicit **Attach to Dock**, the probe snapshots the display geometry and allows the main display. It installs a `.defaultTap` with `CGEvent.tapCreateForPid` on the current `com.apple.dock` PID, subscribes only to `.mouseMoved`, and returns `nil` when the shared rule matches. It does not use AX or event-access preflight results to gate the attempt. Reopen the menu to see the tap creation result, attempted and current Dock PIDs, current enablement, `AXIsProcessTrusted`, `CGPreflightPostEventAccess`, `CGPreflightListenEventAccess`, mouse-move callbacks and suppressed-event counts. No input content or coordinates are retained or logged. The probe deliberately does not request permission, reattach automatically or recover a disabled tap; attach again after a Dock restart or display layout change.

## Observed on the macOS VM — 2026-12-18

Ran `scripts/build-appstore-probe.sh --timed` and then `scripts/build-appstore-probe.sh --control` in the same logged-in desktop session, with no TCC or System Settings changes. Both builds succeeded and passed `codesign --verify --strict --verbose=2`. Both were ad-hoc signed: the sandboxed app used only the entitlement below, and the control used the same source with a separate test bundle ID and no entitlements.

```text
ProductName:		macOS
ProductVersion:		26.6.2
BuildVersion:		25G83
Darwin ip-172-16-255-2.us-west-2.compute.internal 25.6.0 Darwin Kernel Version 25.6.0: Fri Jul 31 19:16:43 PDT 2026; root:xnu-12377.161.14~5/RELEASE_ARM64_VMAPPLE arm64
Xcode 26.6
Build version 17F113
```

Sandboxed app, `codesign -d --entitlements -`:

```text
Executable=/Users/devin/repos/dockstay/build/appstore-probe/run.ioyGbl/Build/Products/Release/DockStopProbe.app/Contents/MacOS/DockStopProbe
[Dict]
	[Key] com.apple.security.app-sandbox
	[Value]
		[Bool] true
```

The same command for the control returned only:

```text
Executable=/Users/devin/repos/dockstay/build/appstore-probe/run.8Yfh01/Build/Products/Release/DockStopProbe.app/Contents/MacOS/DockStopProbe
```

| Observation | Sandboxed (PID 6333) | Unsandboxed control (PID 8380) |
| --- | --- | --- |
| Dock PID targeted | 682 | 682 |
| AX trusted / preflight post / preflight listen | `false / false / false` | `false / false / false` |
| `tapCreateForPid` | Returned `nil` | Returned `nil` |
| `tapEnable(true)` / `tapIsEnabled` | Not attempted / n/a | Not attempted / n/a |
| Mouse-move callbacks / suppressed after 20 seconds | `0 / 0` | `0 / 0` |

<details>
<summary>Raw sandboxed probe output</summary>

```text
[mode=timed window=20s]
Probe PID: 6333
Dock PID: 682; last attempted PID: none
tapCreateForPid: Not attempted
tapIsEnabled immediately after tapEnable(true): Not attempted
tapIsEnabled: n/a
AXIsProcessTrusted: false
CGPreflightPostEventAccess: false
CGPreflightListenEventAccess: false
Mouse-move callbacks: 0; suppressed: 0
Tap disabled by timeout: false; by user input: false
[before tap creation]
Probe PID: 6333
Dock PID: 682; last attempted PID: none
tapCreateForPid: Not attempted
tapIsEnabled immediately after tapEnable(true): Not attempted
tapIsEnabled: n/a
AXIsProcessTrusted: false
CGPreflightPostEventAccess: false
CGPreflightListenEventAccess: false
Mouse-move callbacks: 0; suppressed: 0
Tap disabled by timeout: false; by user input: false
[attach result]
Probe PID: 6333
Dock PID: 682; last attempted PID: 682
tapCreateForPid: Returned nil
tapIsEnabled immediately after tapEnable(true): Not attempted
tapIsEnabled: n/a
AXIsProcessTrusted: false
CGPreflightPostEventAccess: false
CGPreflightListenEventAccess: false
Mouse-move callbacks: 0; suppressed: 0
Tap disabled by timeout: false; by user input: false
[end of timed window]
Probe PID: 6333
Dock PID: 682; last attempted PID: 682
tapCreateForPid: Returned nil
tapIsEnabled immediately after tapEnable(true): Not attempted
tapIsEnabled: n/a
AXIsProcessTrusted: false
CGPreflightPostEventAccess: false
CGPreflightListenEventAccess: false
Mouse-move callbacks: 0; suppressed: 0
Tap disabled by timeout: false; by user input: false
```

</details>

Neither probe emitted stderr. `tapCreateForPid` returned no separate error value. The immediate sandbox log capture contained only the header. The later control log capture picked up this **delayed report about the sandboxed PID**, with incident time `2026-12-18 09:46:30.966 PST`; the report also printed `Failed to symbolicate: NULL symbolicator`:

```text
2026-12-18 09:48:27.232 E  sandboxd[149:5deb] [com.apple.sandbox.reporting:violation] Sandbox: DockStopProbe(6333) deny(1) mach-lookup com.apple.universalaccessAuthWarn
```

The capture also listed `siriknowledged(703) deny(1) file-read-data` against the control app bundle (and four duplicate reports), not a denial against control PID 8380. Both builds reported nonfatal AppIntents metadata and traditional headermap warnings.

**Interpretation:** Neither probe could create the active tap in this session. Synthetic movement was not attempted because there was no tap to receive callbacks. The denied Mach lookup shows the sandbox was active, but does not establish why the creation call returned `nil`; the unsandboxed control also returned `nil` with all three permission checks false. Results with permission granted, real display behavior, and App Review remain unverified.

## Production app release gates

- **Instance lock:** The initial sandboxed app was denied access to
  `~/Library/.app.dockstop.filter.lock`. DockStop now locks inside the app's
  Application Support directory or the configured App Group container.
  On the macOS 26.6.2 VM, the sandbox-only, ad-hoc signed app held the lock
  in its container (a second `flock` returned `EWOULDBLOCK`), and a later
  community launch reported the App Store edition as a conflict.
  The sandboxed production app reached the Accessibility permission gate,
  not tap creation: trust and event-posting preflight were both false.
  Verify shared locking with authorized builds when the
  [optional App Group](BUILDING.md#edition-switching-and-instance-locks)
  is configured on both.
- **Permission and Dock behavior:** With permissions granted on a test Mac,
  verify that the signed sandboxed candidate reads Dock orientation
  correctly (including left/right rejection), attaches its active Dock-only
  tap and actually prevents relocation on extended displays. The probe
  comparison above is not a substitute for those tests.
- **Privacy manifest:** The manifest declares app-owned defaults (`CA92.1`),
  local elapsed-time calculations (`35F9.1`), and `fstat` on the lock
  within the app or group container (`C617.1`). Apple’s
  [required-reason API list](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
  does not list the `CFPreferences` APIs used to read Dock orientation.
  No disk-space API is used. Run Apple's validation on the final build.
- **Review:** Confirm the approved entitlement and permission path and run
  Apple's validation on the signed archive. A working sandboxed app isn't
  itself an App Review approval.

## Physical multi-display validation (Steve) — PENDING

1. Use a test Mac with at least two extended displays. Leave separate Spaces enabled and put the Dock on the bottom. Quit other DockStop copies without replacing or re-signing the installed v0.2. Reproduce relocation to a non-main display with no filter running.
2. Build, sign, inspect and launch the **sandboxed** probe from the repository root using Xcode 15 or newer:

   ```sh
   scripts/build-appstore-probe.sh --manual
   ```

   Confirm `entitlements.log` shows only App Sandbox. The CI build is unsigned and compile-only. Use `--timed` for an automatic attach and a 20-second callback count, or `--control` for a separate unsandboxed timed run after quitting the sandboxed copy.
3. With the probe detached, return the Dock to the main display and open the menu to record the initial diagnostics. Select **Attach to Dock (allow main display)**. With the menu closed and Option released, hover at the exposed **bottom edge of the secondary display** as in the baseline. Check that the cursor reaches the edge and crosses displays freely. Reopen the menu for the after-counters. Repeat with Option held and with the probe detached as controls, returning the Dock to the main display each time.
4. Quit the probe and share the logs from the printed run directory. Include hardware, display arrangement and scaling, Dock position/auto-hide, separate Spaces, and the actual Accessibility and Input Monitoring settings for the test identity. Record whether relocation was prevented and pointer motion remained free; a rising suppression count with continued relocation does **not** pass. Preserve exact errors (or `nil`) and any delayed denials from `log show --last 10m --style compact --info --predicate 'subsystem BEGINSWITH "com.apple.sandbox" AND eventMessage CONTAINS[c] "DockStopProbe"'`. If authorized, retest permissions via System Settings for the isolated test identity only; never edit/reset TCC or disable protections.

If the unsigned CI build passes, only compilation is established. If a signed sandbox probe works locally, App Review remains unverified. If it fails, record the exact stage and compare with the known unsandboxed control on the same Mac before attributing it to App Sandbox. If still unclear, prepare the probe and this question for Apple DTS: **Can a sandboxed Mac App Store app use a process-scoped, active Core Graphics mouse-move tap on Dock, and if so what public permission flow is supported?** No private entitlements, global taps or unsandboxed helpers are proposed.
