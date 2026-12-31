# AGENTS.md

## Project
- Small Odin CLI (`package tatr`, single source file: `main.odin`) implementing a task tracker compatible with [tsoding/tatr](https://github.com/tsoding/tatr).
- **Format compatibility is required**: on-disk task DB must match tatr's layout/format. Do not "simplify" the format away from tatr.
- **No cli compatibility required**: I do not want to deal with cli parity and I worry about copyright law since this is a BSD0 project and tsoding/tatr is GPLv2.
- No README, tests, lint, or CI config in repo. `tasks/` is this project's real task DB: do not delete tasks unless you explicitly created them for debugging; prefer `tatr new` / task edits / status toggles.

## Commands (Odin, Windows)
- Run: `odin run . -- <subcommand> [args]`
- Build: `odin build . -out:tatrOdin.exe` (produces `tatrOdin.exe`; build artifacts matching `tatrOdin*` are gitignored)
- Examples: `odin run . -- init` | `odin run . -- new "My task"` | `odin run . -- new "My task" my-suffix`
- Subcommands: `init`, `new <title> [suffix]` (implemented); `toggle <id>`, `ls` are advertised in usage but TODO/unimplemented.
- Commands operate on `./tasks` in the current working directory (`init` errors if `./tasks` exists; others require it via `tasksCheck`).

## Task format (keep compatible with tatr)
- Task dir name (HUID): `YYYYMMDD-HHMMSS` or `YYYYMMDD-HHMMSS-<suffix>` (UTC). `new` takes optional suffix arg (`os.args[3]`) and validates the generated HUID with `^[0-9]{8}-[0-9]{6}(-[a-zA-Z0-9-]*)?$`.
- `TASK.md` template is `TASKmdFmtString` in `main.odin`: `# <title>` + blank line + `- STATUS: OPEN` + `- PRIORITY: 100` + `- TAGS:`.
- `tasks/README.md` is written by `init` from `dbReadme` in `main.odin`; keep it consistent with tatr's DB format.

## Code notes / gotchas
- `generateHuid` uses `time.now()` (UTC) and `time.clock_from_time` (returns `hour, minute, second`); verify carefully before changing time formatting.
- `main.odin~` / `*.md~` are editor backups, not source.
- `STYLE.md` defines project style conventions (Odin-focused; PEP 8 is the fallback when not specified there).
- `listTree` exists but is unused/dead code.
- When adding features (e.g. `toggle`/`ls`), follow tatr semantics (STATUS OPEN/CLOSED, PRIORITY numeric, tags/properties style) rather than inventing a new schema.
