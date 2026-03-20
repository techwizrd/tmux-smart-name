#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TMUX_FILE="$ROOT_DIR/smart-name.tmux"
SOCKET="smartname-bench-$$"
SESSION="smartname-bench"
TMP_DIR=""
ITERATIONS="${1:-300}"

cleanup() {
  tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}

trap cleanup EXIT

if ! [[ "$ITERATIONS" =~ ^[0-9]+$ ]] || [ "$ITERATIONS" -le 0 ]; then
  printf 'usage: %s [iterations]\n' "$0" >&2
  exit 1
fi

render_name_from_format() {
  local pane_path="$1"
  local pane_command="$2"
  local format
  local command

  format="$(tmux -L "$SOCKET" show-option -gqv automatic-rename-format)"
  format="${format//\#\{pane_current_path\}/$pane_path}"
  format="${format//\#\{pane_current_command\}/$pane_command}"
  format="${format//\#\{pane_id\}/$PANE_ID}"

  command="${format#\#(}"
  command="${command%)}"

  sh -c "$command" >/dev/null
}

time_case() {
  local label="$1"
  local pane_path="$2"
  local pane_command="$3"
  local start_ms
  local end_ms
  local total_ms
  local avg_ms
  local i

  start_ms="$(date +%s%3N)"
  for ((i = 0; i < ITERATIONS; i++)); do
    render_name_from_format "$pane_path" "$pane_command"
  done
  end_ms="$(date +%s%3N)"

  total_ms=$((end_ms - start_ms))
  avg_ms="$(python3 - <<PY
total_ms = $total_ms
iterations = $ITERATIONS
print(f"{total_ms / iterations:.3f}")
PY
)"

  printf '%-24s total=%6d ms  avg=%7s ms\n' "$label" "$total_ms" "$avg_ms"
}

TMP_DIR="$(mktemp -d)"
mkdir -p "$TMP_DIR/repo" "$TMP_DIR/nonrepo"
git -C "$TMP_DIR/repo" init -q

tmux -L "$SOCKET" -f /dev/null new-session -d -s "$SESSION"
tmux -L "$SOCKET" source-file "$TMUX_FILE"
PANE_ID="$(tmux -L "$SOCKET" display-message -p -t "$SESSION:0.0" -F '#{pane_id}')"

printf 'tmux-smart-name rename benchmark\n'
printf 'iterations per case: %s\n\n' "$ITERATIONS"

time_case "in-repo python match" "$TMP_DIR/repo" "python3"
time_case "in-repo rust match" "$TMP_DIR/repo" "cargo"
time_case "in-repo no match" "$TMP_DIR/repo" "git"
time_case "outside repo fallback" "$TMP_DIR/nonrepo" "bash"
