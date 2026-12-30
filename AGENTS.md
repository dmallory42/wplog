# AGENTS.md

`wplog` is a Blood package with no external dependencies. Run `blood guide`, `blood guide std`, or `blood map --sig 'std.*'` for syntax and stdlib signatures.

## Commands

```sh
blood check
blood test
blood lint --dead
blood build -o wplog
sh scripts/package-release.sh dist
sh scripts/test-dist-e2e.sh
```

## Invariants

- Keep `skills/wplog/SKILL.md` and `skill_markdown()` in `config.blood` identical.
- Keep `version` in `package.blood` and `@cli.Command(version: ...)` in `main.blood` in sync.
- Keep `stdout` data-only; send headers, empty states, next-step hints, and human errors to `stderr`.
- With `--json` or `--format json`, write errors to `stdout` as `{"error":{...}}` instead of plain text on `stderr`.
- Never block reading stdin when `std.sys.Stdio.is_tty(0)` is true.
- Test against Blood's in-memory `provide { ... }` layers (`MemFs`, `Stdio.Capture`, `Clock.Fixed`, `Env.Test`, `Process.Test`) rather than real disk or Docker.
- Keep examples, fixtures, and defaults generic to WordPress.
