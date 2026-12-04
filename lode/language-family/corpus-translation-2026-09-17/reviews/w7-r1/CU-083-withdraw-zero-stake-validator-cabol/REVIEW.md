# REVIEW — CU-083-withdraw-zero-stake-validator × cabol (W7 r1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.cabol`
  (314 lines, sha256 `7063539f652738ba0723aad8564c31784627f011ebcb2920b2f86e78e47ef4fc` —
  verified by my own `shasum -a 256`, matches the ask's pin).
- **Corpus source of record:** `repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/stake-validator.ak`
  — read IN FULL (77 lines); sha256 verified `964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a`,
  matching both the ask and the artifact header.

Bias control: the translator's self-report was not in the repo and was not requested or
reconstructed. SOURCE.md / LIMITATIONS.md were audited claim-by-claim against reality; no
companion claim was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Subject: the source is a library of three helpers (no validator); per CBL-29 the lane renders
`validate_withdraw_with_amount`'s fixed legs (source :44-64) on the spending boundary of the
repo's lead consumer. I verified the consumer myself:
`validators/examples/stake-validator.ak` (same pinned commit) is `validator
spend(withdraw_script_hash: ScriptHash)` whose `ExampleSpendRedeemer { withdraw_redeemer_index,
withdrawal_index }` redeemer feeds `stake_validator.validate_withdraw_with_amount(...)` —
exactly as SOURCE.md:21 and the banner (artifact :35-68) state.

Leg-by-leg trace of the chosen subject:

| Source leg | Artifact | Status |
|---|---|---|
| `expect Some(p) = redeemers \|> list.at(i)` (:54) — positional existence | step-counted walk over `TX-REDEEMERS`, `WS-R-FOUND` gate (artifact :263-272) | rendered |
| `expect p.1st == Withdraw(Script(hash))` (:57, via utils.ak:24) — purpose key | not rendered | **recorded gap** (banner :98-109, LIMITATIONS:9) |
| `expect Some(w) = withdrawals \|> list.at(j)` (:59) | walk + `WS-W-FOUND` gate (:283-287, :304-307) | rendered |
| `expect w.1st == Script(withdraw_script_hash)` (:52/:61) | `data-constr-tag = 1` + `data-constr-field-bytes 0 = WS-WITHDRAW-SCRIPT-HASH` (:289-301); encoding verified against `src/cps/transform_v3_helpers.ml:139-149` (`construct_script_credential` builds `ConstrData 1 [hash]`) | rendered |
| callback `withdraw_redeemer_validator(p.2nd, w.2nd)` (:31/:50/:63) | not rendered; payload (`WS-R-VAL`) and amount (`WS-WITHDRAW-AMOUNT`) bound but unconsumed | **recorded gap** (CBL-25: no user-defined functions; LIMITATIONS:10-11) |
| negative index → `list.at` bottoms at `None` → reject | authored guards (:249-254); `list.at` verified: vendored stdlib `aiken/collection/list.ak:133-143` recurses to `[] -> None` for index < 0 | rendered |
| dropped alternatives `validate_withdraw` (:27-39), `validate_withdraw_minimal` (:69-77) | not rendered | recorded, and the subset claims are accurate (with_amount's fixed legs ⊃ both) |
| consumer's own legs (out-ref echo, `withdraw_amount == 0`) | not rendered | recorded as consumer policy (verified: those legs are the consumer's, :41-43) |

- Purpose never swapped: `purpose: spending` (header :8), grounded in the source docstring
  (:19-23, verified) and the consumer; the library/validator tension is a disclosed CBL-29
  subject selection, not a silent choice.
- Net acceptance relation stated per CBL-28 (banner :127-137, LIMITATIONS implied via gap
  entries): strictly weaker than the source-with-any-callback (purpose-key + callback legs
  unchecked), strictly stronger than `validate_withdraw_minimal`, accepts nothing as shipped
  (VALUE SPACES placeholder). The directions are all correct on my reading.
- No silent simplification found: every unrendered leg appears in both the banner and
  LIMITATIONS.md.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned; I checked each against LOCK
(`test/family/locked_fc01/family_vesting_claim.cabol`), the FC set, the formal grammar, and
prior-wave accepted artifacts:

- Locked tagged LINKAGE (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO … TAG 0.` /
  `03 FILLER USAGE DATA. *> …` / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.`
  with `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`) — byte-pattern
  identical to LOCK:10-37.
- `USAGE DATA MAP-OF DATA TO INTEGER` / `MAP-OF DATA TO DATA` — `map_type` grammar rule
  sanctions DATA keys (`src/parser/parser.mly:464-470`); MAP-OF surface precedented at
  CU-084 `.cabol:67` (BYTESTRING keys — the lane honestly flags DATA keys as an unexercised
  composition, banner :139-144; all `MAP-OF DATA` artifacts I found are same-wave w7-r1
  siblings, not accepted precedent).
- `PERFORM VARYING k, v IN <map> … END-PERFORM` — CU-084 `.cabol:98-102` (pilot, accepted).
- `EVALUATE MATCHING … WHEN CONSTR 0 (binds) … WHEN OTHER … END-EVALUATE.` — CBL-15,
  FC05:68-88, and on the boundary REDEEMER at CU-086 `.cabol:195-206` (w1, accepted);
  COMP-5 integer bind targets per FC05:48.
- `CALL "data-constr-tag" USING v RETURNING w` and `CALL "data-constr-field-bytes" USING v 0
  RETURNING w` — real builtins (`src/cps/transform.ml:3640-3643`; arity `(data-var,
  field-index) + RETURNING` enforced at transform.ml:2950-2960) with the exact two-operand
  spelling precedented at CU-229 `.cabol:671-672` (w5, accepted).
- `COMPUTE WS-R-TARGET = … + 1` — formal grammar `<compute-statement>`
  (`docs/CABOL - Formal Grammar Specification.md:143`), parser rule (parser.mly:1802), used in
  prior-wave accepted artifacts (CU-213 w3, CU-229 w5, CU-133, CU-132, CU-081, CU-116).
- `PIC X(28) VALUE SPACES` placeholder — CU-084 `.cabol:50` / CBL-30(3), accepted spelling.
- `ADD`/`MOVE`/word relationals (`IS LESS THAN`, `IS NOT EQUAL TO`)/`REJECT BECAUSE`/`ACCEPT.`/
  `END CONTRACT` — CBL-07/13/01; FC03/LOCK precedents.
- No `SCRIPT-PURPOSE.` paragraph with the tagged LINKAGE — correct per CBL-04 (purpose stated
  in the banner instead).
- No invented syntax, no host-language paths (CBL-12 clean), no imports/embedded UPLC (A7
  clean). Fixed-column discipline verified mechanically: first-non-space columns are only
  7 (comments), 8 (01-level/divisions), 11 (02/05-level), 12+ (sentences), 14 (03-level) —
  the same layout as LOCK and CU-084; no tabs; em-dashes confined to comment banners
  (established convention: CU-084 ×1, CU-213 ×36, CU-229 ×25, CU-086 ×5).
- EXIT PERFORM correctly avoided; its GAP-L9 no-op citation is accurate (lode/GAPS.md,
  GAP-L9 item 1: "CPS lowers to VUnit (no-op)").

## 3. Idiomaticity (quality) — PASS (two non-blocking observations)

Reads like the FC05/CU-086 family: named verb-noun paragraph tracing the source helper
(`VALIDATE-WITHDRAW-WITH-AMOUNT.`), `WS-` scratch groups, numbered policy-step comments
(CBL-23), thorough banner narrative (CBL-03/04), lane id `w7-cu-0083-cabol` matching the
wave convention (prior-wave precedents `w3-cu-0213-cabol`, `w5-cu-0229-cabol`,
`w5-cu-159-cabol`). Observations, neither requiring revise:

1. The tag-check and hash-check branches share the reason literal "WITHDRAWAL NOT AT THE
   COUPLED STAKE SCRIPT" (:291-301). CBL-07's distinct-literal guidance reads naturally as
   per-policy-branch; these two IFs decompose the single source predicate
   `w.1st == Script(hash)` (:52/:61), so one literal for the one policy failure is within
   idiom. A future lane could split them for finer diagnosis; not a defect.
2. The banner is longer than FC-set banners, but this row demands it (library subject
   selection + two unpinned wire constants); length is disclosure, not padding.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the banner audited; none overstated, none
fabricated:

- Both sha256 pins verified by my own `shasum` (artifact and source).
- Parse claim reproduced byte-for-byte (see §6).
- "plutus_v3.ml pins the ScriptInfo tags only" — verified: `src/common/plutus_v3.ml:61-67`
  has the ScriptInfo module; a repo-wide grep finds no ScriptPurpose tag pin anywhere in
  `src/` (only a Haskell-spec string in blaster_spec_internal.ml).
- "TxInfo fields 6/9 as Maps" — verified: plutus_v3.ml:165-172 (`6 wdrl — Map
  StakingCredential Lovelace`, `9 redeemers — Map ScriptPurpose Redeemer`), including the
  key-shape uncertainty the artifact discloses (fail-closed direction, banner :118-125).
- "transform_v3_helpers.ml 140-147" Credential encoding — verified (see §1).
- "vendored stdlib list.at bottoms out at the empty list (None) for index < 0" — verified
  (list.ak:133-143).
- "the corpus snapshot's only vendored cardano stdlib copies are a pre-V3 vintage whose
  ScriptPurpose has a divergent shape (Mint, Spend, Withdraw, Publish, …)" — verified for the
  vendored aiken-lang-stdlib copies (WingRiders and HarmonicLabs build/packages copies of
  `cardano/transaction.ak:19`). Precision note, non-blocking: the snapshot also contains
  V3-shape ScriptPurpose material *outside* vendored stdlib copies (lucid-evolution
  `script_context_schema.ak:213-220`; aiken-lang `crates/uplc/src/tx/script_context.rs:53-60`,
  where `ScriptPurpose = ScriptInfo<()>`). This makes the tag *derivable by cross-source
  inference*, not pinned in-repo — the lane's refusal to write a tag under A7 remains the
  correct call, and the disclosure understates rather than overstates fidelity. Recorded for
  the controller; not a class-4 finding (nothing is overstated, no limitation is missing, no
  verification data is fake).
- "as shipped the artifact accepts nothing (fail closed)" — consistent with the CU-084
  accepted placeholder spelling; direction correct.
- Sibling artifacts and controller edits described in the companions match the directory
  state I observed (timestamps, five language files, pascard re-gate note).

## 5. License / provenance (blocking) — PASS

Header (:1-12) carries all twelve A1 fields: unit id, corpus row CC-0083, repo, pinned commit,
source path, source sha256, license MIT, purpose, base commit, date 2026-09-30, lane
`w7-cu-0083-cabol`, reviewer `queued`. All values match units.jsonl row CC-0083 (which I
read: license "MIT" with corpus license record
`licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` noted in its reason) and
my own hash checks. Reviewer token `queued` is correct — this is the artifact's first review
round (the ask's queued-plus-reviewer-id rule applies only to artifacts already through an
earlier round). CONTRACT-ID derived from the unit id per CBL-20; AUTHOR/DATE-WRITTEN present.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic line. I reproduced it myself:

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.cabol:194:36
… Error: Unknown keyword '0'
EXIT=1
```

Identical path:line:col (194:36) and identical first diagnostic line to VERIFICATION.md:14.
Line 194 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` declaration — the very form
LOCK itself is rejected on at its line 10:36 by the same pre-lock route (style-guide A6
caveat, verified 2026-09-22). This is the expected locked-surface rejection: evidence, not a
defect.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by the
locked fixture, the formal grammar, the style guide, or prior-wave accepted precedent
(enumerated in §2 — including the two compositions the lane itself flagged: `MAP-OF DATA` key
typing is grammar-sanctioned at parser.mly:467-470 with CU-084's BYTESTRING-key MAP-OF as the
accepted-surface precedent; integer EVALUATE MATCHING binds are FC05-exercised with CU-086's
boundary-REDEEMER scrutinee as accepted precedent); and (b) the parse failure is reproduced by
me and logged in VERIFICATION.md.

## Checks run

1. `shasum -a 256` on the artifact and the corpus source — both match pins (ask values,
   header, units.jsonl).
2. Read the corpus source `stake-validator.ak` in full; read `utils.ak` dependency
   (:22-27) and the lead consumer `validators/examples/stake-validator.ak` in full.
3. Read the artifact in full; mechanical layout checks (awk first-non-space column census vs
   LOCK and CU-084; tab scan; non-ASCII confinement to comment lines).
4. `_build/install/default/bin/cabol parse <artifact>` from the repo root — exit 1,
   diagnostic reproduced (§6).
5. Read LOCK fixture; CU-084 (pilot, accepted r2), CU-086 (w1), CU-229 (w5) precedent reads;
   CALL spelling check at CU-229:665-695.
6. Source-level verifications: parser.mly map_type (:464-470) and COMPUTE (:1802);
   plutus_v3.ml (:55-85 ScriptInfo tags, :160-190 map-typed TxInfo fields);
   transform_v3_helpers.ml:125-160 (`construct_script_credential`); transform.ml:2950-3010,
   :3640-3643 (data-constr builtin registry and arity).
7. `grep` GAPS.md for the GAP-L9 EXIT-PERFORM no-op entry; grep of the vendored
   aiken-lang-stdlib `list.ak` `at` implementation.
8. units.jsonl CC-0083 row read; ScriptPurpose shape census across the corpus snapshot
   (WingRiders/HarmonicLabs stdlib copies pre-V3; lucid-evolution schema and aiken-lang
   script_context.rs V3-shape — see §4 precision note).
9. Wave-precedence determination: CU-044/160/161 (MAP-OF DATA users) are w7-r1 same-wave
   cells, not precedent; CU-084 pilot / CU-086 w1 / CU-087 w4-r2 are the precedent set the
   banner cites.
10. Lane-id convention census across accepted artifacts (w3/w5/w7 spellings).

## What I did NOT check

- I did not compile or execute the artifact (forbidden by the ask). Route-time semantics —
  MAP-OF DATA walk ordering, redeemer-derived COMPUTE targets, the VALUE SPACES comparison at
  runtime — remain controller-owned route-gate territory; the lane's LIMITATIONS entry saying
  exactly this is accurate.
- I did not verify the "#151 VALUE-width check" claim (compiler rejecting a VALUE literal
  narrower than PIC X(28)) by experiment; it is inherited verbatim from the accepted CU-084
  banner and was not needed for any verdict here.
- I did not review the sibling-language artifacts (.pascard/.abas/.karda/.clog) as cells;
  their rows in SOURCE.md/LIMITATIONS.md/VERIFICATION.md were read only for the unit-level
  posture picture. The unit's disclosed postures diverge by design (karda: no entry/purpose
  none; cardalog: spending+withdrawal; cabol/pascard/adabasic: spending) — per the ask this is
  a controller reconciliation item (CBL-29/KRD-18), not a per-cell defect; the cabol cell's
  own disclosure is complete and internally consistent.
- I did not open the upstream LICENSE file text; units.jsonl records it and the ask directs
  judging the disclosure (which matches) rather than the settled license question.

## Findings

None blocking. Two non-blocking observations recorded for the controller:

1. (§4) The banner's "only vendored cardano stdlib copies" justification for the purpose-key
   gap is narrower than the snapshot's full contents — V3-shape ScriptPurpose material exists
   outside stdlib copies (lucid-evolution schema; aiken-lang Rust `ScriptPurpose =
   ScriptInfo<()>`). The recorded-gap decision stands (A7 bars the unpinned ScriptInfo→
   ScriptPurpose tag transfer); if a future authority pins the ScriptPurpose tags, this leg
   becomes renderable and the row could be strengthened then.
2. (§3) The two credential sub-checks share one REJECT literal; splitting them would marginally
   improve diagnosis. Within CBL-07's intent as written.

Verdict: **ACCEPT** — the artifact may be recorded accepted-pending-route (a6_confirmed true,
route rejects on the locked surface exactly as LOCK does).
