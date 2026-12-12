# Verification — CU-128-muesliswap-pool-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-128-muesliswap-pool-contracts` (compile default and -O1 with --params, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 7 per level (1 ACCEPT, 4 wire REJECT, 1 gap, 1 purpose), expect_cabol == expect_original on every row
- uplc sha256 default: a20836f4194c91efb970cd3c48da3abe03d5776a66b5dc7aaa3a4ea4723a2cfb
- uplc sha256 -O1: 743c6b5d7a2a7d7a58b7a1064915f536396517f780b20f24b263f02f42ee481d
- sidecar: CU-128-muesliswap-pool-contracts.params.json (NFT-POLICY 0x11*28, NFT-NAME "poolnft1", LP-POLICY 0x22*28, FACTORY-POLICY 0x33*28)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MuesliswapPoolContracts | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-128: BASE-vs-HEAD agree (pinned pluc, default and -O1, 13 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-128.prefail value-proves the pre-r27 form vacuous (fail-closed nobody rejects every source-shaped input incl licensed/priced swaps and batched applications); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (200:15), no artifact. R27 battery CU-128.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-128-muesliswap-pool-contracts.abas:18:1: error: [ABAS-E2109]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable (da5efcf70)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 4c-2 battery: 51-row, 17 original accepts, 34 original rejects, 51 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-128-muesliswap-pool-contracts.log). Rows: 51 tested. Example accept row accept-direct-swap-a-to-b; example reject row reject-direct-swap-batcher-input-present; deposit accept rows apply-deposit-valid and apply-deposit-receiver-inline-datum-no-hash-accepted (odReceiverDatumHash = Nothing with an inline receiver datum, validOutDatum Nothing leg, Utils.hs:126-130); the former DIFF rows diff-direct-swap-output-datum-by-hash and diff-apply-pool-no-orders now match (ApplyPool stated in full). Claim: FAITHFUL.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2905 refusal record is withdrawn.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 40-row battery PASS (9/11 accept, 29/29 reject, 2 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 11 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("poolNFTOf unity-scan (NFT/Utils.hs:14-20) replaced by a disclosed plac...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): cabol LIMITATIONS bullet sharpened — the whole-mint census states mint == mempty exactly; artifact bytes untouched (accepted row, goal §0.7); route re-run `dune exec cabol -- parse` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## RC N-3 provenance

- 2026-10-13: corrected the PasCard and CardaLog bullets of LIMITATIONS.md for the license-deadline fence. They read `after` the expired way ("strict after would spell StartsAfter", "strict-after ... validity legs"); the source `after` holds when the deadline is strictly later than the end of the validity window, so the window ends strictly before the deadline (w7-r1 REVIEW F1 and O-2; w7-r2 O-2 residual; Plutus `Interval.after h (Interval _ t) = upperBound h > t`). The PasCard bullet now names `Context.Validity.EndsBefore` (PAS-10, PAS-16; probe: `pascard parse` and `compile` accept it); the CardaLog bullet names CLG-33 `tx_validity_strict_before/1` and records that the locked-surface check refuses it (CLOG-E3008) and bare `<` (CLOG-LC2-E-PARSE). The CABOL and Karda bullets were already right; no artifact, ledger row or other bullet changed. The locked spelling `tx_validity_end(TxInfo, End), Deadline > End` checks and compiles; evaluation accepts effective end 4999 and rejects 5000 at deadline 5000. The deadline-derivation gap remains.
