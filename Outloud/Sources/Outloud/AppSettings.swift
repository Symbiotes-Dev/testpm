import Foundation
import OutloudCore

@MainActor
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var cleanupEnabled: Bool { didSet { defaults.set(cleanupEnabled, forKey: "cleanupEnabled") } }
    @Published var model: GeminiModel { didSet { defaults.set(model.rawValue, forKey: "model") } }
    @Published var instructions: String {
        didSet {
            // Only store a customised version.
            defaults.set(instructions == defaultCleanupInstructions ? nil : instructions, forKey: "instructions")
        }
    }

    // Held in memory so a dictation never waits for the Keychain.
    @Published private(set) var elevenLabsKey: String
    @Published private(set) var geminiKey: String

    init() {
        cleanupEnabled = defaults.object(forKey: "cleanupEnabled") as? Bool ?? true
        model = defaults.string(forKey: "model").flatMap(GeminiModel.init) ?? .flash36
        instructions = defaults.string(forKey: "instructions") ?? defaultCleanupInstructions
        elevenLabsKey = Keychain.read(.elevenLabs)
        geminiKey = Keychain.read(.gemini)
    }

    func saveKeys(elevenLabs: String, gemini: String) throws {
        let elevenLabs = elevenLabs.trimmingCharacters(in: .whitespacesAndNewlines)
        let gemini = gemini.trimmingCharacters(in: .whitespacesAndNewlines)
        if elevenLabs != elevenLabsKey {
            try Keychain.save(elevenLabs, as: .elevenLabs)
            elevenLabsKey = elevenLabs
        }
        if gemini != geminiKey {
            try Keychain.save(gemini, as: .gemini)
            geminiKey = gemini
        }
    }

    var dictationConfig: DictationConfig {
        let blank = instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return DictationConfig(
            elevenLabsKey: elevenLabsKey, geminiKey: geminiKey, cleanupEnabled: cleanupEnabled,
            instructions: blank ? defaultCleanupInstructions : instructions, model: model)
    }
}
