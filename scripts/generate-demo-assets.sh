#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS_DIR="$ROOT_DIR/.github/assets"
CAST_PATH="$ASSETS_DIR/tmux-smart-name-demo.cast"
GIF_PATH="$ASSETS_DIR/tmux-smart-name-demo.gif"

mkdir -p "$ASSETS_DIR"

asciinema rec --overwrite --idle-time-limit 1 --cols 100 --rows 28 --command "$ROOT_DIR/scripts/demo-record.sh" "$CAST_PATH"

python3 - "$CAST_PATH" <<'PY'
import json
import pathlib
import sys

cast_path = pathlib.Path(sys.argv[1])
lines = cast_path.read_text(encoding="utf-8").splitlines()

if len(lines) > 1:
    events = []
    for line in lines[1:]:
        try:
            events.append(json.loads(line))
        except json.JSONDecodeError:
            events.append(None)

    while events and isinstance(events[-1], list) and len(events[-1]) >= 3 and events[-1][1] == "o" and "[exited]" in events[-1][2]:
        events.pop()

    new_lines = [lines[0]]
    for event in events:
        if event is None:
            continue
        new_lines.append(json.dumps(event, ensure_ascii=False, separators=(",", ":")))

    cast_path.write_text("\n".join(new_lines) + "\n", encoding="utf-8")
PY

agg --font-family "Fira Code" --theme dracula "$CAST_PATH" "$GIF_PATH"

printf 'Generated:\n- %s\n- %s\n' "$CAST_PATH" "$GIF_PATH"
