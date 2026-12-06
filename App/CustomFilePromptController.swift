import Cocoa

/// Floating native prompt window for entering a custom file name.
final class CustomFilePromptController: NSWindowController, NSTextFieldDelegate {
    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let locationLabel = NSTextField(labelWithString: "")
    private let nameField = NSTextField()
    private let errorLabel = NSTextField(labelWithString: "")
    private let createButton = NSButton(title: "", target: nil, action: nil)
    private let cancelButton = NSButton(title: "", target: nil, action: nil)

    private var onCreateHandler: ((String) -> String?)?

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 390, height: 168),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("prompt.title")
        window.level = .floating
        window.isReleasedWhenClosed = false
        super.init(window: window)
        configureUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configureUI() {
        guard let contentView = window?.contentView else { return }

        if let symbol = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil) {
            let config = NSImage.SymbolConfiguration(pointSize: 28, weight: .regular)
            iconView.image = symbol.withSymbolConfiguration(config)
            iconView.contentTintColor = .controlAccentColor
        }
        iconView.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.stringValue = L10n.tr("prompt.title")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        locationLabel.font = .systemFont(ofSize: 11)
        locationLabel.textColor = .secondaryLabelColor
        locationLabel.lineBreakMode = .byTruncatingMiddle
        locationLabel.translatesAutoresizingMaskIntoConstraints = false

        nameField.placeholderString = L10n.tr("prompt.placeholder")
        nameField.delegate = self
        nameField.translatesAutoresizingMaskIntoConstraints = false

        errorLabel.font = .systemFont(ofSize: 11)
        errorLabel.textColor = .systemRed
        errorLabel.lineBreakMode = .byWordWrapping
        errorLabel.isHidden = true
        errorLabel.translatesAutoresizingMaskIntoConstraints = false

        createButton.title = L10n.tr("prompt.create")
        createButton.bezelStyle = .rounded
        createButton.keyEquivalent = "\r"
        createButton.target = self
        createButton.action = #selector(handleCreate(_:))
        createButton.translatesAutoresizingMaskIntoConstraints = false

        cancelButton.title = L10n.tr("prompt.cancel")
        cancelButton.bezelStyle = .rounded
        cancelButton.keyEquivalent = "\u{1b}"
        cancelButton.target = self
        cancelButton.action = #selector(handleCancel(_:))
        cancelButton.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(iconView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(locationLabel)
        contentView.addSubview(nameField)
        contentView.addSubview(errorLabel)
        contentView.addSubview(cancelButton)
        contentView.addSubview(createButton)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            iconView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 18),
            iconView.widthAnchor.constraint(equalToConstant: 32),
            iconView.heightAnchor.constraint(equalToConstant: 32),

            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),

            locationLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            locationLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            locationLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),

            nameField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            nameField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            nameField.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 14),

            errorLabel.leadingAnchor.constraint(equalTo: nameField.leadingAnchor),
            errorLabel.trailingAnchor.constraint(equalTo: nameField.trailingAnchor),
            errorLabel.topAnchor.constraint(equalTo: nameField.bottomAnchor, constant: 6),

            createButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            createButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            createButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 84),

            cancelButton.trailingAnchor.constraint(equalTo: createButton.leadingAnchor, constant: -8),
            cancelButton.centerYAnchor.constraint(equalTo: createButton.centerYAnchor),
            cancelButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)
        ])
    }

    func showPrompt(for directoryURL: URL, onCreate: @escaping (String) -> String?) {
        onCreateHandler = onCreate
        let stem = L10n.tr("default.untitled_stem")
        nameField.stringValue = "\(stem).txt"
        locationLabel.stringValue = L10n.tr("prompt.location", directoryURL.lastPathComponent)
        errorLabel.stringValue = ""
        errorLabel.isHidden = true

        guard let window else { return }
        window.center()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(nameField)

        DispatchQueue.main.async { [weak self] in
            guard let self, let editor = self.nameField.currentEditor() else { return }
            editor.selectedRange = NSRange(location: 0, length: stem.utf16.count)
        }
    }

    func controlTextDidChange(_ obj: Notification) {
        if !errorLabel.isHidden {
            errorLabel.isHidden = true
            errorLabel.stringValue = ""
        }
    }

    @objc private func handleCreate(_ sender: Any?) {
        let name = nameField.stringValue
        if let errorMessage = onCreateHandler?(name) {
            errorLabel.stringValue = errorMessage
            errorLabel.isHidden = false
            NSSound.beep()
            return
        }
        window?.orderOut(nil)
    }

    @objc private func handleCancel(_ sender: Any?) {
        window?.orderOut(nil)
    }
}
