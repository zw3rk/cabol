# Verification — CU-111-opshin-example-simple-script

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyOpshinSimpleScript | target: PlutusV3 | validators: 1 | validator 1: SimpleScript (purpose: SPENDING, body items: 1)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol | Contract: CU-111-SIMPLE-SCRIPT | Author: W1-CU-111-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: validate_script/1 | clauses: 2

## karda

## karda

- command: `karda compile <artifact> -o <artifact>.uplc` (executed via _build/install/default/bin/karda) and
  `karda compile <artifact> -O 1 -o <artifact>.o1.uplc`
- exit: 0 at default and -O 1
- mechanical state: parsed-clean
- diagnostic: stamp=[RESIDUAL-SC] ok (warnings: BE-UPLC-STRUCT-W informational only)
- lane 90 r36: full 16-row original-wire battery run through the pinned pluc at both levels (spec.json +
  verdict.md in T/l90-karda/r36/CU-111-opshin-example-simple-script/): all rows hold as specified; 0
  undisclosed wrong-accepts (RELOC relocation disclosed; after-open-at confined to the ledger-unreachable shape).
## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: OpshinExampleSimpleScript | params: [Context] | body: [require; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-111-opshin-example-simple-script: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).

## R4-P2 CU-111-opshin-example-simple-script provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the validator-parameter bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: script-tree-parameter bullet sharpened — split verdict: tree-shape parameter stays structure-valued (SUB-PARAM-1 DATA ONLY, CC-0238 posture), the leaf's signer value is exactly the PAS-26 shape (PaymentKeyHash through SignedBy, probe-measured). Artifact bytes NOT touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-111-opshin-example-simple-script.abas: lane `w1-cu-0111-adabasic` -> `w1-cu-111-adabasic`; CU-111-opshin-example-simple-script.clog: lane `w1-cu-0111-cardalog` -> `w1-cu-111-cardalog`; CU-111-opshin-example-simple-script.karda: lane `w1-cu-0111-karda` -> `w1-cu-111-karda`; CU-111-opshin-example-simple-script.pascard: lane `w1-cu-0111-pascard` -> `w1-cu-111-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r37 provenance

- lane 90 r37 (review r36 B4): r37 battery carries the ORIGINAL's verdict in `expect`: 20 rows, 9 original accepts, 11 original rejects, all MATCH except disclosed DIFFs, 0 ledger-reachable wrong-accepts at both levels.
