# Verification — CU-038-cardano-foundation-template-upgradable-p

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-038, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 32-row wire battery PASS with the approved pluc (6 accept/accept, 26 reject/reject, 0 disclosed; Wave 3d-3)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.cabol | Contract: CU-038-UPGRADABLE-PROXY | Author: W1-CU-0038-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: proxy_spend/1 | clauses: 4

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda` exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 44-row, 14 original accepts, 30 original rejects, 44 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-038-cardano-foundation-template-upgradable-p.log).
- (retired form, superseded w3d3c2) The prior located refusal was KARD-E1008 on the retired v0.1.0 artifact; that route is gone.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-038.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 46 rows (14 accepts, 32 rejects, e.g. rows acc-call-valid and acc-upgrade-valid and acc-call-extra-withdrawal and acc-upgrade-same-logic accept, rows rej-call-no-withdrawal and rej-upgrade-unsigned and rej-call-value-more and rej-call-two-proxy-inputs reject), default and -O1 agree on every row. Log: r37-batteries/CU-038.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplateUpgradableProxy | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-038: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-038.prefail value-proves the r22 form wrong at default and -O1 (1 accept-of-reject row plus 1 reject-of-accept row on delegated Calls); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (91:29), no artifact. R27 battery CU-038.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` datum read `datum`owner` renamed to the imported record's declared field `datum`script_owner` (same position-1 PubKeyHash slot; the installed ProxyDatumV1 record is the mined CU-037 canonical whose recorded alternate names this position `owner`) — fixes KARD-E2826 at line 93; banner module paragraph updated to describe the installed record truthfully; `karda check` now exits 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-038-cardano-foundation-template-upgradable-p.cabol: lane `w1-cu-0038-cabol` -> `w1-cu-038-cabol`; CU-038-cardano-foundation-template-upgradable-p.clog: lane `w1-cu-0038-cardalog` -> `w1-cu-038-cardalog`; CU-038-cardano-foundation-template-upgradable-p.karda: lane `w1-cu-0038-karda` -> `w1-cu-038-karda`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
