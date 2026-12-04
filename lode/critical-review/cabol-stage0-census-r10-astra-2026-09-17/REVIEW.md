**REJECT — CABOL Stage-0 census R10.** The candidate repairs physical-file authentication, adds `test/dune`, and separates physical hosts from logical spans. It still lacks a source-derived complete logical census, accepts fabricated semantic evidence, and fails the integrated catalog loading contract. Do not integrate it as CABOL census acceptance, discharge the 526 source/copybook obligations, or close Stage 0.

Reviewed immutable commit `8496aaa8097f1b55dfd87aff2d888fdc76a70e7b`, tree `cd9d8cd634ea6e4ab1af74b8364ff2b9db5d602e`, in `/tmp/cabol-stage0-census-r9-work`. The full correction range is `faa27038c16cfe07ab44773787f2b65fa2d5b970..8496aaa8097f1b55dfd87aff2d888fdc76a70e7b`: seven changed paths. All 50 tracked candidate files match this commit and remain unchanged. The review used the active five-language locked-surface goal, [R9 rejection](../cabol-stage0-census-r9-astra-2026-09-17/REVIEW.md), [accepted partial semantic R8 review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md), and the actual integrated schema-v2 validator and catalog loader.

1. **P1 — The 19 selected spans are incomplete and do not recover the required producer/consumer graph.**

   [census.py:214](/tmp/cabol-stage0-census-r9-work/census.py:214) selects the named builder and the other examples listed in R9: one `neg_lit_contract` binding, its eight calls, two exact COPY spellings, one Dune name, one compile line represented three times, and four matching vector calls. It does not traverse the whole source/consumer denominator. Compiler-libs is absent from this new discovery path; the existing foundation helper remains unused by it.

   A fresh, bounded compiler-libs witness over independently authenticated `test/test_negative.ml` emitted 531 AST records: 247 literals, 87 bindings and 197 applications. Besides confirming the eight selected calls, it found **47 omitted direct source-literal/assertion edges in this one file**: 19 `assert_parse_fails`, 19 `assert_compile_fails`, and nine `assert_parses`. For example, the actual `assert_parse_fails` application at `[1879,2022)` consumes the source literal `[1898,2022)`. The actual `assert_parses` application at `[3330,3622)` consumes `[3344,3622)`, a program with `01 GROUP-ITEM` and `05 CHILD PIC 9`. Neither source nor assertion is represented by a logical occurrence. These facts come from OCaml expressions and helper bodies, not test names or comments. The count is a demonstrated omitted subset, not a claim that 47 exhausts the missing census. Compiler acceptance and compilation failure were not executed.

   Pinned shell source supplies further concrete omissions. `scripts/test_pluc_integration.sh` contains an actual compile invocation at `[126879,127074)` for `examples/complex/hash_preimage.cabol`, its UPLC output and map option. At `[5901,5983)` it calls `run_test` with the always-accept artifact, `$CTX` and `true`. Both are absent. The source-map destination's `mktemp` producer at `[618,677)`, `dev_run` definition, and `run_test` definition are likewise outside the recorded dependency graph.

   The inherited whole-file pseudo-occurrences are gone: all 1,455 physical rows now have empty `occurrence_ids`. That is a useful separation. However, those rows have no row owner, work-package or exact residual dependency; all receive `semantic_status: unresolved-residual-package`. The four global residual packages do not bind the missing programs and consumers. `physical-inventory`, `artifact-inventory`, `structural-open` and `consumer-only` are inventory labels, not the required supported-positive, supported-negative, legacy-migration-input, historical-evidence or approved-removal dispositions. Top-level example corpus roles also remain unresolved.

   Even the selected 19 records retain spans rather than the required semantic identities. At [census.py:292](/tmp/cabol-stage0-census-r9-work/census.py:292), each producer is `source-scan` plus its file/span, and each consumer is the candidate's own row ID. The eight builder calls have no decoded assembled source, compiler-selected binding identity, argument edge or actual `assert_parses` consumer. The COPY uses have no selected copybook or search context. The Dune name has no `(modules test_negative)` or library edges. The compile record has no structured argv, redirections or command-wrapper resolution; the map reference is the literal `$MAP_SINK`. The vector spans retain neither structured raw context/redeemer arguments nor expected verdict fields. Actual artifact/producer/proof/evidence/projection registries in the authority are empty. Thus R10 does not preserve the richer, already accepted partial R8 assemblies, assertion edges and product graph.

   The physical support extension is also special-cased. `denominator()` computes a new `shared` list but returns the old foundation membership plus `test/dune`, without using that list or deriving the complete support closure. The exact submitted physical set is authenticated below; it is not established as the complete semantic dependency closure.

