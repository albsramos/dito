# Security

What Dito can reach, what it keeps, and what protects it. Written for anyone deciding whether to allow it on a work Mac.

## In short

- Speech is turned into text on the Mac. Audio is held in memory while you dictate and is never saved or sent.
- The exception is an online provider, which is off until you connect it with your own key and pick one of its models. Then each
  recording is sent to that provider, and only there. What it does with the recording is up to its terms and your account there.
- There are no accounts, analytics, crash reports or background connections.
- Each note in history also keeps at most 24 loudness numbers, to draw its small wave. Nobody can hear anything in them.
- History is optional. It can be turned off, deleted after a set time, or deleted all at once.
- Dito isn't signed with an Apple Developer certificate yet, and nobody independent has reviewed it.

## Permissions

| Permission | Why | Without it |
|---|---|---|
| Microphone | To hear you, from the shortcut until you finish, pause or cancel | Dito can't be used |
| Accessibility | To find the text box you were in and press ⌘V there | Dito copies the words and you paste them |

Accessibility is a broad permission: macOS would let an app that has it read and control other apps. Dito doesn't read what's in
your text boxes and doesn't record your typing. The code is in `Services/FocusTarget.swift` and `Services/TextInserter.swift`.
The shortcut is registered with macOS, so it doesn't need to watch the keyboard.
If you pick <kbd>fn</kbd> by itself, Dito hears when fn, Shift, Control, Option and Command change, and asks macOS how many keys were
pressed in between. It never learns which. The code is in `Services/GlobeKey.swift`.

## Connections

Dito connects only after you press a button, or when you dictate with an online provider:

| When | Where | What is sent |
|---|---|---|
| Download a speech model | `huggingface.co` and its download servers (`hf.co`) | A normal file request |
| Connect a provider | That provider | The key, but no audio |
| Finish or pause a dictation, with a provider in use | That provider | The recording, the key, the list in Your words, and for OpenAI and Deepgram the language you chose |
| Check for updates | `api.github.com` | A normal request for the latest version number |

The providers are at `api.groq.com`, `api.openai.com`, `api.deepgram.com` and `api.elevenlabs.io`, or at the address you enter for your
own server. That address has to use https, except on this Mac or for a name that ends in `.local`. Dito doesn't follow a provider to another
address, so nothing is passed on. If you let a model on this Mac finish what a provider couldn't, that happens without a connection.

Pressing Download on an update opens `github.com` in your browser. As with any request, these sites see your IP address.
A network that blocks them only stops downloads and update checks. Dictation works offline,
except with an online provider.

## What's kept on the Mac

| What | Where |
|---|---|
| History, as readable text that only your user account can open | `~/Library/Application Support/Dito` |
| Speech models | `~/Library/Application Support/FluidAudio/Models` |
| Providers' keys, if you add any | The Keychain, such as "Dito: Groq API key" |
| The address of your own server, if you add one | With the settings |
| Settings | `~/Library/Preferences/com.albsramos.dito.plist` |

History isn't encrypted by Dito, so use FileVault. **Settings → General → Uninstall** deletes all of this and the app.

To paste, Dito puts the words on the clipboard for under a second, then puts back what was there. It marks them as temporary and
keeps them off your other devices. Another app that watches the clipboard could still see them.

## Protection

- **Speech models** are locked to one version. Every file is compared with a known SHA-256 hash after the download and each time
  the model is loaded. A changed model is deleted, not used. The hashes are in `Services/ModelManifest.swift`
  and `Services/MoreModelManifests.swift`, with the address each model comes from.
- **The app** uses macOS's hardened runtime, which stops other programs from putting code inside it.
- **The build** happens on GitHub from the public code. Its one library, [FluidAudio](https://github.com/FluidInference/FluidAudio),
  and every GitHub action it uses are locked to exact commits.

## Limits

- The app has an ad-hoc signature, so macOS can't confirm who made it, and warns the first time it's opened.
- Updates are installed by hand, and Dito doesn't check their signature.
- Software already running as you can read what you can read, including Dito's history.

## Report a problem

Use **Report a vulnerability** on the repository's Security tab if it's there. If not, open an issue that asks for a private way to
talk, without the details.
