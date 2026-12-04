**Disposition: REQUIRES ONE BOUNDED F3 REPAIR. The original F1, F2, F4 and F5 counterexamples are closed within the source and evidence limits below. The F3 repair closes the original controls, but still permits five artifact logical-path inconsistencies. No source/artifact acceptance, promotion, or final qualification is made.**

Exact reviewed candidate: `cfb528fdbc6dc8be75da932de05c249180998c7f`.
Exact candidate tree: `5eb0eb691271d161f25704f93f1158cef898b405`.
Comparison base: `b7e3471d4aec38dfd5971d26f81fde26336b05ba`.
Native repair: `fad6d941cd5ed7c2fbad5016838c0337f8d8f84f`.
Private envelope repair: `7bf0d5ef2fb6665f034ddc173d6cae43aeb76389`.
Read-only checkout: `/Users/angerman/Projects/zw3rk/cabol-final-qualification-20260908`.
Review date: 2026-09-08. Independent review under the requested GPT-6 Astra xhigh-only constraint. Work was performed in this session; no subagents, other providers, network requests, or provider dispatches were used.

All reviewer-created scripts, raw controls, inventories and source differences are under:
`/private/tmp/cabol-completion-20260908/private-envelope-f1-f5-followup-independent-evidence`.
This detailed standalone report is a separate artifact. The brief final assistant message must not replace it.

**1. Scope, authority and method**

This is the requested bounded follow-up on a benign private compiler qualification exporter/checker and local tests. It is not a whole-repository or security review. The exact composed candidate remained unchanged. The 14-file range has 520 insertions and 21 deletions: ten files under `test/family`, plus Makefile, USAGE, the Python envelope and its tests. There are no compiler `src/` changes in the range. Both repair commits' changed files match the composed pin. All 14 checkout files match Git's exact pinned blobs.

Read the applicable root AGENTS/CLAUDE instructions and checked the root/working-path ancestor chain for CONTEXT.md and nested agent instructions. No applicable CONTEXT.md or nested instructions were found along `test/family` or `scripts/test/family`. A Makefile already exists. No skill or permission flow was required for this authorized read-only review.

Read the full prior report, including its limits and inventories:
`/private/tmp/cabol-completion-20260908/PRIVATE-NATIVE-ENVELOPE-COMPOSED-INDEPENDENT-ASTRA-REVIEW.md`.
Its actual bytes remain exactly **53,749**, SHA256 **`7306696fd50025d259062f0553b503f94fd42ad4777f27a322d86ef2378a5319`**. The 243k-token headless log was not reread. Original RED results were preserved, with copies of the three mutation drivers and four result records in this review's `prior-evidence/` subdirectory. The original evidence directory was not edited.

Read the actual changed implementations and their surrounding ownership code, not only the new assertions: the complete current envelope, producer, source-output module, input and bundle modules, emitter vectors/finish integration, changed interfaces/tests, Make/USAGE changes, and unchanged Core/Execution and full40 runner paths. Bounded reads of unchanged R2/R5 and D3 code established the meaning of artifact logical paths. This did not reopen compiler frontend or concurrent M1/M2 implementation review.

The three original mutation drivers were copied into the new evidence directory. Their only textual change was replacing the old source53 location with the supplied `UNACCEPTED-generic-table-rvdb11fj/candidate` location. Their imports already point to this exact checkout; their output path already derives from the copied `__file__`. All original mutation logic and expectations remain unchanged. `MUTATION-DRIVER-LOCATION-ONLY.diff` preserves this exact difference.

One inherited metadata caveat is explicit: the original component driver still writes its literal `candidate=b7e3471...` baseline label. That label was not silently rewritten under the location-only rule. The actual imported module is this pin's 58,336-byte envelope, SHA256 `182a63743b9596b46131a564c180e41630bfbd58cfcd716e1bcd4e76cbb06ccd`. `CONTROL-PIN-BINDING.json`, per-run script/module hashes, and `SOURCE-INTEGRITY.json` bind this review to cfb528f. No old checker was executed in place of the current module.

All new test executions were sequential, bounded Python controls. Each mutation/verification script has a 120-second alarm. The main Python runner also gives each child a 120-second subprocess timeout, uses `-B` and `PYTHONDONTWRITEBYTECODE=1`, and directs temporary files to the authorized evidence directory. No Dune, build, compiler, PluC, OCaml/native executable, archive installation, full34/full40 execution, or source53 generation was run by this reviewer. Native controls below were inspected read-only.

The author repair report was not available in the root-level report searches during this review. `AUTHOR-REPORT-SEARCH.json` preserves the search. Existing source, paired controls and raw evidence were ready, so review continued without waiting for report formatting. Unrelated new work orders do not change this review's exact pin.

**2. Remaining finding: F3-LPATH (P2)**

**Bind all five exported artifact logical paths to the original publication/profile.**

Relevant current locations:

- `scripts/test/family/qualification_envelope.py:559–583`: `publication_files` validates the original D3 file inventory and returns a role-to-bytes map, discarding each file's path from that returned association.
- `scripts/test/family/qualification_envelope.py:636–643`: the R2/D3 artifact loop compares availability and payload bytes for source, invalid source, pretty, compact, map, fingerprint and blueprint.
- `scripts/test/family/qualification_envelope.py:644–646`: only the two source `logical_path` values are compared. The five artifact `logical_path` values are not consumed later by `validate_route` or `validate`.
- `test/family/qualification_candidate_core.ml:112–116`: the exporter obtains `logical_path` from the actual accepted `R2.File_fact.path`.
- `test/family/live_d123_composition_seam.ml:651`: the live seam captures artifact paths as `artifacts/` plus the actual output leaf.
- `src/family_evidence/cabol_family_evidence.ml:3327–3330`: the unchanged R5 file comparison includes the logical path, length and SHA256. The path is part of the fact being represented, not an optional display label.

