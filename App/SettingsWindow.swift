import AppKit
import DockStopCore
import ServiceManagement

final class SettingsWindow: NSWindow {
    private let titleLabel = NSTextField(labelWithString: "")
    private let guideLabel = NSTextField(wrappingLabelWithString: "")
    private let counter = NSTextField(labelWithString: "")
    private let displays = NSPopUpButton()
    private let fallback = NSTextField(wrappingLabelWithString: "")
    private let diagnostics = NSTextField(wrappingLabelWithString: "")
    private let loginStatus = NSTextField(wrappingLabelWithString: "")
    private let loginCheckbox = NSButton(checkboxWithTitle: "Start DockStop at login", target: nil, action: nil)
    private let loginSettings = NSButton(title: "Open Login Items…", target: nil, action: nil)
    private let pauseButton = NSButton(title: "Pause", target: nil, action: nil)
    private let choose: (String?) -> Void
    private let pause: () -> Void
    private var choices: [DisplayChoice] = []
    private var loginError: String?

    init(choose: @escaping (String?) -> Void, pause: @escaping () -> Void) {
        self.choose = choose
        self.pause = pause
        super.init(contentRect: NSRect(x: 0, y: 0, width: 560, height: 440),
                   styleMask: [.titled, .closable], backing: .buffered, defer: false)
        title = "DockStop Settings & Diagnostics"
        isReleasedWhenClosed = false
        center()
        let container = NSView()
        contentView = container

        titleLabel.font = .boldSystemFont(ofSize: 18)
        counter.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .medium)
        diagnostics.isSelectable = true
        diagnostics.lineBreakMode = .byCharWrapping
        diagnostics.textColor = .secondaryLabelColor
        fallback.textColor = .secondaryLabelColor
        loginStatus.textColor = .secondaryLabelColor
        displays.setAccessibilityLabel("Display allowed to show the Dock")
        displays.autoenablesItems = false
        displays.target = self
        displays.action = #selector(selectDisplay)
        loginCheckbox.target = self
        loginCheckbox.action = #selector(toggleLogin)
        loginSettings.target = self
        loginSettings.action = #selector(openLoginSettings)
        pauseButton.target = self
        pauseButton.action = #selector(togglePause)
        let permissions = NSButton(title: "Open Permission Settings…", target: self, action: #selector(openPermissions))
        let dock = NSButton(title: "Open Dock Settings…", target: self, action: #selector(openDockSettings))

        let actions = NSStackView(views: [permissions, dock, pauseButton])
        actions.orientation = .horizontal
        actions.spacing = 8
        let login = NSStackView(views: [loginCheckbox, loginSettings])
        login.orientation = .horizontal
        login.spacing = 12
        func separator() -> NSBox {
            let box = NSBox()
            box.boxType = .separator
            box.heightAnchor.constraint(equalToConstant: 1).isActive = true
            return box
        }
        let stack = NSStackView(views: [
            titleLabel, guideLabel, counter, actions, separator(),
            NSTextField(labelWithString: "Allow the Dock on:"), displays, fallback,
            separator(), login, loginStatus, separator(), diagnostics
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -22),
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 22)
        ] + stack.arrangedSubviews.compactMap { view in
            view is NSStackView ? nil : view.widthAnchor.constraint(equalTo: stack.widthAnchor)
        })
    }

    func update(title: String, guidance: String, selection: DisplaySelection, filtered: UInt64,
                diagnostics: String, paused: Bool) {
        titleLabel.stringValue = title
        guideLabel.stringValue = guidance
        counter.stringValue = "Dock hover events filtered: \(filtered)"
        if choices.map(\.id) != selection.choices.map(\.id)
            || choices.map(\.title) != selection.choices.map(\.title)
            || choices.map(\.uuid) != selection.choices.map(\.uuid)
            || displays.numberOfItems == 0 {
            choices = selection.choices
            displays.removeAllItems()
            displays.addItem(withTitle: "Follow the main display")
            for choice in choices {
                displays.menu?.addItem(NSMenuItem(title: choice.title, action: nil, keyEquivalent: ""))
                displays.lastItem?.isEnabled = choice.uuid != nil
            }
        }
        if selection.allowed.savedUUID != nil, !selection.allowed.usesFallback,
           let index = choices.firstIndex(where: { $0.id == selection.allowed.id }) {
            displays.selectItem(at: index + 1)
        } else {
            displays.selectItem(at: 0)
        }
        fallback.stringValue = selection.allowed.usesFallback
            ? "Saved display unavailable. Using the main display until it returns."
            : "Mirrored screens share one selection. Display changes are applied automatically."
        self.diagnostics.stringValue = diagnostics
        pauseButton.title = paused ? "Resume" : "Pause"
        refreshLogin()
    }

    @objc private func selectDisplay() {
        let index = displays.indexOfSelectedItem
        if index == 0 { choose(nil) }
        else if choices.indices.contains(index - 1), let uuid = choices[index - 1].uuid { choose(uuid) }
    }

    private func refreshLogin() {
        let status = SMAppService.mainApp.status
        loginCheckbox.state = status == .enabled || status == .requiresApproval ? .on : .off
        loginCheckbox.isEnabled = status != .notFound
        if let loginError {
            loginStatus.stringValue = loginError
        } else {
            switch status {
            case .enabled: loginStatus.stringValue = "Enabled."
            case .requiresApproval: loginStatus.stringValue = "Approve DockStop in Login Items to finish enabling it."
            case .notRegistered: loginStatus.stringValue = "Off by default. Enable only if you want DockStop to start at login."
            case .notFound: loginStatus.stringValue = "Unavailable for this copy. Try installing DockStop in Applications."
            @unknown default: loginStatus.stringValue = "Login item status unavailable."
            }
        }
    }

    @objc private func toggleLogin() {
        let register = loginCheckbox.state == .on
        do {
            if register { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = register ? "Could not enable start at login. Check Login Items and try again."
                : "Could not disable start at login. Check Login Items and try again."
        }
        refreshLogin()
    }

    @objc private func openLoginSettings() {
        loginError = nil
        SMAppService.openSystemSettingsLoginItems()
    }

    @objc private func openPermissions() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func openDockSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Desktop-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func togglePause() { pause() }
}
