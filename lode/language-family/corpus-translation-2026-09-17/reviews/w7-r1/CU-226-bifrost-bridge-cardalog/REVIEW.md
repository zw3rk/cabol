# REVIEW — CU-226-bifrost-bridge x cardalog (W7 round 1)

- **Verdict: REVISE** (four comment-level corrections; no code change, no posture change)
- **a6_confirmed: true** (accepted-pending-route applies once REVISE items are applied)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30 (review round executed 2026-10-02).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Round:** W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog`
  (308 lines; 39 code lines from `:- module` to the final period, 269 header comment lines),
  sha256 `ffe27ba595d77a615200a17ed168d7bb96fc9ba6144dd18e44663c2dd85a324e` — verified
  this session, matches the pinned value.
- **Source of record:** `repositories/FluidTokens/ft-bifrost-bridge/3a6f29eb7c34/onchain/validators/bitcoin/peg-in.ak`
  (1333 lines), read IN FULL this session, sha256
  `68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6` — recomputed this
  session, matches the corpus row and the artifact header.

---

## 0. Verdict rationale in one paragraph

The artifact is a whole-policy reject-all CLG-17 rung (b) rendering of the Aiken
tri-purpose peg-in validator: locked skeleton (`module/2`, `use_module(cardano_plutus_v3)`,
`plutus(v3)`, `export_validator(peg_in_gate/1)`), four LD-D3-declared tag facts
(Close=0, CompletePegIn=1, NeverSwept=0, Duplicate=1), and no clause — the exact shape of
the CU-161/CU-229 precedents. Every gap claim, tag fact, sibling hash, constant, line
citation, and the parse gate reproduced under my own checks. The verdict is REVISE, not
ACCEPT, because two supporting-evidence sweep sentences in the header are verifiably
inaccurate (findings F-1, F-2), the LIMITATIONS cardalog section omits the CLG-12
supplemental-form note the accepted CU-017 precedent carries (F-3), and one line citation
is off by one (F-4). None of these is a fidelity, legality, license, or parse-evidence
break, and none is self-serving (both sweep errors overstate the attested surface, which
only weakens the artifact's own zero-expressible-conjuncts conclusion); they are
repairable comment edits, so REVISE with exact corrections rather than REJECT.

## 1. Fidelity (blocking) — PASS

The source (read in full) is `peg_in_validator(oracle_policy_id, config_nft_policy_id)`
with mint (:99-212), withdraw (:214-497), spend (:499-519) handlers and `else(_) { False }`
(:521-523), plus an off-chain-style Aiken test module (:526-1333). I traced every
policy-bearing element to the artifact header or LIMITATIONS.md cardalog section:

- mint: burn-only arm (:110-115), the nine single-mint conjuncts — is_input_ref_spent
  (:101-103), peg_in_amount_positive (:134-136), correct_asset_name (:139),
  output_has_unique_token (:142-146), output_has_correct_datum (:148-150),
  block_header_included_in_source_chain (:154-159), tx merkle inclusion (:160-169),
  deposit_bound (:179-186), created_pinned to the finite upper bound (:194-197) — and the
  `_ -> False` multi-token arm (:210): all enumerated at artifact :30-45 and gapped in
  LIMITATIONS :85-98 with matching line spans (spans spot-checked against the source).
- withdraw Close: owner authorization (:243-252), NeverSwept timeout + mpf.miss
  (:258-283), Duplicate CPI-NFT + mpf.has (:284-310), PIR NFT present/burnt (:313-324),
  no-bridged-token-mint (:328-329): artifact :50-59, LIMITATIONS :85-97.
- withdraw CompletePegIn: single-NFT + burn (:362-367), singleton read + sweep membership
  (:373-389), BIP-322 binding digest + verify_keypath (:400-414), recipient/amount binding
  (:417-423), CPI insert/exclusion/value/address constancy (:427-475), exact fBTC mint
  (:478-482): artifact :60-70, LIMITATIONS :85-98.
- spend withdrawals scan (:510-518) and else-False: artifact :20-22, gap 8, :126-127.
- Constants and parameters recorded, never fabricated: mint_tag hex
  `4246522d6d696e742d7631` decodes to "BFR-mint-v1" (verified with `xxd -r -p`);
  2_592_000_000 = 30 days in ms (verified with python3); "BIFCFG"/"CPI"/"BSS"/"fSAT" at
  constants.ak:17/24/31/35 (verified by reading the file); oracle_policy_id /
  config_nft_policy_id disclosed as un-relocated with no call site (CLG-19.3, header
  :219-224) — sound, since every consuming leg is gapped.
- Tag facts verified independently: types/peg-in.ak declares Close (:74) before
  CompletePegIn (:85) and NeverSwept (:49) before Duplicate (:58), sha256-verified this
  session, so Close=0/CompletePegIn=1/NeverSwept=0/Duplicate=1 under Aiken
  declaration-order tagging (CU-089 precedent; same convention as accepted CU-017
  LIMITATIONS:40).
- Purpose never swapped: tri-purpose `minting+withdrawal+spending` recorded in header
  declaration order; no purpose constructor instantiated in code (verified: zero
  non-spending purpose constructors in any campaign code line — §6 below).
- Net acceptance relation stated and correct: empty entry relation accepts nothing →
  strictly STRONGER than the source (which conditionally accepts all three handlers);
  the "must not be deployed in the source's place" warning is present (header :185-194,
  LIMITATIONS :83).

No silent simplification found: every inexpressible leg is recorded with source line
spans in both header and LIMITATIONS. The test module's exclusion is disclosed
(header :240-242, LIMITATIONS :102) per campaign convention.

## 2. Surface legality (blocking) — PASS

Code lines are exactly: the locked fixture's directive skeleton (fixture lines 1-2, 5-6
vs artifact :271-275), four LD-D3 `predicate/argument/determinism` directive triples
(artifact :282-293) in the exact shape of the authority-sanctioned supplemental forms
(style guide CLG-12 quoting LD-D3; same shape as CU-017:36-50 and CU-161:172-177), four
ground integer facts with final periods (:295-298), and percent comments only (283
comment lines; no `/* */`, no `#`). No datum module import is a disclosed, precedented
choice (CU-229/CU-161; header :232-235), and no traversal_bound is correct because no
clause enumerates anything — unused bounds are located errors (LD-D2/CLG-13, header
:233-235). No clause for the exported entry is the CLG-17 rung (b) sanctioned posture
("tag fact kept, no clause selects it" — the CU-017 RecipientDeposit model). No
cross-language leakage: the only `[` in the file is the module export list's, the
fixture's own line-1 form. Non-ASCII characters (27 em-dash lines) are confined to
comments — the accepted CU-017 precedent carries the same (1 line).

