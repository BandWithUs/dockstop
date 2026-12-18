# DockStop privacy

DockStop works locally and has no account, telemetry, analytics, or license
server. It does not send cursor coordinates, keystrokes, or diagnostics off
your Mac. Reports shared in GitHub Issues are separate from app operation.

macOS Accessibility access is broader than DockStop's use of it. DockStop
targets `com.apple.dock` using `CGEvent.tapCreateForPid`, for `.mouseMoved`
events only. It uses pointer location and the Option modifier in memory to
decide whether to withhold an eligible hover event from the Dock. It does
not log input contents, modify the pointer, or suppress input globally.
Settings & Diagnostics displays local permission and filter status, an
aggregate filtered-event count, and the installed app's identity and path.

Display selection and setup state are stored in local app preferences.
DockStop uses a local lock and running-app discovery to avoid conflicts with
other editions.
If you opt into start at login, macOS stores a visible Login Item; you can
disable it in DockStop or System Settings. You grant or revoke Accessibility
access through System Settings.

When seeking [support](SUPPORT.md), share only the information needed to
reproduce a problem. Redact usernames in paths, display serial numbers and
other private information. Do not post credentials or unredacted logs.
