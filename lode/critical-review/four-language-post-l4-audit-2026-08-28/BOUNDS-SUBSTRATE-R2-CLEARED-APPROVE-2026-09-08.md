# Bounds substrate R2 cleared review — final

## Verdict

**APPROVE** exact head `4099a380d6976b06dee696b1ac0459937d65beb7` over base `a83b82a0c8ed652d276b38a2b5e7610e73da551c`.

No blocking correctness, compatibility, evidence, or ACL findings remain in R2.

## Exact scope and diff review

- Reviewed the exact R2 range `fd5a022aa20eb0d6b8431f7ba6dffc3faa216309..4099a380d6976b06dee696b1ac0459937d65beb7` and the whole range `a83b82a0c8ed652d276b38a2b5e7610e73da551c..4099a380d6976b06dee696b1ac0459937d65beb7`.
- Whole-range scope remains exactly nine approved paths: `Makefile`; the focused API script; five `src/backend` files; and two `test/backend` files. No frontend, example, publication, vector, map, fingerprint, blueprint, or evidence path changed.
- R2 changes four paths. Its only production-source delta is removal of one trailing EOF blank line from each of `enrolled_sc_fragment.ml` and `.mli`. Runtime/API behavior is otherwise unchanged from R1. The other R2 changes are the API evidence option and focused tests.
- `git diff --check fd5a022aa..4099a380d` and `git diff --check a83b82a0c..4099a380d` both pass.
- The candidate worktree is clean and `HEAD` remains the exact reviewed SHA.

## R1 finding disposition

1. **Canonical purpose values — resolved.** The six inputs now use exact Data encodings: CurrencySymbol bytes; `TxOutRef = Constr 0 [TxId bytes; index integer]` plus `Nothing = Constr 1 []`; `PubKeyCredential = Constr 0 [PubKeyHash bytes]`; `TxCertPoolRetire = Constr 8 [PubKeyHash bytes; epoch integer]`; `StakePoolVoter = Constr 2 [PubKeyHash bytes]`; and `ProposalProcedure = Constr 0 [deposit integer; Credential; InfoAction = Constr 6 []]`. These agree with the primary Plutus V3 `Contexts` declarations and `makeIsDataSchemaIndexed` mappings. Each selected emitted gate accepts its canonical value and rejects the other five, plus short and long outer fields.
2. **Historical RED sequencing — retained as a non-blocking process note.** Exact `1e5004139` already contains the profile and catalogue scaffolds, so it did not prove WO RED items 1 and 4 at that commit. R2 does not rewrite or conceal this. The supplemental same-client check against an independently built exact pre-change `a83b82a0c` prefix is valid before/after API evidence: the exact base checkout is clean, has no enrolled module in source or install inventory, and compilation exits 2 at `Cabol_backend.Enrolled_sc_fragment` with `Unbound module`. The same source-client gate passes at head. This repairs the missing pre-change API evidence but does not retroactively change the historical sequence.
3. **Exact diff check — resolved.** The two EOF whitespace defects are removed and both exact diff checks pass.
4. **One artifact per walk — resolved.** Each of the five primary walk matrices compiles one strict artifact and executes all four cases against it. Each of the seven overload matrices likewise compiles once and executes all four cases. Assertions were grouped, not removed.

## R2-specific risk review

- The focused suite registers 28 grouped tests: profile and catalogue; FC05 unread-output noninterference; five same-artifact primary matrices; five executable unbounded-walk mutants; seven same-artifact overload matrices; six all-purpose matrices; and two catalogue mutants.
- The catalogue controls are not host-only comparisons. Each first proves the canonical catalogue against emitted purpose gates, then changes the Minting tag or arity, constructs the resulting ScriptInfo, executes it through those gates, and requires the matrix to fail.
- The purpose catalogue remains derived from shared `Ledger_v3.script_info` descriptors plus the kernel purpose/tag mapping. R2 adds no decoder or parallel production tag table.
- The explicit installed prefix is test-only. It skips the head build, verifies a CABOL META file exists at that prefix, and prepends that exact prefix for the same source-client compile. Independent install-inventory comparison found only `cabol/backend/cabol_backend__Enrolled_sc_fragment.cmi` and `cabol/backend/enrolled_sc_fragment.mli` added from base to head.
- No new R2 risk was found.

## Commands and results

- `timeout --kill-after=10s 300s make test-enrolled-route-bounds-substrate` — exit 0; 28/28 OUnit tests pass; installed bytecode and native clients pass; forged-record and record-update negatives pass.
- `timeout --kill-after=10s 120s bash scripts/test/family/test_enrolled_route_bounds_api.sh /private/tmp/cabol-completion-20260908/bounds-base.ERupCr/repo/_build/install/default/lib` — expected exit 2; exact diagnostic is `Unbound module Cabol_backend.Enrolled_sc_fragment`.
- Base provenance: `git -C /private/tmp/cabol-completion-20260908/bounds-base.ERupCr/repo rev-parse HEAD` returns exact `a83b82a0c8ed652d276b38a2b5e7610e73da551c`; its status and diff check are clean. The base clone was not edited.
- `git diff --check fd5a022aa..4099a380d` — exit 0.
- `git diff --check a83b82a0c..4099a380d` — exit 0.
- `git status --short` — empty after review.
- `git rev-parse HEAD` — `4099a380d6976b06dee696b1ac0459937d65beb7` after review.

The broad R1 gates were not repeated because R2 changed no runtime/API behavior beyond EOF whitespace and the modified focused/API suite passed. Their recorded passing results remain applicable.
