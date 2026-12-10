# Verification — CU-143-plutus-apps-use-case-governance

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-143-plutus-apps-use-case-governance` (compile default and -O1 with --params, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 17 per level (5 ACCEPT, 10 wire REJECT, 1 gap, 1 purpose), expect_cabol == expect_original on every row
- uplc sha256 default: 0d36460d3a79168369fdfe8862d44599af6ca8bd72ccea07a275440cb41e8443
- uplc sha256 -O1: 1483c0b29c5c379f8b97e691a4ed3d58d3338a724e63042297eda7a28f2a8055
- sidecar: CU-143-plutus-apps-use-case-governance.params.json (REQUIRED-VOTES = 2)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen pascard_main.exe); value battery r37-batteries/CU-143.json CLAIM-VERIFIED FAITHFUL (100/100 rows, pinned pluc at default and -O1: 33 accepts e.g. acc-mint-two-holders, acc-addvote-existing-name-replaced-in-place, acc-finish-threshold-met-law-replaced; 67 rejects e.g. rej-mint-duplicate-name-minted-once, rej-addvote-upper-closed-4999, rej-finish-threshold-met-law-kept, rej-check-in-voting-state; r37-batteries/CU-143.log), sidecar r37-batteries/CU-143.params.json.

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlutusAppsUseCaseGovernance | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-143: BASE-vs-HEAD agree (pinned pluc, default and -O1, 19 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-143.prefail value-proves the pre-r27 form vacuous fail-closed (corpus form rejects every source-accepted transition); transition legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (158:15), no artifact. R27 battery CU-143.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [--params sidecar] [-O 1] <artifact>` (battery CU-143, default and -O1)
- exit: 0
- mechanical state: 69-row wire battery PASS with the approved pluc at default and -O1 (22 accept/accept, 47 reject/reject, 0 disclosed)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, sidecar `r36-batteries/CU-143-plutus-apps-use-case-governance.params.json`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-143-plutus-apps-use-case-governance`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-143-plutus-apps-use-case-governance.json: 108 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (108 MATCH + 0 DIFFs: 36 original accepts, 72 original rejects), claim FAITHFUL.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite Governance.hs:96-102, cites, counts) via the unit verifier.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-143, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 69-row wire battery PASS with the approved pluc (22 accept/accept, 47 reject/reject, 0 disclosed)

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
