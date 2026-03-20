# Contributing

Thanks for contributing to `tmux-smart-name`.

## Development setup

Requirements:

- `tmux`
- `git`
- `bash`

Clone and enter the repo:

```bash
git clone https://github.com/techwizrd/tmux-smart-name.git
cd tmux-smart-name
```

## Run checks locally

All tests (bats-core, TAP output):

```bash
tests/run-tests.sh
```

All linters and checks via pre-commit (`prek`):

```bash
prek run --all-files
```

Optional performance benchmark:

```bash
scripts/benchmark-rename.sh
```

## Record the README demo

Use the included script to regenerate both cast and GIF:

```bash
scripts/generate-demo-assets.sh
```

This creates:

- `.github/assets/tmux-smart-name-demo.cast`
- `.github/assets/tmux-smart-name-demo.gif`

## Style guidelines

- Keep shell code simple and explicit.
- Prefer obvious control flow over abstraction.
- Preserve tmux native behavior (especially manual rename semantics).
- Keep plugin behavior generic and configuration-driven.

## Pull requests

Please include:

- a short explanation of the user-facing behavior change
- updates to README when behavior or configuration changes
- passing local checks (`prek run --all-files`)
