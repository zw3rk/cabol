# Verification — CU-201-nft-mint

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-201, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 26-row dual-verdict battery PASS with the approved pluc (6 accept/accept, 20 reject/reject, 0 disclosed; Wave 3d-3)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-201-nft-mint` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 26-row wire battery PASS (6 accept/accept, 20 reject/reject, 0 disclosed), 52 runner rows at default and -O1, failures 0
- diagnostic: contract CU-201-NFT-MINT compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: nft_mint/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 10-row, 3 original accepts, 7 original rejects, 10 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-201-nft-mint.log). Rows: 10 tested. Example accept row mint-one-auth; example reject row foreign-policy.
- (retired form, superseded w3d3) The prior located refusal was KARD-E2800 on a hex escape; the open-world 0x literal spells #abc123.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-201.json CLAIM-VERIFIED FAITHFUL (24/24 rows: 7 accepts e.g. acc-honest-mint, acc-pinned-input-among-others; 17 rejects e.g. rej-no-pinned-input, rej-mint-extra-foreign-token, rej-spending-purpose; pinned pluc, default and -O1 agree; r37-batteries/CU-201.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 1
- (superseded w3d3) mechanical state: parse-rejected-route-prelock
- (superseded w3d3) diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard:37:37: error: [PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes)
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-6.json CU-201: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts with 1 documented partial-twin flips (see pairs file allow_flip)).

## R1 C1 provenance

- INSPECT target `TX-INPUT` is a reserved word (src/parser/lexer.mll:300): declared inputs field renamed `TX-INPUTS` with `FIELD-INDEX INPUTS` (CBL-11/GAP-M9), census spelled as the FC04 canonical `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (GAP-H8 outRef projection) — one-shot authorisation semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: TxId-literal bullet refreshed with the R4-P2 parameter-channel check (identity anchor, FAM-2; PAS-26 unreachable on the minting purpose — PASC-E2303 probe-measured; Canonical_v2 route admits no parameters; no AuthoritySpent parameter leg). Artifact CU-201-nft-mint.pascard NOT touched (recorded-gap rows are rewritten only on a flip; none here).
- R4-P2 revise round (2026-10-13, review F1, wording only): the refreshed bullet's blocker history corrected — ONE R1 blocker stands (the 64-hex TxId decoder, PASC-P5-E010 at 37:37); the other R1 blocker (the mint-view parse refusal, PASC-E2001 at 36:39) was retired at R3 per the ledger's own R3-exit update, and the measured first error has moved past it. The round-1 refresh's "two R1 blockers" tail was wrong; artifact still untouched.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): karda LIMITATIONS bullet sharpened — the whole-mint singleton census landed (KRD-30); the artifact's comment-only posture and standing refusal are unchanged (route re-run `dune exec karda -- check` exit 1, 'karda vector: empty').

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, pascard blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-201-nft-mint.abas: lane `pilot-cu-0201-adabasic` -> `pilot-cu-201-adabasic`; CU-201-nft-mint.cabol: lane `pilot-cu-0201-cabol` -> `pilot-cu-201-cabol`; CU-201-nft-mint.clog: lane `pilot-cu-0201-cardalog` -> `pilot-cu-201-cardalog`; CU-201-nft-mint.karda: lane `pilot-cu-0201-karda` -> `pilot-cu-201-karda`; CU-201-nft-mint.pascard: lane `pilot-cu-0201-pascard` -> `pilot-cu-201-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-201-karda): locked rewrite — anyValidator with the Minting purpose cast (FC04 one-shot port shape); both NFT1 and NFT2 legs as code. Route: `dune exec karda -- check` exit 0 (was exit 1, `karda vector: empty`). Pinned-pluc verdict table T/l90-karda/r18/verdict_cu201.py: 1 accept + 8 business rejects + 5 purpose rejects + 12 ScriptInfo mutants + 5 envelope rows, default and -O1, FAILS = 0. Placeholder `"abc123"` denotes ASCII bytes (measured); KARD-E2800 makes the hex reading unspellable.

- 2026-11-22 (lane l90-r20, review r18 B2): r18 rewrite WITHDRAWN -- the ASCII literal denotes different bytes than the source `#abc123` (ab c1 23); paired contexts confirm the ASCII rewrite accepts where the source rejects and rejects where the source accepts. Unit is now a recorded gap: source bytes attempted as hex escapes, refused with located KARD-E2800 at 65:37 (compile default, -O1, and check all exit 1, no artifact). Corrected probe T/l90-karda/r20/verdict_cu201.py pins the refusal.

## Lane 88 r21 provenance

- 2026-11-23 (lane l88 r21, ADDENDUM 12 (8)): the locked EP authority-txid slot is an allow-list by origin — the verbatim 'abc123' refuses located PASC-EP-E015 at 51:38, not 48:38 as first recorded (`pascard compile` default, `pascard compile -O 1`, and `pascard check` all exit 1, no artifact; `pascard parse` still exits 0; live diagnostic: `CU-201-nft-mint.pascard:51:38: error: [PASC-EP-E015] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters after unescaping`). The pre-r21 raw-bytes passthrough (6 ASCII bytes baked into a dead check) is gone; padding stays forbidden (PAS-11). Artifact bytes CHANGED (r21 added 3 header lines; the stale BASE sha pin is replaced in lane 88 r23); LIMITATIONS.md pascard TxId bullet and coverage.jsonl row updated to recorded-gap with the new refusal. Width/route probe matrix and OUnit cells in T/l88-pascard/r21/probes/ and test/pascard/test_ep_mint_views.ml.


- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-201.json re-verifies the decided-rule refusal (CLAIM-VERIFIED RECORDED-GAP): parse exit 0, check and compile (default, -O1) exit 1 with the same located [PASC-EP-E015] (51:38), no artifact.

## Lane 88 r23 provenance

- 2026-11-24 (lane l88 r23, closes Opus review r21 REVISE): header drops the unspellable "or a 32-byte declared constant" clause — only the quoted 64-hex literal ships; the r21 32-byte-const accepting arm (`src/pascard/ep_check.ml`) was unreachable (consts are only 28-byte PaymentKeyHash or integers) and is deleted with no behaviour change. The E015 width count now says "after unescaping" (62 hex digits plus `''` read as 63 characters). The 51:38 refusal above is regenerated by running the compiler (default, -O 1, check refuse; parse exits 0), not by hand; the header wording fix keeps the require at line 51; coverage.jsonl sha re-pinned to the live file. N1 route confirmation: the older Menhir `require-authority` line atom (64-hex and short variants) and the dotted form refuse located `PASC-SURFACE-RETIRED` at 1:1 on compile/check/parse, default and -O 1, no artifact — no reachable route part survived the r22 deletion. Evidence in T/l88-pascard/r23/.
