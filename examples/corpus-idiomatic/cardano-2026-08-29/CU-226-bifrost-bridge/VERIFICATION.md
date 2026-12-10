# Verification — CU-226-bifrost-bridge

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.cabol | Contract: CU-226-BIFROST-BRIDGE | Author: W7-CU-0226-CABOL
- Wave 3f (lane w3f-cu-226-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 4 proposed rows gives 8/8 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU226.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: BifrostBridge | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-226: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-226.prefail value-proves the pre-r27 form fail-open Close arm (never-swept timeout, PIR burn, no-bridged-mint unread); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (168:15), no artifact. R27 battery CU-226.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped); value battery r37-batteries/CU-226.json CLAIM-VERIFIED FAITHFUL (15 rows: 7 accepts, 8 rejects; rows acc-spend-valid-no-datum, acc-spend-valid-inline-datum, acc-spend-valid-redeemer-ignored, acc-spend-valid-zero-amount, acc-spend-valid-among-other-withdrawals, acc-spend-valid-other-inputs, acc-spend-valid-stake-credential, rej-no-withdrawals, rej-withdrawal-other-script, rej-withdrawal-key-credential-same-hash, rej-own-input-not-in-inputs, rej-own-input-key-credential-key-withdrawal, rej-own-input-key-credential-script-withdrawal, rej-certifying-purpose, rej-voting-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-226.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-226-bifrost-bridge.abas:20:15: error: [ABAS-E2103]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the w3f karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 16-row, 8 original accepts, 8 original rejects, 15 MATCH + 1 disclosed DIFF, default and -O1 agree under the pinned pluc (r36-batteries/CU-226-bifrost-bridge.log). The one DIFF is diff-mint-burn-only (unrendered mint handler, burn-only arm). Example accept row acc-spend-valid-no-datum; example reject row rej-withdrawal-key-credential-same-hash. PARTIAL: the mint and withdraw handlers are unrendered.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: peg_in_gate/1 | clauses: 4

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Parameters oracle_policy_id/config_nft_policy_id relocated to VALUE SP...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-226-bifrost-bridge.cabol: purpose `minting+withdrawal+spending` -> `minting/withdrawal/spending`; CU-226-bifrost-bridge.clog: purpose `minting+withdrawal+spending` -> `minting/withdrawal/spending`; CU-226-bifrost-bridge.pascard: purpose `minting+rewarding+spending (one Aiken multi-purpose validator, peg-in.ak:95-524; this artifact renders the withdraw handler - the rewarding script whose CompletePegIn leg mints the bridged token and whose Close leg burns dead requests - under the clauseless shell with the purpose in this header only, gap 13, never swapped to spending; the mint and spend handlers are the disclosed dropped alternative)` -> `minting/rewarding/spending (one Aiken multi-purpose validator, peg-in.ak:95-524; this artifact renders the withdraw handler - the rewarding script whose CompletePegIn leg mints the bridged token and whose Close leg burns dead requests - under the clauseless shell with the purpose in this header only, gap 13, never swapped to spending; the mint and spend handlers are the disclosed dropped alternative)`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.
