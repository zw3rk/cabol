# Verdict: FAIL

Reviewed candidate `ea967f2d02e10d2e5db5649a55178da53d8534e6` over base `62afc303bcd59ecc82c1c33d93becb28b9b26471`.

## Blocking findings

1. The authored semantic/vector authority is incomplete.

   The frozen review requires exact typed constants and isolated controls for each policy gate ([review lines 94–172](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/lode/critical-review/family-contract-census-cleanroom-2026-08-14/sol-xhigh-review.md:94)). The manifest instead uses `"baseline"` and abstract mutation labels on [its single line](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/test/family/family_contract_coverage.json:1). The checker only requires cases declared by that same manifest at [check_family_contract_coverage.py:542](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:542).

   My required-control census exited 1 and found 16 missing controls, including:

   - FC01 deadline−1.
   - FC02 missing `!` and extra NUL.
   - FC04 missing/duplicate authority, quantities 0 and 2, and current-policy mismatch.
   - FC05 isolated early-time and underpayment negatives.
   - FC06 minus-one refund and wrong-seller-from-plus-one.
   - FC07 separate datum and redeemer noninterference.

   FC05 is also modeled as separate `claim` and `cancel` implementations/artifacts, while the frozen policy requires one redeemer-dispatched validator with exact constructors. This is a semantic-authority defect, not style.

2. Fabricated evidence can promote a live cell to L4.

   Evidence validation at [check_family_contract_coverage.py:558](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:558) accepts any 40 hexadecimal characters as a reviewed commit. Artifact outcome and boundary digests are only checked for hexadecimal shape at [line 627](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:627). L4 only checks that nine path-binding dictionaries exist.

   I mutated FC00/PasCard with:

   - `reviewed_commit = "0" * 40`;
   - `synthetic = false`;
   - one ordinary README reused as the dossier and all nine L4 facts;
   - arbitrary artifact, outcome, boundary, and evidence digests;
   - a self-asserted route receipt.

   After recomputing stored digests, the real audit exited 0 and rendered:

   ```text
   | FC00 | L4 | L0 | L0 | L0 |
   fake_non_synthetic_L4_accepted
   ```

   Neither the hidden `--allow-synthetic` switch at [line 784](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:784) nor a test-only override was needed. This is a production promotion backdoor.

3. Invalid authority can be mislabeled as expected incompleteness.

   `row_tables` performs unsafe operations on unvalidated nested types at [line 215](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:215). `main` does not catch `TypeError` at [line 802](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:802).

   Concrete mutation:

   ```sh
   # Set legacy_snapshot to null and feed it through /dev/stdin.
   FAMILY_CONTRACT_COVERAGE_MANIFEST=/dev/stdin \
     python3 scripts/test/family/check_family_contract_coverage.py --completeness
   ```

   Direct result: exit 1 with an uncaught `TypeError`. The Make wrapper at [Makefile:246](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/Makefile:246) then exited 2 but printed only:

   ```text
   EXPECTED-INCOMPLETE: FC00-FC07 coverage is below L4
   ```

   Thus an invalid authority enters the incomplete class instead of `AUDIT-ERROR`.

4. Census language ownership and byte-collision equality are not enforced.

   Source validation does not bind extensions or paths to `row["language"]` at [check_family_contract_coverage.py:327](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:327). Rendered language counts are hard-coded at [line 741](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:741).

   I changed `SRC-066`, a prohibited `.karda` TABLE source, from language `karda` to `pascard`, recomputed the corpus digest, and ran the real checker. It exited 0 and still reported the fixed 19-Karda count.

   There are also eight equal-byte source pairs, all with `duplicate_of = null`. The checker only verifies links when authors provide one at [line 368](/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814/scripts/test/family/check_family_contract_coverage.py:368). It never requires equal-byte rows to declare collision equality.

## Confirmed correct

- Independent inventory: PasCard 49, AdaBasic 22, Karda 19, CardaLog 17; 107 frontend sources, eight CABOL rows, ten Aiken references, 115 source rows, 32 ordered cells.
- Every live file byte count and SHA-256 matched.
- Recomputed roots matched exactly:
  - semantic `e33271ea4a57d098d44ed7c67c38d0732d346adafc3c4b571f6a2af97b148a8f`
  - vector `3a10c68f35399f56740c7317ab467baf4ea7a17c55699eee7245600dade621c2`
  - corpus `1d3212b7ad3436af98474f8f04ad5651f8163e9490325d5fc370bdf98c701861`
- All 40 implementations and 32 cells currently derive L0.
- All ten variants have all six ABI boundary categories.
- Karda lexical probes passed, including comments/strings, exact `ASSERT "ben" IN SIGNERS`, trailing junk, and `LET THRESHOLD IS 2`. All 11 classified live Karda sources had no policy, variants, ownership, or true-to-form claim.
- The generated report explicitly says the census deprecates tabular syntax while the public compiler still accepts it.
- Legacy hashes remain exact:
  - `04af6ce1…190f`
  - `4d24d6c…713`
  - `2e93172e…650`
  - `af92349e…e95c`
- All 25 changed files are inside the ACL. No frontend/product file changed. No prohibited attribution trailer was present. `git diff --check` exited 0.

## Reproduced command exits

| Command/test | Exit |
|---|---:|
| C32 `--audit` | 0 |
| C32 `--check-generated` | 0 |
| Direct C32 completeness | 1, expected incomplete |
| Make C32 completeness | 2, expected incomplete |
| Generated Markdown drift | 2, `GENERATED` |
| FC04 fixed-TokenName mutation | 2, `SEMANTIC` |
| FC06 equality-refund mutation | 2, `VECTOR` |
| Karda prohibited-source ownership mutation | 2, `KARDA` |
| Actual tracked symlink path mutation | 2, `PATH` |
| Duplicate JSON key mutation | 2, `SCHEMA` |
| Unknown authority key through Make | 2, `AUDIT-ERROR` |
| Karda-to-PasCard relabel mutation | **0 — bug** |
| Fabricated non-synthetic L4 mutation | **0 — bug** |
| `legacy_snapshot = null`, direct | **1 — bug** |
| Same invalid authority through Make | **2 with `EXPECTED-INCOMPLETE` — bug** |

The two full self-test drivers could not run in this enforced read-only environment because Python found no writable temporary directory. I reproduced their important seams in memory and through `/dev/stdin` instead. The worktree was not modified.
