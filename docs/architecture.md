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

Always load with `AsrModels.loadLocal`. FluidAudio's other loaders may go online.

`AsrModels.download` also loads the model, which takes seconds the first time. Its progress counts the download as the first
half and restarts for every part, so `FluidModelManager` turns it into `ModelDownload`: downloading, then preparing.
