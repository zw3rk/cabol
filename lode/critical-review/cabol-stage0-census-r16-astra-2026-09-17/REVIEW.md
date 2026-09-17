**REJECT — CABOL Stage 0 census R16.** The physical inventory, ledger projection, and reported counts authenticate. R16 restores several missing literals and corrects the two negative COPY CLI dispositions. It also truncates 84 real compile commands at descriptor redirections, fails an existing focused test, invents builder applications, and still omits real source inputs. The integrated schema still lacks the private host-span checks. Do not accept this census or close Stage 0.

Reviewed immutable commit `bc26dd7abaa543c0c0d1b3e8945f3300f173f7a7`, tree `aa819020b33dc6caa7283636ea193b7dc1387db0`, in `/tmp/cabol-stage0-census-r9-work`. The range is R15 `1c642b07ba0e35df1dfd3b529f8f52bc2ae498c1..bc26dd7abaa543c0c0d1b3e8945f3300f173f7a7`, including red commit `66dfc1f`. Six paths changed; all 50 tracked files match the immutable candidate. Controller HEAD was `51771c70e2263dcf73cefe31a71893742b0b136f` on `integration/four-language-completion-20260908`. This review follows the applicable agent instructions, locked five-language goal, Stage 0 and baseline-census work orders, and the [R15 rejection](../cabol-stage0-census-r15-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` exists in the reviewed paths.

1. **P1 — R16 splits descriptor redirections into commands and fails its existing span regression.**

   `_shell_segments()` at `census.py:453` now splits every unquoted `&`, including the operator in `2>&1`. Of the 334 frozen compile records, 84 have a redirection with an empty target. Every one of those 84 host spans ends immediately before the `&` in the source. Their descriptor record says operator `>` and target `""`, instead of `>&` and `1`. Artifact and source-map records inherit the truncated compile spans.

   The real `scripts/test_pluc_integration.sh` invocation that starts at byte 126879 ends at 127071 in R16, before `&1\n`; the existing expected span is `[126879,127074)`. The bounded command selecting `test_all_compile_and_vector_consumers_are_discovered` and `test_r12_shell_records_use_real_argv_and_redirections` exits **1**: the first test fails at `test_census.py:71`, while the second passes. This is a candidate regression, not an untested hypothetical syntax extension.

   A tiny valid Bash command, `cabol compile a.cabol 2>&1 -o real.uplc`, demonstrates the impact on argv and artifact identity. A harmless Bash recorder receives `compile`, `a.cabol`, `-o`, `real.uplc`. R16 records only `cabol`, `compile`, `a.cabol`, and sets the artifact path to null. Compiler argv differs from R15 even though the number of compile records remains 334.

   The simple pipeline, background, and subshell controls now have the correct command count and argv. The ordinary quoted-heredoc control no longer invents a command. Those are verified improvements. Remaining paired controls still fail: a valid tab-stripped quoted heredoc (`<<-'EOF'`) invents a compile call that Bash does not execute; `cabol compile $(printf a.cabol; :) -o real.uplc` loses the real compiler call; and `git compile ...` is still accepted without executable identity. Quoted backslashes and quoted redirection filenames remain correct. The UTF-8 descriptor control regresses from exact `>&1` to the same truncated `>`.

2. **P1 — Scope and application evidence remain token guesses; real helper inputs are now dropped.**

   `_ocaml_parser_facts()` at `census.py:744` still identifies top-level declarations by unindented `let`, approximates local scope by the next top-level declaration, and resolves a parser by textual callee components. It does not consume the accepted compiler-libs/scope certificates. R16 disables both old helper-flow branches with `elif False`; it has not replaced them with structural source-to-parameter edges. Verification compares these producer claims with the frozen bundle rather than independently reconstructing declarations and applications.

   A compiler-libs-valid nested-scope control still associates both parser calls with the inner literal. The compiled identity-parser control returns `outer` for the second call. A real helper call `parse source`, where `parse code = Parse.parse_string code`, now produces **zero public source facts**, both before and after adding a later global redefinition. The earlier future-binding false claim disappears by omission. Tagged raw strings still produce no parser record. Both `Parse.parse_string (source |> String.trim)` and `source |> Parse.parse_string` produce no public source facts. `Other.Parse.parse_string source` is still counted as a CABOL parser without declaration identity.

   In pinned `test/test_features.ml`, full program literals `[10110,10628)`, `[10697,11766)`, `[11846,12700)`, and `[17340,17782)` have no occurrence. R15 already omitted the latter three; removing its false helper edge also removes the first. Correcting provenance must retain these real inputs and their exact consumer obligations.

   The `String.trim` application end is repaired, but its argument start is still wrong. For the tiny wrapped control, compiler-libs gives application `[74,113)` and argument `[93,113)`. R16 gives the same application but argument `[94,113)`, namely `String.trim source)` without the opening parenthesis. Both the changed R15 test and new R16 test explicitly expect this malformed argument. A parenthesized direct assertion is now found, but its consumer ends at the raw-string token, before the closing parenthesis: R16 `[11,54)` versus compiler-libs `[11,55)`. Its actual argument expression is `[25,55)`, not the token `[26,54)`.

   Verified repairs include the nonliteral-shadow parser selection, exact direct-call source ordering, and the removal of the earlier false parser-helper edges in validation and AST-origin hosts. The 22 selected validation program records now have exact compiler-libs application and argument spans, and `nested_spending` and `flat_three_01s` are enrolled. All 115 direct CALL consumers in `test/test_call_cps.ml`, three in `test/test_call_statement.ml`, and the 47 original direct literal assertions retain exact spans. These local improvements do not establish scope or source completeness.

3. **P1 — The expanded builder scan invents declarations and bare references as generated-program applications.**

   `_embedded_builder_facts()` at `census.py:1104` takes the first CABOL-shaped literal anywhere in a top-level declaration body, calls that declaration a builder, then scans subsequent occurrences of its name. It still does not resolve declarations or distinguish a reference from a call. Its source-binding enrollment also depends on names ending in `_source`, `_program`, or `_contract`.

   Pinned-source counterexamples:

   - `test/test_negative.ml` records bare `suite` `[43835,43840)` as a `builder-call`, although this is an argument to `run_test_tt_main`. It also labels the missing-END-CONTRACT literal `[2079,2176)` as a supported-positive source binding owned by the test function, duplicating a negative assertion source with the wrong disposition.
   - H2's literal `[1350,1688)` is restored. Its alleged builder application `[1746,1758)` is only `set88_source`, an argument to `transform`, not an application of a builder. The real consumer edge must identify `transform set88_source` and the parameter flow to the parser.
   - Both backend templates `[91010,91726)` and `[91948,92371)` are restored. The `lookup_program` and `validate_program` application spans are real. Their claimed single argument spans nevertheless combine application arguments and closing parentheses. Two `source_pipeline_fixture` references are also labeled builder calls. Three bare validation source references receive the same false application label.

   Tiny source-derived controls reproduce the general defect: a local `let builder x = x` declaration is itself enrolled as `builder x = x`, and its call with `"not-cabol"` is attributed to an outer CABOL formatter. A later global non-CABOL redefinition is likewise treated as the old formatter. The public nonliteral-shadow control gets a correct parser-file consumer **and** an invented builder-call for the declaration `source = read_file "input.cabol"`.

   Moving the original negative-test bytes or renaming `neg_lit_contract` now preserves its 12 selected records. That specific relocation defect is fixed. General rename stability is not: changing only a plain source binding from `program_source` to `arbitrary` reduces two records to one. The former path/name exception has become a wider token heuristic. The 667 builder/source records cannot be accepted as an exact inventory merely because the nine earlier selected spans are still present.

4. **P1 — COPY graph closure still diverges between the helper and public dispatcher.**

   `_copy_facts()` now accepts `.cpy`, but `source_facts()` at `census.py:1205` invokes it only for `.cabol`, `.ml`, and `.sh`. A tiny `outer.cpy` containing `COPY common/types.` yields one private-helper record and **zero public facts**. The R16 test titled as copybook coverage calls the helper on `embedded.cabol`; it does not exercise this public path.

   In pinned `test/reg_C1_copy_expansion_fail.ml`, the circular generated-copybook literals, circular source, and successful `COPY types` input are now enrolled. Four COPY-use records point to their producer token spans. However, the full missing-source literal `[1960,2010)` still has no COPY-use edge for statement `[1987,2007)`, and the real library preprocessor application `[2069,2186)` remains absent. The scanner searches the escaped host bytes rather than the decoded literal, so a statement following `\\n` fails its word-boundary check. A two-statement escaped COPY fragment records only the first statement and loses its copy-source record.

   The graph still lacks `write`/generated-file edges, invocation-derived `-I` search contexts, and declaration-resolved consumers. Circular generated copybooks are unresolved against guessed physical paths. `COPY types` selects the real common copybook, but its candidate list still appends arbitrary matching suffixes from the selected file set rather than deriving `copy_dir = "copybooks/common"` and the actual CLI arguments. A single-quoted `DISPLAY 'COPY common/types.'.` in a CABOL host still invents a COPY statement; the new negative test uses an `.ml` host and misses this case.

   The three C1 CLI application spans are exact. Missing-copybook and circular consumers are now supported-negative, and the real success remains supported-positive. This requested repair is verified. Their source/use records still default to supported-positive without the negative assertion flow. Five unrelated `run_cli` applications in `test/test_ox_d03_type_errors.ml` remain `copy-consumer` records for `compile`, `cps`, `run`, `blueprint`, and `batch`. Worse, all five assert `asserted_status: zero` and success, although their source routes through `assert_failed_with_type_error`, which explicitly requires exit code **1**. The helper-name and `status <> 0` scans are not disposition evidence.

5. **P2 — Host-span checks remain private; integrated schema controls still fail.**

   The candidate schema is unchanged from R15 and still differs from integrated `scripts/test/family/locked_surface_occurrence_schema.py` by the same nine host-span lines. A tiny authority selected from the real CALL row passes both schemas unchanged. Changing its physical host end to an integral float is rejected privately and accepted by the integrated schema. Decreasing the end by one integer byte gives the same divergence. These are small in-memory schema controls, not full verifier mutation replays.

   R16 expands the test named `test_r15_integrated_authority_rejects_short_host_span`, but it still imports the candidate's local module. The test name does not establish integration. Carry both typed-span and exact-boundary checks through a separately reviewed controller dependency. All 41,008 original census/authority byte-offset fields are integers; that fact does not repair the accepting integrated checker.

The independently authenticated inventory is:

| Registry/class | Count | Established scope |
| --- | ---: | --- |
| Pinned tracked paths / excluded archive `.cabol` paths | 4,896 / 102 | Exact Git tree and archive fence |
| Physical hosts | 1,455 | 740 accepted owned + 714 shared + `test/dune`; exact bytes, lengths, hashes, Git blobs and modes |
| Source/copybook files | 526 | 512 `.cabol`, 14 `.cpy` |
| Census rows / actual and projected ledger rows | 1,454 / 2,282 | Every projected ID/path/language agrees with the actual ledger |
| Occurrences / open dependencies | 2,664 / 2,664 | Unique and internally bound; semantic defects above |
| Embedded programs / builder-source records / literal assertions | 175 / 667 / 47 | Counts; inventory is neither exhaustive nor free of invented records |
| COPY uses / COPY sources / CLI consumers | 9 / 6 / 8 | Partial graph and wrong classifications above |
| Source-file consumers / Dune registrations | 9 / 61 | Scope and ownership closure remain open |
| Compile / artifact / source-map records | 334 / 334 / 334 | 84 truncated compile spans propagate to paired records |
| Runtime vectors | 680 | All argv arrays unchanged from R15; runtime replay open |

Only 85 physical hosts have occurrences. Of 526 source/copybook rows, 522 have none and still carry `physical-host-authentication` as their residual despite authenticated physical identity. All 2,664 authority occurrences declare `non_invocation: true` and empty argument arrays. Producer, product, artifact, evidence and proof registries remain empty. All 42 root-Dune name-line records still map to `shared:test/test_negative.ml`; that ledger identity is valid, but regex names do not prove stanza or module ownership. The 1,454-row/2,282-row projection dates from R13 and remains exact.

All four residual packages remain explicitly open: parser/COPY acceptance, semantic classification, UPLC artifact closure, and runtime vectors. Keep them open. They cannot stand in for the required complete embedded inventory. The six prior coherent mutation closures—occurrence-host rebinding, authority-source forgery, authority-physical-row swap, residual-package erasure, duplicate dependency, and float occurrence span—were **not rerun**, as directed while CardaLog held the heavy lease. Historical R14 evidence does not freshly qualify the R16 public verifier. No complete public-verifier, full suite, heavyweight Dune, mutation, corpus, or integration gate ran in this review.

Exact candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `census.py` | `040f755bf92f4b4788657255af114778efbeabb2e2ae64ec3ada440de598cb9f` |
| `test_census.py` | `389fc8ce68f6d6457817879802d341a92e0a1d72094aa4c484a836d44d99bf14` |
| `census.json` | `28206eac7fa626cde4bb76f6e7f2fad86cf6daade68d9a4a971e0cbc1cda7d06` |
| `authority.json` | `993665a21bd845243ed038eb54f394cbf787a118831927dced9e45f6c00677b4` |
| `frozen-source-bundle.json` | `a873dec5edce223b106834d410a1e92d781fa51945e9940e05b5edffdc8dcf5d` |
| `occurrence-authorities.json` | `12e6a0f76b95d41cbfdff01c0863da7bc93239d0c44ec692d9a0c32ffcbb2b3e` |
| `locked_surface_occurrence_schema.py` | `74e83e11de245e25279ad0d2cd38f8ac20466403d03f5c69baabbd3b481aeb72` |
| `Makefile` | `72015f36aa461b33e0bc1879aad643261a3d38f278839584958cde025b45dcae` |

Evidence root: `/tmp/cabol-r16-independent-review-20260917`. Independent reviewer scripts were carried from R15, updated for the immutable candidate and counts, and rerun against R16; additional controls are new. Raw compiler-libs witnesses, harmless Bash recorder outputs, source excerpts, schema results, controller state, ledger snapshot and hashes are retained there.

Exact focused commands and outcomes:

```text
timeout 60 python3 -B /tmp/cabol-r16-independent-review-20260917/facts.py
  exit 0, 2.47 s; physical/source/archive/ledger authentication and all 50 files.
