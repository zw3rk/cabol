# M2 Slice 1 — KERN-001 nominal host types

## Goal
Add nominal host types to `cabol.kernel` so PolicyId/TokenName/PubKeyHash/etc. are not bare string aliases that can be mixed by accident.

## Read (max 6)
- lode/language-family/m2/INVENTORY.md
- src/kernel/*
- src/common/ast.mli or ast.ml — search blockchain_usage / PubKeyHash / PolicyId patterns (rg only in worktree)
- PROGRAMME-PLAN M2a KERN-001 one-liner

## Deliver
1. `src/kernel/types.ml` + `types.mli` with abstract or private nominal types, e.g.:
   - policy_id, token_name, pub_key_hash, script_hash, lovelace (int64 or Z.t if project uses zarith)
   - of_string / to_string or of_bytes / to_bytes as appropriate
   - equal / compare
2. Re-export from kernel.mli
3. Unit tests `test/kernel/test_kernel.ml` — at least: two different nominal types cannot be passed where the other is expected (typecheck via separate constructors) + roundtrip of_string/to_string for one type
4. `make build` green; `dune build @test/kernel/runtest` or add make test-kernel
5. Update PROGRESS.md

## Rails
- Worktree only; NEVER find /
- Max 15 tools
- No FE languages; no codegen; no Blaster
- Commit; no push; no Co-authored-by

Stop after commit.
