# V-L lane review — cardalog value relations (gap-closure W1)

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)
date: 2026-10-03
worktree: `/Users/angerman/Projects/zw3rk/cabol-vl-gap01` (branch `family/vl-gap01`)
diff range: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (3 commits:
`be5bbf9fe`, `60ce1ca39`, `6f00953ad`)
laws: `work-orders/COMMON-LAWS.md` + `work-orders/WO-VL.md`

## Verdict: REVISE

No blocking findings, no REJECT-grade violations. The lane is law-abiding
(ACL, additive-only, fixture pins, no trailers, no push), the
implementation is sound on every path I could attack (negation over
computed relations is unreachable by the planner's out-argument block;
fail-closed guards are real; Set semantics are consistent), and the report
is present and substantially honest. REVISE, not ACCEPT, for two narrow
test-law gaps against the binding COMMON-LAWS per-form requirement plus
one WO clause the controller must rule on — each fixable in one short
round without touching semantics.

## Findings

1. **[minor] COMMON-LAWS per-form located-diagnostic tests incomplete.**
   COMMON-LAWS ("Value-level tests") requires "a test asserting the
   located diagnostic for at least one malformed use of each new form".
   Six new forms ship; coverage is uneven:
   - `tx_output_lovelace/2` has **no malformed-use test at all** — none of
     its dedicated codes `CLOG-E2556..E2560`
     (`src/cardalog/cardano_relations.ml:129-131`) is exercised anywhere
     in `test/cardalog/test_value_relations.ml` (grep: no
     `tx_output_lovelace` case in
     `test_value_relations.ml:400-463` or `:465-480`; its only test is the
     positive `test_tx_output_lovelace_shares_the_ledger_fixture` at
     `test_value_relations.ml:227`).
   - `tx_mint`'s single malformed-use case ("mint mode", `CLOG-E2570`,
     `test_value_relations.ml:442-447`) and `tx_input_value`'s arity case
     (`CLOG-E2562`, `test_value_relations.ml:475-480`) assert code +
     message but pass `None` for the span — no position assertion for
     either form (`assert_span_is` is only exercised for
     `tx_output_value` at `test_value_relations.ml:409`,
     `sum_output_asset`, `sum_input_asset`, and the shared planner seams).
   Risk is low because lovelace's validation is the same
   `validate_declaration` machinery as `tx_output_value`'s (only the
   expected signature and code block differ,
   `src/cardalog/cardano_relations.ml:289-135`), but the law is per-form.
   The report (§3) lists the diagnostics that exist and does not claim
   lovelace coverage — but it also does not flag the gap, so this is
   unadmitted. Fix: add lovelace rows (wrong arity/mode/determinism) to
   `test_declaration_signature_diagnostics` with span assertions, and
   span assertions to the mint-mode and input-arity cases.

2. **[minor] WO-VL constraint 2 "usable as `sum/3` inputs" is not
   delivered under either reading, and the rejection guard is untested.**
   - Reading A (the det relations as `sum/3` inputs): rejected by design —
     `src/cardalog/reference_aggregate.ml:595-602` fails `CLOG-E2617` for
     any Sum aggregate over a computed relation. Disclosed in report §6.5
     with a one-line follow-up sketch. Honest, but it is a WO clause
     unfulfilled, and the controller should rule on it.
   - Reading B (the enumerated tables as `sum/3` inputs): also impossible
     — `validate_sum_evidence`'s certified-subset rule
     (`src/cardalog/reference_aggregate.ml:639-644`, `CLOG-E2619`) admits
     only relations whose rows all carry `Rule_application` proofs;
     external rows carry `External_typed`, so `sum/3` over
     `tx_output_value` fails. That boundary is pre-existing, but nothing
     in the lane tests or documents `sum/3` over the new enumerations
     either way.
   - The REGISTER PROPOSAL's DON'T example (`twice(X) :- sum(...) ...
     CLOG-E2617`, `VL-REPORT.md:320`) asserts sum-rejection behavior with
     **no test**: only the Count aggregate over a computed relation is
     tested (`test_value_relations.ml:592-605`). The sum-side guard at
     `reference_aggregate.ml:595` is dead-untested surface in this lane.
   Fix: either add one `sum/3`-over-computed rejection test (mirroring
   `test_computed_relation_is_not_an_aggregate_target`) or have the
   controller strike/adjust the DON'T example when applying the register
   amendment.

