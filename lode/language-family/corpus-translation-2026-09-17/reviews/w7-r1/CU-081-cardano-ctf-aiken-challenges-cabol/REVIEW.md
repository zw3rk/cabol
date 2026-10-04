# REVIEW — W7 round 1 — CU-081-cardano-ctf-aiken-challenges × cabol

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md);
  date 2026-09-30 recorded for the review session run on 2026-10-02.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (W7 review round 1, plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.cabol`
- Source of record: `repositories/Invariant-0/cardano-ctf/43de1e418667/bank_10_transfer/validators/bank.ak`
  (corpus row CC-0081, category Security challenge collection, license GPL-3.0; split pin
  recorded campaign-side at `waves/W7-makeup-selection.md:22,45` — "GPLv3 — exception; split
  pinned").
- Rubric: `reviews/`-sibling `../../REVIEW-RUBRIC.md` (six classes). Style authority:
  `sections/cabol.md` (CBL-01..CBL-30), locked fixture `test/family/locked_fc01/family_vesting_claim.cabol`,
  FC00–FC07, Phase 8 authority.
- Bias control: translator self-report not in repo, not requested, not reconstructed;
  SOURCE.md/LIMITATIONS.md treated as claims under audit, none credited as proof.

---

## 1. Fidelity (blocking) — PASS

Source read in full (bank.ak, 167 lines, sha256 verified — see checks). Every policy-bearing
literal, branch, operator and state transition traces into the artifact or is recorded in
LIMITATIONS.md §cabol with an accurate direction:

| Source leg (bank.ak) | Artifact spelling | Status |
|---|---|---|
| get_config_datum expect chain, account_script_credential = field 1 (23-24; utils.ak:12-26; types.ak:5) | `CALL "read-reference-input-datum-field-bytes" USING WS-CONFIG-POLICY-ID 1` (artifact 250-252); probe fails closed on missing ref input / non-inline datum (verified in implementation) | traced; selection-key divergence disclosed (LIMITATIONS:11) |
| own-input find by own_ref + `expect Script(own_credential)` (25-27) | `count-tx-inputs-at-script(WS-BANK-HASH) == 1` census (259-263); under the spending boundary exactly-one-input-at-own-script ⟹ that input is own_ref | traced; census spelling disclosed (LIMITATIONS:15) |
| exactly-one bank input/output (30-35) | counts == 1 both sides (259-268) | exact |
| lovelace_of in/out, fund_difference (37-38, 63) | `sum-input/output-value-at-script` with empty `x""` operands (269-275) + `COMPUTE WS-FUND-DIFF = WS-BANK-OUT-ADA - WS-BANK-IN-ADA`; exact under the ==1 censuses | exact |
| account output always exists, never closed (49-58) | `count-tx-outputs-at-script(WS-ACCOUNT-CRED) >= 1` + first-datum balance read (283-290) | exact |
| dispatch 2/1/0 account inputs, `_ -> fail @"more than two account inputs not supported for safety"` (71-155, 154) | count ladder (298-312); `REJECT BECAUSE "MORE THAN TWO ACCOUNT INPUTS NOT SUPPORTED FOR SAFETY"` (300-303) — wording of bank.ak:154, case per the 1279:3 uppercase campaign convention | traced |
| transfer: exactly 2 outputs (74), no mint (82), token on both sides (84-104), b1+b2==o1+o2 (106), fund_difference==0 (108) | VALIDATE-TRANSFER (322-355): out-N==2, INSPECT tally==0, aggregate token sums >= 1, `WS-FUND-DIFF IS NOT EQUAL TO 0` reject | conservation leg not restated — disclosed fail-open (LIMITATIONS:13); aggregate presence fail-open in this flow — disclosed (LIMITATIONS:12); both directions accurate |
| deposit/withdraw: one output (115), no mint (117), token in/out (119-129), out==in+fund_diff (131) | VALIDATE-DEPOSIT-WITHDRAW (357-395): all four legs + `read-input-datum-field-int` field 0 + COMPUTE + equality | exact at the one-in/one-out censuses |
| opening: exactly one minted pair, name=="A", qty==1 (135-142), token on output (144-148), fund_diff>=0 (150), balance==fund_diff (151) | VALIDATE-OPENING (397-433): tally==1 ∧ `value-of-mint-asset(x"41")==1` — logically entails the single entry is ("A",1); token sum; `IS LESS THAN 0` reject; balance equality | exact (entries==1 ∧ qty("A")==1 ⟹ the one entry is ("A",1)) |
| final `account_output_datum.balance >= 0` (157-161) | `IF WS-ACCT-OUT-BAL IS LESS THAN 0 REJECT` after flow return (317-319) — first account output, same as source head-of-list | exact |
| `else(_) { fail }` (164-166) | locked TAG 1 SPENDING-INFO boundary is the sole purpose declaration; no SCRIPT-PURPOSE (LD-C3) | traced |
| datum/redeemer unused (16-17); no signature/deadline/amount policy in source | declared opaque (FILLER / plain DATA); none added (A2) | traced |

Support-module facts cited in the banner were verified against the pinned corpus:
types.ak:3-6 (ConfigDatum field order — field 1 is account_script_credential), 9-14
(AccountDatum field 0 = balance, owner never consulted in bank.ak), 22 (`account_token_name =
"A"` → x"41"), 25 (`config_token_name = "CONFIG"`); utils.ak:6-10, 12-26 (token-presence
selection, inline-datum expects). config.ak:16,32 confirms the config token's policy IS the
config validator's own hash, so the probe's script-hash selection key is the right key for
this protocol; the residual first-match divergence is disclosed accurately.

No silent simplification found; no purpose swap. The two substantive fail-open legs
(transfer-flow aggregate token presence; transfer-flow balance conservation unreachable
second datums) plus the config-selection and datum-shape legs are all recorded in both the
banner (artifact 107-137) and LIMITATIONS.md §cabol (lines 11-14), each with the correct
weakening/strengthening direction, and the CBL-28 net-acceptance-relation sentence is
present and correct in both places (artifact 132-145; LIMITATIONS:16). The conservation gap
is inexpressible with the shipped probe set — `read-output/input-datum-field-int` return the
FIRST datum at a credential only (verified in `transform_v3_helpers.ml` at the base pin) and
no second-datum or list-length probe exists (CBL-25) — so this is the CBL-26/CBL-28(a)
recorded-gap posture, not a repairable omission.

## 2. Surface legality (blocking) — PASS; a6_confirmed = true

Every form is sanctioned; nothing invented; no cross-language leakage:

- Locked tagged LINKAGE (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, nested `02 TX-INFO … TAG 0`,
  `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1` with `04 TX-ID PIC X(32)
  USAGE BYTE-STRING` / `04 TX-INDEX USAGE INTEGER`, `FILLER USAGE DATA` + `*>` tails) is the
  LOCK geometry verbatim (LOCK:10-37); TxInfo field positions 0-15 with mint at position 4
  match Plutus V3 and LOCK's own layout. No SCRIPT-PURPOSE on the tagged linkage — LD-C3/CBL-04.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` — accepted-campaign convention
  (CU-088 `.cabol:247`, CU-020 `.cabol:192`, also CU-104/CU-159/CU-213/CU-129).
- `INSPECT MINT-VALUE TALLYING WS-MINT-ENTRIES FOR ANY ASSET OF WS-ACCOUNT-CRED.` —
  grammar-sanctioned (`docs/CABOL - Formal Grammar Specification.md:147`;
  `src/parser/parser.mly:91,1848`), implemented for CARDANO-UPLC-V3
  (`src/cps/transform_validate.ml:1280`), precedent CU-088:293-294 / CU-020:254-255.
- All eight CALL probe names exist in the base-pin dispatch table
  (`git show 2c2700dcc:src/cps/transform.ml`, table lines ≈3566-3595): read-reference-input-
  datum-field-bytes (3587), count-tx-inputs-at-script (3573), count-tx-outputs-at-script
  (3576), sum-input-value-at-script (3574), sum-output-value-at-script (3585),
  read-output-datum-field-int (3583), read-input-datum-field-int (3589), value-of-mint-asset
  (3568). Field-index operands `1`/`0` are integer literals as the probes require.
- `COMPUTE … = … - …` — grammar-sanctioned (Formal Grammar:143); used by 57 corpus .cabol
  artifacts.
- `PIC X(28) VALUE SPACES` disclosed placeholders — CBL-30(3), the CU-084 r2-verified
  spelling; empty `x""` value operands for lovelace — the CU-040 idiom (accepted CU-012/
  CU-132/CU-213/CU-225/CU-043). PIC conventions per CBL-22 (X(28) hashes, X(32) tx-id,
  S9(18) COMP-5 amounts).
- Columns per CBL-02: all 24 Area-A lines (divisions, sections, 01s, paragraphs) at col 8;
  sentences at col 12+; data levels match LOCK/CU-088 geometry; no tabs.
- Token scan clean: no SCRIPT-PURPOSE/PROGRAM-ID/REMARKS/GO TO/STOP RUN/GOBACK, no C-family
  operators, no COPY/import/embedded UPLC (A7).
- **A6 reproduction** (my own run, from the repo root):
  `./_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.cabol`
  → **exit 1**, first diagnostic `error: [CABOL-SYNTAX-ERROR] …CU-081-cardano-ctf-aiken-challenges.cabol:212:36`
  with `Error: Unknown keyword '0'` on the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line —
  the identical rejection mode the style guide documents for LOCK itself at its 10:36
  (sections/cabol.md, A6 caveat, verified 2026-09-22). The rejection stems from the locked
  form, not from any unsanctioned construct; every locked-surface form used is
  authority-sanctioned per the inventory above → **a6_confirmed = true**.

## 3. Idiomaticity (quality) — PASS

Reads like the canonical set: numbered policy-step comments (CBL-23, FC04:49-70 convention,
artifact 244-317), verb-noun paragraphs VALIDATE-BANK / -TRANSFER / -DEPOSIT-WITHDRAW /
-OPENING (CBL-20), WS- prefixed scratch groups (CBL-21), word relationals throughout
(CBL-13), PERFORMed sub-check paragraphs (CBL-16), 16 distinct REJECT reason literals
(CBL-07), banner documenting datum shapes and gaps at length (FC05 convention). Upper-case
REJECT literals are the campaign convention (census 1279 uppercase vs 3 mixed across all
corpus .cabol files). The numeric count ladder (300-312) rather than EVALUATE is sound —
CBL-14's EVALUATE is exercised for redeemer/action strings and `EVALUATE TRUE` is
flagged-unexercised; the ladder mirrors the source's arm order. Two cosmetic, non-blocking
observations (no style rule violated; no revise demanded):

1. Banner line 85-86 says the bank.ak:154 message is "carried verbatim"; the wording and
   order are verbatim but the case is uppercased per campaign convention. A wording nuance
   only — the campaign-wide convention makes the artifact consistent with every accepted
   precedent.
2. Banner lines 61-63 cite "the shipped V3 probe table, src/cps/transform.ml 3609-3649 at
   the base pin"; at that pin the table proper sits at ≈3566-3595 (3609-3649 covers the
   table tail + CALL dispatch machinery). LIMITATIONS:18's companion cite
   "transform.ml:2645-3470 and 3609-3649" has the implementation range right (implementations
   verified at 2676-3403). Line-number imprecision only; every semantic claim in the cited
   ranges was independently verified true.

