# Manager review: C32 clean-room census candidate

Date: 2026-08-14

Verdict: **REJECTED before independent Sol acceptance**

## Candidate

- Base: `c236c8d6aaf0fb8eeec31a10f20854e5797b826b`
- Tip: `9366d59bf774f861576c9b50d955d0398ef93cb7`
- Commits: `5e462728d`, `339bc2f4a`, `9366d59bf`
- Branch: `language/c32-census-cleanroom-20260814`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-20260814`
- Push/deployment: none

The candidate has useful clean-room material, but dispatcher exit 0 and green
declared gates are not acceptance.

## Blocking findings

1. The Karda directive exception is wider than the approved compatibility
   boundary. `_assert_directive` accepts any quoted name. Live reproduction:

   ```text
   classify_karda('ASSERT "alice" IN SIGNERS') = []
   karda_is_directive('ASSERT "alice" IN SIGNERS') = True
   ```

   The work order permits only the exact `ASSERT "ben" IN SIGNERS` form with no
   trailing junk.

2. The Karda classifier is not statement-form aware for five reserved words.
   It scans every identifier token, so:

   ```text
   classify_karda('LET THRESHOLD IS 2') = {'threshold-statement'}
   ```

   The frozen boundary is table `THRESHOLD`, not every use of a threshold
   identifier. This is an unexpected false positive in the APL/K/KDB language.

3. The completeness Make target is not fail-closed. The checker returns exit 1
   for both an invalid authority and the expected incomplete authority. The
   Make recipe maps every exit 1 to the same expected-RED exit 2. A schema
   mutation reproduced `main(['--completeness']) == 1`, so the recipe would
   label audit failure as intentional incompleteness.

4. The checker hard-codes every implementation and cell to L0. A prospective
   L1 row is rejected with `level: implementation is not L0`, before the
   intended L1 review gate. It therefore does not implement the required
   derived L0-L4 model or exercise future L2/L3/L4 mutations at their real
   gates. Several numbered mutation tests are only disconnected evidence
   profile mutations, not end-to-end promotion controls.

5. The generated-drift self-test does not call the real generated-view check.
   It writes `expected + "drift"` to a temporary file and compares those bytes
   locally. This does not prove that `--check-generated` rejects a mutated
   authoritative generated path.

These are acceptance-gate defects. They do not change any language coverage
counter and do not prove or disprove a frontend implementation.

## Independent command outcomes

Manager-run commands after Luna finished:

- Python compile: exit 0
- C32 self-test: exit 0
- C32 audit: exit 0
- C32 generated check: exit 0
- direct C32 completeness: exit 1 (expected RED; 32 L0)
- Make C32 completeness: exit 2 (expected RED on the valid authority, but the
  fail-closed defect above remains)
- legacy parity self-test: exit 0
- legacy parity audit: exit 0
- legacy generated check: exit 0
- legacy completeness: exit 2 (expected RED; 16/16 test-only)
- `git diff --check`: exit 0

Candidate measurements:

- manifest: 89,384 bytes, 1 line
- checker + self-test: 1,096 lines
- generated report: 4,711 bytes
- inventory: 107 frontend + 8 CABOL = 115
- Aiken tracked references: 10
- cells: 32 L0
- semantic root:
  `d04aa6371ffe55d9b5bd0464094ebd02ca8498777335467c48066f051171037e`
- deprecated Karda sources: 7

The four legacy authority hashes remain byte-identical to base. The committed
diff is inside the frozen ACL and has no prohibited attribution trailer.

## Luna evidence

Attempt 1 was manager-terminated after repeated monolithic manifest-generation
commands produced no manifest:

- log root: `/tmp/cabol-c32-census-cleanroom.faxHkQ`
- response: 0 bytes,
  `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`
- stderr: 1,032,601 bytes,
  `488bbe01508b045dbf8c32b82fbce5c12cc55e8e28dbe452e5352be45c57d7bb`
- meta: 1,037 bytes,
  `6b4bb001dc6709126f77f48d54ddb481144d6c088f2519ae8971d526cb432786`

Attempt 2 completed:

- log root: `/tmp/cabol-c32-census-cleanroom-attempt2.BmRcHS`
- response: 2,263 bytes,
  `4deb8f786bf08563fb9e79842ac6601714f43d9b62e3bde02ed1ea9d99105482`
- stderr: 14,075,524 bytes,
  `7e9e1a4145090bb29f4b99907cfc4f8c38ea064d5722d0f5aa9f8255d123c37e`
- meta: 858 bytes,
  `3590624b9c1e7df5a6f595ff198675afc29775b5b95f28b777e7832972a4e982`

## Boundary and next action

The candidate correctly documents the user decision that Karda is the
APL/K/KDB-inspired array/vector language and SQL/table syntax belongs to a
future separate CardaSQL. It does **not** implement public Karda compiler
rejection; that remains a separate isolated frontend lane.

Do not integrate this tip. The two permitted Luna attempts are consumed. A
new controller decision is required to authorize a repair lane or direct
review-guided salvage. The smallest repair must make the directive literal
exact, make disabled syntax statement-aware, give audit failure a distinct
exit, implement real level derivation, and test generated drift through the
actual checker seam.
