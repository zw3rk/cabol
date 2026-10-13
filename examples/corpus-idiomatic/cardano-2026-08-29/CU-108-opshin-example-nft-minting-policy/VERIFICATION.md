# Verification — CU-108-opshin-example-nft-minting-policy

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.cabol:97:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-e

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean (post-fix re-parse)
- diagnostic: name: OpshinExampleNftMintingPolicy
- controller r1 gate fix (2026-09-27): dropped the `plutus v3` pragma line and moved `params Context`
  before `purpose minting` — the v3+mint-forms composition is not a grammar combination;
  the body now matches the accepted CU-020/CU-137 minting shell verbatim. Lane require lines unchanged;
  re-parsed clean. Recorded here and in the coverage row; senior reviewers re-review the final bytes.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda vector: empty

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.clog:83:52-83:52: invalid character '['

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

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda+cabol LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-30 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-30 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4BS fix round 3 provenance

- 2026-10-13 (lane R4BS fix round 3, branch family/r4bs-res01): LIMITATIONS.md line 55 R4BS suffix corrected — the byte views index, decode and concat but cannot turn an Integer into a single byte (KARD-E2833 on bytes[`concat(x;bytes[`at(y;0)])]; no encode view), so the integer-to-single-byte construction of bytes([ref.idx]) is not landed. Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): adabasic LIMITATIONS bullet sharpened — the amount==1 equality leg is expressible via MINTS_ASSET_EXACTLY (ABA-37); the per-policy census leg is the named residual; artifact bytes untouched; route re-run `dune exec adabasic -- parse` exit 0 (accepted row, byte-frozen).
- 2026-10-13 (lane R4MV): cardalog LIMITATIONS bullet sharpened — mint_policy_asset_count (CLG-29) landed the per-policy census at the checked/referenced level; A6 pending-route status unchanged; route re-run `dune exec cardalog -- check` exit 0 (accepted row, byte-frozen).
