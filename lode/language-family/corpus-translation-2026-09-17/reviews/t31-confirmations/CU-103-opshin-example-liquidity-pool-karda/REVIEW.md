# T-31 controller-fix confirmation — CU-103-opshin-example-liquidity-pool (karda)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max
  — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md).
- **Date:** 2026-09-30
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Fix commit reviewed:** 85d2f79d9da6a7ca3d51a8515fabbf13e1cc8172 (HEAD)
- **Task:** T-31 post-acceptance controller-fix confirmation, CU-130-karda W4 precedent.
- **Verdict:** **ACCEPT** — fix verified correct and complete.

## Scope of the fix under review

The T-31 sample-W4 leg found the artifact's KRD-17 net-acceptance-relation sentence
INVERTED ("strictly weaker" where the 0b reject-all posture is strictly STRONGER).
The described correction: one word in two locations — the artifact header
(`CU-103-opshin-example-liquidity-pool.karda:107`) and the unit LIMITATIONS.md karda
bullet (:71) — justification clause unchanged, nothing else touched.

## 1. Fix present exactly as described, and only where described

- `git diff HEAD~1 HEAD --stat -- examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/`
  → exactly two files, 2 insertions / 2 deletions: the `.karda` artifact and `LIMITATIONS.md`.
- Full diff of both files: the ONLY change in each is `strictly weaker` → `strictly stronger`
  on the "Net acceptance relation" line (artifact :107; LIMITATIONS.md:71). Justification
  clauses byte-identical before/after.
- `git show --name-only HEAD`: for this unit the commit touches only those two files
  (other touched paths belong to other units CU-031/CU-112/CU-214 and campaign
  ledgers/dossiers — outside this unit, not evaluated here).
- Working tree clean for the unit and `coverage.jsonl` (`git status --short` → empty).
- `coverage.jsonl` line 444 `controller_fix` field describes exactly this correction
  (one word, artifact :107 + LIMITATIONS karda bullet, justification unchanged, comment-only).
- Hash trail: pre-fix artifact = `93a934b5ae18696d6603d1393221ff367e693a7359157fc0fe989e260d637d2f`
  (`git show HEAD~1:…karda | shasum -a 256`), equal to both the sample-W4 dossier's recorded
  input hash and the pre-fix coverage row's `artifact_sha256`; post-fix = `d506d5fb944e3c42b3be5b9305282ea0f960448561a593b73e80877bae59869b`
  (`shasum -a 256` on disk), equal to the HEAD coverage row's `artifact_sha256`. The ledger
  and bytes agree at both ends.

## 2. Direction word correct against the pinned corpus source

- Pinned source per SOURCE.md: OpShin/opshin @ 870817746fec…, `examples/smart_contracts/liquidity_pool.py`,
  sha256 `5cb8cace…e6be8a9`. Verified by hash at
  `…/corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py`
  and at both extracted copies (GH-0127, GH-0083) — all three identical to the pin.
- Read the source myself: `validator` (liquidity_pool.py:610-643) admits licensed
  AddLiquidity/RemoveLiquidity (:626-632), licensed SwapAsset (:633-639), and PoolUpgrade
  (:640-641) spends — the source's acceptance set is non-empty. The artifact's KRD-17 0b
  posture (artifact :100-102: "a 0b result rejects every spend") accepts nothing. Empty ⊂
  non-empty ⇒ the artifact is strictly STRONGER (more restrictive), not weaker. The corrected
  word is right; the old word was inverted.
- Campaign convention cross-checks:
  - This unit's own four sibling sections all say "strictly stronger" for the same reject-all
    posture: LIMITATIONS.md:20 (cabol), :37 (pascard), :47 (adabasic), :78 (cardalog).
  - Population: 57 karda sections across the corpus pair a reject-all posture marker with
    "strictly stronger" (73 karda sections contain the phrase at all). The ask's "~20" is an
    undercount; direction unaffected.
  - The only karda-section "strictly weaker" found (CU-087-utxo-indexer) describes the pascard
    sibling's bare-accept fail-open posture — genuinely weaker (superset acceptance) — so it
    corroborates, not contradicts, the convention. CU-087 karda itself states "neither weaker
    nor stronger" for its no-export posture.
- Unchanged citations spot-checked against the source: own-input assert :620-623 ✓, mint
  KeyError sites :42 and :341 ✓, dummy tally :203-221 with comment :213 ✓.

## 3. No new defect, no policy content changed

- The artifact's changed line sits inside the `/` header comment block (line 107 of 179);
  zero policy lines touched. The LIMITATIONS.md change is prose-only. The pre-/post-fix
  artifacts differ by that one word (verified via the two-byte-level hashes above plus the
  full diff).

## 4. Mechanical gate reproduced (pre-lock state, A6)

Command run (repo root):

```
_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.karda
```

Output: `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit 1** —
exactly the coverage row's `diagnostic` and `parse_exit: 1`.

Corroboration of the A6 parenthetical:
- Locked fixture `test/family/locked_fc01/family_vesting_claim.karda`: same command shape →
  identical diagnostic, exit 1.
- Sibling corpus karda artifacts CU-019, CU-056: identical diagnostic, exit 1; CU-104: exit 1
  with a different diagnostic (`karda vector: empty`). All pre-lock rejections, as A6 records.
- A pre-lock route example (`examples/karda/shared_signer.karda`) passes (exit 0), confirming
  the binary is functional and the corpus failures are locked-surface rejections, not a broken gate.

## Findings (non-blocking)

1. **Ask citation discrepancy (does not affect the fix):** the ask (and the controller_fix
   field's lineage) cites "pilot-t17 REVIEW.md:93 pins the vocabulary". Line 93 of
   `reviews/pilot-t17/REVIEW.md` is about CU-041's one-tick validity bound ("weaker than
   vodka's F > t"), not the reject-all direction vocabulary; the file's only other mention
   (:261) is "neither weaker nor stronger". The vocabulary is nonetheless pinned by the
   57-cell practice, the four sibling sections, and the source itself, so the correction
   stands on independently verified ground.
2. The "~20 karda reject-all cells" figure in the ask/controller_fix undercounts: 57 measured.

## Verdict

**ACCEPT.** The fix is present exactly as described (one word, two locations, justification
unchanged, comment/prose-only), the direction word is correct against the sha-verified pinned
source and the campaign convention, the coverage row's hash matches the on-disk bytes, and the
mechanical gate reproduces the expected pre-lock rejection identically to the locked fixture.
