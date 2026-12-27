import AppKit
import SwiftUI

@main
enum Main {
    @MainActor private static let delegate = AppDelegate()

    @MainActor static func main() {
        NSApplication.shared.delegate = delegate
        NSApplication.shared.setActivationPolicy(.regular) // Dock icon as well as menu bar
        NSApplication.shared.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation {
    private let settings = AppSettings()
    private let history = HistoryStore()
    private let permissions = Permissions()
    private lazy var dictation = DictationController(
        settings: settings, history: history, permissions: permissions, indicator: Indicator())
    private lazy var hotkey = HotkeyMonitor { [weak self] in self?.dictation.handle($0) }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let hint = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var windows: [String: NSWindow] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeMainMenu()
        statusItem.menu = makeStatusMenu()
        showRecordingIcon(false)

        dictation.onNeedsSetup = { [weak self] in self?.showSetup() }
        dictation.onNeedsKey = { [weak self] in self?.showSettings() }
        dictation.onRecordingChange = { [weak self] in self?.showRecordingIcon($0) }
        permissions.onChange = { [weak self] in self?.applyPermissions() }
        applyPermissions()

        if !permissions.allGranted || settings.elevenLabsKey.isEmpty { showSetup() } else { showHistory() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { showHistory() }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    private func applyPermissions() {
        // Removing the tap when the permission goes away matters: a dead tap can block typing.
        if permissions.accessibility { hotkey.start() } else { hotkey.stop() }
        dictation.prepareMicrophone()
    }

    // MARK: Windows

    @objc private func showHistory() {
        show("History", resizable: true) { HistoryView(history: history) }
    }

    @objc private func showSettings() {
        show("Settings") { SettingsView(settings: settings) }
    }

    @objc private func showSetup() {
        show("Setup") {
            SetupView(permissions: permissions, settings: settings) { [weak self] in self?.showSettings() }
        }
    }

    private func show(_ title: String, resizable: Bool = false, @ViewBuilder content: () -> some View) {
        if windows[title] == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: content()))
            window.title = "Outloud \(title)"
            window.styleMask = resizable ? [.titled, .closable, .miniaturizable, .resizable] : [.titled, .closable]
            window.isReleasedWhenClosed = false
            // SwiftUI sizes the window only later, so set the size now or centering is off.
            window.setContentSize(resizable ? NSSize(width: 560, height: 520) : window.contentView!.fittingSize)
            window.center()
            if resizable { window.setFrameAutosaveName("Outloud \(title)") }
            windows[title] = window
        }
        NSApp.activate(ignoringOtherApps: true)
        windows[title]?.makeKeyAndOrderFront(nil)
    }

    // MARK: Menus

    private func showRecordingIcon(_ recording: Bool) {
        let image = NSImage(systemSymbolName: recording ? "waveform.circle.fill" : "waveform", accessibilityDescription: "Outloud")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.contentTintColor = recording ? .systemRed : nil
    }

    private func item(_ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func makeStatusMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        menu.items = [
            hint,
            .separator(),
            item("Clean up my speech", #selector(toggleCleanup)),
            .separator(),
            item("Copy Last Dictation", #selector(copyLast)),
            item("Retry Failed Dictation", #selector(retryFailed)),
            .separator(),
            item("History…", #selector(showHistory)),
            item("Settings…", #selector(showSettings), ","),
            item("Setup…", #selector(showSetup)),
            .separator(),
            NSMenuItem(title: "Quit Outloud", action: #selector(NSApplication.terminate), keyEquivalent: "q"),
        ]
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        hint.title = permissions.allGranted ? "Hold fn to dictate" : "Permissions missing. Choose Setup…"
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(toggleCleanup): menuItem.state = settings.cleanupEnabled ? .on : .off
        case #selector(copyLast): return !history.entries.isEmpty
        case #selector(retryFailed): return dictation.failedAudio != nil
        default: break
        }
        return true
    }

    @objc private func toggleCleanup() { settings.cleanupEnabled.toggle() }
    @objc private func retryFailed() { dictation.retryFailed() }

    @objc private func copyLast() {
        guard let last = history.entries.last else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(last.pasted, forType: .string)
    }

    /// Without an Edit menu, ⌘V doesn't work in the app's own text fields.
    private func makeMainMenu() -> NSMenu {
        func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
            let menu = NSMenu(title: title)
            menu.items = items
            let holder = NSMenuItem()
            holder.submenu = menu
            return holder
        }
        let redo = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        let menu = NSMenu()
        menu.items = [
            submenu("Outloud", [
                NSMenuItem(title: "About Outloud", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""),
                .separator(),
                item("Settings…", #selector(showSettings), ","),
                item("Clean up my speech", #selector(toggleCleanup)),
                .separator(),
                NSMenuItem(title: "Hide Outloud", action: #selector(NSApplication.hide), keyEquivalent: "h"),
                NSMenuItem(title: "Quit Outloud", action: #selector(NSApplication.terminate), keyEquivalent: "q"),
            ]),
            submenu("Edit", [
                NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"),
                redo,
                .separator(),
                NSMenuItem(title: "Cut", action: #selector(NSText.cut), keyEquivalent: "x"),
                NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
                NSMenuItem(title: "Paste", action: #selector(NSText.paste), keyEquivalent: "v"),
                NSMenuItem(title: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a"),
            ]),
            submenu("Window", [
                item("History", #selector(showHistory), "0"),
                item("Setup", #selector(showSetup)),
                .separator(),
                NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize), keyEquivalent: "m"),
                NSMenuItem(title: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w"),
            ]),
        ]
        return menu
    }
}
