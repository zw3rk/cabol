# Verification — CU-092-mesh-gift-card

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol | Contract: CU-092-MESH-GIFT-CARD | Author: W3-CU-0092-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MeshGiftCard | params: [Context] | body: [case]
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-5.json CU-092: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).

- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-092.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted correct mints and burns; the token-name pin is inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (136:15), no artifact. R27 battery CU-092.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (with the sidecar r37-batteries/CU-092.params.json); value battery r37-batteries/CU-092.json CLAIM-VERIFIED FAITHFUL (29/29 rows: 10 accepts, 19 rejects; rows acc-mint-honest, acc-burn-honest and acc-redeem-honest pin the three accepting arms, default and -O1 agree under the pinned pluc); the r27 refusal and prefail batteries are retired history.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact> --params <sidecar>` (battery CU-092, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 17-row wire battery PASS with the approved pluc (5 accept/accept, 12 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen Wave 3d-3 continuation 2 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 29-row, 10 original accepts, 19 original rejects, 29 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-092-mesh-gift-card.log). Rows: 29 tested. Example accept row acc-redeem-honest; example reject row rej-mint-two-names.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: redeem/1 | clauses: 1

## R1 C1 provenance

- INSPECT target `TX-INPUT` is a reserved word (src/parser/lexer.mll:300) and can never head an INSPECT: the declared inputs field is renamed `TX-INPUTS` and pinned to the V3 field with `FIELD-INDEX INPUTS` (CBL-11/GAP-M9), so the one-shot consumption census spells the FC04 canonical form `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (outRef-projection lowering per resolved GAP-H8) — census semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("token_name validator parameter relocated to WS-CARD-NAME PIC X(32) VAL...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.
- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("utxo_ref validator parameter resolves in the SELECT ... UTXO-REFERENCE...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-092-mesh-gift-card.cabol: purpose `minting+spending` -> `minting/spending`; CU-092-mesh-gift-card.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): SELECT UTXO-REFERENCE literal pins the disclosed all-zero txid + index 0 instantiation stand-in (banner updated); the TO_BE_FILLED_BY_COMPILER spelling is refused (slot needs hash#index) and the source carries no fixed value (validator parameter, oneshot.ak 30; upstream file hash-verified). Same stand-in as the unit's pascard artifact; deployment re-pins. LIMITATIONS.md cabol bullets refreshed. Artifact now compiles at -O 1.
