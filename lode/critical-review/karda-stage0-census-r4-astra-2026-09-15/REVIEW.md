# Karda Stage 0 census R4 — Astra review

**REQUEST CHANGES — Karda R4 does not establish source or consumer closure.**

1. **Additional source-bearing hosts remain omitted.**
   - `test/karda/test_gen6_hashlock.ml:74–98` defines source builders and literals. Lines 181–217 compile their concrete inputs and check positive and negative runtime vectors.
   - `test/karda/test_gen10_context_purpose.ml:195–226` defines literal, concatenated, and parameterized sources. Lines 238–260 compile a concrete Certifying program and check its purpose matrix.

   Both rows remain `embedded_inventory_status=not-applicable`, with zero programs and closure marked `closed`. The host inventory claims “no new complete source definition found.” These are verified counterexamples to `unresolved_in_repo_consumers=0`.

2. **The newly inventoried `test_karda.ml` host remains substantially incomplete.**  
   R4 records only its three top-level FC constants. It omits:
   - `k5_vector_src`, assembled at `test/karda/test_karda.ml:5263–5265`;
   - further assembled vector inputs at lines 5280–5285;
   - the parameterized policy builder and concrete source consumers at lines 6415–6448;
   - file-backed compilation at lines 5998–6007.

   `/tmp/karda-stage0-r4.py:368–372` hardcodes four hosts. Lines 385–390 clear unresolved dependencies and mark every row closed without discovering these flows. The validator hardcodes the same four-host, 52-program denominator.

3. **Dependencies remain templates rather than audited closure.**  
   `/tmp/karda-stage0-r4.py:187–234` selects dependency lists by path category. For example, the `src/karda/surface.ml` row lists itself, itself again as the route, and `test/karda`. It omits actual dispatch dependencies visible at:
   - `surface.ml:2973`: `Narrowing.split`;
   - `:2982–2989`: `Constr_case` and `Narrowing.compile`;
   - `:2991–3002`: `Script_argument`;
   - `:3011`: `Migration.detect`.

   Every row has an empty `open_dependencies` list. Replacing the previous ABI-only placeholder with several category labels does not establish closure.

4. **Disposition evidence improved, but exact claims still exceed the assertions.**  
   The four GEN2 definitions and three HTML blocks are now represented. GEN2’s two `datum`missing` sources correctly receive source-negative dispositions, while owner/unlock and beneficiary/deadline remain positive programs with rejecting runtime vectors.

   However, the report assigns the exact diagnostic `KARD-E2213` to both missing-field cases. `test_gen2_datum_records.ml:211–223` accepts several alternatives, including `KARD-E2001` and field-name text. The census did not execute the compiler to establish one exact code. Runtime outcomes elsewhere remain generic strings such as `independent-from-source-outcome`, without their assertion-to-source mapping.

5. **Independent adversarial probes pass invalid evidence.**  
   The supplied R4 validator accepted each of these in-memory mutations:
   - change `gen2-missing-field` to `supported-positive` **and** `accepted-by-route`;
   - replace a dependency with nonexistent `src/karda/DOES_NOT_EXIST.ml` and `Imaginary.symbol`;
   - change a flat `embedded_sources` record’s decoded bytes while retaining its ID;
   - change `public-fc01` to purpose `MINTING`, ABI `anything`, and an unrelated public route.

   The seven supplied self-tests reject inconsistent individual fields or changes to the hardcoded counts. They do not catch these coherent false claims or discover omitted hosts.

6. **The supplied generator does not reproduce the submitted report.**  
   Running `/tmp/karda-stage0-r4.py --output <scratch>/regenerated.json` succeeds but produces:

   `0abc9765d946598932d8c7b0970aaf63b5b248e2a9e7711d5163698a3e1d26e7`

   This differs from the submitted report. Differences affect **`route_graph`, `rows`, and `summary`**, including 44 added file-read dependency records and changed host-inventory summary fields. The submitted artifact and generator must be reconciled before review acceptance.

Both requested hashes match:

- Report: `c032379780bbd94a352d6e46a1ce12316d562f9e75cef14ca481e0183d10e21c`
- Host inventory: `6a63c0a38f57e388650b909d4e4153618b07f9f485de0b727bcf14f7ae800883`

All **206 row byte counts and hashes** match pinned commit `e6827f7ef3aca40b685f08f7de10c36af280540e`. All named dependency paths in the submitted report exist; their claimed completeness is the problem.

These commands all exited **0**:

```text
python3 /tmp/validate_karda_r4_inventory.py
python3 /tmp/karda-baseline-r4-validator.py
python3 /tmp/karda-baseline-r4-selftest.py
python3 /tmp/karda-baseline-r4-dry-merge.py
python3 /tmp/karda-stage0-r4.py --output <scratch>/regenerated.json
```

No supplied artifacts or repository files were edited. Temporary regeneration files were removed. No heavyweight builds were run.
