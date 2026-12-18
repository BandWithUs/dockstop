import AppKit
import ApplicationServices

// Quartz event coordinates and CGDisplayBounds both use a top-left origin.
struct DisplayEdge {
    let id: CGDirectDisplayID
    let bounds: CGRect
}

func shouldBlockDockHover(_ point: CGPoint, displays: [DisplayEdge], allowed: CGDirectDisplayID,
                          temporarilyUnlocked: Bool) -> Bool {
    guard !temporarilyUnlocked,
          let screen = displays.first(where: { $0.bounds.contains(point) }),
          screen.id != allowed else { return false }
    let edge = screen.bounds.maxY
    guard point.y >= edge - 3 else { return false }
    let below = CGPoint(x: point.x, y: edge + 1)
    return !displays.contains(where: { $0.id != screen.id && $0.bounds.contains(below) })
}

final class DockStay: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var status: NSStatusItem!
    private var eventTap: CFMachPort?
    private var eventSource: CFRunLoopSource?
    private var dockPID: pid_t?
    private var blockedHovers: UInt64 = 0
    private var displays: [DisplayEdge] = []
    private var allowed: CGDirectDisplayID = CGMainDisplayID()
    private var paused = false
    private var failure: String?
    private var permissionTimer: Timer?
    private let defaults = UserDefaults.standard

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "DockStay")
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        refreshDisplays()
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        // Check only; do not prompt for or grant permissions on launch.
        if AXIsProcessTrusted() { startTap() }
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            guard let self else { return }
            if AXIsProcessTrusted() {
                let currentPID = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier
                if self.eventTap != nil && currentPID != self.dockPID { self.stopTap() }
                if self.eventTap == nil && !self.paused { self.startTap() }
            } else if self.eventTap != nil {
                self.stopTap()
            }
        }
        updateStatus()
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        stopTap()
    }

    private func uuid(for id: CGDirectDisplayID) -> String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return String(id) }
        return CFUUIDCreateString(nil, uuid) as String
    }

    @objc private func screenChanged() { refreshDisplays() }

    private func refreshDisplays() {
        displays = NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
            let id = number.uint32Value
            return DisplayEdge(id: id, bounds: CGDisplayBounds(id))
        }
        if let saved = defaults.string(forKey: "allowedDisplayUUID"),
           let match = displays.first(where: { uuid(for: $0.id) == saved }) {
            allowed = match.id
        } else { allowed = CGMainDisplayID() }
    }

    private func startTap() {
        guard eventTap == nil, AXIsProcessTrusted() else { return }
        guard let pid = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier else {
            failure = "Dock process unavailable. Retrying automatically."
            updateStatus()
            return
        }
        // Process-scoped tap only. Never install a session/HID tap or alter coordinates.
        let types: [CGEventType] = [.mouseMoved]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let app = Unmanaged<DockStay>.fromOpaque(context).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = app.eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
                return Unmanaged.passUnretained(event)
            }
            guard !app.paused else { return Unmanaged.passUnretained(event) }
            if shouldBlockDockHover(event.location, displays: app.displays, allowed: app.allowed,
                                    temporarilyUnlocked: event.flags.contains(.maskAlternate)) {
                app.blockedHovers &+= 1
                // Drop delivery to Dock only; no coordinate edits, warps, or global suppression.
                return nil
            }
            return Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreateForPid(pid: pid, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
            failure = "Could not attach Dock-only filter. Check input-control permission."
            updateStatus()
            return
        }
        eventTap = tap
        dockPID = pid
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)!
        eventSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        failure = nil
        updateStatus()
    }

    private func stopTap() {
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source = eventSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap = eventTap { CFMachPortInvalidate(tap) }
        eventSource = nil
        eventTap = nil
        dockPID = nil
        updateStatus()
    }

    private func updateStatus() {
        status?.button?.appearsDisabled = paused || eventTap == nil
        status?.button?.toolTip = paused ? "DockStay paused" : eventTap == nil ? "DockStay needs Accessibility permission" : "DockStay experimental Dock-only filter — hold Option to bypass"
    }

    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        func item(_ title: String, _ action: Selector? = nil) -> NSMenuItem {
            let value = NSMenuItem(title: title, action: action, keyEquivalent: "")
            value.target = self
            menu.addItem(value)
            return value
        }
        _ = item(paused ? "DockStay — Paused" : eventTap == nil ? "DockStay — Not attached" : "DockStay — Dock-only filter attached")
        _ = item("Experimental — cursor movement is untouched")
        _ = item("Dock hover events filtered: \(blockedHovers)")
        if let failure { _ = item(failure) }
        menu.addItem(.separator())
        _ = item("Allow Dock on:")
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { continue }
            let entry = item(screen.localizedName, #selector(chooseDisplay(_:)))
            entry.representedObject = number
            entry.state = number.uint32Value == allowed ? .on : .off
        }
        menu.addItem(.separator())
        _ = item("Hold Option to allow movement temporarily")
        _ = item("Move pointer to chosen screen’s bottom to bring Dock there")
        _ = item(paused ? "Resume" : "Pause", #selector(togglePause))
        if !AXIsProcessTrusted() { _ = item("Open Accessibility Settings…", #selector(openPermissions)) }
        menu.addItem(.separator())
        _ = item("Quit DockStay", #selector(quit))
    }

    @objc private func chooseDisplay(_ sender: NSMenuItem) {
        guard let number = sender.representedObject as? NSNumber else { return }
        allowed = number.uint32Value
        defaults.set(uuid(for: allowed), forKey: "allowedDisplayUUID")
    }
    @objc private func togglePause() {
        paused.toggle()
        if !paused && eventTap == nil { startTap() }
        updateStatus()
    }
    @objc private func openPermissions() {
        // The user explicitly selects this item; macOS handles the actual permission grant.
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    @objc private func quit() { NSApp.terminate(nil) }
}

if CommandLine.arguments.contains("--self-test") {
    let left = DisplayEdge(id: 1, bounds: CGRect(x: 0, y: 0, width: 1920, height: 1080))
    let right = DisplayEdge(id: 2, bounds: CGRect(x: 1920, y: 0, width: 1920, height: 1080))
    let below = DisplayEdge(id: 3, bounds: CGRect(x: 1920, y: 1080, width: 1920, height: 1080))
    let above = DisplayEdge(id: 4, bounds: CGRect(x: 0, y: -1080, width: 1920, height: 1080))
    let p = CGPoint(x: 2200, y: 1079)
    assert(shouldBlockDockHover(p, displays: [left, right], allowed: 1, temporarilyUnlocked: false))
    assert(!shouldBlockDockHover(p, displays: [left, right], allowed: 2, temporarilyUnlocked: false))
    assert(!shouldBlockDockHover(p, displays: [left, right], allowed: 1, temporarilyUnlocked: true))
    assert(!shouldBlockDockHover(p, displays: [left, right, below], allowed: 1, temporarilyUnlocked: false))
    let inside = CGPoint(x: 2200, y: 500)
    assert(!shouldBlockDockHover(inside, displays: [left, right], allowed: 1, temporarilyUnlocked: false))
    let upperEdge = CGPoint(x: 300, y: -1)
    assert(shouldBlockDockHover(upperEdge, displays: [above], allowed: 1, temporarilyUnlocked: false))
    assert(!shouldBlockDockHover(upperEdge, displays: [above, left], allowed: 1, temporarilyUnlocked: false))
    print("Passed: Dock-hover filter eligibility, selected display, Option bypass, stacked travel, normal movement, negative coordinates.")

} else {
    let app = NSApplication.shared
    let delegate = DockStay()
    app.delegate = delegate
    app.run()
}
