# Outloud

Hold **fn**, speak, let go. Your words appear at the cursor in any Mac app, with the "um"s removed.

## Install

You need macOS 13 or later and Apple's free command line tools (`xcode-select --install`).

```bash
./build.sh --install
```

This builds the app on your Mac, copies it to `/Applications` and opens it. The Setup window then walks you through:

1. **Microphone:** System Settings → Privacy & Security → Microphone → turn on Outloud.
2. **Accessibility:** System Settings → Privacy & Security → Accessibility → turn on Outloud.
3. **fn key:** System Settings → Keyboard → "Press 🌐 key to" → **Do Nothing**. Otherwise fn also opens the emoji picker.
4. **API keys:** [ElevenLabs](https://elevenlabs.io/app/settings/api-keys) (required) and [Gemini](https://aistudio.google.com/apikey) (for cleanup).

## Good to know

- Pressing any other key while holding fn cancels the recording. So does a tap shorter than a quarter second.
- If transcription fails, the audio is kept in memory: menu bar icon → **Retry Failed Dictation**.
- If cleanup fails or has no key, the raw text is pasted and the indicator says why.
- API keys are in your login Keychain. History is an unencrypted file only your user account can read: `~/Library/Application Support/Outloud/history.jsonl`.
- Without a signing certificate, macOS treats each rebuild as a new app: allow Accessibility again, and enter your Mac password and click **Always Allow** if asked about the Keychain. Signing into Xcode with an Apple ID and creating an "Apple Development" certificate avoids this; `build.sh` picks it up by itself.

## Code

| Path | What |
| --- | --- |
| `Sources/OutloudCore` | API requests, the raw → cleaned pipeline, history file, hold-to-talk rules. No UI. |
| `Sources/Outloud` | The Mac app. `DictationController.swift` ties everything together. |
| `Tests` | `swift test` (needs full Xcode, not just the command line tools) |

Models are set in `ElevenLabs.swift` (`scribe_v2`) and `Gemini.swift`.
