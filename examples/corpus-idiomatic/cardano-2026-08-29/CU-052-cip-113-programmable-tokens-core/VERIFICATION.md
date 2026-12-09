# Verification — CU-052-cip-113-programmable-tokens-core

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-052-cip-113-programmable-tokens-core --compile-timeout 1200` (approved pluc)
- exit: 0
- mechanical state: 100-row wire battery PASS (24 accept/accept, 76 reject/reject, 0 disclosed) at default and -O1, 200 result rows, `failures: 0`
- diagnostic: contract CU-052-CIP-113-ISSUANCE-MINT compiles at default and -O1 with the params sidecar (about 3 minutes at default on a loaded host)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-052.params.json) exit 0. Battery r37-batteries/CU-052.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 100 rows (24 accepts, 76 rejects, e.g. rows acc-o01-outputindex-node-0-plb-output-holds and acc-d01-delegate-withdraw-transfer-with-tokenexists-0 accept, rows rej-o02-outputindex-no-withdrawal-all and rej-d13-delegate-malformed-proof-constr-2-in reject), default and -O1 agree on every row. Log: r37-batteries/CU-052.log.

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: Cip113ProgrammableTokensCore | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-052: BASE-vs-HEAD agree (pinned pluc, default and -O1, 13 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-052.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted genuine and delegated issuances; the zero-key witness admits no signature); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (122:15), no artifact. R27 battery CU-052.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1, `--params` sidecar)
- exit: 0
- mechanical state: compiled (FAITHFUL)
- diagnostic: none. 100-row battery at default and -O1: 24 accept/accept, 76 reject/reject, 0 disclosed, dflt/o1 agree.

## karda

- command: `karda check` and `karda compile --params r36-batteries/CU-052-cip-113-programmable-tokens-core.params.json` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-052-cip-113-programmable-tokens-core`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-052-cip-113-programmable-tokens-core.json: 100 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (100 MATCH + 0 DIFFs: 24 original accepts, 76 original rejects), claim FAITHFUL. Rows are the 100 verdicts of the sibling PasCard and CardaLog lanes.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, cites, counts) via the unit verifier.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-052, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 100-row wire battery PASS with the approved pluc (24 accept/accept, 76 reject/reject, 0 disclosed)
- diagnostic: none

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
