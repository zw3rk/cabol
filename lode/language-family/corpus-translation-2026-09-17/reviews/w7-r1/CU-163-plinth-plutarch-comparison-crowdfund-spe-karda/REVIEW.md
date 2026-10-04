# REVIEW — CU-163-plinth-plutarch-comparison-crowdfund-spe × karda (W7 round 1)

VERDICT: ACCEPT (accepted-pending-route per plan A6 — a6_confirmed true, route rejects the locked surface)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review executed 2026-10-02). Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.karda`
  (sha256 `6dc4c190a151d5ae081fe19dd649e3f39616dd57f555c98afa32e77de70f8ae2` — verified by me).
- Corpus source of record: `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Crowdfund/Contracts/Crowdfund.hs`
  (sha256 `d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f` — verified by me;
  read in full, all 373 lines).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The source is a three-arm crowdfund spending validator behind a global
conservation precondition. Every policy-bearing leg is either translated or
recorded as a gap; I verified every line cite against my own full read:

- Withdraw conjunct 1 — `pmustBeSignedBy # txInfo # pfromData pcfRecipient`
  (Crowdfund.hs:254-256; helper walk :126-135) → artifact:158
  `require["unauthorized";(datum`recipient) in tx`signatories];` — locked
  membership is the sanctioned equivalent (KRD-10; authority lines 969-971
  "Membership traverses the complete decoded signatory list … no numeric cap").
- Withdraw conjunct 2 — `pnot #(pmustStartBeforeTimeout …)` (:257-258) →
  artifact:163 `require["too early";tx[`validity;`from]>=datum`deadline];`.
  The helper (:118-124) is strict `<` on the raw finite lower bound with
  non-finite → False, so its negation reduces to `>=`; the `>=` spelling over
  the effective view is exactly the KRD-16 helper-pinned rule ("the source
  helper decides") and the CU-112 `>=` precedent (verified at
  CU-112 `.karda:39`: `require["deadline not reached";tx[`validity;`from]>=datum`deadline];`).
  Both live deviations of the effective-vs-raw view are recorded with the
  correct directions, which I independently re-derived: (a) non-finite lower
  bound — source passes the time leg (helper False, `pnot` True, :124 + :257-258),
  locked view rejects on access (authority lines 977-981) → artifact stronger;
  (b) open bound at deadline-1 — source reads raw deadline-1 < deadline → True →
  `pnot` False → rejects; locked view normalizes open t → t+1 = deadline,
  deadline >= deadline → accepts → artifact admits there. Header :59-76 and
  LIMITATIONS karda :61 state both, correctly.
- Withdraw conjunct 3 — `contractAmount #>= goal` (:259-260) dropped, recorded
  (header :52-56; LIMITATIONS :56): no sanctioned pair projection/reduction
  over the wallets list (KRD-15). Not silenced.
- Global precondition `contractAmount == pgetAdaFromInputs contractInputs`
  (:336-339) dropped, recorded (header :78-95; LIMITATIONS :57) with the exact
  view inventory it would need (ScriptInfo :37-52 — not a TxInfo view at all,
  KRD-15(6); address filters :54-81; lovelace projection :83-95).
- Donate arm (:182-242) unreachable wholesale, every sub-leg enumerated:
  redeemer-carried donor/amount (:343-350), single-output length gate
  (:194-196), continuation-datum equality (:234-241 via pgetOutputDatum
  :170-176), donor-ledger arithmetic (:214-223), output-ADA equation
  (:230-233) — header :86-94, LIMITATIONS :58; each cite verified in the source.
- Reclaim arm (:266-316) unreachable wholesale, every sub-leg enumerated:
  head-of-signatories (:280-281), wallets lookup (:282-283), mapSize>1 branch
  (:287), zero-output full-drain gate (:316), ADA subtraction (:304-305),
  filter-out-key rebuild (:149-168, :312-313) — header :95-103, LIMITATIONS :59;
  each cite verified.