## 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated; verification data real:

- Both sha256 pins verified by my own `shasum -a 256` runs (artifact e4b95a1f…7712; source
  682a8305…ea76) — matches the ask and SOURCE.md:10.
- All banner/LIMITATIONS support-module line cites check out against types.ak/utils.ak
  (see §1).
- Probe-semantics claims (first-match selection, fail-closed on missing ref input or
  non-inline datum, ScriptCredential-only counting, empty-operand → lovelace, FIRST-datum
  reads) verified in the base-pin implementation (`transform.ml`, `transform_v3_helpers.ml`
  — commands in the checks list).
- "serializers emit no empty token maps, CU-084 note" — the cited note exists
  (CU-084 LIMITATIONS:25) and the claim is sound for the Plutus Value→Data encoding, so
  TALLYING==0 correctly spells `list.is_empty(minted_account_tokens)`.
- The fail-open/fail-closed directions of every recorded gap are stated and correct; the
  CBL-28 net-relation sentence is present in both banner and LIMITATIONS.
- VERIFICATION.md cabol gate data reproduced exactly by my own run (§2). The cabol lane's
  "route NOT run in-lane" disclosure (LIMITATIONS:18) is consistent with the gate being
  controller-run and with what I reproduced.
- W7 license-promotion caveat disclosed in LIMITATIONS:18 as instructed; license value
  GPL-3.0 recorded verbatim, never invented.
