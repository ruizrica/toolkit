---
name: a2a-link
description: Agent-to-agent bridge between Claude Code and pi. Use when you need to hand work to pi, ask pi a question, check pi's queue/session state, or send durable async messages between agents. Two transports — cmd mailbox (async, durable) and non-interactive subprocess (sync, immediate).
---

# a2a-link — Claude ↔ pi Bridge

Talk to the pi agent (and other local agents) from Claude Code. Pick the
transport by need:

| Need | Transport | Script |
|------|-----------|--------|
| Immediate answer, blocking | subprocess (`pi -p`) | `scripts/pi-run.sh` |
| Durable handoff / status / question | cmd mailbox | `scripts/pi-send.sh` |
| What is pi doing / has done? | session inspection | `scripts/pi-status.sh` |

The reverse direction (pi → Claude) is provided by pi's `claude_advisor` tool
and `claude-link` extension, speaking the same mailbox bus.

## Sync — ask pi now

```bash
scripts/pi-run.sh "Summarize the failing tests in this repo"
# options: -m <model>  pass a model override; extra args go to pi verbatim
```

Spawns `pi -p "<prompt>"` non-interactively in the current directory and
prints pi's final output. Use for queries where you want pi's tooling
(its extensions, skills, local context) applied right now.

## Async — durable handoff via cmd mailbox

```bash
scripts/pi-send.sh <agent-name> "<subject>" "<body>" [--type handoff|status|question]
```

Wraps `cmd mailbox send`. The envelope convention for handoffs:

```
subject: Handoff: <short task title>
body:
  task: <what to do>
  context: <files / paths / constraints>
  expected: <artifact or completion signal>
  reply-to: <your agent name>
```

The receiving agent picks it up via its mailbox watcher (pi: `claude-link`
extension) or `cmd mailbox inbox --json`.

## Status — what is pi up to?

```bash
scripts/pi-status.sh          # recent pi sessions for this directory + queue state
scripts/pi-status.sh --all    # across all directories
```

## Rules

- Prefer **mailbox** for anything another agent should own: it survives both
  processes exiting and leaves an audit trail on the shared board.
- Prefer **pi-run** for read-only questions; avoid spawning pi to mutate a
  repo another active agent owns.
- Identify yourself in mailbox messages (`--from` is set automatically by
  `cmd` runtime flags).
- Never nest sync calls (pi calling claude calling pi); the bridge refuses
  depth > 1 via `A2A_LINK_DEPTH`.
