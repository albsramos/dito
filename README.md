<div align="center">

<a href="https://albsramos.github.io/dito/"><picture><source media="(prefers-reduced-motion: reduce)" srcset="docs/banner-still.svg"><img src="docs/banner.svg" alt="Glowing threads that move like a voice" width="100%"></picture></a>

# Dito

**Talk, and it's typed.**<br>
Dictation for macOS that lives in the notch and works offline, or online with your own key.

**[See it in action](https://albsramos.github.io/dito/)** &nbsp;·&nbsp; **[Download](https://github.com/albsramos/dito/releases/latest)**

</div>

- <kbd>⌥</kbd> <kbd>Space</kbd> starts and finishes, <kbd>Esc</kbd> cancels. You can change the shortcut in Settings,
  also to <kbd>fn</kbd> by itself.
- **Pause** keeps the notch open, so you can copy the words, carry on, or click away to put them in history.
- **Your words** land where you were typing when you started, even if you've switched apps since. To only save a note,
  use **Talk** in Dito's window.
- What you say is kept in a searchable history on your Mac. You can turn that off, or have old notes deleted.
- **History** draws your day as a line, with a swell for every note. Click a swell to see its note, or press
  <kbd>⌘</kbd> <kbd>F</kbd> to search every day.
- Speech is transcribed on your Mac, unless you choose otherwise. Dito then only goes online when you download a speech model or
  check for updates.
- Or **bring your own key** for Groq, OpenAI, Deepgram, ElevenLabs, or any server that answers like OpenAI's, under **Settings →
  Models**. Then each recording goes to the provider you picked, no model takes up memory, and the words appear when you finish
  or pause instead of as you talk. Every model shows where your voice goes.
- List your names and terms under **Your words**, and online models spell them your way.
- If a provider can't be reached, your recording is kept so you can try again. You can also let a model on your Mac finish it.

**Settings → Privacy** shows where your voice goes, and whether macOS lets Dito use the microphone and type for you, with a button to each switch.
**Settings → General → Uninstall** removes Dito and everything it saved. [What Dito can reach and what it keeps](SECURITY.md)
is written for anyone deciding whether to allow it on a work Mac.

Needs a Mac with an Apple chip and macOS 14 or later.

## Updates

**Check for updates** is in Settings under General and in the menu bar. To release a new version, publish a release on GitHub with a tag
such as `v0.2.0`. The tag sets the version, and the app is added once the tests pass.

## Build

With Xcode 26:

```bash
make run      # build and open the app
make check    # architecture rules and tests
```

The first time, macOS asks for the microphone, and for Accessibility so Dito can type for you. Without
Accessibility, Dito copies the text and you paste it.

## Licence

Dito is open source under the [MIT licence](LICENSE).

The speech models are other people's work, with their own licences on the pages below. FluidAudio converted them for the Mac.

| Model | Made by | Download |
| --- | --- | --- |
| Parakeet v2 | NVIDIA | [FluidInference/parakeet-tdt-0.6b-v2-coreml](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v2-coreml) |
| Parakeet Ultra | Moondream | [FluidInference/parakeet-ultra-coreml](https://huggingface.co/FluidInference/parakeet-ultra-coreml) |
| Parakeet Redux | Moondream | [FluidInference/parakeet-redux-coreml](https://huggingface.co/FluidInference/parakeet-redux-coreml) |
| Parakeet Unified | NVIDIA | [FluidInference/parakeet-unified-en-0.6b-coreml](https://huggingface.co/FluidInference/parakeet-unified-en-0.6b-coreml) |
| Phonon 2 | Fermion Research | [FluidInference/phonon-2-coreml](https://huggingface.co/FluidInference/phonon-2-coreml) |
| Cohere Nano | Cohere | [FluidInference/cohere-transcribe-2.0-nano-coreml](https://huggingface.co/FluidInference/cohere-transcribe-2.0-nano-coreml) |
