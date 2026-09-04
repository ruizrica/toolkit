# Review policy: agent-toolkit

## Passes
- Bugs: logic errors, broken edge cases, regressions.
- Security: injection, auth gaps, PII in logs.
- Compliance: the change matches the spec, the plan and the design principles.

## What Important means
A finding that breaks behavior, leaks data or breaches policy. Style and naming are nits.

## Cap the nits
5

## Do not report
- Generated files.
- Rules that CI already enforces: lint, typecheck, formatting.
