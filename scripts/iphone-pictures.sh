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

for scene in welcome home settings; do
  open_scene "$scene"; sleep 5; picture "phone-$scene"
done
open_scene talk; sleep 7; picture phone-talk
# Another app in front, so the Dynamic Island takes over.
xcrun simctl launch "$phone" com.apple.Preferences >/dev/null; sleep 3; picture phone-island
