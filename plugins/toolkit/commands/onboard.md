---
description: "Onboard a project with the interconnected agent doc pack (AGENTS.md hub + CLAUDE.md + DESIGN.md + STATE.md), pre-populated from real project context, with doc-freshness hooks"
argument-hint: "[--full] [--hooks]"
---

# /onboard — Project Doc-Pack Onboarding

Scaffold and populate the agent doc system for this project. AGENTS.md is the
hub all agents read; CLAUDE.md is a thin pointer; DESIGN.md holds architecture
and the decision log; STATE.md is the live snapshot kept fresh by commit hooks.

## Flow

1. **Scaffold + scan.** Run the script that ships with this plugin:
   ```bash
   bash "${CLAUDE_PLUGIN_ROOT}/scripts/onboard.sh" $ARGUMENTS
   ```
   If `CLAUDE_PLUGIN_ROOT` is unset (running outside the plugin), use
   `~/Workshop/GitHub/agent-toolkit/plugins/toolkit/scripts/onboard.sh`.
   Pass through `--full` and/or `--hooks` if the user asked for them.
   This writes any missing docs from templates and emits
   `.context/onboard-scan.md` — a context manifest of the existing project
   (README, package manifests, existing agent docs, tree, recent commits).

2. **Absorb existing docs (brownfield).** If CLAUDE.md or AGENTS.md already
   existed, re-run with `--absorb` so originals are backed up as
   `*.pre-onboard.bak`, then merge their real content into the new structure.
   Never silently discard a rule or convention found in the originals —
   carry it into AGENTS.md, or list it for the user to decide.

3. **Fill every placeholder.** Read `.context/onboard-scan.md` and replace
   every `{{PLACEHOLDER}}` in AGENTS.md, DESIGN.md, STATE.md, CLAUDE.md with
   real, specific project content:
   - `{{PROJECT_OVERVIEW}}` — purpose, from README + your own code reading
   - `{{STACK}}` — languages, frameworks, key deps from manifests
   - `{{CONVENTIONS}}` — from existing agent docs, linter configs, observed style
   - `{{ARCHITECTURE}}` / `{{ARCHITECTURE_DIAGRAM}}` / `{{KEY_FLOWS}}` /
     `{{MODULE_MAP_ROWS}}` — from the tree and entry points; keep the mermaid
     diagram honest and small
   - `{{CURRENT_FOCUS}}` / `{{NEXT_STEP}}` / `{{ACTIVE_TASKS}}` / `{{BLOCKERS}}` —
     from recent commits and any task system in use; mark unknowns as `(unknown)`
   - `{{CLAUDE_NOTES}}` / `{{VERIFICATION}}` — build/test/lint commands that
     actually work in this repo (verify before writing)

4. **Verify.** `grep -rn '{{' AGENTS.md CLAUDE.md DESIGN.md STATE.md` must
   return nothing. Cross-links in the doc header nav must resolve.

5. **Report.** Summarize what was created, what was absorbed, what could not
   be inferred (and needs the user), and whether hooks were installed.