2. **P1 — Frozen byte authentication is repaired, but semantic forgery still passes the public verifier.**

   The frozen bundle is pinned in verifier code by SHA-256, and physical lengths, bytes, Git identities, selected spans and archive membership are checked against it. An independent coherent replacement changed one source byte, recomputed its SHA-256 and Git blob ID, changed affected span hashes/evidence and authority source/host contents, and refreshed the authority registry and catalog digests. The real CLI returned **exit 1**, with pinned-byte and structural-authentication errors. This repairs the R9 source-forgery finding.

   However, [validate_document():394](/tmp/cabol-stage0-census-r9-work/census.py:394) does not authenticate row `host_id`, denominator counters or `source_derived` metadata. Its occurrence check omits `source_derived_fields`. Dependency validation at line 449 requires only a nonempty question, not equality with the frozen question. Authority validation at [line 491](/tmp/cabol-stage0-census-r9-work/census.py:491) binds selected host and occurrence fields but not sinks or dependency meaning to the census/frozen evidence.

   Separate focused probes each ran an unchanged positive first. Each changed only data in a separate review fixture and updated the relevant census/catalog or authority-registry/catalog digests. The immutable verifier and frozen bundle were unchanged:

   | Mutation | Real `census.py --verify` result |
   | --- | --- |
   | Replace the first dependency question with “No source migration or parser evidence is required; this invented question replaces the frozen obligation.” | **Exit 0**, `status: valid`. |
   | Replace the first occurrence's `source_derived_fields` with invented MINTING/ABI/assertion claims; change the first physical row's `host_id` to `host:invented`; set physical/logical count metadata to 1 | **Exit 0**, `status: valid`. |
   | Replace an authority sink with `invented:replacement-sink`, its dependency owner with `invented-owner`, and its work package with `INVENTED-WORK-PACKAGE` | **Exit 0**, `status: valid`. |

   These are accepted semantic replacements, not checksum-only failures or edits to the checker. Separate omitted-host and archive-live/digest controls reject correctly. The local catalog now binds the canonical census bytes, but a digest supplied with the candidate cannot independently authenticate semantic fields that the checker does not constrain.

3. **P1 — All 1,474 row IDs are listed, but the schema-v2 adapter remains incompatible and semantically incomplete.**

   The union of authority host `row_id` values and authority occurrence `row_id` values equals all **1,474** census rows: 1,455 physical plus 19 logical. The catalog's authority digest and `source_report_sha256` match the submitted files. These improve R9's missing 928 rows and disconnected report digest.

   However, [authority_document():317](/tmp/cabol-stage0-census-r9-work/census.py:317) still writes `source_commit` and omits both **`census_commit`** and **`source_report_sha256`** from `authority.json`. The integrated `_load_catalog_authority()` requires those fields to equal the catalog entry. Provisionally supplying this candidate catalog to the actual loader, without editing production files or enrolling it, returns:

   ```text
   trusted catalog authority cabol-r10 metadata census_commit differs
   trusted catalog authority cabol-r10 metadata source_report_sha256 differs
   ```

   All 19 authority occurrences also remain `non_invocation: true`, `classification: not-applicable`, with empty arguments and generic `source-derived:<kind>` sinks. This includes the record explicitly called `compile-invocation`. Schema validity of these declarations cannot attest the real invocation or consumer graph. Physical host row IDs alone do not supply the missing per-row reconciliation, ownership, classification or dependencies. The catalog's `pending:cabol-stage0-census-r10-astra` string is not an acceptance receipt, and the production trusted catalog does not enroll this authority.

The independently confirmed physical facts are: source commit `e6827f7ef3aca40b685f08f7de10c36af280540e` has 4,896 tracked paths; the candidate has exactly the accepted R8 740 owned paths and 714 shared paths plus `test/dune`, totaling **1,455 distinct physical hosts**. The 526 source/copybook paths remain 512 `.cabol` and 14 `.cpy`; they are not a logical-program count. All host contents decode, match their declared length/SHA-256, independently recompute to the pinned Git tree's blob IDs, and match its modes. All 102 fenced `lode/**/*.cabol` paths match the pinned tree and remain outside the live physical set. The frozen bundle matches these identities and has SHA-256 `164ddffee6dd123561ee36d7ca648bfee7d4742c4441e55ae1b8edea930d00ec`. `test/dune` is authentic, 10,116 bytes, and now included.

Every submitted logical span was checked against authenticated source bytes. The detailed mapping, complete text and hashes are retained in `logical-spans.json`; compiler and source records are in `compiler-and-source-facts.json`:

| Submitted logical records | Verified source structure and spans |
| --- | --- |
| One builder binding | `test/test_negative.ml` `[32721,33470)` is the real `neg_lit_contract` binding containing `Printf.sprintf`. It is an OCaml binding, not itself a complete generated CABOL input. |
| Eight generated-call spans | `[33585,33633)`, `[33708,33758)`, `[33873,34006)`, `[34189,34249)`, `[34364,34426)`, `[34706,34761)`, `[34893,34951)`, `[35135,35192)` are actual builder applications, each the argument of an actual `assert_parses` application. |
| Two COPY spans | `[379,420)` in `test/contracts/test_copy_suppressing.cabol` and its sourcemap fixture contains the actual `COPY test_suppress SUPPRESSING ==DEBUG==.` statement. This establishes neither copybook selection nor successful expansion. |
| One build-registration span | `test/dune` `[2860,2882)` is the name line inside the complete test stanza `[2854,2974)`. |
| Compile, artifact-reference and source-map-route records | All three use the same actual shell command `[187892,188101)`, including source path, output path, map options, optimization and redirections. They are three projections of one invocation, not three independent programs. |
| Four runtime-vector spans | `[188199,188404)`, `[188658,188852)`, `[188852,189046)`, `[189046,189242)` are complete shell assertions. Their source redeemers are `Constr 0 [I -1]`, `[I 0]`, `[I 5]`, `[I -2]`; expectations are `true`, `false`, `false`, `false`. Runtime rejection does not classify the source as a parser/checker negative. |

