**REJECT — CABOL R4 foundation snapshot R7.** The R6 provenance bypass is closed. One P2 remains in the independent oracle.

1. **P2 — The oracle emits invalid JSON for valid Unicode filenames.** [typed_oracle.ml:59](/tmp/cabol-baseline-r4-foundation-r7-astra-hard-fix/typed_oracle.ml:59) uses OCaml `%S` to serialize JSON strings. This produces decimal escapes such as `\195\169`, which JSON rejects.

   Two independent reproductions:

   | Source | OCaml | Resolver | Oracle |
   |---|---:|---|---|
   | R6 fixture preceded by `# 100 "é.ml"` | 0 | 2; correct structured directive blocker | 0; invalid JSON |
   | Plain fixture stored as `physical-é.ml` | 0 | 0; valid JSON | 0; invalid JSON |

   Example oracle field:

   ```text
   "declaration_host":"\195\169.ml"
   ```

   Use valid JSON string encoding for every oracle string field. Add paired ASCII/Unicode physical and logical filename controls that parse the complete output and verify physical ownership, spans and identities.

2. **The R6 P1 is verified closed.** The physical lexer-gap guard executes before parsing, typing or declaration emission. The exact reviewer fixture and bundled variants return only structured `unsupported-line-directive` blockers. Independent testing added **11 compiler-valid directive forms**, including compact syntax, tabs, leading zeros, trailing flags/data/hashes, CRLF and UTF-8 preceding comments. All produced correct physical hosts, exact byte spans and `structure/line-directives/0` addresses.

   **Nine additional compiler-valid controls** produced no directive false positives, covering hash operators, method hashes, character literals, ordinary/named quoted strings, nested comments, docstrings and whitespace. Docstrings retain their separate unsupported-attribute blocker.

   Oracle source ownership now comes from the compiler-selected local UID inventory, independently of logical filenames. It does not import either production selection or guard code.

3. **Prior accepted controls remain intact.**
   - **32 original sources + 19 controls + 40 R6 probes** pass.
   - Duplicate constructors/labels, `type nonrec`, qualified physical spans, constraints, attributes and module aliases retain their reviewed behavior.
   - **19 bundled R7 controls** pass; all **90 coherent ownership mutations** reject.
   - Independent Git reconstruction reproduces **4,896 tracked**, **3,096 outside `lode`**, **512 CABOL**, **14 copybooks**, **736 `.ml`**, and **248 `.mli`** paths.
   - Sets remain **740 owned**, **714 shared**, **1,454 union**, **102 archives**, with **526 open obligations**.
   - All **38 original mutations** reject between passing controls; the reconstructed reference remains unchanged.
   - Reconstruction reads **3,104 permitted blobs**. All **984 OCaml hosts** parse with **OCaml 5.3.0**.
   - Original/relocated tooling, paths with spaces, empty/default settings, explicit candidates and invalid configuration checks pass. All eight incomplete semantic targets return **2**.
   - Accepted denominator, batching, timer, configuration, Make and verification files are byte-identical to R6.

4. **Commands and immutable evidence.** Executed sequentially under the controller’s lease:

   ```text
   timeout --kill-after=5s 150 make -j1 foundation-test 'INPUT=REVIEW/original inventory.json'
   timeout --kill-after=5s 150 python3 -B SNAPSHOT/test_tooling.py
   timeout --kill-after=5s 150 python3 -B REVIEW/additional_scope.py
   timeout --kill-after=5s 150 python3 -B REVIEW/independent_denominators.py
   ```

   All returned **0**; `additional_scope.py` retains the detected oracle defect. Compiler builds used **20-second** limits; individual probes used **5-second** limits.

   Verified unchanged hashes:

   ```text
   MANIFEST-r7.json
   fafbfdf765a345d90137ef7e49809baaa9689b527a7d0bdf6f67eb8c4557b878

   physical_source_guard.ml
   3994c96136d910fa1b17b16408aacf704e56a4dc20df14edbf05ec819ac7ebd4

   scope_driver.ml
   14ce22c84f4f7bd2a31fe5bb98612276545f538d862abd8e595198e01254402d

   typed_oracle.ml
   e18e2f73dbdd91ce086a7a598ad43ab3b2a9449b87a9de9f8c015f9ef3c60646
   ```

   All **39 manifest-listed files** remain unchanged, with no generated additions. Raw independent evidence is retained in [the review directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r7-independent-review-7ydz0hab); relocation logs are in [the tooling directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r5-replays-2izio5o2).

The build lease is released. No repository/snapshot edits, protected-ledger reads, candidate publication, push or deployment occurred. This review covers the bounded foundation only; full R4 semantic provenance and Stage 0 remain unqualified.
