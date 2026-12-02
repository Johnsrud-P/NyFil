import AppKit
import FinderSync
import os

@objc(NyfilFinderExtension)
final class NyfilFinderExtension: FIFinderSync {
    private let controller = FIFinderSyncController.default()
    private let logger = Logger(subsystem: "no.nyfil.mac", category: "Finder")

    override init() {
        super.init()

        var folders: Set<URL> = [
            URL(fileURLWithPath: "/", isDirectory: true),
            URL(fileURLWithPath: "/Volumes", isDirectory: true)
        ]
        if let account = getpwuid(getuid()), let home = account.pointee.pw_dir {
            folders.insert(URL(fileURLWithPath: String(cString: home), isDirectory: true))
        }
        controller.directoryURLs = folders
        logger.info("Nyfil er lastet i Finder.")
    }

    /// Mappene som ble vist i «Flytt til» sist menyen ble bygget. Menyvalgets tag peker hit.
    private var menuRecentFolders: [URL] = []

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard let target = controller.targetedURL(), target.isFileURL else { return nil }
        let settings = NyfilSettings.load()
        let kinds = settings.enabledKinds
        let options = NSMenu(title: "NyFil")

        /// Legger til en skillelinje bare når det kommer noe etter filtypene.
        func addActions(_ items: [NSMenuItem]) {
            guard !items.isEmpty else { return }
            if options.numberOfItems > 0 { options.addItem(.separator()) }
            items.forEach(options.addItem)
        }

        switch menuKind {
        case .contextualMenuForContainer:
            addNewFileItems(kinds, to: options)
            addActions(settings.showCopyPath ? [copyPathItem(count: 1)] : [])
        case .contextualMenuForItems:
            let selected = controller.selectedItemURLs() ?? []
            guard !selected.isEmpty else { return nil }
            if selected.count == 1, isPlainFolder(target) {
                addNewFileItems(kinds, to: options)
            }
            var actions: [NSMenuItem] = []
            if settings.showRename, selected.count == 1 {
                let rename = NSMenuItem(title: "Endre navn …", action: #selector(renameItem(_:)), keyEquivalent: "")
                rename.target = self
                actions.append(rename)
            }
            if settings.showMove { actions.append(moveItem(for: selected)) }
            if settings.showCopyPath { actions.append(copyPathItem(count: selected.count)) }
            addActions(actions)
        case .contextualMenuForSidebar:
            guard isPlainFolder(target) else { return nil }
            addNewFileItems(kinds, to: options)
        default:
            return nil
        }

        guard options.numberOfItems > 0 else { return nil }
        let root = NSMenuItem(title: "NyFil", action: nil, keyEquivalent: "")
        root.submenu = options
        let menu = NSMenu()
        menu.addItem(root)
        return menu
    }

    private func isPlainFolder(_ url: URL) -> Bool {
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        return values?.isDirectory == true && values?.isPackage != true
    }

