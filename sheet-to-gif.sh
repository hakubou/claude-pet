#!/bin/bash
# Sprite sheet (single horizontal row, solid background) -> transparent animated GIF.
# スライス → 背景を透過（クロマキー）→ GIF化 を一発で行います。外部ツール不要。
#
# Usage: ./sheet-to-gif.sh <sheet.png> <frames> <fps> <out.gif>
#   例:  ./sheet-to-gif.sh figs/owl_idle.png 6 5 ~/.claude/pet/pets/owl/idle.gif
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
BIN="$DIR/ClaudePet.app/Contents/MacOS/ClaudePet"
[ -x "$BIN" ] || { echo "先に ./build.sh を実行してください"; exit 1; }

SHEET="$1"; N="$2"; FPS="$3"; OUT="$4"
[ -f "$SHEET" ] && [ -n "$N" ] && [ -n "$FPS" ] && [ -n "$OUT" ] || {
    echo "使い方: ./sheet-to-gif.sh <sheet.png> <frames> <fps> <out.gif>"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "==> 1/4 スライス（${N}コマ）"
"$BIN" --slice-sheet "$SHEET" "$N" 1 "$TMP"

echo "==> 2/4 背景を透過（クロマキー）"
for f in "$TMP"/frame_*.png; do "$BIN" --dekey "$f" "$f"; done

echo "==> 3/4 余白を自動トリミング（共通バウンディングボックス）"
"$BIN" --crop-union "$TMP"

echo "==> 4/4 GIF化（${FPS}fps）"
mkdir -p "$(dirname "$OUT")"
"$BIN" --make-gif "$OUT" "$FPS" "$TMP"/frame_*.png

echo "完成: $OUT （${N}コマ / ${FPS}fps / 透過）"
