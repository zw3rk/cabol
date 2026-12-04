**REJECT — CABOL Stage 0 census R13.** The physical census, ledger projection, and several R12 repairs authenticate. The logical census still invents consumers, omits real programs, binds a parser parameter to an out-of-scope literal, and freezes incorrect byte spans, shell arguments, COPY facts, and dispositions. A coherent authority-host span mutation still passes. Do not accept this census, discharge source/COPY obligations, or close Stage 0.

Reviewed immutable commit `7a59fcb089354f2c9ae745bc33c128d9190b347e`, tree `2f3732b2e0df7778cd6bf4f9995dfb34ccff1329`, in `/tmp/cabol-stage0-census-r9-work`. The range is `3a4f853c338242f898b575ad2e0e9a423ae09401..7a59fcb089354f2c9ae745bc33c128d9190b347e`, including red commit `596786e`; seven paths changed. All 50 tracked candidate files match the immutable commit. This review follows the applicable agent instructions, locked five-language goal, Stage 0 work orders and baseline-census requirements, and the [R12 rejection](../cabol-stage0-census-r12-astra-2026-09-17/REVIEW.md). Controller starting HEAD was `559fc53b5d8101c7e685120a2f41a490acd9ff3b` on `integration/four-language-completion-20260908`.

1. **P1 — The discovery is still textual, and real source identities contradict the frozen graph.**

   `_ocaml_tokens()` explicitly does not parse OCaml. `_ocaml_parser_facts()` selects `let name = {|...|}` and `Parse.parse_string` token sequences, takes the last identifier before a small delimiter set as the argument, and binds it to the most recent preceding literal with the same spelling. It has no lexical scope or helper flow. It also indexes decoded Unicode text, then uses those character positions to slice bytes. The accepted compiler-libs/scope evidence still does not drive this discovery. `_literal_assertion_facts()` still hardcodes `test/test_negative.ml` and exactly 47 literals; the builder and COPY CLI selectors remain filename-specific. The independently scanned `shared` result in `denominator()` still does not select hosts.

   Independent compiler-libs witnesses establish these original span defects:

   | Host | Frozen literal | Real literal | Frozen parser application | Real application |
   | --- | --- | --- | --- | --- |
   | `src/parser/test_parse.ml` | `[1068,1273)` | `[1072,1277)` | `[1288,1332)` | `[1292,1336)` |
   | `test/backend/test_backend.ml` | `[15585,16346)` | `[15595,16356)` | `[16457,16509)` | `[16454,16519)` |
   | `test/test_negative.ml` | `[26112,26653)` | `[26122,26663)` | `[26665,26711)` | `[26675,26721)` |

   These three frozen literal spans do not even delimit a raw string. Across all 160 embedded records, four argument spans contain bytes other than their claimed binding. The fourth is the later `test/lsp/test_hover_corrected.ml` consumer: candidate `[4218,4272)`, actual `[4223,4290)`, with actual argument `[4278,4290)`. The earlier consumer in that file and all 13 sampled consumers in `test/test_features.ml` omit `Cabol_parser.` from their application starts. A content hash of an incorrect slice cannot authenticate the claimed expression.

   A concrete scope error remains even where the bytes align. In `test/test_validation.ml`, the candidate binds the literal `[5727,6055)` from `test_redefines_self` to both its real parser application `[6067,6118)` and the separate helper application `[6573,6621)`. The latter consumes the helper parameter `code` at `[6617,6621)`, not the previous function's local literal. Meanwhile the helper's real callers are missing: literals `[7198,7554)` and `[7740,8043)` reach `validation_error_codes` at `[7573,7600)` and `[8062,8089)` and assert `TARGET007`/`TARGET008` and `TARGET018`, respectively. Twelve full CABOL literals in this validation host have no matching literal occurrence. A tiny paired control reproduces the scope error: changing `let f () = ... source` to `let f source = ... source` still reports the global raw literal as the parser input. Direct raw-string parser arguments and ordinary-string bindings produce zero records in corresponding compiler-parseable controls.

   Further real omissions are independently authenticated in already enrolled hosts:

   - `test/cps/test_ast_origins.ml`: ordinary-string program `[1933,2144)` feeds parser applications `[3377,3444)` and `[4081,4148)`; the host has zero occurrences.
   - `test/reg_H2_set88_writes_bytestring.ml`: raw program `[1350,1688)` feeds `transform set88_source` at `[1736,1758)`, then the `parse` helper and parser application `[392,455)`; the host has zero occurrences.
   - `test/lsp/test_custom_linkage.ml`: the authenticated file-reading route feeds the parser and LSP consumers, but has zero occurrences.

   Only 62 of 1,455 hosts have any occurrence. **521 of 526 source/copybook rows have none**, retaining `physical-host-authentication` as their residual even though physical identity is already proved. All 2,005 authority occurrences still declare `non_invocation: true`, `classification: not-applicable`, and empty arguments. Producer, product, artifact, evidence and proof registries remain empty. The eight builder calls still lack assembled-source and argument/assertion edges. These are unclosed census obligations, not only deferred runtime work.

