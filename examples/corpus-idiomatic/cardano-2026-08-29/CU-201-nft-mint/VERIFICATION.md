# Verification — CU-201-nft-mint

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol:63:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol:63:36: Syntax error |   63 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Did you mean 'IF'? |   63 |        01 SCRIPT-CONTEXT       USAGE DATA TA

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.clog:52:27-52:27: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda vector: empty

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard:36:39: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds

## R1 C1 provenance

- INSPECT target `TX-INPUT` is a reserved word (src/parser/lexer.mll:300): declared inputs field renamed `TX-INPUTS` with `FIELD-INDEX INPUTS` (CBL-11/GAP-M9), census spelled as the FC04 canonical `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (GAP-H8 outRef projection) — one-shot authorisation semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: TxId-literal bullet refreshed with the R4-P2 parameter-channel check (identity anchor, FAM-2; PAS-26 unreachable on the minting purpose — PASC-E2303 probe-measured; Canonical_v2 route admits no parameters; no AuthoritySpent parameter leg). Artifact CU-201-nft-mint.pascard NOT touched (recorded-gap rows are rewritten only on a flip; none here).
- R4-P2 revise round (2026-10-13, review F1, wording only): the refreshed bullet's blocker history corrected — ONE R1 blocker stands (the 64-hex TxId decoder, PASC-P5-E010 at 37:37); the other R1 blocker (the mint-view parse refusal, PASC-E2001 at 36:39) was retired at R3 per the ledger's own R3-exit update, and the measured first error has moved past it. The round-1 refresh's "two R1 blockers" tail was wrong; artifact still untouched.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): karda LIMITATIONS bullet sharpened — the whole-mint singleton census landed (KRD-30); the artifact's comment-only posture and standing refusal are unchanged (route re-run `dune exec karda -- check` exit 1, 'karda vector: empty').
