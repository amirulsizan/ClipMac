import AppKit
import ClipMacCore
import ServiceManagement
import SwiftUI

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
    private let store = ClipboardStore()
    private let viewModel = PopupViewModel()
    private var monitor: ClipboardMonitor!
    private var hotKey: GlobalHotKey?
    private var statusItem: NSStatusItem?
    private var panel: FloatingPanel?
    private var hostingController: NSHostingController<ClipboardPopupView>?
    private var previousApp: NSRunningApplication?
    private var globalClickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        monitor = ClipboardMonitor(store: store)
        monitor.start()

        setupStatusBar()
        setupPanel()

        hotKey = GlobalHotKey { [weak self] in
            Task { @MainActor [weak self] in
                self?.togglePanel()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor?.stop()
        hotKey?.unregister()
        removeGlobalClickMonitor()
    }

    // MARK: - Menu Bar

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "ClipMac")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "ClipMac — Press ⌘⇧V to open clipboard history"
        }

        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let showItem = NSMenuItem(
            title: "Show Clipboard",
            action: #selector(showPanelAction),
            keyEquivalent: "v"
        )
        showItem.keyEquivalentModifierMask = [.command, .shift]
        showItem.target = self
        menu.addItem(showItem)

        let recentCount = store.recentItems.count
        let pinnedCount = store.pinnedItems.count
        let infoItem = NSMenuItem(
            title: "Recent: \(recentCount)/\(ClipboardStore.maxRecentItems) · Pinned: \(pinnedCount)",
            action: nil,
            keyEquivalent: ""
        )
        infoItem.isEnabled = false
        menu.addItem(infoItem)

        menu.addItem(.separator())

        let clearItem = NSMenuItem(
            title: "Clear Recent Items",
            action: #selector(clearRecentAction),
            keyEquivalent: ""
        )
        clearItem.target = self
        clearItem.isEnabled = !store.recentItems.isEmpty
        menu.addItem(clearItem)

        let loginItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state = isLaunchAtLoginEnabled ? .on : .off
        menu.addItem(loginItem)

        if !ClipboardMonitor.isAccessibilityTrusted {
            let accessItem = NSMenuItem(
                title: "Enable Auto-Paste…",
                action: #selector(enableAccessibilityAction),
                keyEquivalent: ""
            )
            accessItem.target = self
            menu.addItem(accessItem)
        }

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit ClipMac",
            action: #selector(quitAction),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Floating Panel

    private func setupPanel() {
        let contentView = ClipboardPopupView(
            store: store,
            viewModel: viewModel,
            onSelect: { [weak self] item in
                self?.pasteItem(item)
            },
            onTogglePin: { [weak self] item in
                self?.togglePin(item)
            },
            onDelete: { [weak self] item in
                self?.deleteItem(item)
            },
            onClearRecent: { [weak self] in
                self?.clearRecent()
            },
            onEnableAccessibility: { [weak self] in
                self?.hidePanel()
                ClipboardMonitor.promptAccessibilityPermission()
            }
        )

        let controller = NSHostingController(rootView: contentView)
        controller.view.wantsLayer = true
        controller.view.layer?.backgroundColor = NSColor.clear.cgColor

        let panel = FloatingPanel(contentRect: NSRect(x: 0, y: 0, width: 360, height: 240))
        panel.contentViewController = controller
        panel.onEscape = { [weak self] in
            self?.hidePanel()
        }
        panel.onKeyEvent = { [weak self] event in
            self?.handleKeyEvent(event) ?? false
        }

        self.hostingController = controller
        self.panel = panel
    }

    private func togglePanel() {
        if panel?.isVisible == true {
            hidePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        guard let panel else { return }

        if let frontmost = NSWorkspace.shared.frontmostApplication,
           frontmost.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontmost
        }

        viewModel.refreshAccessibility()
        viewModel.syncSelection(with: store.allItems)

        resizeAndPositionPanel()
        panel.makeKeyAndOrderFront(nil)
        installGlobalClickMonitor()
    }

    private func hidePanel() {
        removeGlobalClickMonitor()
        panel?.orderOut(nil)
    }

    private func resizeAndPositionPanel() {
        guard let panel, let hostingController else { return }
        hostingController.view.layoutSubtreeIfNeeded()
        let fitting = hostingController.view.fittingSize
        let width: CGFloat = 360
        let height = min(max(fitting.height, 160), 540)
        panel.positionNearCursor(size: NSSize(width: width, height: height))
    }

    private func updatePanelSizeIfVisible() {
        guard let panel, panel.isVisible, let hostingController else { return }
        DispatchQueue.main.async {
            hostingController.view.layoutSubtreeIfNeeded()
            let fitting = hostingController.view.fittingSize
            let targetHeight = min(max(fitting.height, 160), 540)
            var frame = panel.frame
            let delta = targetHeight - frame.height
            frame.origin.y -= delta
            frame.size.height = targetHeight
            panel.setFrame(frame, display: true, animate: false)
        }
    }

    private func installGlobalClickMonitor() {
        removeGlobalClickMonitor()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let panel = self.panel, panel.isVisible else { return }
                if !panel.frame.contains(NSEvent.mouseLocation) {
                    self.hidePanel()
                }
            }
        }
    }

    private func removeGlobalClickMonitor() {
        if let globalClickMonitor {
            NSEvent.removeMonitor(globalClickMonitor)
            self.globalClickMonitor = nil
        }
    }

    // MARK: - Keyboard Handling

    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        let items = store.allItems

        switch event.keyCode {
        case 53: // Escape
            hidePanel()
            return true
        case 125: // Down Arrow
            viewModel.moveSelection(delta: 1, in: items)
            return true
        case 126: // Up Arrow
            viewModel.moveSelection(delta: -1, in: items)
            return true
        case 36, 76: // Return / Enter
            if let id = viewModel.selectedID, let item = store.item(for: id) {
                pasteItem(item)
                return true
            }
            return false
        case 51, 117: // Backspace / Forward Delete
            if let id = viewModel.selectedID, let item = store.item(for: id) {
                deleteItem(item)
                return true
            }
            return false
        default:
            break
        }

        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard mods.isEmpty, let chars = event.charactersIgnoringModifiers?.lowercased() else {
            return false
        }

        if chars == "p" {
            if let id = viewModel.selectedID, let item = store.item(for: id) {
                togglePin(item)
                return true
            }
            return false
        }

        // Quick-paste 1...5 maps to recent items 1...5
        if let digit = Int(chars), (1...5).contains(digit) {
            let index = digit - 1
            if index < store.recentItems.count {
                pasteItem(store.recentItems[index])
                return true
            }
        }

        return false
    }

    // MARK: - Item Actions

    private func pasteItem(_ item: ClipItem) {
        let target = previousApp
        hidePanel()
        _ = monitor.paste(item: item, into: target)
    }

    private func togglePin(_ item: ClipItem) {
        store.togglePin(id: item.id)
        viewModel.selectedID = item.id
        updatePanelSizeIfVisible()
    }

    private func deleteItem(_ item: ClipItem) {
        let itemsBefore = store.allItems
        let oldIndex = itemsBefore.firstIndex(where: { $0.id == item.id }) ?? 0

        store.delete(id: item.id)
        let itemsAfter = store.allItems
        if itemsAfter.isEmpty {
            viewModel.selectedID = nil
        } else {
            viewModel.selectedID = itemsAfter[min(oldIndex, itemsAfter.count - 1)].id
        }
        updatePanelSizeIfVisible()
    }

    private func clearRecent() {
        store.clearRecent()
        viewModel.syncSelection(with: store.allItems)
        updatePanelSizeIfVisible()
    }

    // MARK: - Launch at Login

    private var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if isLaunchAtLoginEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn’t Update Launch at Login"
            alert.informativeText = "Move ClipMac.app into /Applications first, then try again.\n\n\(error.localizedDescription)"
            alert.alertStyle = .warning
            alert.runModal()
        }
    }

    // MARK: - Menu Actions

    @objc private func showPanelAction() {
        showPanel()
    }

    @objc private func clearRecentAction() {
        clearRecent()
    }

    @objc private func enableAccessibilityAction() {
        ClipboardMonitor.promptAccessibilityPermission()
    }

    @objc private func quitAction() {
        NSApp.terminate(nil)
    }
}