## 3. Idiomaticity (quality) — one finding (F-3)

Naming and layout follow the campaign conventions: `cu226_bifrost_bridge` module atom,
`peg_in_gate/1` policy-descriptive entry, `*_tag/1` predicate family (CU-017
deposit/cancel/complete_tag, CU-161 transfer/seize_act_tag pattern), header
provenance-first then technical sections modeled on FC05 dispatch.clog:1-3. One
deviation from accepted precedent without recorded justification: CU-017's LIMITATIONS
(forced in by pilot round-1 review) notes that the CLG-12
`predicate/argument/determinism` directive forms are "authority-sanctioned supplemental
forms, also not fixture-attested"; CU-226's LIMITATIONS cardalog section carries no such
note although it uses the same directives. The style guide instructs noting it
(CLG-12: "note that in LIMITATIONS.md when used"). Correction in §7.

## 4. Honesty (blocking) — two findings (F-1, F-2), judged repairable, not fabrication

I audited every testable claim in SOURCE.md and LIMITATIONS.md (cardalog sections) and
the header's evidence claims. All fidelity/posture/provenance/tag/hash claims verified
(§1, §5, §6). Two header sweep sentences are verifiably inaccurate:

- **F-1** (artifact :85-93): "Sweep evidence (all 138 campaign .clog artifacts, comment
  lines stripped, this session): the only relations attested in code positions are
  tx_signer/2, tx_validity_start/2, tx_redeemer_constr/1, tx_output/2,
  tx_validity_strict_after/1, tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1,
  tx_signed_by/1 and tx_tag/1". My reproduction (all 154 current .clog artifacts, comment
  lines stripped, counting `(name)` occurrences in code lines): code positions contain
  ONLY tx_redeemer_constr (163), tx_signer (107), tx_validity_start (91), tx_output (13),
  tx_validity_strict_after (6). The other five have ZERO code-position occurrences
  anywhere in the corpus (tx_validity_lower/tx_signatory/tx_redeemer_message appear only
  in comment lines, e.g. CU-026:57-58, CU-089:59-60; tx_signed_by only in comments, e.g.
  CU-227:53 and CU-226's own header; `tx_tag` exists only as the user predicate
  `execute_tx_tag/1` in CU-031:91-96, not the imported relation). Those five ARE attested
  in the FC00-FC07 canonical examples' pre-lock code (FC01 refund:8, FC02 port:9,
  FC05 claim:12) — the lane conflated the campaign-code stratum with the pre-lock
  example stratum. The accepted precedent CU-229 phrases the same sweep precisely
  ("a sweep of all 109 accepted corpus artifacts' code lines ... the only hash-flavored
  relations anywhere are the pre-lock ... views"), so this is a precision regression, not
  a campaign convention. Direction of error is conservative (it overstates the attested
  surface while still concluding zero expressible conjuncts), and no artifact policy
  decision relies on the five names — hence REVISE, not REJECT.
- **F-2** (same sentence, artifact :92-93): "comparisons are >= > over ground relation
  outputs only". Reproduction: corpus code lines also contain `<` (50 occurrences, e.g.
  CU-169:54 `From < 1929587625000`, CU-170:136) and `<=` (7, e.g. CU-018:50
  `1 <= SellerOutputCount`, CU-032:36). All are pre-W7 files, unmodified since the lane's
  session (verified: W7 commit 0851e64b7 added 216 files, modified 0), so the claim was
  false at sweep time too. The accurate residue — "comparisons occur only over ground
  relation outputs" — holds; the operator restriction is wrong.

