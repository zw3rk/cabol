# Verification — CU-154-plutus-apps-use-case-vesting

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-154, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 37-row wire battery PASS with the approved pluc (15 accept/accept, 22 reject/reject, 0 disclosed); every row is cited to Vesting.hs lines and carries a source-derived original verdict.

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-154-plutus-apps-use-case-vesting --levels default,O1` (approved pluc, sidecar `--params`)
- exit: 0
- mechanical state: 38-row wire battery PASS (15 accept/accept, 23 reject/reject, 0 disclosed) at default and -O1
- diagnostic: contract CU-154-VESTING compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_spend/1 | clauses: 2

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`, one compile per deployment sidecar), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 42-row, 18 original accepts, 24 original rejects, 42 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-154-plutus-apps-use-case-vesting.log). Rows: 42 tested. Example accept row acc-before-both-relock-split-over-two-outputs; example reject row rej-before-both-one-native-short.
- Deployment sidecars: r36-batteries/CU-154.params.json (dates 1000/2000, tranche amounts 100000000 lovelace + 5 vest | 100000000 lovelace + 7 vest + 3 tok2), CU-154-alt.params.json (dates 100/200, amounts 10 lovelace + 1 vest + 2 tok2 | 20 lovelace).
- Interval semantics checked against the pinned PlutusLedgerApi V1 Interval.hs (contains, isEmpty, inclusiveLowerBound, inclusiveUpperBound).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseVesting | params: [ctx, tranche1Date, tranche2Date, owner] | body: [require-cardano; require-cardano; require-cardano; accept]
- lane w3d2: `pascard check` exit 0; `pascard compile --params r37-batteries/CU-154.params.json` exit 0 at default and -O1; value battery r37-batteries/CU-154.json CLAIM-VERIFIED FAITHFUL (37/37 rows: 15 accepts, 22 rejects; value leg and both tranche dates rendered over full multi-asset Values).
- (retired form, superseded w3d2) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) verdict battery pairs-2.json CU-154-plutus-apps-use-case-vesting: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3d2) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-154.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects). Disclosure: Stated subset: post-deadline full-release owner-claim path, exact vs source Vesting.hs:130-150 (remainingExpected 0 after both tranche dates, owner-signed). Fail-closed timing narrowing per CU-022 precedent: the early/partial-release path (continuing-value conservation remainingActual >= remainingExpected) is dropped, so source-admitted early full-cover spends are rejected (row reject-owner-early-narrowing). Validator params (tranches, owner) relocated to the spent datum (no value invented); tranche amounts uncompared (no arithmetic/Value form). See unit header + LIMITATIONS.md pascard section (lane l88 r27). SUPERSEDED by the r31 rebuild below (relocated-datum artifact shape).
- (retired form, superseded w3d2) lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1): r31 battery r31-batteries/CU-154.json verifies 11/11 rows at default and -O1 (4 accepts + 7 rejects), every row built in the original's wire shape (datum () = Constr 0 [], redeemer () = Constr 0 []) with instance dates 1000/2000 and owner from the deployment sidecar (r31-batteries/CU-154.params.json; compared tranche amounts 100 ADA each). Disclosure: gates exact in the fully-vested region; the value leg is a fail-closed time-gate approximation (row reject-partial-value-covered); any-redeemer difference disclosed (V2 decoder). See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The relocated keys `owner`/`tranche1Date`/`tranche2Date` are outside the installed VestingDatumV1 declared set {beneficiary, deadline}; the declared set has a single POSIXTime slot, so no field-name alignment can carry two distinct tranche fences (substituting `deadline` would silently re-write the policy), and the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.

## R4-P2 CU-154-plutus-apps-use-case-vesting provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the two-tranches-plus-owner bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-154-plutus-apps-use-case-vesting.cabol: lane `w1-cu-0154-cabol` -> `w1-cu-154-cabol`; CU-154-plutus-apps-use-case-vesting.clog: lane `w1-cu-0154-cardalog` -> `w1-cu-154-cardalog`; CU-154-plutus-apps-use-case-vesting.karda: lane `w1-cu-0154-karda` -> `w1-cu-154-karda`; CU-154-plutus-apps-use-case-vesting.pascard: lane `w1-cu-0154-pascard` -> `w1-cu-154-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
