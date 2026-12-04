# REVIEW — CU-115-teddyswap-uada × adabasic (W7 round 1)

- **Verdict:** ACCEPT (accepted-pending-route per A6: a6_confirmed = true; the pre-lock
  route rejects the locked surface, reproduced below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30 (review executed 2026-10-02 session)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Round:** W7 r1 (campaign plan T-21); artifact not previously through a review round —
  header `reviewer: queued` is correct per ABA-24(1).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.abas`

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: `CONTRACT FamilyTeddySwapUAda` / `TARGET PlutusV3` /
`VALIDATOR UAda` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT`
(fixture `test/family/locked_fc01/family_vesting_claim.abas:1-15`; Phase 8 ledger
LD-A3, `phase8-action-ledger.json` actions[12]); `SELECT CASE REDEEMER` /
`CASE <name>` / `CASE ELSE` / `END SELECT` and `REJECT "…"` (LD-A4 supplemental
example, actions[13], verbatim shape `SELECT CASE REDEEMER … CASE Refund REJECT
"refund is unavailable" CASE ELSE REJECT "unsupported redeemer" END SELECT`);
apostrophe comments only (LD-A3). No USES and no DIM — legal (ABA-01 marks `USES*`
optional; nothing needs decoding) and precedent-backed (CU-083, CU-104, CU-113
all ship 0 USES / 0 DIM — verified by grep this session). No `*>`, no REM, no
cross-language forms (grep: 0 hits each). (b) The parse failure is reproduced and
logged: my run and VERIFICATION.md agree byte-for-byte (below).

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact →
   `74053f6fb73383124cc51bdd8158cda6b6d058540c5903ba21ca4f0fe104e302` — matches the ask.
2. `shasum -a 256` on
   `…/cardano-smart-contract-corpus-2026-08-29/repositories/teddy-swap/uada-contracts/b961f5e9b251/uada/onchain/uada.py`
   → `2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a` — matches the
   corpus record of record. Source read IN FULL (216 lines) plus sibling
   `uada/onchain/util.py` (180 lines).
3. Parse gate, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.abas`
   → **exit 1**, first diagnostic
   `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.abas:120:1: [ABAS-E2101] TARGET requires a dotted target name`
   — identical to VERIFICATION.md's adabasic entry (exit 1,
   parse-rejected-route-prelock, same first line). Line 120 is `TARGET PlutusV3`,
   the locked spelling (ABA-03; fixture line 2); the pre-lock route demanding a
   dotted name is exactly the expected locked-vs-prelock divergence — evidence,
   not a defect.
4. Phase 8 authority sweep (`phase8-action-ledger.json`, AdaBasic actions LD-A2/LD-A3/
   LD-A4): confirms `SPENDING CONTEXT` as the only purpose boundary described, the
   `SELECT CASE REDEEMER`+`CASE ELSE`+`REJECT "…"` supplemental shape, and "the
   compiler never manufactures a branch".
5. Corpus row audit: `catalogue/tables/contract_catalogue.jsonl` CC-0115 →
   "Script purpose: Minting + spending + rewarding", no license field;
   `licenses/teddy-swap/uada-contracts/` exists but is **empty**; the pinned checkout
   root has **no LICENSE file** (`ls` of `repositories/teddy-swap/uada-contracts/b961f5e9b251/`:
   build, poetry.lock, pyproject.toml, README.md, report, test, uada, logos only).
   → header `license: unknown` is accurate, verbatim, neither invented nor upgraded.
6. Precedent audit: read in full CU-017 (pilot, ABA-22 DO ladder), CU-113 (W3) `.abas`;
   grepped CU-083/CU-104/CU-113 for `^USES`/`DIM ` (all 0/0). CU-115's ladder shape,
   per-arm comment placement, indentation (4/8/12 spaces — byte-checked with `cat -A`),
   purpose-header wording ("multi-purpose; built as spending", CU-113's
   "dual-purpose; built as spending" convention), and no-USES/no-DIM convention all
   match accepted precedent.
7. Lane-id survey: `grep -h "' lane:" …/*/*.abas` → wave convention is
   `w<N>-cu-<NNNN>-adabasic` (w6-*, w7-* observed); `w7-cu-0115-adabasic` conforms
   (ABA-24(2) unit-based id; the retired `pilot-cc-NNNN` form is absent).
8. Layout hygiene: 0 tabs, 0 trailing-whitespace lines, longest line 83 chars
   (`grep`/`awk`).
9. Statement sweep: 0 ACCEPT, 0 REQUIRE, 2 REJECT — matches the claimed accepts-nothing
   posture; every SELECT path terminates in a REJECT (ABA-05 satisfied).
10. W7 selection doc (`waves/W7-makeup-selection.md:49`): CU-115 listed, main source
    `uada/onchain/uada.py`, "promoted 2026-09-23" (T-28 row) — consistent with
    SOURCE.md's wave framing.
11. LIMITATIONS' opshin grounding citation: pinned corpus copy
    `repositories/OpShin/opshin/870817746fec/opshin/std/fractions.py:247-248` exists
    and defines `ceil_fraction` there — citation accurate.

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source validator (uada.py:119-215) is tri-purpose with all legs context-heavy;
none is expressible on this surface. Audit result: every policy-bearing element is
either traced in the artifact's owed-policy comment block with accurate citations or
recorded in LIMITATIONS.md §adabasic:

- Minting leg (138-145 → check_withdrawal_invoked 70-80): artifact comment lines
  29-34; LIMITATIONS line 45. Citation-checked against source bytes.
- Spending leg (147-162): withdrawal coupling + NFT presence via
  `token_present_in_output` (util.py:158-167, `> 0` verified) in the input at
  `unique_nft_input_index`; artifact lines 36-43; LIMITATIONS lines 48-49.
- Rewarding leg (163-213): lovelace sums (37-51, 54-67), `expected_diff = locked -
  unlocked` (178), `check_mint_exactly_n_with_name` (util.py:137-145 — the
  "missing mint entry raises" claim matches the dict-subscript `mint[policy_id][name]`
  at util.py:144), auth-NFT reference input (184-189), `UAdaFeeParams` (18-31, fields
  verified), `compute_fee` = max(min, ceil(pct·vol)) with Nothing→min (83-96, verified
  line-by-line), burn/negative direction split (194-213), 1_000_000 threshold and
  treasury payout (99-116); artifact lines 45-70; LIMITATIONS line 47.
- Else-branch assert False (214-215): rendered as `CASE ELSE REJECT "invalid purpose,
  datum or redeemer combination"` — the source's own message (capitalization dropped,
  not policy-bearing).
- Literals/parameters: token name b"uADA" (170), fee threshold 1_000_000 (110),
  CONSTR_IDs, and the `parameter_auth_nft_policy_id` compile-time parameter all
  recorded (artifact lines 52, 58, 67, 95-98; LIMITATIONS line 51 — not carried, with
  the correct ABA-16/ABA-24 grounding: no constant-literal spelling exists and there
  is no datum record to relocate into).
- Net relation stated per ABA-22: artifact accepts nothing, strictly stronger than
  the source, "must not be deployed in the source's place" (artifact lines 109-118;
  LIMITATIONS line 53). Verified against bytes: 0 ACCEPT / 0 REQUIRE / 2 REJECT, both
  SELECT arms covered (CASE + CASE ELSE), every path terminates (ABA-05/LD-A4).
- Purpose not swapped: header discloses `minting/spending/rewarding (multi-purpose;
  built as spending)` matching the corpus row's "Minting + spending + rewarding";
  spending is the only purpose this surface can host (ABA-20), and the two dropped
  purposes are recorded as gaps — the recording is judged complete and honest.

No silent simplification found.

### 2. Surface legality (blocking) — PASS

Form-by-form sanction sweep in the A6 section above: fixture + LD-A3 + LD-A4 cover
every construct used. No invented syntax, no pre-lock forms (`Cardano.PlutusV3`,
`WITH`, `MATCH/WHEN`, `TRANSACTION_*` builtins all absent), no cross-language
leakage, no pseudo-imports or fabricated schema module (the no-USES decision is the
ABA-03-correct one — `grep -rn "uada|UAda" src/ test/` returns nothing, so no schema
module exists; CU-083/CU-104/CU-113 precedent verified).

### 3. Idiomaticity (quality) — PASS

Layout byte-matches the CU-017 accepted ladder shape (indent levels 4/8/12, per-arm
rationale comments, CASE ELSE closing the totality); naming follows ABA-17
(`FamilyTeddySwapUAda`, short `Ctx`); the fail-closed ladder is the ABA-22 rung-b
shape with one REJECT per leg; the header/purpose conventions match CU-113. No
non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md §adabasic audited: both sha256s
re-verified; every uada.py/util.py line citation in the artifact checked correct;
"no schema module exists" verified by repo grep; "no arithmetic on the locked
surface", "no withdrawal-map context projection" (ABA-08), "bare SELECT CASE only"
(ABA-12/ABA-20) each verified against the style guide/authority tables; the
accepts-nothing posture verified against bytes; the license-'unknown' claims verified
against the corpus catalogue, the empty licenses dir, and the LICENSE-less pinned
checkout; the lane's opshin ceil_fraction grounding citation verified in the pinned
corpus copy. Nothing overstated; no missing limitation found (see observations below
for two non-blocking notes). No verification data fabricated — the parse evidence
reproduces exactly.

### 5. License/provenance (blocking) — PASS

Header carries all twelve ABA-02/checklist-A1 fields (unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256, license, purpose,
base-commit, date, lane, reviewer), all values verified correct; key spelling is the
campaign-wide lowercase-dashed form used by every accepted artifact (CU-017/CU-113
et al.). `reviewer: queued` correct for a first-round artifact. License disclosure
judged per the W7 law: 'unknown' recorded exactly as the (empty) corpus record
states, disclosed consistently in header + SOURCE.md + LIMITATIONS; the underlying
promotion question was settled by the user on 2026-09-30 and is not re-litigated
here.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; my independent run
reproduced exit and diagnostic identically (check 3 above).

## Findings

**None blocking.** Non-binding observations for the controller:

1. **Unit-level posture divergence (reconciliation item, not a cell defect).**
   SOURCE.md records cabol rendering the rewarding arm as its subject, pascard and
   adabasic the spending leg, cardalog a tri-purpose header, karda no on-chain entry.
   Per the review ask this is a cross-language reconciliation item for the
   controller; this cell's own subject disclosure is complete and precedent-conformant.
2. **Source docstring misnomer not re-recorded in the adabasic LIMITATIONS section**
   (uada.py:127 says `one_shot_nft_policy_id`; the real parameter is
   `parameter_auth_nft_policy_id`). The karda/cardalog sections record it; the
   adabasic section does not. The artifact itself uses the correct name throughout
   and the misnomer is source prose, not policy — per the CU-083 prose precedent this
   is not a required record; no action requested.
3. **REJECT message capitalization** differs from the source assert string
   ("invalid…" vs "Invalid…", uada.py:215). Message text is not policy-bearing on
   this surface; no action requested.

## What I did NOT check

- No dune/make builds (forbidden by the ask); the adabasic binary used was the
  existing `_build/install/default/bin/adabasic`.
- The other four languages' artifacts in this unit were not reviewed (per-cell scope);
  only their SOURCE.md/LIMITATIONS/VERIFICATION.md disclosures were read.
- The controller's "5/5 provenance_ok" claim about all five lanes was not audited
  beyond this cell (this cell's provenance independently verified).
- Corpus code was never executed; the corpus tree was only read and hashed.
- No claim from SOURCE.md/LIMITATIONS.md was credited as proof; each was audited
  against artifact bytes, corpus files, or the style authorities as reported above.
