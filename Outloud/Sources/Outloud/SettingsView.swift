import OutloudCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @State private var elevenLabsKey = ""
    @State private var geminiKey = ""
    @State private var saveError: String?

    private var hasUnsavedKeys: Bool { elevenLabsKey != settings.elevenLabsKey || geminiKey != settings.geminiKey }

    var body: some View {
        Form {
            Section {
                SecureField("ElevenLabs", text: $elevenLabsKey, prompt: Text("Required"))
                SecureField("Gemini", text: $geminiKey, prompt: Text("Needed for cleanup"))
                HStack {
                    if let saveError {
                        Text(saveError).foregroundStyle(.red)
                    } else {
                        Text(hasUnsavedKeys ? "Not saved yet" : "Stored in your Mac's Keychain").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Save Keys", action: save).keyboardShortcut(.defaultAction).disabled(!hasUnsavedKeys)
                }
                .font(.callout)
            } header: {
                Text("API keys")
            } footer: {
                HStack(spacing: 16) {
                    Link("Get an ElevenLabs key", destination: URL(string: "https://elevenlabs.io/app/settings/api-keys")!)
                    Link("Get a Gemini key", destination: URL(string: "https://aistudio.google.com/apikey")!)
                }
                .font(.callout)
            }

            Section("Cleanup") {
                Toggle("Clean up my speech", isOn: $settings.cleanupEnabled)
                Picker("Model", selection: $settings.model) {
                    ForEach(GeminiModel.allCases) { Text($0.label).tag($0) }
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Instructions")
                        Spacer()
                        Button("Restore Default") { settings.instructions = defaultCleanupInstructions }
                            .disabled(settings.instructions == defaultCleanupInstructions)
                    }
                    TextEditor(text: $settings.instructions)
                        .font(.system(size: 12))
                        .frame(minHeight: 190)
                        .accessibilityLabel("Cleanup instructions")
                    Text("Changes apply to your next dictation.").font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 600)
        .onAppear {
            elevenLabsKey = settings.elevenLabsKey
            geminiKey = settings.geminiKey
        }
    }

    private func save() {
        do {
            try settings.saveKeys(elevenLabs: elevenLabsKey, gemini: geminiKey)
            elevenLabsKey = settings.elevenLabsKey
            geminiKey = settings.geminiKey
            saveError = nil
        } catch {
            saveError = "Couldn't save to the Keychain: \(error.localizedDescription)"
        }
    }
}
