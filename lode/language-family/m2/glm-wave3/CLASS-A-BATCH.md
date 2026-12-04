# Class A batch identity report

Compares the default backend compile (`be`) against the legacy compile
(`CABOL_LEGACY_COMPILE=1`, `le`) for each `test/contracts/*.cabol`.

- Binary: `_build/default/src/cabol.exe` (invoked as
  `cabol compile FILE -o /tmp/be_XXX.uplc` / `CABOL_LEGACY_COMPILE=1 cabol compile FILE -o /tmp/le_XXX.uplc`).
- Comparison: `cmp -s` on the two emitted `.uplc` files.
- Capped at the first 25 successful compiles (alphabetical order) to bound time.
- Contracts iterated alphabetically; the first 25 all compiled successfully in
  both modes, so the cap was reached without skipping or failing any file.

## Results

| file | be | le | identical | bytes (be) | bytes (le) | notes |
|------|----|----|-----------|------------|------------|-------|
| `test/contracts/always_accept.cabol` | OK | OK | yes | 39 | 39 |  |
| `test/contracts/amm_demo.cabol` | OK | OK | yes | 28888 | 28888 |  |
| `test/contracts/amm_stage2.cabol` | OK | OK | yes | 88800 | 88800 |  |
| `test/contracts/arithmetic_check.cabol` | OK | OK | yes | 4060 | 4060 |  |
| `test/contracts/arithmetic_proper.cabol` | OK | OK | yes | 6030 | 6030 |  |
| `test/contracts/array_assign_dynamic_test.cabol` | OK | OK | yes | 4154 | 4154 |  |
| `test/contracts/array_assign_test.cabol` | OK | OK | yes | 1040 | 1040 |  |
| `test/contracts/array_test.cabol` | OK | OK | yes | 6532 | 6532 |  |
| `test/contracts/assert_at_script_test.cabol` | OK | OK | yes | 3870 | 3870 |  |
| `test/contracts/assert_has_value_test.cabol` | OK | OK | yes | 2115 | 2115 |  |
| `test/contracts/assert_matches_test.cabol` | OK | OK | yes | 1700 | 1700 |  |
| `test/contracts/assert_minted_value_test.cabol` | OK | OK | yes | 1672 | 1672 |  |
| `test/contracts/assert_test.cabol` | OK | OK | yes | 2420 | 2420 |  |
| `test/contracts/bank_00_core_invariant_overdraw_defect.cabol` | OK | OK | yes | 161695 | 161695 |  |
| `test/contracts/bank_01_deposit_owner_takeover_defect.cabol` | OK | OK | yes | 191264 | 191264 |  |
| `test/contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol` | OK | OK | yes | 187357 | 187357 |  |
| `test/contracts/bank_03_increase_balance_without_deposit_defect.cabol` | OK | OK | yes | 36502 | 36502 |  |
| `test/contracts/bank_04_lifecycle_forged_account_defect.cabol` | OK | OK | yes | 291020 | 291020 |  |
| `test/contracts/bank_05_misconfiguration_fake_config_defect.cabol` | OK | OK | yes | 321485 | 321485 |  |
| `test/contracts/bank_06_free_mint_extra_account_token_defect.cabol` | OK | OK | yes | 7046 | 7046 |  |
| `test/contracts/bank_07_no_mint_no_problem_token_escape_defect.cabol` | OK | OK | yes | 322167 | 322167 |  |
| `test/contracts/bank_08_self_collision_token_escape_defect.cabol` | OK | OK | yes | 434902 | 434902 |  |
| `test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol` | OK | OK | yes | 416515 | 416515 |  |
| `test/contracts/bank_10_transfer_negative_second_output_defect.cabol` | OK | OK | yes | 259106 | 259106 |  |
| `test/contracts/bank_11_cheques_unbound_key_defect.cabol` | OK | OK | yes | 209643 | 209643 |  |

## Summary

| metric | count |
|--------|-------|
| total tried | 25 |
| both_ok | 25 |
| identical | 25 |
| differ | 0 |
| fail_be | 0 |
| fail_le | 0 |

All 25 compiled contracts produce byte-identical UPLC output under the default
backend compile and the legacy compile. Notably the byte sizes themselves match
exactly (e.g. `bank_08` at 434902 bytes), which means the two paths are emitting
the same serialization for the full range of contract sizes observed here (39 B
to ~435 KB).

This 25-file cap is an alphabetical prefix of `test/contracts/*.cabol`; it does
not exercise the `blaster_*` theorem tests or later contracts. A follow-up pass
could extend the cap (or sweep failures) to widen coverage.
