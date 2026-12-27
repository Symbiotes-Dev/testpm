import AppKit
import Carbon.HIToolbox

/// Puts text at the cursor of whatever app is in front: clipboard, ⌘V, then the old clipboard back.
/// It's the one method that works in every app and is instant for any length.
@MainActor
final class Paster {
    /// Slow apps read the clipboard well after ⌘V arrives; restoring too soon pastes the old contents.
    private static let restoreDelay: UInt64 = 700_000_000

    private var savedItems: [NSPasteboardItem]?
    private var restoreTask: Task<Void, Never>?

    func paste(_ text: String) {
        let pasteboard = NSPasteboard.general
        // If the last paste hasn't been undone yet, the clipboard holds our text, not the user's.
        let restorePending = restoreTask != nil
        restoreTask?.cancel()
        if !restorePending { savedItems = Self.copyItems(of: pasteboard) }

        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        // Asks clipboard managers not to record this (nspasteboard.org convention).
        item.setString("", forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
        let ourChange = pasteboard.changeCount

        Self.pressCommandV()

        restoreTask = Task {
            try? await Task.sleep(nanoseconds: Self.restoreDelay)
            guard !Task.isCancelled else { return }
            // If something was copied meanwhile, that wins.
            if pasteboard.changeCount == ourChange, let savedItems {
                pasteboard.clearContents()
                pasteboard.writeObjects(savedItems)
            }
            savedItems = nil
            restoreTask = nil
        }
    }

    /// Items can't be put back once the clipboard changes owner, so copy their contents.
    private static func copyItems(of pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).map { original in
            let copy = NSPasteboardItem()
            for type in original.types {
                if let data = original.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
    }

    private static func pressCommandV() {
        let source = CGEventSource(stateID: .privateState)
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: keyCodeForV(), keyDown: isDown)
            event?.flags = .maskCommand
            event?.setIntegerValueField(.eventSourceUserData, value: HotkeyMonitor.syntheticEventTag)
            event?.post(tap: .cghidEventTap)
        }
    }

    /// "V" sits on a different key in layouts such as Dvorak.
    private static func keyCodeForV() -> CGKeyCode {
        let qwertyV = CGKeyCode(kVK_ANSI_V)
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return qwertyV }
        let layout = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        let commandDown = UInt32(cmdKey >> 8) // some layouts switch to QWERTY while ⌘ is held
        return layout.withUnsafeBytes { bytes in
            guard let pointer = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return qwertyV }
            func types(_ key: CGKeyCode) -> String {
                var dead: UInt32 = 0, length = 0, chars = [UniChar](repeating: 0, count: 4)
                UCKeyTranslate(pointer, key, UInt16(kUCKeyActionDown), commandDown, UInt32(LMGetKbdType()),
                               OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, chars.count, &length, &chars)
                return String(utf16CodeUnits: chars, count: length)
            }
            if types(qwertyV) == "v" { return qwertyV }
            return (0..<128).first { types($0) == "v" } ?? qwertyV
        }
    }
}
