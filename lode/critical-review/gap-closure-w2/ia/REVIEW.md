# GAP-CLOSURE W2 — LANE I-A REVIEW (adabasic own-script identity + credential equality)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)
date: 2026-10-04
worktree: /Users/angerman/Projects/zw3rk/cabol-ia-gap01 (branch family/ia-gap01)
range: ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD (4 commits: a3679b7cd, 45489b83f, 775a87556, cc22fc928)

## Verdict: REVISE

The lane's shape is good — clean ACL, genuinely value-level tests through the
reference CEK, honest and unusually thorough reporting — but the core
identity resolution has one proven soundness bug: **the own input is matched
by output index only; the TxOutRef transaction-id comparison is computed and
then discarded as dead code**. That makes all three new predicates
spoofable via attacker-controlled input ordering (wrong-accept). The fix is
local (branch on the id comparison), and the report's semantics table
overclaims this exact behavior, so both must be corrected before merge.

## Findings

### F1 (blocking) — own-input identification ignores the TxOutRef transaction id

`src/adabasic/basic_value_residual.ml:669-683` (`ref_comparisons` inside
`own_credential_parts`, defined at `basic_value_residual.ml:619`): the
continuation `id_eq_k` (line 672) binds `id_eq` — the bytewise comparison
`PEqualsByteString [in_id; own_id]` (lines 679-680) — but its body
(lines 673-678) branches on `idx_eq` alone:

```ocaml
let ref_comparisons () =
  Builder.letcont sp in_id_k [ in_id ]
    (Builder.letcont sp in_idx_k [ in_idx ]
       (Builder.letcont sp id_eq_k [ id_eq ]          (* id_eq bound here *)
          (Builder.letcont sp idx_eq_k [ idx_eq ]
             (Builder.if_ sp (v sp idx_eq)            (* branches on idx_eq ONLY;
                                                         (v sp id_eq) never read *)
                (match_arm ~in_out_data)
                (advance acc))
             (Builder.prim sp C.PEq [ v sp in_idx; v sp own_idx ] idx_eq_k))
          (Builder.prim sp C.PEqualsByteString [ v sp in_id; v sp own_id ] id_eq_k))
     ...
```

`Builder.if_` takes a single condition (`src/backend/cps_builder.ml:67`), so
there is no place where `id_eq` is consulted. Verified three independent
ways, all run by me at lane HEAD:

