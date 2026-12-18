import AppKit
import ApplicationServices
import DockStopCore

final class DockStop: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var status: NSStatusItem!
    private var eventTap: CFMachPort?
    private var eventSource: CFRunLoopSource?
    private var reportedDisabled = false
    private var observation = TapObservation.absent
    private var attachedSince: TimeInterval?
    private var blockedHovers: UInt64 = 0
    private var selection = displaySelection(savedUUID: nil, displays: [], mainDisplay: 0)
    private var paused = false
    private var sleeping = false
    private var terminating = false
    private var health = TapHealth.checking
    private var timer: Timer?
    private var retry = TapRetry()
    private let lease = InstanceLease()
    private var alreadyOwner = false
    private let defaults = UserDefaults.standard
    private let revealNotification = Notification.Name("app.dockstop.revealSettings")
    private let permission = PermissionWording(macOSMajorVersion: ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
    private var permissionSnapshot = (trusted: false, post: false)
    private var dockPID: pid_t?
    private var orientation = DockOrientation.bottom
    private var window: SettingsWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(revealRequested(_:)),
            name: revealNotification, object: String(getpid()), suspensionBehavior: .deliverImmediately)
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "DockStop")
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(workspaceChanged(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(workspaceChanged(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)

        refreshDisplays()
        reconcile()
        guard !terminating else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.reconcile() }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        if !defaults.bool(forKey: "showedSetup") || !alreadyOwner { showSettings() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        terminating = true
        timer?.invalidate()
        timer = nil
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        DistributedNotificationCenter.default().removeObserver(self)
        stopTap()
        lease.release()
        if let status { NSStatusBar.system.removeStatusItem(status) }
    }

    @objc private func revealRequested(_ notification: Notification) { showSettings() }

    @objc private func workspaceChanged(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let id = app.bundleIdentifier, id == "com.apple.dock" || DockStopEdition(rawValue: id) != nil else { return }
        reconcile()
    }

    @objc private func willSleep() {
        sleeping = true
        reconcile()
    }

    @objc private func didWake() {
        sleeping = false
        resetTap()
        refreshDisplays()
        reconcile()
    }

    @objc private func screenChanged() {
        refreshDisplays()
        reconcile()
    }

    private func refreshDisplays() {
        let names: [CGDirectDisplayID: String] = Dictionary(NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
            return (number.uint32Value, screen.localizedName)
        }, uniquingKeysWith: { first, _ in first })
        var count: UInt32 = 0
        var ids: [CGDirectDisplayID] = []
        if CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 {
            ids = Array(repeating: 0, count: Int(count))
            if CGGetOnlineDisplayList(count, &ids, &count) == .success {
                ids = Array(ids.prefix(Int(count)))
            } else {
                ids = Array(names.keys)
            }
        }
        let main = CGMainDisplayID()
        if ids.isEmpty { ids = Array(names.keys) }
        let displays = ids.sorted().compactMap { id -> DisplayDescriptor? in
            let mirror = CGDisplayMirrorsDisplay(id)
            guard mirror != kCGNullDirectDisplay || CGDisplayIsActive(id) != 0 else { return nil }
            let uuid = (CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue())
                .map { CFUUIDCreateString(nil, $0) as String }
            return DisplayDescriptor(edge: DisplayEdge(id: id, bounds: CGDisplayBounds(id)),
                uuid: uuid, name: names[id] ?? "Display", mirrorSource: mirror == kCGNullDirectDisplay ? nil : mirror)
        }
        selection = displaySelection(savedUUID: defaults.string(forKey: "allowedDisplayUUID"), displays: displays, mainDisplay: main)
    }

    private func resolveInstance() -> InstanceDisposition {
        let app = NSRunningApplication.current
        guard let id = app.bundleIdentifier, let edition = DockStopEdition(rawValue: id),
              edition != .legacy, edition != .probe else { return .leaseUnavailable }
        let peers = DockStopEdition.allCases.flatMap {
            NSRunningApplication.runningApplications(withBundleIdentifier: $0.rawValue)
        }.filter { !$0.isTerminated }.compactMap { app -> RunningInstance? in
            guard let id = app.bundleIdentifier else { return nil }
            return RunningInstance(pid: app.processIdentifier, bundleID: id,
                launchedAt: app.launchDate?.timeIntervalSince1970 ?? 0)
        }
        let current = RunningInstance(pid: app.processIdentifier, bundleID: id,
            launchedAt: app.launchDate?.timeIntervalSince1970 ?? 0)
        let result = instanceDisposition(current: current, running: peers,
            lease: lease.acquire(edition: edition), alreadyOwner: alreadyOwner)
        alreadyOwner = result == .proceed
        if !alreadyOwner {
            stopTap()
            lease.release()
        }
        return result
    }

    private func reconcile() {
        guard !terminating else { return }
        let instance = resolveInstance()
        if case .revealExisting(let pid) = instance {
            DistributedNotificationCenter.default().postNotificationName(revealNotification,
                object: String(pid), userInfo: nil, deliverImmediately: true)
            if let existing = NSRunningApplication(processIdentifier: pid) {
                if let url = existing.bundleURL {
                    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
                } else {
                    existing.activate()
                }
            }
            terminating = true
            NSApp.terminate(nil)
            return
        }
        let dock = "com.apple.dock" as CFString
        _ = CFPreferencesAppSynchronize(dock)
        let nextOrientation = DockOrientation(preference: CFPreferencesCopyAppValue("orientation" as CFString, dock) as? String)
        let nextPermission = (trusted: AXIsProcessTrusted(), post: CGPreflightPostEventAccess())
        let nextPID = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")
            .first(where: { !$0.isTerminated })?.processIdentifier
        if nextPID != dockPID || nextPermission != permissionSnapshot || nextOrientation != orientation {
            resetTap()
        }
        dockPID = nextPID
        permissionSnapshot = nextPermission
        orientation = nextOrientation

        func state(_ tap: TapObservation) -> TapHealth {
            tapHealth(paused: paused, sleeping: sleeping, instance: instance, orientation: orientation,
                accessibilityTrusted: permissionSnapshot.trusted, postEventAllowed: permissionSnapshot.post,
                previouslyAttached: defaults.bool(forKey: "previouslyAttached"), dockAvailable: dockPID != nil, tap: tap)
        }
        guard state(.absent) == .checking, let pid = dockPID else {
            resetTap()
            health = state(.absent)
            updateStatus()
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        if let tap = eventTap {
            if !reportedDisabled && CFMachPortIsValid(tap) && CGEvent.tapIsEnabled(tap: tap) {
                observation = .enabled
                if let attachedSince, now - attachedSince >= 10 { retry.reset() }
            } else {
                markDisabled(at: now)
            }
        } else if retry.isReady(at: now) {
            observation = startTap(pid: pid, at: now)
            if observation != .enabled { retry.recordFailure(at: now) }
        }
        health = state(observation)
        updateStatus()
    }

    private func startTap(pid: pid_t, at now: TimeInterval) -> TapObservation {
        let mask = CGEventMask(1) << CGEventType.mouseMoved.rawValue
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let app = Unmanaged<DockStop>.fromOpaque(context).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                app.reportedDisabled = true
                return Unmanaged.passUnretained(event)
            }
            guard type == .mouseMoved, !app.reportedDisabled else { return Unmanaged.passUnretained(event) }
            if shouldBlockDockHover(event.location, displays: app.selection.edges, allowed: app.selection.allowed.id,
                                    temporarilyUnlocked: event.flags.contains(.maskAlternate)) {
                app.blockedHovers &+= 1
                // Drop delivery to Dock only; no coordinate edits, warps, or global suppression.
                return nil
            }
            return Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreateForPid(pid: pid, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return .creationFailed }
        guard let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else {
            CFMachPortInvalidate(tap)
            return .creationFailed
        }
        eventTap = tap
        eventSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        guard CGEvent.tapIsEnabled(tap: tap) else {
            stopTap()
            return .disabled
        }
        attachedSince = now
        defaults.set(true, forKey: "previouslyAttached")
        return .enabled
    }

    private func markDisabled(at now: TimeInterval) {
        stopTap()
        observation = .disabled
        retry.recordFailure(at: now)
    }

    private func resetTap() {
        stopTap()
        observation = .absent
        retry.reset()
    }

    private func stopTap() {
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source = eventSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap = eventTap { CFMachPortInvalidate(tap) }
        eventSource = nil
        eventTap = nil
        reportedDisabled = false
        attachedSince = nil
    }

    private var healthText: (title: String, guidance: String) {
        switch health {
        case .checking: return ("Checking Dock filter…", "Waiting to attach the Dock-only mouse-move filter.")
        case .paused: return ("Paused", "Resume to attach the filter again.")
        case .sleeping: return ("Sleeping", "DockStop will check the Dock and displays again after wake.")
        case .instanceConflict(let id): return ("Another DockStop edition is running", "Quit \(id) before using this copy. DockStop will retry automatically.")
        case .instanceLockBusy: return ("Another copy owns the filter lock", "Quit the other filter before using this copy.")
        case .instanceLockUnavailable: return ("Filter lock unavailable", "DockStop cannot verify exclusive access for this build. The filter is off.")
        case .unsupportedOrientation(let orientation):
            let location = orientation == .left ? "Left" : orientation == .right ? "Right" : "Unknown"
            return ("Unsupported Dock position: \(location)", "Set Position on screen to Bottom in Desktop & Dock settings. Left and right are not supported; DockStop does not restrict or move the pointer.")
        case .missingPermission:
            return ("Permission missing", "In Privacy & Security → \(permission.settingsName), add the installed copy shown below. macOS grants broad access; DockStop uses it only for Dock hover filtering.")
        case .authorizationMismatch:
            return ("Authorization may be stale or mismatched", "In Privacy & Security → \(permission.settingsName), verify the entry is for the installed copy below. If the listed copy is stale, remove that entry, re-add this copy, then quit and relaunch.")
        case .missingDock: return ("Dock process unavailable", "The filter will attach when the Dock returns.")
        case .creationFailed: return ("Dock-only tap could not be created", "DockStop will retry automatically. If this persists, check the authorization and installed copy below.")
        case .disabled: return ("Dock-only tap disabled", "macOS stopped the tap or reported it disabled. DockStop will retry automatically.")
        case .attached: return ("Dock-only filter attached", "With settings or the menu out of the way, move the pointer to an exposed bottom edge on a display other than the chosen one. The filtered count should rise. Hold Option to bypass temporarily.")
        }
    }

    private func updateStatus() {
        status?.button?.appearsDisabled = health != .attached
        status?.button?.toolTip = "DockStop — \(healthText.title)"
        guard let window, window.isVisible else { return }
        let bundle = Bundle.main
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "unknown"
        let pid = dockPID.map { String($0) } ?? "not running"
        let trust = permissionSnapshot.trusted ? "yes" : "no"
        let post = permissionSnapshot.post ? "yes" : "no"
        window.update(title: healthText.title, guidance: healthText.guidance, selection: selection, filtered: blockedHovers,
            diagnostics: "\(bundle.bundleIdentifier ?? "Unknown bundle") · version \(version) (\(build))\n\(bundle.bundleURL.path)\nDock PID: \(pid) · Accessibility trust: \(trust) · Post-event preflight: \(post)",
            paused: paused)
    }

    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        func item(_ title: String, _ action: Selector? = nil, key: String = "") {
            let value = NSMenuItem(title: title, action: action, keyEquivalent: key)
            value.target = self
            menu.addItem(value)
        }
        item(healthText.title)
        item("Dock hover events filtered: \(blockedHovers)")
        menu.addItem(.separator())
        item("Settings & Diagnostics…", #selector(showSettings), key: ",")
        item(paused ? "Resume" : "Pause", #selector(togglePause))
        menu.addItem(.separator())
        item("Quit DockStop", #selector(quit), key: "q")
    }

    @objc private func showSettings() {
        guard !terminating else { return }
        defaults.set(true, forKey: "showedSetup")
        if window == nil {
            window = SettingsWindow(choose: { [weak self] uuid in
                self?.defaults.set(uuid, forKey: "allowedDisplayUUID")
                self?.screenChanged()
            }, pause: { [weak self] in self?.togglePause() })
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        updateStatus()
    }

    @objc private func togglePause() {
        paused.toggle()
        reconcile()
    }

    @objc private func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
let delegate = DockStop()
app.delegate = delegate
app.run()
