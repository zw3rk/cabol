# Verification — CU-040-cardano-foundation-template-vault-scalus

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-040, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 37-row dual-verdict battery PASS with the approved pluc (8 accept/accept, 29 reject/reject, 0 disclosed; Wave 3d-2 raw validity bounds)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol | Contract: CU-040-VAULT | Author: W1-CU-0040-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/default/src/cardalog/cardalog_main.exe)
- exit: 0
- mechanical state: accepted-locked-check (locked module surface, CLG-21; CLG-11 aggregates route-carried since the L2A landing, residual-closure 2026-10-05; lowering remains accepted-pending-route per A6)
- manifest: entry vault_spend/1, clauses 6, aggregates [count over tx_output/2 at 146:5, sum over tx_output/2 at 148:5]

## karda

- command: `karda check <artifact>` (built exe _build/default/src/karda/karda_main.exe)
- exit: 0
- Wave 3a battery: 74-row, 23 original accepts, 51 original rejects, 68 MATCH + 6 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-040-cardano-foundation-template-vault-scalus.log).

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-040.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 74 rows (23 accepts, 51 rejects, e.g. rows deposit-valid and init-valid and fin-valid and cancel-valid accept, rows deposit-with-token and init-owner-unsigned and fin-no-owner-output and cancel-owner-signs-only reject), default and -O1 agree on every row. Log: r37-batteries/CU-040.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplateVaultScalus | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-4.json CU-040: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-040.prefail value-proves the r22 fail-open (2 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (108:15), no artifact. R27 battery CU-040.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 L2A provenance

- CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog: header provenance lines updated — the CLG-11 aggregate forms (count/2, sum/3) are route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05); the stale pre-landing "pending-route" claims were corrected. Clause bodies unchanged. Route: `cardalog check` exit 0.
- LIMITATIONS.md: cardalog-section gap bullets updated — the CLG-11 aggregate (and locked-surface route) claims now record the route-carried status from the L2A landing; historical lane-uncertainty paragraphs left as written.
- VERIFICATION.md: cardalog section re-gated at the L2A HEAD (exit 0, manifest recorded); prior parse-rejected-route-prelock state superseded.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Own-script-hash placeholder (WS-OWN-HASH, CBL-30(3) TO_BE_FILLED_BY_CO...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-040-cardano-foundation-template-vault-scalus.abas: lane `w1-cu-0040-adabasic` -> `w1-cu-040-adabasic`; CU-040-cardano-foundation-template-vault-scalus.cabol: lane `w1-cu-0040-cabol` -> `w1-cu-040-cabol`; CU-040-cardano-foundation-template-vault-scalus.clog: lane `w1-cu-0040-cardalog` -> `w1-cu-040-cardalog`; CU-040-cardano-foundation-template-vault-scalus.karda: lane `w1-cu-0040-karda` -> `w1-cu-040-karda`; CU-040-cardano-foundation-template-vault-scalus.pascard: lane `w1-cu-0040-pascard` -> `w1-cu-040-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
