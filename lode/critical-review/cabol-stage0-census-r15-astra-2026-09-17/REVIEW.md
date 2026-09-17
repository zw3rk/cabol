**REJECT — CABOL Stage 0 census R15.** The physical inventory and ledger projection authenticate. The 47 direct literal assertions and nine selected builder spans are exact. The census still omits real programs, misbinds lexical scope and helper arguments, invents shell command arguments, and misclassifies negative COPY consumers. The private host-span repairs have not reached the integrated schema. Do not accept the census, discharge its source/COPY obligations, or close Stage 0.

Reviewed immutable commit `1c642b07ba0e35df1dfd3b529f8f52bc2ae498c1`, tree `a34ace2f55270bd2c8563f50eae4894dcaa1af6e`, in `/tmp/cabol-stage0-census-r9-work`. The range is R14 `b9601791da04a415bbb2a3d5a4b4fc9e5fa7e358..1c642b07ba0e35df1dfd3b529f8f52bc2ae498c1`, including red commit `c767067`. Seven paths changed. All 50 tracked files match the immutable candidate. Controller HEAD was `69733bdd57e07e4d57601c7be82b7c0dfe94e333`. This review follows the applicable agent instructions, locked five-language goal, Stage 0 and baseline-census work orders, and the [R14 rejection](../cabol-stage0-census-r14-astra-2026-09-17/REVIEW.md). There are no applicable `CONTEXT.md` files in the reviewed paths.

1. **P1 — Token heuristics still misresolve scope and arguments; R15 removes real source records to restore totals.**

   `_ocaml_parser_facts()` still identifies top-level declarations by unindented `let`, resolves literals with token positions, and follows helper calls by scanning names. It does not consume the accepted compiler-libs/scope certificates. Its helper source-binding selection still admits every global and preceding local without verifying the caller's lexical environment. Its ordinary binding selection ignores a newer nonliteral binding when an older literal exists. Verification authenticates the frozen producer facts; it does not independently reconstruct these declarations and applications.

   Original pinned-source witnesses remain wrong:

   - In `test/test_validation.ml`, parser application `[6573,6621)` consumes parameter `code` at `[6617,6621)`, but the census claims argument `[7198,7554)`, a caller's entire literal. The separate `parse_prog` application `[13085,13134)` consumes `[13130,13134)`, but the census claims argument and source `[12403,12966)`, a local literal in the preceding test. Both source-to-consumer provenance and the actual argument expression need separate edges.
   - The real validation sources `nested_spending` `[13657,14103)` and `flat_three_01s` `[14126,14523)` have no occurrence. Their uses through `pieces_of`, `parse_prog`, and `validation_error_codes` do not consume the preceding test's local `code`.
   - In `test/cps/test_ast_origins.ml`, parser application `[3377,3444)` still claims literal `[1933,2144)` as its argument; compiler-libs gives argument `[3438,3444)`.
   - The full H2 source in `test/reg_H2_set88_writes_bytestring.ml` at `[1350,1688)`, followed by `transform set88_source`, has no occurrence in R15. R14 had enrolled the literal. Two real backend source templates, `lookup_program` `[91010,91726)` and `validate_program` `[91948,92371)`, are also absent. The pinned backend source explicitly feeds `lookup_program fn expected` to `compile_cabol`; these are CABOL builders, not host-language JSON or diagnostics.
   - `test/test_features.ml` loses full literals at `[10697,11766)`, `[11846,12700)`, and `[17340,17782)`. Its helper parser at `[1083,1121)` instead has a literal from `[10110,10628)` as its argument, outside the application.

   Tiny compiler-libs-valid controls confirm the mechanism. A nested `let source` leaks into the following outer-scope call: both calls select `inner`, although the compiled identity-parser witness returns `outer` for the latter. A helper call before a later global `source` redefinition selects the later literal `after`. A local `source = read_file "input.cabol"` is ignored in favor of a previous global literal. Tagged raw strings still yield no record. `Other.parse` is now excluded, but `Other.Parse.parse_string` still passes the callee-name filter without declaration identity.

   The parenthesized-expression repair remains incorrect. For the tiny `Parse.parse_string (String.trim source)` control, compiler-libs gives application `[74,113)` and argument `[93,113)`; R15 gives `[74,112)` and `[94,112)`. The new test explicitly expects the truncated application and unparenthesized argument. A direct literal assertion wrapped in parentheses is now omitted by `_literal_assertion_facts()`.

   The nine selected `embedded-source` spans are real: one formatter literal `[32764,33465)` and eight builder applications. The change from the previous expected binding span `[32721,33470)` to the actual literal span is supported by compiler-libs. It does not establish completeness. `_embedded_builder_facts()` now requires both path `test/test_negative.ml` and builder name `neg_lit_contract`. Identical source bytes under another path produce zero records; renaming only the builder also changes nine records to zero. This explains why returning from 250 to nine records does not repair the general inventory. Preserve all real generated sources and their assertion/consumer edges; classify unrelated templates from their actual use.

   Verified improvements: the CLI help string consumed by `Arg.parse` is no longer an embedded CABOL program. The simple direct-call source-order control and unused-parameter shadow control now behave correctly. The earlier UTF-8 literal/application repairs remain intact. All 115 direct CALL consumers in `test/test_call_cps.ml`, three in `test/test_call_statement.ml`, and the 47 original direct assertions retain exact application and argument/literal spans. Eight selected candidate tests pass in 0.682 seconds; several assert the wrong behavior described above, so this is not semantic acceptance.

