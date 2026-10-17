verdict: REVISE
# Closure-rest — round 3 (NARROW)

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed exactly `git diff 4d8f3e0d0..c2029e1e0` on `family/closure-rest`: `d1e078b5a` and `c2029e1e0`. Read both earlier dossiers, the author's round-3 report/evidence, the proposal, and the affected lowering/library/tests. Earlier accepted points remain closed. Ruling 24 is not fully implemented: valid user Data can still fault before a later accepting entry clause.

Evidence paths:

```sh
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
Q=$S/codex/eq/closure-rest-probes/r3
FIXED=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

Reran `review_scope.py`, `review_safe.py`, `review_remaining.py`, `review_values.py`, `review_guards.py`, and the added `review_spot.py` with `PYTHONDONTWRITEBYTECODE=1 python3 "$Q/<script>"`; each exited 0. Compile/evaluator arguments and individual outcomes are in the scripts and corresponding JSON. All evaluations used FIXED, including the existing OUnit executables through PATH. All ten compiler hashes match the supplied BASE/round-3 guard matrices (`freshness.json`); the compilers are not stale relative to that evidence. `git diff --check 4d8f3e0d0..HEAD` passed.

## R2 finding

**Closed.** `owned_reader` is set on imported endpoint clauses; `library_validity_closure` additionally checks the `cardano_plutus_v3` declaration, closure type, zero arity, and matching index 0/1. Both the ordinary decoder and shared fork use that conjunction. The flag propagates into nested `bound(finite(B), closed/opened)` patterns and endpoint folds.

Fresh shared, single, count, and renamed-type probes agree with BASE on all 24 rows. Tags 0/1/3 accept in the ordinary probes; count rejects tag 0 by check and accepts tags 1/3. Thus a user sum named `closure` retains semidet behavior. Owned malformed closures remain fatal, including through fallback, negation, count, and sum (`scope.json`, `values.json`).

## Ruling 24 safe reads

`expect_constructor` makes non-constructor `redeemer_constr_tag`, `datum_constr_tag`, `datum_field_integer`, and `datum_field_bytes` miss in Boolean and aggregate modes. `order-fault.clog` freshly accepts integer, bytes, list, map, and constructor redeemers. Malformed context/ScriptInfo/TxOutRef probes still reject by check.

**Remaining faults:** selected fields still reach `decode_unchecked` in Fold/Count; `not` lowers through count. Collection reads can also receive typed fields projected from arbitrary user datum Data. Each row below uses a proper spending context and a second, unconditional spending entry clause. BASE accepts; NEW rejects/evaluator:

| Probe | User datum | Fault |
|---|---|---|
| `datum_field_integer-count`, also `-not` and `datum-integer-sum` | `Constr 0 [B #6162]` | `unIData` |
| `bytes-negation-closed`, also `datum_field_bytes-count` | `Constr 0 [I 7]` | `unBData` |
| `user-map-bool`, `user-map-count`, `user-map-sum` | `Constr 0 [I 42]` | `unMapData` |
| `user-list-count` | `Constr 0 [I 42]` | `unListData` |
| `record-count` | `I 42`; also short `Constr 0 []` | unchecked constructor/field projection |

The minimal scalar counterexample's entry bodies are `count(datum_field_integer(D, 0, 7), N), N >= 1` followed by the fallback. `output-datum-count` and `output-datum-negation` reproduce the same fault through the authentic `tx_output_datum_integer` library path.

The collection schemas declare datum constructors containing a typed map/list; their helpers call `currency_entry`/`token_entry` or `outputs_member`. These compile on both sides. The map is therefore not necessarily ledger-built. Boolean list walking safely misses; count does not. Correctly typed collection controls accept. Direct raw-datum collection calls refuse with CLOG-E3010 and are not runtime evidence (`remaining.json`, `spot.json`).

`sum_seen` consumes compiler-built integer Data; legal ledger mint Boolean/count/sum controls pass. `bytes_is_empty` and integer arithmetic consume decoded scalars; `current_context` binds the argument. No separate fault was demonstrated in those operations. Retaining unchecked user-data reads because aggregate failure returns the accumulator does not satisfy ruling 24 (`safe.json`, `spot.json`, including raw FIXED diagnostics).

## Values

Fresh NEW closure evaluations: **182 rows, zero mismatches**. Recomputed guard comparison: exit 1 for exactly **12 flips**, identical to the author's result; all CABOL, eight accept → reject/check and four reject/evaluator → reject/check at the closure path. Fresh five-language fixture equality and rewarding expectation checks exit 0. Existing closure/scope/order executables pass 6/4/4 tests. These finite checks do not cover the counterexamples above.

## Cost

One kind-test row independently reproduced: hash-checked saved pre-test artifact **19,185,960 CPU / 75,767 memory**, fresh NEW **19,804,384 / 78,600**; both accept. Delta **+618,424 / +2,833**, flat **1,170 → 1,197**. CU-table spot-check, unmodified CU-214 RewardVote: fresh BASE **42,105,407 / 166,100**, NEW **23,161,873 / 91,864**, flat **1,494 → 1,547**; both accept (`spot.json`).

## Register text

The owned-reader scope and entry-only source-order sentences are accurate. The CLG-35 amendment is accurate for the outer constructor-kind read. CLG-37 is not wholly true: “a tag or a field that does not match is a plain false” fails under count/sum/negation, and the unchanged-read rationale overlooks user-datum collection paths. The register was not applied.

## Findings and exact change list

1. **P1 — Remaining user-data faults violate ruling 24.** Guard selected scalar fields in `lower_data_constr_field` before Fold/Count unwraps, covering negation too. A kind mismatch must produce the mode's ordinary failure.
2. Make map/list walks and fold-mode constructor/scalar pattern decoding safe when their input comes from user datum/redeemer Data, including constructor kind and short-field checks. Preserve explicit malformed-ledger checks and the fatal owned validity closure; do not globally relax ledger validation. Add value regressions for the supplied scalar, output-datum, collection, and record probes, checking fallback acceptance, zero aggregate results, and successful negation of misses.
3. Correct the proposal's field-miss claim and unchanged-read rationale after the implementation satisfies those probes. Keep source order limited to entry clauses; do not legalize the remaining faults in the register.

## What I did not check

No Dune, Lake, build, full-suite/campaign rerun, source/test edit, commit, or register application. No independent source-to-binary rebuild, exhaustive library/module qualification, or fresh CU-031 cost measurement. Writes were confined to this dossier and designated probe files.