Actual counterexample: in the real retained Karda FC00 generation A, change only:

```json
"map": {"logical_path": "TEST-ONLY/wrong-map", "payload": "the unchanged actual descriptor"}
```

The JSON above is explanatory notation; the actual complete mutant keeps the real descriptor object, not a placeholder string. Its full metadata is preserved in `ADDITIONAL-MUTANT-3.json`. The original value is `artifacts/out.uplc.map`. The untouched original D3 receipt's `artifact:source-map` file remains `artifacts/out.uplc.map`, 2,329 bytes, SHA256 `641896d00db5f0823d821d88096e52d0b6f4f960e8dc981eaf2c0db604b47bf8`. Generation B retains that original path. Every payload byte, payload descriptor, receipt, process observation, stream, original directory and advertised root remains unchanged. The current component validator passes.

The same one-field mutation independently passes for `pretty`, `compact`, `fingerprint` and `blueprint`. These are five controls for **one** remaining finding. The replacement paths are ordinary nonempty relative strings, so this is not an assertion about path traversal or filesystem access. It is a demonstrated mismatch between serialized accepted-file facts and the original publication that the checker claims to join.

The paired artifact-byte mutations all reject: pretty is rejected at the machine/R2 join; compact, map, fingerprint and blueprint are rejected at their new R2/D3 byte joins. The genuine original component passes before and after all controls. A different compiler file containing the exact same real binary bytes also rejects. All 29 original component negatives still reject.

These controls retain the original payload descriptor list exactly. `ADDITIONAL-COMPONENT-CONTROLS.json` records both `original_payload_bytes_unchanged=true` and `original_descriptor_set_unchanged=true` for each unexpected pass. `ADDITIONAL-MUTANT-1.json` through `-5.json` retain the complete changed core/typed/execution/executable metadata; unchanged raw payloads remain at their real component paths. The supplemental script intentionally exits 1 after preserving these failures. Expectations were not changed to make it green.

Impact: one route can pass the repaired inspector while its exported R2 artifact paths and its A/B path relationship contradict the real held-publication facts. This is narrower than the original F3 payload/receipt defects: the repaired checker correctly rejects those actual byte and receipt changes. It nevertheless prevents a complete F3 closure claim. No complete40 bundle was manufactured to amplify the finding. The demonstrated function is the same `validate_route` invoked for each route by the full entry point, and the later full-entry-point code does not validate these five paths.

Required bounded repair: retain the original receipt's role/path association and compare each non-null artifact `logical_path` with the actual publication/profile-derived path under the existing private seam convention. Include both generations and the optional blueprint state. Add the genuine unchanged positive and these five one-field negatives without changing existing expected outcomes. The original publication paths and existing output-leaf/profile data provide the needed join; no new process witness, authenticity mechanism, public R3 change, or public API is needed. This reviewer made no repair.

**3. F1 closure: canonical compiler identity with raw argv preserved**

`compiler_identity` at envelope line 461 requires absolute actual/expected paths, `os.path.samefile(actual, expected)`, and the SHA256 of the resolved actual compiler bytes. `validate_route` still requires the process before/after hashes to equal the selected archive inventory hash. The native producer/input inventory remains canonical; raw process argv and compiler path strings remain raw.

The genuine original retained invocation spells the installed Karda compiler through `/var/folders/...`; the native input inventory spells its same archive through `/private/var/folders/...`. The original canonical-positive driver now passes without editing any retained bytes. The original noncanonical/raw-path genuine component also passes.

The supplied samefile test rejects a different file even when its test bytes match and rejects a wrong hash. The supplemental component control independently copied the actual retained compiler binary into this review's private temporary directory and passed that different file as the expected compiler path with the same hash. It rejects with `route compiler file identity mismatch`. The copy is only a local identity-control fixture; it was never executed or treated as an archive compiler.

The complete raw compiler argv still must match the original generation capture. `argv[0]` must equal the raw process compiler path, and the complete argv must match the decoded profile. The repair does not rewrite argv into a canonical spelling to hide a provenance difference. F1's concrete ordinary-host regression is closed.

**4. F2 closure: strict actual Unit, process status and original captured bytes**

The private evaluator gate at envelope line 441 now has a deliberate stricter qualification condition, as directly authorized by the user. An actual accept requires `exit:0` and the whole trimmed stdout value `(program 1.1.0 (con unit ()))`. A returned lambda containing Unit fails. This change is confined to the private inspection boundary; the public R3 implementation and unchanged native `contains_unit`/`observe_vector` laws were not edited.

A retained reject requires `exit:1`, empty stdout, and an observed evaluation/type-error diagnostic from the supported retained forms. Signals, contained failures, timeouts, killed exits, parse errors, empty diagnostics, non-Unit exit-0 results and exit-1 Unit output do not qualify as demonstrated validator rejection. Unknown diagnostic forms remain unaccepted and require investigation; they are not automatically relabeled. The new supplied test exercises whole Unit and both real diagnostic forms positively, and the lambda/process-failure cases negatively.

The original decisive status/stream contradictions now reject: signal:9, exit0 plus Unit while the retained vector says reject, and borrowing B's actual observation/stdout/stderr bytes under A's original descriptor names. Single-field exit/status/stream mutations also reject because the checker consumes original bytes, even when one field alone would not change the old native semantic classification.

The current route path does all of the following:

