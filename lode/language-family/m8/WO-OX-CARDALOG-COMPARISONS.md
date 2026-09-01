# WORK ORDER — CardaLog / complete the six integer comparisons

**Lane:** `cardalog`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-comparisons-r1`
**Branch:** `family/cardalog-comparisons-r1`
**ACL (write only):** `src/cardalog`, `test/cardalog`
**Test target:** `make test-cardalog`
**Planning base:** `f1153f91`; re-pin the reviewed lane tip before dispatch
**Dispatch state:** blocked on operator-spelling approval

## Required product freeze

Approve exactly `=`, `<>`, `<`, `>`, `<=`, and `>=` for integer comparison.
No `==`, `!=`, `/=`, `=<`, `=>`, or word aliases are accepted.

## Goal

Extend the existing located typed-Horn comparison goal from `<=`/`>=` to the
approved six operators across lexer, parser, typed checks, planner evidence,
reference execution, formatting, and evidence validation. This is a
host/reference Horn feature and does not imply generic retained aggregate
lowering.

## Acceptance (must all hold)

1. Start with token/span and pretty-round-trip red tests for the four missing
   operators. Pin all six exact spellings and reject every non-approved alias
   at its actual source span.
2. For every operator, cover equality/adjacent boundaries, both operand orders,
   true and false outcomes, huge positive `Z.t`, and negative `Z.t`. Runtime
   uses `Z.equal`/`Z.compare`, never machine `int` conversion.
3. Preserve exact located diagnostics for an unground variable, anonymous
   term, compound term, wrong type, and negated comparison. Planning evidence
   and explanations retain the exact source operator.
4. Forge every operator in evidence and require `CLOG-E2617`; no neighboring
   operator may validate borrowed evidence.
5. Preserve the existing 11-case `>=`/`<=` behavior and all other CardaLog
   routes. Do not add aliases or generic retained lowering.
6. Run the exact bounded gate below. Commit when green.

```sh
timeout 600 nix develop -c dune build test/cardalog/test_comparison_goal.exe
timeout 600 nix develop -c dune exec test/cardalog/test_comparison_goal.exe
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c make test-family-portfolio
git diff --check
```

## Non-goals

- Value ordering or equality aliases
- Generic aggregate/on-chain Datalog lowering
- Bounded-specialization stamping, L-C3D, LSP, or external sign-off
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the approved spelling set, red/green commands, exact operator/code/span
table, killed forged-evidence cases, commit hash, changed paths, and final
`git status --short` output.
