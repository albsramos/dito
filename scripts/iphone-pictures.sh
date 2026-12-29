#!/bin/bash
# Opens the iPhone app in a simulator with made-up words and prints a picture of every screen.
set -euo pipefail
app="$1"
phone="$(xcrun simctl list devices available | grep -E 'iPhone [0-9]+ Pro Max' | tail -1 | grep -oE '[0-9A-F-]{36}')"
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl ui "$phone" appearance dark
xcrun simctl install "$phone" "$app"

picture() {
  xcrun simctl io "$phone" screenshot "/tmp/$1.png" >/dev/null 2>&1
  sips -s format jpeg -s formatOptions 75 -Z 1400 "/tmp/$1.png" --out "/tmp/$1.jpg" >/dev/null
  echo "PREVIEW $1 $(base64 -i "/tmp/$1.jpg" | tr -d '\n')"
}
open_scene() { SIMCTL_CHILD_DITO_DEMO="$1" xcrun simctl launch --terminate-running-process "$phone" com.albsramos.dito.phone >/dev/null; }

swiftc -o /tmp/film-strip "$(dirname "$0")/film-strip.swift"
# film <name> <seconds> <top|bottom>
film() {
  xcrun simctl io "$phone" recordVideo --codec h264 --force "/tmp/$1.mov" >/dev/null 2>&1 &
  local recording=$!
  sleep "$2"; kill -INT "$recording"; wait "$recording" || true
  /tmp/film-strip "/tmp/$1.mov" "/tmp/$1-film.jpg" "$3"
  echo "PREVIEW phone-film-$1 $(base64 -i "/tmp/$1-film.jpg" | tr -d '\n')"
}

for scene in welcome home settings; do
  open_scene "$scene"; sleep 5; picture "phone-$scene"
done
# Talk turning into Done, Cancel and Pause, a second after opening.
open_scene talk & film buttons 12 bottom
open_scene talk; sleep 7; picture phone-talk
# Another app in front, so the Dynamic Island takes over.
xcrun simctl launch "$phone" com.apple.Preferences >/dev/null; sleep 3; picture phone-island
# The island opening by itself and the wave flying to its small place.
open_scene island; sleep 3
xcrun simctl launch "$phone" com.apple.Preferences >/dev/null
film island 12 top

# What Dito and iOS said about the island.
xcrun simctl spawn "$phone" log show --last 1m --style compact \
  --predicate 'subsystem == "com.albsramos.dito.phone" OR (process == "SpringBoard" AND eventMessage CONTAINS "com.albsramos.dito.phone" AND eventMessage CONTAINS[c] "alert")' \
  | cut -c1-300 | tail -40 || true