- Hashes the exact serialized generation string and compares it with the generation digest; requires distinct A/B retained/publication directories and disjoint compiler invocation directories.
- Reads the original generation's two compiler observations, checks their closed shape, exact route inventory, cwd/argv/status, retained output-file inventory and hashes, and both streams. Original output files are read; ordinary descriptor agreement is not enough.
- Decodes the length-framed `cabol.family.route-profile/v2` transcript after verifying its raw SHA256 and identity fields. It derives source/output slots and the complete compiler argv/output inventory from that profile, including absent outputs for the invalid case.
- Binds the compiler source suffix/root pair to the receipt's logical source, requires the invocation-directory leaf to match the receipt route, joins compiler source/status/disposition/profile fields, and joins the invalid stderr diagnostic and zero output residue.
- Reads each exact original retained vector directory, requires the four original files, compares the retained input UPLC to the same-compile pretty bytes, and compares the copied observation/stdout/stderr byte-for-byte to those original files.
- Parses that exact original observation, applies the private result classification, checks context/argv shape and input label, wall limit, null message, and before/after current evaluator binary identity.

The original cwd and last input-argv strings are thereby consumed through exact observation-byte equality. The checker does not claim to reopen the evaluator's already-cleaned original temporary argv operand. The retained `input.uplc` is the actual frozen input copy. This is the intended existing retained-observation boundary, not a new inferred process witness.

The genuine actual Karda component covers nine vectors per generation, two compiler invocations per generation, and real A/B directories. Additional one-sided B-retained-directory and B-compiler-observation borrowing controls reject on the distinct-generation checks. These are component controls, not forty current route executions.

The unchanged native `Qualification_execution.seal_generation` and `freeze` remain the live-owner boundary. They hold the actual accepted member, publication, D2 snapshot, retained directory, compiler identity, jobs and invocation set. `capture` binds each held generation to its actual R5 member/publication and checks the frozen original bytes before export. The Python checker neither creates these objects nor replaces this boundary with a root list. F2 is closed against the original retained counterexamples under that boundary; it is not independent proof that arbitrary coherently rewritten originals were historically executed.

**5. F3 repairs that do hold, and their exact limit**

The new D3 schema closes the top receipt, identity, diagnostic, route, vector, tool, cost, serialization and file objects recursively. Exact scalar typing rejects Boolean/floating values in integer fields. The new original-publication comparison rejects altered receipt bytes before trusting nested claims. A separate set of 12 schema-only mutations on a copied real receipt directly exercises the nested closed shapes, so the result does not rely only on failing the earlier original-byte equality check.

`publication_files` reads the actual original `receipt.json`, requires byte equality with the copied payload, validates every listed file's length/SHA, requires unique roles and sorted paths, and checks the complete original file set. The checker then joins source/invalid-source and all five artifact bytes, optional availability, source logical paths, diagnostic, profile transcript/digest/identity, generation/member roots, compiler source/status/streams and outputs, vector identity/tool/expected/actual/input/context, and R4 cost/serialization records.

Observed serialization records must have actual payload bytes with the matching length/hash and no reason; unavailable states must preserve missing bytes/length/hash and their nonempty reason. The receipt serialization values are compared rather than inferred from descriptor hashes alone. The unchanged real publications supply their exact current raw bytes.

All original F3 controls now reject: the altered profile payload, invalid source, source map plus process output digest, consistent core-only diagnostic change, source logical path change, tool change, unknown top/nested receipt fields, route source/status change, missing file inventory, Boolean diagnostic span and fake unavailable serialization bytes. Additional independent mutations of compact, fingerprint and blueprint bytes also reject. These results are not retractions of the old RED results; they are new results on the repaired pin.

I separately compared the actual A/B original publication bytes by role. All seven source/artifact pairs agree: valid source, invalid source, pretty, compact, map, fingerprint and blueprint. Their complete descriptors are in `RETAINED-EVIDENCE-VERIFICATION.json`. Each real original receipt has 38 inventoried payloads plus `receipt.json`; each retained execution directory has 47 files. Every copied component file still matches the previous independent review's inventory.

Those positive results do not close the omitted five artifact logical paths. The inspector's R2/D3 loop currently discards the original path association and compares only availability/bytes for artifacts, producing the F3-LPATH finding above. The native R5 owner still holds the correct paths; the defect is in the serialized inspection join.

**6. F4 and explanatory source-sidecar closure**

The private Data validator keeps the public Data grammar and duplicate-map-key checks, then recursively requires `type(tag) is int` for every constructor tag through constructors, lists and map keys/values. The public integer Data branch already excludes bool and floats. The new private use-site check prevents Python's `False == 0`/`True == 1` equality from weakening comparisons to frozen Data.

The original actual selected-source Boolean constructor-tag mutation now rejects. Its floating-tag companion also rejects. Supplied nested list/map positives and negatives pass, and independent mutations in the new actual generic table reject Boolean/floating constructor tags and Boolean/floating nested integer Data values. Legal finite floats remain accepted by the JSON parser where the schema allows them; they are not accepted in integer Data or integer count/span/length fields.

The explanatory source checks now require O0/O1/O2/O3, the actual backend residual-mode spellings (`null`, `host-fold`, `residual`, `fixture-residual`), and an exact nonnegative integer leading-lambda count. The result text is checked against the actual `Eval_reference.string_of_outcome` forms for unit, closure, other value, failure and unsupported. A failure labeled `Success(unit)`, unknown optimization/residual mode, negative/floating/Boolean lambda count, or inconsistent kind/text rejects. The result-text check establishes kind/syntax consistency; it does not independently derive the truth of arbitrary explanatory text by running the evaluator.

