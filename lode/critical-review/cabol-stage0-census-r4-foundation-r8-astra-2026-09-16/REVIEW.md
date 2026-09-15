**ACCEPT — CABOL Stage-0 R4 foundation snapshot R8.** No blocking findings remain in this bounded correction. The R7 P2 is closed, and the accepted physical-source guard remains intact. This accepts the foundation package only; full semantic R4 and Stage 0 remain unqualified.

1. **Immutable closure and production preservation.**

   `MANIFEST-r8.json` matches all 41 listed files. The snapshot contains exactly those files plus the manifest, with no symlinks, compiled outputs, bytecode caches or generated additions. This is a source/evidence snapshot, not a Git worktree.

   Both declared Git pins resolve exactly. The accepted checker blob at `4165d737020635cc9ba6d8843b897ef8ef87382a` has the declared SHA-256. The source pin remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

   All 14 entries in `VALIDATION-r8.json.unchanged_from_r7` are byte-identical to the preserved R7 snapshot. These include the production resolver, physical-source guard, compiler-selected declaration inventory, denominator checker/mutations, source inventory, configuration, Makefile and verification code. Among common files, only `typed_oracle.ml`, `analyzer.py` and `test_tooling.py` changed. Their diffs match the stated encoder integration and additional controls. The R7 manifest remains unchanged.

2. **R7 P2 closed: valid JSON string encoding and complete streams.**

   [oracle_json.ml](/tmp/cabol-baseline-r4-foundation-r8-astra-hard-fix/oracle_json.ml:1) escapes quotes, backslashes and every byte below U+0020. It preserves valid UTF-8, including non-BMP characters and Unicode separators. All five variable string fields emitted by [typed_oracle.ml](/tmp/cabol-baseline-r4-foundation-r8-astra-hard-fix/typed_oracle.ml:59)—namespace, name, declaration host, physical host and compiler identity—pass through this independent encoder. No OCaml `%S` formatter remains on that JSON emission path.

   Independent tests parsed every LF-framed JSONL record as UTF-8 JSON, rejected duplicate keys, and consumed the complete output. Six physical filename controls covered ASCII, accented Unicode, non-BMP Unicode, quotes/backslashes, U+2028/U+2029 and every byte U+0001–U+001F. Nine logical filename controls covered Unicode, non-BMP, backslashes, hashes, every byte below U+0020 except CR/LF, NUL, Unicode separators, `_none_`, `stdlib.mli`, and an actual physical filename. Exact names, namespaces, compiler UIDs, physical use spans, local declaration spans and physical hosts matched the ASCII baseline. External predefined declarations remained external when their logical names collided with local-source names.

   A direct encoder roundtrip additionally covered ASCII U+0000–U+007F, UTF-8 boundary values through U+10FFFF, quotes, backslashes, NUL and Unicode separators. The unchanged R7 oracle passes the ASCII control but produces invalid JSON for the same accented physical filename accepted by R8. This independently demonstrates regression sensitivity.

   The validation document correctly excludes literal quote/CR/LF bytes from logical filename claims. An independent compiler probe confirmed that a quote terminates the directive filename even when preceded by a backslash; it does not encode a literal filename quote. Physical filenames and arbitrary text cover those JSON encoding cases.

3. **Physical versus logical ownership and directive rejection remain sound.**

   The production guard runs before parsing, typing or declaration emission. The exact `# 100 "é.ml"` source and the additional logical-name controls produced only the structured `unsupported-line-directive` blocker, with the real physical host, exact physical byte span, null declaration and `structure/line-directives/0` address. The independent oracle retained local ownership through compiler-selected declaration UIDs rather than logical filenames.

   Five additional compiler-valid directive forms covered compact syntax, tabs/leading zeros, trailing flags/hash data, CRLF and a preceding UTF-8 comment containing a fake directive. Nine compiler-valid non-directive controls covered ordinary/nested comments, docstrings, ordinary/quoted/named-quoted strings, a hash character literal, a hash operator and method syntax. None caused a line-directive false positive. Unsupported docstring/method constructs retained their separate nonzero foundation blockers.

4. **Focused regression results and evidence fidelity.**

   Executed sequentially from the independent review directory:

   ```text
   timeout 45 make -j1 -f /tmp/cabol-baseline-r4-foundation-r8-astra-hard-fix/Makefile scope-test
   ```

   Exit **0**, **5.563 seconds**. This replays the 32 original sources, 19 prior controls and 40 R6 probes; all 19 R7 physical-source controls and 90 coherent ownership mutations; and all 24 R8 complete-stream filename controls plus the diagnostic-text roundtrip.

   ```text
   timeout 45 python3 -B REVIEW/independent_checks.py
   ```

   Exit **0**, **2.364 seconds**, with 100 retained subprocess records. Compiler builds had 20-second limits; individual probes had 5-second limits. The compiler was OCaml **5.3.0**. These checks contain the independent cases described above and retain raw source, build output, executables, stdout and stderr.

   Each of these commands was also run separately under a 5-second subprocess limit:

   ```text
   make -j1 -f /tmp/cabol-baseline-r4-foundation-r8-astra-hard-fix/Makefile TARGET
   TARGET = replay-builders, replay-copy, mutations, dry-integration,
            determinism, no-oracle, generate, freeze
   ```

   All eight returned **2**. The inventory still contains **526** pending semantic obligations with empty occurrence lists. The preserved foundation/tooling receipts match the validation document's commands, exits and reported outputs. I did not rerun the larger foundation, relocation or 984-host parsing gates; their implementation and pinned inputs are unchanged from R7. This review ran the focused correction and regression checks above.

   One initial reviewer probe expected eight oracle records instead of nine. The compiler retains two copies of the explicit `b` annotation. The reviewer expectation was corrected, and both versions and the failed attempt's evidence are retained. No candidate change was made.

5. **Hashes, evidence and final status.**

   ```text
   MANIFEST-r8.json
   b6b32d5e0bc812be4617fc86372228d00413bbdf36e4721ae46ce198ce7a6d86

   oracle_json.ml
   3b5d4478210cad431a162be1acbf2ba73afd5e8afb98819ff9797019c6231830

   typed_oracle.ml
   c1296382a33ec012fab4f5cddd8404cb59989fb83795d97a2610a0cbd74ed5d7

   physical_source_guard.ml
   3994c96136d910fa1b17b16408aacf704e56a4dc20df14edbf05ec819ac7ebd4

   scope_driver.ml
   14ce22c84f4f7bd2a31fe5bb98612276545f538d862abd8e595198e01254402d
   ```

   Raw independent evidence is retained at [the review directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r8-independent-review-l6keqapm). Its 472-entry `SHA256SUMS` has SHA-256:

   ```text
   424b2b8b8a705c19357b276ee9fe7aa61a26b933298e11ea2206e390533cdcce
   ```

   Final snapshot verification reproduced all manifest hashes and the exact file set. The candidate remains unchanged with no generated additions. The requested review report is the only controller file written by this review. The controller already had a modified protected migration ledger; its contents were never read or written here. No full/heavy gate, build lease, candidate publication, push, deployment or stage advancement occurred.