    private func addNewFileItems(_ kinds: [FileKind], to menu: NSMenu) {
        for kind in kinds {
            let item = NSMenuItem(title: kind.title, action: #selector(createFile(_:)), keyEquivalent: "")
            item.target = self
            item.tag = kind.rawValue
            menu.addItem(item)
        }
    }

    private func copyPathItem(count: Int) -> NSMenuItem {
        let item = NSMenuItem(title: count > 1 ? "Kopier stier" : "Kopier sti",
                              action: #selector(copyPath(_:)), keyEquivalent: "")
        item.target = self
        return item
    }

    private func moveItem(for selected: [URL]) -> NSMenuItem {
        let parents = Set(selected.map { $0.standardizedFileURL.deletingLastPathComponent().path })
        menuRecentFolders = RecentFolders.load().filter { !(parents.count == 1 && parents.contains($0.path)) }

        let move = NSMenuItem(title: "Flytt til", action: nil, keyEquivalent: "")
        let options = NSMenu(title: "Flytt til")
        for (index, folder) in menuRecentFolders.enumerated() {
            let item = NSMenuItem(title: folder.lastPathComponent, action: #selector(moveToRecent(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            let icon = NSWorkspace.shared.icon(forFile: folder.path)
            icon.size = NSSize(width: 16, height: 16)
            item.image = icon
            options.addItem(item)
        }
        if !menuRecentFolders.isEmpty { options.addItem(.separator()) }
        let choose = NSMenuItem(title: "Velg mappe …", action: #selector(moveToChosenFolder(_:)), keyEquivalent: "")
        choose.target = self
        options.addItem(choose)
        move.submenu = options
        return move
    }

    @objc private func copyPath(_ sender: NSMenuItem) {
        var urls = controller.selectedItemURLs() ?? []
        if urls.isEmpty, let target = controller.targetedURL() { urls = [target] }
        guard !urls.isEmpty else { return }
        let text = urls.map { $0.standardizedFileURL.path }.joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    @objc private func moveToRecent(_ sender: NSMenuItem) {
        guard menuRecentFolders.indices.contains(sender.tag) else { return }
        move(controller.selectedItemURLs() ?? [], to: menuRecentFolders[sender.tag])
    }

    /// Mappevelgeren vises av hovedappen, fordi utvidelsen ikke får vise NSOpenPanel.
    @objc private func moveToChosenFolder(_ sender: NSMenuItem) {
        let items = controller.selectedItemURLs() ?? []
        guard !items.isEmpty else { return }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~/"))
        let query = items.compactMap {
            $0.standardizedFileURL.path.addingPercentEncoding(withAllowedCharacters: allowed).map { "sti=\($0)" }
        }.joined(separator: "&")
        guard let url = URL(string: "nyfil://flytt?\(query)") else { return }
        if !NSWorkspace.shared.open(url) {
            logger.error("Kunne ikke åpne NyFil for å velge mappe.")
        }
    }

    private func move(_ items: [URL], to folder: URL) {
        guard !items.isEmpty else { return }
        do {
            _ = try FileMover.move(items, to: folder)
            RecentFolders.remember(folder.standardizedFileURL)
        } catch {
            logger.error("Kunne ikke flytte: \(error.localizedDescription, privacy: .public)")
            showError("NyFil kunne ikke flytte", error)
        }
    }

    private func bringToFront() {
        let app = NSApplication.shared
        if app.activationPolicy() == .prohibited {
            app.setActivationPolicy(.accessory)
        }
        app.activate(ignoringOtherApps: true)
    }

    private func showError(_ title: String, _ error: Error) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = title
            alert.informativeText = error.localizedDescription
            alert.addButton(withTitle: "OK")
            self.bringToFront()
            alert.runModal()
        }
    }

    @objc private func createFile(_ sender: NSMenuItem) {
        guard let kind = FileKind(rawValue: sender.tag),
              let folder = controller.targetedURL(), folder.isFileURL else { return }

        do {
            // Finder viser den nye filen selv. Vi åpner ikke noe Finder-vindu.
            let newFile = try kind.create(in: folder, resources: Bundle(for: NyfilFinderExtension.self))
            if kind == .excel {
                DispatchQueue.main.async {
                    _ = self.promptForName(newFile, isNewExcelFile: true)
                }
            }
        } catch {
            logger.error("Kunne ikke opprette fil: \(error.localizedDescription, privacy: .public)")
            showError("NyFil kunne ikke opprette filen", error)
        }
    }

    @objc private func renameItem(_ sender: NSMenuItem) {
        guard let items = controller.selectedItemURLs(), items.count == 1 else { return }
        DispatchQueue.main.async {
            _ = self.promptForName(items[0], isNewExcelFile: false)
        }
    }

    /// Samme navnedialog for nye Excel-filer og for «Endre navn …».
    /// Navnet markeres, Enter bekrefter og Esc avbryter. Filendelsen beholdes.
    @MainActor
    private func promptForName(_ file: URL, isNewExcelFile: Bool) -> URL {
        let app = NSApplication.shared
        if app.activationPolicy() == .prohibited {
            app.setActivationPolicy(.accessory)
        }

        let ext = isNewExcelFile ? FileKind.excel.fileExtension : FileRenamer.keptExtension(of: file)
        var proposedName = isNewExcelFile ? file.deletingPathExtension().lastPathComponent : FileRenamer.editableName(of: file)
        let defaultMessage = isNewExcelFile
            ? "Skriv inn navnet på Excel-filen."
            : (ext.isEmpty ? "Skriv inn det nye navnet." : "Skriv inn det nye navnet. Filendelsen .\(ext) beholdes.")
        var message = defaultMessage
        while true {
            let alert = NSAlert()
            alert.messageText = isNewExcelFile ? "Gi Excel-filen et navn" : "Endre navn på «\(file.lastPathComponent)»"
            alert.informativeText = message
            alert.addButton(withTitle: isNewExcelFile ? "Bytt navn" : "Endre navn")
            alert.addButton(withTitle: isNewExcelFile ? "Behold navnet" : "Avbryt").keyEquivalent = "\u{1B}"

            let field = NSTextField(string: proposedName)
            field.frame = NSRect(x: 0, y: 0, width: 270, height: 24)
            field.setAccessibilityLabel("Filnavn")
            alert.accessoryView = field
            alert.layout()
            alert.window.initialFirstResponder = field
            alert.window.level = .floating
            app.activate(ignoringOtherApps: true)
            field.selectText(nil)

            guard alert.runModal() == .alertFirstButtonReturn else { return file }
            proposedName = field.stringValue
            do {
                return try FileRenamer.rename(file, to: proposedName, keepingExtension: ext)
            } catch let error as CocoaError where error.code == .fileWriteFileExists {
                message = "Noe med dette navnet finnes allerede. Velg et annet navn."
            } catch {
                message = error.localizedDescription
            }
        }
    }
}
