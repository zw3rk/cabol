# Verification — CU-203-nft-multisig

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-203-nft-multisig` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 21-row wire battery PASS (4 accept/accept, 17 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-203-NFT-MULTISIG compiles clean at default and -O1 with the params sidecar applied

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (with sidecar r37-batteries/CU-203.params.json); value battery r37-batteries/CU-203.json CLAIM-VERIFIED FAITHFUL (19/19 rows: 4 accepts, 15 rejects; pinned pluc, default and -O1 agree; r37-batteries/CU-203.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: NftMultisig | uses: [PlutusV3] | statements: 10
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-5.json CU-203: BASE-vs-HEAD agree (pinned pluc, default and -O1, 12 contexts).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-203.prefail value-proves the pre-r27 form fail-open (single-token mint of another name passes NFT1; asset identity inexpressible PAS-15(12)); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (93:11), no artifact. R27 battery CU-203.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact> --params <sidecar>` (battery CU-203, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 13-row wire battery PASS with the approved pluc (2 accept/accept, 11 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## karda

- Wave 3d (open-world re-expression): `PlutusV3.minting[Unit; nft]` with the exact-one-mint leg (index.tsx:188), the anchor-output leg (index.tsx:189-191) and the three signature legs (index.tsx:192-194).
- Net acceptance relation: the decision is the template's own, leg by leg. 9-row constructed original-shaped battery, 1 original accept, 8 original rejects, 9 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d battery: 9-row, 1 original accept, 8 original rejects, 9 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-203-nft-multisig.log).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: nft_multisig_mint/1 | clauses: 2

## R1 C1 provenance

- INSPECT target `TX-INPUT` is a reserved word (src/parser/lexer.mll:300): declared inputs field renamed `TX-INPUTS` with `FIELD-INDEX INPUTS` (CBL-11/GAP-M9), census spelled as the FC04 canonical `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (GAP-H8 outRef projection) — authorising-UTxO semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 CU-203-nft-multisig provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the BUYER/SELLER bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Source compile-time parameters BUYER/SELLER PKHs (index.tsx:173-174) h...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): SELECT UTXO-REFERENCE literal pins the disclosed all-zero txid + index 0 instantiation stand-in (banner updated); the TO_BE_FILLED_BY_COMPILER spelling is refused (slot needs hash#index) and the source carries no fixed value (wallet-picked at runtime, index.tsx 170-172; upstream file hash-verified). Same stand-in as the unit's pascard artifact; deployment re-pins. LIMITATIONS.md cabol bullet refreshed. Artifact now compiles at -O 1.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-203-karda): locked rewrite — anyValidator with the Minting purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2801 line 104 ... expected the token name string in the mint view` (was exit 1, `karda vector: empty`). Census legs stated as code; ADMIN now a spellable 0x literal (unchecked behind the refusal); FUNDING E2827 and BUYER/SELLER E2821 stand behind it. State stays recorded-gap.
