# W7 r1 senior review — CU-114-steak-protocol × karda

**Verdict: ACCEPT** (accepted-pending-route per A6; a6_confirmed = true)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review performed 2026-10-02 session; campaign dating per ask).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 round 1 (plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.karda`
  — sha256 `7248bf9f3fddade2ecdaee5c16540b72cbdf15c41fec3831670c43f04cb99d3c`
  (verified by my own `shasum -a 256`; matches the ask and the coverage row).
- Corpus source of record: `steak_protocol/onchain/stakechain/stakechain_v1.py` at
  STEAKProtocol/STEAKProtocol aee5976e2fd2301854dfeac1c910e897de3df17d — read in full
  (730 lines); sha256 `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`
  verified by my own `shasum -a 256` (matches the ask's pin).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator, and state transition of the source was
swept arm by arm against the artifact's recorded obligations; all are traceable, and the
one deliberate posture choice (reject-all) is recorded per KRD-17 with its net acceptance
relation. Evidence:

- Five-constructor StateRedeemer union with CONSTR_IDs 2/3/4/5/6 — source lines 16, 24,
  33, 45, 58; artifact header lines 38-40. ✓
- UpgradeProtocol arm (source 538-541): only `check_owner_signed_tx(state.params.
  upgrade_approval, tx_info)`; artifact header lines 49-53 record it with the correct
  util.py semantics (PubKeyCredential → signatories membership; ScriptCredential →
  withdrawal-credential membership — verified at `util.py:143-150`). ✓
- RegisterStake (560-603): holder output resolution, max_holders bound, registry prepend
  with unique ≤5-byte id, skip_holders+1, spent_for pin, holder validity quartet (owner
  signed / exactly one stakeholder_auth_nft / chain_auth_nft match / address match,
  111-132), ≥5 committed 32-byte hashes, register-fee value growth ADA-excepted, no
  holder spent, exactly one auth NFT minted — artifact header lines 54-67 and policy
  comments 183-192, all with line cites that check out. ✓
- DeregisterStake (604-631): including the subtle reuse of
  `check_correct_register_value_update` at source 627 (deregistration also pays the fee) —
  honestly recorded at artifact header lines 74-77 and LIMITATIONS karda bullet. ✓
- UpdateStake (632-669) and MineBlockUpdateStake (670-728): weight replace-at-index,
  aux<100 serialized bytes (455-456), the V1 slot-leader-interval window with both bounds
  exclusive (`make_ex_range` 77-80, `check_slot_of_tx` 83-108), strictly-increasing slot
  that is a multiple of slot_leader_interval, block_number+1, block hash
  sha2_256(leader_no, prev head CBOR, prev producer sig) (176-180), producer-state
  chaining (463-467), skip_holders reset (474), reference-input producer resolution
  (228-234), weighted-sample election (185-211; `utils/random.py:21-32`, seed = leader
  no + block hash + slot no), elected id and num_slot_leaders bounds (247-253),
  commit-reveal `sha2_256(secret)==committed_hashes[0]` /
  `sha2_256(head CBOR + secret)==slot_leader_sig` (256-263; verified against
  `util.py:181-186`), hash rotation with 32-byte tail (713-720), reward shrink
  floor(reserve × fraction_per_block) (266-284), no-mint and one-holder-spent (727-728) —
  all present in header lines 78-110 and policy comments 200-220. ✓
- Purpose preserved (A9): spending — the source's only entry fetches the Spending purpose
  (source 543) and every arm resolves the spent input through it; the artifact uses
  `PlutusV3.spendingValidator` and the header (lines 42-46) records why, including the
  separate off-surface auth-NFT mint policy. Purpose never swapped. ✓
- The reject-all posture is the KRD-17(b) rung with the ladder's required net-relation
  sentence in the correct T-31-corrected direction: "strictly stronger than the source —
  the artifact admits no spend" (header lines 150-153). The decision not to state the
  upgrade-approval signer redeemer-blind is the adjudicated CU-103 every-redeemer rule
  and is disclosed with its reasoning (header lines 118-126; LIMITATIONS karda bullet 2).

## Class 2 — Surface legality (blocking): PASS

Code lines extracted (comments stripped) are exactly five forms, each sanctioned by the
locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (sha256 verified
`ad279f33…b6153`):

1. `imports:`PlutusV3`StakeChainStateV1;` — fixture line 2 shape (KRD-03(1), KRD-14).
2. `stakechainLogic:{[tx;datum] … 0b };` — named pure policy lambda with Boolean atom
   result (fixture 3-7; KRD-03(2), KRD-04, KRD-07, KRD-12).
3. `compiledValidator:PlutusV3.spendingValidator[StakeChainStateV1.StakeChainV1State;
   stakechainLogic];` — fixture 10-13 shape, qualified module datum reference (KRD-03(3),
   KRD-14).
4. `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture 16
   (KRD-03(4), KRD-05); exactly one registration (grep count 1).
5. Slash comments, one `/` per line (KRD-02) — including the A1 provenance block.

Forbidden-vocabulary grep over the code lines found no pre-lock or dossier forms (no `%`
comments, no `plutus: v3`, no `on Tag:`, no `ctx:` preamble, no `sha256'`/`credential'`/
`lovelace'` views, no `` `mint `` / `script_info` / redeemer reads, no dot paths in code,
no `select/join/align/lookup/covers/0v`, no `require_always`, no `SIGNER-COUNT`, no
`if/then/else`, no `cast`/`constrTag`/`unwrapJust`, ASCII-clean — KRD-13). The one form
not in the fixture — a require-less lambda whose body is the constant `0b` — is exactly
the combination KRD-15(8) routes to review: I confirm it here under KRD-17 ("reject-all
as a policy lambda that never admits" is a permitted posture when the whole policy is
inexpressible), consistent with the accepted W4 precedents CU-103 (ACCEPT W4 r1) and
CU-110 (ACCEPT W4 r2 FINAL) and the W7 sibling CU-133 (same skeleton). Phase 8 authority
spot-checked: q slash-comment rules (authority lines 983-986, 437), percent not a
comment (line 1209), older plan-shaped route for the FC examples (line 1042) — the style
guide's sanction claims hold. Route behavior was not used as the legality test (A3 judged
by sanction; the nonzero exit is evidence per A6 below).

## Class 3 — Idiomaticity (quality): PASS, no findings

Naming (`stakechainLogic`, `compiledValidator` — KRD-11), header/comment placement,
module-qualified datum reference, and the obligations-in-comments + `0b` posture match
the accepted CU-103/CU-110 karda convention verbatim; W7 wave consistency confirmed
against CU-045/CU-057/CU-133 (same four-part skeleton, same lane-id convention
`w7-cu-<nnnn>-karda`). Reads like the campaign's established locked-surface karda idiom.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md (karda section) audited:

- Provenance fields all verified (hashes above; header block complete).
- Sibling-file citations spot-verified in the corpus repo at the pinned commit:
  `types.py:35-60` (twelve StakeChainV1Params fields, names match the header list),
  `types.py:64-69`, `73-86`, `89-101`, `140-150` (six StakeChainV1State fields in source
  order) — all accurate; `util.py:20-30`, `78-92`, `94-108`, `133-139`, `143-150`,
  `166-168`, `181-186` — all accurate; `utils/random.py` weighted_sample semantics as
  described.
- "Deregistration also pays the fee" — verified at source line 627. ✓
- Lane claim `check_integrity` is a dead import — verified by grep (single occurrence,
  source line 6, never called). ✓ (Recorded in the cabol/adabasic/cardalog sections; the
  karda section omits it — a companion-bookkeeping asymmetry, non-policy-bearing; see
  findings.)
- Net-relation sentence present and directionally correct. ✓
- VERIFICATION.md karda data matches my own reproduction (class 6). ✓
- No overstated fidelity: the artifact claims nothing beyond "declares datum shape for
  fidelity only; states no rule; rejects every spend" — and the code is exactly that. ✓

Bias control honored: no translator self-report requested or reconstructed; SOURCE.md /
LIMITATIONS.md treated as claims to audit, credited nothing as proof.

## Class 5 — License/provenance (blocking): PASS

Header carries all required fields (unit-id, corpus-row CC-0114, repo, pin, path, source
sha256, license, purpose, base-commit, date, lane, reviewer). License `unknown` recorded
verbatim — the correct disclosure for this W7 user-ruling promotion row (the user settled
the underlying question 2026-09-30; judged is the disclosure, which neither invents nor
upgrades). Reviewer field `queued` is correct for a first-round artifact (KRD-19(1)).
Lane id `w7-cu-0114-karda` matches the wave convention and coverage.jsonl.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda) records command `dune exec karda -- check <artifact>` via the
_build binary, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`. I reproduced the
gate myself:

- Command run (from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.karda`
- Output: `karda syntax line 1, column 1-line 1, column 1: unexpected character`
- Exit: 1 — identical to the recorded diagnostic and exit, matching the locked-fixture
  baseline rejection (style-guide verification note, HARNESS.md 2026-09-22) and the
  coverage row.

## A6 determination

a6_confirmed = **true**: every locked-surface form used is authority-sanctioned (class 2),
and the parse failure was reproduced and logged by me (class 6). The artifact is
`accepted-pending-route`; the controller re-verifies at the integration gate.

## Checks run (this review)

1. `shasum -a 256` artifact → `7248bf9f…cb99d3c` (matches ask + coverage row).
2. `shasum -a 256` pinned corpus source → `31b9aaab…f8dd5` (matches ask).
3. Full read of `stakechain_v1.py` (730 lines) + line-by-line arm sweep.
4. Reads of `types.py`, `util.py`, `utils/random.py` in the corpus repo (sibling
   citations audit).
5. `_build/install/default/bin/karda check <artifact>` from repo root → exit 1,
   diagnostic identical to VERIFICATION.md.
6. `shasum -a 256` locked fixture → `ad279f33…b6153` (matches style guide pin).
7. Fixture full read; Phase 8 authority HTML greps (slash/percent/route claims).
8. CU-103 / CU-110 karda precedent reads (accepted W4, same posture) + coverage.jsonl
   read-only confirmation of their ACCEPT states and of CU-114's queued W7-r1 row.
9. W7 karda sibling skeleton survey (CU-045, CU-057, CU-133).
10. Forbidden-vocabulary / ASCII / single-entry greps over the artifact's code lines.

## What I did NOT check

- The controller's gate re-runs at the integration gate (future work by definition).
- The `StakeChainStateV1` datum module itself is not present in the artifact or repo
  tree I inspected (it is declared "resolved from the installed module set like the
  fixture's VestingDatumV1"); I did not attempt to compile or resolve it — no build was
  run (per instructions), so module resolvability is carried by the A6 pending-route
  posture and the accepted CU-103/CU-110 precedent, not verified here.
- The four sibling-language cells of this unit (out of scope for this review); the
  unit-level posture divergence (pascard/adabasic/cardalog render a partial upgrade leg,
  karda is reject-all) is a controller reconciliation item per the campaign law, not a
  per-cell defect.
- Lane self-reports beyond what the repo records (e.g. "5/5 provenance_ok",
  in-lane greps) — not independently testable; the underlying facts I could test all
  held.
- No dune build / make was run at any point.

## Findings (all non-blocking observations; no rubric class triggered)

1. **Citation endpoint nit:** header says "The validator (533-731)"; the pinned file ends
   at line 730 (awk NR=730), so the validator spans 533-730. Off-by-one in a prose
   comment; no policy impact.
2. **Citation range nit:** `weighted_sample` cited as `utils/random.py:21-35`; the
   function spans 21-32. The described semantics are correct.
3. **Wording imprecision in LIMITATIONS (karda, containment bullet):** "no bound
   comparison is spellable" is overbroad as a general statement (lower-bound comparisons
   are spellable — fixture line 5). For THIS leg the operative claim is right and the gap
   is honestly recorded: the containment is against a two-sided exclusive interval whose
   bounds are computed by `*` from an output-datum slot number, no upper-bound view
   exists, and KRD-16's pinned helper (`contains(make_from(d), r)`) is a different shape
   from this source's `make_ex_range` — so "the KRD-16 pinning never arises" holds.
4. **Companion asymmetry:** the dead `check_integrity` import (source line 6, never
   called — grep-verified) is disclosed in the cabol/adabasic/cardalog limitation
   sections but not the karda section. Non-policy-bearing (no branch/literal/operator);
   no effect on this cell.

None of these requires a revise round: they alter no policy content, no disclosure
decision, and no verification datum.
