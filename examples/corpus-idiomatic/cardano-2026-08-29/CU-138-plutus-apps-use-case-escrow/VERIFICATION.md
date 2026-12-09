# Verification — CU-138-plutus-apps-use-case-escrow

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery CU-138, default and -O1)
- exit: 0
- mechanical state: 44-row wire battery PASS with the approved pluc at default and -O1 (16 accept/accept, 28 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] at CU-138-plutus-apps-use-case-escrow.abas:19:13

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-138-plutus-apps-use-case-escrow --levels default,O1` (approved pluc; validator parameters from CU-138-plutus-apps-use-case-escrow.params.json)
- exit: 0
- mechanical state: 44-row wire battery PASS (15 accept/accept, 29 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-138-ESCROW compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: escrow_spend/1 | clauses: 6

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, sidecar `r36-batteries/CU-138-plutus-apps-use-case-escrow.params.json`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-138-plutus-apps-use-case-escrow`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-138-plutus-apps-use-case-escrow.json: 53 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (53 MATCH + 0 DIFFs: 20 original accepts, 33 original rejects), claim FAITHFUL. Rows reuse the Wave 3d-3 PasCard original-shaped arguments (r37-batteries/CU-138.json).
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite Escrow.hs:179-180, cites, counts) via the unit verifier.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen pascard_main.exe); value battery r37-batteries/CU-138.json CLAIM-VERIFIED FAITHFUL (53/53 rows, pinned pluc at default and -O1: 20 accepts e.g. acc-redeem-all-targets-met-upper-closed-1999, acc-refund-lower-open-1999; 33 rejects e.g. rej-redeem-upper-closed-2000, rej-redeem-script-target-two-outputs, rej-refund-unsigned; r37-batteries/CU-138.log), sidecar r37-batteries/CU-138.params.json.

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlutusAppsUseCaseEscrow | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-4.json CU-138: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-138.prefail value-proves the pre-r27 form fail-open (late redeem accepts on payment alone); deadline/target legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (86:15), no artifact. R27 battery CU-138.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K3 provenance

- CU-138-plutus-apps-use-case-escrow.karda: import swapped EscrowDatumV1 -> EscrowContributorDatumV1 and reference retargeted to EscrowContributorDatumV1.escrow_contributor_datum (the module declaring exactly the documented CU-148 relocation shape: tag 0, single contributor PubKeyHash field; EscrowDatumV1 declares the CU-017 initiation/active_escrow sum); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph and policy comment updated; karda check now exits 0 (was KARD-E2830 at line 146).

## R4-P2 CU-138-plutus-apps-use-case-escrow provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the escrowDeadline bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters (escrowDeadline + target list) relocate to WORKIN...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
