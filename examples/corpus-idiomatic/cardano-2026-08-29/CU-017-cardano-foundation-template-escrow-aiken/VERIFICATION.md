# Verification — CU-017-cardano-foundation-template-escrow-aiken

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-017, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 55-row wire battery PASS with the approved pluc (15 accept/accept, 39 reject/reject, 1 disclosed fail-open: zero-quantity bundle entry)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol | Contract: CU-017-ESCROW | Author: PILOT-CU-0017-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: escrow/1 | clauses: 9

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 34-row, 10 original accepts, 24 original rejects, 29 MATCH + 5 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-017-cardano-foundation-template-escrow-aiken.log).

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateEscrow | uses: [PlutusV3]
- lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1. Live battery r37-batteries/CU-017.json: CLAIM-VERIFIED PARTIAL, 12 rows through the pinned pluc at both levels (3 accepts matched, e.g. row acc-cancel-initiation-signed; 6 rejects matched, e.g. row rej-cancel-initiation-unsigned; rows FAILCLOSED-cancel-active-unrendered, FAILCLOSED-complete-trade-unrendered and FAILCLOSED-cancel-second-script-input are the disclosed fail-closed differences, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27 (RECORDED GAP): r27 battery CU-017.json refused and r27 battery CU-017.prefail.json keeps the retired-form proof against r27-batteries/CU-017.prefail.pascard.

## R1 K3 provenance

- CU-017-cardano-foundation-template-escrow-aiken.karda: combinator datum reference retargeted EscrowDatumV1.EscrowDatum -> EscrowDatumV1.initiation (the module's declared tag-0 record of the initiation/active_escrow sum; no single-tag spelling exists for the sum); policy reads no datum field and admits nothing, so the decode narrowing never changes acceptance; combinator comment updated; karda check now exits 0 (was KARD-E2830 at line 63).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-017-cardano-foundation-template-escrow-aiken.abas: lane `pilot-cu-0017-adabasic` -> `pilot-cu-017-adabasic`; CU-017-cardano-foundation-template-escrow-aiken.cabol: lane `pilot-cu-0017-cabol` -> `pilot-cu-017-cabol`; CU-017-cardano-foundation-template-escrow-aiken.clog: lane `pilot-cu-0017-cardalog` -> `pilot-cu-017-cardalog`; CU-017-cardano-foundation-template-escrow-aiken.karda: lane `pilot-cu-0017-karda` -> `pilot-cu-017-karda`; CU-017-cardano-foundation-template-escrow-aiken.pascard: lane `pilot-cu-0017-pascard` -> `pilot-cu-017-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
