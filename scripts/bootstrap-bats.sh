#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BATS_VERSION="${BATS_VERSION:-1.11.1}"
TOOLS_DIR="$ROOT_DIR/.tools"
INSTALL_DIR="$TOOLS_DIR/bats-core/$BATS_VERSION"
BIN_PATH="$INSTALL_DIR/bin/bats"
CACHE_DIR="$TOOLS_DIR/cache"
ARCHIVE_PATH="$CACHE_DIR/bats-core-v$BATS_VERSION.tar.gz"
DOWNLOAD_URL="https://github.com/bats-core/bats-core/archive/refs/tags/v$BATS_VERSION.tar.gz"

expected_sha_for_version() {
  case "$1" in
    1.11.1)
      printf '%s\n' '5c57ed9616b78f7fd8c553b9bae3c7c9870119edd727ec17dbd1185c599f79d9'
      ;;
    *)
      printf '%s\n' ''
      ;;
  esac
}

sha256_file() {
  local path="$1"

  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$path" | cut -d ' ' -f1
    return
  fi

  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$path" | cut -d ' ' -f1
    return
  fi

  printf 'no SHA256 tool found (need sha256sum or shasum)\n' >&2
  exit 1
}

if [ -x "$BIN_PATH" ]; then
  printf '%s\n' "$BIN_PATH"
  exit 0
fi

mkdir -p "$CACHE_DIR" "$TOOLS_DIR/bats-core"

if [ ! -f "$ARCHIVE_PATH" ]; then
  curl -fsSL "$DOWNLOAD_URL" -o "$ARCHIVE_PATH"
fi

EXPECTED_SHA="$(expected_sha_for_version "$BATS_VERSION")"
if [ -n "$EXPECTED_SHA" ]; then
  ACTUAL_SHA="$(sha256_file "$ARCHIVE_PATH")"
  if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
    printf 'checksum mismatch for bats-core %s\n' "$BATS_VERSION" >&2
    printf 'expected: %s\n' "$EXPECTED_SHA" >&2
    printf 'actual:   %s\n' "$ACTUAL_SHA" >&2
    exit 1
  fi
fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

tar -xzf "$ARCHIVE_PATH" -C "$tmp_dir"

rm -rf "$INSTALL_DIR"
mv "$tmp_dir/bats-core-$BATS_VERSION" "$INSTALL_DIR"

printf '%s\n' "$BIN_PATH"