2. **P1 — COPY source, consumer, search-context and disposition closure remain incomplete.**

   R15 correctly restores both `COPY test_suppress SUPPRESSING ==DEBUG==.` occurrences at `[379,420)`, including the golden source. The qualified `COPY common/types.` record retains its exact `[352,370)` span and selected physical copybook. Tiny qualified, SUPPRESSING and REPLACING controls each produce a record. The fixed-format comment control is now excluded.

   `_copy_facts()` still refuses every `.cpy` host and treats embedded raw and ordinary strings as opaque. The tiny embedded and nested-copybook controls yield zero COPY-use records. Single-quoted `DISPLAY 'COPY common/types.'.` still invents a COPY use. `_copy_source_facts()` requires `IDENTIFICATION DIVISION` in the literal, so legitimate preprocessor inputs such as `"COPY a.\n"` disappear. In `test/reg_C1_copy_expansion_fail.ml`, only the full missing-source literal `[1960,2010)` remains enrolled; the two generated circular copybooks, circular input, and successful `COPY types` input are omitted. No embedded COPY-use edge connects even that surviving full literal to its statement.

   The library preprocessor application `[2069,2186)` remains absent. The three CLI applications are exact, but still lack generated-file, source-value, explicit `-I`, and assertion edges. Missing-copybook `[2884,2913)` and circular `[3813,3853)` consumers remain `supported-positive` despite explicit `status <> 0` assertions; the actual positive `[4563,4608)` stays positive. Five unrelated `run_cli` applications in `test/test_ox_d03_type_errors.ml` are labeled `copy-consumer` solely from the helper name, including `compile`, `cps`, `run`, `blueprint`, and `batch` commands.

   The `TARGET018` validation repair is verified: source `[7740,8043)` is now negative and retains its required error despite also excluding `DATA004`. This does not repair COPY dispositions. COPY resolution still appends arbitrary matching suffixes from the selected file set after guessed directories, without proving the real invocation's search paths or generated files.

3. **P1 — Shell syntax still becomes invented compiler argv and commands.**

   The quoted redirection and UTF-8 repairs work in the tiny Bash-recorder controls: `2>"log path"` retains a compiler call and target `log path`; with two `é` characters, the `>&1` operator/target span is now the correct byte range `[41,44)`. The closing subshell parenthesis no longer contaminates the descriptor target. Existing single/double-quoted backslash preservation also remains correct.

   However, pipelines and background operators still combine two commands into one argv containing `|` or `&` and the second compiler command. Bash invokes the harmless recorder twice. A subshell records executable `(cabol` and a trailing `)` argv token; Bash passes neither. Text inside a quoted heredoc invents a compiler call while the recorder sees none. `git compile ...` remains a CABOL compile record without executable resolution. These are command-identity errors before runtime expansion. The new shell regression test explicitly preserves the unsplit pipeline and `(cabol` executable instead of rejecting them.

   All 680 runtime-vector argv arrays are unchanged from R14. No real runtime vectors ran in this review. Artifact and source-map records are still mechanically paired with each selected compiler slice; their equal totals do not prove route or artifact closure.

