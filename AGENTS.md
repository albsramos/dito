# Dito

Dictation for macOS that lives in the notch. Speech is transcribed on the Mac and never leaves it, unless you connect an online
provider with your own key and pick one of its models.

## Stack

Swift 6.2 toolchain, SwiftUI for views, AppKit for windows, Swift Package Manager, Swift Testing.
FluidAudio runs the speech models and is the only dependency.

## Layout

```
Sources/Dito/              main.swift only
Sources/DitoKit/App/       wiring, the main window, the menu bar
Sources/DitoKit/Domain/    plain types, no frameworks
Sources/DitoKit/Services/  mic, speech, typing, shortcuts, and the protocols the stores use (Ports.swift)
Sources/DitoKit/Features/  one folder per feature: its store and its views
Sources/DitoKit/Shared/    Theme (design tokens) and small controls
Sources/DitoKit/Phone/     the iPhone app's screens and wiring
ios/                       the iPhone app's Xcode project: App (Dynamic Island control), Island (what it draws), Shared
docs/                      read on demand
site/                      the web page: plain HTML, CSS and JavaScript, no build step
scripts/draw-icon.py       draws the logo; Resources/AppIcon.icns is made from Resources/icon.svg
scripts/draw-dmg-window.py lays out the download's window; scripts/dmg.sh builds the download
scripts/draw-banner.py     draws docs/banner.svg, the moving picture in the README
```

## Always

1. Dependencies point inward: `views → stores → services → domain`.
2. Nothing goes online unless the user asks: downloading a model, checking for updates, or
   checking a provider's key,
   or transcribing with a provider they connected and picked. Never pick one for them. No analytics, nothing in the background.
3. Audio stays in memory. Never write it to disk.
4. Boolean properties start with `is`, `are` or `has`.
5. Files stay under 250 lines, subviews are flat and private.
6. Colours come from `Theme`. The accent is for primary buttons only. Every model says where your voice goes (`PlaceBadge`).
7. The ideas are Alberto's, so commits are too: `git commit --author="albsramos <43968134+albsramos@users.noreply.github.com>"`. Always co-author whoever actually wrote the code: the coding agent or tool that made the change, and Alberto when he co-wrote it. Never copy `Co-Authored-By` trailers from earlier commits.

## Read before you…

- add a feature, store or service → `docs/architecture.md`
- add a transcription provider → `docs/architecture.md`, under Online providers
- change the iPhone app or its Dynamic Island → `docs/iphone.md`

## Before committing

`make check`. It needs a Mac with Xcode 26. Without one, push and read the CI result.
The `iPhone` workflow builds the iPhone app and prints pictures and films of it (`scripts/iphone-pictures.sh`).
It runs by itself only when the iPhone app's own files change; start it by hand after other changes that could affect it.
Push the branch, wait for it to pass, then push `main`: a commit that already passed is not built again, and neither is its release.
