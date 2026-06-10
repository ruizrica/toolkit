#!/usr/bin/env bash
# pi-run.sh — synchronous Claude -> pi bridge: run pi non-interactively and
# print its final output. Refuses nested bridge calls (depth > 1).
set -euo pipefail

if [ "${A2A_LINK_DEPTH:-0}" -ge 1 ]; then
  echo "a2a-link: refusing nested sync bridge call (A2A_LINK_DEPTH=${A2A_LINK_DEPTH})" >&2
  exit 3
fi

MODEL=""
ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    -m|--model) MODEL="$2"; shift 2 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done

if [ "${#ARGS[@]}" -eq 0 ]; then
  echo "usage: pi-run.sh [-m model] \"<prompt>\" [extra pi args...]" >&2
  exit 2
fi

command -v pi >/dev/null 2>&1 || { echo "a2a-link: pi CLI not on PATH" >&2; exit 127; }

export A2A_LINK_DEPTH=$(( ${A2A_LINK_DEPTH:-0} + 1 ))
if [ -n "$MODEL" ]; then
  exec pi -p --model "$MODEL" "${ARGS[@]}"
else
  exec pi -p "${ARGS[@]}"
fi
