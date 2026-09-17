**REJECT — CABOL Stage 0 census R14.** The physical census, actual ledger projection, earlier UTF-8 repairs and six named mutation closures authenticate. The logical census still invents programs, misresolves lexical scope, freezes incorrect application arguments, omits real COPY statements and misclassifies negative inputs. Two unchanged regression tests fail. The authority-host float repair works in the candidate but is absent from the integrated schema; a coherent integer host-span mutation still passes the public candidate verifier. Do not accept the census, discharge its source/COPY obligations, or close Stage 0.

Reviewed immutable commit `b9601791da04a415bbb2a3d5a4b4fc9e5fa7e358`, tree `e813458ad041edf10efd3539a10b7139accd7f03`, in `/tmp/cabol-stage0-census-r9-work`. The range is R13 `7a59fcb089354f2c9ae745bc33c128d9190b347e..b9601791da04a415bbb2a3d5a4b4fc9e5fa7e358`, including red commit `02b8f5f`; seven paths changed. All 50 tracked files match the immutable candidate. Controller starting HEAD was `967dc9c56657cac9d1b56536b03db07084c30568`. This review follows the applicable agent instructions, locked five-language goal, Stage 0 and baseline-census work orders, and the [R13 rejection](../cabol-stage0-census-r13-astra-2026-09-17/REVIEW.md). There are no applicable `CONTEXT.md` files in the reviewed paths.

1. **P1 — Token heuristics still invent CABOL inputs and do not establish lexical scope or exact application arguments.**

   R14 replaces character positions with byte positions in `_ocaml_tokens()`, but its graph still does not consume the accepted compiler-libs/scope evidence. `_ocaml_parser_facts()` accepts any dotted `parse` or `parse_string`, identifies top-level bindings from unindented `let`, treats global bindings as visible regardless of source order, selects the latest literal by byte offset, and includes fallbacks that select a global literal by name or merely because there is only one. `_ocaml_call_argument()` returns selected tokens rather than argument expressions. The verifier compares the result to the same frozen producer facts, without independently reconstructing scope or applications.

   There are concrete original false claims:

   - `src/cli_args.ml`: the CLI usage string `[9499,10266)` is an `embedded-program` through `Arg.parse specs anon_fun usage_msg` at `[10741,10775)`. It is CLI help consumed by OCaml's argument parser, not a CABOL program.
   - `test/test_midnight.ml`: `[10242,10267)` is the JSON fragment `"contentDigest": "%s"` passed to `Printf.sprintf`. R14 calls it a complete generated CABOL source and schedules parser replay. Other JSON status fragments and a shell script are likewise `embedded-source` builder templates. Selecting a formatter and a later raw literal does not prove a CABOL source producer.
   - `test/test_validation.ml`: the helper parser application `[6573,6621)` consumes parameter `code` at `[6617,6621)`, but its frozen `argument_span` is the caller's entire literal `[7198,7554)`, outside the application. The separate `parse_prog` parser application `[13085,13134)` consumes parameter `[13130,13134)`, but its frozen argument and input are `[12403,12966)`, a local literal from the preceding test. The real later callers consume `flat_three_01s` and `nested_spending`; this previous test literal is not in that helper's scope.
   - `test/cps/test_ast_origins.ml`: the newly enrolled parser application `[3377,3444)` now has the correct consumer span, but its claimed argument is the entire ordinary-string literal `[1933,2144)`. The actual source argument is `[3438,3444)`. Source provenance and argument expression identity must be separate edges.

   Independent tiny controls remain decisive. All parse with compiler-libs. A same-name function parameter still binds to an unrelated global literal; a call before a later global redefinition selects the later literal; a nested local binding leaks into a subsequent outer-scope call. Small compiled identity-parser programs confirm the actual results are respectively `inner`, `before`, and `outer`, contrary to the census selections. A tagged raw string `{cabol|...|cabol}` yields zero records. A parenthesized `String.trim source` argument yields the final identifier and truncates the application before its closing parenthesis. An unrelated `Other.parse` is treated as a CABOL parser.

   The eight generated-body calls in `test/test_negative.ml` are newly counted as literal assertions and complete embedded programs. Compiler-libs shows that the assertion argument is the builder application, not its body fragment. For example, the actual `assert_parses` application is `[33571,33633)`, with argument `[33585,33633)`. R14 freezes consumer `[33571,33632)` and body literal `[33603,33632)`. All eight new assertion records omit the final `)` and lack an assembled-source identity. The original 47 direct assertion applications remain exact.

   Two unchanged tests fail under a six-method, bounded selection:

   ```text
   test_complete_literal_assertion_edges_are_source_derived: 55 != 47
   test_known_source_derived_occurrences_are_distinct: 250 != 9
   ```

   The four selected new R14 tests pass. This is not full-suite evidence. The substantive defects above must be fixed before deciding whether a broader inventory warrants a reviewed test change; increasing the expected totals would not fix them.

   Verified repairs: the previously defective literal and application spans in `src/parser/test_parse.ml`, `test/backend/test_backend.ml` and `test/lsp/test_hover_corrected.ml` now agree with compiler-libs. The 115 CALL consumers in `test/test_call_cps.ml` and three in `test/test_call_statement.ml` retain exact direct application and argument spans. All 12 previously omitted full literals in the selected validation host are now present. The ordinary-string source in `test/cps/test_ast_origins.ml`, H2 source, and file-reading parser in `test/lsp/test_custom_linkage.ml` now have records. That closes physical omission of those inputs, not their complete call graph: H2's `transform set88_source` caller remains absent, helper argument identities are wrong, and the custom-linkage record still lacks its input-file and downstream LSP consumer edges.

