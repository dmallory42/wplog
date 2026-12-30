# AGENTS.md

`wplog` is a Blood package (`package.blood` + `.blood` files) with no external dependencies.

## Commands

```sh
blood check                        # type- and ownership-check
blood test                         # run unit and mocked-I/O tests (auto-syncs disk)
blood lint --dead                  # lint and dead-code check (keep at 0 findings)
blood build -o wplog               # build local binary
sh scripts/package-release.sh dist # build portable release tarball + SHA256SUMS.txt
sh scripts/test-dist-e2e.sh        # E2E HTTP install, SHA-256 tamper, and init test
```

For Blood syntax and stdlib signatures, run `blood guide`, `blood guide std`, or `blood map --sig 'std.*'` instead of guessing.

## Layout

- `main.blood`: CLI subcommands (`init`, `list`, `logs`, `stats`, `skill`, `guide`), TTY-aware input loading, `--follow` loop, and JSON/human error handling.
- `parser.blood`: WordPress `debug.log` and `wc-logs/*.log` header/timestamp parsing, multi-line grouping, WP core frame trimming, inline `CONTEXT: {...}` stripping, and display helpers.
- `filter.blood`: filtering, correlation-ID normalisation for `--dedup`, `--context` expansion, `--max-bytes` budget enforcement, human/JSON/NDJSON/stats renderers.
- `discover.blood`: local and Docker log discovery, `-s/--source` pre-read filtering, `wplog list` table renderer, and `wplog guide` text.
- `config.blood`: `.wplog.json` and XDG global config resolution (`path`, `docker`), config writer, and embedded `SKILL.md` installer.
- `wplog_tests.blood`: deterministic tests using `std.sys.MemFs`, `std.sys.Stdio.Capture`, `std.sys.Clock.Fixed`, `std.sys.Env.Test`, and `std.sys.Process.Test`.
- `skills/wplog/SKILL.md`: canonical Agent Skill file for `npx skills add`.

## Invariants

- Keep `skills/wplog/SKILL.md` and `skill_markdown()` in `config.blood` identical when changing flags or output shapes.
- Keep `version` in `package.blood` and `@cli.Command(version: ...)` in `main.blood` in sync when releasing.
- Keep `stdout` strictly data-only (entries, tables, or JSON). Send headers, empty-state notices, next-step hints, and human errors to `stderr`.
- When `--json` or `--format json` is passed, emit errors as `{"error":{...}}` JSON on `stdout` rather than plain text on `stderr`.
- Never hang reading stdin when `std.sys.Stdio.is_tty(0)` is true.
- Write tests against Blood's in-memory `provide { ... }` layers rather than real disk files or Docker.
- Keep examples, fixtures, and defaults generic to WordPress (no environment- or plugin-specific hardcoding).
