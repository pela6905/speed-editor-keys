#!/bin/zsh
# Builds "Speed Editor Keys.app" into dist/.
#   ./build.sh              build for this Mac
#   ./build.sh --universal  build for Apple silicon and Intel
#   ./build.sh --install    also copy to /Applications and start it
# Signs with your "Developer ID Application" certificate if you have one, otherwise ad hoc.
set -euo pipefail
cd "${0:A:h}"

NAME="Speed Editor Keys"
BUNDLE_ID="io.github.pela6905.speed-editor-keys"
VERSION="$(cat VERSION)"
WORK="$HOME/Library/Caches/SpeedEditorKeys"
APP="dist/$NAME.app"
ARCH=(--arch arm64)
[[ " $* " == *" --universal "* ]] && ARCH=(--arch arm64 --arch x86_64)
SP=(--scratch-path "$WORK/build")

swift test "${SP[@]}" 2>&1 | tail -1
swift build "${SP[@]}" -c release "${ARCH[@]}" 2>&1 | grep -E "error|Build complete" | tail -2
BIN=$(swift build "${SP[@]}" -c release "${ARCH[@]}" --show-bin-path)

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/SpeedEditorApp" "$APP/Contents/MacOS/$NAME"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>$NAME</string>
  <key>CFBundleDisplayName</key><string>$NAME</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleExecutable</key><string>$NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$(date +%Y%m%d%H%M)</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>sv</string></array>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>MIT licence. Unofficial; not affiliated with Blackmagic Design.</string>
</dict></plist>
PLIST

xattr -cr "$APP"
IDENTITY=$(security find-identity -v -p codesigning | grep -m1 "Developer ID Application" | sed -E 's/.*"(.*)"/\1/' || true)
if [[ -n "$IDENTITY" ]]; then
  codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
else
  echo "No Developer ID certificate: signing ad hoc (macOS will ask again for Accessibility after each build)."
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP" && echo "Built and signed: $APP"

if [[ " $* " == *" --install "* ]]; then
  pkill -x "$NAME" 2>/dev/null && sleep 1 || true
  rm -rf "/Applications/$NAME.app"
  cp -R "$APP" /Applications/
  open "/Applications/$NAME.app"
  echo "Installed: /Applications/$NAME.app"
fi
