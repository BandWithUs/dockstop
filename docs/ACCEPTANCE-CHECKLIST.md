# Physical Mac acceptance checklist — pending

Compilation and unit tests do not prove that Dock relocation is blocked. Test
on a physical Mac with real extended displays (two, plus a three-display run
where available), a bottom-positioned Dock and **Displays have separate Spaces**
enabled. Close the DockStop menu before each live hover trial; reopen it only
to read diagnostics. Observe the Dock itself and the counter. A rising counter
without preventing relocation is a failure.

For each configuration record date, tester, commit/artifact checksum, app
version/build/bundle ID/install path and signing channel, macOS version and
build, Mac model/architecture, display arrangement/resolution/scaling, Dock
position and auto-hide setting, and separate Spaces setting. Record pass, fail,
pending or not applicable with evidence and actual behavior for every check.
All unchecked items below are pending, not a support claim.

Use a dedicated test installation. Quit existing DockStay and the standalone
probe, except during the explicit conflict checks; never test with competing
active filters. Do not overwrite, re-sign or revoke permissions from the
owner's working installation. Leave system security settings intact.

## Core behavior and displays

- [ ] With the filter paused, start with the Dock on the chosen display and
  reproduce relocation to another screen by hovering at an exposed bottom edge.
  If the baseline does not reproduce, mark the comparison inconclusive.
- [ ] Resume, start with the Dock on the chosen display again and repeat at
  each nonchosen display. It should stay on the chosen display and the filtered
  counter should increase. Verify normal Dock behavior at the chosen edge.
- [ ] Check both **Follow main display** (including a primary-display change)
  and a specific saved selection. With the saved display unplugged, verify
  fallback to the main display; reconnect and verify the saved choice returns.
  Check similarly named displays and the selector for mirrored screens.
- [ ] Repeat the off/on comparison with side-by-side and stacked arrangements,
  negative origins, Retina/mixed scaling and changed scaling. Verify the cursor
  crosses normally into a display below and can reach an exposed physical edge.
  Check mirroring and return to extended mode; check single-display fallback.
- [ ] Check ordinary clicks, drags, scrolling, keyboard input and other apps'
  hover behavior. The pointer must not warp, stick, or be confined.
- [ ] Option held allows the baseline relocation; release Option, re-establish
  the chosen starting display and confirm prevention returns. Pause detaches
  the filter and Resume restores it. Neither action changes cursor movement.
- [ ] Repeat with Dock auto-hide on and off, and when changing Spaces or
  entering/exiting full-screen. Test left and right Dock positions separately:
  each detaches the tap; returning to Bottom restores filtering.

## Permission, process and lifecycle

- [ ] Exercise missing/denied, granted, revoked and stale authorization on the
  test identity. Verify the status and attachment match actual behavior, and
  recovery after manually re-adding that copy and relaunching. Do not reset TCC.
- [ ] Relaunch the same edition with its settings window closed; verify the
  original window is revealed and no second instance remains. With a second
  current edition, verify that only the original owns the filter. With legacy
  DockStay or the probe already running, verify that DockStop refuses to attach;
  quit them before live filtering tests.
- [ ] Restart the Dock on the test Mac; after its PID changes, confirm
  DockStop rejoins the new Dock and still passes the menu-closed comparison.
  Repeat after sleep/wake, display sleep/wake and display disconnect/reconnect;
  check that diagnostics do not falsely report a healthy attachment.
- [ ] Quit DockStop; verify the menu item disappears and relocation works
  without its filter. Verify a fresh install does not register a login item.
  Opt in, log out and back in to verify launch, then disable and repeat to
  verify removal in System Settings and that the app no longer starts.
- [ ] Review the source for a Dock-PID-only mouse-move tap and no global
  suppression or pointer changes. While testing, check diagnostic output for
  no input contents and observe whether there is unexpected network activity.

## Packaging and controlled upgrade

- [ ] Repeat the runtime checks for the actual signed/notarized community
  artifact and the same artifact installed through the cask. Verify ZIP
  checksum, signing identity, hardened runtime and stapled ticket, and normal
  Gatekeeper assessment without a bypass. Follow the
  [separate sandbox probe protocol](appstore-feasibility.md) if applicable.
- [ ] Test a controlled update within the same channel: verify preferences,
  display selection, permission identity, and single-filter behavior across
  the upgrade. For a move from the prototype or dev edition, treat the
  community app as a new identity; confirm its own permission grant, keep the
  old install untouched, and run the menu-closed baseline comparison again.
- [ ] Verify cask uninstall removes the app without touching TCC or adding any
  agent. Disable opt-in login launch before uninstall if it was enabled.
