# Commander `cmd` CLI Reference

This reference was compiled from local inspection of the `cmd` binary on `PATH` (`~/.local/bin/cmd`, reporting `cmd 1.0.0`) using `cmd --help`, plus `cmd guide overview` for the fuller Commander v2 command map.

## Top-level help summary

`cmd --help` identifies the tool as Commander v2 CLI.

```text
Usage: cmd <command> [args]
```

Top-level command groups shown by help:

| Group | Purpose |
|-------|---------|
| `init [name]` | Initialize/register the current directory as a Commander project. |
| `task add|list|show|update|delete|import|claim|release|plan|rollup-initiatives` | Manage tasks and board cards. `cmd --help` abbreviates this list; the full set in the `cmd task` usage line also includes `research`, `comment`, and `comments`. |
| `tree` | Show a hierarchical task view. |
| `context <id>` | Show a full task context bundle. |
| `bs create|list|show|...` | Manage brainstorm documents. |
| `mailbox send|inbox|read` | Send and read cross-agent mailbox messages. |
| `dep add|list|blockers` | Manage task dependencies and blockers. |
| `session list|cleanup` | Inspect and clean Commander sessions. |
| `terminal run|info` | Run one-shot shell commands through the host PTY adapter. |
| `project list|show|switch|add|update|delete|protect|unprotect|import` | Manage Commander projects. |
| `migrate central` | Migrate per-project bd databases into `~/.commander`. |
| `wiki list|show|search|compile|topics|projects` | Per-project wiki, sourced from raw condenses. |
| `report list|show|open|archive|action` | Manage archived report viewer documents. |
| `housekeep --doctor | ...` | Run lifecycle maintenance. |
| `admin clear-all [tasks] --dry-run|--yes` | Destructive task-store cleanup. Use only on explicit request. |
| `guide [agent|plan|implement|...]` | Show skill primers for agents. |
| `whoami` | Show agent identity and project info. |

`cmd --help` recommends `cmd guide overview` for the full reference.

## Task lifecycle commands

Common task commands from `cmd guide overview`:

```sh
cmd task add --title ... --description ... --primary-file ... --body-file ... --lifecycle-owner self
cmd task list [--status <status>] [--type <type>] [--parent <id>] [--all] [--limit <n>]
cmd task show <id>
cmd task update <id> [patch flags]
cmd task update <id> <id> ... [same patch flags]
cmd task update --filter-status <status> --status done --yes
cmd task delete <id> [--yes]
cmd task delete <id> <id> ... --yes
cmd task delete --status done --yes
cmd task delete --all --dry-run
cmd task import --from tasks.json
cmd task claim <id>
cmd task release <id>
cmd task comment <id> "..." --type progress|error
cmd task comments <id>
```

Structured board cards require more than a short title:

- `--title`
- CodeRabbit-style `--description`
- `--primary-file`
- `--body` or `--body-file` containing `## Steps`, `## Tests`, and `## References`
- `--lifecycle-owner self`
- root tasks should also include `--mission-brief "1-3 sentence what & why"`

If `cmd task update` is asked to set a task to the status it already has, the guide says it may return a no-op payload with the current state; use `--force` only when an explicit forced write is needed.

Status aliases noted by the guide:

| Alias | Commander status |
|-------|------------------|
| `todo` | `pending` |
| `in-progress` | `working` |
| `done` | `completed` |

## Navigation

```sh
cmd tree
cmd context <task-id>
```

`cmd context <task-id>` is the preferred pre-work read because it bundles the task, parent, children, comments, and blockers.

## Mailbox

Mailbox messages are cross-agent signals. They are not substitutes for real lifecycle-owned tasks.

```sh
cmd mailbox send <to> <subject> <body> [--type <kind> --priority <tier> --task <id> --reply-to <msg-id>]
cmd mailbox inbox
cmd mailbox read <message-id>
```

Message type values shown in the guide:

```text
status, result, error, discovery, worker_done, merge_ready, help_request,
blocker, question, context_share
```

Priority values:

```text
urgent, high, normal, low
```

Use this distinction:

- `cmd task add` → structured deliverable with executable scope and lifecycle owner.
- `cmd task comment <id>` → update on already-claimed work; stays with the owning task.
- `cmd mailbox send` → cross-agent signal not bound to a single task lifecycle.

## Reports

```sh
cmd report list [--kind plan] [--project <id>]
cmd report show <id>
cmd report open <id|path> [--kind plan] [--mode approve]
cmd report archive <path|-> --title "..." --kind plan
cmd report action <id> approved|declined|saved
```

Reports manage archived plan/spec/completion documents and can open the viewer modal in the desktop app.

## Projects

```sh
cmd project list
cmd project show <ref>
cmd project switch <ref>
cmd project add <dir> [--name <name>] [--protected]
cmd project update <ref> --name <name> --protected true|false
cmd project protect <ref> [...]
cmd project unprotect <ref> [...]
cmd project delete <ref> --yes [--force]
cmd project delete --all --yes [--force]
cmd project import --from projects.json
cmd project import --stdin
```

Project deletion is cascading and destructive. Protected projects are skipped unless `--force` is used. Use only when the user explicitly requests it and prefer a safe preview if available.

## Brainstorms, wiki, dependencies, sessions

```sh
cmd bs create "title" [--file <path> | --content <text>]
cmd bs list
cmd bs show <id>
cmd bs update <id> [--file <path> | --content <text>]
cmd bs versions <id>
cmd bs comment <id> "text"

cmd wiki list
cmd wiki show <topic-or-id>
cmd wiki search <query>
cmd wiki compile
cmd wiki topics
cmd wiki projects

cmd dep add <task-id> ...
cmd dep list <task-id>
cmd dep blockers <task-id>

cmd session list
cmd session cleanup
```

## Maintenance

```sh
cmd housekeep --doctor [--no-color] [--no-banner|--json|-j]
cmd housekeep --reap-stale-claims [--dry-run] [--json]
cmd housekeep --rescue-stranded --dry-run|--yes [--json]
```

Use `cmd housekeep --doctor --no-color --no-banner` for read-only lifecycle hygiene. For scripts, `--json` can provide structured output and also suppress the startup logo where supported.

## Global flags and output caveats

Global/help-noted flags:

```text
--json, -j     Machine-readable JSON output
--no-color     Disable ANSI colors
--no-banner    Supported by housekeep to skip the gradient startup logo
```

The CLI may print a gradient startup logo before human-readable output. Prefer `--json`, `--no-color`, and `--no-banner` where supported when command output will be parsed by scripts or terminal UIs.

## Help caveat discovered during inspection

No command group supports a `--help` flag. Passing `cmd <group> --help` (e.g. `cmd task --help`, `cmd mailbox --help`, `cmd housekeep --help`) is parsed as an unknown top-level command: it prints `error: Unknown command: <group> --help` followed by the top-level command list.

Invoking a group with no subcommand instead prints that group's own usage line. For example, `cmd task` prints:

```text
error: Unknown task subcommand: (none)
Usage: cmd task add|list|show|update|delete|import|claim|release|plan|research|comment|comments|rollup-initiatives ...
```

Use `cmd guide overview` and the focused `cmd guide <topic>` primers (`agent`, `plan`, `implement`, `brainstorm`, `memory`, `overview`) for detailed guidance instead of assuming any subcommand supports `--help`.
