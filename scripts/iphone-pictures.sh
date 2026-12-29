#!/bin/bash
# Opens the iPhone app in a simulator with made-up words and prints a picture of every screen.
set -euo pipefail
app="$1"
phone="$(xcrun simctl list devices available | grep -E 'iPhone [0-9]+ Pro Max' | tail -1 | grep -oE '[0-9A-F-]{36}')"
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl ui "$phone" appearance dark
xcrun simctl install "$phone" "$app"
# With Reduce Motion on, the films would have nothing to show.
xcrun simctl spawn "$phone" defaults write com.apple.Accessibility ReduceMotionEnabled -bool NO

picture() {
  xcrun simctl io "$phone" screenshot "/tmp/$1.png" >/dev/null 2>&1
  sips -s format jpeg -s formatOptions 75 -Z 1400 "/tmp/$1.png" --out "/tmp/$1.jpg" >/dev/null
  echo "PREVIEW $1 $(base64 -i "/tmp/$1.jpg" | tr -d '\n')"
}
open_scene() { SIMCTL_CHILD_DITO_DEMO="$1" xcrun simctl launch --terminate-running-process "$phone" com.albsramos.dito.phone >/dev/null; }

swiftc -o /tmp/film-strip "$(dirname "$0")/film-strip.swift"
# film <name> <seconds> <top|bottom> <command>: films what the command does
film() {
  xcrun simctl io "$phone" recordVideo --codec h264 --force "/tmp/$1.mov" >"/tmp/$1.txt" 2>&1 &
  local recording=$!
  for _ in $(seq 30); do grep -q "Recording started" "/tmp/$1.txt" && break; sleep 1; done
  $4
  sleep "$2"; kill -INT "$recording"; wait "$recording" || true
  /tmp/film-strip "/tmp/$1.mov" "/tmp/$1-film.jpg" "$3"
  echo "PREVIEW phone-film-$1 $(base64 -i "/tmp/$1-film.jpg" | tr -d '\n')"
}
buttons() { open_scene buttons; }
other_app() { xcrun simctl launch "$phone" com.apple.Preferences >/dev/null; }

for scene in welcome home settings; do
  open_scene "$scene"; sleep 5; picture "phone-$scene"
done
# Talk turning into Done, Cancel and Pause, and back.
film buttons 14 bottom buttons
open_scene talk; sleep 7; picture phone-talk
# Another app in front, so the Dynamic Island takes over.
other_app; sleep 3; picture phone-island
# The island opening by itself and the wave flying to its small place.
open_scene island; sleep 4
film island 12 top other_app
# The same in slow motion, because the simulator skips most of a fast flight.
SIMCTL_CHILD_DITO_FLIGHT=2.8 open_scene island; sleep 4
film island-slow 12 top other_app

# What Dito and iOS said about the island.
xcrun simctl spawn "$phone" log show --last 3m --style compact \
  --predicate 'subsystem == "com.albsramos.dito.phone" OR (process == "SpringBoard" AND (eventMessage CONTAINS[c] "alerting" OR eventMessage CONTAINS[c] "expanded" OR eventMessage CONTAINS[c] "suppress"))' \
  | cut -c1-260 | grep -v "Sending activity" | tail -150 || true