Not honesty findings, recorded for completeness: the header's "138 artifacts / 197
purpose-bearing lines" counts are not directly reproducible today (the tree has since
grown to 154 .clog files; 27 W7 files were added by commit 0851e64b7 after the lane's
session) but are internally consistent (pre-W7 subset: 127 files, 189 spending_script
code occurrences; 138 = 127 + 11 in-wave artifacts, 197 = 189 + 8) and their invariants
reproduce on the larger set: 218/218 purpose-bearing code lines are spending_script,
zero minting_script/rewarding_script in code lines (comment-only in CU-043/CU-044/
CU-161/CU-165/CU-226, plus the cited CU-084:33 and CU-083:45,62 records), 154/154
artifacts export an entry, zero arithmetic operators in code lines, zero
mint/reference-input/withdrawals/input-indexing relations in code lines, zero
hash/crypto builtin invocations in code lines (verify_membership/verify_accumulator in
CU-228/CU-230 are W7 peer predicate names, not builtin calls).

## 5. License / provenance (blocking) — PASS

Header carries all required fields with values I verified independently: unit-id
CU-226-bifrost-bridge, corpus-row CC-0226, repo FluidTokens/ft-bifrost-bridge, commit
3a6f29eb7c3458a73b67df632d263d2be902760e, path onchain/validators/bitcoin/peg-in.ak,
source-sha256 (recomputed, matches), license `unknown` (carried verbatim; W7 user-ruling
promotion with empty corpus license record, disclosed in header :264-265 and LIMITATIONS
:104 — disclosure judged, per the ask, not the settled license question), base-commit
2c2700dcc..., date 2026-09-30, lane `w7-cu-0226-cardalog` (CLG-19.2 unit-based form,
matching CU-229's `w5-cu-0229-cardalog`), reviewer `queued` — correct for a round-1
artifact (the ask: queued-plus-reviewer-id only after an earlier review round), purpose
`minting+withdrawal+spending`. All six sibling-module sha256s cited in the header
(:248-259) recomputed and match (see SHA256SUMS). SOURCE.md cardalog section's factual
claims (handler line spans, purpose order, sweep statement) verified — its "197/197"
statement inherits F-1's stratum conflation only in the header's phrasing, not in
SOURCE.md, which says only "197/197 purpose-bearing code lines are spending_script"
(true at the 138-state and reproduced as 218/218 today).

## 6. Parse evidence (blocking) — PASS, reproduced exactly

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cardalog check \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog
```

Output: `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog:271:33-271:33: invalid character '['`,
exit 1 — byte-identical to VERIFICATION.md's cardalog entry (:44-47), including the
mechanical state `parse-rejected-route-prelock`. Position 271:33 is the `[` of
`:- module(cu226_bifrost_bridge, [peg_in_gate/1]).` — the byte-locked fixture's own
line-1 form; I additionally ran the fixture through the same route
(`cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
`...family_vesting_claim.clog:1:33-1:33: invalid character '['`), confirming the
rejection is at a locked-sanctioned form, i.e. evidence, not a defect (A6). a6_confirmed:
every form the artifact uses is authority-sanctioned (fixture skeleton + LD-D3
supplemental directives + ordinary facts) AND the parse failure is reproduced and logged.

## 7. REVISE — exact corrections for the fresh revise lane

All four are comment-only edits to `CU-226-bifrost-bridge.clog` (three) and
`LIMITATIONS.md` (one); no code, posture, tag facts, or provenance values change.

1. **F-1** — artifact header :85-93, reword the sweep sentence to keep the two strata
   separate, e.g.: "the only relations attested in code positions are tx_signer/2,
   tx_validity_start/2, tx_redeemer_constr/1, tx_output/2 and tx_validity_strict_after/1;
   the pre-lock views tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1,
   tx_signed_by/1 (with tx_redeemer_sha256/1) are attested only in comment records and in
   the FC00-FC07 pre-lock example code, never in campaign code positions" (evidence:
   counts in §4 above; CU-026:57-58, CU-089:59-60, CU-227:53, CU-031:91-96,
   FC01 refund:8, FC02 port:9, FC05 claim:12).
