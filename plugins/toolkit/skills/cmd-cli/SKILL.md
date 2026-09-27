---
name: cmd-cli
description: Use this skill when the user asks to use, inspect, automate, document, or coordinate work with the local Commander `cmd` CLI, including Commander task boards, mailbox, reports, projects, wiki, sessions, dependencies, housekeeping, or agent lifecycle workflows.
metadata:
  short-description: Work safely with Commander cmd CLI
---

# Commander `cmd` CLI

Use this skill for the local Commander v2 CLI at `cmd`. It is most useful when work touches Commander task lifecycle, cross-agent mailbox messages, reports, projects, wiki, or maintenance commands.

## Quick workflow

1. Refresh the current command surface when needed:
   - `cmd --help` for top-level commands.
   - `cmd guide overview` for the full reference.
   - `cmd guide agent`, `cmd guide plan`, `cmd guide implement`, `cmd guide brainstorm`, or `cmd guide memory` for focused primers.
2. Establish context before changing Commander state:
   - `cmd whoami`
   - `cmd task list [--status <status>] [--all] [--limit <n>]`
   - `cmd context <task-id>` for a full task bundle.
3. For task work, keep a single focused lifecycle slice:
   - Claim: `cmd task claim <task-id>`.
   - Add progress: `cmd task comment <task-id> "..." --type progress`.
   - Finish: `cmd task update <task-id> --status needs_review` (a reviewer promotes it to `completed`; `--skip-review` bypasses the gate on purpose) or `--status failed`.
   - Verify: `cmd task show <task-id>`.
4. For new board cards, use structured task fields:
   - `cmd task add --title ... --description ... --primary-file ... --body-file ... --lifecycle-owner self`
   - Root tasks also need `--mission-brief "1-3 sentence what & why"`.
   - Task bodies should include `## Steps`, `## Tests`, and `## References`.
5. Use mailbox for cross-agent signals, not deliverable tracking:
   - `cmd mailbox send <to> <subject> <body> [--type <kind> --priority <tier> --task <id>]`
   - Prefer tasks for owned, executable deliverables; prefer comments for updates on an already-claimed task.
6. For automation, prefer machine-readable or quiet output where supported:
   - `--json` / `-j`
   - `--no-color`
   - `--no-banner` for commands that support it, especially `cmd housekeep`.
7. Use safe previews for bulk/destructive operations:
   - Run dry-runs before bulk deletes, rescue/reap operations, or admin cleanup.
   - Do not use destructive `admin`, task delete, or project delete commands unless the user explicitly requested that action.

## Common command groups

| Area | Commands |
|------|----------|
| Identity/project | `cmd init`, `cmd whoami`, `cmd project list|show|switch|add|update|delete|protect|unprotect|import` |
| Tasks | `cmd task add|list|show|update|delete|import|claim|release|plan|research|comment|comments|rollup-initiatives` |
| Navigation | `cmd tree`, `cmd context <id>` |
| Brainstorms | `cmd bs create|list|show|update|versions|comment` |
| Mailbox | `cmd mailbox send|inbox|read` |
| Dependencies/sessions | `cmd dep add|list|blockers`, `cmd session list|cleanup` |
| Reports/wiki | `cmd report list|show|open|archive|action`, `cmd wiki list|show|search|compile|topics|projects` |
| Maintenance | `cmd housekeep --doctor`, `cmd housekeep --reap-stale-claims`, `cmd housekeep --rescue-stranded` |
| Guides | `cmd guide overview`, `cmd guide agent`, `cmd guide plan`, `cmd guide implement`, `cmd guide brainstorm`, `cmd guide memory` |

## Detailed reference

Read `references/commander-cli-reference.md` when you need fuller syntax, status aliases, mailbox types, report/project/wiki commands, or caveats discovered from `cmd --help` inspection.
