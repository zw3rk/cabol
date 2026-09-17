**REJECT — CABOL Stage 0 census R12.** The physical census and the six R11 mutation repairs hold. The logical census still omits real consumers, freezes incorrect argument/consumer spans and semantic dispositions, misparses shell redirections, and includes a Dune row that the integrated generator does not produce. Do not integrate this as census acceptance, discharge the source/copybook obligations, or close Stage 0.

Reviewed immutable commit `3a4f853c338242f898b575ad2e0e9a423ae09401`, tree `4b9c42656c413274bd54e6698108bb15486c29d3`, in `/tmp/cabol-stage0-census-r9-work`. The correction range is `56d1fff1d021bd6ecfe1cda57c2dd96e82662f66..3a4f853c338242f898b575ad2e0e9a423ae09401`, including red commit `219c365`; seven paths changed. All 50 tracked candidate files match the immutable commit. This review follows the applicable agent instructions, the five-language locked-surface goal, its Stage 0 work orders, and the [R11 rejection](../cabol-stage0-census-r11-astra-2026-09-17/REVIEW.md). Controller starting HEAD was `eff8d1aaaa8d8a7b8426257b161ba86da2310aed` on `integration/four-language-completion-20260908`.

1. **P1 — The larger source scan is neither a complete consumer census nor an exact structural graph.**

   `source_facts()` now visits every enrolled physical host, but selection remains a narrow set of textual patterns. `_ocaml_parser_facts()` recognizes only `let <identifier> = {|…|}` followed by the next textual `Parse.parse_string`, bounded by a top-level `let`. It takes a line ending as the consumer end and uses a reverse text search, or the literal end as a fallback, for the argument. It does not reconstruct OCaml applications, lexical bindings, scope, or value flow. The 47 assertions, one particular builder and its calls, one particular COPY test binding, the exact `dev_run dune exec --no-build cabol -- compile` prefix, and `run_test` remain special selectors. The helper still enforces exactly 47 assertion literals. The independently computed `shared` candidates in `denominator()` remain unused when selecting hosts. Accepted compiler-libs/scope evidence does not drive this discovery path.

   **66 of the 152 embedded-program records have an argument span whose bytes differ from the declared binding name.** A fresh compiler-libs witness for `test/test_call_cps.ml` proves 61 such failures among its 112 new records. One concrete record is `logical:42c19a97ec2a72e77957d43bae3f4bfe`:

   | Field | Candidate | Actual compiler-libs application |
   | --- | --- | --- |
   | CABOL literal | `[82083,83483)` | Same literal |
   | Parser consumer | `[83499,83518)`, only `Parse.parse_string` and newline | `[83499,83595)` |
   | Argument selecting `code` | `[83483,83487)`, bytes ` in\n` | `[83591,83595)`, bytes `code` |

   All 112 sampled consumer spans in that file are inexact. The three formerly omitted CALL literals are now present at `[90,458)`, `[1280,1678)`, and `[2395,2699)` in `test/test_call_statement.ml`; their argument bindings are correct, but their consumer spans include ` with` and a newline. For example, `[470,527)` is claimed for the actual application `[470,521)`. Authentic literal bytes therefore do not authenticate the submitted consumer graph.

   The same bounded witness finds two omitted literal-to-parser programs in the already enrolled `test/test_call_cps.ml`:

   | Binding | Literal span | Real parser application(s) | Source argument span(s) |
   | --- | --- | --- | --- |
   | `v3_preamble_baseline_source` | `[2840,3361)` | `[3413,3504)` | `[3477,3504)` |
   | `nested_output_address_asset_sum_contract` | `[237298,238407)` | `[238489,238620)`, `[239763,239894)` | `[238580,238620)`, `[239854,239894)` |

   R12 includes the ordinary `missing_source` literal in `test/reg_C1_copy_expansion_fail.ml`, but claims consumer `[2101,2131)` instead of the complete qualified application `[2069,2186)`. Its real CLI consumer remains absent. The circular COPY literals `[3620,3631)`, `[3675,3686)`, `[3757,3768)` and positive `COPY types.` literal `[4503,4518)` remain absent. Compiler-libs authenticates their `write` applications and the actual `run_cli ["preprocess"; …; "-I"; …]` consumers at `[3813,3853)` and `[4563,4608)`. The existing test explicitly requires circular failure and successful expansion of `copybooks/common/types.cpy`. The single filename-specific `missing_source` addition does not cover this consumer class.

   Three independently inspected, already authenticated shell hosts have real compiler calls and **zero logical occurrences**: `scripts/test_single_golden.sh`, `scripts/test_example_sourcemaps.sh`, and `scripts/bench_opt_levels.sh`. Their source excerpts begin at bytes 1100, 1373, and 2734. They use `_build/default/src/cabol.exe compile` or `dune exec --no-build cabol -- compile`, with artifact and source-map consumers. They are excluded by the exact `dev_run` prefix. These are demonstrated omissions, not a claimed exhaustive count of the remaining work.

   Only 27 of the 1,455 hosts have any logical occurrence; 523 of the 526 source/copybook rows have none. Their residual is still `physical-host-authentication`, although their physical identity is already proved. No source-specific dependency identifies what remains for those 523 rows. The submitted 61 Dune records retain name lines, not the real module/library/generated-source/installed-client closure. Every authority occurrence, including compiler invocations, still has `non_invocation: true`, `classification: not-applicable`, and empty arguments. Producer, product, artifact, evidence, projection and proof registries remain empty. The eight builder applications still lack the assembled source and exact call-to-argument-to-assertion graph. A source row pointing at its ledger row is not a structural consumer identity.

