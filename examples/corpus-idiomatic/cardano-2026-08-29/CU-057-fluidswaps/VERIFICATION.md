# Verification — CU-057-fluidswaps

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.cabol:206:36

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: Fluidswaps

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog:114:29-114:29: invalid character '['

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The relocated keys `deadline` and `owner_ada_pubkey_hash` are outside every installed module's declared set (SwapDatumV1 declares the mined CU-056 12-field shape; FluidSwapDatumV1 is shape-unrecorded); no declared field can carry either policy slot, so the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Five validator parameters rendered as disclosed placeholders (CBL-30(3...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: external_user_chain_pubkey bullet sharpened — named residual (33-byte secp256k1 key outside the PAS-26 evidenced set; consumer is the gapped signature verb; FAM-2 unchanged). Identity-literal-blocked row: excluded from the lane's re-expression list per WO, sharpened for honesty. Artifact bytes NOT touched.

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-30 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-30 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.
