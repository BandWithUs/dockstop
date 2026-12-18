# Decisions before release

The product name is **DockStop** and the GitHub repository is [`BandWithUs/dockstop`](https://github.com/BandWithUs/dockstop). The installed DockStay v0.2 app is unchanged. The development and probe use `app.dockstop.dev` and `app.dockstop.appstore-probe`; these are not production reservations.

| Decision | Evidence / next step |
| --- | --- |
| App Store Connect name reservation for “DockStop” | **Pending.** Have the owner check the name in the authorized App Store Connect team and confirm reservation before finalizing production bundle IDs. A public App Store search cannot confirm name availability or reservations. No app record or reservation was created. |
| `dockstop.app` domain | **Owner-confirmed on 2026-12-18:** the domain is registered and managed in the owner's Vercel account. This supersedes the earlier [Google Registry RDAP lookup](https://pubapi.registry.google/rdap/domain/dockstop.app), which returned HTTP 404 (`Not Found`) on 2026-12-18 UTC before that confirmation. No DNS changes were made for this work. |
| Production bundle IDs | **Proposed:** `app.dockstop.community` (used by the unrun community workflow scaffold) and `app.dockstop.mas`. Neither is finalized; wait for the App Store Connect name reservation and plan the [controlled upgrade](STATUS.md#build-identities). |
| Copyright holder and license | Confirm the holder and final license before publishing; the archive records the prototype's stated MIT terms. |
| Apple Developer Team ID | Confirm which authorized team owns distribution identities and App Store Connect records. Keep credentials out of the repository and chat. |
| Support and privacy URLs | [Support](https://dockstop.app/support/) and [privacy](https://dockstop.app/privacy/) pages are live and listed in the [App Store draft](appstore-listing.md). Reverify before submission. |
| Upfront App Store price | **Decided: $4.99 USD** if sandbox-feasible; no subscription or feature gating. The Homebrew edition remains free. |