3. **[minor] Diagnostic-code reuse: `CLOG-E2619` now names two unrelated
   conditions.** The new defensive arm "tx_mint table row lost its
   validated tuple shape" (`src/cardalog/cardano_relations.ml:644-645`)
   reuses the aggregate-subset code `CLOG-E2619` that elsewhere means
   "derived Bag Sum targets are outside the planner-certified subset"
   (`src/cardalog/reference_aggregate.ml:328-331`). The arm is unreachable
   (the preceding `validate_typed` admitted only well-typed 3-tuples), so
   no behavior defect, but a fresh code (the E2586-E2588 block was open)
   would have kept diagnostics unambiguous.

4. **[nit, recorded for transparency] Fixture-data errors carry a
   synthetic span.** Malformed value-fixture diagnostics (`CLOG-E2513`)
   point at `<cardano-relations>:1:1`
   (`src/cardalog/cardano_relations.ml:161-165`, used at `:576-618`)
   because fixture rows arrive via the OCaml API, not source text. The
   tests assert message content only (`test_value_relations.ml:502-516`).
   Defensible (there is no source position for host-supplied data); the
   message does name the relation. No action required unless the
   controller prefers the declaration span.

## What was verified sound (no finding)

- **ACL/law A**: `git diff --name-only 0de2afb39..HEAD` lists exactly 27
  paths — `src/cardalog/` (17), `test/cardalog/` (9), and the lane report
  `lode/language-family/gap-closure-2026-10-03/lanes/VL-REPORT.md`. All
  inside WO-ACL; **no ACL amendments exist, and none are needed** (so
  there is nothing to verify against controller rulings). No
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, ledger, or `flake.nix` path is touched.
  Commit messages are plain (no `Co-authored-by:`/`Generated-by:`/any
  trailer — full `%B` of all three commits read). Branch has no upstream
  (`git rev-parse --abbrev-ref @{u}` → "fatal: no upstream configured") —
  not pushed.
- **Fixture pins**: digests identical to the report's before/after record
  and the routes all still reject (see check outputs below).
- **Additive-only**: zero grammar/parser changes — the diff touches no
  syntax module; every new form is an ordinary reserved `pred`
  declaration plus ordinary goals. The only checker-surface relaxation is
  quoted hex literals for `currency_symbol`/`token_name`
  (`src/cardalog/checked.ml:360-399`, `fact_catalog.ml:166-179`,
  `planner.ml:189-196`, `planner_aggregate.ml:11-19`,
  `reference_runtime.ml:368-376`) — precisely the new-form spellings, with
  `payment_key_hash` behavior byte-identical (same decoder, same 56-hex
  law). The `CLOG-E2512` widening (`cardano_relations.ml:358-363`) only
  admits the `~outputs` fixture when `tx_output_lovelace` (a new form) is
  declared; existing callers (`bounded_auth_plan.ml:609` passes no
  `~outputs`; `fc01_live_plan.ml:663`/`fc05_claim_plan.ml:692` declare
  `tx_output`) are unaffected. No positional renumbering anywhere.
- **Negation soundness**: a ground `not sum_output_asset(...)` cannot
  reach the negation path (which inspects the empty `rows` of a computed
  relation): `block_for_negative_goal` rejects ANY negative goal with an
  Out-mode argument, bound or not
  (`src/cardalog/planner_schedule.ml:108-121`), and both sum relations
  have `integer::out`; the runtime re-checks
  (`src/cardalog/reference_runtime.ml:390-392`). Verified by
  `test_negated_computed_call_is_rejected`
  (`test_value_relations.ml:578-590`).
- **Computed-sum semantics**: exactly one det solution per ground In-key
  with absent-asset zero (`src/cardalog/reference_runtime.ml:556-650`);
  the forced `match_count = Z.one` in the observation paths
  (`reference_aggregate.ml:185-189`,
  `reference_executor.ml:232-236`) is consistent with the existing
  In-key-only counting convention of `count_key_matches`
  (`reference_executor.ml:199-208`) because the computed relation always
  yields exactly one row per ground key. Sum-without-enumeration fails
  located at analyze (`validate_registry`, `cardano_relations.ml:487-506`,
  `CLOG-E2586/E2587`) with a runtime backstop (`computed_for`,
  `reference_runtime.ml:264-279`). Duplicate `(cs,tn)` mint keys fail
  closed at execution (`CLOG-E2588`,
  `cardano_relations.ml:618-648`), tested at
  `test_value_relations.ml:518-526`. `materialize_typed` enforces the
  finite bound (`CLOG-E2511`) and Set dedup with duplicate provenance
  (`cardano_relations.ml:722-772`) — matching the report's semantics
  table row for row.