2. **P1 — Frozen source-derived claims still contradict their source.**

   All **81** compiler `argv` arrays contain a spurious trailing `2` from `2>&1`. The lexer separates `>&1` but first emits `2` as an ordinary word. For command `[126879,127074)` in `scripts/test_pluc_integration.sh`, an isolated Bash control using a harmless review-defined `dev_run` function receives **14 arguments**. R12 claims 15 arguments after `dev_run`. The control retains the original redirections and captures its stub output through a separate descriptor; it executes no compiler or project helper. The submitted redirection object also loses the originating stderr descriptor.

   The prior runtime-vector continuation/substitution case is repaired: all 680 submitted vector arrays have four lexical arguments, and the controlled Bash execution of `[20675,20852)` also receives four. The nested quotes in `$(build_spending_ctx …)` are retained. This is a lexical grouping result; the actual context bytes and runtime verdicts remain open. All 761 selected compiler/vector source bodies pass `bash -n` in isolation, which does not rescue the incorrect compiler argument reconstruction.

   Four newly enrolled source literals in `test/test_validation.ml` are frozen as `supported-positive`, although their tests explicitly require checking failure:

   | Literal span | Required validation error |
   | --- | --- |
   | `[1038,1298)` | `ID001` |
   | `[3363,3662)` | `DATA001` |
   | `[4894,5209)` | `STMT001` |
   | `[5727,6055)` | `DATA006` |

   A separate tiny compiler-libs parse authenticates these literals. Each test requires `Invalid` with the specified error and fails on `Valid`. These are source/checker negatives under the Stage 0 definition. This review does not claim to have executed those tests. `source_facts()` assigns every new embedded program positive without inspecting its assertion. `row_for_physical()` likewise assigns all non-copybooks positive and corpus roles from file categories. File authentication cannot establish those dispositions or top-level example roles.

   The two suppressing COPY records now name an existing `copybooks/test_suppress.cpy`, repairing the false R11 path. The selected path still lacks actual invocation/search-context evidence. `_copy_facts()` searches `copybooks/` before the containing directory while claiming `source-directory-then-copybooks-root`, and omits unresolved COPY uses. Neither the authentic spelling nor a matching path proves the asserted resolution rule.

   Verification authenticates the frozen JSON digest and compares its semantic fields; it does not independently reconstruct these facts from the authenticated source. Incorrect frozen arguments, spans and dispositions therefore pass unchanged.

