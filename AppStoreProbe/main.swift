import AppKit
import ApplicationServices
import DockStopCore

final class DockStopProbe: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var status: NSStatusItem!
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var targetPID: pid_t?
    private var displays: [DisplayEdge] = []
    private var allowed = CGMainDisplayID()
    private var createResult = "Not attempted"
    private var enableResult = "Not attempted"
    private var callbacks: UInt64 = 0
    private var suppressed: UInt64 = 0
    private var disabledByTimeout = false
    private var disabledByUserInput = false

    private var currentDockPID: pid_t? {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.title = "DockStop Probe"
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu

        if CommandLine.arguments.contains("--timed") {
            let seconds = 20
            report("mode=timed window=\(seconds)s")
            attach()
            DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(seconds)) {
                self.report("end of timed window")
                NSApp.terminate(nil)
            }
        } else {
            report("launch (detached)")
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        detach()
    }

    @objc private func attach() {
        detach()
        callbacks = 0
        suppressed = 0
        disabledByTimeout = false
        disabledByUserInput = false
        createResult = "Not attempted"
        enableResult = "Not attempted"
        targetPID = nil
        defer { report("attach result") }
        report("before tap creation")
        guard let pid = currentDockPID else {
            createResult = "Not attempted: Dock process unavailable"
            return
        }
        targetPID = pid
        displays = NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
            let id = number.uint32Value
            return DisplayEdge(id: id, bounds: CGDisplayBounds(id))
        }
        allowed = CGMainDisplayID()
        let mask = CGEventMask(1) << CGEventType.mouseMoved.rawValue
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let probe = Unmanaged<DockStopProbe>.fromOpaque(context).takeUnretainedValue()
            if type == .tapDisabledByTimeout { probe.disabledByTimeout = true }
            if type == .tapDisabledByUserInput { probe.disabledByUserInput = true }
            guard type == .mouseMoved else { return Unmanaged.passUnretained(event) }
            probe.callbacks &+= 1
            if shouldBlockDockHover(event.location, displays: probe.displays, allowed: probe.allowed,
                                    temporarilyUnlocked: event.flags.contains(.maskAlternate)) {
                probe.suppressed &+= 1
                return nil
            }
            return Unmanaged.passUnretained(event)
        }
        guard let created = CGEvent.tapCreateForPid(pid: pid, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: mask, callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
            createResult = "Returned nil"
            return
        }
        guard let runLoopSource = CFMachPortCreateRunLoopSource(nil, created, 0) else {
            CFMachPortInvalidate(created)
            createResult = "Created, but run-loop source unavailable"
            return
        }
        tap = created
        source = runLoopSource
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: created, enable: true)
        enableResult = String(CGEvent.tapIsEnabled(tap: created))
        createResult = "Created"
    }

    @objc private func detach() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
    }

    private func diagnostics() -> [String] {
        let currentPID = currentDockPID.map { String($0) } ?? "none"
        let attemptedPID = targetPID.map { String($0) } ?? "none"
        let enabled = tap.map { String(CGEvent.tapIsEnabled(tap: $0)) } ?? "n/a"
        return [
            "Dock PID: \(currentPID); last attempted PID: \(attemptedPID)",
            "tapCreateForPid: \(createResult)",
            "tapIsEnabled immediately after tapEnable(true): \(enableResult)",
            "tapIsEnabled: \(enabled)",
            "AXIsProcessTrusted: \(AXIsProcessTrusted())",
            "CGPreflightPostEventAccess: \(CGPreflightPostEventAccess())",
            "CGPreflightListenEventAccess: \(CGPreflightListenEventAccess())",
            "Mouse-move callbacks: \(callbacks); suppressed: \(suppressed)",
            "Tap disabled by timeout: \(disabledByTimeout); by user input: \(disabledByUserInput)"
        ]
    }

    private func report(_ stage: String, lines: [String]? = nil) {
        let output = (["[\(stage)]", "Probe PID: \(ProcessInfo.processInfo.processIdentifier)"] + (lines ?? diagnostics()))
            .joined(separator: "\n") + "\n"
        FileHandle.standardOutput.write(Data(output.utf8))
    }

    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, action: Selector? = nil) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }
        let lines = diagnostics()
        report("menu opened", lines: lines)
        for line in lines { add(line) }
        menu.addItem(.separator())
        add("Attach to Dock (allow main display)", action: #selector(attach))
        add("Detach", action: #selector(detach))
        add("Quit DockStop Probe", action: #selector(quit))
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = DockStopProbe()
app.delegate = delegate
app.run()
