#!/bin/zsh
# Makes a release: universal build, Developer ID signature, Apple notarisation, a zip for
# GitHub Releases and the Homebrew cask with the right checksum. Does NOT upload anything.
#
# One-time set-up (needs your Apple ID and an app-specific password from appleid.apple.com):
#   xcrun notarytool store-credentials speed-editor-keys --apple-id <you@example.com> --team-id <TEAMID>
set -euo pipefail
cd "${0:A:h}"
VERSION="$(cat VERSION)"
APP="dist/Speed Editor Keys.app"
ZIP="dist/SpeedEditorKeys-$VERSION.zip"
PROFILE="speed-editor-keys"

security find-identity -v -p codesigning | grep -q "Developer ID Application" || { echo "A Developer ID Application certificate is needed."; exit 1; }
xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1 || { echo "Notarisation credentials missing: run the store-credentials line at the top of this script once."; exit 1; }

./build.sh --universal
lipo -archs "$APP/Contents/MacOS/Speed Editor Keys"

rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$APP"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
spctl --assess --type execute --verbose "$APP"

SHA=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
sed -e "s/@VERSION@/$VERSION/" -e "s/@SHA256@/$SHA/" packaging/homebrew/speed-editor-keys.rb.in > dist/speed-editor-keys.rb
echo
echo "Ready: $ZIP"
echo "Next, by hand: create the GitHub release v$VERSION with that zip, then copy dist/speed-editor-keys.rb"
echo "into the tap repository (pela6905/homebrew-tap, folder Casks/)."
