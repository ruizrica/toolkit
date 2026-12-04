#!/usr/bin/env bash
# ABOUTME: Validates a repo's REVIEW.md: the four policy headings in order, size limits, an integer nit cap.
# ABOUTME: Usage: review-policy.sh check <path>. Exit 0 when valid. Exit 1 with one stderr line naming the first failure. Needs awk and wc only.
set -euo pipefail

die()   { printf 'review-policy: %s\n' "$*" >&2; exit 1; }
usage() { printf 'usage: review-policy.sh check <path>\n' >&2; exit 1; }

[ $# -eq 2 ] && [ "$1" = check ] || usage
f="$2"
[ -f "$f" ] || die "$f not found"

# awk's NR counts a final line that has no newline. wc -l would miss it.
lines="$(awk 'END { print NR }' "$f")"; [ "$lines" -le 60 ] || die "$lines lines, limit 60"
bytes="$(wc -c < "$f")"; bytes=$((bytes));  [ "$bytes" -le 8192 ] || die "$bytes bytes, limit 8192"

# The four headings must exist, each after the previous one.
prev=0
for h in "## Passes" "## What Important means" "## Cap the nits" "## Do not report"; do
  n="$(awk -v h="$h" '$0 == h { print NR; exit }' "$f")"
  [ -n "$n" ] || die "missing heading '$h'"
  [ "$n" -gt "$prev" ] || die "headings out of order: '$h' must come after the previous heading"
  prev="$n"
done

# First non-empty line after the cap heading is the cap.
cap="$(awk '/^## Cap the nits$/ { f=1; next } f && NF { print; exit }' "$f")"
[[ "$cap" =~ ^[0-9]+$ ]] || die "nit cap is not an integer: '$cap'"