timeout 30 python3 -B /tmp/cabol-r16-independent-review-20260917/structural.py
  exit 0, 0.77 s; four pinned compiler-libs hosts and 47 exact direct assertions.
timeout 30 python3 -B /tmp/cabol-r16-independent-review-20260917/detail.py
  exit 0, 0.48 s; nine further host witnesses and nine tiny OCaml controls.
timeout 20 python3 -B /tmp/cabol-r16-independent-review-20260917/shell_copy.py
  exit 0, 0.50 s; eight COPY and eight shell controls with harmless recorders.
timeout 20 python3 -B /tmp/cabol-r16-independent-review-20260917/schema_probe.py
  exit 0; tiny private/integrated positive, float and short-span comparisons.
timeout 30 python3 -B /tmp/cabol-r16-independent-review-20260917/scope_runtime.py
  exit 0; compiled identity-parser controls return inner/before/outer.
timeout 40 python3 -B /tmp/cabol-r16-independent-review-20260917/additional.py
  exit 0, 0.81 s; 11 OCaml controls, six selected host witnesses, four COPY
  and three Bash controls, source-name controls, 84 truncated redirections.
  Two earlier reviewer-script attempts exited 1 while rendering non-UTF-8
  OCaml string data and a clipped UTF-8 context. The reader was corrected;
  candidate bytes and AST byte spans were not changed.
