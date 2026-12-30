#!/bin/sh
# Build a portable release binary of wplog and package it into dist/ with SHA256SUMS.txt.
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
ROOT_DIR=$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd -P)
OUT_DIR="${1:-$ROOT_DIR/dist}"

if command -v blood >/dev/null 2>&1; then
  BLOOD_BIN=$(command -v blood)
elif [ -x "$HOME/.blood/bin/blood" ]; then
  BLOOD_BIN="$HOME/.blood/bin/blood"
else
  printf 'package-release: blood not found on PATH or ~/.blood/bin/blood\n' >&2
  exit 1
fi

platform=$(uname -sm)
case "$platform" in
  "Darwin arm64") host="macos-arm64" ;;
  "Linux x86_64") host="linux-x86_64" ;;
  "Linux aarch64") host="linux-arm64" ;;
  *)
    printf 'package-release: unsupported platform: %s\n' "$platform" >&2
    exit 1
    ;;
esac

mkdir -p "$OUT_DIR"
stage=$(mktemp -d "${TMPDIR:-/tmp}/wplog-pkg.XXXXXX")
trap 'rm -rf "$stage"' EXIT

printf 'Building portable release binary (%s)...\n' "$host"
(
  cd "$ROOT_DIR"
  BLOOD_CPU=generic "$BLOOD_BIN" build --release -o "$stage/wplog"
)

ver=$("$stage/wplog" --version | head -n 1 | tr -d '\r')
[ -n "$ver" ] || { printf 'package-release: failed to read wplog --version\n' >&2; exit 1; }

cp "$ROOT_DIR/README.md" "$stage/README.md"
cp "$ROOT_DIR/LICENSE" "$stage/LICENSE"
mkdir -p "$stage/skills/wplog"
cp "$ROOT_DIR/skills/wplog/SKILL.md" "$stage/skills/wplog/SKILL.md"

archive="wplog-$ver-$host.tar.gz"
tar -czf "$OUT_DIR/$archive" -C "$stage" wplog README.md LICENSE skills/wplog/SKILL.md

(
  cd "$OUT_DIR"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$archive" > SHA256SUMS.txt
  else
    shasum -a 256 "$archive" > SHA256SUMS.txt
  fi
)

printf 'Packaged: %s/%s\n' "$OUT_DIR" "$archive"
printf 'Checksums: %s/SHA256SUMS.txt\n' "$OUT_DIR"
cat "$OUT_DIR/SHA256SUMS.txt"
