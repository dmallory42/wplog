# wplog

A fast, zero-dependency WordPress log browser built in [Blood](https://github.com/anomalyco/blood) for both humans and AI coding agents.

Parses WordPress `debug.log` and `wc-logs/*.log` files (local or inside Docker), groups multi-line PHP stack traces, deduplicates repeated entries (normalizing request correlation IDs), trims WordPress core frames, strips verbose `CONTEXT: {...}` blobs, and enforces strict byte budgets without ever breaking JSON.

## Install

### Prebuilt binary (recommended)
```sh
curl -fsSL https://raw.githubusercontent.com/dmallory42/wplog/main/install.sh | sh
```
Downloads the platform binary (`macos-arm64`, `linux-x86_64`, or `linux-arm64`), verifies its SHA-256 checksum against `SHA256SUMS.txt`, smoke-runs `wplog --version`, and installs to `~/.local/bin/wplog` (override with `--dir`).

### Package a local release tarball
```sh
sh scripts/package-release.sh dist
```

### First-time setup (config + agent skill)
```sh
wplog init
```
Or non-interactively:
```sh
wplog init --docker wordpress --yes
```
This saves your default container to `~/.config/wplog/config.json` and installs the bundled Agent Skill to `~/.agents/skills/wplog/SKILL.md` so AI coding agents (Pi, Antigravity, Claude Code, Codex, Cursor, Gemini CLI) discover `wplog` automatically with zero `AGENTS.md` edits.

To install just the skill (globally or project-locally):
```sh
wplog skill install          # ~/.agents/skills/wplog/SKILL.md
wplog skill install --local  # ./.agents/skills/wplog/SKILL.md
```
If published on GitHub, users can also install the skill via `npx skills add dmallory42/wplog`.

## Usage

```sh
# Discover newest logs with sizes, entry counts, and error counts
wplog list
wplog list -s fatal-errors -n 5

# Browse recent errors (deduped, compact, WP core frames collapsed)
wplog logs -l error --dedup --compact --app-only

# Filter to one log source and live-follow new entries
wplog logs -s debug -l warning -f

# Severity breakdown with visual bars (or --json)
wplog stats

# Agent-optimized bounded JSON envelope
wplog logs --since 10m -l error --dedup --compact --app-only --max-bytes 12000 --json

# Machine-readable cheat sheet
wplog guide
```

## Configuration precedence

Highest to lowest:
1. `--docker <name>` CLI flag
2. `WPLOG_DOCKER` environment variable
3. `.wplog.json` in the current directory or any parent directory
4. `$XDG_CONFIG_HOME/wplog/config.json` (defaults to `~/.config/wplog/config.json`)
5. Local auto-discovery (`./debug.log`, `./wp-content/debug.log`, `wc-logs/*.log`)

## Development

```sh
blood check
blood test
blood lint --dead
blood build -o wplog
```

## License

Licensed under the [GNU General Public License v2.0 or later](LICENSE) (`GPL-2.0-or-later`), the same license as WordPress.
