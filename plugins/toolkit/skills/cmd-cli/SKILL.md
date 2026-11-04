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

## Pane-to-pane peers

Other agents may run in sibling panes of the same Commander desktop app. Each pane has `COMMANDER_TERM_SESSION=term-N`.

- `cmd terminal list --json` finds every pane (state, agent, `self`).
- `cmd terminal read <term-N> --lines 80` reads the tail; it never clears the peer's `done`.
- `cmd terminal wait <term-N> --for idle|done|exit [--after <sentAt>]` blocks; exit 124 on timeout.
- `cmd terminal send <term-N> --text "..." --enter` types, presses Enter, and waits for new pane activity. It returns `sentAt`, `turnStarted`, and `peerGone` (the pane exited). The text echo counts as activity, so `turnStarted` is not proof the agent accepted the prompt: confirm with `read`.
- `cmd terminal create --cwd . --command "claude" --json` splits a new pane and prints its `term-N`.
- Address a peer by `term-N`, never by label: labels and `tab.pane` ordinals shift when a pane closes.
- Team layouts: `cmd terminal layout` shows the screen (every pane's tabs and panels: terminal, browser, file, note, whiteboard, file panel). `cmd terminal arrange --lead --workers 2|3|4|6|9 [--co-lead] --target <pane>` lays out a whole tab (lead, co-lead, workers W1..Wn), `cmd terminal arrange --grid 3x3 --target <pane>` a plain grid; extra panes move to a new tab with their shells. Recipe: `commander-panes` skill, or `cmd guide screen` (Layouts). `open --role lead` is the board's right panel, not this layout.
- Handoff: read → `wait --for idle` → `send --enter` → `wait --for idle`. If `turnStarted` is false, do not resend; read the peer first, then if needed `wait --after <sentAt> --timeout-ms 30000` (not the 300000 default). Use the mailbox for durable signals.
- Tracked pane work: the orchestrator owns the ticket and makes every status change, `needs_review` included. Hand off with `cmd terminal send <term-N> --when-idle --text "Task #<id>: run 'cmd context <id>' and do it. Reply in this pane. Add 'cmd task comment <id>' for results or blockers. Never change the task status."`. A peer may add `cmd task comment <id>`, never changes the status, and after a forward to another pane comments `"Forwarded to <other>: <what>"`. Full rule: `docs/agents/communication.md` in commander-v2.

## Photon Peer

Photon is Ricardo's Warp fork; its panes are `photon-N`. Inside a Photon pane, `photon peer list|whoami|read|send|wait|ask|key|mail` drives sibling Photon panes with no Commander app, using the same verbs and flags as `cmd terminal` and `cmd mailbox` (`photon peer ask <pane> --text "..." --until-marker DONE-1`, `photon peer mail send <pane> "Subj" body`). The `photon` command exists only inside Photon panes. From outside, `cmd terminal list|read|send|wait` also reach `photon-N`, but `cmd terminal create` and `label` refuse them with `photon_unsupported`; add Photon panes only with `photon peer split` from inside Photon. Full skill: `photon-peer`; specs: photon/specs/photon-peer/ and commander-v2 ADR 0117.

## Common command groups

| Area | Commands |
|------|----------|
| Identity/project | `cmd init`, `cmd whoami`, `cmd project list|show|switch|add|update|delete|protect|unprotect|import` |
| Tasks | `cmd task add|list|show|update|delete|import|claim|release|plan|research|comment|comments|rollup-initiatives` |
| Navigation | `cmd tree`, `cmd context <id>` |
| Brainstorms | `cmd bs create|list|show|update|versions|comment` |
| Mailbox | `cmd mailbox send|inbox|read` |
| Terminal peers | `cmd terminal list|read|send|wait|create|layout|arrange` |
| Dependencies/sessions | `cmd dep add|list|blockers`, `cmd session list|cleanup` |
| Reports/wiki | `cmd report list|show|open|archive|action`, `cmd wiki list|show|search|compile|topics|projects` |
| Maintenance | `cmd housekeep --doctor`, `cmd housekeep --reap-stale-claims`, `cmd housekeep --rescue-stranded` |
| Guides | `cmd guide overview`, `cmd guide agent`, `cmd guide plan`, `cmd guide implement`, `cmd guide brainstorm`, `cmd guide memory` |

## Detailed reference

Read `references/commander-cli-reference.md` when you need fuller syntax, status aliases, mailbox types, report/project/wiki commands, or caveats discovered from `cmd --help` inspection.
