---
name: wplog
description: Browse, filter, and deduplicate WordPress debug.log and wc-logs/*.log files locally or in Docker, with bounded JSON output. Use when debugging WordPress errors, PHP stack traces, or plugin logs.
---

# wplog

Use `wplog` instead of `tail`, `grep`, or `docker exec cat` when reading WordPress logs. It groups multi-line PHP stack traces, deduplicates repeated entries, collapses WordPress core and WP-CLI frames, strips `CONTEXT: {...}` blobs with `--compact`, and respects `--max-bytes` with valid JSON.

## Workflow

1. List available logs and error counts:
   ```bash
   wplog list --json
   wplog list /path/to/site -n 10 --json
   ```
2. Pull recent errors in one bounded JSON call:
   ```bash
   wplog logs --since 10m -l error --dedup --compact --app-only --max-bytes 12000 --json
   ```
3. Narrow to one source or filter out background noise:
   ```bash
   wplog logs -s debug -l warning --app-only -n 15 --json
   wplog logs -s fatal-errors -g "Uncaught" -C 2 --json
   wplog logs -v heartbeat -v cron --max-entry-bytes 500 --json
   ```
4. Inspect the full `CONTEXT` payload for one entry by dropping `--compact`:
   ```bash
   wplog logs -s my-plugin -g "<request-id>" --pretty-json
   ```

## Flags (`wplog logs`)

| Flag | Purpose |
|---|---|
| `[FILE...]` | Local log file(s); omitted reads piped stdin, `WPLOG_PATH`, configured `path`, or auto-discovers `./wp-content/` |
| `--docker <name>` | Optional: read from Docker container(s); repeatable to interleave multiple containers (falls back to `WPLOG_DOCKER` or `docker` in config) |
| `-s, --source <name>` | Filter log files by name before reading (`debug`, `fatal-errors`) |
| `-l, --level <lvl>` | Minimum severity: `debug`, `info`, `notice`, `warning`, `error`, `critical` |
| `-g, --grep <text>` | Case-insensitive match across message and stack trace |
| `-v, --exclude <text>` | Exclude entries matching substring (case-insensitive, repeatable) |
| `--since <win>` | Relative window (`30s`, `5m`, `2h`, `1d`) or RFC3339 timestamp |
| `-C, --context <n>` | Include `n` entries before and after each match |
| `-n, --limit <n>` | Keep only the last `n` matching entries |
| `--dedup` | Collapse repeated entries with `count`, `first_seen`, and `last_seen` |
| `--compact` | Strip inline `CONTEXT: {...}` JSON |
| `--app-only` | Collapse `wp-includes/`, `wp-admin/`, and WP-CLI stack frames |
| `--max-entry-bytes <n>` | Cap each individual entry's message and body in bytes |
| `--max-bytes <n>` | Cap total output size by dropping the oldest entries first |
| `--json` | Emit `{"summary":{...},"entries":[...]}` |
| `-f, --follow` | Stream new entries (NDJSON when combined with `--json`) |

## Extra log paths

To include plugin-specific log files (for example `logstash.log`), add `extra_paths` in `.wplog.json` or `~/.config/wplog/config.json`:

```json
{
  "docker": "wordpress",
  "extra_paths": ["wp-content/plugins/*/plugin.log"]
}
```

## Exit codes and streams

- Exit codes: `0` ok, `1` I/O, UTF-8, or Docker error, `2` invalid flag/config or no log sources found.
- With `--json`, errors go to `stdout` as `{"error":{"code":"...","flag":"...","message":"...","hint":"..."}}`.
- `stdout` contains only data; `stderr` carries headers and next-step hints.
- Run `wplog guide` for a short inline reference.
