import Cocoa
import FinderSync

/// Guides the user through enabling the Finder Sync extension in System Settings.
final class OnboardingWindowController: NSWindowController, NSWindowDelegate {
    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let stepsLabel = NSTextField(labelWithString: "")
    private let statusDot = NSView()
    private let statusLabel = NSTextField(labelWithString: "")
    private let openSettingsButton = NSButton(title: "", target: nil, action: nil)
    private let doneButton = NSButton(title: "", target: nil, action: nil)

    private var refreshTimer: Timer?
    private var activeObserver: NSObjectProtocol?

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 278),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("onboarding.title")
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        configureUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopMonitoring()
    }

    private func configureUI() {
        guard let contentView = window?.contentView else { return }

        if let symbol = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil) {
            let config = NSImage.SymbolConfiguration(pointSize: 36, weight: .regular)
            iconView.image = symbol.withSymbolConfiguration(config)
            iconView.contentTintColor = .controlAccentColor
        }
        iconView.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.stringValue = L10n.tr("onboarding.title")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subtitleLabel.font = .systemFont(ofSize: 12)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.lineBreakMode = .byWordWrapping
        subtitleLabel.maximumNumberOfLines = 2
        subtitleLabel.stringValue = L10n.tr("onboarding.subtitle")
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        stepsLabel.font = .systemFont(ofSize: 12)
        stepsLabel.lineBreakMode = .byWordWrapping
        stepsLabel.maximumNumberOfLines = 4
        stepsLabel.stringValue = L10n.tr("onboarding.steps")
        stepsLabel.translatesAutoresizingMaskIntoConstraints = false

        statusDot.wantsLayer = true
        statusDot.layer?.cornerRadius = 5
        statusDot.translatesAutoresizingMaskIntoConstraints = false

        statusLabel.font = .systemFont(ofSize: 12, weight: .medium)
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        openSettingsButton.title = L10n.tr("onboarding.open_settings")
        openSettingsButton.bezelStyle = .rounded
        openSettingsButton.keyEquivalent = "\r"
        openSettingsButton.target = self
        openSettingsButton.action = #selector(openExtensionSettings(_:))
        openSettingsButton.translatesAutoresizingMaskIntoConstraints = false

        doneButton.title = L10n.tr("onboarding.done")
        doneButton.bezelStyle = .rounded
        doneButton.keyEquivalent = "\u{1b}"
        doneButton.target = self
        doneButton.action = #selector(closeWindow(_:))
        doneButton.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(iconView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(stepsLabel)
        contentView.addSubview(statusDot)
        contentView.addSubview(statusLabel)
        contentView.addSubview(openSettingsButton)
        contentView.addSubview(doneButton)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            iconView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 24),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44),

            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 14),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 22),

            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),

            stepsLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            stepsLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            stepsLabel.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 20),

            statusDot.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            statusDot.centerYAnchor.constraint(equalTo: statusLabel.centerYAnchor),
            statusDot.widthAnchor.constraint(equalToConstant: 10),
            statusDot.heightAnchor.constraint(equalToConstant: 10),

            statusLabel.leadingAnchor.constraint(equalTo: statusDot.trailingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            statusLabel.topAnchor.constraint(equalTo: stepsLabel.bottomAnchor, constant: 18),

            doneButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            doneButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            doneButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),

            openSettingsButton.trailingAnchor.constraint(equalTo: doneButton.leadingAnchor, constant: -10),
            openSettingsButton.centerYAnchor.constraint(equalTo: doneButton.centerYAnchor)
        ])
    }

    func showOnboarding() {
        refreshStatus()
        startMonitoring()
        window?.center()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        stopMonitoring()
    }

    private func startMonitoring() {
        stopMonitoring()
        activeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refreshStatus()
        }
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.refreshStatus()
        }
    }

    private func stopMonitoring() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        if let activeObserver {
            NotificationCenter.default.removeObserver(activeObserver)
            self.activeObserver = nil
        }
    }

    private func refreshStatus() {
        let enabled = FIFinderSyncController.isExtensionEnabled
        statusDot.layer?.backgroundColor = (enabled ? NSColor.systemGreen : NSColor.systemOrange).cgColor
        statusLabel.stringValue = enabled
            ? L10n.tr("onboarding.status_enabled")
            : L10n.tr("onboarding.status_disabled")
    }

    @objc private func openExtensionSettings(_ sender: Any?) {
        FIFinderSyncController.showExtensionManagementInterface()
    }

    @objc private func closeWindow(_ sender: Any?) {
        window?.close()
    }
}
