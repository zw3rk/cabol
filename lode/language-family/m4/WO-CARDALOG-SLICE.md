# WO — CardaLog CLOG-2 recovery-vault strengthen — SHORT

cwd: /Users/angerman/Projects/zw3rk/cabol-cardalog
ACL: src/cardalog test/cardalog only

## Do now
1. Ensure recovery-vault (or policy) fixture compiles to UPLC with green test.
2. Add one negative case (goal fails → reject UPLC) if missing.
3. `make test-cardalog` green. Commit.

## Rules
No unbounded Prolog in UPLC. No Co-authored-by. No other FEs.
