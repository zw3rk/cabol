# Karda Stage 0 census R6 — Astra review

**REQUEST CHANGES.** R6 reproduces deterministically, but its census and consumer evidence remain incomplete.

All source spans below refer to pinned commit `e6827f7ef3aca40b685f08f7de10c36af280540e`.

1. **Concrete programs remain absent.**

   - `test/karda/test_gen3_aliases_control.ml:89–105` defines `aliased_signer_paid`; lines 154–155 compile it; lines 157–168 assert acceptance and runtime rejection.
   - `test/karda/test_gen5_nested_mint.ml:129–167` defines seven source programs. The wrapper at 169–179 compiles and evaluates sources; lines 181–198 consume three positive minting programs.
   - `test/karda/test_gen10_context_purpose.ml:439,441,443` supplies three distinct unknown-purpose inputs to the located parser-refusal helper at 429–437.
   - `test/karda/test_karda.ml:5305–5319` compiles the quoted-percent program and checks its artifact bytes. Lines 5328–5349 compile distinct `MODE` builder instances.
   - `test/karda/clients/ox_fl_w2_compile_located_client.ml` contains negative inputs at 47, 52, 56, 67, 75–87 and 115, plus the positive source at 129–135.

   GEN3, GEN5 and the installed client retain `embedded_inventory_status=not-applicable`, empty program inventories, and no unresolved consumers.

2. **Consumer provenance still uses substring matches instead of argument flow.**

   `/tmp/build_karda_r6.py:64–74` records any later line containing a name, including test names, assertions and suite registrations.

   - `gen10-tautology-purpose` links to line 413, which compiles the **unprefixed** tautology. Its actual prefixed source and compiler call are at 421–422.
   - Every GEN10 purpose instance links to builder line 239 and the **certifying-only** roundtrip source at 446. The concrete purpose selection and compile/assertion chain at 238–260 and subsequent callers are not represented.
   - `k5-trailing-comments` incorrectly includes assertion-message lines 5371 and 5374 as consumers of the `commented` binding.

   The public-FC01 and GEN2 links identified in R5 were corrected, but the general defect remains.

3. **The validator accepts coherent false evidence.**

   The independent probe script accepted all eight mutations:

   - fabricated source bytes with matching hashes, including `assembly_expected_sha256`;
   - `Invented.compile` at an unchanged consumer span;
   - an unrelated bounded span using the “recorded from exact host route review” text bypass;
   - dependency symbol `Invented.parse`;
   - removal of every definition and its references;
   - a false GEN11 `MINTING` purpose, with matching ABI and summary;
   - a positive GEN11 program relabeled as source refusal;
   - removal of every nested consumer link.

   Simple impossible spans, deletion of definitions alone, and deletion of nested programs now fail. Those checks do not establish source-backed correctness.

   Reproduction:
   ```text
   timeout 60 python3 /tmp/karda-r6-acceptance.6pG98W/validator-probes.py
   ```
   Exit **0**. Full results: `/tmp/karda-r6-acceptance.6pG98W/validator-probes.json`.

4. **Definition and dependency evidence remains incomplete.**

   - The `gen7_nested_spent` definition omits `authority_txid_hex`, leaving `txid = ""`. Its recipe promises `assembly_dependencies`, but that field is absent.
   - `named_locked_source` is a function of `digest` at `test_gen11_bounded_horn.ml:101–105`. R6 records a concrete instance as a complete definition with no parameters.
   - `/tmp/build_karda_r6.py:88–106` assigns a common dependency template. GEN11’s direct `Family_policy.recognise` dependency, exercised at 372 and 403, is absent.
   - The retained dependency summary is stale: it reports 124 artifact dependencies; the current rows contain 420 artifact edges across 156 rows.

5. **“Zero unresolved consumers” is still unsupported.**

   Generator lines 299–311 initialize unresolved lists as empty. Line 330 derives closure from host metadata and nonempty dependency lists. Missing programs therefore cannot make the result unresolved. This repeats the R5 closure failure.

Verified improvements and commands:

- All four supplied SHA-256 values match exactly.
- `timeout 60 python3 /tmp/karda-baseline-r6-dry-integration.py` exited **0**, including both supplied validators.
- Two completed runs of `python3 /tmp/build_karda_r6.py --output <scratch>` reproduced the candidate exactly: approximately **24.00 s** and **25.18 s**. An intervening run exceeded my **25 s** subprocess bound; the retry completed under **60 s**.
- `python3 /tmp/build_karda_r6_host_inventory.py --output <scratch>`, bounded to **55 s**, exited **0** and reproduced the inventory exactly.
- Native `ocaml <scratch>/audit.ml`, bounded to **30 s**, independently reconstructed **40** recorded source assemblies with **zero byte mismatches**. GEN10 mixed authority is correctly **264 bytes**, SHA `8ba4b1ee621d50be720de2928b53f1256d76b80deb964dbee13e4341c6839ec3`.
- GEN10’s Minting correction and the two mandatory source-refusal classifications match the pinned tests. Flat and nested program counts now agree at **93**.

No repository or candidate artifacts were edited. The existing migration-ledger dirt remains unchanged. No heavyweight builds ran. The next revision needs a complete consumer inventory and source-backed provenance checks; another fixed program-count assertion cannot close this review.
