import AVFoundation
import AppKit

@MainActor
final class Permissions: ObservableObject {
    @Published private(set) var microphone = false
    @Published private(set) var accessibility = false
    /// True when pressing 🌐/fn also opens the emoji picker, switches input source or starts Apple's Dictation.
    @Published private(set) var fnKeyIsTaken = false

    var allGranted: Bool { microphone && accessibility }

    /// Called whenever something changed.
    var onChange: (() -> Void)?
    private var timer: Timer?

    init() {
        refresh()
        // macOS sends no notification when these are switched on or off.
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func refresh() {
        let microphone = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        let accessibility = AXIsProcessTrusted()
        let domain = "com.apple.HIToolbox" as CFString
        CFPreferencesAppSynchronize(domain)
        // 0 is "Do Nothing". When never set, macOS uses its own default action.
        let fnAction = CFPreferencesCopyAppValue("AppleFnUsageType" as CFString, domain) as? Int
        let fnKeyIsTaken = fnAction != 0
        guard (microphone, accessibility, fnKeyIsTaken) != (self.microphone, self.accessibility, self.fnKeyIsTaken) else { return }
        self.microphone = microphone
        self.accessibility = accessibility
        self.fnKeyIsTaken = fnKeyIsTaken
        onChange?()
    }

    func requestMicrophone() {
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { _ in Task { @MainActor in self.refresh() } }
        } else {
            // Once refused, macOS never asks again; only System Settings can change it.
            open("com.apple.preference.security?Privacy_Microphone")
        }
    }

    func requestAccessibility() {
        // Adds Outloud to the list, so the user only has to flip its switch.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        open("com.apple.preference.security?Privacy_Accessibility")
    }

    func openKeyboardSettings() { open("com.apple.Keyboard-Settings.extension") }

    private func open(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:\(pane)")!)
    }
}
