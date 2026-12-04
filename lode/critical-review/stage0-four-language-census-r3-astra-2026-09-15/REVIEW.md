# Stage 0 four-language census R3 — Astra review

**REQUEST CHANGES globally. Stage 0 cannot close.**

| Package | Decision |
|---|---|
| AdaBasic R3 | REQUEST CHANGES |
| CABOL R3 | REQUEST CHANGES |
| Karda R3 | REQUEST CHANGES |
| PasCard R3 | REQUEST CHANGES |
| Checker `d8a068b1e..0d0845647` | REQUEST CHANGES |

1. **AdaBasic: source refusals are classified as supported positives.**  
   `test/adabasic/test_adabasic.ml:303`, `:333`, and `:364` supply INT/BOOL typing mismatches. Lines 310–329 and 340–358 explicitly require `ABAS-COERCE` and no artifacts. All three embedded records say `supported-positive`. The census must distinguish parsing success from checking/compilation success and preserve the exact refusal assertions. The sampled GEN2 records are better: `box_source`, `vault_source`, and `nope_source` have correct byte hashes and the expected positive/negative distinction.

2. **CABOL: runtime and arithmetic fixtures remain wrongly classified as source negatives.**  
   This error exists in the R3 report’s `corrected_disposition`, as well as the integrated ledger:
   - `test/contracts/negative_literal_test.cabol`: the program tests signed arithmetic and accepts at line 98. `scripts/test_pluc_integration.sh:2976–2994` compiles it and runs its vectors.
   - `test/contracts/size_error_test.cabol`: tests `ON SIZE ERROR` statements and accepts at line 50. Its retained source-map source is also wrongly negative.
   - `test/contracts/bank_10_transfer_negative_second_output_defect.cabol`: the report itself describes it as “compile-positive.” `scripts/test_blaster.sh:9245–9260` binds compilation and artifact paths.
   - `test/family/cabol/c01_vesting_reject.cabol`: lines 35–41 describe a runtime rejection. `test/family/test_c01_agreement.ml:107` and `:169` compile the source.

   These programs require retained compilation and runtime evidence. Filename words such as “negative,” “reject,” and “error” are not classification evidence.

3. **Karda: embedded-program closure is substantially incomplete.**  
   The report inventories programs in only `test/karda/test_narrowing.ml`; other language-owned hosts bypass review:
   - `test/karda/test_gen2_datum_records.ml:49–70` contains four source definitions, including positive programs and refused projections. Lines 19–20 and 44–47 expose their compiler/parser consumers. The ledger marks the host `not-applicable`, with zero programs.
   - `test/karda/test_karda.ml:69`, `:81`, and `:100` define public FC03/FC01/FC05 source. The host also has zero embedded programs.
   - `docs/family-site/karda.html:68–98`, `:103–128`, and `:133` onward contain displayed Karda programs. Its row dismisses these as documentation copies and marks them `not-applicable`. The goal explicitly includes such copies, and the AdaBasic/PasCard HTML rows correctly inventory them.

4. **PasCard: blanket positive classification contradicts refusal tests.**  
   All 362 records in `test/pascard/test_pascard.ml` are `supported-positive`. However:
   - Lines 116–123 supply terminal-continuation programs to `assert_unreachable_lower_error`, which requires no artifacts and `PC-LOWER` at lines 71–85.
   - `test/pascard/test_gen2_datum_records.ml:277–286` requires located refusal for the no-record source definitions. The corresponding records starting at lines 103 and 125 are positive.
   - Lines 352–355 require refusal for an unknown field, while its source record is also positive.

   Records also retain unresolved descriptions such as “mixed or implicit; enclosing source/test must be checked” and “test-only consumer of PasCard public/private route.” Those are not reviewed purpose or route facts.

5. **All four integrations retain generic dependency and behavior placeholders.**  
   Every one of the **1,367 language-owned rows** has the same sole `dependencies` entry: `plutus-v3-abi-pin.json`. PasCard’s report contains actual parser/compiler/test dependencies, but these are absent from the integrated dependency field. Repeated questions such as “Which retained public command result proves the reviewed baseline behavior for PATH?” rename the outstanding census task; they do not identify a bounded unresolved dependency.

   README, USAGE, backend compile, `ast_pp`, and all **86 tracked map goldens** now have rows. All **663 non-lode whole-source files** checked have rows. Thus those earlier file-membership omissions have improved. Their presence does not establish consumer, behavior, or dependency closure. The CABOL first-package manifest now includes the sampled direct `level_number` consumers; the reviewer found no additional omission in that specific constructor search.

6. **Checker package: demonstrated validation escapes and missing regression tests.**
   - `_validate_authority_occurrence`, around lines 668–687, accepts a host path unrelated to `row_id` when no top-level `path` exists. The comparison defaults to the same host value.
   - Independent in-memory probes also accepted an unknown sink, an expression span outside the host, and `expected={"kind":"program"}` without program IDs.
   - `validate_document:1271–1287` checks exact link equality only for rows present in `authority_by_row`. Adding an invented occurrence to another row passes. Extras and modified mappings on an authority-owned row correctly fail.
   - The unchanged retained authority lacks `registry_sha256` and uses `expected_resolution`, while the new checker requires `expected`. Loading it with immutable checker commit `0d0845647` produces **867 errors**: one missing registry digest and 866 missing mapping-field errors.
   - The package adds **one positive test**, at `test_locked_surface_migration_ledger.py:459`, without the corresponding adversarial cases.

Verification: all **1,367 report row byte counts and SHA-256 hashes** match pinned commit `e6827f7…`. PasCard report SHA matches the supplied `a747efcf…1320bb4`. Independently reconstructed AdaBasic literal and GEN2 assembly hashes match. `PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/test_locked_surface_migration_ledger.py` passes **26 tests**, despite the demonstrated gaps. Checker probes loaded source directly from immutable commit `0d0845647`.

No repository or report files were edited. No heavyweight builds were run.