- No fabricated data found anywhere in the companions.

## 5. License / provenance (blocking) — PASS

All twelve A1 header fields present and correct (artifact lines 1-12): unit-id, corpus-row
CC-0081, source-repo, pinned commit 43de1e41…, source-path, source-sha256 (verified), license
GPL-3.0 (matches the corpus row and the W7 disposition "GPLv3 — exception; split pinned",
W7-makeup-selection.md:45; disclosure judged per the user's settled 2026-09-30 ruling),
purpose spending, base-commit 2c2700dcc…, date 2026-09-30, lane `w7-cu-0081-cabol` (matches
the W7 lane convention — CU-043:11 `w7-cu-0043-cabol`, CU-044:11 `w7-cu-0044-cabal`→cabol),
reviewer `queued` — correct for a first-round artifact. The split-pin subject selection
(26-project collection pinned to bank.ak) is recorded campaign-side and the header carries
the exact pinned path + hash; the banner scopes itself to the bank validator explicitly.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; I reproduced exit 1 and the
identical first diagnostic (212:36) with my own run of the exact binary the ask names. The
underlying locked-form rejection mode matches the style guide's A6 documentation for LOCK.

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source — both match the pinned values exactly.
2. Read bank.ak, types.ak, utils.ak, config.ak in full from the read-only corpus root.
3. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
4. `./_build/install/default/bin/cabol parse <artifact>` → exit 1,
   `error: [CABOL-SYNTAX-ERROR] …:212:36` / `Error: Unknown keyword '0'` (A6 reproduction).
5. `git show 2c2700dcc…:src/cps/transform.ml` greps: all eight CALL probe names present in
   the dispatch table; implementation regions read for count/sum/read/value-of-mint-asset
   (2676-3403) and dispatch table (3555-3600).
6. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` reads:
   bounded_count_inputs_at_script_lookup (1124+, ScriptCredential-only counting),
   bounded_read_reference_input_datum_field_lookup (2565+, first-match, fail-closed on
   missing input and non-inline datum), sum_input_value_at_script_lookup (1793+,
   Script-hash filter + value_of_asset_lookup), value_of_asset_lookup (586+, empty
   policy/name keys select the lovelace entry), AcceptStmt → THalt (transform.ml:2232-2233).
7. Grep sanction checks: `ANY ASSET OF` in parser.mly/parser.automaton/Formal Grammar/
   transform_validate.ml; MAP-OF precedents CU-088:247 / CU-020:192; TALLYING census across
   the corpus; COMPUTE in Formal Grammar:143 and 57 corpus artifacts; empty-`x""` lovelace
   operands in accepted units; `VALUE SPACES` per CBL-30(3)/CU-084.
8. Campaign-convention censuses: REJECT-literal casing 1279 upper / 3 mixed; W7 lane ids
   (CU-043/CU-044 headers); CU-084 LIMITATIONS:25 "serializers emit no empty inner token
   maps" note exists.
9. Column-discipline audit (awk): 24 Area-A lines at col 8, sentences at col ≥12, data
   levels at LOCK/CU-088 geometry; no tabs.
10. Forbidden-token scan: no SCRIPT-PURPOSE (code), PROGRAM-ID, REMARKS, GO TO, STOP RUN,
    GOBACK, `==`/`!=`/`&&`/`||`, COPY, embedded UPLC.
11. `waves/W7-makeup-selection.md` read for the CC-0081 split pin and license disposition.

## What I did NOT check

- The four sibling-language artifacts in the unit (.pascard/.abas/.karda/.clog) — out of
  scope for this per-artifact review; their LIMITATIONS sections were read only where the
  cabol section referenced shared facts. Unit-level posture divergence (pascard fail-open vs
  adabasic/cardalog/karda fail-closed) is flagged in those sections as a controller
  reconciliation item, which per the ask is not a per-cell defect.
- SOURCE.md's "5/5 provenance_ok" claim about the other four lanes' internal verification —
  not testable from the cabol cell; the cabol cell's own provenance is verified by my hash
  runs.
- The CU-084 round-1 "#151" review-ticket number cited for the VALUE-width behaviour — the
  behaviour itself is confirmed by the style guide's own CBL-30(3) text, so the citation was
  not chased further.
- Runtime/UPLC execution of the artifact (no build permitted; also meaningless pre-route) —
  semantics were verified against the base-pin compiler source, not by execution, exactly as
  the artifact's own records state.
- Corpus-side metadata beyond the given row (no corpus catalogue files were opened other
  than the pinned repository files; the corpus root was only read and hashed).

## Result

Zero blocking findings in all six rubric classes; two cosmetic non-blocking observations
recorded in §3. The artifact is the strongest expressible-subset rendering of bank.ak on the
locked cabol surface this reviewer has seen in the campaign, with an unusually precise gap
ledger. **ACCEPT**, recorded as accepted-pending-route per A6 (a6_confirmed = true, route
rejects on the locked form at 212:36 exactly as LOCK does at its own tagged-LINKAGE line).
