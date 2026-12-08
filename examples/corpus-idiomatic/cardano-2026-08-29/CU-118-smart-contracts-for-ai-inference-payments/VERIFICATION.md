# Verification — CU-118-smart-contracts-for-ai-inference-payments

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.cabol | Contract: CU-118-AI-INFERENCE-PAYMENTS | Author: W7-CU-0118-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: SmartContractsForAiInferencePayments | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-118: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): superseded — r27 battery CU-118.json verified 7/7 rows at default and -O1 on the ARTIFACT's 6-field datum shape, not the source's 8-field wire shape with Time/Token/Bool fields; the PARTIAL classification is withdrawn.
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (MAIN worktree CLI, artifacts to /tmp). Battery r32-batteries/CU-118.json: 8 spec rows (2 accepts + 2 FC + 4 rejects); probe run log shows 6 OK, 2 FAIL-CLOSED (Pause arm, 6-field strict row) at default and -O1.
- lane l88 r30 (RECORDED GAP): r30 refusal battery corpus-idiomatic/cardano-2026-08-29/r30-batteries/CU-118.json — `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown predicate 'DatumHasEightFields' and no artifact is written (CLAIM-VERIFIED RECORDED-GAP). Retired-form gap proof: r30 wire probes corpus-idiomatic/cardano-2026-08-29/r30-batteries/cu118_sourcedatum.r30.log (source-shaped 8-field UpdateSubscription rejects on the retired form at both levels), run against the original fetched at the pinned commit (r30/fetch/ORIGINALS.md, sha256 == SOURCE.md).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-118, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 87-row wire battery PASS with the approved pluc (26 accept/accept, 53 reject/reject, 8 disclosed: hash-witnessed continuation datums, a PosInf unlock lower bound, two open-lower-bound pause rows, and the source's tag-only datum and redeemer reads); every row is cited to contract.py lines and carries a source-derived verdict (the original is a V2-style OpShin validator fed V3 contexts).

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 254, column 5-line 254, column 45: unknown function `SubscriptionUnlockPaysMaturedInstallment`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: subscription_spend/1 | clauses: 5

## R1 K3 provenance

- CU-118-smart-contracts-for-ai-inference-payments.karda: combinator datum reference retargeted SubscriptionDatumV1.SubscriptionDatum -> SubscriptionDatumV1.subscription_datum (the module's declared tag-0 record carrying exactly the eight documented source fields); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph updated; karda check now exits 0 (was KARD-E2830 at line 243).

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
