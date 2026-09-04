#!/usr/bin/env bash
# onboard.sh — scaffold the interconnected agent doc pack into a project.
# Docs: AGENTS.md (hub) + CLAUDE.md (pointer) + DESIGN.md + STATE.md
#       [--full adds BACKLOG.md + FEATURES.md]
# Existing-project support: --scan emits .context/onboard-scan.md so the
# invoking agent can fill semantic {{PLACEHOLDERS}} with real project context.
# Never overwrites: existing target docs are preserved (absorbed docs get
# *.pre-onboard.bak backups only when --absorb is passed by the agent flow).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLKIT_PLUGIN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATES="$TOOLKIT_PLUGIN_ROOT/templates/onboard"
PROJECT_DIR="$(pwd)"

FULL=0; HOOKS=0; SCAN=1; ABSORB=0
for arg in "$@"; do
  case "$arg" in
    --full) FULL=1 ;;
    --hooks) HOOKS=1 ;;
    --no-scan) SCAN=0 ;;
    --absorb) ABSORB=1 ;;
    --help|-h)
      sed -n '2,9p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "unknown flag: $arg" >&2; exit 2 ;;
  esac
done

say()  { printf '%s\n' "$*"; }
warn() { printf 'onboard: %s\n' "$*" >&2; }

# ---------- deterministic facts ----------
PROJECT_NAME="$(basename "$PROJECT_DIR")"
TODAY="$(date +%Y-%m-%d)"
BRANCH="(not a git repo)"; LAST_STEP="(unknown)"
if git -C "$PROJECT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  BRANCH="$(git -C "$PROJECT_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '(no commits)')"
  LAST_STEP="$(git -C "$PROJECT_DIR" log -1 --format='%cs %s' 2>/dev/null || echo '(no commits)')"
fi

# ---------- scan manifest (existing-project context for the agent) ----------
if [ "$SCAN" -eq 1 ]; then
  mkdir -p "$PROJECT_DIR/.context"
  MANIFEST="$PROJECT_DIR/.context/onboard-scan.md"
  {
    echo "# Onboard Scan — $PROJECT_NAME ($TODAY)"
    echo
    echo "Context manifest for filling onboarding doc placeholders."
    echo
    echo "## Directory tree (depth 2)"
    echo '```'
    find "$PROJECT_DIR" -maxdepth 2 -not -path '*/node_modules*' -not -path '*/.git*' \
      -not -path '*/venv*' -not -path '*/.context*' | sed "s|^$PROJECT_DIR/||;s|^$PROJECT_DIR||" | grep -v '^$' | sort | head -120
    echo '```'
    for f in README.md README.rst readme.md package.json pyproject.toml Cargo.toml go.mod \
             CLAUDE.md AGENTS.md .cursorrules .github/copilot-instructions.md; do
      if [ -f "$PROJECT_DIR/$f" ]; then
        echo; echo "## Existing: $f"; echo '```'
        head -c 6000 "$PROJECT_DIR/$f"
        echo; echo '```'
      fi
    done
    if [ -d "$PROJECT_DIR/docs" ]; then
      echo; echo "## docs/ listing"; echo '```'
      find "$PROJECT_DIR/docs" -maxdepth 2 -name '*.md' | head -40
      echo '```'
    fi
    if git -C "$PROJECT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
      echo; echo "## Recent commits (last 20, with stats)"; echo '```'
      git -C "$PROJECT_DIR" log --stat --format='%cs %s' -20 2>/dev/null | head -120
      echo '```'
    fi
  } > "$MANIFEST"
  say "scan manifest: $MANIFEST"
fi

# ---------- absorb originals (agent-driven flow only) ----------
if [ "$ABSORB" -eq 1 ]; then
  for f in CLAUDE.md AGENTS.md; do
    if [ -f "$PROJECT_DIR/$f" ] && [ ! -f "$PROJECT_DIR/$f.pre-onboard.bak" ]; then
      cp "$PROJECT_DIR/$f" "$PROJECT_DIR/$f.pre-onboard.bak"
      say "backed up: $f -> $f.pre-onboard.bak"
    fi
  done
fi

# ---------- render templates ----------
render() { # render <template> <target>
  local tpl="$1" target="$2"
  if [ -f "$PROJECT_DIR/$target" ] && [ "$ABSORB" -eq 0 ]; then
    warn "exists, skipped: $target (use the /onboard agent flow to absorb/merge)"
    return 0
  fi
  sed -e "s|{{PROJECT_NAME}}|$PROJECT_NAME|g" \
      -e "s|{{TODAY}}|$TODAY|g" \
      -e "s|{{BRANCH}}|$BRANCH|g" \
      -e "s|{{LAST_STEP}}|$LAST_STEP|g" \
      "$TEMPLATES/$tpl" > "$PROJECT_DIR/$target"
  say "wrote: $target"
}

OPTIONAL_ROWS=""
if [ "$FULL" -eq 1 ]; then
  OPTIONAL_ROWS='| [BACKLOG.md](BACKLOG.md) | Deferred work | When deferring/promoting |\n| [FEATURES.md](FEATURES.md) | Shipped inventory | On ship |'
fi

render AGENTS.md.tmpl AGENTS.md
render CLAUDE.md.tmpl CLAUDE.md
render REVIEW.md.tmpl REVIEW.md
render DESIGN.md.tmpl DESIGN.md
render STATE.md.tmpl STATE.md
if [ "$FULL" -eq 1 ]; then
  render BACKLOG.md.tmpl BACKLOG.md
  render FEATURES.md.tmpl FEATURES.md
fi
# inject optional doc rows into AGENTS.md
if [ -f "$PROJECT_DIR/AGENTS.md" ]; then
  python3 - "$PROJECT_DIR/AGENTS.md" "$OPTIONAL_ROWS" <<'EOF'
import sys
p, rows = sys.argv[1], sys.argv[2]
s = open(p).read()
s = s.replace("{{OPTIONAL_DOC_ROWS}}", rows.replace("\\n", "\n") if rows else "")
open(p, "w").write(s)
EOF
fi

# ---------- hooks ----------
if [ "$HOOKS" -eq 1 ]; then
  bash "$SCRIPT_DIR/install-doc-sync-hooks.sh" "$PROJECT_DIR"
  # project .claude settings: Stop hook -> doc-sync check
  mkdir -p "$PROJECT_DIR/.claude"
  if [ ! -f "$PROJECT_DIR/.claude/settings.json" ]; then
    sed -e "s|{{DOC_SYNC}}|$SCRIPT_DIR/doc-sync.sh|g" \
      "$TEMPLATES/claude-settings.json.tmpl" > "$PROJECT_DIR/.claude/settings.json"
    say "wrote: .claude/settings.json (Stop hook -> doc-sync check)"
  else
    warn "exists, skipped: .claude/settings.json — add a Stop hook calling: $SCRIPT_DIR/doc-sync.sh check"
  fi
fi

say "onboard scaffold complete."
PENDING="$(grep -rl '{{[A-Z_]*}}' "$PROJECT_DIR"/AGENTS.md "$PROJECT_DIR"/DESIGN.md "$PROJECT_DIR"/STATE.md "$PROJECT_DIR"/CLAUDE.md 2>/dev/null || true)"
if [ -n "$PENDING" ]; then
  say "placeholders pending agent fill in:"
  printf '  %s\n' $PENDING
  say "next: agent reads .context/onboard-scan.md and fills every {{PLACEHOLDER}} with real project context."
fi
