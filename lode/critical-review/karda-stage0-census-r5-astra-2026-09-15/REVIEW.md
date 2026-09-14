# Karda Stage 0 census R5 — Astra review

**REQUEST CHANGES — Karda R5 remains incomplete and contains incorrect source, consumer, and behavior evidence.**

1. **Consumer links point to unrelated programs.**  
   `/tmp/build_karda_r5.py:154–160` selects the first two later lines containing a route token, without tracing the source argument.
   - `public-fc01` links to `test/karda/test_karda.ml:553`, which compiles `"TABLE t\nROW a 10\nTHRESHOLD 10\n"`.
   - `gen2-missing-field` links to `test_gen2_datum_records.ml:119` and `:174`, which compile the positive owner/unlock and beneficiary/deadline programs. Its actual refusal consumer is at lines 208–214.

   These links cannot establish source-to-assertion closure.

2. **The two open dependencies describe false ambiguities.**  
   Both GEN10 tests require source refusal:
   - `test_gen10_context_purpose.ml:380–385`;
   - `test_gen10_context_purpose.ml:403–408`.

   Each artifact branch checks a runtime rejection and then **unconditionally calls `assert_failure`**. R5 instead claims these branches are allowed alternatives and marks the programs `ambiguous`. This is a verified misreading of control flow, not an unresolved measurement question.

3. **One assembled source has incorrect bytes; another has the wrong purpose.**
   - `gen10-mixed-spending-authority`: independently reconstructing the OCaml source at lines 209–218 gives **264 bytes**, SHA:
     `8ba4b1ee621d50be720de2928b53f1256d76b80deb964dbee13e4341c6839ec3`.

     R5 inserts four indentation spaces and records **268 bytes**, SHA:
     `364aa58231a953c6c026015a0bd802201217ecae4a835339870f21a58916b034`.
   - `gen10-gen7-nested-spent` is labeled `SPENDING`. Its accepting `matching_authority` fixture is **Minting**, defined at `test_gen10_context_purpose.ml:107–109`. Lines 354–359 compile it, accept that fixture, and explicitly reject Spending.

4. **Additional hosts and concrete inputs remain absent.**
   - `test_gen11_bounded_horn.ml:101–140`: multiple source builders; concrete compilation consumers at lines 338–350; file-backed CLI execution begins at lines 463–465.
   - `test_gen4_helpers_compile.ml:123–129`: positive owner/unlock and refused tautology source definitions.
   - `test_contract_context_fc0506.ml:26–39`: named FC05/FC06 files consumed through the `M = Karda.Surface` alias and `read_file`.
   - Within already inventoried GEN10, the headerless program at lines 288–296 is missing.
   - Within `test_karda.ml`, the builder instances at lines 6455–6469—duplicate keys, empty keys, negative threshold, excessive threshold, and huge threshold—are missing.

   The first three hosts retain empty program inventories and no unresolved consumers. The file-backed contract host also has empty `file_read_edges`. Generator lines 248–271 derive “zero unresolved” from the presence of host metadata and dependency lists, not from complete consumer analysis.

5. **The retained report representations disagree.**  
   The flat inventory has 75 programs, but nested rows retain the old 52. GEN6 and GEN10 have flat records while their rows still say `embedded_inventory_status=not-applicable` with empty `embedded_programs`. All **23 newly added programs lack `disposition`**. Seven GEN10 source definitions have empty `instance_ids`, despite listed concrete instances.

6. **The validator accepts coherent false evidence.**  
   Independent in-memory mutations passed:
   - invented source bytes with matching byte count and SHA;
   - an invented consumer/callee with span `[-5, 999999]`;
   - an invented dependency symbol paired with an existing token;
   - removal of every source definition;
   - removal of every nested embedded program.

   Relevant gaps are `/tmp/karda-baseline-r5-validator.py:75–80`—only span bounds and internal hash consistency—and lines 59–63, which check token presence rather than the claimed symbol edge. Consumer spans are not validated. Definitions and nested/flat inventories lack complete reconciliation.

   The required self-test and dry-integration scripts remain absent. They are acceptance deliverables, especially given these demonstrated regression seams. Their absence is additional to the substantive rejection above.

**Verified improvements and commands:** all supplied full SHA values and abbreviated SHA prefixes match. Both validators exit **0**, despite the defects. Independent regeneration twice reproduces the report exactly, and inventory regeneration also matches:

- Report: `762d7df00fb9f556ac0f13027d380cdb9fe78650565841af4dd8eac9c550e678`
- Inventory: `1015fa1409b4059b5b370a470c9936740e2d251ca4862c112dca6fa415dfa672`
- Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`

Commands, each bounded to 60 seconds:

```text
python3 /tmp/karda-baseline-r5-validator.py
python3 /tmp/validate_karda_r5_inventory.py
python3 /tmp/build_karda_r5.py --output <scratch>/a.json
python3 /tmp/build_karda_r5.py --output <scratch>/b.json
python3 /tmp/build_karda_r5_host_inventory.py --output <scratch>/inventory.json
```

All exited **0**. The R4 regeneration mismatch is resolved; deterministic reproduction now reproduces the remaining census errors.

No supplied artifacts or repository files were edited. Scratch outputs were removed. No heavyweight builds were run.
