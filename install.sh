#!/bin/bash
# Build ClaudePet.app and wire it into Claude Code's hooks.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

echo "==> Building app"
"$DIR/build.sh"

echo "==> Installing Claude Code hooks into ~/.claude/settings.json"
/usr/bin/python3 - "$DIR/hooks/pet-state.sh" <<'PY'
import json, os, sys
hook = sys.argv[1]
cfg_dir = os.path.expanduser("~/.claude")
os.makedirs(cfg_dir, exist_ok=True)
path = os.path.join(cfg_dir, "settings.json")
try:
    with open(path) as f:
        cfg = json.load(f)
except Exception:
    cfg = {}

def cmd(state):
    return {"type": "command", "command": f"{hook} {state}"}

hooks = cfg.setdefault("hooks", {})
for ev, st in {
    "SessionStart": "idle",
    "UserPromptSubmit": "thinking",
    "Notification": "waiting",
    "Stop": "done",
    "SessionEnd": "sleep",
}.items():
    hooks[ev] = [{"hooks": [cmd(st)]}]
hooks["PreToolUse"] = [{"matcher": "*", "hooks": [cmd("working")]}]

with open(path, "w") as f:
    json.dump(cfg, f, indent=2)
print("   updated", path)
PY

echo "==> Launching"
open "$DIR/ClaudePet.app"

cat <<EOF

セットアップ完了です 🐾
  - 新しい Claude Code セッションを開始するとペットが反応します。
  - Dock のペットを右クリック → オプション → "Dock に追加" で常駐できます。
EOF
