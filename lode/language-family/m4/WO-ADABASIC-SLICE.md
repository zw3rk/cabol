# WO — AdaBasic ABAS-0 EVALUATE surface — SHORT

cwd/task/branch/base: launcher-validated `CABOL_FE_*` environment values
ACL: src/adabasic test/adabasic only

## Do now
1. Add multi-line surface EVALUATE (or SELECT CASE) for Status enum:
   WHEN Ok → ACCEPT path; WHEN OTHER → REJECT. Map to existing Basic_ir.Evaluate.
2. ≥1 OUnit test parse+compile+host fold accept and reject.
3. `make test-adabasic` green. Commit.

## Rules
No other packages. No Co-authored-by. Honest error if EVALUATE syntax incomplete.
