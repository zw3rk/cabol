# Verification — CU-227-scalus-starter-hello-cardano

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-227-scalus-starter-hello-cardano --levels default,O1` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 26-row wire battery PASS (11 accept/accept, 15 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-227-SCALUS-HELLO-CARDANO compiles clean at default and -O1 with the params sidecar applied

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: ScalusStarterHelloCardano | params: [Context] | body: [require; require; accept]
- lane w3d2: `pascard check` exit 0; `pascard compile --params r37-batteries/CU-227.params.json` exit 0 at default and -O1; value battery r37-batteries/CU-227.json CLAIM-VERIFIED FAITHFUL (24/24 rows: 10 accepts, 14 rejects; D1 and D2 retired, admin and token name are typed params).
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-5.json CU-227: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-227.prefail value-proves the pre-r27 form fail-open mint entry (token-name match unread); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (88:11), no artifact. R27 battery CU-227.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU, default and -O1)-227
- exit: 0
- mechanical state: compiled clean at default and -O1; 26-row wire battery PASS with the approved pluc (11 accept/accept, 15 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 17-row, 8 original accepts, 9 original rejects, 17 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-227-scalus-starter-hello-cardano.log).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: hello_mint/1 | clauses: 0

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("MintingConfig(adminPubKeyHash, tokenName) has no locked parameterizati...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: parametric-policy bullet sharpened — named residual (admin leg is a PAS-26 shape but composes with MintsExactlyOne under purpose minting; PASC-E2303 refuses the params line; Canonical_v2 route admits no parameters; per-instantiation posture stands, FAM-2 unchanged). Artifact bytes NOT touched.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-227-karda): locked rewrite — anyValidator with the Minting purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2801 line 88 ... expected the token name string in the mint view` (was exit 1, `karda vector: empty`). SINGLE-TOKEN census checks clean; TOKEN-NAME parameter bar surfaces first (parse before check); ADMIN-SIGNER KRD-12 bar (KARD-E2821) stands behind it. State stays recorded-gap.
