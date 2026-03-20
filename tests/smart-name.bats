#!/usr/bin/env bats

setup() {
  ROOT_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  TMUX_FILE="$ROOT_DIR/smart-name.tmux"
  SOCKET="smartname-bats-${BATS_TEST_NUMBER}-$$"
  SESSION="smartname-tests"

  tmux -L "$SOCKET" -f /dev/null new-session -d -s "$SESSION"
  tmux -L "$SOCKET" source-file "$TMUX_FILE"
  PANE_ID="$(tmux -L "$SOCKET" display-message -p -t "$SESSION:0.0" -F '#{pane_id}')"

  TEST_TMP="$(mktemp -d)"
  mkdir -p "$TEST_TMP/repo-alpha" "$TEST_TMP/non-repo"
  git -C "$TEST_TMP/repo-alpha" init -q

  tmux -L "$SOCKET" set-option -gq @smart-name-group-ai-suffix ' [ai]'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-python-suffix ' [py]'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-rust-suffix ' [rs]'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-editor-suffix ' [ed]'
}

teardown() {
  tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
  rm -rf "$TEST_TMP"
}

compute_name() {
  local pane_path="$1"
  local pane_command="$2"
  local pane_id="$3"
  local raw_format
  local repo_root
  local native_format
  local repo_name
  local groups
  local group
  local commands
  local suffix
  local token

  raw_format="$(tmux -L "$SOCKET" show-option -gqv @smart-name-format)"
  if [ -n "$raw_format" ]; then
    tmux -L "$SOCKET" display-message -p -t "$pane_id" -F "$raw_format"
    return
  fi

  repo_root="$(git -C "$pane_path" rev-parse --show-toplevel 2>/dev/null || true)"
  if [ -z "$repo_root" ]; then
    native_format="$(tmux -L "$SOCKET" show-option -gqv @smart-name-native-format)"
    if [ -n "$native_format" ]; then
      tmux -L "$SOCKET" display-message -p -t "$pane_id" -F "$native_format"
    else
      printf '%s\n' "$pane_command"
    fi
    return
  fi

  repo_name="$(basename "$repo_root")"
  if [ "$(tmux -L "$SOCKET" show-option -gqv @smart-name-enable-decorations)" != "on" ]; then
    printf '%s\n' "$repo_name"
    return
  fi

  groups="$(tmux -L "$SOCKET" show-option -gqv @smart-name-groups)"
  for group in $groups; do
    commands="$(tmux -L "$SOCKET" show-option -gqv "@smart-name-group-${group}-commands")"
    [ -z "$commands" ] && continue

    old_ifs="$IFS"
    IFS=","
    # shellcheck disable=SC2086
    set -- $commands
    IFS="$old_ifs"

    for token in "$@"; do
      token="$(printf '%s' "$token" | tr -d '[:space:]')"
      if [ "$pane_command" = "$token" ]; then
        suffix="$(tmux -L "$SOCKET" show-option -gqv "@smart-name-group-${group}-suffix")"
        printf '%s%s\n' "$repo_name" "$suffix"
        return
      fi
    done
  done

  printf '%s\n' "$repo_name"
}

@test "inside git repo with matching command" {
  result="$(compute_name "$TEST_TMP/repo-alpha" python3 "$PANE_ID")"
  [ "$result" = "repo-alpha [py]" ]
}

@test "inside git repo with default ollama command" {
  result="$(compute_name "$TEST_TMP/repo-alpha" ollama "$PANE_ID")"
  [ "$result" = "repo-alpha [ai]" ]
}

@test "inside git repo with default uvx command" {
  result="$(compute_name "$TEST_TMP/repo-alpha" uvx "$PANE_ID")"
  [ "$result" = "repo-alpha [py]" ]
}

@test "inside git repo without matching command" {
  result="$(compute_name "$TEST_TMP/repo-alpha" git "$PANE_ID")"
  [ "$result" = "repo-alpha" ]
}

@test "inside git repo with default rust command" {
  result="$(compute_name "$TEST_TMP/repo-alpha" cargo "$PANE_ID")"
  [ "$result" = "repo-alpha [rs]" ]
}

@test "first matching group wins" {
  tmux -L "$SOCKET" set-option -gq @smart-name-groups 'tools ai python rust'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-tools-commands 'python3'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-tools-suffix ' [tools]'

  result="$(compute_name "$TEST_TMP/repo-alpha" python3 "$PANE_ID")"
  [ "$result" = "repo-alpha [tools]" ]
}

@test "decorations disabled returns repo only" {
  tmux -L "$SOCKET" set-option -gq @smart-name-enable-decorations off
  result="$(compute_name "$TEST_TMP/repo-alpha" python3 "$PANE_ID")"
  [ "$result" = "repo-alpha" ]
}

@test "custom group extension works" {
  tmux -L "$SOCKET" set-option -gq @smart-name-groups 'node ai python rust editor'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-node-commands 'node,nodejs,npm'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-node-suffix ' [node]'

  result="$(compute_name "$TEST_TMP/repo-alpha" nodejs "$PANE_ID")"
  [ "$result" = "repo-alpha [node]" ]
}

@test "outside git repo uses native fallback" {
  tmux -L "$SOCKET" set-option -gq @smart-name-native-format 'native-fallback'
  result="$(compute_name "$TEST_TMP/non-repo" bash "$PANE_ID")"
  [ "$result" = "native-fallback" ]
}

@test "raw format override bypasses all logic" {
  tmux -L "$SOCKET" set-option -gq @smart-name-format 'raw-override'
  result="$(compute_name "$TEST_TMP/repo-alpha" python3 "$PANE_ID")"
  [ "$result" = "raw-override" ]
}

@test "commands with spaces still match" {
  tmux -L "$SOCKET" set-option -gq @smart-name-groups 'python'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-python-commands 'python, python3'
  tmux -L "$SOCKET" set-option -gq @smart-name-group-python-suffix ' [py]'

  result="$(compute_name "$TEST_TMP/repo-alpha" python3 "$PANE_ID")"
  [ "$result" = "repo-alpha [py]" ]
}

@test "automatic-rename-format is wired to plugin logic" {
  rename_format="$(tmux -L "$SOCKET" show-option -gqv automatic-rename-format)"

  [[ "$rename_format" == *"@smart-name-compiled-rules"* ]]
  [[ "$rename_format" == *"@smart-name-enable-decorations"* ]]
  [[ "$rename_format" == *"#{pane_current_path}"* ]]
}
