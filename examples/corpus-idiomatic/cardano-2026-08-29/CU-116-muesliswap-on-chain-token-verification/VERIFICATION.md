# Verification — CU-116-muesliswap-on-chain-token-verification

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-116-muesliswap-on-chain-token-verification --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 39-row wire battery PASS (16 accept/accept, 23 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-116-TOKEN-TRUST compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-116.json CLAIM-VERIFIED FAITHFUL (39/39 rows: 16 accepts e.g. acc-mint-token-to-own-address-signer-signs, acc-spend-continue-with-successor, acc-spend-hash-datum-successor; 23 rejects e.g. rej-mint-token-sent-elsewhere, rej-spend-datum-signer-absent, rej-rewarding-purpose; pinned pluc, default and -O1 agree; r37-batteries/CU-116.log).
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: MuesliswapOnChainTokenVerification | params: [Context] | body: [require; accept]
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-116-muesliswap-on-chain-token-verification: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-116.prefail value-proves the pre-r27 form vacuous (fail-closed nobody rejects every source-shaped input incl source-accepts); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (118:11), no artifact. R27 battery CU-116.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-116, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 39-row wire battery PASS with the approved pluc (16 accept/accept, 23 reject/reject, 0 disclosed; Wave 3d-3 MULTI re-expression, unpinned cip68/util helpers modelled)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-116-muesliswap-on-chain-token-verification`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-116-muesliswap-on-chain-token-verification.json: 39 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (39 MATCH + 0 DIFFs: 16 original accepts, 23 original rejects), claim FAITHFUL. Rows reuse the PasCard w3d3 contexts after a spot check against token_trust.py.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, cites, counts) via the unit verifier. Known checker limit: the wire cite token_trust.py:5-9 derives no shapes (the Registration class has no CONSTR_ID and a non-primitive Token field, whose OpShin default constructor id is not derivable from the fetched bytes), so the checker reports that one battery line for this unit.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: token_trust/1 | clauses: 1

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-116-muesliswap-on-chain-token-verification.cabol: purpose `minting+spending` -> `minting/spending`; CU-116-muesliswap-on-chain-token-verification.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