2. **P1 — COPY discovery regresses to two statements, and negative dispositions still contradict assertions.**

   The qualified `COPY common/types.` record at `[352,370)` now retains `common/types` and selects the authenticated `copybooks/common/types.cpy`. However, `_copy_facts()` only accepts a name immediately followed by a period, treats every OCaml raw/ordinary string as opaque, and refuses copybook hosts. It therefore loses the real `COPY test_suppress SUPPRESSING ==DEBUG==.` at `[379,420)` in both `test/contracts/test_copy_suppressing.cabol` and its golden source. Neither has a COPY-use occurrence. It also omits all embedded circular and missing-copybook statements. Tiny positive/negative controls confirm qualified bare COPY is found, while REPLACING, SUPPRESSING, embedded raw strings, ordinary strings and nested copybook uses are not; a fixed-format comment and single-quoted DISPLAY text instead produce false COPY uses.

   `copy-source` discovery now labels every ordinary string containing uppercase `COPY` as source. In `test/reg_C1_copy_expansion_fail.ml`, 13 such records mix actual inputs with diagnostics and test names: `[459,484)` is `"* COPY expansion failed"`, `[3141,3187)` is a failure message, and `[5251,5284)` is the test title `"CLI circular COPY exits nonzero"`. These are not preprocessor input programs. The real ordinary source `[1960,2010)` and three circular strings have no COPY-use edges. The previously exact library preprocessor application `[2069,2186)` also no longer has a consumer record. The three exact `run_cli` applications remain enrolled, but no generated-file/search-path/assertion graph links them to the source producers.

   Missing-copybook `[2884,2913)` and circular `[3813,3853)` CLI consumers still say `supported-positive`, despite their explicit `status <> 0` assertions. The positive CLI case `[4563,4608)` remains positive as expected. In `test/test_validation.ml`, literal `[7740,8043)` is still positive although its caller requires `TARGET018`. `_validation_assertions()` returns no errors whenever it finds any `assert_lacks_error`; this case also excludes `DATA004`, which must not erase its required error. The four earlier `ID001`, `DATA001`, `STMT001` and `DATA006` repairs remain present.

   Resolution is still not derived from the real invocation: it appends arbitrary matching suffixes from the selected file set after guessed roots. `-I`, generated files, source location and actual preprocessor search behavior need explicit edges. A resolved filename label cannot discharge them.

3. **P1 — Shell repairs are partial; valid routes are still omitted or frozen with incorrect syntax.**

   R14 correctly removes the two R13 false compiler records from the module-list and mock-condition examples. It now splits the two `update_all_sourcemaps.sh` calls, retains the second `--pretty` output, removes `if`/`!` from compiler argv, and no longer records the trailing semicolon as a descriptor target. Tiny Bash recorder controls confirm backslashes in `'a\b'` and `"a\q"` are now preserved.

   The original route in `scripts/audit_cardano_ctf_corpus.sh` at `[3934,4084)` still records descriptor duplication target `1)`, because its closing subshell parenthesis is consumed as part of the target. Bash's target is descriptor `1`. The small independent subshell control reproduces this and also includes `(cabol` as the executable word. Further Bash-checked and harmless-recorder controls establish:

   - two commands separated by `|` or `&` become one argv containing the separator and the second command;
   - `2>"log path"` causes a real compiler command to produce zero facts;
   - text inside a quoted heredoc becomes a compiler invocation even though the recorder receives no call;
   - an unrelated `git compile ...` command is accepted without executable resolution;
   - shell redirection offsets still index decoded characters: with two `é` characters before `2>&1`, claimed `[39,42)` is the actual byte range `[41,44)`.

   These defects concern command and byte identity before variable expansion. They are not deferred runtime outcomes. The 680 runtime-vector argv arrays are identical to R13; three selected host spans now include two leading indentation bytes, changing their IDs and hashes. No real runtime vectors were executed in this review.