3. **P1 — Most row mapping is repaired, but the Dune adapter still fails the actual integration boundary.**

   The 1,455 census rows now use `cabol:`/`shared:` identities instead of invented physical/logical row namespaces. Every original host, occurrence, dependency and per-row occurrence list agrees internally. The current protected migration ledger has **2,282** rows and SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, matching the candidate's ledger digest. The submitted **2,283**-row projection contains those mappings plus an invented `shared:test/dune`. The generator inserts that adapter unconditionally; neither the actual ledger nor the actual integrated `build_document()` produces it. The frozen bundle contains the projection and digest, not the raw ledger bytes claimed by the function's comment.

   A three-host probe using the actual integrated generator produces `shared:test/test_negative.ml` and `shared:test/test_call_statement.ml`, but no Dune row. A tiny CALL authority now passes with those actual integrated IDs, confirming the repaired boundary for that host. A tiny Dune authority passes with its self-declared row, then fails against the actual integrated IDs:

   ```text
   occurrence logical:b3bd8ea205bd4a5eab42b169e2640c74 is attached to an unknown row
   ```

   The candidate attaches all 42 `test/dune` occurrences to that nonexistent row. Its own verifier supplies its own row set, so it cannot detect the mismatch. The real metadata loader with validation disabled reports no metadata errors; that is explicitly not integration acceptance. No production catalog or ledger was edited or enrolled, and no full integration gate was run.

4. **P2 — The six R11 mutations are repaired, but integer-span enforcement remains partial.**

   The following fresh, coherent data-only mutations all return exit **1**, `status: invalid`: occurrence host rebinding; authority source-byte forgery; authority physical-row swap; residual-package erasure; duplicate census dependency; and integral-float occurrence `host_span`. Each group starts with an unchanged public CLI positive. Every mutation starts from the original objects and refreshes applicable census, authority semantic-registry, authority source-report and catalog hashes. Checker code and frozen bundle stay unchanged. These are substantive repairs.

   One additional focused control still returns exit **0**, `status: valid`: change the first census physical host's `span` and the first occurrence's `structural_producer.span` from integers to integral floats, retaining the authority's integer spans. An unchanged positive precedes it. Both comparisons still use ordinary Python equality, and the authority-to-census host binding does not compare spans. All original submitted offsets are integers; the new control demonstrates incomplete rejection of malformed replacements, not an original numeric-type defect.

The independently authenticated counts are:

| Registry/class | Count | What was established |
| --- | ---: | --- |
| Physical hosts | 1,455 | Exact accepted R8 740 owned + 714 shared + `test/dune`; bytes, lengths, SHA-256, Git blob IDs and modes match the pinned tree. |
| Archived `lode/**/*.cabol` paths | 102 | Exact pinned-tree set, excluded from the live denominator. |
| Source/copybook files | 526 | 512 `.cabol` and 14 `.cpy`; file count, not complete logical programs. |
| Occurrences / dependencies | 1,196 / 1,196 | Unique identities; exact original source spans and internal host/row/dependency bindings. Semantic correctness is limited by findings above. |
| Census rows / ledger projection rows | 1,455 / 2,283 | Internally bound; actual ledger has 2,282 rows, with the Dune mismatch above. |
| Embedded programs / builder records / literal assertions | 152 / 9 / 47 | Literal spans authentic; 47 exact assertion edges independently confirmed. New embedded consumer spans and discovery are defective. |
| COPY uses / ordinary COPY source | 3 / 1 | Submitted source spans authentic; incomplete consumer/lookup coverage. |
| Dune registrations | 61 | Submitted name-line bytes authentic; closure remains absent. |
| Compile / artifact / source-map records | 81 / 81 / 81 | Authentic selected command spans; compiler argv remains incorrect. |
| Runtime vectors | 680 | Complete selected source-call spans, four lexical arguments, expected terminal verdict spelling; real execution remains open. |

The pin `e6827f7ef3aca40b685f08f7de10c36af280540e` contains 4,896 tracked paths. Authority source bytes match all physical host bytes; original cardinalities and bindings agree. The schema copy is byte-identical to the integrated schema. The four residual packages remain explicitly **open**: parser acceptance/COPY expansion, semantic classification, artifact closure, and runtime vectors. All 1,196 occurrence dependencies remain open provenance obligations. Runtime vectors expecting `false` remain supported programs, as required. Parser acceptance, COPY replay, artifact reproduction and real runtime verdicts were not executed and are not discharged. Those residual packages must remain, while the omitted physical/source-specific obligations are added.

