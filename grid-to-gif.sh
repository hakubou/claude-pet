#!/bin/bash
# テキストのドット絵（@palette + @frame）→ 透過アニメGIF。
# 画像生成AI不要。テキストなのでフレーム間のズレが原理的に起きません。
#
# Usage: ./grid-to-gif.sh <sprite.txt> <fps> <out.gif> [scale]
#   例:  ./grid-to-gif.sh sprites/owl-idle.txt 5 ~/.claude/pet/pets/owl/idle.gif
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
BIN="$DIR/ClaudePet.app/Contents/MacOS/ClaudePet"
[ -x "$BIN" ] || { echo "先に ./build.sh を実行してください"; exit 1; }

SRC="$1"; FPS="$2"; OUT="$3"; SCALE="${4:-16}"
[ -f "$SRC" ] && [ -n "$FPS" ] && [ -n "$OUT" ] || {
    echo "使い方: ./grid-to-gif.sh <sprite.txt> <fps> <out.gif> [scale]"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# グリッドは余白込みで設計されているのでトリミングしない。
# こうすると全状態が同じキャンバスになり、状態を切り替えても
# ペットの大きさ・位置がぶれません。
echo "==> 1/2 グリッドを描画（x${SCALE}）"
"$BIN" --grid "$SRC" "$TMP" "$SCALE"

echo "==> 2/2 GIF化（${FPS}fps）"
mkdir -p "$(dirname "$OUT")"
"$BIN" --make-gif "$OUT" "$FPS" "$TMP"/frame_*.png

echo "完成: $OUT"
