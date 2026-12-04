# REVIEW — CU-226-bifrost-bridge x cardalog (W7 round 2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed below)
- **a6_confirmed: true**
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30 (review round executed 2026-10-02).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Round:** W7 review round 2 (campaign plan T-21/L-5 — second and final revise
  round; a REVISE here escalates to the controller and does not loop again).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog`
  (310 lines; 20 code lines — 4 skeleton directives, 12 LD-D3 directive lines, 4
  ground integer facts — and 290 header/comment lines), sha256
  `e97fb5875af6729214f36a85aa95a9a2727d02523df0a982746f4bf49cf161c9` — recomputed
  this session, matches the pinned value in the review ask.
- **Source of record:** `repositories/FluidTokens/ft-bifrost-bridge/3a6f29eb7c34/onchain/validators/bitcoin/peg-in.ak`
  (1333 lines), read IN FULL this session, sha256
  `68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6` — recomputed
  this session, matches the corpus row and the artifact header.

---

## 0. Verdict rationale in one paragraph

All four round-1 corrections were applied exactly (§1). Scored afresh under all six
rubric classes, the artifact's operative record verifies end to end under my own
reproductions: every policy-bearing element of the 1333-line tri-purpose source is
traced to the header or LIMITATIONS.md with spans I re-checked line by line; the tag
facts re-derive from the sha256-verified sibling declaration order; the reject-all
CLG-17 rung (b) posture and its strictly-stronger net acceptance relation are
correct; the 20 code lines are exhaustively fixture-skeleton + LD-D3-supplemental +
ground facts, all authority-sanctioned; and the parse gate reproduces byte-for-byte
modulo the expected comment-revision line shift. One residual defect exists and is
recorded as finding F-A (non-blocking): the header sweep sentence's clause "zero
arithmetic operators in code lines" is verifiably false — four `+` sites exist in
campaign code lines (CU-018:184-185, CU-023:217, CU-039:178), all in W2-era
accepted artifacts that were inside the swept set at the lane's session. The clause
is comment-only and inoperative: none of the fourteen recorded gaps rests on
arithmetic absence (gap 12, the arithmetic-adjacent time fence, is grounded on
operand unreachability in both header :149-151 and LIMITATIONS :96, and I verified
no other gap's ground touches arithmetic), so no fidelity, legality, license or
parse-evidence decision changes with it corrected. It is not overstated fidelity, a
missing limitation, or fabricated verification data (the honesty REJECT triggers),
and under this round's verdict law ("REVISE only for a defect serious enough to
block acceptance") a five-word erratum in supporting prose does not block
acceptance — it is recorded here for the controller. Notably, the round-1 review
itself miscertified this clause as reproduced (its §4 note asserts "zero arithmetic
operators in code lines" among the invariants that reproduce); my census corrects
that record, and the revise lane cannot be faulted for a correction nobody ordered.

## 1. Round-1 corrections — verification on current bytes

1. **F-1 (sweep strata sentence) — applied-exactly.** Artifact :84-91 now reads:
   "the only relations attested in code positions are tx_signer/2,
   tx_validity_start/2, tx_redeemer_constr/1, tx_output/2 and
   tx_validity_strict_after/1; the pre-lock views tx_validity_lower/1,
   tx_signatory/1, tx_redeemer_message/1, tx_signed_by/1 (with
   tx_redeemer_sha256/1) are attested only in comment records and in the FC00-FC07
   pre-lock example code, never in campaign code positions" — verbatim the
   round-1 §7.1 prescription. My independent census over all 154 campaign .clog
   files (comment lines stripped) confirms every clause: code lines contain exactly
   tx_output( (13), tx_redeemer_constr( (163), tx_signer( (107), tx_validity_start(
   (91), tx_validity_strict_after( (6) and ZERO occurrences of the five pre-lock
   names; those five are attested in FC00-FC07 pre-lock code (FC01
   `cardalog/refund.clog:8` tx_signatory; FC02 `cardalog/port.clog:3,9`
   tx_redeemer_message; FC05 claim/dispatch tx_validity_lower; FC06
   `cardalog/port.clog` tx_redeemer_sha256 + tx_signed_by) and in campaign comment
   records (CU-227:51-53,60; CU-228:59; CU-229:72; CU-214:78-79; CU-212:81;
   CU-167:62; CU-226's own header).
2. **F-2 (comparison-operator claim) — applied-exactly.** Artifact :94-95 now
   reads "comparisons occur only over ground relation outputs" — the round-1 §7.2
   prescription. Verified against the operator census (<=7, >=40, strict-<50,
   strict->20) and spot-checked contexts: every comparison's operands are ground
   (relation outputs, head-bound datum fields, or literals), e.g. CU-018:181
   `1 <= SellerOutputCount` (count output), CU-023:217 `From > EndReveal + Delta`
   (tx_validity_start output vs head-bound datum fields). Residual nuance —
   operands include literals and datum fields, not strictly relation outputs — is
   inherited verbatim from round-1's own prescribed wording and is not counted.
3. **F-3 (CLG-12 LIMITATIONS note) — applied-exactly.** LIMITATIONS.md:102 now
   reads: "The `predicate/argument/determinism` directive forms used for the four
   tag facts are authority-sanctioned supplemental forms (LD-D3), not
   fixture-attested — pending-route (A6)." — the CU-017-worded note round-1 §7.3
   ordered, satisfying CLG-12's "note that in LIMITATIONS.md when used".
4. **F-4 (test-module span) — applied-exactly.** Artifact :243 and LIMITATIONS.md
   :103 both now cite "(:526-1333)"; the source file has exactly 1333 lines
   (`awk END{print NR}`), with the test banner at :526-529 and the last test
   closing at :1333. The sibling cabol/pascard/adabasic/karda sections already
   said 526-1333 and are now consistent.

## 2. Fidelity (blocking) — PASS

Source read in full (1333 lines): `peg_in_validator(oracle_policy_id,
config_nft_policy_id)` (:95-98) with mint (:99-212; burn-only arm :109-115 `[] ->
True`, single-mint arm :116-209, `_ -> False` :210), withdraw (:214-497; Close
:237-337, CompletePegIn :338-495), spend (:499-519), `else(_) { False }`
(:521-523), and the Aiken test module (:526-1333). Every policy-bearing element
traced to the artifact header or the LIMITATIONS cardalog section, with source
spans re-verified line by line this session:

- Mint: is_input_ref_spent (:101-103), minted_positive filter (:105-108), oracle
  reference input by policy quantity (:118-125), ChainState decode (:124-125),
  script-credential output filter (:127-130), peg_in_amount_positive (:134-136),
  correct_asset_name (:139), output_has_unique_token (:142-146),
  output_has_correct_datum (:148-150), block-header MPF inclusion (:152-159), tx
  merkle proof (:160-169), deposit_bound (:179-186), created pinned to the finite
  upper bound (:194-197), the nine-conjunct `and` (:198-208) — all enumerated at
  artifact :30-45 and gapped at LIMITATIONS :85-98 with matching spans.
- Close: authorize_action/create_auth over five tx fields (:243-252), NeverSwept
  is_entirely_after + mpf.miss (:258-283), Duplicate mpf.has with no timeout
  (:284-310), PIR NFT present (:313-317) and burnt (:320-324), no bridged-token
  mint (:328-329) — artifact :50-59, LIMITATIONS :85-97.
- CompletePegIn: single-NFT + burn (:362-367), read_bridge_state + spi_root
  membership (:373-389), BIP-322 digest + verify_keypath (:400-414), recipient and
  exact-amount binding (:417-423), CPI insert/exclusion/NFT/value/address
  constancy (:427-475), exact fBTC mint (:478-482) — artifact :60-70.
- Spend: own-input find + Script hash (:505-509) and the withdrawals scan
  (:510-518) — artifact :20-22, gap 8, LIMITATIONS :92.
- Constants and parameters recorded, never fabricated: mint_tag hex
  `4246522d6d696e742d7631` decodes to "BFR-mint-v1" (`xxd -r -p`, run this
  session); 2_592_000_000 = 30 days in ms (python3, run this session); "BIFCFG"/
  "CPI"/"BSS"/"fSAT" verified at constants.ak:17/24/31/35 (read this session,
  sha256 d0f31ac5...); oracle_policy_id/config_nft_policy_id disclosed as
  un-relocated with no call site (header :221-226, LIMITATIONS :100).
- Tag facts verified independently: `types/peg-in.ak` (sha256 0b920ade...,
  recomputed) declares Close (:74) before CompletePegIn (:85) and NeverSwept
  (:49) before Duplicate (:58) — grep-verified line numbers — so
  Close=0/CompletePegIn=1/NeverSwept=0/Duplicate=1 under Aiken
  declaration-order tagging (CU-089 precedent). The four artifact facts
  (:297-300) match.
- Purpose never swapped: tri-purpose recorded in header declaration order
  (:8, :72-74); zero purpose constructors in the artifact's 20 code lines
  (exhaustive list in §3).
- Net acceptance relation correct: no clause for the exported entry → empty
  acceptance set → strictly STRONGER than the source (which conditionally accepts
  all three handlers, e.g. :198-208, :330-336, :483-494, :510-518); the
  not-deployable warning is present (header :187-196, LIMITATIONS :83).
- Test module exclusion disclosed (header :242-244, LIMITATIONS :103) per campaign
  convention.

No silent simplification found: every inexpressible leg carries a source-spanned
entry in both header (gaps 1-14, :96-163) and LIMITATIONS (:85-98).

## 3. Surface legality (blocking) — PASS

The complete code-line inventory (awk over non-comment lines, this session):
`:- module(cu226_bifrost_bridge, [peg_in_gate/1]).` (:273),
`:- use_module(cardano_plutus_v3).` (:274), `:- plutus(v3).` (:276),
`:- export_validator(peg_in_gate/1).` (:277) — the locked fixture's skeleton
(fixture :1-2, :5-6, same forms); twelve `:- predicate/argument/determinism`
directive lines (:284-295) in the LD-D3 authority-sanctioned shape (CLG-12;
CU-017:36-50 precedent), now noted in LIMITATIONS per CLG-12 (F-3); four ground
integer facts with final periods (:297-300) in the FC05 dispatch claim_tag/cancel_tag
shape (CLG-08). No datum module import is disclosed and precedented (header
:234-236; CU-161/CU-229); no traversal_bound is correct because no clause
enumerates anything (LD-D2/CLG-13, header :236-237). No clause for the exported
entry is the CLG-17 rung (b) sanctioned posture. No cross-language leakage: the
only `[` in the file is the module export list's (the fixture's own line-1 form).
All 290 comment lines are percent comments; zero `/* */` or `#` forms (grep);
non-ASCII (27 em-dash lines, grep `[^ -~]`) is confined to comments — the accepted
CU-017 precedent carries the same. A3 judged by sanction, not route acceptance
(§7).

## 4. Idiomaticity (quality) — PASS

Naming and layout follow the campaign conventions: `cu226_bifrost_bridge` module
atom (CLG-02/CLG-14), `peg_in_gate/1` policy-descriptive entry, `*_tag/1`
predicate family (CU-017/CU-161 precedent), provenance-first header (CLG-01, all
twelve fields at :1-12) with technical sections modeled on FC05 dispatch.clog:1-3.
The round-1 F-3 deviation (missing CLG-12 supplemental-form note) is now cured at
LIMITATIONS:102. No non-idiomatic-but-legal constructs remain; no rewrite
suggestions issued.

## 5. Honesty (blocking) — PASS, with one recorded non-blocking erratum (F-A)

I audited every testable claim in SOURCE.md and LIMITATIONS.md (cardalog sections)
and the header's evidence claims, re-running the underlying checks myself:

- All fidelity, posture, tag, hash, span and net-relation claims verified (§2, §6,
  §7). The six sibling sha256s cited at header :250-261 all recompute (§9).
- Purpose sweep (header :74-81): reproduced on the current 154-file set — 218/218
  purpose-bearing code lines are spending_script, minting_script/rewarding_script
  appear only in comments (CU-084:33 "would-be minting_script/1" and CU-083:45,62
  "would-be withdraw_script/1" citations verified by reading those lines). The
  header's session counts (138 artifacts / 197 lines) are stale-but-scoped session
  records: internally consistent (127 pre-W7 .clog files at 0851e64b7^ via
  `git ls-tree`, +11 in-wave = 138; W7 commit 0851e64b7 added 216 files, modified
  0) and their invariants reproduce at 154/218 today — round-1 disposition
  unchanged, not a finding.
- Export sweep (header :183-184 "138/138 ... export an entry"): 154/154 today.
- **F-A (recorded, non-blocking):** the corrected sweep sentence's clause "zero
  arithmetic operators in code lines" (artifact :93-94) is verifiably false.
  Counterexamples in campaign code lines: CU-018
  `CU-018-cardano-foundation-template-escrow-scalu.clog:184-185`
  (`TotalToSeller >= EscrowAmount + InitializationAmount,` /
  `EscrowAmount + InitializationAmount >= TotalToSeller.`), CU-023
  `CU-023-cardano-foundation-template-lottery-aike.clog:217`
  (`From > EndReveal + Delta.`), CU-039
  `CU-039-cardano-foundation-template-vault-aiken.clog:178`
  (`From > WaitTime + LockTime.`) — four `+` tokens; `*` 0, `-` 0 (excluding the
  `:-` arrow), `/` 0 outside `name/arity` indicators. All three files are W2-era
  artifacts (git last-touch fca9f8954 / f691684c1), inside the swept 138 at the
  lane's session and unmodified since, so the clause was false at sweep time too.
  Assessment: comment-only and inoperative — I checked each of the fourteen gaps'
  grounds and none rests on arithmetic absence; the arithmetic-adjacent gap 12 is
  grounded on operand unreachability (header :149-151 "its operand datum.created +
  peg_in_close_timeout_ms is unreachable through gaps 6 and 10"; LIMITATIONS :96),
  which holds independently since no spellable withdrawal-purpose head, datum
  access or redeemer channel exists for those operands (gaps 6/10, verified
  attestations in §1/§3). Not overstated fidelity, not a missing limitation, not
  fabricated verification data — the REJECT triggers do not fire; the direction
  (understating the attested surface) could only have over-justified a gap that in
  fact stands on other grounds. Provenance note: the round-1 review's §4
  reproduction asserted this clause held ("zero arithmetic operators in code
  lines" among reproduced invariants) — that certification was itself in error,
  and the revise lane applied exactly the corrections round 1 ordered. Under the
  round-2 verdict law this erratum is not serious enough to block acceptance;
  suggested five-word erratum for the controller's record: replace "zero
  arithmetic operators in code lines" with "no arithmetic over unground operands"
  (or enumerate the four `+` sites).
- Remaining clauses of the same sentence all verify: zero hash/crypto/merkle
  invocations in code lines — the only merkle-flavored code-line hits are module
  atoms (cu085_merkleized_validator, cu228_scalus_merkle_tree,
  cu229_scalus_merkle_patricia_forestry), matching the header's parenthetical;
  zero mint / reference-input / withdrawals / input-indexing relations in code
  lines (grep over all 154 files, comments stripped); the hash-flavored pre-lock
  views are exactly tx_redeemer_sha256/1 and tx_signed_by/1 (FC06 port.clog),
  which read redeemer preimages (header :102-105, CU-229 wording).

## 6. License / provenance (blocking) — PASS

Header (:1-12) carries all required fields with values verified independently:
unit-id CU-226-bifrost-bridge, corpus-row CC-0226, repo
FluidTokens/ft-bifrost-bridge, commit 3a6f29eb7c3458a73b67df632d263d2be902760e,
path onchain/validators/bitcoin/peg-in.ak, source-sha256 (recomputed, matches),
license `unknown` carried verbatim — a W7 user-ruling promotion with an empty
corpus license record, disclosed at header :266-267 and LIMITATIONS :105 (the
disclosure is judged per the ask, not the settled license question; it is verbatim
and complete), base-commit 2c2700dcc..., date 2026-09-30, lane
`w7-cu-0226-cardalog` (CLG-19.2 unit-based form), reviewer `queued (a senior
review is pending; you never self-accept)` — queued-plus-prose is the correct
reviewer state for an artifact not yet accepted at this round (the ask says so;
CLG-19.1). Purpose `minting+withdrawal+spending`. SOURCE.md cardalog section's
claims verified; its "197/197 purpose-bearing code lines are spending_script"
statement is session-scoped and its invariant reproduces as 218/218 today.

## 7. Parse evidence (blocking) — PASS, reproduced

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cardalog check \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog
```

Output: `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog:273:33-273:33: invalid character '['`,
exit 1. VERIFICATION.md's cardalog entry records the same mechanical state
(`parse-rejected-route-prelock`), exit 1 and `invalid character '['` diagnostic at
271:33 — the pre-revision line number; the comment-only revision moved the module
line from 271 to 273, which the review ask pre-declares expected ("record your own
diagnostic and judge the state, not the stale line number"). Position 273:33 is
the `[` of `:- module(cu226_bifrost_bridge, [peg_in_gate/1]).` — the locked
fixture's own line-1 form; I ran the fixture through the same route as a control
(`cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
`...family_vesting_claim.clog:1:33-1:33: invalid character '['`), confirming the
rejection is at a locked-sanctioned form — evidence, not a defect. **a6_confirmed:
true**: every locked-surface form the artifact uses (fixture skeleton, LD-D3
supplemental directives, ground facts) is authority-sanctioned (§3), AND the parse
failure is reproduced and logged (VERIFICATION.md + this dossier). The artifact
records as accepted-pending-route.

## 8. Findings and controller notes

- **F-A (non-blocking erratum):** artifact :93-94 "zero arithmetic operators in
  code lines" is false (CU-018:184-185, CU-023:217, CU-039:178 — four `+` sites in
  W2-era accepted artifacts, present in the swept set). Inoperative for all gap
  determinations (§5); suggested erratum wording in §5. This also corrects the
  round-1 record, whose §4 note miscertified this clause as reproduced.
- **Reconciliation item (controller, not a per-cell defect, per the ask):** the
  unit's five languages took five postures — cabol expressible-subset at minting,
  pascard clauseless shell routed at spending with rewarding in header, adabasic
  spending shell fail-closed, karda no-export, cardalog reject-all export — each
  individually disclosed (SOURCE.md :21-45, LIMITATIONS per-language sections,
  artifact :262-265); CLG-18 asks the controller to reconcile the unit's
  subject/posture story across languages.
- VERIFICATION.md's cardalog diagnostic line number (271:33) predates the revision;
  current bytes fail at 273:33 — expected per the ask, no action required beyond
  this record.

## 9. Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256`: artifact → `e97fb587...61c9` (matches ask); source →
   `68a46ce2...74c6` (matches corpus row and header); locked fixture →
   `a806be07...2ff5` (matches style-guide pin `sections/cardalog.md:7`); six
   sibling modules (types/peg-in.ak, constants.ak, utils.ak, authorizer.ak,
   bip322.ak, bitcoin.ak) → all match header :250-261 citations (see SHA256SUMS).
2. Full reads: source (1333 lines), artifact (310), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture;
   round-1 REVIEW.md (w7-r1 dossier).
3. Parse gate reproduction (§7) + fixture-through-route control.
4. Tag-fact verification from sha256-verified `types/peg-in.ak` declaration order
   (grep -n: NeverSwept :49 < Duplicate :58; Close :74 < CompletePegIn :85;
   PegInMintRedeemer :35; PegInWithdrawRedeemer :113).
5. Cited-line verification in siblings: constants.ak:17/24/31/35 ("BIFCFG"/"CPI"/
   "BSS"/"fSAT"), utils.ak:12-14 (hash_output_ref)/:16 (safe_list_at)/:29
   (get_config_as_data_list)/:101-108 (get_mpf_from_output, bitcoin_hash
   double-SHA256), bip322.ak:125 (verify_keypath)/:143 (hex_lower),
   authorizer.ak:16 (create_auth)/:42 (authorize_action), bitcoin.ak:285
   (deposit_binding_ok), types/general.ak:6-12 (AuthorizationMethod five arms)/
   :35-38 (ChainState).
6. `xxd -r -p` mint_tag decode → "BFR-mint-v1"; python3 30-day-ms → 2592000000.
7. Corpus sweeps over all 154 campaign .clog files (comment lines stripped via
   awk): purpose-ctor census (218 spending_script, 0 others in code lines);
   export_validator 154/154; tx_ call census (tx_output 13, tx_redeemer_constr
   163, tx_signer 107, tx_validity_start 91, tx_validity_strict_after 6; zero
   code-line hits for tx_validity_lower/tx_signatory/tx_redeemer_message/
   tx_signed_by/tx_redeemer_sha256); comparison-operator census (<=7, >=40,
   strict-<50, strict->20); arithmetic census (+4 — F-A; *0, -0 excluding `:-`,
   /0 outside name/arity); hash/crypto/merkle census (only three module atoms
   contain "merkle"); mint/reference-input/withdrawals/input-indexing census (0).
8. FC00-FC07 attestations of the pre-lock views (FC01 refund:8; FC02 port:3,9; FC05
   claim/dispatch; FC06 port tx_redeemer_sha256/tx_signed_by; FC06 dispatch.clog:24
   tx_validity_strict_after read directly); CU-083:45,62 and CU-084:33 precedent
   citations read directly.
9. Artifact hygiene: exhaustive code-line inventory (awk, 20 lines); percent-only
   comment audit; non-ASCII audit (27 lines, all comment-confined).
10. Git (read-only): `git ls-tree` pre-W7 .clog count at 0851e64b7^ (127);
    `git diff --name-status 0851e64b7^ 0851e64b7` (216 A, 0 M); last-touch commits
    for CU-018/CU-023 (fca9f8954) and CU-039 (f691684c1) — all W2-era, pre-W7.

## 10. What I did NOT check

- The four sibling-language cells (cabol/pascard/adabasic/karda artifacts and
  their VERIFICATION.md entries) — separate reviews; only their disclosed postures
  were read for the reconciliation item.
- The lane's exact mid-wave counts (138 artifacts / 197 purpose-bearing lines) —
  the working-tree state at sweep time is unrecoverable; internal consistency was
  re-verified and the invariants reproduce on the current 154-artifact set.
- The license question itself — settled by the user on 2026-09-30; only the
  disclosure was judged (it is verbatim and complete).
- No dune/make builds (prohibited by the ask); the `cardalog` binary was used as
  found at `_build/install/default/bin/cardalog` and ran without staleness
  complaints.
- Semantic execution of the artifact (no checker exists for the locked surface at
  this route — that is the accepted-pending-route posture itself).
