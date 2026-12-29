# iPhone app

The same stores as on the Mac, with their own screens. `PhoneApp` wires them together, like `AppDelegate` on the Mac.
It isn't released yet, and has only run in the simulator.

## A dictation from the Action Button

`TalkIntent` runs inside Dito without opening it. iOS lets it use the microphone only while a Live Activity runs, so
`IslandController` starts one first. iOS doesn't let an app in the background copy, so `PhoneClipboard` keeps the words
until Dito opens.

## The Dynamic Island

Live Activities can't draw every frame. Each update is a new picture, and iOS slides from the last one to the next.

- **Opening by itself** is an alert with a silent sound. An update that arrives while it opens cancels it, so
  `IslandController` sends nothing until `quietUntil`.
- **Updates that come too fast are skipped.** Ten a second showed nothing at all, two a second are fine.
- **iOS moves every point in a straight line** between two updates. The curve of `Flight` needs the ones in between.
- The small island has room only on the left and right of the camera, and cuts off what doesn't fit.
- Ask for the Live Activity off the main thread when the app is open. It can freeze the screen for a second or two.

## The buttons

`ButtonFlow` says where everything is for a `progress` from 0 to 1, and `ButtonLiquid` draws it. The first run is
choppy in the simulator, because everything still has to load, so CI films it twice.

## Demo

`DITO_DEMO=welcome|home|settings|talk|buttons|island` opens a debug build with made-up words and no microphone.
