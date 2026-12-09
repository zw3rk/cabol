# Verification — CU-148-plutus-apps-use-case-pubkey

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-148, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 16-row wire battery PASS with the approved pluc (4 accept/accept, 12 reject/reject, 0 disclosed; Wave 3d-2 OPEN tag-shape)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-148-plutus-apps-use-case-pubkey` (approved pluc, default and -O1; sidecar CU-148-plutus-apps-use-case-pubkey.params.json via --params)
- exit: 0
- mechanical state: 16-row wire battery PASS (4 accept/accept, 12 reject/reject, 0 gap) at default and -O1
- diagnostic: contract CU-148-PUBKEY compiles clean at default and -O1; failures: 0

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: pubkey_spend/1 | clauses: 2

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 20-row, 8 original accepts, 12 original rejects, 20 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-148-plutus-apps-use-case-pubkey.log).

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse`/`check`/`compile` (default and -O1) all exit 0 on the artifact with `--params r37-batteries/CU-148.params.json`. Value battery r37-batteries/CU-148.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 7/7 rows match (2 accepts: rows accept-owner-signed, accept-owner-among-others; 5 rejects: rows reject-unsigned, reject-wrong-signer, reject-malformed-datum-tag1, rej-nonunit-redeemer-int, rej-nonunit-redeemer-constr1). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-148.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCasePubKey | params: [ctx, owner] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-148-plutus-apps-use-case-pubkey: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-148.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects). SUPERSEDED by the r31 rebuild below (relocated-datum artifact shape).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1): r31 battery r31-batteries/CU-148.json verifies 9/9 rows at default and -O1 (4 accepts + 5 rejects), every row built in the original's wire shape (datum () = Constr 0 [], redeemer () = Constr 0 []) with the instance owner from the deployment sidecar (r31-batteries/CU-148.params.json). Disclosure: owner-signature kernel exact vs PubKey.hs:38-39 with the parameter as a PAS-26 script parameter; source () datum as the empty UnitDatum record (malformed-datum twins rejected by both); any-redeemer difference disclosed (V2 decoder). See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## R4-P2 CU-148-plutus-apps-use-case-pubkey provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the key placeholder bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("typedValidator/wrap untyped-validator wrapping (:47-52) is compile-tim...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-148-plutus-apps-use-case-pubkey.abas: lane `pilot-cu-0148-adabasic` -> `pilot-cu-148-adabasic`; CU-148-plutus-apps-use-case-pubkey.cabol: lane `pilot-cu-0148-cabol` -> `pilot-cu-148-cabol`; CU-148-plutus-apps-use-case-pubkey.clog: lane `pilot-cu-0148-cardalog` -> `pilot-cu-148-cardalog`; CU-148-plutus-apps-use-case-pubkey.karda: lane `pilot-cu-0148-karda` -> `pilot-cu-148-karda`; CU-148-plutus-apps-use-case-pubkey.pascard: lane `pilot-cu-0148-pascard` -> `pilot-cu-148-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r39 provenance

- 2026-11-26 (lane 90 r39, review r38 N9, ADDENDUM 16): artifact rewritten to the review-r38 route probe (Spending-cast + constrTag datum/redeemer gates accept extra-field Constr 0 shapes exactly as the source's index-only () decode does, TH.hs:88-101). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 20-row original-shaped battery via pluc: 8 original accepts, 12 original rejects, 20 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at both levels. Header, LIMITATIONS.md karda + karda-r39 battery sections updated; ledger recounts from original verdicts. Claim: FAITHFUL.

## lane 90 r37 provenance

- 2026-11-25 (lane 90 r37, review r36 B4): no artifact change. Record corrected: the source's index-only () decode (TH.hs:88-101) accepts extra-field Constr 0 datums/redeemers, so the r36 battery's 2 source-accept rows are disclosed DIFFs, not matches. r37 battery carries the ORIGINAL's verdict in `expect`: 9 rows, 1 original accept, 8 original rejects, 7 MATCH + 2 disclosed DIFFs, 0 wrong-accepts at both levels. Header, LIMITATIONS.md karda + karda-r37 battery sections updated; ledger recounts from original verdicts. Claim: PARTIAL.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the spendingValidator form (datum decode rejected the ()-shaped source datum, prior RECORDED-GAP) to the anyValidator + Spending-cast + on[redeemer] dispatch form (Unit Constr 0 [] arm with the exact () datum gate and the deployment-key instance literal; other arm rejects). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 9-row original-shaped battery via pluc: 7 MATCH + 2 disclosed source-accept/artifact-reject decoder-leniency rows at both levels, 0 wrong-accepts. LIMITATIONS.md karda section and battery section updated; header banner rewritten. Claim: PARTIAL (decoder-leniency corner disclosed).
