import Cocoa
import FinderSync

@main
struct NewFileMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let statusMenu = NSMenu()
    private lazy var customPromptController = CustomFilePromptController()
    private lazy var onboardingController = OnboardingWindowController()
    private var receivedSilentLaunch = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupEditMenu()
        setupStatusBar()

        DispatchQueue.main.async { [weak self] in
            guard let self, !self.receivedSilentLaunch else { return }
            self.registerEmbeddedFinderExtension {
                DispatchQueue.main.async {
                    if !FIFinderSyncController.isExtensionEnabled {
                        self.onboardingController.showOnboarding()
                    }
                }
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            onboardingController.showOnboarding()
        }
        return true
    }

    private func registerEmbeddedFinderExtension(completion: @escaping () -> Void) {
        guard let appexURL = Bundle.main.builtInPlugInsURL?.appendingPathComponent("FinderExtension.appex"),
              FileManager.default.fileExists(atPath: appexURL.path)
        else {
            completion()
            return
        }

        let pluginID = (Bundle.main.bundleIdentifier ?? "com.appleecosystemfree.rightclick") + ".FinderExtension"
        DispatchQueue.global(qos: .userInitiated).async {
            Self.runPluginkit(arguments: ["-a", appexURL.path])
            if !FIFinderSyncController.isExtensionEnabled {
                Self.runPluginkit(arguments: ["-e", "use", "-i", pluginID])
            }
            completion()
        }
    }

    private static func runPluginkit(arguments: [String]) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        process.arguments = arguments
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            NSLog("Failed to invoke pluginkit %@: %@", arguments.joined(separator: " "), error.localizedDescription)
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard let action = NewFileAction.parse(from: url) else { continue }
            handle(action)
        }
    }

    // MARK: - Edit Menu (Enables Cmd+A/C/V/X/Z in floating prompt)

    private func setupEditMenu() {
        let mainMenu = NSMenu()
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)
        NSApp.mainMenu = mainMenu
    }

    // MARK: - Status Bar

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: L10n.tr("menu.new_file")) {
            image.isTemplate = true
            item.button?.image = image
        } else {
            item.button?.title = "+"
        }
        statusMenu.delegate = self
        item.menu = statusMenu
        statusItem = item
    }

    func menuWillOpen(_ menu: NSMenu) {
        rebuildStatusMenu()
    }

    private func rebuildStatusMenu() {
        statusMenu.removeAllItems()

        let enabled = FIFinderSyncController.isExtensionEnabled
        let statusTitle = enabled ? L10n.tr("status.extension_enabled") : L10n.tr("status.extension_disabled")
        let statusRow = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        statusRow.isEnabled = false
        statusRow.image = NSImage(
            systemSymbolName: enabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
            accessibilityDescription: nil
        )
        statusMenu.addItem(statusRow)

        if !enabled {
            let enableItem = NSMenuItem(
                title: L10n.tr("status.enable_extension"),
                action: #selector(openExtensionSettings(_:)),
                keyEquivalent: ""
            )
            enableItem.target = self
            statusMenu.addItem(enableItem)
        }

        statusMenu.addItem(.separator())

        let desktopItem = NSMenuItem(
            title: L10n.tr("status.new_file_desktop"),
            action: #selector(createFileOnDesktop(_:)),
            keyEquivalent: ""
        )
        desktopItem.target = self
        desktopItem.image = NSImage(systemSymbolName: "menubar.dock.rectangle", accessibilityDescription: nil)
        statusMenu.addItem(desktopItem)

        statusMenu.addItem(.separator())

        let selectItem = NSMenuItem(
            title: L10n.tr("status.select_after_create"),
            action: #selector(toggleSelectInFinder(_:)),
            keyEquivalent: ""
        )
        selectItem.target = self
        selectItem.state = Preferences.shared.selectInFinderAfterCreate ? .on : .off
        statusMenu.addItem(selectItem)

        let openItem = NSMenuItem(
            title: L10n.tr("status.open_after_create"),
            action: #selector(toggleOpenAfterCreate(_:)),
            keyEquivalent: ""
        )
        openItem.target = self
        openItem.state = Preferences.shared.openFileAfterCreate ? .on : .off
        statusMenu.addItem(openItem)

        let loginItem = NSMenuItem(
            title: L10n.tr("status.launch_at_login"),
            action: #selector(toggleLaunchAtLogin(_:)),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state = Preferences.shared.isLaunchAtLoginEnabled ? .on : .off
        statusMenu.addItem(loginItem)

        statusMenu.addItem(.separator())

        let helpItem = NSMenuItem(
            title: L10n.tr("status.onboarding"),
            action: #selector(openOnboarding(_:)),
            keyEquivalent: ""
        )
        helpItem.target = self
        statusMenu.addItem(helpItem)

        let quitItem = NSMenuItem(
            title: L10n.tr("status.quit"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        statusMenu.addItem(quitItem)
    }

    // MARK: - Action Handling

    private func handle(_ action: NewFileAction) {
        switch action {
        case let .createTemplate(directoryPath, templateID, silent):
            if silent {
                receivedSilentLaunch = true
            }
            guard let template = FileTemplate.find(id: templateID) else { return }
            let directoryURL = URL(fileURLWithPath: directoryPath, isDirectory: true)
            do {
                let createdURL = try FileCreator.createFromTemplate(template, in: directoryURL)
                if !silent {
                    applyPostCreationBehavior(for: createdURL)
                }
            } catch {
                if !silent {
                    presentCreationError(error)
                }
            }

        case let .customPrompt(directoryPath):
            let directoryURL = URL(fileURLWithPath: directoryPath, isDirectory: true)
            customPromptController.showPrompt(for: directoryURL) { [weak self] rawName in
                do {
                    let createdURL = try FileCreator.createCustomFile(named: rawName, in: directoryURL)
                    self?.applyPostCreationBehavior(for: createdURL)
                    return nil
                } catch {
                    return error.localizedDescription
                }
            }
        }
    }

    private func applyPostCreationBehavior(for createdURL: URL) {
        if Preferences.shared.selectInFinderAfterCreate {
            NSWorkspace.shared.activateFileViewerSelecting([createdURL])
        }
        if Preferences.shared.openFileAfterCreate {
            NSWorkspace.shared.open(createdURL)
        }
    }

    private func presentCreationError(_ error: Error) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = L10n.tr("error.alert_title")
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: L10n.tr("error.ok"))
        alert.runModal()
    }

    // MARK: - Status Menu Selectors

    @objc private func openExtensionSettings(_ sender: Any?) {
        FIFinderSyncController.showExtensionManagementInterface()
    }

    @objc private func createFileOnDesktop(_ sender: Any?) {
        guard let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first else {
            return
        }
        handle(.customPrompt(directoryPath: desktopURL.path))
    }

    @objc private func toggleSelectInFinder(_ sender: Any?) {
        Preferences.shared.selectInFinderAfterCreate.toggle()
    }

    @objc private func toggleOpenAfterCreate(_ sender: Any?) {
        Preferences.shared.openFileAfterCreate.toggle()
    }

    @objc private func toggleLaunchAtLogin(_ sender: Any?) {
        let next = !Preferences.shared.isLaunchAtLoginEnabled
        do {
            try Preferences.shared.setLaunchAtLoginEnabled(next)
        } catch {
            presentCreationError(error)
        }
    }

    @objc private func openOnboarding(_ sender: Any?) {
        onboardingController.showOnboarding()
    }
}
