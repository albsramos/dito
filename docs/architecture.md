# Architecture

## Layers

| Layer | Knows about | In web terms |
|---|---|---|
| Domain | nothing | types |
| Services | Domain, system frameworks | API clients |
| Stores | Domain, the protocols in `Services/Ports.swift` | Zustand stores |
| Views | Stores, `Shared` | components |

`AppDelegate` creates every service and store and passes them in. Nothing else does, so tests can use fakes.
`scripts/check-architecture.sh` checks the imports and file sizes.

## One dictation

`DictationStore` moves through `DictationPhase`, and the notch draws itself from it:

`idle → waking → listening ⇄ paused → finishing → finished → idle`

- **waking:** the mic is already on while the light appears, so the first word isn't lost.
- **listening:** the whole recording is transcribed again every 350 ms for the live words. Parts that can't change
  any more are reused, so long recordings stay fast.
- **paused:** the mic is off and the notch stays open. Clicking away closes it and saves the words to history without
  typing them. While listening, clicking away does nothing, so you can switch apps as you talk.
- **finishing:** one last pass over the full recording makes the final text.

Every start and cancel raises `session`. After each `await`, compare it before changing anything, or a slow
transcription from an earlier dictation can overwrite the current one.

## The notch window

`NotchWindow` is a panel that never becomes active, so the app you're typing in keeps the keyboard. It covers only
the notch between dictations, and grows to `NotchLayout.windowSize` while one is running.

## Pasting

`FocusTarget` records the app and text box when a dictation starts: the focused one, or the one under the mouse if
no text box is focused. At the end it brings them back and pastes. If it can't, the text stays on the clipboard and
the notch says so. Electron apps such as Cursor don't describe their text boxes, so there Dito relies on the app's own
focus. Don't turn on `AXManualAccessibility` to get around that: it puts VS Code based editors in screen reader mode.

## Speech models

`SpeechModel` lists them and says what each one knows. Most are Parakeet or trained from it and share `ParakeetEngine`.
Parakeet Unified and Cohere have engines of their own, all behind `SpeechEngine`. To add a model, give it a line in each and a manifest.

Always load with `SpeechModel.load()`. It compares every file with `ModelManifest`, then reads from disk only.
FluidAudio's other loaders may go online, and take whatever files they find. A model that doesn't match throws `DamagedModel`,
and `ModelStore.discard` removes it.

The first load takes seconds, so `FluidModelManager.download` does it straight after the files arrive. FluidAudio counts the
download as the first half of the work, so the manager turns its progress into `ModelDownload`: downloading, then preparing.

### Online providers

`SpeechModel` is a model on this device, `OnlineModel` one at a `Provider`, and `SpeechChoice` either of them. `SpeechRouter` sends a
recording to `FluidSpeechService` or `OnlineSpeechService`, and unloads the local model while a provider does the work.

`OnlineSpeechService` does what all providers share: cutting long recordings, leaving out silence, trying a hiccup once more, and naming
what went wrong. A `ProviderAPI` only says how to ask and how to read the answer. To add a provider, give `Provider` a case with its models,
write its `ProviderAPI`, and draw its `ProviderMark`. If it speaks OpenAI's language, `OpenAIStyleAPI` already does the middle part.

- `ProviderManager` checks a key before saving it, without sending audio. A key that may only transcribe can't answer the check, and that's fine.
- Connecting doesn't change the model in use, and Dito never picks a provider by itself: your voice only goes online if you say so.
- `Vocabulary` is Your words. Each provider takes them differently. For a faint noise Whisper may repeat them back, so `OpenAIStyleAPI` leaves
  out what Whisper wasn't sure of.
- The language you chose goes along only where it's a hint, at OpenAI and Deepgram. Whisper and Scribe take it as a fact, and would garble
  another language.
- There are no live words, because every look would be another request. `DictationStore` asks once at a pause and once at the end, and
  `OnlineSpeechService` answers a repeated question from memory.
- If a provider fails, the dictation goes back to **paused** with a `problem` and keeps the recording, so the shortcut tries again. With
  `ModelStore.fallback`, a model on this Mac finishes instead, and is the store's `helper` for that dictation.
  This is in `DictationStore+Online.swift`.

## The wave

`WaveMotion` works out how present and how loud the wave is, and `WaveThreads` draws it. The notch, the window, every
note and the picture in Settings share them.

At the top of the window, `DayLine` draws one day with a swell for every note. `DayShape` says where the swells are and
which notes a click means, and `HistoryBrowser` keeps the day, the search, the picked notes and a dragged time range.
Dragging the line selects a stretch of the day: a frosted lens sits on the wave, notes outside the range fade, and
Show all or Escape clears it. Clicking a swell still picks that note. The line rests at 30 frames a second and stops
while you use another app.

`WindowGlass` lets a little of the desktop through. On a wide window the day's line uses all of it, while notes and
models stop at `Theme.columnWidth`, other settings at `Theme.pageWidth`, and stay in the middle. Under 600 points the side panel folds to its icons.

Notes blur and fade as they slide under the line, which is `ScrollEdge`.

Settings replaces the side panel's pages with its own, one `MainViewState.SettingsPage` at a time. `ModelsPage.Change` and
`GeneralPage.Change` list what can make a tile taller. Add to them when a tile can grow, or the tiles below jump.

The window's Talk button starts a dictation with `isInWindow`. Its words only go to history, because there's nothing to type into,
and the notch stays closed while the day's line becomes the live wave. Leaving the page or closing the window finishes it,
so the mic is never on out of sight.

`VoiceShape` turns a recording into at most 24 loudness numbers, which history keeps so a note can draw its own wave.

## History off

`HistoryStore.add` does nothing when history is off. Words that would only have gone to history, such as a note or a
paused dictation you click away from, go to the clipboard instead.

## Permissions

macOS lists Dito under Microphone only after Dito has asked once, so `SystemPermissions` asks first and opens System
Settings only after that.
