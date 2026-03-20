# Default options (set once; user overrides in .tmux.conf still win).
set-option -goq @smart-name-groups "ai python rust editor"
set-option -goq @smart-name-group-ai-commands "claude,claude-code,codex,opencode,ollama,llama-server,llama-cli,aider"
set-option -goq @smart-name-group-ai-suffix " ✨"
set-option -goq @smart-name-group-python-commands "python,python3,pip,pip3,pipx,poetry,uv,uvx"
set-option -goq @smart-name-group-python-suffix " 🐍"
set-option -goq @smart-name-group-rust-commands "cargo,rust,rustc,rustup"
set-option -goq @smart-name-group-rust-suffix " 🦀"
set-option -goq @smart-name-group-editor-commands "vim,nvim,emacs,nano,vi"
set-option -goq @smart-name-group-editor-suffix " 📝"
set-option -goq @smart-name-enable-decorations "on"

# Capture tmux's native rename format once for non-Git fallbacks.
run-shell 'tmux set-option -goq @smart-name-native-format "$(tmux show-option -gqv automatic-rename-format)"'

# Compile command-group rules once to reduce per-refresh tmux option lookups.
run-shell 'groups="$(tmux show-option -gqv @smart-name-groups)"; compiled=""; for group in $groups; do commands="$(tmux show-option -gqv @smart-name-group-${group}-commands)"; [ -z "$commands" ] && continue; suffix="$(tmux show-option -gqv @smart-name-group-${group}-suffix)"; compiled="${compiled}${commands}__SN_SEP__${suffix}__SN_REC__"; done; tmux set-option -gq @smart-name-compiled-rules "$compiled"'

# Wire plugin naming into tmux automatic rename.
set-option -gq automatic-rename on
set-option -g automatic-rename-format "#(sh -c 'pane_path=\"\$1\"; pane_command=\"\$2\"; pane_id=\"\$3\"; get_option() { tmux show-option -gqv \"\$1\"; }; trim_spaces() { value=\"\$1\"; value=\"\${value#\"\${value%%[![:space:]]*}\"}\"; value=\"\${value%\"\${value##*[![:space:]]}\"}\"; printf \"%s\" \"\$value\"; }; raw_format=\$(get_option @smart-name-format); if [ -n \"\$raw_format\" ]; then tmux display-message -p -t \"\$pane_id\" -F \"\$raw_format\"; exit 0; fi; repo_root=\$(git -C \"\$pane_path\" rev-parse --show-toplevel 2>/dev/null || true); if [ -z \"\$repo_root\" ]; then native_format=\$(get_option @smart-name-native-format); if [ -n \"\$native_format\" ]; then tmux display-message -p -t \"\$pane_id\" -F \"\$native_format\"; else printf \"%s\" \"\$pane_command\"; fi; exit 0; fi; repo_name=\${repo_root##*/}; if [ \"\$(get_option @smart-name-enable-decorations)\" != \"on\" ]; then printf \"%s\" \"\$repo_name\"; exit 0; fi; compiled_rules=\$(get_option @smart-name-compiled-rules); remaining=\"\$compiled_rules\"; while [ -n \"\$remaining\" ]; do rule=\"\${remaining%%__SN_REC__*}\"; if [ \"\$rule\" = \"\$remaining\" ]; then remaining=\"\"; else remaining=\"\${remaining#*__SN_REC__}\"; fi; [ -z \"\$rule\" ] && continue; commands=\"\${rule%%__SN_SEP__*}\"; suffix=\"\${rule#*__SN_SEP__}\"; old_ifs=\$IFS; IFS=\",\"; set -- \$commands; IFS=\$old_ifs; for configured_command in \"\$@\"; do cleaned_command=\$(trim_spaces \"\$configured_command\"); if [ \"\$pane_command\" = \"\$cleaned_command\" ]; then printf \"%s%s\" \"\$repo_name\" \"\$suffix\"; exit 0; fi; done; done; printf \"%s\" \"\$repo_name\"' -- \"#{pane_current_path}\" \"#{pane_current_command}\" \"#{pane_id}\")"
