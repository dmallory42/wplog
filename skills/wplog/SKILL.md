---
name: wplog
description: Browse, filter, deduplicate, and inspect WordPress `debug.log` and `wc-logs/*.log` files (local or inside Docker) with token-bounded JSON output. Use whenever debugging WordPress errors, PHP stack traces, plugin/webhook logs, or checking what happened in a local WordPress container.
---

# wplog

Use `wplog` instead of raw `tail`/`grep`/`docker exec cat` when inspecting WordPress logs. It groups multi-line PHP stack traces, deduplicates repeated entries (normalizing request IDs), trims WordPress core frames, strips verbose `CONTEXT: {...}` blobs, and caps output cleanly without breaking JSON.

## Preferred agent workflow

1. **Discover logs first** (fast, bounded, shows entry & error counts):
   ```bash
   wplog list --json
   # or with an explicit container:
   wplog list --docker <container> -n 10 --json
   ```
2. **Fetch recent errors in one bounded JSON call:**
   ```bash
   wplog logs --since 10m -l error --dedup --compact --app-only --max-bytes 12000 --json
   ```
3. **Narrow to one log source or search term with surrounding context:**
   ```bash
   wplog logs -s debug -l warning --app-only -n 15 --json
   wplog logs -s fatal-errors -g "Uncaught" -C 2 --json
   ```
4. **Inspect full `CONTEXT` / JSON payload for a specific entry:**
   Drop `--compact` and filter by a unique substring or request ID:
   ```bash
   wplog logs -s my-plugin -g "<request-id>" --pretty-json
   ```

## Key flags (`wplog logs`)

| Flag | Purpose |
|---|---|
| `--docker <name>` | Target a Docker container (falls back to `WPLOG_DOCKER`, `.wplog.json`, or `~/.config/wplog/config.json`) |
| `-s, --source <name>` | Filter log files by short name/filename *before* reading (`debug`, `fatal-errors`, etc.) |
| `-l, --level <lvl>` | Minimum severity: `debug`, `info`, `notice`, `warning`, `error`, `critical` |
| `-g, --grep <text>` | Case-insensitive substring match across message and stack trace |
| `--since <win>` | Relative window (`30s`, `5m`, `2h`, `1d`) or RFC3339 timestamp |
| `-C, --context <n>` | Include `n` entries before and after each match |
| `-n, --limit <n>` | Keep only the last `n` matching entries |
| `--dedup` | Collapse repeated `(level, normalized_message)` entries with `count`, `first_seen`, `last_seen` |
| `--compact` | Strip inline `CONTEXT: {...}` JSON blobs for dense scanning |
| `--app-only` | Collapse `wp-includes/` / `wp-admin/` stack frames, keeping plugin/theme frames |
| `--max-bytes <n>` | Hard output byte cap; drops oldest entries first and never produces broken JSON |
| `--json` | Structured envelope: `{"summary":{"sources":[...],"total":N,"matched":N,"returned":N,"truncated":bool,"next":"...","by_level":[...]},"entries":[...]}` |
| `-f, --follow` | Live-stream new entries (NDJSON when combined with `--json`) |

## Contracts

* **Exit codes:** `0` = success, `1` = I/O, UTF-8, or Docker error, `2` = invalid flag/config or no log sources found.
* **JSON errors (`--json`):** Emits `{"error":{"code":"...","flag":"...","message":"...","hint":"..."}}` to `stdout`.
* **Streams:** `stdout` is pure data; `stderr` carries human context and `Next:` hints.
* Run `wplog guide` for a quick inline reference.