The emitter's `vectors` binding is unchanged. The sole emitter integration change passes that same `vectors` value into `Qualification_source_output.finish`. The native finish path requires 12 distinct IDs, checks each source's complete generic observation keys/input encodings against that value, requires machine vector IDs to match, and serializes the actual raw Data table as `generic_vectors`. Native Data integers remain arbitrary-precision values serialized through Intlit; normalization compares their JSON strings, so ordinary parsed Int values with the same JSON encoding do not create a false mismatch.

The private input manifest's closed field list now requires `generic_vectors`. The Python boundary requires the exact ordered 12 public IDs, recursively validates raw Data, and matches every generic reference input to this same-emitter table. Table omission, duplicate/missing/reordered IDs, changed table input with unchanged references, and changed reference input with unchanged table all reject. The table binds the same-emitter observation set; it is not a separately signed external vector authority or an independent rerun of the native vector constructors.

The old ca337 sidecar is intentionally incomplete at this new boundary because it lacks `generic_vectors`. It was tested negatively as-is. No field was fabricated or backfilled into historical data to make it qualify. The full source-manifest shape also requires final frozen-policy provenance; the supplied new run has `policy_preview=null`, so it is a valid preliminary source component for these controls, not a complete final qualification input.

**7. Actual53 and the unchanged 52/53/40 scope**

The new actual same-emitter run is:
`/private/tmp/cabol-completion-20260908/family-qualification-implementation/UNACCEPTED-generic-table-rvdb11fj/candidate`.
Its `UNACCEPTED.json` is 1,600,708 bytes, SHA256 `a2f942acea60aa5d50eca2b8efe64184c420d80b9fb1742536fe82887bfb09d6`.

The new emitter's five copied source files match the exact current candidate, its build source record and its last run's source record. Its actual current binary hash matches the run record: `f6908b78eab394f8168eb53598e3f7503e04323dbec2decac225511304d63dd3`. The recorded execution is exit 0, 5.505190957803279 seconds. All 161 recorded output files, including the manifest, were checked against actual lengths/hashes and the exact directory file set. The same-emitter producer field's before/after hashes remain explicit in the retained manifest.

All **160 inner payload files** are byte-identical to the older historical source53 output, including public `cell_evidence.json`. The entire source/reference row list also equals the old manifest's rows. The actual new table adds the missing same-emitter input binding; it does not refresh public evidence or alter the observed semantic results.

| Quantity | Verified value |
|---|---:|
| Actual machine implementations / same-compile source rows | 53 / 53 |
| Implementation-bound distinct source paths | 52 |
| Selected public routes / selected source paths | 40 / 40 |
| Observed source paths outside the selected route set | 13 |
| Semantic/ABI mismatches on selected sources in this old compiler control | 0 |
| Semantic/ABI mismatches on unselected sources | 52 |
| Unselected source paths with those mismatches | 9 |

The one observed but unbound path is `examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog`. It remains observed and is not assigned a selected route.

All eight FC05 claim/cancel helper files retain six semantic/ABI mismatches each (48 total); the CardaLog FC06 port retains four (52 total). AdaBasic FC05 claim/cancel retain four/two leading syntactic lambdas at O1 and all 31 reference calls as `success-closure`. The six other-language FC05 helpers retain one leading lambda at O1, one Unit success and 30 failures each. The CardaLog FC06 port retains zero leading syntactic lambdas at O3, one Unit success and 34 failures across 35 references. These measured observations were not converted into different expected outcomes. Syntactic leading-lambda count is not an independent assertion of runtime application arity.

This source53 run uses the old f7 installed compiler closure for implementation controls only. Its zero selected mismatches cannot qualify the repaired final compiler. The final real compiler closure, final frozen-policy source53, and complete candidate remain absent from this review.

**8. F5 closure and retained native proof limits**

The production repair in `qualification_producer.ml:35–53` makes reporting and owned cleanup separate exception-capturing actions. Even when failure-record writing, truncation or fsync raises, `Bundle.abort` is attempted. A single error is re-raised; if reporting and cleanup both fail, both diagnostics are included. `Fun.protect` closes the publisher descriptor. `abort` collects errors across outputs instead of stopping after the first output. The producer becoming closed no longer skips the first cleanup attempt.

`Bundle.abort` is the actual existing descriptor-owned cleanup: it attempts every tracked staging-file unlink, closes the staging descriptor, attempts directory removal, closes the parent, and reports collected cleanup errors. The fix calls that implementation, not a test-only substitute. `abort_output` skips prepublication reporting/deletion once an output is published. The normal finish path marks publication before outcome persistence; failed outcome recording remains a caller error, and later cleanup preserves published bytes. Uncertain publication still has an explicit reason and fails the ordinary caller's confirmed requirement.

New fault hooks stay in private For_test interfaces and use the explicit `cabol.family.writer-fixture/1`, `TEST-ONLY-NOT-EVIDENCE` schema. Production defaults use real `write_outcome`; there is no new environment hook or default-on failure injection. The small `Bundle.For_test.finish_fixture` helper reaches the real filesystem finalize path. These modules belong only to uninstalled private executables in `test/family/dune`; the dune file and installed public interfaces are unchanged. No installed public API was added.

Read-only verification distinguishes three abort controls:

| Retained control | Recorded build/run | Current source comparison | Meaning |
|---|---|---|---|
| `native-abort-red` | Build exit 0; run exit 1; 2.496805166825652 s | 14/15 copied files match this pin; producer has old abort flow plus the testing report seam | Fails `report write failure must not skip owned staging cleanup`; actual owned staging directory remains. |
| `native-abort-green` | Build exit 0; run exit 0; 3.1738952919840813 s | 15/15 copied files match this pin | Normal abort, injected report failure, caller error and published Confirmed/Uncertain preservation pass. |
| `native-abort-final` | Build exit 0; run exit 0; 2.584832875058055 s | 14/15 files match; producer differs only by two extra For_test lines adding one partial staged file before abort | Supplementary partial-staging control uses identical production abort implementation; it is not a byte-identical whole-source build of this pin. |

