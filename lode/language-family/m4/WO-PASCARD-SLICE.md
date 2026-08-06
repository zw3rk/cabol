# WO — PasCard slice C (PASC-3 live SC surface) — SHORT

cwd: /Users/angerman/Projects/zw3rk/cabol-pascard
ACL write: src/pascard test/pascard examples/pascard only
Branch: family/pascard-dev

## Do now (one slice)

1. Add `examples/pascard/c01_deadline_alias.pascard` using SC inject names:
   `require-between 500 deadline 2000 and require-eq redeemer_tag 0` then accept.
2. Add OUnit test: parse file, `with_sc_fixture` accept fixture → host accept +
   BE-009 unit success; reject fixture (`c01_reject_deadline` or redeemer) fails.
3. `make test-pascard` must stay green. Commit with clear message.

## Rules
No TSelect. No Co-authored-by. No other FE packages. No goal-complete claim.
If blocked, leave a short HANDOFF.md under examples/pascard/ and exit.
