# wplog

A CLI for browsing and filtering WordPress logs (`debug.log` and `wc-logs/*.log`). Works on local directories, individual files, piped stdin, or inside a Docker container. Written in [Blood](https://github.com/anomalyco/blood).

![wplog terminal output](docs/screenshot.png)

## Features

- Parses WordPress `debug.log` and `wc-logs/*.log` files, merging multiple logs chronologically
- Groups multi-line PHP stack traces into single entries and collapses `wp-includes/` and WP-CLI frames (`--app-only`)
- Deduplicates repeated entries by normalising request IDs (`--dedup`), strips verbose inline `CONTEXT: {...}` blobs (`--compact`), and caps oversized entries (`--max-entry-bytes`)
- Filters by log source (`-s`), severity (`-l`), substring (`-g`), exclusions (`-v`), time window (`--since`), and surrounding context (`-C`), or follows live (`-f`)
- Auto-discovers logs in the current WordPress directory, reads configured `extra_paths` globs, or interleaves one or more Docker containers (`--docker`)
- Outputs bounded JSON (`--json --max-bytes`) with clean `stdout`/`stderr` separation and ships a bundled `SKILL.md` for coding agents

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/dmallory42/wplog/main/install.sh | sh
```

Installs to `~/.local/bin/wplog` (macOS arm64, Linux x86_64/arm64).

## Usage

Run inside any WordPress directory, pass a path, or pipe stdin:

```sh
# List logs with sizes and error counts
wplog list
wplog list /path/to/site -s fatal-errors -n 5

# Recent errors (deduplicated, compact, core stack frames collapsed)
wplog logs -l error --dedup --compact --app-only

# Follow a single log source
wplog logs -s debug -l warning -f

# Severity counts
wplog stats

# Bounded JSON output
wplog logs --since 10m -l error --dedup --compact --app-only --max-bytes 12000 --json

# Read from one or more Docker containers
wplog logs --docker wordpress -l error --dedup --compact
wplog logs --docker site --docker api --since 5m -v heartbeat --compact
```

## Setup (optional)

```sh
wplog init
```

Sets an optional default local path or Docker container and installs the agent skill to `~/.agents/skills/wplog/SKILL.md`. Non-interactive examples:

```sh
wplog init --path /path/to/wordpress --yes
wplog init --docker wordpress --yes
```

To install only the skill:

```sh
wplog skill install
# or: npx skills add dmallory42/wplog
```

Shell completions (`bash`, `zsh`, `fish`):

```sh
wplog completions zsh > "${fpath[1]}/_wplog"
```

## Configuration

Resolved in order:

1. Explicit file/directory argument, piped stdin, or `--docker <name>`
2. `WPLOG_PATH`, `WPLOG_DOCKER`, or `WPLOG_EXTRA_PATHS`
3. `.wplog.json` (current or parent directory)
4. `~/.config/wplog/config.json` (respects `XDG_CONFIG_HOME`)
5. Current directory (`debug.log`, `wp-content/debug.log`, `wc-logs/*.log`)

To map multiple local repos without placing `.wplog.json` inside them, add a `projects` map in `~/.config/wplog/config.json`:

```json
{
  "projects": {
    "/path/to/site": {
      "docker": "wordpress",
      "extra_paths": ["wp-content/plugins/*/plugin.log"]
    }
  }
}
```

## Development

```sh
blood check
blood test
blood lint --dead
blood build -o wplog
```

## License

[GPL-2.0-or-later](LICENSE)