The exact final-only difference is preserved in `native-abort-final--qualification_producer.ml.diff`. It adds `Bundle.add_inputs` with one explicitly non-evidence byte payload when unpublished. It does not change production cleanup or test expectations. This difference is not hidden by a blanket claim that the newest native control matches all candidate sources. The earlier GREEN is the exact candidate source build; the later FINAL is the stronger partial-file fixture with the stated two-line delta.

Each abort run executes only case 33 of the 34-case suite; 33 cases are skipped. Its `Ran: 34` line must not be presented as a full34 run. The red summary has one failure, zero errors and zero timeouts. Both green summaries say `OK: Cases: 34 Skip: 33`. All current binaries match their recorded run-start hashes. The repeated findlib warning about `digestif.cmi` locations is retained; no build error was concealed.

The actual GREEN and FINAL writer directories have no `.qualification-*` residue after abort. Normal failed publication records remain `FAILED-INCOMPLETE`; injected reporting failure leaves `RUNNING-UNACCEPTED`, and the test asserts the caller error. Already-published `producer-confirmed`, `producer-uncertain`, `abort-published` and `abort-uncertain` retain identical candidate/provenance/completion bytes, with their own recorded confirmed/uncertain outcomes. Candidate SHA256 is `5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3`; provenance SHA256 is `a5841bee833cb943555d0616ab916a201dc755f00f03b35adad93b56904134bb`. The unrelated sentinel remains exactly `unrelated user bytes`.

The report-failure hook raises at the reporting-call seam. It is not a reviewer-observed kernel write/fsync failure, nor an injection of simultaneous report and unlink failures. The production catch encompasses those exceptions, and the later retained partial-staging fixture tests that the real Bundle cleanup still runs. No fresh native fault injection was necessary to assess the repaired control flow and retained evidence in this bounded review.

The source-output native RED is separately a **compile-time** failure: the old source/interface does not expose `Output.For_test.validate_generic`. It is not a executed runtime RED assertion. The GREEN compiles and runs all four source-output tests, exit 0, 1.7868580417707562 seconds, with all four copied source files matching the candidate. The original and new test expectations were not weakened.

These are read-only consistency checks against trusted retained author/controller execution records. They do not independently prove historic execution, source-to-binary compilation, in-memory ownership, or authenticity of arbitrary coherently rewritten originals. The old f7 archive marker and all four installed compiler hashes were rechecked and match the recorded controls. That is an implementation-control provenance check, not final closure installation.

**9. Unchanged boundaries and orchestration**

Twenty-eight previously protected paths match both their prior hashes and this review's base: frozen cases, census, public machine evidence, review/overlay records, public R3 implementation/interface and documentation. R3 implementation SHA256 remains `48c9102bfea1556b8ee909c33721f51a07991b7695def2843164a21c912b10cd`. The emitter vector block, native evaluator classifiers/Flat observer, archive-install owner and full40 owner body are unchanged. Source hashes and bounded section hashes are in `SOURCE-INTEGRITY.json`.

The public L4 core remains the same closed five fields: `schema`, `publication_input_root`, `reproducibility_root`, `diagnostic`, `route_enrolled`. The private envelope supplies no reviewer verdict or acceptance ledger and does not extend that core. The generic input table is private source-sidecar data. The only new interfaces are in uninstalled `test/family` modules; no compiler public API, golden, map or expected-outcome refresh is part of this range.

The complete suite still has 34 cases, with full40 at zero-based index 14. There is exactly one `Qualification_producer.from_environment` call, inside that owner. Full40 still executes generation A with jobs 1 and B with jobs 8, seals the actual R5 pair, captures each held live generation, and feeds both output writers from those same held objects. Existing full40 completion checks still require 40 attempted profiles and 568 retained vectors per generation. No fake40 route rows or copied root lists substitute for them.

The runner is unchanged. Its intended sequence remains clean exact commit/tree → real archive-owned install → private native targets → preliminary53 → frozen22 preview → final53 bound to frozen whole-SPEC bytes → bound22 preview with only the downstream observation binding changed → complete sequential34 containing one full40 A/B run → same-held-input candidate A/B byte comparison and confirmed publisher outcomes. The sequence tests check pure preview binding and source order; they do not execute this sequence.

Make adds bounded private-input and sequence targets. The documented full run uses the existing Make entry point, small Dune job count, explicit timeouts and sequential OUnit. USAGE states that both candidates remain UNACCEPTED and all40 current-root reviews remain separate. The private checker still returns 0 only for successful unaccepted inspection with reported confirmed durability, 2 for valid-but-uncertain publication, and 1 for rejection. Neither 0 nor any source-review disposition means acceptance.

The historical c074 bounded approval remains intact at its original scope. It does not establish later-envelope closure by itself. Concurrent M1/M2 source review, final composition, source-map correctness at that later pin, final compiler installation, all40 current source/artifact reviews and final acceptance are outside this review. Wave 6 and PREP_CEK remain unchanged.

**10. Independently executed commands and outcomes**

The review's primary runner executed these sequentially, with exact argv/cwd/environment overrides, script hashes, elapsed times, exit codes and raw streams retained in `PYTHON-TEST-RESULTS.json`:

```text
python3 -B scripts/test/family/test_qualification_envelope.py
python3 -B scripts/test/family/test_qualification_sequence.py
python3 -B <review-evidence>/check_actual_component.py
python3 -B <review-evidence>/check_actual_sources.py
python3 -B <review-evidence>/check_process_followup.py
```