timeout 20 python3 -B -m unittest
  test_census.CensusControls.test_complete_literal_assertion_edges_are_source_derived
  test_census.CensusControls.test_known_source_derived_occurrences_are_distinct
  test_census.CensusControls.test_r16_scope_drops_helper_parameters_and_respects_nonliteral_shadowing
  test_census.CensusControls.test_r16_parenthesized_argument_and_direct_parenthesized_assertion_are_exact
  test_census.CensusControls.test_r16_embedded_builder_discovery_is_path_and_name_independent
  test_census.CensusControls.test_r16_h2_and_backend_builder_sources_are_preserved
  test_census.CensusControls.test_r16_copy_graph_includes_embedded_sources_copybooks_and_negative_dispositions
  test_census.CensusControls.test_r16_shell_operators_subshells_and_heredocs_preserve_command_identity
  candidate cwd; exit 0, eight methods, 0.160 s. Passing assertions include
  the incorrect argument text and incomplete coverage described above.
timeout 20 python3 -B -m unittest
  test_census.CensusControls.test_all_compile_and_vector_consumers_are_discovered
  test_census.CensusControls.test_r12_shell_records_use_real_argv_and_redirections
  candidate cwd; exit 1, two methods, 0.190 s; first fails, second passes.
timeout 60 python3 -B /tmp/cabol-r16-independent-review-20260917/final_audit.py
  exit 0, 1.60 s; immutable files, exact ledger projection and integer fields.
```

Compiler-libs witness compilation was limited to 20 seconds; individual witness parses and identity-parser compilations had smaller explicit limits. The protected ledger remains 11,628,007 bytes with SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; size, hash, mtime and inode are unchanged. The frozen bundle contains the ledger projection and digest, not raw ledger bytes. Candidate files remain unchanged. Only this report is committed; nothing is pushed.

The smallest immediate correction is to restore shell descriptor boundaries and pass the existing failing span test without changing its correct expectation. For census acceptance, replace the parser/builder token heuristics with accepted structural declaration, scope and application evidence; preserve exact helper/source obligations; and derive COPY source, generated-file, search-context and assertion edges through the public dispatcher. Integrate the two schema checks separately. Freeze a new candidate before another review. Stage 0 remains open.
