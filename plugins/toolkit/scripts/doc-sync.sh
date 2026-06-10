#!/usr/bin/env bash
# doc-sync.sh — shared doc-freshness engine for the onboarding doc pack.
#   doc-sync.sh update   (post-commit) refresh STATE.md auto block + journal line
#   doc-sync.sh check    (pre-commit / session end) warn if docs are going stale
# Loop guards: skips when the commit message contains [skip-docs] or when the
# commit touched only documentation files.
set -euo pipefail

MODE="${1:-check}"
PROJECT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
STATE="$PROJECT_DIR/STATE.md"
DESIGN="$PROJECT_DIR/DESIGN.md"
STALE_AFTER="${DOC_SYNC_STALE_AFTER:-5}"   # commits of src churn before warning
DOC_PATTERN='^(AGENTS\.md|CLAUDE\.md|DESIGN\.md|STATE\.md|BACKLOG\.md|FEATURES\.md|README\.md|docs/|journal/)'

in_git() { git -C "$PROJECT_DIR" rev-parse --git-dir >/dev/null 2>&1; }

case "$MODE" in
  update)
    in_git || exit 0
    [ -f "$STATE" ] || exit 0
    MSG="$(git -C "$PROJECT_DIR" log -1 --format='%s')"
    case "$MSG" in *"[skip-docs]"*) exit 0 ;; esac
    CHANGED="$(git -C "$PROJECT_DIR" show --name-only --format= HEAD | grep -v '^$' || true)"
    # docs-only commit -> no update (prevents loops and noise)
    NON_DOC="$(printf '%s\n' "$CHANGED" | grep -Ev "$DOC_PATTERN" || true)"
    [ -n "$NON_DOC" ] || exit 0
    BRANCH="$(git -C "$PROJECT_DIR" rev-parse --abbrev-ref HEAD)"
    SHA="$(git -C "$PROJECT_DIR" rev-parse --short HEAD)"
    DATE="$(date '+%Y-%m-%d %H:%M')"
    AREAS="$(printf '%s\n' "$NON_DOC" | awk -F/ '{print ($2=="" ? $1 : $1"/")}' | sort -u | paste -sd ', ' -)"
    BLOCK="<!-- doc-sync:begin -->\n_Last commit: \`$SHA\` $MSG — $DATE on \`$BRANCH\`. Areas: ${AREAS}_\n<!-- doc-sync:end -->"
    python3 - "$STATE" "$BLOCK" <<'EOF'
import re, sys
p, block = sys.argv[1], sys.argv[2].replace("\\n", "\n")
s = open(p).read()
new = re.sub(r"<!-- doc-sync:begin -->.*?<!-- doc-sync:end -->", block, s, flags=re.S)
if new == s and "doc-sync:begin" not in s:
    new = s.rstrip() + "\n\n" + block + "\n"
open(p, "w").write(new)
EOF
    # journal line (append-only history)
    mkdir -p "$PROJECT_DIR/journal"
    echo "- $DATE \`$SHA\` $MSG (areas: $AREAS)" >> "$PROJECT_DIR/journal/$(date +%Y-%m).md"
    exit 0
    ;;
  check)
    in_git || exit 0
    [ -f "$STATE" ] || exit 0
    WARNED=0
    for doc in "$STATE" "$DESIGN"; do
      [ -f "$doc" ] || continue
      rel="$(basename "$doc")"
      last_doc_commit="$(git -C "$PROJECT_DIR" log -1 --format=%H -- "$rel" 2>/dev/null || true)"
      [ -n "$last_doc_commit" ] || continue
      churn="$(git -C "$PROJECT_DIR" rev-list --count "$last_doc_commit"..HEAD 2>/dev/null || echo 0)"
      if [ "$churn" -gt "$STALE_AFTER" ]; then
        echo "doc-sync: $rel last updated $churn commits ago (threshold $STALE_AFTER) — consider refreshing it." >&2
        WARNED=1
      fi
    done
    [ "$WARNED" -eq 1 ] && echo "doc-sync: see AGENTS.md doc map for update discipline." >&2
    exit 0   # check never blocks
    ;;
  *)
    echo "usage: doc-sync.sh {update|check}" >&2; exit 2 ;;
esac
