# wplog

A CLI for browsing and filtering WordPress logs (`debug.log` and `wc-logs/*.log`), locally or inside a Docker container. Written in [Blood](https://github.com/anomalyco/blood).

It groups multi-line PHP stack traces, deduplicates repeated entries, collapses WordPress core frames, strips inline `CONTEXT: {...}` JSON when you want a compact view, and caps output size cleanly for both terminal use and coding agents.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/dmallory42/wplog/main/install.sh | sh
```

This downloads the binary for your platform (`macos-arm64`, `linux-x86_64`, or `linux-arm64`), checks its SHA-256 against `SHA256SUMS.txt`, and installs it to `~/.local/bin/wplog` (pass `--dir` to change the path).

## Setup

```sh
wplog init
```

Or non-interactively:

```sh
wplog init --docker wordpress --yes
```

This writes your default container to `~/.config/wplog/config.json` and installs the skill file to `~/.agents/skills/wplog/SKILL.md` so coding agents pick up `wplog` automatically.

To install only the skill:

```sh
wplog skill install          # ~/.agents/skills/wplog/SKILL.md
wplog skill install --local  # ./.agents/skills/wplog/SKILL.md
```

You can also install the skill with `npx skills add dmallory42/wplog`.

## Usage

```sh
# List logs with sizes, entry counts, and error counts
wplog list
wplog list -s fatal-errors -n 5

# Show recent errors (deduplicated, compact, core stack frames collapsed)
wplog logs -l error --dedup --compact --app-only

# Filter to one log source and follow new entries
wplog logs -s debug -l warning -f

# Severity counts
wplog stats

# Bounded JSON output
wplog logs --since 10m -l error --dedup --compact --app-only --max-bytes 12000 --json

# Quick reference
wplog guide
```

## Configuration

`wplog` resolves the target container in this order:

1. `--docker <name>`
2. `WPLOG_DOCKER`
3. `.wplog.json` in the current or a parent directory
4. `$XDG_CONFIG_HOME/wplog/config.json` (defaults to `~/.config/wplog/config.json`)
5. Local files (`./debug.log`, `./wp-content/debug.log`, `wc-logs/*.log`)

## Development

```sh
blood check
blood test
blood lint --dead
blood build -o wplog
sh scripts/package-release.sh dist
```

## License

[GNU General Public License v2.0 or later](LICENSE) (`GPL-2.0-or-later`).
