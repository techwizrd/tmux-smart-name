#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if command -v bats >/dev/null 2>&1; then
  BATS_BIN="$(command -v bats)"
else
  BATS_BIN="$ROOT_DIR/scripts/bats"
fi

exec "$BATS_BIN" --formatter tap "$ROOT_DIR/tests" "$@"
