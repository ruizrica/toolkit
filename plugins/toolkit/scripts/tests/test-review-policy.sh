#!/usr/bin/env bash
# ABOUTME: Tests for review-policy.sh, the REVIEW.md validator. Plain bash, no bats, no network.
# ABOUTME: Run: bash plugins/toolkit/scripts/tests/test-review-policy.sh
set -uo pipefail

H="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RP="$H/review-policy.sh"
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s: %s\n' "$1" "$2"; fail=1; }
T="$(mktemp -d "${TMPDIR:-/tmp}/review-policy-test.XXXXXX")"; trap 'rm -rf "$T"' EXIT

valid() { cat <<'DOC'
# Review policy: demo

## Passes
- Bugs.

## What Important means
Breaks behavior.

## Cap the nits
5

## Do not report
- src/gen/**
DOC
}
run() { bash "$RP" check "$1" 2>"$T/err"; rc=$?; err="$(cat "$T/err")"; }
# expect_fail <name> <needle>: the last run exited 1 and stderr names the failure
expect_fail() { if [ "$rc" -eq 1 ]; then case "$err" in *"$2"*) ok "$1" ;; *) bad "$1" "wrong message: $err" ;; esac; else bad "$1" "rc=$rc $err"; fi; }

# T1 a valid file passes
valid > "$T/ok.md"; run "$T/ok.md"
[ "$rc" -eq 0 ] && ok T1-valid || bad T1-valid "rc=$rc $err"

# T2 each missing heading fails and is named
for h in "## Passes" "## What Important means" "## Cap the nits" "## Do not report"; do
  valid | grep -v -F -x -e "$h" > "$T/miss.md"; run "$T/miss.md"
  name="T2-missing-${h#\#\# }"; name="${name// /-}"
  expect_fail "$name" "missing heading '$h'"
done

# T3 headings out of order fail
printf '# x\n\n## What Important means\nx\n\n## Passes\n- y\n\n## Cap the nits\n5\n\n## Do not report\n- z\n' > "$T/order.md"; run "$T/order.md"
expect_fail T3-order "out of order"

# T4 more than 60 lines fails
{ valid; yes '- more' | head -n 50; } > "$T/long.md"; run "$T/long.md"
expect_fail T4-too-long "limit 60"

# T4b a 61st line without a trailing newline still counts as a line
n="$(valid | awk 'END { print NR }')"
{ valid; yes '- more' | head -n $((60 - n)); printf -- '- last'; } > "$T/unterminated.md"; run "$T/unterminated.md"
expect_fail T4b-unterminated "limit 60"

# T5 a non-integer nit cap fails
valid | sed 's/^5$/five/' > "$T/cap.md"; run "$T/cap.md"
expect_fail T5-cap "nit cap is not an integer"

# T6 more than 8192 bytes fails even under 60 lines
long="$(printf 'x%.0s' $(seq 1 8200))"
valid | sed "s/^- Bugs\.$/- $long/" > "$T/big.md"; run "$T/big.md"
[ "$(wc -l < "$T/big.md" | tr -d ' ')" -le 60 ] || bad T6-setup "too many lines"
expect_fail T6-too-big "limit 8192"

# T7 a missing file fails
run "$T/nope.md"
expect_fail T7-missing-file "not found"

# T8 usage on bad arguments
bash "$RP" >/dev/null 2>&1; [ $? -eq 1 ] && ok T8-usage || bad T8-usage "no-arg call did not exit 1"
bash "$RP" frob "$T/ok.md" >/dev/null 2>&1; [ $? -eq 1 ] && ok T8b-usage || bad T8b-usage "bad subcommand did not exit 1"

# T9 the validator needs only awk and wc (its stated dependencies)
deps="$(grep -v '^#' "$RP" | grep -w -o -E 'tr|head|cut|sed|grep' | sort -u | tr '\n' ' ')"
[ -z "$deps" ] && ok T9-deps || bad T9-deps "uses: $deps"

[ "$fail" -eq 0 ] && printf 'all ok\n' || printf 'some tests failed\n'
exit "$fail"