4. **P2 — Exact physical-host span enforcement remains a private schema repair.**

   R15 adds `span` to the census/authority host comparison and adds the exact `[0,len(raw))` check to its private schema. The candidate schema differs from the integrated `scripts/test/family/locked_surface_occurrence_schema.py` by nine lines: the R14 typed-host-span check and the R15 exact-boundary check.

   A tiny authority selected from the real CALL row passes both schemas unchanged. Its integral-float host end is rejected by the candidate schema and accepted by the integrated schema. Decreasing its host end by one integer byte is likewise rejected by the candidate and accepted by the integrated schema. These are in-memory schema controls, not a public-verifier mutation replay or integration gate. All 32,604 original census/authority byte-offset fields are integers. Carry both repairs through a reviewed controller dependency before integration.

   The six prior coherent mutation closures—occurrence-host rebinding, authority-source forgery, authority-physical-row swap, residual-package erasure, duplicate dependency, and float occurrence span—were **not rerun** in this review. Their R14 evidence remains historical, not fresh R15 qualification. The controller explicitly directed the reviewer not to replay mutations because the bounded rejection evidence was sufficient and the serialized lease must remain free. No claim here requalifies the complete public verifier.

The independently authenticated inventory is:

| Registry/class | Count | Established scope |
| --- | ---: | --- |
| Pinned tracked paths / excluded archive `.cabol` paths | 4,896 / 102 | Exact Git tree and archive fence |
| Physical hosts | 1,455 | 740 accepted owned + 714 shared + `test/dune`; exact bytes, lengths, hashes, Git blobs and modes |
| Source/copybook files | 526 | 512 `.cabol`, 14 `.cpy` |
| Census rows / actual and projected ledger rows | 1,454 / 2,282 | Every projection ID/path/language agrees with the actual ledger |
| Occurrences / open dependencies | 2,010 / 2,010 | Unique and internally bound; semantic defects above |
| Embedded programs / selected builder records / literal assertions | 179 / 9 / 47 | Counts; selected exact spans do not prove exhaustive discovery |
| COPY uses / COPY sources / CLI consumers | 4 / 11 / 8 | Omissions and incorrect classifications remain |
| Source-file consumers / Dune registrations | 9 / 61 | Structural ownership and flow remain open |
| Compile / artifact / source-map records | 334 / 334 / 334 | Selected slices, not qualified routes or artifacts |
| Runtime vectors | 680 | Retained argv; replay open |

The correct 1,454-row/2,282-row ledger projection dates from R13. It retains all 1,455 physical hosts and maps `test/dune` to the existing `shared:test/test_negative.ml` row. R15 still assigns all 42 root-Dune name-line records to that row. Regex name lines do not prove stanza, module, library, generated-source or installed-client ownership.

Only 70 physical hosts have any occurrence. Of 526 source/copybook rows, 522 have none; their residual still says `physical-host-authentication` despite verified physical identity. All 2,010 authority occurrences declare `non_invocation: true` and empty argument arrays. Producer, product, artifact, evidence and proof registries remain empty. Parser/COPY acceptance, semantic classification, UPLC artifact closure and runtime-vector packages remain explicitly open. Retain those open packages and add exact missing source/consumer obligations. They cannot substitute for the required complete embedded inventory.

Exact candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `census.py` | `2a183bdd9235d68a162e7364b7c9b8ec3bf4d5a89f49d870ad6d67d4c8330f73` |
| `test_census.py` | `e98a17392ff5e5480892863209b40a36baacda3c730b5255a2dddb61a45d8782` |
| `census.json` | `57429f3987628c015325f648d24219b6b6419f4633e94d044ec1e797de2a7183` |
| `authority.json` | `e9398518ef528bf5fc7dcdcdf09474783fe9930f072ade8cb0c5726a300edff9` |
| `frozen-source-bundle.json` | `39b0f6b22873d1333c45a90c91233c1963397ef01b097cbea218ba71cc6277f7` |
| `occurrence-authorities.json` | `4d23ba09932a3d7647dd1064027dd0ddc410938e921f9da423f9eea279f42f04` |
| `locked_surface_occurrence_schema.py` | `74e83e11de245e25279ad0d2cd38f8ac20466403d03f5c69baabbd3b481aeb72` |
| `Makefile` | `72015f36aa461b33e0bc1879aad643261a3d38f278839584958cde025b45dcae` |

