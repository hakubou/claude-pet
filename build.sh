#!/bin/bash
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/ClaudePet.app"

echo "==> Building ClaudePet.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$DIR/Info.plist" "$APP/Contents/Info.plist"

swiftc -O \
    "$DIR/Sources/main.swift" \
    -o "$APP/Contents/MacOS/ClaudePet" \
    -framework AppKit -framework Foundation

# bundle any image themes shipped in the repo (pets/<name>/<state>.png)
# (done before icon rendering so a bundled theme can drive the app icon too)
if [ -d "$DIR/pets" ]; then
    echo "==> Bundling image themes from pets/"
    mkdir -p "$APP/Contents/Resources/pets"
    cp -R "$DIR/pets/." "$APP/Contents/Resources/pets/"
fi

# --- app icon: a fixed placeholder, independent of the active theme.
# Uses the committed assets/app-icon.png; falls back to rendering the built-in pet.
echo "==> Building app icon"
ICONSET="$DIR/.AppIcon.iconset"
rm -rf "$ICONSET"; mkdir -p "$ICONSET"
BIG="$DIR/assets/app-icon.png"
TMPBIG=""
if [ ! -f "$BIG" ]; then
    TMPBIG="$DIR/.icon_1024.png"
    CLAUDE_PET_THEME=builtin "$APP/Contents/MacOS/ClaudePet" --render-icon sleep "$TMPBIG"
    BIG="$TMPBIG"
fi
for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz"           "$BIG" --out "$ICONSET/icon_${sz}x${sz}.png"    >/dev/null
    sips -z "$((sz*2))" "$((sz*2))" "$BIG" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"; [ -n "$TMPBIG" ] && rm -f "$TMPBIG"

# ad-hoc sign so notifications / attention requests behave
codesign --force --deep --sign - "$APP" 2>/dev/null || true
touch "$APP"

echo "==> Done: $APP"
echo "    起動:  open \"$APP\""
