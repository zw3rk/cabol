# Verification — CU-037-cardano-foundation-template-upgradable-p

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-037, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 54-row wire battery PASS with the approved pluc (12 accept/accept, 42 reject/reject, 0 disclosed; Wave 3d-3)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-037-cardano-foundation-template-upgradable-p --workdir <workdir>` (compiles with `--params` from the unit sidecar at default -O3 and -O1; approved pluc)
- exit: 0 (`rows: 108 failures: 0`)
- mechanical state: 54-row original-wire battery PASS (12 accept/accept, 42 reject/reject, 0 disclosed gap) at default and -O1, expect_cabol == expect_original on every row
- diagnostic: contract CU-037-UPGRADABLE-PROXY compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: proxy_spend/1 | clauses: 4

## karda

- Wave 3d-3 (FAITHFUL, 2026-12-09): `karda check` exit 0; `karda compile --params` exit 0 at default and -O1. Battery r36-batteries/CU-037 (params sidecar r36-batteries/CU-037-cardano-foundation-template-upgradable-p.params.json): 102 rows, 33 original accepts, 69 original rejects, all 102 MATCH with 0 disclosed DIFFs at default and -O1 under the pinned pluc, covering INIT, MINT, UPDATE and SPEND (each accept path and each guard leg flipped alone), the state-token name derivation, first-match output and reference-input scans, withdrawal credential kinds, malformed datums and redeemers, and the non-spending/non-minting purposes (r36-batteries/CU-037-cardano-foundation-template-upgradable-p.log).

- (retired form, superseded w3d3) command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- (retired form, superseded w3d3) exit: 1 (check), 1 (compile default), 1 (compile -O1)
- (retired form, superseded w3d3) mechanical state: refused-located-gap
- (retired form, superseded w3d3) diagnostic: KARD-E2905 line 123, column 5-line 123, column 30: unknown function `UpdateRotatesProxyPointer`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1, with the params sidecar r37-batteries/CU-037.params.json) exit 0. Battery r37-batteries/CU-037.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 102 rows (33 accepts, 69 rejects, e.g. rows init-valid and mint-valid and upd-valid and spend-valid accept, rows init-owner-unsigned and mint-no-withdrawal and upd-input-not-state-utxo and spend-state-utxo reject), default and -O1 agree on every row. Log: r37-batteries/CU-037.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplateUpgradableProxy | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-037: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-037.prefail value-proves the r22 fail-open (anchor-less owner-signed UPDATE accepted at default and -O1, rejected by the source); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located `[PASC-EP-E011] conflicting purpose casts` (104:3), no artifact. R27 battery CU-037.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-037-cardano-foundation-template-upgradable-p.cabol: purpose `minting+spending` -> `minting/spending`, lane `w1-cu-0037-cabol` -> `w1-cu-037-cabol`; CU-037-cardano-foundation-template-upgradable-p.clog: purpose `minting+spending` -> `minting/spending`; CU-037-cardano-foundation-template-upgradable-p.karda: lane `w1-cu-0037-karda` -> `w1-cu-037-karda`; CU-037-cardano-foundation-template-upgradable-p.pascard: lane `w1-cu-0037-pascard` -> `w1-cu-037-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