2. **P1 — The expanded shell and COPY scans invent facts and still omit or misrepresent real consumers.**

   The 335 compiler records are not 335 authenticated compiler routes. `_shell_compile_facts()` now selects almost any line containing a word `compile`, without parsing shell syntax or resolving the executable. Two exact false positives are:

   | Host and byte start | Frozen claim | Actual source |
   | --- | --- | --- |
   | `scripts/test/family/test_common_findlib_link.sh:3975` | Source `cps_builder`, compile/artifact/map records | Continued `for public_module in` list containing module `compile` |
   | `scripts/test_blaster_ctf_strict_driver.sh:888` | Source `];`, compile/artifact/map records | `if [ "${1:-}" != "compile" ]; then` condition inside a generated mock script |

   Real routes are also malformed. `scripts/update_all_sourcemaps.sh` at `[2012,2247)` contains two compiler calls joined with `&&`; R13 emits one compile record, retains `if`, `&&`, the second executable, and `then` in its argv, and binds only `$single_uplc`. An isolated Bash control, with only the executable words replaced by a harmless recorder, receives **two calls**, with five and six arguments; the second writes `$pretty_uplc` and passes `--pretty`. The candidate redirection target becomes `/dev/null;`. Likewise the real route in `scripts/bench_opt_levels.sh` at byte 2729 includes `if`, `!`, and `then` in its claimed argv and has target `1;` for `2>&1;`. The Bash recorder receives the real ten arguments after `dune` and duplicates descriptor 2 to 1. The three R12 omitted scripts now have records, but their control syntax is not a compiler argument list.

   Paired tiny Bash controls further establish that the lexer changes `'a\b'` into `ab` and `"a\q"` into `aq`; Bash preserves the backslash in both cases. The ordinary `2>&1` case is repaired. This is not an objection to retaining unresolved variable expressions: command boundaries, quote rules and descriptor targets are already wrong before expansion.

   The 39 COPY records likewise mix actual statements with prose, diagnostics, Python and CABOL variable names. Examples include `copy a test set` and a function body at `[388,524)` in `scripts/prepare_sourcemap_tests.sh`; `import copy` followed by hundreds of Python bytes in `scripts/test_extract_blaster_bank09_certificate.sh`; `COPY WITH SUPPRESSING TO REMOVE DEBUG FIELDS.` from a comment; and the suffix `COPY PIC ...` of data names in `test/test_call_cps.ml`. Literal-region filtering checks only a match start, so diagnostic-string matches extend out of a string and into OCaml code.

   The real `COPY common/types.` in `test/contracts/blockchain_types_test.cabol` at `[352,370)` is recorded as copy name `common`, unresolved, despite the authenticated `copybooks/common/types.cpy`. The ordinary escaped string containing `COPY nosuchcopybook.` has a `copy-source` record but no corresponding COPY-use record. Three circular test strings now have COPY-use slices but no generated-file, consumer or search-context graph. The claimed `source-directory-then-copybooks-root` resolution also appends every matching suffix anywhere in the selected file set; it does not derive actual `-I` arguments, temporary files or preprocessing lookup behavior.

   R13 does correctly capture the exact three `run_cli` applications at `[2884,2913)`, `[3813,3853)` and `[4563,4608)`, and the qualified library preprocessor application `[2069,2186)`. Compiler-libs confirms those spans. However, the missing-source and circular consumers remain `supported-positive`, as do the circular inputs, although their assertions explicitly require failure. The four R12 validation literals now correctly carry negative dispositions and the expected `ID001`, `DATA001`, `STMT001` and `DATA006` codes. That repair does not establish assertion-derived dispositions for the rest of the census. Physical rows still derive their dispositions and corpus roles from file categories.