Here and below `<review-evidence>` is the full private directory stated at the start of this report, not the repository or original evidence directory. `run_python_checks.py` contains the exact absolute argv actually used.

Results: **13 envelope tests + 2 sequence tests pass**. All **29 original component negatives**, **9 original source negatives**, and **2 original process-followup negatives** reject as expected. The original canonical-path positive now passes. Genuine actual component/source data pass before and after mutation. The old report's 24 unexpected component passes, five unexpected source passes, two unexpected process passes and canonical positive regression remain recorded in the old evidence; they were not deleted or relabeled.

Additional commands executed in this review:

```text
python3 -B <review-evidence>/check_additional_component.py
python3 -B <review-evidence>/check_additional_boundaries.py
python3 -B <review-evidence>/verify_retained_evidence.py
python3 -B <review-evidence>/verify_source_integrity.py
```

The additional component script exits **1 intentionally** after recording five unexpected artifact-path passes and eight correct rejections. Its supervising Python wrapper preserves this nonzero result in `ADDITIONAL-COMPONENT-RUN.json`; the wrapper's own successful exit does not make the inner test pass. The 25 additional source/schema controls all reject as expected and exit 0. The retained-evidence verifier and source-integrity verifier exit 0. Exact outputs/hashes for these latter commands are in `OTHER-CONTROL-EXECUTION.json`; no elapsed duration is invented where one was not separately measured.

Across the targeted negative controls, **73 of 78 reject**, with **five passes all attributable to the one F3-LPATH finding**. This is a mutation-control count, not a native route count. Routine read-only Git/source/hash operations and report writing are separate from these test results. `git diff --check b7e3471... cfb528f...` exits 0. The checkout remains clean at the exact pin.

Skipped by the user's scheduling/scope instruction: Dune/builds, native controls, actual compiler/evaluator execution, source53 regeneration, archive installation, full34/full40 and full-envelope roundtrip. No complete final bundle exists for this review. Retained real one-route and real53 components are used at their supported seams; no complete candidate was fabricated.

**11. Proof limits and next concrete action**

The review establishes source behavior at this exact pin, reproducible Python counterexamples/rejections, and read-only consistency of the available real component, source53, native control sources/binaries/records and raw outputs. Its positive statements retain the live-owner boundary and the existing publication authority. They are not portable proof of arbitrary supplied execution history.

Ordinary descriptor hashes are consistency checks. Source-only review, archive marker text, executable hashes and self-reported commit/tree values do not alone establish source-to-binary build provenance or historical process execution. The runner's actual clean source, build/install records, selected archive paths and retained owner objects remain necessary. No alternate generation witness or cryptographic attestation system is introduced or required by this review.

The inspector consumes the original generation-owned retained observations and D3 publications. It is not an authenticity service for arbitrary coherently rewritten originals. Original directory membership, job scheduling and accepted ownership originate with the unchanged live seal/freeze; unsigned copied metadata cannot independently recreate those facts. The finding above is expressly within the supported boundary: only one copied logical-path value changes while all actual original publications/streams remain untouched.

The new source53 table and text checks establish raw-input and explanatory-kind consistency with the same-emitter observations. They do not independently rerun the evaluator, prove all textual explanations, qualify unselected helpers, infer runtime arity from syntactic lambdas, or qualify the old f7 compiler as the final candidate.

The smallest next useful check is the preserved additional component script after the bounded F3 logical-path join is repaired, alongside the unchanged original component and supplied Python boundary controls. No native command is essential to reproduce or close this deterministic missing join. The controller can perform the already-authorized repair and ordinary completion; no further permission or report-formatting wait is requested. This review does not implement it.

After that repair and the separate M1/M2 review/composition, the controller must select a new clean exact final pin and schedule the genuine final build/install/preliminary53/frozen22/final53/bound22/full34-with-one-full40 sequence in its serial heavy slot. Current exact40/source53/raw-UPLC/568-per-generation joins, both candidate byte sets, real publisher outcomes, archive ownership and all40 current-root reviews remain required at their proper later boundaries. No broad qualification follows from this report.

**12. Exact control result details**

**Original component mutation controls**

| Control | Expected | Actual | Diagnostic |
|---|---|---|---|
| wrong selected role | REJECT | REJECT | selected route source binding mismatch |
| wrong process root | REJECT | REJECT | typed/execution root mismatch |
| swapped A/B execution | REJECT | REJECT | publication/execution association mismatch |
| wrong compiler argv zero | REJECT | REJECT | compiler invocation differs from original generation capture |
| raw argv truncated to executable | REJECT | REJECT | compiler invocation differs from original generation capture |
| wrong process source path | REJECT | REJECT | compiler source path association |
| empty invalid output inventory | REJECT | REJECT | original compiler output inventory mismatch |
| wrong generation exact bytes | REJECT | REJECT | generation exact bytes mismatch |
| nonexistent retained directory | REJECT | REJECT | missing original retained execution |
| evaluator signal status | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |
| evaluator success exit contradicting reject | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |
| evaluator wrong cwd | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |
| evaluator wrong input argv | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |
| evaluator Unit stdout contradicting reject | REJECT | REJECT | evaluator bytes differ from original generation capture: stdout |
| evaluator arbitrary stderr | REJECT | REJECT | evaluator bytes differ from original generation capture: stderr |
| borrow B evaluator observation and streams for A | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |
| wrong diagnostic consistently in core only | REJECT | REJECT | D3 diagnostic mismatch |
| wrong profile payload but existing profile SHA | REJECT | REJECT | profile payload byte binding |
| wrong invalid source payload | REJECT | REJECT | R2/D3 payload mismatch: invalid_source |
| wrong map and compiler output hash but unchanged D3 | REJECT | REJECT | R2/D3 payload mismatch: map |
| wrong logical source | REJECT | REJECT | R2/D3 source logical path mismatch |
| wrong R3 vector tool | REJECT | REJECT | D3 vector identity/tool mismatch |
| unknown top receipt field | REJECT | REJECT | receipt differs from original D3 publication |
| unknown nested receipt field | REJECT | REJECT | receipt differs from original D3 publication |
| receipt route source SHA drift | REJECT | REJECT | receipt differs from original D3 publication |
| receipt route status drift | REJECT | REJECT | receipt differs from original D3 publication |
| receipt missing file inventory | REJECT | REJECT | receipt differs from original D3 publication |
| receipt diagnostic boolean line | REJECT | REJECT | receipt differs from original D3 publication |
| unavailable serialization fake bytes | REJECT | REJECT | unavailable serialization changed |