- Redeemer dispatch (:340-355) unpreserved — no redeemer reaches the locked
  policy (KRD-15(4)); recorded (LIMITATIONS :55), and the consequent widening
  is stated in the net relation.
- Entry narrowing (PSpendingScript / PDJust / PDNothing→perror, :363-372) and
  `punsafeCoerce` casts (:368-369) map to the combinator's fixed ABI and
  required-Just datum (KRD-15(3)); stated at header :30-45 and :113-114. The
  required-Just datum genuinely matches PDNothing → perror (:371).
- Plumbing (`pcheck` :26-27, `plistLength` :29-31, `pfix`/`phoistAcyclic`
  throughout) recorded as host machinery per KRD-04 (LIMITATIONS :63).
- Datum shape: CrowdfundDatum constr tag 0, fields recipient/goal/deadline/
  wallets in source order — verified against
  `src/Crowdfund/Types/CrowdfundState.hs:29-33` and the `makeIsDataIndexed`
  tag 0 at :38; redeemer tags 0/1/2 at :44-55; the bare-integer deadline in the
  Plutarch record is exactly :94 (`pcfDeadline :: Term s (PAsData PInteger)`).
  The header's module-record description (artifact :116-135) matches all of it,
  including the honest "no in-policy leg can read them" note (no pair
  projection on this surface — consistent with the KRD-15 sanctioned list).
- Purpose preserved (A9): the source is single-purpose spending
  (non-spending scriptInfo → perror, :372); header `purpose: spending`, and the
  spending purpose is fixed by the `spendingValidator` call site (KRD-03).
- Net acceptance relation "neither weaker nor stronger" (header :105-114) — I
  verified both directions by case analysis: the artifact accepts
  recipient-signed, at/after-deadline spends under any redeemer regardless of
  pot-vs-goal and regardless of the wallets-sum/balance precondition (both
  gates dropped), and rejects source-accepted pre-deadline donor-signed Donates
  and post-deadline donor-signed Reclaims (donor ≠ recipient in general).
  Correct.

### 2. Surface legality (blocking) — PASS

