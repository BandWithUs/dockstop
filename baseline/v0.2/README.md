# DockStay — experimental Dock-only filter

Native macOS menu-bar prototype for preventing hover-triggered Dock relocation while leaving pointer movement untouched. This version replaces the earlier cursor-boundary design completely.

## Implementation

Uses the public `CGEvent.tapCreateForPid` API, scoped to the `com.apple.dock` process. Only `mouseMoved` events destined for Dock are eligible for suppression, and only in the last three points at exposed bottom edges of non-selected displays. It does not install a global session or HID filter, alter event locations, warp the cursor, intercept clicks or drags, or subscribe to keyboard events. Hold Option to bypass suppression. The menu displays a filtered-event counter for diagnosis. The app reattaches when Dock restarts.

## Status and limits

Compiles and passes automated geometry/filter-eligibility tests. Live prevention is NOT verified. Dock migration might be triggered by WindowServer before a process-scoped event tap sees it. In that case this approach will not work; there is intentionally no fallback to limiting the cursor. Suppressing Dock hover can also affect Dock hover behavior in the guarded region. Designed for a bottom-positioned Dock on extended displays. Does not forcibly relocate the Dock at startup or wake.

## Build and use

Run `sh build.sh`; output is `build/DockStay.app`. Quit an earlier copy before opening this version. Grant the macOS Accessibility/input-control permission only if you want to test the filter. The app checks permission without requesting it on launch. Choose the allowed display from its menu, then move the pointer to that display’s bottom to place the Dock there. Test the other displays’ bottom edges and inspect the counter. Pause or quit at any time.

The permission is broad at the OS level, but the source only attaches to Dock hover events. The app has no dependencies, networking, input logging, system extensions, or automatic login installation. The binary is locally ad-hoc signed and not notarized.

## License

MIT. Permission is granted, free of charge, to use, copy, modify, merge, publish, distribute, sublicense, and/or sell this software, subject to including this notice. THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND.