Exact focused commands, with evidence root `/tmp/cabol-r15-independent-review-20260917`:

```text
timeout 60 python3 -B /tmp/cabol-r15-independent-review-20260917/facts.py
  exit 0, 7.16 s; physical/source/archive/ledger authentication, candidate hashes.
timeout 60 python3 -B /tmp/cabol-r15-independent-review-20260917/structural.py
  exit 0, 1.94 s; four pinned compiler-libs hosts, 47 exact direct assertions.
timeout 60 python3 -B /tmp/cabol-r15-independent-review-20260917/detail.py
  exit 0, 1.71 s; nine further host witnesses and nine tiny OCaml controls.
timeout 30 python3 -B /tmp/cabol-r15-independent-review-20260917/shell_copy.py
  exit 0, 0.48 s; eight COPY and eight shell controls with harmless recorders.
timeout 20 python3 -B /tmp/cabol-r15-independent-review-20260917/schema_probe.py
  exit 0; tiny candidate/integrated schema positive, float and short-span controls.
timeout 40 python3 -B /tmp/cabol-r15-independent-review-20260917/scope_runtime.py
  exit 0; tiny compiled identity-parser results inner/before/outer.
timeout 30 python3 -B /tmp/cabol-r15-independent-review-20260917/additional.py
  exit 0; nine exact selected builder spans, rename controls, helper/shadow controls,
  residual/Dune counts and unchanged runtime argv.
timeout 20 python3 -B -m unittest
  test_census.CensusControls.test_complete_literal_assertion_edges_are_source_derived
  test_census.CensusControls.test_known_source_derived_occurrences_are_distinct
  test_census.CensusControls.test_r15_scope_is_source_ordered_and_does_not_leak_locals
  test_census.CensusControls.test_r15_parser_consumers_use_structural_callee_and_argument_expression
  test_census.CensusControls.test_r15_assertion_edges_exclude_builder_applications
  test_census.CensusControls.test_r15_copy_grammar_keeps_suppressing_and_embedded_sources
  test_census.CensusControls.test_r15_shell_routes_keep_command_boundaries_and_descriptor_targets
  test_census.CensusControls.test_r15_validation_disposition_requires_all_asserted_errors
  candidate cwd; exit 0, eight methods, 0.682 s.
timeout 60 python3 -B /tmp/cabol-r15-independent-review-20260917/final_audit.py
  exit 0, 1.32 s; immutable candidate, ledger preservation, integer fields, row lineage.
```

The compiler-libs witness build has a 20-second limit; individual witness and identity-parser compilations have smaller bounds. No full suite, heavyweight Dune, mutation replay, corpus or integration gate ran. The worker's reported full `CensusControls` run of 165.6 seconds had no requested serialized lease. No heavy overlap is known, but scheduling compliance is not established; do not represent that run as controller-scheduled qualification.

Evidence retains scripts, raw compiler-libs output, selected source bytes, schema and shell results, counts and candidate hashes. The protected ledger remains 11,628,007 bytes with SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; size, hash, mtime and inode are unchanged. The frozen bundle retains its projection and digest, not raw ledger bytes. Candidate files remain unchanged. Only this report is committed; nothing is pushed.

The smallest next correction is the structural consumer package already requested in R14: consume the accepted compiler-libs/scope certificates, reconstruct real argument expressions and lexical identities, and preserve all literal, generated-source and helper-call obligations. Replace the path/name-special-cased builder inventory with actual producer/consumer evidence. Repair COPY input/search/assertion edges and shell command syntax against the paired witnesses above. Integrate the typed and exact host-span checks as a separate reviewed controller dependency. Freeze a new immutable candidate before further review; keep Stage 0 open.
