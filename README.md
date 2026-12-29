# Dito

Talk, and it's typed. Dito is a dictation app for macOS that lives in the notch and works offline.

- **⌥ Space** (Option + Space) starts and finishes, **Esc** cancels. You can change the shortcut in Settings.
- **Pause** keeps the notch open, so you can copy the words, carry on, or click away to put them in history.
- **Dictate** pastes where you were typing when you started, even if you've switched apps since. **Note** only saves to history.
- Everything you say is kept in a searchable history on your Mac.
- Speech is transcribed on your Mac. Dito only goes online when you download a speech model or check for updates.

[See how it works](https://albsramos.github.io/dito/) or [download it](https://github.com/albsramos/dito/releases/latest).

Needs a Mac with an Apple chip and macOS 14 or later.

## Updates

**Check for updates** is in Settings and in the menu bar. To release a new version, publish a release on GitHub with a tag
such as `v0.2.0`. The tag sets the version, and the app is added once the tests pass.

## Build

With Xcode 26:

```bash
make run      # build and open the app
make check    # architecture rules and tests
```

The first time, macOS asks for the microphone, and for Accessibility so Dito can type for you. Without
Accessibility, Dito copies the text and you paste it.
