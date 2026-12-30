#!/bin/sh
# POSIX installer for prebuilt wplog binaries (with fail-closed SHA-256 verification).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/dmallory42/wplog/main/install.sh | sh
#   sh install.sh [--version X.Y.Z|latest] [--repo OWNER/REPO] [--dir DIR] [--base-url URL]
set -eu

say() { printf '%s\n' "$*"; }
err() { printf 'wplog-install: %s\n' "$*" >&2; }
die() { err "$*"; exit 1; }

usage() {
  cat <<'EOF'
usage: install.sh [options]
  --version VER     Version to install (X.Y.Z or "latest"; default: WPLOG_VERSION or latest)
  --repo OWNER/REPO GitHub release repo (default: WPLOG_REPO)
  --base-url URL    Override download base URL (for mirrors or local E2E testing)
  --dir DIR         Install directory (default: WPLOG_INSTALL_DIR or $HOME/.local/bin)
  -h, --help        Show this help
EOF
}

detect_host() {
  platform=$(uname -sm) || die "failed to detect host platform"
  case "$platform" in
    "Darwin arm64") printf '%s\n' "macos-arm64" ;;
    "Linux x86_64") printf '%s\n' "linux-x86_64" ;;
    "Linux aarch64") printf '%s\n' "linux-arm64" ;;
    *) die "no prebuilt wplog binary for $platform (supported: macOS arm64, Linux x86_64, Linux arm64)" ;;
  esac
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print tolower($1)}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print tolower($1)}'
  else
    die "neither sha256sum nor shasum is available on PATH"
  fi
}

parse_expected_sha() {
  sums_file=$1
  want_name=$2
  found=""
  while IFS= read -r raw || [ -n "$raw" ]; do
    line=$(printf '%s' "$raw" | tr -d '\r')
    [ -n "$line" ] || continue
    digest=$(printf '%s' "$line" | cut -c1-64)
    sep=$(printf '%s' "$line" | cut -c65-66)
    name=$(printf '%s' "$line" | cut -c67-)
    [ "${#digest}" -eq 64 ] || die "malformed SHA256SUMS.txt line"
    case "$digest" in *[!0-9a-fA-F]*) die "malformed SHA256SUMS.txt digest" ;; esac
    case "$sep" in "  "|" *") ;; *) die "malformed SHA256SUMS.txt separator" ;; esac
    name=${name#./}
    [ "$name" = "$want_name" ] || continue
    lower=$(printf '%s' "$digest" | tr 'A-F' 'a-f')
    if [ -z "$found" ]; then
      found=$lower
    elif [ "$found" != "$lower" ]; then
      die "conflicting SHA-256 entries for $want_name"
    fi
  done < "$sums_file"
  [ -n "$found" ] || die "SHA256SUMS.txt has no entry for $want_name"
  printf '%s\n' "$found"
}

resolve_latest_version() {
  repo=$1
  tag=""
  if command -v curl >/dev/null 2>&1; then
    eff=$(curl -fsSLI --proto '=https' --tlsv1.2 --connect-timeout 20 --max-time 40 \
      -o /dev/null -w '%{url_effective}' -- "https://github.com/$repo/releases/latest" 2>/dev/null || true)
    case "$eff" in
      https://github.com/*/releases/tag/*) tag=${eff##*/releases/tag/} ;;
    esac
  fi
  if [ -z "$tag" ] && command -v gh >/dev/null 2>&1; then
    tag=$(gh release view -R "$repo" --json tagName --jq '.tagName' 2>/dev/null || true)
  fi
  [ -n "$tag" ] || die "could not resolve latest release for $repo (pass --version X.Y.Z)"
  printf '%s\n' "${tag#v}"
}

fetch_file() {
  url=$1
  dest=$2
  repo=$3
  tag=$4
  file=$5
  if command -v curl >/dev/null 2>&1; then
    if curl -fsSL --connect-timeout 20 --max-time 120 -o "$dest" -- "$url"; then
      return 0
    fi
    rm -f "$dest"
  fi
  if [ -n "$repo" ] && command -v gh >/dev/null 2>&1; then
    if gh release download "$tag" -R "$repo" -p "$file" --dir "$(dirname "$dest")" --clobber >/dev/null 2>&1; then
      return 0
    fi
  fi
  die "failed to download $url"
}

main() {
  ver="${WPLOG_VERSION:-latest}"
  repo="${WPLOG_REPO:-dmallory42/wplog}"
  base_url="${WPLOG_BASE_URL:-}"
  install_dir="${WPLOG_INSTALL_DIR:-$HOME/.local/bin}"

  while [ $# -gt 0 ]; do
    case "$1" in
      --version) [ $# -ge 2 ] || die "--version requires a value"; ver=$2; shift 2 ;;
      --repo) [ $# -ge 2 ] || die "--repo requires a value"; repo=$2; shift 2 ;;
      --base-url) [ $# -ge 2 ] || die "--base-url requires a value"; base_url=$2; shift 2 ;;
      --dir) [ $# -ge 2 ] || die "--dir requires a value"; install_dir=$2; shift 2 ;;
      -h|--help) usage; exit 0 ;;
      *) die "unknown option: $1" ;;
    esac
  done

  host=$(detect_host)

  if [ -n "$base_url" ]; then
    [ "$ver" != "latest" ] || die "--version X.Y.Z is required when using --base-url"
    ver=${ver#v}
    base_url=${base_url%/}
  else
    [ -n "$repo" ] || die "set --repo OWNER/REPO (or WPLOG_REPO) or --base-url URL"
    if [ "$ver" = "latest" ]; then
      ver=$(resolve_latest_version "$repo")
    fi
    ver=${ver#v}
    base_url="https://github.com/$repo/releases/download/v$ver"
  fi

  archive="wplog-$ver-$host.tar.gz"
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/wplog-install.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT

  say "Downloading wplog $ver ($host)..."
  fetch_file "$base_url/SHA256SUMS.txt" "$tmp/SHA256SUMS.txt" "$repo" "v$ver" "SHA256SUMS.txt"
  fetch_file "$base_url/$archive" "$tmp/$archive" "$repo" "v$ver" "$archive"

  expected=$(parse_expected_sha "$tmp/SHA256SUMS.txt" "$archive")
  actual=$(sha256_of "$tmp/$archive")
  [ "$actual" = "$expected" ] || die "SHA-256 mismatch for $archive (got $actual, expected $expected)"

  mkdir -p "$tmp/unpack"
  tar -xzf "$tmp/$archive" -C "$tmp/unpack"
  [ -f "$tmp/unpack/wplog" ] || die "archive did not contain wplog binary"
  chmod +x "$tmp/unpack/wplog"

  smoke=$("$tmp/unpack/wplog" --version | head -n 1 | tr -d '\r') || die "staged wplog --version failed"
  [ "$smoke" = "$ver" ] || die "staged wplog --version returned '$smoke', expected '$ver'"

  mkdir -p "$install_dir"
  install -m 0755 "$tmp/unpack/wplog" "$install_dir/wplog"
  say "Installed wplog $ver to $install_dir/wplog"

  case ":${PATH:-}:" in
    *":$install_dir:"*) ;;
    *)
      say ""
      say "Add $install_dir to your PATH:"
      say "  export PATH=\"$install_dir:\$PATH\""
      ;;
  esac

  say ""
  say "Next steps:"
  say "  wplog init                 # set default Docker container & install agent skill"
  say "  wplog skill install        # install ~/.agents/skills/wplog/SKILL.md only"
}

main "$@"
