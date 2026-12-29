#!/bin/bash
# Builds dist/Dito.app.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --arch arm64 --product Dito
products="$(swift build -c release --arch arm64 --show-bin-path)"
app=dist/Dito.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$products/Dito" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
# A release is named by its tag, so the app always knows its real version.
if [ "${GITHUB_REF_TYPE:-}" = tag ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${GITHUB_REF_NAME#v}" "$app/Contents/Info.plist"
fi
cp Resources/AppIcon.icns "$app/Contents/Resources/"
for bundle in "$products"/*.bundle; do
  if [ -e "$bundle" ]; then cp -R "$bundle" "$app/Contents/Resources/"; fi
done
# Signed for this Mac only. Sharing it properly needs an Apple Developer certificate.
# The hardened runtime stops other programs from putting their code inside Dito to borrow its permissions.
codesign --force --options runtime --entitlements Resources/Dito.entitlements --sign "${SIGNING_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
echo "Built $app"
