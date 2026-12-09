# Verification — CU-205-donation

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU, default and -O1)-205
- exit: 0
- mechanical state: compiled clean at default and -O1; 54-row wire battery PASS with the approved pluc (20 accept/accept, 34 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-205-donation --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 54-row wire battery PASS at default and -O1 with dflt/O1 agreement (20 accept/accept-original, 34 reject-original, 0 gap)
- diagnostic: contract CU-205-DONATION compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: donation/1 | clauses: 8

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 48-row, 19 original accepts, 29 original rejects, 48 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-205-donation.log). Rows: 48 tested. Example accept row acc-spend-10-ada-order; example reject row rej-spend-merchant-short-by-one.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-205.json CLAIM-VERIFIED FAITHFUL (46/46 rows: 17 accepts e.g. acc-spend-10-ada-order, acc-spend-order-rounds-down, acc-refund-honest; 29 rejects e.g. rej-spend-no-admin-signature, rej-spend-merchant-over-by-one, rej-refund-no-refund-output; pinned pluc, default and -O1 agree; r37-batteries/CU-205.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: Donation | params: [Context] | body: [case]

- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-6.json CU-205: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts with 6 documented partial-twin flips (see pairs file allow_flip)).
- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-205.prefail value-proves the pre-r27 form fail-open (wrong-split and merchant-less spends pass the AtLeast subset); exact-amount/head-selection legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (117:15), no artifact. R27 battery CU-205.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