**Original source53 mutation controls**

| Control | Expected | Actual | Diagnostic |
|---|---|---|---|
| duplicate source | REJECT | REJECT | duplicate same-compile source |
| unknown source compile field | REJECT | REJECT | source observations[]/compile: exact fields required |
| wrong artifact root | REJECT | REJECT | same-compile artifact mismatch |
| frozen Data boolean constructor tag false equals zero | REJECT | REJECT | Data constructor tag must be an integer |
| frozen Data floating constructor tag zero | REJECT | REJECT | invalid Data: DATA-CONSTR |
| different generic reference input | REJECT | REJECT | generic reference input differs from actual emitter vector table |
| failure outcome text says Success unit | REJECT | REJECT | reference kind/result text mismatch |
| negative leading lambda count | REJECT | REJECT | outer lambda count must be nonnegative |
| unknown optimization label | REJECT | REJECT | unknown optimization label |

**Original process follow-ups**

| Control | Expected | Actual | Diagnostic |
|---|---|---|---|
| borrowed B process bytes under original A descriptors | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |
| exit0 plus Unit stdout while vector says reject | REJECT | REJECT | evaluator bytes differ from original generation capture: observation |

**Additional actual-component controls**

| Control | Expected | Actual | Diagnostic |
|---|---|---|---|
| wrong R2 pretty logical path versus untouched original D3 | REJECT | PASS | UNEXPECTED PASS: F3-LPATH |
| wrong R2 compact logical path versus untouched original D3 | REJECT | PASS | UNEXPECTED PASS: F3-LPATH |
| wrong R2 map logical path versus untouched original D3 | REJECT | PASS | UNEXPECTED PASS: F3-LPATH |
| wrong R2 fingerprint logical path versus untouched original D3 | REJECT | PASS | UNEXPECTED PASS: F3-LPATH |
| wrong R2 blueprint logical path versus untouched original D3 | REJECT | PASS | UNEXPECTED PASS: F3-LPATH |
| wrong pretty artifact bytes versus untouched original D3 | REJECT | REJECT | machine/R2 pretty bytes mismatch |
| wrong compact artifact bytes versus untouched original D3 | REJECT | REJECT | R2/D3 payload mismatch: compact |
| wrong map artifact bytes versus untouched original D3 | REJECT | REJECT | R2/D3 payload mismatch: map |
| wrong fingerprint artifact bytes versus untouched original D3 | REJECT | REJECT | R2/D3 payload mismatch: fingerprint |
| wrong blueprint artifact bytes versus untouched original D3 | REJECT | REJECT | R2/D3 payload mismatch: blueprint |
| different compiler file even with identical actual binary bytes | REJECT | REJECT | route compiler file identity mismatch |
| original B compiler observations under A without changing originals | REJECT | REJECT | reused A/B compiler invocation |
| original B retained directory under A without changing originals | REJECT | REJECT | reused A/B execution directory |

**Additional source/closed-receipt controls**

| Control | Expected | Actual | Diagnostic |
|---|---|---|---|
| missing actual table | REJECT | REJECT | missing actual emitter generic input table; historical sidecar incomplete |
| missing generic vector | REJECT | REJECT | exact ordered generic vector table required |
| duplicate generic vector | REJECT | REJECT | generic vector table: invalid or duplicate key |
| reordered generic table | REJECT | REJECT | exact ordered generic vector table required |
| changed actual table input while actual references unchanged | REJECT | REJECT | generic reference input differs from actual emitter vector table |
| boolean generic constructor tag | REJECT | REJECT | Data constructor tag must be an integer |
| floating generic constructor tag | REJECT | REJECT | invalid Data: DATA-CONSTR |
| unknown residual mode | REJECT | REJECT | unknown residual mode |
| floating lambda count | REJECT | REJECT | source observations[]/compile/outer_lambdas: wrong scalar type |
| boolean lambda count | REJECT | REJECT | source observations[]/compile/outer_lambdas: wrong scalar type |
| nested generic Data integer False | REJECT | REJECT | invalid Data: DATA-INTEGER |
| nested generic Data integer 0.0 | REJECT | REJECT | invalid Data: DATA-INTEGER |
| unchanged old ca337 sidecar remains incomplete | REJECT | REJECT | missing actual emitter generic input table; historical sidecar incomplete |
| D3 top unknown | REJECT | REJECT | mutated D3: exact fields required |
| D3 identity unknown | REJECT | REJECT | mutated D3/identity: exact fields required |
| D3 diagnostic bool integer | REJECT | REJECT | mutated D3/invalid_diagnostic/line_start: wrong scalar type |
| D3 route unknown | REJECT | REJECT | mutated D3/routes[]: exact fields required |
| D3 vector unknown | REJECT | REJECT | mutated D3/vectors[]: exact fields required |
| D3 tool unknown | REJECT | REJECT | mutated D3/vectors[]/tool: exact fields required |
| D3 cost unknown | REJECT | REJECT | mutated D3/vectors[]/cost: exact fields required |
| D3 serialization unknown | REJECT | REJECT | mutated D3/vectors[]/serializations[]: exact fields required |
| D3 file unknown | REJECT | REJECT | mutated D3/files[]: exact fields required |
| D3 missing file inventory | REJECT | REJECT | mutated D3: exact fields required |
| D3 file boolean byte length | REJECT | REJECT | mutated D3/files[]/length: wrong scalar type |
| D3 file floating byte length | REJECT | REJECT | mutated D3/files[]/length: wrong scalar type |

