# Decisions before release

The product name is **DockStop**. The GitHub repository and the installed DockStay v0.2 app are unchanged. The development and probe bundle IDs are placeholders, not production reservations.

| Decision | Evidence / next step |
| --- | --- |
| App Store Connect name reservation for “DockStop” | **Pending.** Have the owner check the name in the authorized App Store Connect team and confirm reservation before finalizing production bundle IDs. A public App Store search cannot confirm name availability or reservations. No app record or reservation was created. |
| `dockstop.app` domain | On **2026-12-18 UTC**, [RDAP](https://rdap.org/domain/dockstop.app) redirected to the [Google Registry endpoint](https://pubapi.registry.google/rdap/domain/dockstop.app), which returned HTTP 404 with RDAP `errorCode: 404` (`Not Found`). No registration record was found at lookup; this is not a guarantee of registrability, price, or availability at purchase. Confirm with a registrar if the owner wants the domain. No purchase or registration was attempted. |
| Production bundle-ID namespace | Choose an owner-controlled namespace after the domain and App Store Connect naming checks. Choose distinct IDs for development, community and store and plan the [controlled upgrade](STATUS.md#build-identities). |
| GitHub repository rename | Decide whether to rename `BandWithUs/dockstay` and when to coordinate links, clone URLs, release infrastructure, and the tap. No rename in this PR. |
| Copyright holder and license | Confirm the holder and final license before publishing; the archive records the prototype's stated MIT terms. |
| Apple Developer Team ID | Confirm which authorized team owns distribution identities and App Store Connect records. Keep credentials out of the repository and chat. |
| Support and privacy URLs | Confirm owner-controlled public URLs before preparing the listing; do not assume `dockstop.app` is owned. |
| Upfront App Store price | Choose an amount only if the sandbox route is feasible; no subscription or feature gating. |