4. **P2 — Float-span closure is local to the candidate, and physical host-span binding still permits coherent drift.**

   Each of the six named coherent data-only mutations rejects with exit 1: occurrence-host rebinding, authority-source forgery, authority-physical-row swap, residual-package erasure, duplicate dependency and float occurrence span. Each group starts with an unchanged positive returning exit 0. The physical-host/producer float-span control also rejects. The R13 authority-host integral-float escape now returns exit 1 under the candidate verifier.

   The candidate schema differs from the actual integrated schema by the five lines applying `_validate_spans()` to hosts. A tiny real-authority control accepts the unchanged authority in both schemas; its integral-float host span is rejected by the candidate schema but accepted by the integrated schema. This needs a reviewed controller dependency before integration. Metadata loading with validation disabled and two tiny actual-row checks pass; they are not a full integration gate.

   A fresh coherent mutation decreases only `authority.hosts[0].span.byte_end` by one integer byte and refreshes the semantic registry/catalog digests. The public candidate verifier still returns **exit 0, `status: valid`**. Census, checker and frozen source bundle remain unchanged. The schema checks that the range is within the host, while census-to-authority comparison omits `span`. Require the exact physical-host span, not only integer type and bounds. All 48,948 original census/authority byte-offset fields are integers; these controls establish rejection gaps rather than an original numeric-type defect.

The independently authenticated counts are:

| Registry/class | Count | Established scope |
| --- | ---: | --- |
| Pinned tracked paths / excluded archive `.cabol` paths | 4,896 / 102 | Exact pinned Git tree and archive fence |
| Physical hosts | 1,455 | 740 accepted owned + 714 shared + `test/dune`; exact bytes, lengths, SHA-256, Git blobs and modes |
| Source/copybook files | 526 | 512 `.cabol`, 14 `.cpy` |
| Occurrences / open dependencies | 2,778 / 2,778 | Unique and internally bound; semantic defects above |
| Census rows / actual and projected ledger rows | 1,454 / 2,282 | Every projected ID/path/language matches the actual ledger |
| Embedded programs / builder records / literal assertions | 681 / 250 / 55 | Counts, not accepted source identities |
| COPY uses / ordinary COPY sources / CLI consumers | 2 / 27 / 8 | Includes omissions and invented classifications above |
| Source-file consumers / Dune registrations | 12 / 61 | Selected records; structural closure remains open |
| Compile / artifact / source-map records | 334 / 334 / 334 | Selected slices, not a proven route count |
| Runtime vectors | 680 | All argv arrays retained from R13; replay open |

The census row drop happened in **R13**, not R14. R12 had 1,455 rows and a 2,283-row projection because it invented `shared:test/dune`. Both R13 and R14 retain all 1,455 physical hosts but map root Dune to the existing `shared:test/test_negative.ml` row, giving 1,454 distinct rows and the correct 2,282-row ledger projection. This cardinality correction is valid. Assigning all 42 root-Dune name lines to that one row still does not prove stanza/module/library/generated-source/installed-client ownership.

The protected ledger is exactly 11,628,007 bytes, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its hash, size, mtime and inode are unchanged. The frozen bundle still carries a projection and digest, not the raw ledger bytes claimed by its loader comment. Only 81 physical hosts have any occurrence; **524 of 526 source/copybook rows have none**, with `physical-host-authentication` left as their residual despite proved physical identity. All 2,778 authority occurrences declare `non_invocation: true` and empty arguments. Producer, product, artifact, evidence and proof registries remain empty. Parser acceptance/COPY expansion, semantic classification, UPLC artifact closure and runtime-vector packages remain explicitly open. Keep them open and add precise missing source/consumer obligations; they do not permit omitting an embedded inventory.

Exact candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `census.py` | `e82fe59910f78a6afd2c796a9a38621fb3e43b308477a31391af38751ffb9922` |
| `test_census.py` | `5b86ba6192b4f07a16f753260a998152ba47954ac3978f586b176ec794a9fb87` |
| `census.json` | `e2abd2b10c2acc9cff8e1669692574002031ba8591790bbb031e4fda6adffaa8` |
| `authority.json` | `2db817c6e789d516d51ce478bd73c569705a9b70702197f1ddbb8b5064ca7ae3` |
| `frozen-source-bundle.json` | `dc581fb03566ad80697e398c0d9e1093e0b5c335ade13747b26fc77ef319f89c` |
| `occurrence-authorities.json` | `51c516b7233defacac9509ff393f1eae5b01032a7a7bb4e6db800a1ad0c12c65` |
| `locked_surface_occurrence_schema.py` | `46397bfe5fdb1efc57e0f2d3d2f96f4877ef0211a5b50a5f43a9e86ed48af627` |
| `Makefile` | `72015f36aa461b33e0bc1879aad643261a3d38f278839584958cde025b45dcae` |

