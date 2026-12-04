# Verification — CU-057-fluidswaps

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.cabol | Contract: CU-057-FLUIDSWAPS | Author: W7-CU-0057-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30; re-baselined 2026-11-13 for the locked-surface rewrite — see r2 capability-6 provenance below)
- diagnostic: name: Fluidswaps | params: [ctx, deadline, owner] | body: [case]
- compile: `dune exec pascard -- compile <artifact>` exit 0 (default and -O1); pinned-pluc twin battery (test_ep_starts_after, enrolled rewrite vs verbatim original on Claim/Cancel redeemers across the closed/open battery, default and -O1) all agree
- (retired form, superseded r31) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-057.json on the pinned original: 7/7 subset rows match at default and -O1 (1 accept + 6 rejects; Cancel path with strict deadline fence, sig/purpose/datum rejections, Claim narrowing row). Disclosed differences, outside the battery: Claim path fail-closed as instantiated, open-bound one-tick corner (controller ruling LD-A3, ledger builds closed bounds only) (header + LIMITATIONS.md). SUPERSEDED by the r31 rebuild below (relocated-datum artifact shape).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1): r31 battery r31-batteries/CU-057.json verifies 11/11 rows at default and -O1 (2 accepts + 9 rejects: rows accept-cancel-after, accept-datum-ignored, reject-cancel-at-deadline, reject-cancel-early, reject-cancel-no-lower, reject-cancel-wrong-signer, reject-claim-any, reject-redeemer-tag2, reject-redeemer-int, reject-redeemer-cancel-extra-field, reject-mint-purpose-twin), every row built in the original's wire shape (datum unread, like the source) with instance deadline 1000 and owner from the deployment sidecar (r31-batteries/CU-057.params.json). Disclosure: Cancel leg exact; Claim leg dead as instantiated (no live 32-byte secret / secp256k1 form; any source-accepted claim is rejected here). See unit header + LIMITATIONS.md pascard section (lane l88 r31).

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyFluidSwaps | target: PlutusV3 | validators: 1 | validator 1: Swap (purpose: SPENDING, body items: 2)

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: KARD-E2826 line 117, column 55-line 117, column 64: unknown datum key `deadline`: the declared datum type SwapDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: swap/1 | clauses: 4

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The relocated keys `deadline` and `owner_ada_pubkey_hash` are outside every installed module's declared set (SwapDatumV1 declares the mined CU-056 12-field shape; FluidSwapDatumV1 is shape-unrecorded); no declared field can carry either policy slot, so the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Five validator parameters rendered as disclosed placeholders (CBL-30(3...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: external_user_chain_pubkey bullet sharpened — named residual (33-byte secp256k1 key outside the PAS-26 evidenced set; consumer is the gapped signature verb; FAM-2 unchanged). Identity-literal-blocked row: excluded from the lane's re-expression list per WO, sharpened for honesty. Artifact bytes NOT touched.

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## r2 capability-6 provenance

- 2026-11-13 (lane r2-88, branch family/pascard-fam1-20261113): artifact rewritten to the locked surface (redeemer case dispatch, placeholder-const Sha256, strict StartsAfter, SignedBy) with the same verdicts as the canonical original (Claim arm dead fail-closed as instantiated on both (battery row reject-claim-any); Cancel arm follows the strict bound and the owner signature on both (rows accept-cancel-after, accept-datum-ignored, reject-cancel-at-deadline, reject-cancel-early, reject-cancel-no-lower, reject-cancel-wrong-signer); unmatched/non-Constr redeemers reject on both). LIMITATIONS.md pascard section extended with the r2 provenance note; the remaining gaps (signature verb, framings, or-disjunction, keccak, placeholder instantiation) persist. Mechanical bullets above re-baselined from the route result.

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): one-token source fix in the cabol artifact (:277): `WS-CLAIM-SIGNATURE` spelled `CLAIM-SIGNATURE` — the declared `05 CLAIM-SIGNATURE PIC X(72)` bind target (:203, bound :250); the misspelled name is undeclared and died as `[BE-CPS-WF] Free variable: WS-CLAIM-SIGNATURE`. Meaning unchanged; the artifact now compiles at -O 1.
