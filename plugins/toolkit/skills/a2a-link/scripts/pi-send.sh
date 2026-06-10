#!/usr/bin/env bash
# pi-send.sh — async Claude -> agent bridge: durable message via cmd mailbox.
set -euo pipefail

if [ $# -lt 3 ]; then
  echo "usage: pi-send.sh <agent-name> \"<subject>\" \"<body>\" [--type handoff|status|question|result]" >&2
  exit 2
fi

TO="$1"; SUBJECT="$2"; BODY="$3"; shift 3
TYPE="status"
while [ $# -gt 0 ]; do
  case "$1" in
    --type) TYPE="$2"; shift 2 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
done

command -v cmd >/dev/null 2>&1 || { echo "a2a-link: cmd CLI not on PATH — async transport unavailable" >&2; exit 127; }

cmd mailbox send "$TO" "$SUBJECT" "$BODY" --type "$TYPE" \
  --runtime "${A2A_RUNTIME:-claude-code}" --model "${A2A_MODEL:-claude}"
echo "a2a-link: sent '$SUBJECT' -> $TO (type=$TYPE)"