2. **F-2** — same sentence, replace "comparisons are >= > over ground relation outputs
   only" with "comparisons occur only over ground relation outputs" (or enumerate
   `>= > < <=`; evidence: CU-169:54, CU-170:136, CU-018:50, CU-032:36).
3. **F-3** — LIMITATIONS.md cardalog section, add the CLG-12 note the accepted CU-017
   precedent carries, e.g.: "the `predicate/argument/determinism` directive forms used
   for the four tag facts are authority-sanctioned supplemental forms (LD-D3), not
   fixture-attested — pending-route (A6)" (CU-017 LIMITATIONS:40 wording).
4. **F-4** — artifact :241 and LIMITATIONS :102 cite the test module as ":526-1334";
   the file has 1333 lines (verified `awk END{print NR}` and trailing `}\n`), so the span
   is :526-1333 (the sibling cabol/pascard sections already say 526-1333).

Reconciliation item for the controller (not a per-cell defect, per the review ask): the
unit's five languages took five postures — cabol expressible-subset at minting, pascard
clauseless shell routed at spending with rewarding in header, adabasic spending shell
fail-closed, karda no-export, cardalog reject-all export — each individually disclosed
(SOURCE.md :21-45, LIMITATIONS per-language sections); CLG-18 asks the controller to
reconcile the unit's subject/posture story across languages.

## 8. Checks run (all executed this session)

1. `shasum -a 256` artifact → `ffe27ba5...324e` (matches ask); source → `68a46ce2...74c6`
   (matches corpus row); six sibling modules (SHA256SUMS) — all match header citations.
2. Read source in full (1333 lines), artifact in full (308), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture
   family_vesting_claim.clog.
3. Parse gate reproduction (§6) + fixture-through-route control.
4. Tag-fact verification from sha256-verified types/peg-in.ak declaration order.
5. constants/utils/bip322/authorizer/bitcoin cited-line verification (constants.ak:17/24/
   31/35; utils.ak:12-16/29/101-108; bip322.ak:125/143; authorizer.ak:16/42;
   bitcoin.ak:285).
6. Corpus sweeps over all 154 .clog artifacts (comments stripped): purpose constructors
   (218 spending_script, 0 others in code; minting/rewarding comment-only), export_validator
   (154/154), tx_ relation census, arithmetic-operator census, comparison-operator census,
   mint/reference-input/withdrawals relation census, crypto-token census; pre-W7 subset
   recount (127 files / 189 spending_script) via `git show --name-status 0851e64b7`
   (216 added, 0 modified).
7. mint_tag hex decode (`xxd -r -p` → "BFR-mint-v1"); 30-day-ms arithmetic (python3).
8. ASCII/comment-form audit of the artifact; precedent shape comparison (CU-017, CU-161,
   CU-229 code lines); FC06 dispatch.clog:24 citation check.

## 9. What I did NOT check

- The four sibling-language cells (cabol/pascard/adabasic/karda artifacts and their
  VERIFICATION.md entries) — separate reviews; only their disclosed postures were read
  for the reconciliation item.
- The lane's exact mid-wave counts (138 artifacts / 197 lines) — the working-tree state
  at sweep time is unrecoverable; I verified internal consistency and reproduced the
  invariants on the current 154-artifact set.
- The license question itself — settled by the user on 2026-09-30; only the disclosure
  was judged (it is verbatim and complete).
- No dune/make builds (prohibited by the ask); the `cardalog` binary was used as found
  at `_build/install/default/bin/cardalog` and ran without staleness complaints.
- Semantic execution of the artifact (no checker exists for the locked surface at this
  route — that is the accepted-pending-route posture itself).
