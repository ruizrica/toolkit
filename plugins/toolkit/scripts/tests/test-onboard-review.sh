#!/usr/bin/env bash
# ABOUTME: Tests that onboard.sh renders REVIEW.md from the template, skips an existing one, and links it from AGENTS.md and CLAUDE.md.
# ABOUTME: Run: bash plugins/toolkit/scripts/tests/test-onboard-review.sh
set -uo pipefail

H="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s: %s\n' "$1" "$2"; fail=1; }
has() { grep -qF -e "$2" "$1"; }
T="$(mktemp -d "${TMPDIR:-/tmp}/onboard-review-test.XXXXXX")"; trap 'rm -rf "$T"' EXIT

P="$T/proj"; mkdir -p "$P"; git -C "$P" init -q -b main
git -C "$P" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init

# T1 first run writes REVIEW.md that passes the validator
(cd "$P" && bash "$H/onboard.sh" --no-scan >"$T/run1.out" 2>&1); rc=$?
[ "$rc" -eq 0 ] && ok T1-exit || bad T1-exit "rc=$rc $(tail -3 "$T/run1.out")"
[ -f "$P/REVIEW.md" ] && ok T1-file || { bad T1-file "no REVIEW.md"; : > "$P/REVIEW.md"; }
has "$P/REVIEW.md" "# Review policy: proj" && ok T1-title || bad T1-title "project name not filled"
bash "$H/review-policy.sh" check "$P/REVIEW.md" 2>"$T/chk"; rc=$?
[ "$rc" -eq 0 ] && ok T1-valid || bad T1-valid "$(cat "$T/chk")"
has "$P/REVIEW.md" "5" && ok T1-cap-default || bad T1-cap-default "nit cap 5 missing"

# T2 second run skips an existing REVIEW.md and leaves it unchanged
printf '\n- keep me\n' >> "$P/REVIEW.md"; before="$(cat "$P/REVIEW.md")"
(cd "$P" && bash "$H/onboard.sh" --no-scan >"$T/run2.out" 2>&1)
grep -q 'exists, skipped: REVIEW.md' "$T/run2.out" && ok T2-skipped || bad T2-skipped "$(grep -i review "$T/run2.out" | head -2)"
[ "$before" = "$(cat "$P/REVIEW.md")" ] && ok T2-unchanged || bad T2-unchanged "file changed"

# T3 AGENTS.md links REVIEW.md in the header and the doc map
has "$P/AGENTS.md" "[REVIEW](REVIEW.md)" && ok T3-agents-header || bad T3-agents-header "no header link"
has "$P/AGENTS.md" "| [REVIEW.md](REVIEW.md) |" && ok T3-agents-row || bad T3-agents-row "no doc map row"

# T4 CLAUDE.md carries the review policy line
has "$P/CLAUDE.md" "Review policy: REVIEW.md" && ok T4-claude-line || bad T4-claude-line "no policy line"

[ "$fail" -eq 0 ] && printf 'all ok\n' || printf 'some tests failed\n'
exit "$fail"