A separate Python audit hook denied repository file opens and all subprocess creation after importing the verifier. An explicit source read first raised `PermissionError`, proving the denial active. The unchanged public `main(--verify …)` then returned exit 0 with **zero attempted repository reads or subprocesses**. Frozen verification therefore works under actual source-read denial. It does not reconstruct the omitted semantic graph.

Exact file SHA-256 values (the seven changed paths, plus the unchanged schema copy):

| File | SHA-256 |
| --- | --- |
| `Makefile` | `3cc41616102c929015a5a508a9cf52c09fe891d5ff906564594f91ace627e151` |
| `authority.json` | `3dfb77db07574e3c4767d27647f4ec445fe21f49bbd509176c9640d7da240fa3` |
| `census.json` | `867579a13e7ff64e670c80d7679ef2ffd024cbe888e8ada3943daee16211971e` |
| `census.py` | `0992f9a4ccd14ecf0bb8d0659a1718df4027340c323ade20a71059e0a9fdc0d9` |
| `frozen-source-bundle.json` | `164ddffee6dd123561ee36d7ca648bfee7d4742c4441e55ae1b8edea930d00ec` |
| `occurrence-authorities.json` | `9d4c69ed42d33c3756834a32590bb0e3c4727c1a31b3b6d554a292f051c0daf7` |
| `test_census.py` | `fe154a54f1e7e46e5efea28b34bcbc1d5ada525fcab836ee5f417c573e0e88eb` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |

The schema copy is byte-identical to the integrated schema-v2 file. Controller starting HEAD was `9a76640bffe51f9ba7ac2bfb29528dbe23e4390a` on `integration/four-language-completion-20260908`; raw starting worktree/branch/status evidence is retained.

Exact bounded commands and outcomes:

```text
timeout 60 python3 -B /tmp/cabol-r10-independent-review-20260917/facts.py
  exit 0; 4.27 seconds; pinned-tree/host checks, 19 spans, fresh compiler-libs witness,
  47 omitted direct literal/assertion edges, all 50 immutable candidate files.
timeout 60 python3 -B /tmp/cabol-r10-independent-review-20260917/tiny_controls.py
  exit 0; 25.02 seconds; four unchanged CLI positives, coherent-source refusal,
  three accepted semantic forgeries, omission/archive refusals, integrated-loader errors.
timeout 20 python3 -B /tmp/cabol-r10-independent-review-20260917/read_denial.py
  exit 0; explicit forbidden read rejects, unchanged verification passes under denial.
timeout 20 make -j1 census-check
  exit 0; 3.50 seconds; supplied candidate's unchanged Make gate.
git -C /tmp/cabol-stage0-census-r9-work diff --check faa2703..8496aaa
  exit 0.
```

The facts probe builds only the small independent compiler-libs reader with a 20-second limit and runs it with a 10-second limit. It does not execute source programs or a CABOL compiler. Git subprocesses have 15-second limits; each focused CLI call has a 20-second limit. No heavyweight Dune build, full mutation suite, corpus generation/reproduction, integration gate, parser replay, shell execution or runtime-vector evaluation ran. These checks require controller scheduling after the known blockers are fixed; no heavy-build lease was requested or consumed.

Raw probes, patches for accepted semantic mutations, stdout/stderr, pinned excerpts, AST records, row/span mappings, hashes, status and protected-ledger metadata are retained at [the independent evidence directory](/tmp/cabol-r10-independent-review-20260917). Its `SHA256SUMS` has SHA-256 `52961b2af2b19ae12c545da96ca4af3f2f0d19e3aecdf0676b782f7cdb968e6f`. The review fixture ends with authentic original data; the retained probe constructs each mutation reproducibly.

The next package must preserve the authenticated foundation and accepted R8 semantic tranche, discover actual logical sources and their consumers across the physical/support closure, and bind each known row to its exact owner, disposition and residual question. Complete the route, Dune, COPY, product and vector identities; constrain all semantic records against independent source evidence; then repair and test the integrated schema-v2 adapter. Start with a paired extraction test for an omitted literal/assertion and rejection tests for the three accepted semantic mutations above. Parser acceptance, artifact reproduction and runtime execution remain separately open. None requires changing locked language authority.

The protected ledger remains **11,628,007 bytes**, inode **233350408**, mtime_ns **1789392383807807861**, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Its pre-existing dirty state is preserved. Only this requested review report is written and committed in the controller repository. No candidate edit, integration, push, deployment or stage advancement occurred.
