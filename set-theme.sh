#!/bin/bash
# Switch the active pet theme.
# Usage: ./set-theme.sh <name>     e.g. ./set-theme.sh cat   (builtin = drawn pet)
set -e
NAME="${1:-builtin}"
mkdir -p "$HOME/.claude/pet"
printf '%s\n' "$NAME" > "$HOME/.claude/pet/theme"
echo "テーマを '$NAME' に切り替えました（アプリは自動で読み直します）。"
if [ "$NAME" != "builtin" ] && [ ! -d "$HOME/.claude/pet/pets/$NAME" ]; then
    echo "※ ~/.claude/pet/pets/$NAME/ が見つかりません。画像を置くか、pets/$NAME/ を同梱して ./build.sh してください。"
fi
