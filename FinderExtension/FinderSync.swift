import Cocoa
import FinderSync

@objc(FinderSync)
final class FinderSync: FIFinderSync {
    private var lastMenuKind: FIMenuKind = .contextualMenuForContainer
    private var mountObservers: [NSObjectProtocol] = []

    override init() {
        super.init()
        updateWatchedDirectories()
        observeVolumeChanges()
    }

    deinit {
        let center = NSWorkspace.shared.notificationCenter
        mountObservers.forEach { center.removeObserver($0) }
    }

    // MARK: - Watched Directories

    private func updateWatchedDirectories() {
        var urls: Set<URL> = [URL(fileURLWithPath: "/")]
        if let mounted = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil,
            options: [.skipHiddenVolumes]
        ) {
            urls.formUnion(mounted)
        }
        FIFinderSyncController.default().directoryURLs = urls
    }

    private func observeVolumeChanges() {
        let center = NSWorkspace.shared.notificationCenter
        let names: [NSNotification.Name] = [
            NSWorkspace.didMountNotification,
            NSWorkspace.didUnmountNotification
        ]
        mountObservers = names.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.updateWatchedDirectories()
            }
        }
    }

    // MARK: - Toolbar Support

    override var toolbarItemName: String {
        L10n.tr("menu.new_file")
    }

    override var toolbarItemToolTip: String {
        L10n.tr("toolbar.tooltip")
    }

    override var toolbarItemImage: NSImage {
        let img = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil)
        img?.isTemplate = true
        return img ?? NSImage()
    }

    // MARK: - Context Menu

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        if menuKind == .contextualMenuForSidebar {
            return nil
        }

        lastMenuKind = menuKind

        let rootMenu = NSMenu(title: "")
        rootMenu.autoenablesItems = false

        let quickAddItem = NSMenuItem(
            title: L10n.tr("menu.add_new_file"),
            action: #selector(addNewFileQuick(_:)),
            keyEquivalent: ""
        )
        quickAddItem.target = self
        quickAddItem.image = symbolImage(named: "plus.square", pointSize: 13.5)
        rootMenu.addItem(quickAddItem)

        let subMenu = NSMenu(title: L10n.tr("menu.new_file"))
        subMenu.autoenablesItems = false

        for template in FileTemplate.all {
            guard let actionSelector = selector(for: template.id) else { continue }
            let item = NSMenuItem(title: template.localizedTitle, action: actionSelector, keyEquivalent: "")
            item.target = self
            item.image = symbolImage(named: template.symbolName, pointSize: 12.5)
            subMenu.addItem(item)
        }

        subMenu.addItem(.separator())

        let customItem = NSMenuItem(title: L10n.tr("menu.custom_name"), action: #selector(createCustom(_:)), keyEquivalent: "")
        customItem.target = self
        customItem.image = symbolImage(named: "pencil", pointSize: 12.5)
        subMenu.addItem(customItem)

        let parentItem = NSMenuItem(title: L10n.tr("menu.new_file"), action: nil, keyEquivalent: "")
        parentItem.image = symbolImage(named: "doc.badge.plus", pointSize: 13.5)
        parentItem.submenu = subMenu
        rootMenu.addItem(parentItem)

        return rootMenu
    }

    private func symbolImage(named name: String, pointSize: CGFloat) -> NSImage? {
        MenuIconRenderer.render(symbolName: name, pointSize: pointSize)
    }

    private func selector(for templateID: String) -> Selector? {
        switch templateID {
        case "txt": return #selector(createTxt(_:))
        case "md": return #selector(createMd(_:))
        case "json": return #selector(createJson(_:))
        case "csv": return #selector(createCsv(_:))
        case "html": return #selector(createHtml(_:))
        case "py": return #selector(createPy(_:))
        case "js": return #selector(createJs(_:))
        case "sh": return #selector(createSh(_:))
        default: return nil
        }
    }

    // MARK: - Menu Actions

    @objc func createTxt(_ sender: Any?) { createTemplate(id: "txt") }
    @objc func createMd(_ sender: Any?) { createTemplate(id: "md") }
    @objc func createJson(_ sender: Any?) { createTemplate(id: "json") }
    @objc func createCsv(_ sender: Any?) { createTemplate(id: "csv") }
    @objc func createHtml(_ sender: Any?) { createTemplate(id: "html") }
    @objc func createPy(_ sender: Any?) { createTemplate(id: "py") }
    @objc func createJs(_ sender: Any?) { createTemplate(id: "js") }
    @objc func createSh(_ sender: Any?) { createTemplate(id: "sh") }

    @objc func addNewFileQuick(_ sender: Any?) {
        createCustom(sender)
    }

    @objc func createCustom(_ sender: Any?) {
        guard let targetDirectory = resolveTargetDirectory() else { return }
        triggerAction(.customPrompt(directoryPath: targetDirectory.path), activatesHost: true)
    }

    private func createTemplate(id: String) {
        guard let targetDirectory = resolveTargetDirectory() else { return }
        triggerAction(.createTemplate(directoryPath: targetDirectory.path, templateID: id, silent: false), activatesHost: false)
    }

    private func resolveTargetDirectory() -> URL? {
        let controller = FIFinderSyncController.default()
        let context: MenuContextKind = (lastMenuKind == .contextualMenuForItems) ? .items : .containerOrToolbar
        return TargetDirectoryResolver.resolve(
            context: context,
            targetedURL: controller.targetedURL(),
            selectedURLs: controller.selectedItemURLs()
        )
    }

    private func triggerAction(_ action: NewFileAction, activatesHost: Bool) {
        guard let url = action.makeURL() else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = activatesHost
        NSWorkspace.shared.open(url, configuration: configuration) { _, error in
            if let error {
                NSLog("FinderExtension failed to open host URL (%@): %@", url.absoluteString, error.localizedDescription)
            }
        }
    }
}
