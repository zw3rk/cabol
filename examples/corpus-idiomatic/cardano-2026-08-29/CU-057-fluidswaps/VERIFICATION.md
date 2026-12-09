# Verification — CU-057-fluidswaps

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-057-fluidswaps` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 29-row wire battery PASS (12 accept/accept, 17 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-057-FLUIDSWAPS compiles clean at default and -O1 with the params sidecar applied
- scratch probe (not a ledger row): throwaway-key BTC/ETH-framed Claims at preimage lengths 0,1,9,10,99,100,123,255 accept, junk signature rejects, 256-byte preimage rejects; 50/50 as expected at default and -O1

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (with sidecar r37-batteries/CU-057.params.json); value battery r37-batteries/CU-057.json CLAIM-VERIFIED FAITHFUL (25/25 rows: 6 accepts, 19 rejects; pinned pluc, default and -O1 agree; r37-batteries/CU-057.log).
- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: Fluidswaps | uses: [PlutusV3] | types: 4 | statements: 3
- (superseded w3d2) lane w3a (Wave 3A PARTIAL, 2026-12-07): its 18-row PARTIAL battery is replaced by the live battery above; the one difference it disclosed (an open lower bound exactly at the deadline) is closed by the raw lower-bound read, and row rej-cancel-open-lower-bound-at-deadline now rejects.
- (retired form, superseded w3a) lane l88 r27/r31: the r27 form and the r31 PARTIAL form targeted the pre-Wave-2 surface; r27 battery CU-057.json is superseded.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-057, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 29-row dual-verdict battery PASS with the approved pluc (12 accept/accept, 17 reject/reject, 0 disclosed; Wave 3d-2 raw validity bounds)

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 18-row, 4 original accepts, 14 original rejects, 18 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-057-fluidswaps.log).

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
