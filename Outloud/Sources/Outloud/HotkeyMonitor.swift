import AppKit
import OutloudCore

/// Watches the fn key everywhere with a CGEvent tap (needs only the Accessibility permission).
/// The tap runs on its own thread, so a busy UI can never delay the user's typing.
final class HotkeyMonitor {
    /// Marks the ⌘V that Outloud itself sends, so it doesn't count as "another key".
    static let syntheticEventTag: Int64 = 0x4F55544C

    /// Called on the main thread.
    private let onAction: @MainActor (HoldToTalk.Action) -> Void
    private var tap: CFMachPort?
    private var state = HoldToTalk() // touched only on the tap thread

    init(onAction: @escaping @MainActor (HoldToTalk.Action) -> Void) { self.onAction = onAction }

    /// Returns false if macOS refuses, which means Accessibility isn't granted. Safe to call again.
    @discardableResult
    func start() -> Bool {
        guard tap == nil else { return true }
        let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue | 1 << CGEventType.keyDown.rawValue)
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
            callback: { _, type, event, context in
                Unmanaged<HotkeyMonitor>.fromOpaque(context!).takeUnretainedValue().handle(type, event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }
        tap = port
        let thread = Thread {
            CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
            CGEvent.tapEnable(tap: port, enable: true)
            CFRunLoopRun() // returns once the port is invalidated
        }
        thread.name = "Outloud hotkey"
        thread.qualityOfService = .userInteractive
        thread.start()
        return true
    }

    func stop() {
        guard let port = tap else { return }
        tap = nil
        CGEvent.tapEnable(tap: port, enable: false)
        CFMachPortInvalidate(port)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        let input: HoldToTalk.Event
        switch type {
        case .flagsChanged:
            let fnIsDown = event.flags.contains(.maskSecondaryFn)
            // 63 is the fn/🌐 key itself. Arrow and F-keys also set the fn flag, so check the key.
            if fnIsDown {
                guard event.getIntegerValueField(.keyboardEventKeycode) == 63 else { return }
                input = .fnDown
            } else {
                input = .fnUp
            }
        case .keyDown:
            guard event.getIntegerValueField(.eventSourceUserData) != Self.syntheticEventTag else { return }
            input = .otherKey
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            // The release may have been missed, so end any recording. Re-enable only while still
            // trusted: fighting a revoked permission can lock up the keyboard.
            if AXIsProcessTrusted(), let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            input = .interrupted
        default:
            return
        }
        guard let action = state.handle(input, at: ProcessInfo.processInfo.systemUptime) else { return }
        let onAction = onAction
        DispatchQueue.main.async { MainActor.assumeIsolated { onAction(action) } }
    }
}
