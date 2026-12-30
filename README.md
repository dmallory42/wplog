# wplog

A CLI for browsing and filtering WordPress logs (`debug.log` and `wc-logs/*.log`), locally or inside a Docker container. Written in [Blood](https://github.com/anomalyco/blood).

Groups multi-line PHP stack traces, deduplicates repeated entries, collapses WordPress core frames, strips inline `CONTEXT: {...}` JSON, and caps output size for terminal or agent use.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/dmallory42/wplog/main/install.sh | sh
```

Installs to `~/.local/bin/wplog` (macOS arm64, Linux x86_64/arm64).

## Setup

```sh
wplog init
```

Sets a default Docker container and installs the agent skill to `~/.agents/skills/wplog/SKILL.md`. For non-interactive setup:

```sh
wplog init --docker wordpress --yes
```

To install only the skill:

```sh
wplog skill install
# or: npx skills add dmallory42/wplog
```

## Usage

```sh
# List logs with sizes and error counts
wplog list
wplog list -s fatal-errors -n 5

# Recent errors (deduplicated, compact, core stack frames collapsed)
wplog logs -l error --dedup --compact --app-only

# Follow a single log source
wplog logs -s debug -l warning -f

# Severity counts
wplog stats

# Bounded JSON output
wplog logs --since 10m -l error --dedup --compact --app-only --max-bytes 12000 --json
```

## Configuration

Resolved in order:

1. `--docker <name>`
2. `WPLOG_DOCKER`
3. `.wplog.json` (current or parent directory)
4. `~/.config/wplog/config.json` (respects `XDG_CONFIG_HOME`)
5. Local files (`debug.log`, `wp-content/debug.log`, `wc-logs/*.log`)

## Development

```sh
blood check
blood test
blood lint --dead
blood build -o wplog
```

## License

[GPL-2.0-or-later](LICENSE)
