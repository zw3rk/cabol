# Verification — CU-118-smart-contracts-for-ai-inference-payments

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-118-smart-contracts-for-ai-inference-payments --compile-timeout 900` (approved pluc)
- exit: 0
- mechanical state: 95-row wire battery PASS (36 accept/accept, 57 reject/reject wire, 2 reject/reject purpose, 0 disclosed) at default and -O1, 190 result rows, `failures: 0`
- diagnostic: contract CU-118-AI-INFERENCE-PAYMENTS compiles clean at default and -O1 (no sidecar: the validator takes no parameters)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen pascard_main.exe); value battery r37-batteries/CU-118.json CLAIM-VERIFIED FAITHFUL (90/90 rows, pinned pluc at default and -O1: 32 accepts e.g. acc-pause-honest, acc-resume-honest, acc-unlock-honest; 58 rejects e.g. rej-pause-funds-drained, rej-resume-not-paused, rej-pause-lower-bound-neginf; r37-batteries/CU-118.log). The Pause/Resume arm is rendered under the stated reading of contract.py:131.
- (retired form, superseded w3d3) lane w3d3 (PARTIAL, 2026-12-08): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen pascard_main.exe); value battery r37-batteries/CU-118.json CLAIM-VERIFIED PARTIAL (52 rows, pinned pluc at default and -O1: 22 accepts, 30 rejects, all matching the source). Former div- rows now accept/accept: acc-update-redeemer-extra-field, acc-update-datum-six-fields, acc-update-datum-other-tag, acc-unlock-redeemer-extra-field; new corner rows e.g. acc-unlock-datum-trailing-field, rej-update-datum-empty, rej-unlock-datum-short-token. The Pause arm stays unrendered (no row).
- (superseded w3d3) lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-118.json CLAIM-VERIFIED PARTIAL (41 rows by source verdict: 19 accepts, 22 rejects; 37 agree, 4 disclosed div- rows): UpdateSubscription and UnlockPayment (after_ext fence, index-selected input/output, token floor); PauseResumeSubscription rejects (contract.py:131 has no defined semantics against utils.py).
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (controller re-gate 2026-09-30)
- (retired form, superseded w3d3) (retired form, superseded w3d2) diagnostic: name: SmartContractsForAiInferencePayments | params: [Context] | body: [case]

- (retired form, superseded w3d3) controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- (retired form, superseded w3d3) (retired form, superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) (retired form, superseded w3d2) verdict battery pairs-3.json CU-118: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (retired form, superseded w3d3) (retired form, superseded w3d2) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): superseded — r27 battery CU-118.json verified 7/7 rows at default and -O1 on the ARTIFACT's 6-field datum shape, not the source's 8-field wire shape with Time/Token/Bool fields; the PARTIAL classification is withdrawn.
- (retired form, superseded w3d3) (retired form, superseded w3d2) lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (MAIN worktree CLI, artifacts to /tmp). Battery r32-batteries/CU-118.json: 8 spec rows (2 accepts + 2 FC + 4 rejects); probe run log shows 6 OK, 2 FAIL-CLOSED (Pause arm, 6-field strict row) at default and -O1.
- (retired form, superseded w3d3) (retired form, superseded w3d2) lane l88 r30 (RECORDED GAP): r30 refusal battery corpus-idiomatic/cardano-2026-08-29/r30-batteries/CU-118.json — `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown predicate 'DatumHasEightFields' and no artifact is written (CLAIM-VERIFIED RECORDED-GAP). Retired-form gap proof: r30 wire probes corpus-idiomatic/cardano-2026-08-29/r30-batteries/cu118_sourcedatum.r30.log (source-shaped 8-field UpdateSubscription rejects on the retired form at both levels), run against the original fetched at the pinned commit (r30/fetch/ORIGINALS.md, sha256 == SOURCE.md).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-118, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 95-row dual-verdict battery PASS with the approved pluc (36 accept/accept, 59 reject/reject, 0 disclosed; Wave 3d-3 tag-dispatched redeemer and datum-witness lookup close the 4 disclosed rows)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-118-smart-contracts-for-ai-inference-payments`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-118-smart-contracts-for-ai-inference-payments.json: 90 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (90 MATCH + 0 DIFFs: 32 original accepts, 58 original rejects), claim FAITHFUL. Rows reuse the PasCard w3d3 contexts (r37-batteries/CU-118.json) after a spot check of the after_ext cases against onchain/utils.py:3-22.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, cites, counts) via the unit verifier. Known checker limit: the wire cite contract.py:43-52 derives no shapes (SubscriptionDatum has no CONSTR_ID and bool, FinitePOSIXTime and Token fields, whose OpShin default constructor id is not derivable here), so the checker reports that one battery line for this unit.

## cardalog

- command: `_build/default/src/cardalog/cardalog_main.exe check <artifact>`
- exit: 0
- mechanical state: parsed-clean, entry subscription_spend/1, 5 clauses (entry + update + unlock + pause + resume)
- battery: test/cardalog/corpus_batteries/CU-118-smart-contracts-for-ai-inference-payments_battery.py
- result: PASS rows=26 (5 accepts / 21 rejects), dflt_o1_agree=True, zero disclosed
- levels: -O3 (dflt) and -O1 (o1) agree on every row
- wire truth: FinitePOSIXTime(t) = Constr 1 [I t] verified against pinned opshin 0.27.2 (to_cbor_hex d87a9f1903e8ff); infinite lower `.time` raises AttributeError (source rejects, finite-only match rejects)

## R1 K3 provenance

- CU-118-smart-contracts-for-ai-inference-payments.karda: combinator datum reference retargeted SubscriptionDatumV1.SubscriptionDatum -> SubscriptionDatumV1.subscription_datum (the module's declared tag-0 record carrying exactly the eight documented source fields); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph updated; karda check now exits 0 (was KARD-E2830 at line 243).

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