3. **P1 — Ledger cardinality is repaired; structural integration and independent verification remain incomplete.**

   The actual protected ledger has **2,282 rows**, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Every row ID/path/language in the frozen ledger projection agrees with it. There is no invented `shared:test/dune` row. The schema copy is byte-identical to the integrated schema. A three-host probe of the actual integrated `build_document()` still produces two rows; tiny CALL and Dune authorities now both pass validation against those actual IDs. Metadata loading with validation disabled has no errors. This is evidence of the repaired boundary, not a full integration gate.

   The repair unconditionally attaches the root Dune support host and all 42 of its name-line occurrences to `shared:test/test_negative.ml`. That is an existing row, but it is not a reconstructed module/stanza/library/generated-source/installed-client closure. Name lines for unrelated tests do not acquire that closure by sharing the negative-test row. The frozen bundle still contains a ledger projection plus digest, not the raw ledger bytes claimed by `integrated_ledger()`'s comment.

   More generally, verification authenticates the frozen bundle's hash and compares submitted claims with that same bundle. It does not independently reconstruct applications, lexical bindings, shell commands, COPY edges or dispositions from authenticated source. The original false claims above therefore pass the public verifier unchanged. All four residual packages remain explicitly open: parser acceptance/COPY expansion, semantic classification, UPLC artifact closure, and runtime vectors. All 2,005 occurrence dependencies remain open provenance obligations. Retain these packages and add precise obligations for missing programs and physical rows; they do not authorize an incomplete embedded inventory.

4. **P2 — The prior mutation repairs hold, but integer-only spans still fail at the authority boundary.**

   Fresh coherent data-only mutations for occurrence-host rebinding, authority-source forgery, authority-physical-row swapping, residual-package erasure, duplicate census dependency and float occurrence span all return exit **1**, `status: invalid`. The R12 physical-host/structural-producer float-span bypass also now returns exit **1**. Each group starts with an unchanged positive that returns exit 0. These repairs are verified.

   A new focused mutation changes only `authority.hosts[0].span` from integer offsets to equivalent integral floats, refreshes the semantic-registry and catalog hashes, and leaves the census, checker and frozen bundle unchanged. It returns exit **0**, `status: valid`. The schema's span checker is applied to occurrences and arguments, not physical hosts; the census-to-authority host comparison omits `span`, and `_integer_span_errors()` only visits the census. Thus the boundary still accepts malformed authority spans. All original candidate offsets are integers; this control establishes incomplete rejection, not an original numeric-type defect.

The authenticated original counts are:

| Registry/class | Count | Established scope |
| --- | ---: | --- |
| Pinned tracked paths | 4,896 | Exact pinned Git tree |
| Physical hosts | 1,455 | Accepted R8 740 owned + 714 shared + `test/dune`; exact bytes, lengths, SHA-256, blob IDs and modes |
| Archived `lode/**/*.cabol` paths | 102 | Exact excluded set |
| Source/copybook files | 526 | 512 `.cabol`, 14 `.cpy`; physical count |
| Occurrences / dependencies | 2,005 / 2,005 | Unique IDs, authentic selected byte slices and internal bindings; semantic defects above |
| Census rows / actual and frozen ledger rows | 1,454 / 2,282 | Shared root-Dune row mapping; no invented ledger row |
| Embedded programs / builder records / literal assertions | 160 / 9 / 47 | 47 exact assertion edges; embedded-span and scope defects above |
| COPY uses / ordinary source / CLI consumers | 39 / 1 / 3 | Three CLI application spans independently exact; COPY-use census defective |
| Dune registrations | 61 | Authentic selected name-line slices; closure remains open |
| Compile / artifact / source-map records | 335 / 335 / 335 | Authentic selected slices; not a true route count |
| Runtime vectors | 680 | Complete selected source-call spans and four lexical arguments; runtime replay open |

The 115 embedded CALL consumers in `test/test_call_cps.ml` and three in `test/test_call_statement.ml` now have exact application and argument spans. The formerly missing baseline literal and two uses of the nested-output literal are present. All 81 selected PluC-script compiler argv arrays no longer contain the spurious trailing `2`, and the stderr descriptor is retained. All 680 selected vector spans agree with an independent line/continuation enumeration; an isolated Bash substitution control receives four arguments. The 81 compiler and 680 vector fragments pass isolated `bash -n`. Runtime vectors expecting `false` remain supported programs. None of this review executes parser acceptance, COPY expansion, actual artifact production or real runtime verdicts.

Exact candidate hashes:

| File | SHA-256 |
| --- | --- |
| `census.py` | `81ba7f54a6742b0bf35e3fc8ebdca6cf60cd72c987e7a7b6fcff18255247558c` |
| `test_census.py` | `4c25a9c131fba6035f478421e8c8d01eb8e9bbbbd16cfa775f7fc7e5afe6211f` |
| `census.json` | `7d7bd45d001cdc8f4364d8743da3519d53b3a411b827b2b26dd89f0977926e57` |
| `authority.json` | `32d535f2535f302e0b5873b60efac209a07ddbada7dcbd8b466f212f652b2d3d` |
| `frozen-source-bundle.json` | `4197274238329c0cf829142ceaf15bd5dcc0017079d7e9554f4a5c573fa534fa` |
| `occurrence-authorities.json` | `07d4b17a31ee0088a10f34928390ee4b434a03f708186a1c061ed4717d271eb5` |
| `Makefile` | `72015f36aa461b33e0bc1879aad643261a3d38f278839584958cde025b45dcae` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |

Exact focused commands, with evidence root `/tmp/cabol-r13-independent-review-20260917`:

```text
timeout 60 python3 -B /tmp/cabol-r13-independent-review-20260917/facts.py
  exit 0, 4.99 s; physical/archive/source/ledger/cardinality/file authentication.
timeout 60 python3 -B /tmp/cabol-r13-independent-review-20260917/structural.py
  exit 0, 1.31 s; four independent compiler-libs source witnesses and 47 assertion edges.
timeout 60 python3 -B /tmp/cabol-r13-independent-review-20260917/detail.py
  exit 0, 0.58 s; six further source witnesses and five tiny scope/string/Unicode controls.
timeout 30 python3 -B /tmp/cabol-r13-independent-review-20260917/omitted.py
  exit 0, 0.08 s; two omitted source routes; exact three CLI and library COPY spans.
timeout 20 python3 -B /tmp/cabol-r13-independent-review-20260917/shell.py
  exit 0, 0.20 s; independent selected spans, 761 isolated syntax checks, harmless stubs.
timeout 20 python3 -B /tmp/cabol-r13-independent-review-20260917/shell_extra.py
  exit 0, 0.19 s; compound routes and paired shell quoting controls.
timeout 30 python3 -B /tmp/cabol-r13-independent-review-20260917/loader_probe.py
  exit 0, 0.38 s; real metadata and paired tiny integrated-row checks.
timeout 180 python3 -B /tmp/cabol-r13-independent-review-20260917/r11_controls.py occurrence-host-rebind authority-source-forgery authority-physical-row-swap
  outer exit 0; positive 0, negatives 1/1/1; verifier 12.02/11.74/12.19/12.09 s.
timeout 180 python3 -B /tmp/cabol-r13-independent-review-20260917/r11_controls.py residual-obligations-erased duplicate-dependency numeric-span-alias
  outer exit 0; positive 0, negatives 1/1/1; verifier 12.52/12.13/12.58/13.04 s.
timeout 150 python3 -B /tmp/cabol-r13-independent-review-20260917/type_control.py physical-and-producer-span-alias authority-host-span-alias
  outer exit 0; positive 0, census span mutation 1, authority span mutation 0;
  verifier 12.86/14.68/13.49 s.
timeout 60 python3 -B /tmp/cabol-r13-independent-review-20260917/final_audit.py
  exit 0, 4.40 s; 50 immutable files; 40,156 integer span fields; exact ledger
  projection; unchanged ledger hash/size/mtime/inode; candidate/report diff checks.
```

Mutation subprocesses have 50-second limits and run sequentially from scratch copies with a nonexistent `REPO`. Every mutation starts from the original objects and refreshes applicable report, registry and catalog digests; the checker and frozen bundle stay unchanged. These are focused controls, not a full mutation campaign. The worker's interrupted six-case subset does not prove closure; the fresh results above establish only the named cases. No full `test_census`, heavyweight Dune, corpus or integration gate was run. The witness is a tiny compiler-libs program built with a 20-second bound, not a project build. Its evidence preserves original byte locations; unrelated non-UTF-8 string values in one host are replaced only when decoding witness JSON for the review summary. Initial review-driver assertions exposed the malformed literal slices; a witness reader then needed that decoding correction. Neither event changed candidate code or evidence claims.

Scripts, original compiler-libs JSON witnesses, source excerpts, mutation stdout/stderr/results, all-file hashes and an evidence SHA-256 manifest are retained in the evidence root.

The smallest next correction is a bounded structural-consumer package using the accepted compiler-libs/scope certificates, with direct/ordinary/helper-fed sources and exact byte identities. Add independent source reconstruction in verification, then shell command/descriptor and COPY producer/search-context adapters. Add paired guards for the real scope error, Unicode offsets, false compiler/COPY records, merged commands, negative COPY assertions and authority-host spans. Derive Dune ownership from real stanzas and module contexts, retaining actual ledger IDs. Keep all four residual packages explicit. Freeze a new immutable candidate before review; another increased frozen count does not resolve these findings.

The candidate remains unchanged. The pre-existing modified migration ledger is neither altered nor staged. Only this review report is committed. Nothing is pushed.