Exact candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `census.py` | `2b81fdec0851c92433b183cf59cda219a83075ba0bce5e4b772f309b5bfd4ea4` |
| `test_census.py` | `6812244de7c37dfb04f00cdccbdb97e53a09a4dec7fe1b22fe865b992cc2a5ed` |
| `census.json` | `a82799bf25fc102bd36dca09f6b22910c82411fbbadacd98efe78a4c93b29f3f` |
| `authority.json` | `3b86269350b36bb3eae5c08c55eca7dde77f206e2ac9c317431d99abd118765d` |
| `frozen-source-bundle.json` | `5ff8b359e926ba2a9336ea37dc1fe580ae90fd41b3bc327657a68b11cc154678` |
| `occurrence-authorities.json` | `9575d55f5875aaa85e62ad56162b27663a84074cbb836243c05f8fd08ab5ec4b` |
| `Makefile` | `eaeb858d7f0721a63afc42b8cec43d9e256ff453c8cd7e65a4de32a801ba2c49` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |

Exact bounded review commands, all with exit 0 at the outer driver:

```text
timeout 60 python3 -B /tmp/cabol-r12-independent-review-20260917/facts.py
  4.85 s; physical/archive/span/source/cardinality/ledger/file authentication.
timeout 60 python3 -B /tmp/cabol-r12-independent-review-20260917/structural.py
  1.36 s; four tiny compiler-libs source witnesses, no product build.
timeout 20 python3 -B /tmp/cabol-r12-independent-review-20260917/shell.py
  0.28 s; independent selected-span enumeration, isolated syntax, harmless Bash stubs.
timeout 30 python3 -B /tmp/cabol-r12-independent-review-20260917/loader_probe.py
  0.51 s; real metadata checks and paired tiny integrated-row probes.
timeout 20 python3 -B /tmp/cabol-r12-independent-review-20260917/discovery.py
  0.08 s; one tiny validation-host witness and three omitted compile consumers.
timeout 180 python3 -B /tmp/cabol-r12-independent-review-20260917/r11_controls.py occurrence-host-rebind authority-source-forgery authority-physical-row-swap
  CLI positive exit 0; three negatives exit 1; verifier times 25.47/15.03/16.32/11.78 s.
timeout 180 python3 -B /tmp/cabol-r12-independent-review-20260917/r11_controls.py residual-obligations-erased duplicate-dependency numeric-span-alias
  CLI positive exit 0; three negatives exit 1; verifier times 10.34/7.46/7.61/6.73 s.
timeout 120 python3 -B /tmp/cabol-r12-independent-review-20260917/type_control.py physical-and-producer-span-alias
  CLI positive exit 0; malformed-span input exit 0; verifier times 7.69/13.99 s.
timeout 30 git diff --check 56d1fff..3a4f853
  exit 0; candidate directory.
timeout 60 python3 -B /tmp/cabol-r12-independent-review-20260917/final_audit.py
  exit 0; 9.25 s; 50 immutable files, clean candidate, 24,792 integer span fields,
  unchanged protected-ledger hash/size/mtime/inode, candidate/report diff checks.
```

Each mutation verifier subprocess has a 50-second limit and runs with a nonexistent `REPO`. The groups ran sequentially in scratch copies. Scripts, compiler-libs JSON witnesses, exact result JSON/stdout/stderr, source excerpts, all-file hashes and a SHA-256 evidence manifest are retained in `/tmp/cabol-r12-independent-review-20260917/`. These are focused controls, not the full test suite or mutation campaign. No full `test_census`, heavyweight Dune, corpus, or integration gate was run. The implementation worker reported a 171-second full `test_census` run without requesting the serialized lease. No overlap with another known heavyweight campaign was reported; this does not establish scheduling compliance. Full-gate acceptance still requires controller scheduling.

The smallest next correction is a source-structural discovery package: consume the accepted compiler-libs/scope evidence for literal/binding/application identities and helper flows; represent real shell words, substitutions, descriptors and wrapper/producer edges; enumerate unresolved and generated COPY consumers; and freeze source-backed dispositions. Reconstruct expected facts independently in verification. Add paired controls for the exact omitted and malformed cases above, bind Dune support through an actual controller-approved generator/row change, and enforce integer types at every span boundary. Retain all four residual packages and add precise obligations for still-unresolved physical rows. Freeze a new immutable candidate for review before integration. More frozen counts or another filename-specific special case cannot close these findings.

The candidate remained unchanged. The pre-existing modified migration ledger was neither altered nor staged. Only this review report is committed. Nothing was pushed.
