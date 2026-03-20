#!/usr/bin/env bash

set -euo pipefail

SOCKET="smartname-demo-$$"
SESSION="smartname-demo"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TMUX_FILE="$ROOT_DIR/smart-name.tmux"
TMP_DIR="$(mktemp -d)"
REPO_DIR="$TMP_DIR/repo-demo"

cleanup() {
  tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

mkdir -p "$REPO_DIR"
git -C "$REPO_DIR" init -q

tmux -L "$SOCKET" -f /dev/null new-session -d -s "$SESSION"
tmux -L "$SOCKET" source-file "$TMUX_FILE"
PANE_ID="$(tmux -L "$SOCKET" display-message -p -t "$SESSION:0.0" -F '#{pane_id}')"

preview_name() {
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

  sh -c "$command"
}

type_line() {
  local line="$1"
  local i
  local char

  printf '$ '
  for ((i = 0; i < ${#line}; i++)); do
    char="${line:i:1}"
    printf '%s' "$char"
    case "$char" in
      ' ')
        sleep 0.05
        ;;
      *)
        sleep 0.03
        ;;
    esac
  done
  printf '\n'
}

run_demo_line() {
  local command="$1"

  type_line "$command"
  eval "$command"
  sleep 0.45
}

printf 'tmux-smart-name demo\n\n'
sleep 0.8

run_demo_line "preview_name '$REPO_DIR' python3"
run_demo_line "preview_name '$REPO_DIR' cargo"
run_demo_line "preview_name '$REPO_DIR' nvim"
run_demo_line "preview_name '$REPO_DIR' git"

type_line "# command groups are configurable"
sleep 0.8
