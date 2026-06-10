#!/usr/bin/env bash
# pi-status.sh — inspect pi's recent session activity and queue state.
set -euo pipefail

ALL=0
[ "${1:-}" = "--all" ] && ALL=1

PI_HOME="$HOME/.pi/agent"
SESSIONS="$PI_HOME/sessions"
QUEUES="$PI_HOME/queues"

echo "== pi sessions =="
if [ -d "$SESSIONS" ]; then
  if [ "$ALL" -eq 1 ]; then
    find "$SESSIONS" -name '*.jsonl' -mtime -7 2>/dev/null \
      | xargs -I{} stat -f '%Sm  %N' -t '%Y-%m-%d %H:%M' {} 2>/dev/null | sort -r | head -15
  else
    # session dirs encode the project path as -Users-...-dir-- (exact-dir match)
    KEY="$(pwd | tr '/' '-')--"
    find "$SESSIONS" -path "*${KEY}/*" -name '*.jsonl' 2>/dev/null \
      | xargs -I{} stat -f '%Sm  %N' -t '%Y-%m-%d %H:%M' {} 2>/dev/null | sort -r | head -10
  fi
else
  echo "(no pi sessions dir)"
fi

echo
echo "== pi queues =="
if [ -d "$QUEUES" ] && [ -n "$(ls -A "$QUEUES" 2>/dev/null)" ]; then
  ls -la "$QUEUES" | tail -n +2
else
  echo "(empty)"
fi

echo
echo "== mailbox (requires cmd) =="
if command -v cmd >/dev/null 2>&1; then
  # note: --json is currently a no-op in cmd mailbox; parse the listing
  cmd mailbox inbox 2>/dev/null | grep -E '\[msg-[0-9]+\]' | head -10 || echo "(empty or cmd mailbox unavailable)"
else
  echo "(cmd CLI not on PATH)"
fi
