# Verification — CU-017-cardano-foundation-template-escrow-aiken

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-017, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 55-row wire battery PASS with the approved pluc (15 accept/accept, 40 reject/reject, 0 disclosed; Wave 3d-2 BundleStrict gate)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-017-cardano-foundation-template-escrow-aiken --compile-timeout 1200` (approved pluc)
- exit: 0
- mechanical state: 55-row wire battery PASS (15 accept/accept, 40 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-017-ESCROW compiles clean at default and -O1 (slow compile, minutes on a loaded host: inline PERFORM expansion)

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-017, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 79-row wire battery PASS with the approved pluc (24 accept/accept, 54 reject/reject, 1 disclosed)

## karda

- Wave 3d-3 (FAITHFUL, 2026-12-09): `karda check` exit 0; `karda compile` exit 0 at default and -O1. Battery r36-batteries/CU-017: 131 rows, 41 original accepts, 90 original rejects, all 131 MATCH with 0 disclosed DIFFs at default and -O1 under the pinned pluc, covering every accept path of the three arms and each guard leg flipped alone, the from_asset_list name-order corners and the off-wire datum and redeemer rows (r36-batteries/CU-017-cardano-foundation-template-escrow-aiken.log).
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- (retired form, superseded w3d3) Wave 3d-2 battery of the earlier form: CancelTrade on Initiation decided with the spent input by out ref and full-address isolation; the valid deposit, the two ActiveEscrow unwinds and the crossed settlement were disclosed fail-closed DIFFs.

## pascard

- (superseded w3d3) lane w3d2 (PARTIAL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-017.json CLAIM-VERIFIED PARTIAL (67 rows: 18 accepts and 48 rejects match, 1 disclosed divergence row div-deposit-unsorted-asset-names; pinned pluc, default and -O1 agree; r37-batteries/CU-017.log).
- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1; `python3 -I scripts/test/pascard/run_battery.py corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-017.json` (pinned pluc, frozen compiler) RESULT: CLAIM-VERIFIED FAITHFUL, log r37-batteries/CU-017.log: 97 rows, 31 accepts and 66 rejects match the source, zero disclosed-difference rows (the host load average was about 90 during this run, so the compile timeout of the runner was raised from 300 s to 3000 s in a scratch copy of run_battery.py, nothing else changed; at about 30-37 s of compiler CPU the compile needs well under 300 s on an idle host). Asset-name order: row div-deposit-unsorted-asset-names now rejects, rows acc-deposit-ascending-asset-names and acc-deposit-prefix-name-shorter-first accept, rows rej-deposit-unsorted-in-second-policy and rej-complete-initiator-bundle-unsorted reject.
- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateEscrow | uses: [PlutusV3] | types: 9 | routines: 8 | statements: 36
- (superseded w3d2) lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1. Live battery r37-batteries/CU-017.json: CLAIM-VERIFIED PARTIAL, 12 rows through the pinned pluc at both levels (3 accepts matched, e.g. row acc-cancel-initiation-signed; 6 rejects matched, e.g. row rej-cancel-initiation-unsigned; rows FAILCLOSED-cancel-active-unrendered, FAILCLOSED-complete-trade-unrendered and FAILCLOSED-cancel-second-script-input are the disclosed fail-closed differences, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27 (RECORDED GAP): r27 battery CU-017.json refused and r27 battery CU-017.prefail.json keeps the retired-form proof against r27-batteries/CU-017.prefail.pascard.

## R1 K3 provenance

- CU-017-cardano-foundation-template-escrow-aiken.karda: combinator datum reference retargeted EscrowDatumV1.EscrowDatum -> EscrowDatumV1.initiation (the module's declared tag-0 record of the initiation/active_escrow sum; no single-tag spelling exists for the sum); policy reads no datum field and admits nothing, so the decode narrowing never changes acceptance; combinator comment updated; karda check now exits 0 (was KARD-E2830 at line 63).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-017-cardano-foundation-template-escrow-aiken.abas: lane `pilot-cu-0017-adabasic` -> `pilot-cu-017-adabasic`; CU-017-cardano-foundation-template-escrow-aiken.cabol: lane `pilot-cu-0017-cabol` -> `pilot-cu-017-cabol`; CU-017-cardano-foundation-template-escrow-aiken.clog: lane `pilot-cu-0017-cardalog` -> `pilot-cu-017-cardalog`; CU-017-cardano-foundation-template-escrow-aiken.karda: lane `pilot-cu-0017-karda` -> `pilot-cu-017-karda`; CU-017-cardano-foundation-template-escrow-aiken.pascard: lane `pilot-cu-0017-pascard` -> `pilot-cu-017-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