The complete non-comment executable inventory of the artifact is ten lines
(extracted by `grep -v '^\s*/\|^\s*$'`), and every form is a locked-fixture
form (`test/family/locked_fc01/family_vesting_claim.karda`, sha256 verified
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`):

- `imports:`PlutusV3`CrowdfundDatumV1;` — fixture:2 shape (KRD-03(1), KRD-14).
- `crowdfundLogic:{[tx;datum] … };` — fixture:3-7 (KRD-03(2), KRD-11).
- `require["unauthorized";(datum`recipient) in tx`signatories];` — fixture:4,
  parenthesized left operand of `in` (KRD-06, KRD-10).
- `require["too early";tx[`validity;`from]>=datum`deadline];` — fixture:5
  (KRD-06 index-at-depth, KRD-09 deadline-from-datum).
- `1b` — fixture:6 (KRD-07).
- `compiledValidator:PlutusV3.spendingValidator[CrowdfundDatumV1.CrowdfundDatum; crowdfundLogic];`
  — fixture:10-13, qualified datum reference per fixture:11 (KRD-03(3), KRD-14).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` —
  fixture:16 (KRD-03(4), KRD-05).

No percent comments, no pre-lock `plutus: v3`/`ctx: ScriptContext` preamble, no
`on Tag:` dispatch, no dossier algebra, no `0v`, no Unicode glyphs (perl scan
`[^\x20-\x7E\t\n]` clean), no CR line endings, no identity literals (KRD-12),
no inline datum redeclaration — the datum record exists only in comments
(KRD-14), no cross-language leakage, no embedded UPLC (A7). Lane id
`w7-cu-0163-karda` matches the campaign convention (CU-011 accepted with
`w2-cu-011-karda`). The A1 block is complete slash-comment provenance
(KRD-02). Route behavior is not the legality test; the parse failure below is
the documented pre-lock baseline, evidence per A6, not a defect.

### 3. Idiomaticity (quality) — PASS

The artifact reads like the fixture and like the accepted same-subject sibling
CU-011 (verified in full): identical five-part file shape, the fixture's own
guard messages ("unauthorized"/"too early", CU-011:103,108 identical),
dropped-leg comment placeholders inside the lambda body (CU-011:104-106
convention), lowerCamelCase bindings, datum keys following the source field
names (cfRecipient→recipient, cfDeadline→deadline). One improvement over a
blind CU-011 copy, explicitly justified at header :47: the guard order follows
THIS source's conjunct order (:254-258 signer-then-time) rather than CU-011's.

One non-blocking convention note for the controller (not a per-artifact defect;
no change to the .karda is needed): LIMITATIONS.md's karda section carries the
net relation only as directional fragments ("the stated Withdraw guards hold
under any redeemer", :55; "admits below-goal drains, disclosed in the net
relation", :56; "artifact stronger there", :61) and does not restate the
labeled "Net acceptance relation: neither weaker nor stronger" sentence that
the accepted CU-011 precedent has inside its LIMITATIONS karda section
(CU-011 LIMITATIONS:60) and that KRD-17's letter asks each language section to
state. The full, correct sentence IS present in the artifact banner
(:105-114), no claim in the companions is false or overstated, and LIMITATIONS.md
is controller-assembled from the lane self-report — the same fragment-style
pattern appears in this unit's cabol section, so I record it as a unit-level
companion reconciliation item per the W7 review instruction, not as a revise
trigger against the artifact.

### 4. Honesty (blocking) — PASS

Every claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md I could test was
tested and came back true (list under "Checks run"): artifact sha256, source
sha256, Plinth-twin sha256, all ~30 source line cites across Crowdfund.hs /
CrowdfundState.hs / CrowdfundPlinth.hs, the cabal license line, every cited
precedent (CU-011 posture and module record, CU-112 `>=`, CU-162
no-length-intrinsic note, CU-164 fail-closed sibling, CU-041/CU-164 shared
VestingDatumV1 module-name precedent), the parse diagnostic, and both
deviation directions. LIMITATIONS karda exists and is specific (A10); it
honestly states the lane did not run the parser and that the controller
verifies (LIMITATIONS :64) — matching VERIFICATION.md's controller-run record;
nothing is fabricated. The lane's uncertainty disclosures (posture choice vs
CU-164's fail-closed; the shared CrowdfundDatumV1 module name; the W7 license
promotion) are candid and each is adjudicated below. I credit none of the
companions' claims as proof — everything above was re-verified against the
files or commands myself.

### 5. License/provenance (blocking) — PASS

A1 header complete and correct: unit-id, corpus-row CC-0163, repo, pin
e21532661107f5d4feb380f9b1dcdf3ddb3b023f, path, source sha256 (verified),
license BSD-3-Clause, purpose spending, base commit, date 2026-09-30, lane,
reviewer `queued` — correct for a first-round artifact (KRD-19(1); the ask's
reviewer-field law: queued-plus-reviewer-id only after an earlier round).
BSD-3-Clause is independently corroborated by the pinned repo's
`plinth-plutarch-paper-code.cabal:5` (`license:       BSD-3-Clause`) — I read
it. The W7 user-ruling promotion is disclosed where the ask requires it
(LIMITATIONS karda uncertainties) — I judge the disclosure, which is present;
the underlying license question was settled by the user on 2026-09-30. Subject
selection disclosed: only the row-pinned Plutarch source is translated; the
unselected Plinth twin is recorded with its own sha256 (verified:
`b2aaf52b043309f497c9f0abda5bbdd947a68a836cb252c45624a812333111b4`) and its
semantics-pinning line cites (verified: invariant :266-267, dispatch :268-284,
`SpendingScript ownRef (Just (Datum …))` :300, `plinthCrowdfundScript`
:313-315).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md karda section records: command
`dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`,
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
character`. I reproduced the gate myself (command under "Checks run"): exit 1,
identical first diagnostic — and this matches the style guide's documented
baseline that the route rejects even the locked fixture with the same
diagnostic (karda.md Verification note, HARNESS.md baseline 2026-09-22). A6
determination: every locked-surface form the artifact uses is
authority-sanctioned (fixture + karda.md rules + Phase 8 authority, sha256
verified `454ed2ab…f9bf4`; sanction lines for require/membership/effective
validity view/frozen extension list all read by me) AND the parse failure is
reproduced and logged → **a6_confirmed = true**; with the route rejecting,
the artifact records as accepted-pending-route.

## Findings

None blocking. One non-blocking note (class-3/convention, controller
reconciliation): LIMITATIONS.md karda section lacks the labeled net-relation
sentence restatement (KRD-17 letter; CU-011 precedent LIMITATIONS:60 has it);
the full sentence lives in the artifact banner :105-114 and the section's
fragments are all accurate. Evidence as in §3 above.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `6dc4c190a151d5ae081fe19dd649e3f39616dd57f555c98afa32e77de70f8ae2` (matches ask).
2. `shasum -a 256` on corpus `Crowdfund.hs` → `d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f` (matches ask); read the file in full (373 lines).
3. Read `CrowdfundState.hs` in full; verified :29-33 fields, :38 tag 0, :44-55 redeemer tags 0/1/2, :94 bare-integer deadline.
4. `shasum -a 256` on `CrowdfundPlinth.hs` → `b2aaf52b043309f497c9f0abda5bbdd947a68a836cb252c45624a812333111b4` (matches artifact banner); grep-verified :267, :268, :283, :300, :313-314.
5. `_build/install/default/bin/karda check <artifact>` → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `EXIT=1` — exact reproduction of VERIFICATION.md's record.
6. `shasum -a 256` on `test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…b6153` (matches karda.md); read in full; line-by-line form comparison against the artifact.
7. `shasum -a 256` on `PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` (matches karda.md); read authority lines 936-940 (require semantics), 969-981 (membership; `tx[`validity;`from]` effective view: closed t→t, open t→t+1ms, infinite/malformed rejects on access), 1267-1269 (frozen extension list).
8. Read karda.md style guide in full (KRD-01..KRD-19).
9. Executable-inventory extraction: `grep -v '^\s*/\|^\s*$'` on the artifact → exactly the 10 fixture-form lines listed in §2.
10. Non-ASCII/CR scan (perl `[^\x20-\x7E\t\n]` and `\r`) → clean; `wc -l` → 180 lines.
11. Precedent reads: CU-011 `.karda` in full + its LIMITATIONS karda section (net-relation sentence at :60); CU-164 `.karda` (fail-closed `0b`, VestingDatumV1); CU-041 `.karda:39` (VestingDatumV1 import — shared module name across accepted artifacts); CU-112 `.karda:39` (`>=` spelling); CU-162 `.karda:94-95` (no length intrinsic).
12. `sed -n '1,8p'` on `plinth-plutarch-paper-code.cabal` → `license: BSD-3-Clause` at line 5.
13. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; every testable claim audited as listed in §4.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the karda gate used the
  pre-existing `_build/install/default/bin/karda` binary exactly as the ask directed.
- No campaign ledger was read or touched (coverage.jsonl, units.jsonl,
  review-log.jsonl, STATUS.md, catalogue-map.jsonl, campaign.lock.json) — the
  ask supplied the row facts; the license ruling is the user's settled
  2026-09-30 decision, out of my scope by instruction.
- The other four language cells of this unit (cabol/pascard/adabasic/cardalog)
  are out of scope for this review; unit-level posture divergence among them is
  a controller reconciliation item per the W7 instruction, not judged here.
- Whether a `CrowdfundDatumV1` module with this exact record resolves in an
  installed module set is unprovable at this base commit (the route rejects
  the locked surface itself); per the accepted CU-011 precedent and the
  disclosed KRD-12/KRD-14 open-spelling gap this is the campaign convention —
  recorded, not resolved.
- The translator's self-report was not requested, read, or reconstructed
  (bias control, plan §9).