- **Test files extension-only**: every hunk in the eight modified test
  files adds `Computed_sum` arms to existing fallthrough groups or
  reformats; no acceptance arm was weakened (read hunk-by-hunk). The four
  OX-H11 digest-pin updates
  (`test/cardalog/test_ox_h11_installed_client.ml:198-199,283-286`) are
  mechanical recomputations for the deliberately extended interfaces
  (`cardano_relations.mli`, `checked.mli`, `reference_runtime.ml`,
  `reference_types.ml`); the unchanged `reference_aggregate` digest and
  the passing suite confirm the recompute is honest (disclosed, report
  §6.3). `fc05_claim_plan.ml:395` `rows = [row]; _` is the record-pattern
  extension for the new `computed` field.
- **Report honesty**: present, complete per COMMON-LAWS §"Return
  contract" (all seven sections + REGISTER PROPOSAL). Its one debatable
  disclosure is finding 2's reading of "usable as `sum/3` inputs" — it
  discloses the rejection honestly. The unadmitted items are finding 1's
  lovelace gap and finding 3's code reuse — coverage/cosmetic, not hidden
  behavior. Claims I spot-verified: 22 test cases (counted), 51 cardalog
  suites (counted), full-tree failure isolation (test/pascard and
  test/family_driver link no `cabol.cardalog` — read their dune files),
  fixture before/after digests (reproduced), route exits (reproduced).

## Checks run (commands + output)

1. ACL surface: `git -C cabol-vl-gap01 diff --name-only
   0de2afb39..HEAD` → 27 files, all in `src/cardalog/`,
   `test/cardalog/`, plus `VL-REPORT.md`. Trailers: `git log --format="---
   %h%n%B" 0de2afb39..HEAD` → three plain messages, no attribution
   trailers. Push: `git rev-parse --abbrev-ref @{u}` → `fatal: no
   upstream configured for branch 'family/vl-gap01'`.
2. Fixture pins (run by me, after the lane):
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   ```
   e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  ...cabol
   3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  ...pascard
   964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  ...abas
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  ...karda
   a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  ...clog
   ```
   (byte-identical to the report's before AND after records).
   Routes (each `direnv exec . dune exec <frontend> -- parse|check …`):
   ```
   cabol    parse → exit 1  [CABOL-SYNTAX-ERROR] …cabol:10:36 "Unknown keyword '0'"
   pascard  parse → exit 1  PASC-E2001 …pascard:2:5
   adabasic parse → exit 1  ABAS-E2101 …abas:2:1
   karda    check → exit 1  karda syntax line 1, column 1: unexpected character
   cardalog check → exit 1  CLOG-LC2-E-PARSE …clog:1:33-1:33: invalid character '['
   ```
   — exactly the COMMON-LAWS recorded baseline.
3. Corpus spot-checks (read-only against
   `examples/corpus-idiomatic/cardano-2026-08-29/`, run in the lane
   worktree), `dune exec cardalog -- check <unit>.clog`:
   ```
   CU-001  exit=1  CLOG-LC2-E-PARSE …CU-001….clog:97:59-97:59: invalid character '['
   CU-013  exit=1  CLOG-LC2-E-PARSE …CU-013….clog:94:59-94:59: invalid character '['
   CU-016  exit=1  CLOG-LC2-E-PARSE …CU-016….clog:103:59-103:59: invalid character '['
   CU-035  exit=1  CLOG-LC2-E-PARSE …CU-035….clog:93:59-93:59: invalid character '['
   ```
   Each matches its unit's `VERIFICATION.md` recorded exit 1 / position
   (CU-001:97:59, CU-013:94:59, CU-016:103:59, CU-035:93:59) — route
   behavior unchanged.
4. Lane-scoped tests (dimension D), in the worktree:
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/cardalog` →
   **EXIT=0** (dune is silent on success; 51 test files in the scope —
   matching the report's "51 suites"). Visible per-suite evidence:
   ```
   $ dune exec test/cardalog/test_value_relations.exe
   ......................
   Ran: 22 tests in: 0.18 seconds.
   OK
   $ dune exec test/cardalog/test_ox_h11_installed_client.exe
   ..
   Ran: 2 tests in: 5.82 seconds.
   OK
   ```
5. Not run (by design): the full-tree `dune test -j 1` (the ask defers
   it to the controller's serialized merge gate; the report's pre-existing
   full-tree failures are recorded but not re-verified by me beyond the
   dune-library isolation check above), and `make
   test-golden-uplc`/`make compile-examples` (WO flags no codegen impact;
   report §6.8 — consistent with the diff touching no codegen modules).

## Recommendation to the controller

REVISE, one narrow round: (1) add the lovelace malformed-use cases and
the two missing span assertions (finding 1); (2) rule on the `sum/3`
clause — either accept the documented boundary and add the one
sum-rejection test so the DON'T example is backed, or request the
one-line computed-sum target follow-up (finding 2); (3) optionally reseat
the backstop arm on a fresh code (finding 3). No semantic changes needed;
the implementation itself I found sound.
