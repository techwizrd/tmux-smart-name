# tmux-smart-name

[![CI](https://github.com/techwizrd/tmux-smart-name/actions/workflows/ci.yml/badge.svg)](https://github.com/techwizrd/tmux-smart-name/actions/workflows/ci.yml)
[![GitHub release](https://img.shields.io/github/v/release/techwizrd/tmux-smart-name)](https://github.com/techwizrd/tmux-smart-name/releases)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

Smart tmux window naming: Git-aware by default, fully configurable decorations.

## Demo

![tmux-smart-name demo](.github/assets/tmux-smart-name-demo.gif)

Recorded with [asciinema](https://asciinema.org/) and rendered with
[agg](https://github.com/asciinema/agg).

## What it does

- Inside a Git repo, names the window after the Git root directory.
- Optionally appends a suffix based on `#{pane_current_command}`.
- Outside a Git repo, falls back to tmux native automatic naming behavior.

Examples:

- `myapp` + `claude` -> `myapp ✨`
- `myapp` + `python3` -> `myapp 🐍`
- `myapp` + `cargo` -> `myapp 🦀`
- `myapp` + `nvim` -> `myapp 📝`

## Install

### TPM (recommended)

Add to `.tmux.conf`:

```tmux
set -g @plugin 'techwizrd/tmux-smart-name'
run '~/.tmux/plugins/tpm/tpm'
```

Reload tmux and install with `prefix + I`.

### Local checkout

```tmux
source-file '/path/to/tmux-smart-name/smart-name.tmux'
```

## Defaults

```tmux
set -g @smart-name-groups 'ai python rust editor'

set -g @smart-name-group-ai-commands 'claude,claude-code,codex,opencode,ollama,llama-server,llama-cli,aider'
set -g @smart-name-group-ai-suffix ' ✨'

set -g @smart-name-group-python-commands 'python,python3,pip,pip3,pipx,poetry,uv,uvx'
set -g @smart-name-group-python-suffix ' 🐍'

set -g @smart-name-group-rust-commands 'cargo,rust,rustc,rustup'
set -g @smart-name-group-rust-suffix ' 🦀'

set -g @smart-name-group-editor-commands 'vim,nvim,emacs,nano,vi'
set -g @smart-name-group-editor-suffix ' 📝'

set -g @smart-name-enable-decorations 'on'
```

## Configuration

- `@smart-name-groups`: ordered group names. First match wins.
- `@smart-name-group-<name>-commands`: comma-separated command names.
- `@smart-name-group-<name>-suffix`: suffix appended on match.
- `@smart-name-enable-decorations`: `on` or `off`.
- `@smart-name-format`: optional raw tmux format override (bypasses plugin logic).

Raw override example:

```tmux
set -g @smart-name-format '#{b:pane_current_path}'
```

## Matching rules

- Exact match against `#{pane_current_command}`.
- Match uses executable name only, not full command line.
- Group order controls priority.
- No group match -> repo name only.

## Customization examples

Add Node:

```tmux
set -g @smart-name-groups 'ai python rust editor node'
set -g @smart-name-group-node-commands 'node,nodejs,npm,pnpm,yarn'
set -g @smart-name-group-node-suffix ' 🟢'
```

Prioritize Terraform:

```tmux
set -g @smart-name-groups 'terraform ai python rust editor'
set -g @smart-name-group-terraform-commands 'terraform,tofu'
set -g @smart-name-group-terraform-suffix ' 🌍'
```

Use text suffixes:

```tmux
set -g @smart-name-group-ai-suffix ' [ai]'
set -g @smart-name-group-python-suffix ' [py]'
```

## Troubleshooting

- Blank or stale name: ensure window auto-rename is enabled:
  `tmux setw automatic-rename on`
- Updates feel slow: set `status-interval` to `1` in `.tmux.conf`.
- After changing `@smart-name-groups` or group command/suffix options, reload config
  (`tmux source-file ~/.tmux.conf`) so compiled rules refresh.
- Manual rename persists by design; plugin does not force it off.

### Instant updates on command exit (optional)

If you want decorations to clear as soon as a command exits, force a tmux redraw
when your shell prompt returns.

Fish (`~/.config/fish/config.fish`):

```fish
function __smart_name_refresh --on-event fish_prompt
    if set -q TMUX
        tmux refresh-client -S >/dev/null 2>&1
    end
end
```

Bash (`~/.bashrc`):

```bash
__smart_name_refresh() {
  [ -n "$TMUX" ] && tmux refresh-client -S >/dev/null 2>&1
}

PROMPT_COMMAND="__smart_name_refresh${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
```

Zsh (`~/.zshrc`):

```zsh
precmd() { tmux refresh-client -S >/dev/null 2>&1 || true }
```

## Development

Run tests (bats-core auto-bootstrap, [TAP](https://testanything.org/) output):

```bash
tests/run-tests.sh
```

(For desktop notifications, try
[tapcue](https://github.com/techwizrd/tapcue):
`tapcue run -- tests/run-tests.sh`)

Or run bats directly:

```bash
scripts/bats --formatter tap tests
```

Run all checks:

```bash
prek run --all-files
```

Optional performance benchmark:

```bash
scripts/benchmark-rename.sh
```

## TODO

- [ ] Add configurable decoration styles (suffix/prefix/bracket + separator options).
- [ ] Evaluate command matching extensions (exact match today, optional glob-style matching later).
- [ ] Add optional monorepo subdir hints (for example `repo/api`) when inside large repos.
- [ ] Add configurable max window-name length and truncation strategy.
- [ ] Add a debug/inspect command that explains naming decisions.
- [ ] Expand docs around Unicode/text fallback decorations (emoji as defaults, text as first-class).
- [ ] Add configurable non-Git fallback behavior (`native`, `cwd`, `off`).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Versioning

This project follows [Semantic Versioning](https://semver.org/).
Notable changes are tracked in [CHANGELOG.md](CHANGELOG.md).

## License

[Apache-2.0](LICENSE)
