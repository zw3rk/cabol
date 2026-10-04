# W7 round 1 senior review — CU-045-minswap-stableswap x cabol

- **Verdict:** REVISE (three exact corrections; all textual — no procedure-division change required)
- **a6_confirmed:** true (every locked-surface form used is authority-sanctioned; the parse failure is
  reproduced and logged — in VERIFICATION.md and again by this review)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); review
  date 2026-09-30 recorded per the ask; session date 2026-10-02.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Review round: W7 r1 (plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.cabol`
  (530 lines; sha256 `9635eabd49041b730941b0a8797804754c74df205f833b2393f3a2c096ee3a24`, verified this review).
- **Corpus source of record:** `repositories/minswap/minswap-stableswap/0f093d57f158/validators/pool_validator.ak`
  (read in full, 1199 lines; sha256 `3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc`,
  verified this review — matches the ask's expected hash).

## Findings

### F-1 (class 1, fidelity recording — repairable): UpdateAmp's pool-value-unchanged leg (source 424–441) is dropped without a gap-list/LIMITATIONS entry

The source's `validate_update_amp_or_update_stake_credential` computes `value_balances_in` /
`value_balances_out` over the PoolParams asset list and requires them equal — "Pool Value must be
unchanged in this redeemer", `expect value_balances_in == value_balances_out`
(pool_validator.ak:424–441, the expect at :441). The artifact's `HANDLE-UPDATE-AMP`
(artifact:491–528) renders liquidity/order-hash immutability, the admin token and the mint-zero legs
but **no pool-value-unchanged leg**, and the drop is not recorded where gaps are recorded:

- Banner "Recorded gaps on the locked surface" (artifact:129–213) has no bullet for 441. The
  UpdateAmp bullet covers only "unchanged legs (420-422)" (artifact:178–182).
- `LIMITATIONS.md` cabol section has no entry for it — the per-asset-algebra entry is WAF-scoped
  ("WAF value_balances_out==pool_in_balances (319) ... not restated", LIMITATIONS.md:14).

The leg *is* named in the banner's source-policy summary ("pool value unchanged (441)",
artifact:69–70) and the net-acceptance phrase "the per-asset balance algebra" (artifact:225–227)
covers the class, so this is a recording-completeness defect, not a silent simplification — but a
reader must infer the drop, which the gap law (CBL-26, A2/A10) does not allow.

**Exact correction:** add one bullet to the banner gap list and one entry to LIMITATIONS.md cabol:
"UpdateAmp pool-value-unchanged leg (pool_validator.ak:424–441, expect at :441) — per-asset value
algebra over the PoolParams asset list; no probe; not restated (fail-open on that leg)."

### F-2 (class 1, fidelity recording — repairable): UpdateAmp's redeemers-dict==1 leg (source 412) is named only via its WAF twin

The same recording pattern for `dict.size(redeemers) == 1` in the UpdateAmp arm (pool_validator.ak:412):
the gap list cites only "the redeemers-dict == 1 unique-script leg (310)" under WithdrawAdminFee
(artifact:157–159) and LIMITATIONS.md:13 is WAF-prefixed ("WAF redeemers-dict==1 unique-script leg
(310)"). The banner's source summary does say "one script invocation" for UpdateAmp (artifact:66–67),
so again the leg is named but its drop is not recorded per-arm.

**Exact correction:** extend both records to cite both instances — "(310, 412)" in the banner bullet
and LIMITATIONS entry.

### F-3 (class 4/5, citation precision — repairable): the expressibility-basis citations label HEAD line numbers as "at the base pin"

The banner's expressibility basis claims "the shipped V3 probe CALL table (src/cps/transform.ml
dispatch table **at the base pin** — count-tx-inputs-at-script 3616, sum-input-value-at-script 3617,
count-tx-outputs-at-script 3618, value-of-mint-asset 3611, value-spent-of-asset 3612, tx-valid-from/to
3614-3615, sum-output-value-at-script 3625, read-output-datum-field-int/-bytes 3626-3627)"
(artifact:117–127), "value-of-input-asset requires an integer literal, transform.ml:2681-2713"
(artifact:166–168), and LIMITATIONS.md:26 "all 10 CALL names in transform.ml:3608-3627".

I extracted the base pin (`git show 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f:src/cps/transform.ml`,
5787 lines): the dispatch-table entries for the ten probes sit at **3568–3584**
(value-of-mint-asset 3568, value-spent-of-asset 3569, tx-valid-from 3571, tx-valid-to 3572,
count-tx-inputs-at-script 3573, sum-input-value-at-script 3574, count-tx-outputs-at-script 3575,
sum-output-value-at-script 3582, read-output-datum-field-int 3583, read-output-datum-field-bytes
3584) and `value_of_input_asset` with its integer-literal requirement at **2639–2669** (the error
" value-of-input-asset N must be an integer literal" at base lines 2646–2649). The cited numbers
(3611/3612/3614–3615/3616–3618/3625/3626–3627, 2681–2713, 3608–3627) match the **current working
tree** (HEAD `src/cps/transform.ml`: value-of-mint-asset 3611, count-tx-inputs-at-script 3616,
read-output-datum-field-int 3626, value_of_input_asset 2683), not the base pin.

The substance is **true at the base pin** — all ten probe names are in the base table and the
integer-literal requirement exists there — so no capability is fabricated; but the "at the base pin"
label on HEAD line numbers is a wrong evidence anchor.

**Exact correction:** either cite the base-pin lines (3568–3584 table; 2639–2669 for
value-of-input-asset) or relabel the citation to the working tree at authoring date. Same fix in
LIMITATIONS.md:26.

## Six-class scoring

1. **Fidelity (blocking): REVISE** — findings F-1/F-2. Everything else traces: the three-arm
   PoolRedeemer dispatch matches the pinned wire encoding exactly (types.ak:52–56 verified —
   ApplyPool{input_indexes, license_index}=tag 0, WithdrawAdminFee{admin_index, fee_to_index}=tag 1,
   UpdateAmpOrStakeCredential{admin_index}=tag 2; artifact:398–407); the continuation-datum probe
   field indexes 1/2/3 match PoolDatum's declared order (types.ak:45–50: balances, total_liquidity,
   amp, order_hash — so field 1=liquidity, 2=amp, 3=order_hash; artifact:370–375); amp/order_hash
   immutability (148–149 → artifact:427–434); LP-mint == liquidity-delta (240–255 →
   artifact:443–449); WAF scalar datum immutability (317 → artifact:458–469); UpdateAmp
   liquidity/order-hash immutability (420–422 → artifact:501–509); admin-token legs rendered as
   value-spent-of-asset==1 with the index-exactness corner recorded (341–348, 442–448 →
   artifact:475–480, 514–519); mint-zero legs rendered LP-entry-only with the weaker corner recorded
   (350, 450); NFT 1→1 custody under the census (142–143, 312–313, 414–415 → artifact:382–393); the
   finite-validity decode rendered as the tx-valid-from/to runtime guard (1163–1167 →
   artifact:420–421) — the guard semantics are real per the base-pin implementation doc ("Errors at
   runtime if the bound is NegInf / PosInf", base transform.ml:2690–2694) and the accepted CU-089
   precedent documents the identical idiom. Every gap claim I could test checks out (255-round
   Newton loops: pool_utils.ak get_d:29/get_y:61/get_y_d:108 with the 255-loop calls at :36/:93/:127;
   license gate 151–165 + find_license_deadline 1191–1198; batching bookkeeping 31/180–209;
   check_pool_value 1171–1189; WAF list algebra 319–340; datum-resolution corners; stake-credential
   address corner 95–102 vs 374–382). Purpose preserved (spending; `expect Spend(pool_ref)` at
   source:27; header `purpose: spending`, artifact:8). No leg inverted; no strengthening beyond the
   source (the hoisted input census ==1 is implied by the source's own dict.size==1 + this spend in
   WAF/UpdateAmp).
2. **Surface legality (blocking): clean.** Every locked form is attested: tagged LINKAGE ladder,
   FILLER positions, `TIME-RANGE USAGE POSIX-TIME-RANGE`, `SPENDING-INFO USAGE DATA TAG 1` with
   TX-ID/TX-INDEX, `... USAGE DATA TAG 0 OPTIONAL` — all byte-shaped like LOCK:10–43 and LD-C3
   ("one inline, tagged LINKAGE record with ordered positional fields", Phase 8 authority);
   `USAGE INTEGER OCCURS DYNAMIC` (accepted CU-230 precedent; LOCK attests OCCURS DYNAMIC as a
   locked typed form); WS-BIND-* groups as EVALUATE MATCHING bind targets with `WHEN CONSTR n
   (binds)`/`WHEN OTHER` (accepted CU-010:201–206, 312–317; CBL-15); `IF ... IS OMITTED` positive
   form (CU-010:280); `IF NOT FUNCTION EQUALS-BYTES(a, b)` (CU-013:236–248); `CALL "<probe>"
   USING ... RETURNING ...` — all ten probe names are documented builtin spellings present in the
   base-pin dispatch table (base transform.ml:3568–3584; LD-C4); read-output-datum-field-* takes an
   integer-literal field index (base transform.ml:3243) and the artifact uses literals 1/2/3;
   COMPUTE (CU-010 ×35, CU-110 ×13); VALUE SPACES disclosed placeholders (CBL-30(3), CU-084:50);
   no SCRIPT-PURPOSE on the tagged-linkage surface (CBL-04); single self-contained file, no
   imports, no embedded UPLC (CBL-24/A7). Lane id `w7-cu-0045-cabol` follows the dominant accepted
   campaign convention (w1–w6 all use `wN-cu-NNNN-cabol`). Route behavior not held against the
   artifact (A6): the rejection at 295:36 is the sanctioned `USAGE DATA TAG 0` form (LOCK:10
   identical), i.e. pre-lock route evidence, not a defect.
3. **Idiomaticity (quality): clean.** Reads like the canonical long-form (FC05-style wire-shape
   banner, numbered policy-step comments per FC04, verb-noun paragraphs, WS- prefixes, distinct
   per-leg REJECT literals with self-disclosed within-leg reuse). Non-blocking note only: the
   reuse of "ADMIN TOKEN NOT SPENT"/"ORDER HASH CHANGED" across arms is accurate per branch (the
   source repeats the same checks at 341–348/442–448 and 149/422) — acceptable; distinct literals
   would marginally aid diagnosis. WS-RANGE-FROM/TO are assigned-then-unread by design (the calls
   are the Finite-bound guards) — the CU-089-documented idiom, explained in the banner
   (artifact:89–92, 413–421).
4. **Honesty (blocking): no REJECT-level finding.** Every self-check claim in the controller-assembled
   LIMITATIONS that I could test verifies: 14 distinct REJECT literals (I counted 14 across 16
   REJECTs), IF 17/END-IF 17, EVALUATE 1/END-EVALUATE 1, zero tabs, all 10 CALL names shipped,
   >72 lines (exactly two: lines 6 and 12 — the sha256 and reviewer lines — shape-matching accepted
   CU-110's own lines 6/12), column ladder per LOCK, wire encodings vs types.ak, 255-round claim vs
   pool_utils.ak. F-3 is a wrong pin label on true claims, not a fabricated capability. The
   "5/5 provenance_ok" lane claim is outside my reach (see below); the hashes themselves verify.
5. **License/provenance (blocking): clean apart from F-3's citation label.** Header carries all A1
   fields in the accepted token order (unit-id, corpus-row, source-repo, source-commit, source-path,
   source-sha256, license, purpose, base-commit, date, lane, reviewer — order matches accepted
   CU-110:1–12); license `GPL-3.0-only` recorded verbatim per the corpus row and the 2026-09-30
   user ruling, with the W7 promotion disclosed in SOURCE.md and LIMITATIONS (judge-the-disclosure
   rule: disclosure present and accurate); `reviewer: queued` is correct for a first-round artifact;
   both sha256s verified by me.
6. **Parse evidence (blocking): clean.** VERIFICATION.md records command, exit 1, mechanical state
   `parse-rejected-route-prelock`, and the first diagnostic; I reproduced the gate independently
   (below) — exit and diagnostic identical.

**Unit-level note (reconciliation item, not a cell defect):** this cabol artifact takes the
expressible-subset posture ("neither uniformly weaker nor stronger", artifact:215–232) while the
unit's pascard/adabasic/karda/cardalog sections record reject-all/strictly-stronger postures — a
unit-level posture divergence for the controller to reconcile per the W7 instruction, not a finding
against this cell (each posture is individually disclosed).

## Checks run (all this review, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source → `9635eabd…3a24` and `3ca2f971…15dc`,
   both matching the ask's pins.
2. `_build/install/default/bin/cabol parse <artifact>` → **exit 1**; first diagnostic
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.cabol:295:36`
   (underlying `Error: Unknown keyword '0'` on the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line) —
   byte-identical to VERIFICATION.md's recorded diagnostic and exit.
3. Structural counts (grep/awk on the artifact): IF 17 / END-IF 17; one EVALUATE MATCHING statement
   (+1 banner comment mention) / one END-EVALUATE; 16 REJECTs / 14 distinct literals; 10 distinct
   CALL names; 0 tab characters; 351 column-7 `*` comment lines; Area A col-8 ladder on all
   divisions/sections; exactly two lines >72 cols (6, 12), shape-matched against accepted CU-110.
4. `git show 2c2700dcc4b:src/cps/transform.ml` (read-only) → ten probe table entries at 3568–3584;
   `value_of_input_asset` literal-index error at 2646–2649; `tx_valid_from`/`tx_valid_to` doc
   "Errors at runtime if the bound is NegInf / PosInf" at 2690–2694. Cross-checked HEAD
   `src/cps/transform.ml` (3611/3616/3626/2683) — basis of F-3.
5. Read `lib/stableswap/types.ak`, `pool_utils.ak` (grep of converging-loop call sites) and
   `utils.ak` (bytearray_to_int:36) from the pinned checkout — wire encodings and inexpressibility
   claims verified.
6. Precedent reads: LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`) in full; CU-010,
   CU-013, CU-084, CU-089, CU-110 (targeted greps for the cited idioms); lane-id survey across all
   130+ accepted `.cabol` artifacts; Phase 8 `PHASE8-DESIGN-ACTIONS.html` (LD-C3 row + OCCURS
   DYNAMIC attestations); style guide `sections/cabol.md` and `REVIEW-RUBRIC.md` in full.

## What I did NOT check

- No dune/make builds (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/cabol` snapshot as directed.
- The runtime error behavior of `tx-valid-from`/`tx-valid-to` was verified only via the base-pin
  implementation doc comment and the accepted CU-089 precedent — I did not execute compiled output.
- SOURCE.md's "each lane re-verified independently (5/5 provenance_ok)" — no lane records are
  available to me; I verified both hashes independently instead.
- The four sibling artifacts (pascard/adabasic/karda/cardalog) and their LIMITATIONS sections — out
  of scope for this per-artifact review (their parse claims are the controller's A5 gate).
- aiken/std `from_minted_value` positive-part semantics — the std library is not vendored in the
  pinned checkout (the same boundary the lane flagged); the artifact records it as boundary-owned,
  which I credit as honest disclosure, not as verified fact.
- The CBL-30(3) claim that the compiler rejects a VALUE literal narrower than the PIC width — would
  require a compile run; it is campaign-documented law (CU-084 r2-verified) and the artifact's
  VALUE SPACES spelling follows the accepted CU-084 precedent regardless.

## Disposition

REVISE — round 1 of at most 2. The corrections are textual and exact (F-1, F-2, F-3 above); no
procedure-division change is required. With those three lines corrected in the banner and
LIMITATIONS.md cabol section, this artifact is ACCEPT material: the translation itself is faithful
on every rendered leg, honest, idiomatic, fully sanctioned on the locked surface, and its parse
rejection is the expected pre-lock evidence (a6_confirmed true → accepted-pending-route recording
applies once the REVISE lands).
