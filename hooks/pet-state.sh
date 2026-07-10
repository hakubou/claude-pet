#!/bin/bash
# Claude Code hook -> writes the pet state file.
# Usage: pet-state.sh <state>   (state: idle|thinking|working|done|waiting|sleep|error)
# The hook JSON arrives on stdin; the tool name (if present) becomes the message.
exec /usr/bin/python3 -c '
import sys, json, os, time
state = sys.argv[1] if len(sys.argv) > 1 else "idle"
msg = ""
try:
    raw = sys.stdin.read()
    if raw.strip():
        d = json.loads(raw)
        msg = str(d.get("tool_name") or d.get("message") or "")[:60]
except Exception:
    msg = ""
p = os.path.expanduser("~/.claude/pet")
os.makedirs(p, exist_ok=True)
tmp = os.path.join(p, "state.json.tmp")
dst = os.path.join(p, "state.json")
with open(tmp, "w") as f:
    json.dump({"state": state, "message": msg, "ts": int(time.time())}, f)
os.replace(tmp, dst)
' "$1"
