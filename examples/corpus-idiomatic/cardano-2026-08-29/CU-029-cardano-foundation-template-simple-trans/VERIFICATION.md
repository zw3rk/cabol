# Verification — CU-029-cardano-foundation-template-simple-trans

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-029, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 18-row wire battery PASS with the approved pluc (9 accept/accept, 9 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-029-cardano-foundation-template-simple-trans` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 12-row wire battery PASS (8 accept/accept, 4 reject/reject, 0 disclosed), 24 runner rows at default and -O1, failures 0
- diagnostic: contract CU-029-SIMPLE-TRANSFER compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: simple_transfer/1 | clauses: 2

## karda

- Wave 3d-2 (open-world re-expression): `PlutusV3.spending[`data; isReceiver]` with the receiver key as a 0x instance literal and the membership fold `(tx.sigs ? receiver) < #tx.sigs` over the signatories (simple-transfer.ak:11). No datum codec is stated, the redeemer codec is `data, the source ignores both (simple-transfer.ak:10).
- Net acceptance relation: the decision is the source's own receiver-signature gate. 19-row original-shaped battery, 12 original accepts, 7 original rejects, 19 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-2 battery: 19-row, 12 original accepts, 7 original rejects, 19 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-029-cardano-foundation-template-simple-trans.log).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateSimpleTransfer | params: [Context] | body: [require; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-029-cardano-foundation-template-simple-trans: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).

- (retired form, superseded r32) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-029.prefail value-proves the r22 fail-open (1 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E005] (47:47), no artifact. R27 battery CU-029.json: CLAIM-VERIFIED RECORDED-GAP.
- lane l88 r32 (FAITHFUL, ADDENDUM 16, review r31 B1): the parameter spelled `receiver: PaymentKeyHash` compiles; r32 battery r32-batteries/CU-029.json verifies 8/8 original-shaped rows at default and -O1 with the pinned pluc (4 accepts + 4 rejects: signed spends with no/unit/arbitrary datum and bounded range; unsigned, wrong-signer, attacker-datum, and mint-purpose rejects). `pascard parse` and `pascard check` exit 0 (params [ctx, receiver]). No dropped or narrowed leg (every leg is named by a battery row: acc-receiver-signed-unitdatum, acc-receiver-signed-nodatum, acc-receiver-among-signers-anydatum, acc-receiver-signed-bounded-range, rej-unsigned, rej-wrong-signer, rej-attacker-datum-names-signer, rej-mint-purpose-twin); the superseded r27 refusal and fail-open history stays recorded above.

## R4-P2 CU-029-cardano-foundation-template-simple-trans provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the receiver 56-zero placeholder bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameterization is a recorded capability gap (CBL-25/CBL-26...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-029-cardano-foundation-template-simple-trans.abas: lane `pilot-cu-0029-adabasic` -> `pilot-cu-029-adabasic`; CU-029-cardano-foundation-template-simple-trans.cabol: lane `pilot-cu-0029-cabol` -> `pilot-cu-029-cabol`; CU-029-cardano-foundation-template-simple-trans.clog: lane `pilot-cu-0029-cardalog` -> `pilot-cu-029-cardalog`; CU-029-cardano-foundation-template-simple-trans.karda: lane `pilot-cu-0029-karda` -> `pilot-cu-029-karda`; CU-029-cardano-foundation-template-simple-trans.pascard: lane `pilot-cu-0029-pascard` -> `pilot-cu-029-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): RECEIVER placeholder re-spelled `VALUE SPACES` per CBL-30(3) (banner updated); the 24-byte TO_BE_FILLED_BY_COMPILER literal was refused as narrower than PIC X(28), and the per-instance 28 bytes do not occur in the source template (banner). LIMITATIONS.md cabol bullet refreshed. Artifact now compiles at -O 1.

## lane 90 r37 provenance

- lane 90 r37 (review r36 B4): r37 battery carries the ORIGINAL's verdict in `expect`: 10 rows, 7 original accepts, 3 original rejects, all MATCH except disclosed DIFFs (receiver-gated exact; 3 disclosed DIFFs (no-datum, Int datum, extra-field datum, source reads receiver only, fail-closed)), 0 wrong-accepts at both levels.
