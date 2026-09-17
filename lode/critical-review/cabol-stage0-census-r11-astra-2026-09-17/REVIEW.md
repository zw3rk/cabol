**REJECT — CABOL Stage 0 census R11.** Physical authentication and the R10 mutation repairs hold. The submitted logical census is incomplete, some frozen semantic facts are false, new coherent forgeries pass, and the authority still lacks the integrated ledger row mapping. Do not integrate this as census acceptance, discharge the 526 source/copybook obligations, or close Stage 0.

Reviewed immutable commit `56d1fff1d021bd6ecfe1cda57c2dd96e82662f66`, tree `fe929a3725ba72c8445501ef9534e31abc8ac5bc`, in `/tmp/cabol-stage0-census-r9-work`. The correction range is `8496aaa8097f1b55dfd87aff2d888fdc76a70e7b..56d1fff1d021bd6ecfe1cda57c2dd96e82662f66`, including red commit `d420f50`; seven paths changed. All 50 tracked candidate files match the immutable commit. This review follows the five-language locked-surface goal, its Stage 0 work orders, the [R10 rejection](../cabol-stage0-census-r10-astra-2026-09-17/REVIEW.md), and the [accepted partial semantic R8 review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

1. **P1 — The 982 selected records are not a complete source/consumer census.**

   [source_facts()](/tmp/cabol-stage0-census-r9-work/census.py:365) still selects five particular hosts. It scans three named OCaml assertion helpers in `test/test_negative.ml`, one named builder, two exact COPY spellings, one Dune name, one exact shell compile prefix, and `run_test` calls in one shell script. The helper functions enforce totals of 47, 81 and 680. These are scans of source bytes within a selected tranche, not discovery across the 1,455-host denominator or its support closure. Compiler-libs and the accepted foundation's scope evidence are not used by this discovery path. The `shared` list computed by `denominator()` remains unused when selecting the physical set.

   A fresh, bounded compiler-libs witness authenticates **three omitted literal-to-parser programs** in the already inventoried `test/test_call_statement.ml`:

   | CABOL literal span | Actual `Parse.parse_string` application | Argument selecting local `code` |
   | --- | --- | --- |
   | `[90,458)` | `[470,521)` | `[517,521)` |
   | `[1280,1678)` | `[1690,1744)` | `[1740,1744)` |
   | `[2395,2699)` | `[2711,2770)` | `[2766,2770)` |

   The corresponding local bindings, complete decoded programs, parser applications and spans are retained in `compiler-and-source-facts.json`. Their test bodies inspect the parsed CALL AST and fail on parser errors. This establishes the source/consumer edges, not executed acceptance. The existing `(name test_call_statement)` registration at `[1105,1131)` in `test/dune` is also omitted. A second targeted witness finds the ordinary OCaml string bound as `missing_source` at `[1960,2010)` in `test/reg_C1_copy_expansion_fail.ml`, consumed by `Cabol_preprocessor.Preprocessor.preprocess_file` at `[2069,2186)`. It and the positive/circular COPY fixtures in that file are absent from the logical census. These are demonstrated omissions, not an attempted exhaustive count of everything still missing.

   The richer accepted R8 graph is still lost. The eight builder calls have neither decoded assembled source nor exact call-to-argument-to-assertion identities in the authority. Every `structural_consumers` entry names the candidate's own logical row. Every authority occurrence, including all 81 compiler calls, is `non_invocation: true`, `classification: not-applicable`, with empty `arguments`. Actual producer, product, artifact, evidence, projection and proof registries are empty. The Dune record retains only the name line; it omits the real library/module closure. The map records retain `$MAP_SINK`, without its `mktemp` producer or the command-wrapper graph.

   Each of the 1,455 physical rows has an owner and work-package string, but its residual is only `physical-host-authentication`; **none has an entry in the dependency registry**. Authentication is already proved and does not identify the omitted source/consumer obligations. `row_for_physical()` assigns every non-copybook `supported-positive`, every copybook `legacy-migration-input`, and corpus roles by file category, with `authenticated-pinned-git-tree` as the disposition basis. File presence cannot establish those semantic dispositions or distinguish the required top-level example roles.

2. **P1 — Authenticated spans contain incorrect frozen semantic claims. Verification does not recompute them.**

   Both COPY occurrences declare `source_derived_fields.copybook = "test/copybooks/test_suppress.cpy"`. That path **does not exist** in the pinned Git tree. The tree contains `copybooks/test_suppress.cpy`. The authentic COPY statements do not establish the submitted selection or search context. The remaining expansion obligation does not make a false selected-path claim valid.

   The shell extractor uses `shlex.split()` as a shell parser. **621 of the 680 submitted vector `argv` arrays have a length other than five**. One exact counterexample, with a command and four source arguments, is `[20675,20852)`:

   ```bash
   run_test "valid: output equals computed minimum" "$GOLDEN_DIR/compute_reject_guard_test.uplc" \
     "$(build_spending_ctx "$COMPUTE_GUARD_DATUM_OK" "$COMPUTE_GUARD_TXINFO")" true
   ```

   R11 invents a separate newline argument and removes the inner quotes from the command-substitution expression. Its `context` starts with `"\n "`. A five-second Bash control using only review-defined harmless `run_test` and `build_spending_ctx` stubs receives exactly **four** arguments; the candidate claims five after `run_test`. This control does not run the project helper, a validator, or a compiler. All 680 isolated source invocation bodies also pass `bash -n`, and their complete spans match an independent line-continuation enumeration. Correct byte spans therefore coexist with incorrect argument structure. The 81 compiler `argv` arrays also include the redirections as words instead of representing redirections separately.

   [_load_bundle()](/tmp/cabol-stage0-census-r9-work/census.py:482) authenticates a fixed JSON digest; `validate_document()` compares candidate fields with its frozen `logical_facts` and `row_facts`. It does not independently reconstruct those facts from the authenticated source bytes. The false COPY path and shell arguments pass unchanged. A separate source-read-denial control replaces `source_facts` with a function that would fail if invoked; public verification still succeeds with zero calls. Source-read independence is useful, but it is not semantic recomputation.

3. **P1 — New coherent forgeries pass the public verifier.**

   The R10 weaknesses are partly repaired. Focused coherent mutations of physical source bytes, source-derived fields/physical row host/count metadata, dependency questions, and authority sink/owner/work-package now return **exit 1**. Each probe refreshes applicable census, authority-registry and catalog digests; the immutable checker and frozen bundle are unchanged. The source substitution also refreshes the Git blob ID and affected span evidence. These refusals are substantive improvements.

   Six new data-only mutations nevertheless return **exit 0**, `status: valid`:

   | Mutation | Accepted false or malformed state |
   | --- | --- |
   | Rebind the first builder occurrence's `host_id` and its authority `host_ref` to the authenticated integration-script host | `host_path`, producer evidence and row still identify `test/test_negative.ml`; the authority expression now points into a different file. |
   | Replace `authority.sources[test/test_negative.ml]` with `INVENTED SOURCE: no CABOL programs or assertions exist.` and coherent bytes/length/hash | The source registry contradicts the authenticated physical host. |
   | Swap the first two authority physical hosts' `row_id` values | The enrolled row-ID set stays equal while the actual row-to-host mapping is wrong. |
   | Set census `residual_packages` to `[]` | All four explicit package-level parser, semantic, artifact and runtime obligations disappear from that registry. The separate occurrence dependencies remain open. |
   | Append a duplicate of the first census dependency | A 983-entry dependency list is accepted for the 982 expected obligations. |
   | Change the first census occurrence's byte offsets from integers to integral floats | `[32721.0,33470.0)` is accepted while the authority keeps integer offsets. |

   The fixture has authentic unchanged CLI positives before each regression pair or focused mutation group. Every individual mutation starts from fresh original census/authority objects. Hash refreshes include `authority.source_report_sha256`; accepted cases are not stale-checksum bypasses. The final fixture is restored to original data. Reproduction scripts and exact stdout/stderr are retained in the evidence directory.

   The cause is visible in the checked code: occurrence `host_id` is not bound to the expected host; authority sources are not compared with census sources; authority host row IDs are checked only as a union; residual packages are not authenticated; census dependency IDs are put into a dictionary without a cardinality check; and occurrence facts use Python value equality rather than the new recursive `typed_equal`. The selective field comparisons do not enforce one exact semantic graph.

4. **P1 — Loader metadata is repaired, but the integrated row adapter is still absent.**

   The submitted census contains **2,437 rows: 1,455 physical and 982 logical**. The original authority host/occurrence union equals those row IDs. All original row-to-host/occurrence links and all 982 dependency questions, owners, work packages and subjects agree internally. All dependencies are open `provenance` records. This is internal consistency, not completeness or correct integration.

   `census_commit` and `source_report_sha256` now exist in both authority and catalog and match the pin and canonical census bytes. Provisionally supplying this catalog to the actual integrated `_load_catalog_authority(..., validate=False)` yields **no metadata errors**. No production catalog is edited or enrolled.

   The normal integrated path also validates against row IDs generated by `build_document()`. A bounded three-host probe with the actual integrated generator produces `shared:test/test_negative.ml` and `shared:test/test_call_statement.ml`. It does not produce the candidate's `physical:…` or `logical:…` row IDs. A one-occurrence authority fixture passes the actual schema with its self-declared row, then rejects with the actual integrated row set:

   ```text
   occurrence logical:86f29d08459a2751532ca80ef4733c40 is attached to an unknown row
   ```

   All 982 submitted occurrence rows use the `logical:` namespace; the integrated generator uses language/file rows. R11 contains no adapter binding these occurrences to those authoritative rows. The candidate's own validator instead supplies its logical-row set to `validate_authority()`, avoiding this boundary. This tiny probe does not run or claim the full integration gate.

The independently authenticated physical facts remain sound: the pinned commit `e6827f7ef3aca40b685f08f7de10c36af280540e` has 4,896 tracked paths; the candidate physical set is exactly the accepted R8 740 owned and 714 shared paths plus `test/dune`, totaling **1,455**. Every decoded host matches its length, SHA-256, Git blob identity and mode in that tree. The **102** fenced `lode/**/*.cabol` paths exactly match the pinned tree and are excluded from the live set. The **526** source/copybook files are 512 `.cabol` and 14 `.cpy`; this is not a logical-program count.

Every one of the 982 submitted spans was checked against authenticated bytes. Independent structural checks establish the following limited facts:

| Class | Count | Independently verified scope |
| --- | ---: | --- |
| Literal/assertion | 47 | All direct literal edges in `test_negative.ml`: 19 `assert_parse_fails`, 19 `assert_compile_fails`, nine `assert_parses`; exact compiler-libs literal and application spans. |
| Embedded builder | 9 | One real binding and eight real applications, each consumed by an actual `assert_parses` application. No generated-source or parser execution claim. |
| COPY | 2 | Authentic complete statement spans; submitted selected-path claim is false. |
| Dune registration | 1 | Authentic name line `[2860,2882)` inside the complete stanza `[2854,2974)`. |
| Compile invocation | 81 | Independent enumeration of complete matching commands in the one submitted script. |
| Artifact reference | 81 | One output-path projection per selected compiler call, using the same command span. |
| Source-map route | 81 | One map-option projection per selected compiler call; all retain `$MAP_SINK`. |
| Runtime vector | 680 | Independent complete source-call spans and terminal expected verdicts; Bash syntax passes, argument reconstruction does not. |

The 531-record compiler-libs witness for `test_negative.ml` contains 247 literals, 87 bindings and 197 applications. Two additional targeted hosts establish the omissions above. No corpus-wide parse was run. Runtime rejection remains correctly distinct from source rejection: all runtime-vector records retain `supported-positive`, including vectors expecting `false`. The original four residual packages and all 982 occurrence dependencies remain open in the submitted candidate. Parser acceptance, COPY expansion, artifact reproduction and real runtime verdicts are **unexecuted and unresolved**. They must remain explicit when the census is corrected.

Exact candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `Makefile` | `dd38a7bb048e1375363159bfdd67d28c7c514c8e2245227b01f91a9fb28dc264` |
| `authority.json` | `2e7662ee8a702ad237c1237d042b14938e75effce44502e3666e92ce0a7ac1b9` |
| `census.json` | `41ea575b60dc6baff0b7feca31cb7ede760733c8a17825685716cc7336ea1ae6` |
| `census.py` | `2957602c80c7f56247229dfcbac105e21ce2fd50b57c0a26497a31f59d712419` |
| `frozen-source-bundle.json` | `0b6d7c11029dd384db930e4a033d0f1dd0f5ed7caca9c8f4503d38210bad3843` |
| `occurrence-authorities.json` | `a14bfbd056b5c6d717dd3aac44e200ad86305bc717c0c574f017237055b38cf5` |
| `test_census.py` | `982938d21ff3fcbb6bac5047d5311932cd5afccc9c83eaa3fbb6a8d8fc77d394` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |

The schema copy is byte-identical to the integrated schema. Controller starting HEAD was `059a08a41f26b2d786f6b8a309feae488fd5aa0c` on `integration/four-language-completion-20260908`.

Exact bounded review commands:

```text
timeout 60 python3 -B /tmp/cabol-r11-independent-review-20260917/facts.py
  exit 0; 7.33 s; physical/archive/span audit, three tiny compiler-libs parses,
  isolated Bash syntax and harmless argv control, immutable-file authentication.
timeout 180 python3 -B /tmp/cabol-r11-independent-review-20260917/tiny_controls.py coherent-source semantic-fields-rows-counts
  exit 0; two unchanged CLI positives and two semantic refusals.
timeout 180 python3 -B /tmp/cabol-r11-independent-review-20260917/group_controls.py dependency-question authority-sink-owner-work-package
  exit 0; unchanged CLI positive and two semantic refusals.
timeout 240 python3 -B /tmp/cabol-r11-independent-review-20260917/group_controls.py occurrence-host-rebind authority-source-forgery authority-physical-row-swap
  exit 0; unchanged CLI positive and three accepted forgeries.
timeout 240 python3 -B /tmp/cabol-r11-independent-review-20260917/group_controls.py residual-obligations-erased duplicate-dependency numeric-span-alias
  exit 0; unchanged CLI positive and three accepted forgeries.
timeout 30 python3 -B /tmp/cabol-r11-independent-review-20260917/loader_probe.py
  exit 0; 0.57 s; metadata accepts; paired tiny integrated-row check rejects.
timeout 180 python3 -B /tmp/cabol-r11-independent-review-20260917/run_checks.py
  exit 0; runs the following three bounded checks, then verifies all 50
  candidate file hashes, clean candidate HEAD/status and protected-ledger metadata:
  timeout 60 python3 -B /tmp/cabol-r11-independent-review-20260917/read_denial.py
    exit 0; 10.09 s; explicit forbidden source read rejects; verification passes
    with zero attempted repository reads, subprocesses or source_facts calls.
  timeout 60 make -j1 census-check
    exit 0; 13.49 s; run in the immutable candidate directory.
  timeout 30 git diff --check 8496aaa..56d1fff
    exit 0; 2.36 s; run in the immutable candidate directory.
```

Each successful mutation CLI has a 50-second subprocess limit. The initial 25-second coherent-source negative timed out after its unchanged positive passed; that attempt is retained as **inconclusive**, excluded from refusal counts, and superseded by the bounded successful rerun. Host load at the follow-up snapshot was `56.40, 55.91, 45.86`. No unrelated process was signalled.

No heavyweight Dune, Lean, frontend, full mutation, corpus-wide, or full integration gate ran. No heavy-build lease was requested or consumed. The smallest useful next package is a source-derived extraction and exact binding correction: retain the authenticated physical foundation and R8 assemblies; discover all source/consumer obligations; use real OCaml and shell structure; repair COPY and Dune resolution; constrain every registry, row edge, residual, cardinality and numeric type; and map occurrences to the integrated ledger's real rows. Start with paired tests for the demonstrated omitted programs, false COPY path, shell continuation and six accepted mutations. Re-run only the affected bounded gates before another independent immutable review.

Raw evidence is retained at [/tmp/cabol-r11-independent-review-20260917](/tmp/cabol-r11-independent-review-20260917), including exact spans, compiler records, probes, logs, hashes and the original-data review fixture. Its 93-file `SHA256SUMS` has SHA-256 `5b50cac923f8f8f87a53e70fef41b24859383979e34c98842a7634c1754920bc`. The protected migration ledger retains its pre-existing dirty state: **11,628,007 bytes**, inode **233350408**, mtime_ns **1789392383807807861**, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Only this report is written and committed in the controller repository. No candidate edit, ledger write/stage, integration, push, deployment or Stage 0 advancement occurred.