Exact focused commands, with evidence root `/tmp/cabol-r14-independent-review-20260917`:

```text
timeout 60 python3 -B /tmp/cabol-r14-independent-review-20260917/facts.py
  exit 0, 3.28 s; pinned physical/source/archive/ledger authentication.
timeout 60 python3 -B /tmp/cabol-r14-independent-review-20260917/structural.py
  exit 0, 1.45 s; four original compiler-libs witnesses, exact 47 direct assertions.
timeout 30 python3 -B /tmp/cabol-r14-independent-review-20260917/loader_probe.py
  exit 0, 0.46 s; actual metadata and tiny integrated CALL/Dune row checks.
timeout 60 python3 -B /tmp/cabol-r14-independent-review-20260917/detail.py
  exit 0, 0.40 s; nine further host witnesses and nine tiny OCaml controls.
timeout 30 python3 -B /tmp/cabol-r14-independent-review-20260917/shell_copy.py
  exit 0, 0.22 s; eight COPY controls and eight shell controls with harmless stubs.
timeout 20 python3 -B /tmp/cabol-r14-independent-review-20260917/schema_probe.py
  exit 0; tiny candidate/integrated schema boundary controls.
timeout 40 python3 -B /tmp/cabol-r14-independent-review-20260917/scope_runtime.py
  exit 0; three tiny compiled OCaml scope witnesses.
timeout 20 python3 -B -m unittest
  test_census.CensusControls.test_complete_literal_assertion_edges_are_source_derived
  test_census.CensusControls.test_known_source_derived_occurrences_are_distinct
  test_census.CensusControls.test_r14_ocaml_tokens_keep_utf8_byte_offsets
  test_census.CensusControls.test_r14_parser_scope_uses_local_parameter_and_finds_direct_sources
  test_census.CensusControls.test_r14_shell_scanner_splits_compound_commands_and_preserves_backslashes
  test_census.CensusControls.test_r14_copy_scanner_requires_real_statement_and_keeps_qualified_name
  candidate cwd; exit 1, six methods in 0.172 s, first two fail, other four pass.
timeout 180 python3 -B /tmp/cabol-r14-independent-review-20260917/type_control.py occurrence-host-rebind authority-source-forgery authority-physical-row-swap
  outer exit 0; positive 0, negatives 1/1/1; verifier 31.23/26.30/13.67/16.29 s.
timeout 180 python3 -B /tmp/cabol-r14-independent-review-20260917/type_control.py residual-obligations-erased duplicate-dependency numeric-span-alias
  outer exit 0; positive 0, negatives 1/1/1; verifier 7.77/7.81/7.95/7.87 s.
timeout 150 python3 -B /tmp/cabol-r14-independent-review-20260917/type_control.py physical-and-producer-span-alias authority-host-span-alias authority-host-short-integer-span
  outer exit 0; positive 0, mutations 1/1/0; verifier 15.17/10.60/16.19/15.38 s.
timeout 60 python3 -B /tmp/cabol-r14-independent-review-20260917/final_audit.py
  exit 0, 2.41 s; immutable files, ledger preservation, integer fields and row lineage.
```

Mutation subprocesses have 50-second limits and run sequentially from scratch copies with a nonexistent `REPO`. Every mutation starts from original objects and refreshes applicable report, registry and catalog hashes, while the checker and frozen bundle remain fixed. No full `test_census`, full mutation campaign, heavyweight Dune, corpus or integration gate ran. The independent compiler-libs witness has a 20-second build bound; the three standalone scope programs each have a 10-second compile bound. Evidence retains scripts, original witness output, selected source bytes, mutation output/results, schema probes, source excerpts, candidate hashes and an evidence hash manifest. Unrelated non-UTF-8 literal values are replaced only when decoding witness JSON summaries; original byte-location output is retained.

The smallest next correction is a bounded structural-consumer package that actually consumes the accepted compiler-libs/scope certificates and independently reconstructs declarations, argument expressions and source flow in verification. Remove name/global-count fallbacks and classify prose, diagnostics and non-CABOL parsers explicitly. Preserve generated-source and assertion edges. Then repair COPY grammar/producer/search contexts, shell command/descriptor syntax, and assertion-derived dispositions with the paired cases above. Carry the exact host-span/schema repair through a reviewed controller dependency, retaining actual ledger IDs and explicit residual packages. Freeze a new immutable candidate before review.

The candidate and protected ledger remain unchanged. Only this review report is committed. Nothing is pushed.
