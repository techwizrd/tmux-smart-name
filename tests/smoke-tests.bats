#!/usr/bin/env bats

setup() {
  ROOT_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  TMUX_FILE="$ROOT_DIR/smart-name.tmux"
  SOCKET="smartname-smoke-${BATS_TEST_NUMBER}-$$"
  SESSION="smartname-smoke"

  TEST_TMP="$(mktemp -d)"
  mkdir -p "$TEST_TMP/repo"
  git -C "$TEST_TMP/repo" init -q

  tmux -L "$SOCKET" -f /dev/null new-session -d -s "$SESSION" -c "$TEST_TMP/repo"
  tmux -L "$SOCKET" source-file "$TMUX_FILE"
  tmux -L "$SOCKET" source-file "$TMUX_FILE"
}

teardown() {
  tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
  rm -rf "$TEST_TMP"
}

@test "default options are initialized" {
  groups="$(tmux -L "$SOCKET" show-option -gqv @smart-name-groups)"
  decorations="$(tmux -L "$SOCKET" show-option -gqv @smart-name-enable-decorations)"
  rust_commands="$(tmux -L "$SOCKET" show-option -gqv @smart-name-group-rust-commands)"
  native_format="$(tmux -L "$SOCKET" show-option -gqv @smart-name-native-format)"
  rename_format="$(tmux -L "$SOCKET" show-option -gqv automatic-rename-format)"

  [ -n "$groups" ]
  [[ "$groups" == *"rust"* ]]
  [ -n "$decorations" ]
  [ -n "$rust_commands" ]
  [ -n "$native_format" ]
  [ -n "$rename_format" ]
}

@test "automatic-rename-format includes required inputs" {
  rename_format="$(tmux -L "$SOCKET" show-option -gqv automatic-rename-format)"

  [[ "$rename_format" == *"@smart-name-compiled-rules"* ]]
  [[ "$rename_format" == *"@smart-name-enable-decorations"* ]]
  [[ "$rename_format" == *"#{pane_current_path}"* ]]
  [[ "$rename_format" == *"#{pane_current_command}"* ]]
  [[ "$rename_format" == *"#{pane_id}"* ]]
}
