Verdict: **FAIL** for exact tip `bba60c7e1f0e8bdba0395d9e97e9a486ec6dc715`.

I reviewed all three commits and the complete diff from `6c07976743ff31420c0bab0edd51d677aa3fa116`. The census structure is strong, but the candidate has six material correctness blockers and two hardening defects.

## Blocking findings

1. **FC04 vectors use an invalid variant, and validation accepts them.**

   FC04 requires variant `policy`, but all 16 FC04 vectors use `validator`: [manifest](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/test/family/family_contract_coverage.json:814), [vector construction](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:539).

   [validate_policy](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:824) never checks that each vector’s `variant` belongs to `required_variants`. The self-test also lacks that mutation.

   Correction: retag FC04 vectors as `policy`; enforce vector-variant membership and minimum accept/negative coverage per required variant; add an isolated mutation test.

2. **Six contracts lack an explicit wrong-`ScriptInfo` ABI vector.**

   The active goal requires malformed datum, redeemer, context, and wrong-purpose/wrong-`ScriptInfo` coverage for every contract. Explicit malformed/wrong-`ScriptInfo` vectors exist only for FC00 and FC04: [FC00](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:490), [FC04](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:552).

   FC01, FC02, FC03, FC05, FC06, and FC07 have no explicit wrong tag/arity `ScriptInfo` vector. Generic malformed-context descriptions do not establish that boundary.

   Correction: add explicit wrong-`ScriptInfo` tag/arity vectors, separate from wrong-purpose vectors, and validate the required ABI coverage matrix structurally.

3. **The “implementation-resource-bound” class contains evidence failures, not resource boundaries.**

   The schema defines this class as `resource`: [checker](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:30). Yet FC00, FC01, FC02, FC04, FC05, FC06, and FC07 use it for missing artifacts, missing adapters, unknown adapters, or nonqualifying source evidence. Only FC03 includes an actual oversized-input boundary.

   This makes the claimed semantic/raw-ABI/resource partition false.

   Correction: add a distinct `evidence-integrity` class for census and artifact failures. Reserve `implementation-resource-bound` for reviewed size/cost/cap boundaries with actual expected outcomes. Add a mutation that detects semantic/evidence/resource conflation.

4. **The Karda disabled-syntax rule is incomplete and the scanner is not syntax-aware.**

   `DISABLED_KARDA_TOKENS` omits table-form `ASSERT`, although the approved Karda boundary deprecates it: [checker](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:34).

   The scanner at [lines 303–313](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:303) also:

   - treats `TABLE` in strings and inline comments as syntax;
   - misses `SUM (AMOUNT)`;
   - cannot distinguish deprecated table-form `ASSERT` from retained directive `ASSERT ... IN SIGNERS`.

   Current classifications happen to match the reviewed corpus, but the frozen identity rule does not safely classify mutations or future files.

   Correction: record table-form `ASSERT` explicitly and use a token/context-aware classifier, or an explicit reviewed-path table plus parser-derived facts. Add string, comment, spaced-`SUM`, table-`ASSERT`, and directive-`ASSERT` controls.

5. **FC06 freezes a deadline rule that contradicts the retained CABOL semantics.**

   The candidate accepts refund equality and states `lower >= deadline`: [policy](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:642), [equality vector](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:584).

   The tracked FC06 CABOL reference says `VALIDATE TIME-RANGE IS AFTER DEADLINE`: [ref.cabol](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/lode/language-family/packages/family-expose-2026-08-08/03-portfolio/contracts/FC06-htlc-hashlock/cabol/ref.cabol:53). CABOL lowers `AFTER` to strict `deadline < lower`: [transform_validate.ml](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/src/cps/transform_validate.ml:298), specifically [line 331](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/src/cps/transform_validate.ml:331).

   Correction: absent a separate reviewed semantic change, freeze FC06 as strict `lower > deadline`; make equality reject and `deadline + 1` accept. Otherwise obtain explicit approval for `>=` and mark the CABOL reference approximate rather than exact.

6. **FC04 weakens “exactly one asset” and leaves `token_name` unused.**

   The candidate says “exactly one nonzero current-policy token entry”: [policy](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:636). That permits additional zero-valued entries, while the approved boundary requires exactly one asset entry under the current policy and quantity exactly `1`.

   The configuration also declares `token_name`, but no rule or negative vector checks it.

   Correction: count all current-policy asset entries and require exactly one entry with quantity `1`; add a second-zero-entry negative if the raw representation permits it. Either enforce the configured token name and add a wrong-name vector, or remove `token_name` from configuration.

## Additional required repairs

7. The generated table labels a column “First gate for all cells” but hardcodes `L1 reviewer-backed source evidence` for every policy: [generator](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/scripts/test/family/check_family_contract_coverage.py:1026), [output](/Users/angerman/Projects/zw3rk/cabol-c32-spec-census-v1-20260814-a/lode/language-family/FAMILY-CONTRACT-COVERAGE.md:47). This conflicts with the detailed FC04, FC05, and Karda gates. Compute the real gate summary or rename the column.

8. Self-tests do not isolate several fail-closed invariants: invalid vector variant, generic missing `first_missing_gate`, variant minimum mismatch, adapter state, invalid-source/artifact-set state, unsafe or symlink paths, and genuine semantic/resource conflation. The FC04 false pass proves the variant gap is material.

## Checks that passed

- Exactly 115 tracked inputs were classified, with no unexplained source.
- Exactly 32 ordered cells exist; all are strict L0 with no accepted artifacts.
- Filename hints are separate from semantic candidacy.
- CABOL and Aiken references remain outside accepted four-language evidence.
- Digest encoding and recomputation are coherent.
- Karda has no promoted public table or array showcase.
- The legacy 16-cell census files are byte-identical and its checks pass.
- ACL is clean; no FE or source implementation changed.
- `git diff --check` passed.
- Only the pre-existing untracked `.luna-wo/` remains. I made no edits and did not push.

Exact verification outcomes:

- `make test-family-contract-coverage-audit` — PASS, `inventory=115, cells=32`
- `make test-family-contract-coverage-self-test` — PASS
- `make check-family-contract-coverage-generated` — PASS
- `python3 … --completeness` — expected exit 1, all 32 cells L0
- `nix develop -c make test-language-sample-parity-audit` — PASS
- `nix develop -c make test-language-sample-parity-self-test` — PASS
- `make check-language-sample-parity-generated` — PASS

After the corrections, regenerate all policy/vector/schema digests, the JSON census, and the generated report, then rerun the full command set above.
