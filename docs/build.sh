#!/bin/zsh
# Rebuilds the manual (docs/manual.html and docs/manual.docx) from the app's own source.
# Run after changing the function list or the default keys. Needs Node.js and Xcode's command line tools.
# The build stops if a function has no explanation in docs/build/innehall.js.
set -euo pipefail
cd "${0:A:h}"
WORK="$HOME/Library/Caches/SpeedEditorKeys"
mkdir -p "$WORK/docbuild"
[[ -d "$WORK/docbuild/node_modules/docx" ]] || (cd "$WORK/docbuild" && npm init -y >/dev/null && npm install docx@9.5.1 >/dev/null)
[[ -x "$WORK/svg2png" ]] || swiftc -O ../tools/svg2png.swift -o "$WORK/svg2png"
# A fresh picture of the window, in English and light mode, without touching the device.
if [[ -x "../dist/Speed Editor Keys.app/Contents/MacOS/Speed Editor Keys" ]]; then
  "../dist/Speed Editor Keys.app/Contents/MacOS/Speed Editor Keys" --render-window "$PWD/images/window.png" -AppleLanguages "(en)" >/dev/null 2>&1 || true
fi
cd build
node bilder.js
cd ../images
for f in tangentbord flode startordning ikoner hjulet; do "$WORK/svg2png" $f.svg $f.png 1960; done
"$WORK/svg2png" fonster.svg fonster-siffror.png 1960
cd ../build
node webb.js
NODE_PATH="$WORK/docbuild/node_modules" node word.js
