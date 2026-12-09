# Verification — CU-051-encoins-core-aiken

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.cabol | Contract: CU-051-ENCOINS | Author: W3-CU-0051-CABOL

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-051.params.json) exit 0. Battery r37-batteries/CU-051.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 68 rows (24 accepts, 44 rejects, e.g. rows acc-m01-ledger-mode-signed-2-deposits-balanced and acc-l01-ledger-spend-mint-policy-redeemer-present accept, rows rej-m16-wallet-mode-signature-by-another-key and rej-m19-ledger-mode-produced-ada-short-by reject), default and -O1 agree on every row. Log: r37-batteries/CU-051.log.

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: EncoinsCoreAiken | params: [Context] | body: [require; require; accept]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-5.json CU-051: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-051.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted single and batch mints; the zero-key witness admits no signature); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (133:11), no artifact. R27 battery CU-051.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-051, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 68-row dual-verdict battery PASS with the approved pluc (24 accept/accept, 44 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check` and `karda compile --params r36-batteries/CU-051-encoins-core-aiken.params.json` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-051-encoins-core-aiken`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-051-encoins-core-aiken.json: 69 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (69 MATCH + 0 DIFFs: 24 original accepts, 45 original rejects), claim FAITHFUL. Rows are the 68 verdicts the sibling PasCard, AdaBasic and CardaLog lanes read from encoins.ak, plus one Rewarding-purpose reject.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite encoins.ak:168-170, cites, counts) via the unit verifier.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-051, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 68-row wire battery PASS with the approved pluc (24 accept/accept, 44 reject/reject, 0 disclosed)
- diagnostic: none

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("verifierPKH is instantiated as the disclosed deployment placeholder WS...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-051-encoins-core-aiken.abas: purpose `minting+spending` -> `minting/spending`; CU-051-encoins-core-aiken.cabol: purpose `minting+spending` -> `minting/spending`; CU-051-encoins-core-aiken.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-051-karda): locked rewrite — anyValidator with the Minting purpose cast for the primary mint endpoint (R3 blocker retired; own policy id from the ScriptInfo). Route: `dune exec karda -- check` exit 1 with the located `KARD-E2827 line 138 ... unknown TxInfo view `tx`mint`` (was exit 1, `karda vector: empty`). The recorded gap stays a gap: cond0's whole-mint read has no locked spelling; the redeemer side (KRD-15(4)), crypto/hash primitives (KARD-E2905 class), Value algebra, and the spend endpoint's redeemers/ScriptPurpose needs stand behind it. No placeholder invented.
