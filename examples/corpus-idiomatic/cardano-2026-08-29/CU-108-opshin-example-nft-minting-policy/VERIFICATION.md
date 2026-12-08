# Verification — CU-108-opshin-example-nft-minting-policy

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.cabol | Contract: CU-108-NFT-MINTING-POLICY | Author: W3-CU-0108-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (post-fix re-parse)
- diagnostic: name: OpshinExampleNftMintingPolicy | params: [Context] | body: [require; accept]
- controller r1 gate fix (2026-09-27): dropped the `plutus v3` pragma line and moved `params Context`
  before `purpose minting` — the v3+mint-forms composition is not a grammar combination;
  the body now matches the accepted CU-020/CU-137 minting shell verbatim. Lane require lines unchanged;
  re-parsed clean. Recorded here and in the coverage row; senior reviewers re-review the final bytes.
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-5.json CU-108: BASE-vs-HEAD agree (pinned pluc, default and -O1, 10 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-108.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: wrong-name and unspent-ref mints accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (92:11), no artifact. R27 battery CU-108.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU-108, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 12-row wire battery PASS with the approved pluc (2 accept/accept, 10 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.minting[Ref; nft]` over the redeemer TxOutRef; the v0.1.0 locked-surface refusal no longer exists, and this artifact replaces it.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 11-row, 2 original accepts, 9 original rejects, 11 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-108-opshin-example-nft-minting-policy.log). Rows cover the one-shot mint, the name derivation (idx 0 and 3, too-large and negative idx), the spent-ref pin and the minting purpose.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: nft_mint/1 | clauses: 0

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda+cabol LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4BS fix round 3 provenance

- 2026-10-13 (lane R4BS fix round 3, branch family/r4bs-res01): LIMITATIONS.md line 55 R4BS suffix corrected — the byte views index, decode and concat but cannot turn an Integer into a single byte (KARD-E2833 on bytes[`concat(x;bytes[`at(y;0)])]; no encode view), so the integer-to-single-byte construction of bytes([ref.idx]) is not landed. Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): adabasic LIMITATIONS bullet sharpened — the amount==1 equality leg is expressible via MINTS_ASSET_EXACTLY (ABA-37); the per-policy census leg is the named residual; artifact bytes untouched; route re-run `dune exec adabasic -- parse` exit 0 (accepted row, byte-frozen).
- 2026-10-13 (lane R4MV): cardalog LIMITATIONS bullet sharpened — mint_policy_asset_count (CLG-29) landed the per-policy census at the checked/referenced level; A6 pending-route status unchanged; route re-run `dune exec cardalog -- check` exit 0 (accepted row, byte-frozen).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-108-karda): locked rewrite — mintingValidator combinator over GiftDatumV1.GiftDatum (PURPOSE as code). Route: `dune exec karda -- check` exit 1 with the located `KARD-E2821 line 82 ... unknown name `redeemer`` (was exit 1, `karda vector: empty`). Single-name census as code; derivation payload projection and ONE-SHOT out_ref stand behind it. State stays recorded-gap.
