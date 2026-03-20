#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS_DIR="$ROOT_DIR/.github/assets"
CAST_PATH="$ASSETS_DIR/tmux-smart-name-demo.cast"
GIF_PATH="$ASSETS_DIR/tmux-smart-name-demo.gif"

mkdir -p "$ASSETS_DIR"

asciinema rec --overwrite --idle-time-limit 1 --command "$ROOT_DIR/scripts/demo-record.sh" "$CAST_PATH"

agg --font-family "Fira Code" --theme dracula "$CAST_PATH" "$GIF_PATH"

printf 'Generated:\n- %s\n- %s\n' "$CAST_PATH" "$GIF_PATH"
