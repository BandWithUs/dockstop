# Mac App Store listing draft

**Do not submit:** The sandboxed build is for evaluation. Neither App Sandbox
compatibility nor review eligibility has been established. The free Homebrew
edition and the paid App Store edition are intended to have the same features.

| App Store Connect field | Draft value |
| --- | --- |
| Name | DockStop (reservation pending) |
| Subtitle | Keep the Dock in place |
| Primary category | Utilities |
| Keywords | dock,multi monitor,external display,dual screen,menu bar,workspace,bottom edge |
| Pricing | **$4.99 USD upfront**; select the $4.99 price point with the United States as the base storefront. No in-app purchases or subscriptions. |
| Marketing URL (optional) | https://dockstop.app/ |
| Support URL | TODO: publish and verify a public support page on `dockstop.app`. |
| Privacy Policy URL | TODO: publish and verify a public privacy policy on `dockstop.app`. |
| App Privacy | Data Not Collected; confirm against the final binary and [privacy policy](../PRIVACY.md). |

## Description

Keep the macOS Dock where you expect it. DockStop is a menu bar utility for
extended-display workspaces that keeps the bottom Dock on the display you
choose without restricting how your pointer moves between screens.

- Choose a display or have DockStop follow your main display.
- Hold Option to temporarily let the Dock move, or pause filtering from the menu bar.
- See permission and filter status in Settings & Diagnostics.
- Turn on Start at Login if you want it; it is off by default.

DockStop is for a bottom-positioned Dock with separate Spaces enabled. It
works locally, with no account, subscriptions, or tracking.

## App Review notes (draft)

DockStop prevents Dock relocation caused by hovering at the exposed bottom
edge of another display. It uses the public Core Graphics
`CGEvent.tapCreateForPid` API with an active `.mouseMoved`-only tap targeting
the current `com.apple.dock` process. It drops only eligible pointer-move
delivery to the Dock. Pointer location and the Option modifier are evaluated
in memory. The app does not monitor keystrokes, log input, globally suppress
events, reposition the cursor, or send data off the device.

The app checks Accessibility trust and preflights event posting access;
the tap's actual ability to attach is shown in Settings & Diagnostics.
The user authorizes the installed app in Privacy & Security →
Accessibility (labeled Device Control and Data Access on some macOS
versions). DockStop does not request a separate Input Monitoring grant.
The feasibility probe records the Input Monitoring/listen preflight for
diagnosis only; it is not a feature or a request to monitor other apps.
Update these notes if verified permission requirements differ on the
final sandboxed build. Do not instruct reviewers to disable macOS security.

To test after sandbox feasibility is verified: use two extended displays
with separate Spaces and the Dock on the bottom. With the filter paused
or DockStop closed, confirm that hovering at the exposed bottom edge of
the secondary display moves the Dock. Return it to the selected display,
open DockStop, authorize this copy and confirm **Dock-only filter attached**.
Close the menu and repeat the hover. Check that the Dock stays on the
selected display and the pointer still crosses screens freely; repeat
with Option held and with the filter paused as controls.

## Steve’s submission checklist

- [ ] Check and reserve **DockStop** in [App Store Connect](https://appstoreconnect.apple.com/);
  confirm the Apple Developer team and explicit App ID (`app.dockstop.mas`
  is proposed). Register the ID and create the app record on that team.
- [ ] Install the authorized Mac App Distribution (or Xcode's Apple
  Distribution equivalent) and Mac Installer Distribution identities with
  their private keys, and the matching Mac App Store provisioning profile.
  Use the current [build and export instructions](BUILDING.md#mac-app-store).
- [ ] Clear the [sandbox release gates](appstore-feasibility.md#production-app-release-gates)
  with the actual distribution candidate. Record the result on physical
  displays; do not submit a build that cannot attach or filter.
- [ ] Package a final macOS app icon before validation. Capture review-ready
  macOS screenshots of the actual menu bar and Settings & Diagnostics on a
  supported display setup, without exposing paths or other personal data.
- [ ] Publish the support and privacy pages; verify both URLs externally.
  Fill the app privacy and age-rating forms, review contact details, and
  required contracts, banking and tax setup for paid apps.
- [ ] Set the US base price to $4.99 and review storefront availability.
  Review the listing, verify the local export, and obtain approval before
  any upload, App Review submission, or publication.
