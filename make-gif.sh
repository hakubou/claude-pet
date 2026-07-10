#!/bin/bash
# Assemble PNG frames into a looping animated GIF (uses the app binary; no extra tools).
# Usage: ./make-gif.sh <out.gif> <fps> <frame1.png> [frame2.png ...]
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
BIN="$DIR/ClaudePet.app/Contents/MacOS/ClaudePet"
[ -x "$BIN" ] || { echo "先に ./build.sh を実行してください"; exit 1; }
OUT="$1"; FPS="$2"; shift 2
[ -n "$OUT" ] && [ -n "$FPS" ] && [ "$#" -ge 1 ] || {
    echo "使い方: ./make-gif.sh <out.gif> <fps> <frame1.png> [frame2.png ...]"; exit 1; }
"$BIN" --make-gif "$OUT" "$FPS" "$@"
echo "作成: $OUT (${FPS}fps, $# フレーム)"
