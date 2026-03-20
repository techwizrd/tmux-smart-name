#!/usr/bin/env bash

set -euo pipefail

SOCKET="smartname-demo-$$"
SESSION="smartname-demo"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TMUX_FILE="$ROOT_DIR/smart-name.tmux"
TMP_DIR="$(mktemp -d)"
REPO_DIR="$TMP_DIR/repo-demo"
BIN_DIR="$TMP_DIR/demo-bin"
STYLE_FILE="$TMP_DIR/demo-style.tmux"
TARGET="$SESSION:0.0"
DEMO_SHELL="$(command -v bash)"
PANE_ID=""

cleanup() {
  tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

apply_demo_style() {
  local user_tmux_conf
  local dracula_powerline
  user_tmux_conf="$HOME/.tmux.conf"

  tmux -L "$SOCKET" set-option -gq status on
  tmux -L "$SOCKET" set-option -gq status-interval 1
  tmux -L "$SOCKET" set-option -gq aggressive-resize on
  tmux -L "$SOCKET" set-option -gq status-style "fg=#f8f8f2,bg=#282a36"
  tmux -L "$SOCKET" set-option -gq message-style "fg=#282a36,bg=#8be9fd"
  tmux -L "$SOCKET" set-option -gq mode-style "fg=#282a36,bg=#ffb86c"
  tmux -L "$SOCKET" set-option -gq status-left-length 30
  tmux -L "$SOCKET" set-option -gq status-right-length 50
  tmux -L "$SOCKET" set-option -gq status-left ""
  tmux -L "$SOCKET" set-option -gq status-right "#[fg=#6272a4]%Y-%m-%d #[fg=#bd93f9]%H:%M "
  tmux -L "$SOCKET" set-window-option -gq window-status-format " #[fg=#6272a4]#I:#W #[default]"
  tmux -L "$SOCKET" set-window-option -gq window-status-current-format " #[bold,fg=#282a36,bg=#50fa7b] #I:#W #[default]"

  : >"$STYLE_FILE"
  if [ -f "$user_tmux_conf" ]; then
    while IFS= read -r line; do
      case "$line" in
        set\ -g\ status\ * | \
          set\ -g\ status-interval\ * | \
          set\ -g\ status-left\ * | \
          set\ -g\ status-right\ * | \
          set\ -g\ status-left-length\ * | \
          set\ -g\ status-right-length\ * | \
          set\ -g\ status-style\ * | \
          set\ -g\ message-style\ * | \
          set\ -g\ mode-style\ * | \
          set\ -g\ aggressive-resize\ * | \
          setw\ -g\ window-status-format\ * | \
          setw\ -g\ window-status-current-format\ * | \
          set\ -g\ @dracula-*)
          printf '%s\n' "$line" >>"$STYLE_FILE"
          ;;
      esac
    done <"$user_tmux_conf"
  fi

  tmux -L "$SOCKET" source-file "$STYLE_FILE"

  dracula_powerline="$(tmux -L "$SOCKET" show-option -gqv @dracula-show-powerline)"
  case "$dracula_powerline" in
    true|on|1|yes)
      tmux -L "$SOCKET" set-option -gq status-left ""
      tmux -L "$SOCKET" set-option -gq status-right "#[fg=#6272a4]#[fg=#f8f8f2,bg=#6272a4] %Y-%m-%d #[fg=#bd93f9,bg=#6272a4]#[fg=#282a36,bg=#bd93f9,bold] %H:%M #[default]"
      tmux -L "$SOCKET" set-window-option -gq window-status-format "#[fg=#f8f8f2,bg=#6272a4] #I:#W #[fg=#6272a4,bg=#282a36]#[default]"
      tmux -L "$SOCKET" set-window-option -gq window-status-current-format "#[fg=#282a36,bg=#50fa7b,bold] #I:#W #[fg=#50fa7b,bg=#282a36]#[default]"
      ;;
  esac
}

prepare_demo_commands() {
  mkdir -p "$BIN_DIR"

  for command_name in python3 cargo nvim; do
    printf "#!/usr/bin/env bash\nexec sleep \"\${1:-1.2}\"\n" >"$BIN_DIR/$command_name"
    chmod +x "$BIN_DIR/$command_name"
  done
}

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
  command="${command//tmux /tmux -L \"$SOCKET\" }"

  sh -c "$command"
}

set_demo_name() {
  local pane_command="$1"
  local window_name

  window_name="$(preview_name "$REPO_DIR" "$pane_command")"
  tmux -L "$SOCKET" rename-window -t "$SESSION:0" "$window_name"
}

send_line() {
  local line="$1"
  tmux -L "$SOCKET" send-keys -t "$TARGET" -l "$line"
  tmux -L "$SOCKET" send-keys -t "$TARGET" Enter
}

drive_demo() {
  sleep 0.5
  send_line "clear"
  sleep 0.3

  set_demo_name "python3"
  send_line "python3"
  sleep 1.4

  set_demo_name "cargo"
  send_line "cargo"
  sleep 1.4

  set_demo_name "nvim"
  send_line "nvim"
  sleep 1.4

  set_demo_name "git"
  sleep 1.4

  send_line "printf '# command groups are configurable\\n'"
  sleep 1.0

  tmux -L "$SOCKET" kill-session -t "$SESSION"
}

mkdir -p "$REPO_DIR"
git -C "$REPO_DIR" init -q

tmux -L "$SOCKET" -f /dev/null new-session -d -s "$SESSION" -c "$REPO_DIR" "env PATH='$BIN_DIR:$PATH' PS1='\\$ ' '$DEMO_SHELL' --noprofile --norc -i"
tmux -L "$SOCKET" source-file "$TMUX_FILE"
PANE_ID="$(tmux -L "$SOCKET" display-message -p -t "$TARGET" -F '#{pane_id}')"
tmux -L "$SOCKET" set-window-option -t "$SESSION:0" automatic-rename off
apply_demo_style
prepare_demo_commands
set_demo_name "bash"

drive_demo &
tmux -L "$SOCKET" attach-session -t "$SESSION"
wait