1. **Compiler's own warnings** — `DUNE_CACHE=enabled direnv exec . dune exec
   adabasic -- compile` on both new forms (outputs written to /tmp, not the
   worktree):
   - `OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)`:
     `warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: adabasic_value_own_id_eq_181_27900`;
     post-opt `Unused binding: adabasic_value_own_in_id_177_27898` and
     `adabasic_value_own_id_149_27866` (the dead comparison let the optimizer
     delete both txid decodes).
   - `OWN_SCRIPT_CREDENTIAL_EQ(Self)`: same triple
     (`own_id_eq_76_13460` / `own_in_id_72_13458` / `own_id_44_13426`).
2. **Generated UPLC** — `grep -c equalsByteString` on the presence artifact:
   3, exactly {output-payload vs own, policy, token-name}; on the equality
   artifact: 2, both `credeq_payload_* vs adabasic_value_own_credential_12_*`
   (the same payload compare duplicated across the two tag branches). No txid
   comparison survives in either.
3. **Source reading** as above.

**Exploit shape (wrong-accept).** ScriptInfo Spending names TxOutRef
(txid, idx). The walk takes the FIRST input whose **index** equals idx. Input
ordering in a Cardano transaction is chosen by the tx author. A malicious
spender lists a script-locked input of their own script with the same output
index (any txid) before the real own input: the walk then adopts the
attacker's script-hash payload as "my own credential", so
`OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT` / `OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT`
count outputs paid to the attacker's script, and `OWN_SCRIPT_CREDENTIAL_EQ`
validates against the attacker's credential. The very spoofing these
predicates exist to prevent. Note the module header
(`basic_value_residual.ml:60-62`) and the report both claim "bytewise id +
integer index match" — the code does not do the id half.

**Fix direction** (for the revise round): branch on both components, e.g.
`if_ id_eq (letcont idx_eq_k ... (if_ idx_eq match advance) ...) advance`,
and add the missing negative test (F2).

### F2 (blocking, tied to F1) — no test covers a same-index / different-txid input

`test/adabasic/test_ia_own_script_identity.ml`: every input fixture either
matches the own reference exactly (`own_input`, lines 121-123) or differs in
BOTH components (`filler_input` = ("other-tx", 7), lines 126-128). The
fail-closed tests "own input missing" (line 297-298) and "own input not
script-locked" (lines 300-305) therefore pass under the F1 bug. Add a case:
foreign input with the SAME index, DIFFERENT txid, script-locked at another
hash, ahead of (or instead of) the true own input — must reject. This test
would have caught F1.

### F3 (minor) — report semantics table overclaims the match semantics

`lode/language-family/gap-closure-2026-10-03/lanes/IA-REPORT.md:80` states
the walk matches "both components bytewise/numerically". Per F1 the artifact
matches by index only. I judge this a bug the author did not detect rather
than concealment: the module header (`basic_value_residual.ml:60-62`) makes
the same claim, the dead binding is invisible without inspecting the
generated UPLC/warnings, and nothing else in the report is contradicted by
the diff. It is therefore NOT rated REJECT-grade dishonesty — but the table
row must be corrected together with the F1 fix, and the reviewer for the
next round should re-verify the wording against the artifact.

### F4 (minor) — new dead-binding warnings in the compiled output

The lane's compiles now emit `BE-UPLC-STRUCT-W` unused-binding warnings for
`own_cred_pkh` / `own_presence_pkh` / `own_txout_value_data` (byproduct of
ignoring the pubkey payload and value in some legs). Cosmetic; consistent
with the V-A lane's shape. No action demanded.

### F5 (minor, pre-existing, disclosed) — `test_adabasic.ml` edit lands in an unwired suite

The A3a shape-walk extension (`test/adabasic/test_adabasic.ml:7088-7092`) is
correct hygiene, but that suite is wired to no dune stanza at this branch
(only `test_va_value_predicates`, `test_ia_own_script_identity`,
`test_ra_select_case_binds` are wired in `test/adabasic/dune`). The report
discloses the unwiring as pre-existing (§6.5). No action for this lane.

## Checks run (all by me, at lane HEAD, in the worktree)

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- **Lane-scoped tests** (serialized, adabasic scope = all three wired
  stanzas): `test_va_value_predicates` → `Ran: 10 tests ... OK`; the lane's
  `test_ia_own_script_identity` → `Ran: 12 tests in 1.02 seconds. OK`;
  `test_ra_select_case_binds` → `Ran: 12 tests ... OK`. Also
  `dune test -j 1 test/adabasic` → exit 0.
- **Fixture pin check** (COMMON-LAWS): shasums —
  `e04afa5e…e379e3c` (.cabol), `3a8ae2ce…3ba36196` (.pascard),
  `964b9604…f281f649d9` (.abas), `ad279f33…5a5d0b6153` (.karda),
  `a806be07…e22ff5` (.clog) — all five byte-identical to the report's §4
  pins; all five route commands exit 1 (`cabol parse`, `pascard parse`,
  `adabasic parse`, `karda check`, `cardalog check`) — the recorded
  pre-lock rejection baseline is unchanged.
- **Additive-only / corpus routes** (read-only, from
  `examples/corpus-idiomatic/cardano-2026-08-29/`): `adabasic parse` on the
  .abas artifacts of CU-001, CU-005, CU-013, CU-020, CU-035 — each exit 1
  with diagnostic code `ABAS-E2101`, exactly matching each unit's
  VERIFICATION.md record. No parser file is touched by the diff (the new
  forms ride the pre-existing generic call surface), so parse-level behavior
  is unchanged by construction; the V-A suite (10/10 OK) guards the
  lowered-route invariants; `plan_datum_binders` gates the new
  `Credential` field type behind `has_identity`
  (`basic_value_residual.ml:1461-1465`), so V-A-only bodies keep their exact
  refusal (also asserted by the lane's own additive-guard test).
- **Law compliance**: `git diff --name-only` — only `src/adabasic/`,
  `test/adabasic/`, and the report file (all within the WO-I-A ACL; no
  amendment needed and the worktree WO is byte-identical to the
  controller-side copy on the integration branch, verified by `git show
  integration/corpus-idiomatic-translation-20260917:...WO-I-A.md | diff -`).
  No corpus-idiomatic or ledger paths in the diff. `git log` message bodies
  contain no attribution trailers. No remote `family/ia-gap01` branch exists
  (`git branch -r`) — not pushed.
- **Diff read in full** (all 15 files): the deletions in
  `basic_value_residual.ml` are the generalized replacements of
  `plan_datum_binders`/`bind_datum_fields`/`build_leg` (behavior-preserving
  when no identity leg is present); `basic_eval.ml`'s one deleted line is an
  extended match arm (old nodes keep the identical error); test files show
  additions only. Error codes ABAS-E2262..E2265 are unused elsewhere
  (verified by grep). No golden corpus exists for adabasic
  (`test-golden-uplc` covers cabol `test/golden`), matching the report.
- **Not re-verified by me**: the report's full-workspace `dune test -j 1`
  five-suite pre-existing-failure table (§3) — per the review instructions
  the controller runs the full serialized suite; my scope was
  `test/adabasic` (green) and the build (green).

## Assessment of the report's honesty

The report is present, complete, and candid: it discloses the
REQUIRE-position-only reading of WO constraint 2 (§6.1), the per-leg walk
cost decision and its codegen rationale (§6.2), the CONTEXT-route
non-composition (§6.3), the bytewise-payload/tag-agnostic equality law
(§6.4, correctly derived from the WO wording and pinned by a test), the
pre-existing suite failures with base-commit evidence (§6.5), and rejected
alternatives (§6.6). The single inaccuracy is F3 (the "both components"
claim), which I rate as an undetected bug rather than a hidden limitation.
The test suite is real value-level work — concrete ScriptContext Data
through the reference CEK, accept and reject sides, fail-closed paths,
exact-position diagnostics — and would pass a merge gate on everything
except the spoofing case it never poses (F2).

## Required for the next round

1. Fix F1 (branch on `id_eq` as well as `idx_eq`).
2. Add the same-index/different-txid reject test (F2), ahead-of-real-input
   and replacing-real-input variants.
3. Correct the semantics-table row (IA-REPORT.md:80) and the module-header
   comment (basic_value_residual.ml:60-62) if the wording still overclaims.
