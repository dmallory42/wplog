#!/bin/sh
# End-to-end distribution test:
# 1. Serves dist/ over local HTTP
# 2. Installs wplog via install.sh into an isolated temp HOME + bin dir
# 3. Verifies --version, `wplog init --yes --json`, SKILL.md, config.json, and live `wplog list`
# 4. Verifies fail-closed rejection when SHA256SUMS.txt is tampered with
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
ROOT_DIR=$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd -P)
DIST_DIR="${1:-$ROOT_DIR/dist}"

[ -f "$DIST_DIR/SHA256SUMS.txt" ] || { printf 'e2e: missing %s/SHA256SUMS.txt (run package-release.sh first)\n' "$DIST_DIR" >&2; exit 1; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/wplog-e2e.XXXXXX")
server_pid=""
cleanup() {
  if [ -n "$server_pid" ]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

# Pick a free localhost port and serve dist/.
port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$DIST_DIR" >/dev/null 2>&1 &
server_pid=$!

# Wait briefly for HTTP server to come up.
tries=0
while ! curl -fsS "http://127.0.0.1:$port/SHA256SUMS.txt" >/dev/null 2>&1; do
  tries=$((tries + 1))
  [ "$tries" -lt 30 ] || { printf 'e2e: local HTTP server failed to start\n' >&2; exit 1; }
  sleep 0.1
done

ver=$(awk '{print $2}' "$DIST_DIR/SHA256SUMS.txt" | head -n 1 | sed -E 's/^wplog-([0-9]+\.[0-9]+\.[0-9]+)-.*/\1/')
[ -n "$ver" ] || { printf 'e2e: could not parse version from SHA256SUMS.txt\n' >&2; exit 1; }

iso_home="$tmp/home"
iso_bin="$tmp/bin"
mkdir -p "$iso_home"

printf '==> 1. Testing HTTP install via install.sh (v%s)...\n' "$ver"
HOME="$iso_home" sh "$ROOT_DIR/install.sh" \
  --base-url "http://127.0.0.1:$port" \
  --version "$ver" \
  --dir "$iso_bin"

got_ver=$("$iso_bin/wplog" --version | head -n 1 | tr -d '\r')
[ "$got_ver" = "$ver" ] || { printf 'e2e: expected version %s, got %s\n' "$ver" "$got_ver" >&2; exit 1; }
printf '✓ Binary installed and --version matches (%s)\n' "$got_ver"

printf '==> 2. Testing wplog init in isolated HOME...\n'
init_out=$(HOME="$iso_home" PWD="$iso_home" "$iso_bin/wplog" init --docker wordpress --yes --json)
printf '%s\n' "$init_out"
[ -f "$iso_home/.config/wplog/config.json" ] || { printf 'e2e: config.json not created\n' >&2; exit 1; }
[ -f "$iso_home/.agents/skills/wplog/SKILL.md" ] || { printf 'e2e: SKILL.md not created\n' >&2; exit 1; }
grep -q 'name: wplog' "$iso_home/.agents/skills/wplog/SKILL.md"
grep -q '"wordpress"' "$iso_home/.config/wplog/config.json"
printf '✓ config.json and SKILL.md created cleanly\n'

printf '==> 3. Testing installed binary parses local WP logs cleanly...\n'
sample_site="$tmp/site/wp-content"
mkdir -p "$sample_site"
printf '[30-Dec-2026 09:32:41 UTC] PHP Fatal error: Uncaught Error: Boom\n' > "$sample_site/debug.log"
list_out=$(HOME="$iso_home" PWD="$iso_home" "$iso_bin/wplog" list --json "$tmp/site")
printf '%s\n' "$list_out"
printf '%s' "$list_out" | grep -q '"errors":1'
printf '✓ Installed binary parsed sample WordPress log\n'

printf '==> 4. Testing fail-closed SHA-256 tamper rejection...\n'
kill "$server_pid" 2>/dev/null || true
wait "$server_pid" 2>/dev/null || true
server_pid=""

bad_dist="$tmp/bad-dist"
mkdir -p "$bad_dist"
cp "$DIST_DIR"/wplog-*.tar.gz "$bad_dist/"
sed 's/^[0-9a-f]/0/; s/^0/1/' "$DIST_DIR/SHA256SUMS.txt" > "$bad_dist/SHA256SUMS.txt"

bad_port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')
python3 -m http.server "$bad_port" --bind 127.0.0.1 --directory "$bad_dist" >/dev/null 2>&1 &
server_pid=$!
tries=0
while ! curl -fsS "http://127.0.0.1:$bad_port/SHA256SUMS.txt" >/dev/null 2>&1; do
  tries=$((tries + 1))
  [ "$tries" -lt 30 ] || { printf 'e2e: tamper HTTP server failed to start\n' >&2; exit 1; }
  sleep 0.1
done

bad_bin="$tmp/bad-bin"
if HOME="$iso_home" sh "$ROOT_DIR/install.sh" \
  --base-url "http://127.0.0.1:$bad_port" \
  --version "$ver" \
  --dir "$bad_bin" >"$tmp/tamper.out" 2>&1; then
  printf 'e2e: FAIL — install.sh accepted a tampered checksum!\n' >&2
  exit 1
fi
grep -q 'SHA-256 mismatch' "$tmp/tamper.out"
[ ! -e "$bad_bin/wplog" ] || { printf 'e2e: FAIL — binary installed despite mismatch!\n' >&2; exit 1; }
printf '✓ Tampered SHA-256 rejected fail-closed (no binary installed)\n'

printf '\nALL E2E DISTRIBUTION CHECKS PASSED\n'
