#!/bin/bash
# Puts dist/Dito.app in dist/Dito.dmg, next to a shortcut to Applications.
set -euo pipefail
cd "$(dirname "$0")/.."
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto dist/Dito.app "$stage/Dito.app"
ln -s /Applications "$stage/Applications"
cp Resources/dmg.DS_Store "$stage/.DS_Store"
# macOS is sometimes still busy with the last disk image, so try more than once.
for attempt in 1 2 3; do
  if hdiutil create -volname Dito -srcfolder "$stage" -fs HFS+ -format UDZO -ov dist/Dito.dmg; then break; fi
  if [ "$attempt" = 3 ]; then exit 1; fi
  sleep 5
done
echo "Built dist/Dito.dmg"
