# Release references

Checked December 18, 2026. Recheck current rules at submission. These are research pointers, not an App Review approval or a guarantee that a process tap works in the sandbox.

- Apple App Review Guidelines, especially 2.4.5: sandboxing, Xcode packaging, self-contained installation, consent for login behavior and restrictions on installing/downloading extra code. https://developer.apple.com/app-store/review/guidelines/
- Apple App Sandbox overview: https://developer.apple.com/documentation/security/app-sandbox
- Apple sandbox configuration: https://developer.apple.com/documentation/xcode/configuring-the-macos-app-sandbox
- Apple DTS discussion on sandbox and Accessibility: https://developer.apple.com/forums/thread/789663 — Apple DTS states sandboxed apps cannot use Accessibility APIs and asks about the specific use case because alternate compatible APIs may exist. This must not be generalized into a proven answer about DockStay's Core Graphics operation without testing.
- Actual public process-tap API: https://developer.apple.com/documentation/coregraphics/cgevent/tapcreateforpid(pid:place:options:eventsofinterest:callback:userinfo:)
- Apple notarization: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution
- Homebrew Cask Cookbook, including app artifacts, versions, URLs and checksums: https://docs.brew.sh/Cask-Cookbook
- Homebrew tap creation and maintenance: https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap
- Comparable paid/free App Store utility (behavior comparison only; internal implementation unknown): https://apps.apple.com/us/app/docklock-lite/id6741814079

## Evidence provenance

Baseline source was created locally for this task. No third-party implementation was copied into it. Earlier experiments used pointer constraints; that approach was rejected by the owner and removed from the current baseline. The current process-scoped approach became user-confirmed working after refreshing permission and relaunching. The owner explicitly requires unrestricted pointer movement.

The earlier test script ran `assert` self-tests from an optimized executable. Swift optimized builds normally disable assertions; those printed “passed” messages must not be counted as meaningful automated validation. The handoff calls this out as a release blocker.
