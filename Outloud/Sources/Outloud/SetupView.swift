import SwiftUI

/// Tells the user exactly what to turn on and where. Ticks itself off as they go.
struct SetupView: View {
    @ObservedObject var permissions: Permissions
    @ObservedObject var settings: AppSettings
    let openSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Set up Outloud").font(.title2.bold())
                Text("Hold fn, speak, let go. Your words appear at the cursor.").foregroundStyle(.secondary)
            }
            step(done: permissions.microphone, title: "Microphone", button: "Allow Microphone",
                 text: "So Outloud can hear you. If macOS doesn't ask, go to System Settings → Privacy & Security → Microphone and turn on Outloud.",
                 action: permissions.requestMicrophone)
            step(done: permissions.accessibility, title: "Accessibility", button: "Open Accessibility",
                 text: "So Outloud can notice the fn key and type into other apps. Go to System Settings → Privacy & Security → Accessibility and turn on Outloud. If it is already on, remove it with the – button and add it again.",
                 action: permissions.requestAccessibility)
            step(done: !permissions.fnKeyIsTaken, title: "Free up the fn key", button: "Open Keyboard",
                 text: "Otherwise fn also opens the emoji picker or switches language. Go to System Settings → Keyboard and set “Press 🌐 key to” (or “Press fn key to”) to “Do Nothing”.",
                 action: permissions.openKeyboardSettings)
            step(done: !settings.elevenLabsKey.isEmpty, title: "API keys", button: "Open Settings",
                 text: "Paste your ElevenLabs key, and your Gemini key if you want cleanup.",
                 action: openSettings)
        }
        .padding(24)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func step(done: Bool, title: String, button: String, text: String, action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(done ? Color.green : Color.secondary)
                .accessibilityLabel(done ? "Done" : "To do")
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                if !done {
                    Text(text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            if !done { Button(button, action: action) }
        }
    }
}