**13. Exact changed source identities**

Paths are relative to the reviewed checkout. Every row matches the exact candidate blob.

| Path | Bytes | SHA256 |
|---|---:|---|
| `Makefile` | 54771 | `7a73ab3405c7ea7984b774ce152abad178dcd6fca2ea0726b8437c1db7cd7602` |
| `USAGE.md` | 14131 | `f006263fbb5aea745ae8a04ba8d4f38d7fdac4493ad54834f3f9877bc2cd05d2` |
| `scripts/test/family/qualification_envelope.py` | 58336 | `182a63743b9596b46131a564c180e41630bfbd58cfcd716e1bcd4e76cbb06ccd` |
| `scripts/test/family/test_qualification_envelope.py` | 12474 | `3d90f5f4f43dc7ba3abe05eb538adf35154463bfef9fa96e01e608133e3157c6` |
| `test/family/emit_cell_evidence.ml` | 27391 | `bd91778a635e3664ad9134399c50cd95fc4d6a3af623a6c870c4fe3243ab5afe` |
| `test/family/qualification_candidate_bundle.ml` | 10098 | `6d10bcef072d61589e300764ce79534380ada5e2496478c2cbb37ee91ec21383` |
| `test/family/qualification_candidate_bundle.mli` | 1224 | `de2a05f85550db8382e657f4ac563334cb93bc69f4adebc74c0aa3331cc2833a` |
| `test/family/qualification_candidate_inputs.ml` | 11825 | `5103a31807a98bebdc0f2a86aa66de9cc53d2870420d592c276e84984900c966` |
| `test/family/qualification_producer.ml` | 10041 | `d83c0aaf25d55f59e5a363a41b3d135e4a5e3428bb498a0edf6ad35e90423717` |
| `test/family/qualification_producer.mli` | 1352 | `1713890f84f222f8ed3179837ddae769aec7bea14865a24f3f7d72ccc9c24726` |
| `test/family/qualification_source_output.ml` | 9930 | `7a9e8fe3371baa45987e37c4d1c643e3eace8bb92a0c68bb0157f0169f29036c` |
| `test/family/qualification_source_output.mli` | 802 | `05bad041b0ad1c827b68dfb27443f8433b09ce419237f325cfb814c29d8771b5` |
| `test/family/test_live_d123_composition.ml` | 101269 | `c8424ae9b2b575601a1329a8a7b524dc0f1b05dbdaabe63967c6b53440351d41` |
| `test/family/test_qualification_source_output.ml` | 5372 | `5a0179453f8f24553874c319f778a1ebe994a461cbf1488da9ee66b3cc1bc6b9` |

**14. Retained control binary identities**

These are actual current retained bytes compared to their recorded run identities; they were not executed by this reviewer.

| Directory under private-envelope-repair | Binary | Bytes | SHA256 |
|---|---|---:|---|
| `native-abort-red` | `test_private_execution.exe` | 5699880 | `210b3acd8930ef54cf26a9ee9ee214f46050ea12576757e13ac35266942d3859` |
| `native-abort-green` | `test_private_execution.exe` | 5700664 | `3c3d7e863f4b3a7f1cc59957fa094103d294326c781d0307c5bdf15a9df1b335` |
| `native-abort-final` | `test_private_execution.exe` | 5700792 | `1d180d7ed7610a533c8c0d96cc1367219fc09b9d005fca9fee85477c8e6b9030` |
| `native-source-green` | `test_source_output.exe` | 3576328 | `42afd1f6ac2a257cbcf237e77d2cda5661891195c858b3d69d50e0e0a1a94e01` |
| `native-emitter-green` | `emit_source_observations.exe` | 13320560 | `f6908b78eab394f8168eb53598e3f7503e04323dbec2decac225511304d63dd3` |

**15. Evidence preservation**

`RETAINED-EVIDENCE-VERIFICATION.json` contains the full native build/run records, current source comparisons and exact differences, binary/stream hashes, original A/B publication and retained-generation inventories, real component inventory, actual53 inventory, unchanged historical payload comparisons and archive binary identities. `SOURCE-INTEGRITY.json` contains all protected paths and unchanged owner/classifier/vector sections. Five complete counterexample metadata files and all raw nonzero outputs remain present.

`EVIDENCE-INVENTORY.json` provides the final recursive reviewer-evidence file inventory, including scripts, diffs, prior copied RED evidence, raw stdout/stderr, and test-only compiler-identity bytes. The inventory omits itself and the final report to avoid self-referential hashes; both are separately identified after completion. The report’s own final byte count and SHA256 are printed after writing it.

**Final disposition: one P2 artifact-logical-path join remains under F3. F1, F2, F4, F5 and the original F3 mutation cases have the positive/negative closure evidence stated above. Source/artifact acceptance and broad final qualification remain outside this review. Preserve this report verbatim; the final assistant message is only a pointer and concise disposition.**
