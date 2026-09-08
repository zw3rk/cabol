**Source disposition: REQUIRES REPAIR before broad final execution. Five concrete findings follow. This is an independent bounded source review, not an acceptance decision. No final qualification candidate or artifact was accepted.**

Exact candidate: `b7e3471d4aec38dfd5971d26f81fde26336b05ba`.
Exact candidate tree: `ca75bbe31157c181344a76deea4f353e04b4b859`.
Comparison base: `c074563910953ca9cd130387f492e5ee89ae33b6`.
Read-only worktree: `/Users/angerman/Projects/zw3rk/cabol-final-qualification-20260908`.
Review date: 2026-09-08. Reviewer: this independent GPT-6 Astra session under the requested xhigh-only review constraint. No subagents, network, or provider jobs were dispatched.

The primary execution blocker is a real path-identity mismatch between the native producer and checker on this host. The other findings concern missing serialized process/receipt checks, one strict numeric boundary, and prepublication cleanup. The existing native ownership design remains materially stronger than the new Python inspection boundary: the owner holds real R5/D3/D2 objects, while the checker omits several checks needed to establish that the exported bytes still agree with those objects' serialized observations.

All conclusions below refer to the exact pin. The checkout was clean at the start and at the final read-only check. All 24 changed scoped files matched the pin. No source, frontend, tests, Makefile, documentation, frozen evidence, or existing report was edited. New review scripts and evidence are under `/private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence`. This detailed report is the explicitly requested separate output.

**1. Scope, authority, and method**

Read the full root `CLAUDE.md`, its `AGENTS.md` symlink adapter, and the supplied global/project instructions. A tracked and local path inventory found no applicable `CONTEXT.md` at the root or along `test/family` and `scripts/test/family`, and no nested agent instruction file there. The Makefile exists. No skill or permission question was needed for the authorized read-only work.

Read these requested reports and contracts in full:

- `/private/tmp/cabol-completion-20260908/PRIVATE-QUALIFICATION-C074-INDEPENDENT-ASTRA-REVIEW.md`.
- `/private/tmp/cabol-completion-20260908/FAMILY-QUALIFICATION-NATIVE-PRODUCER-ASTRA-REPORT.md`.
- `/private/tmp/cabol-completion-20260908/family-qualification-implementation/ENVELOPE-CONTRACT.md`.
- `/private/tmp/cabol-completion-20260908/family-qualification-implementation/HANDOFF.md`, including its final checkpoint and earlier historical limits.

The c074 report approves the bounded R1/R2/R3 repairs and preview/promotion follow-ups. It expressly excludes the sidecar, strict envelope, and full producer. This review did not infer approval of ca337 or the later native range from that report. I read the actual ca337 sidecar implementation and emitter integration, the subsequent native changes through `24a91c2dc8cfbe8b41a2f3dc52bdd339de59c9cc`, and the composed 624-line envelope, 102-line boundary test, runner, sequence tests, Make/USAGE changes, and relevant unchanged private core/ownership code.

The scoped diff has 24 files, 1,898 insertions and 59 deletions. I excluded the already-reviewed integrated shared compiler/frontend source changes. Relevant test-side diffs were read for composition context. No whole-repository or security review was attempted. No Dune, build, compiler, PluC, or other native executable was run. Every reviewer Python execution had a 120-second alarm or subprocess timeout, and all new temporary test files used the designated review directory.

The user already authorized ordinary completion. The findings below require normal source repair and verification; they are not an architecture or permission stop. Final compilation/evidence freezing is intentionally waiting for the concurrent M1/M2 shared source-map repairs. Their implementation and correctness are outside this review.

**2. Findings**

| ID | Priority | Finding | Evidence |
|---|---|---|---|
| F1 | P1 | The producer's canonical installed compiler path disagrees with the retained invocation path under the host's ordinary `/var` alias. A genuine component fails the eventual cross-component join. | Actual retained Karda component; `samefile` is true; checker rejects `route compiler identity mismatch`. |
| F2 | P1 | The envelope does not validate retained evaluator terminal status/output classification or fully bind process metadata and bytes to their generation. | A `signal:9` observation passes. An explicit exit-0 Unit result paired with a retained reject also passes. B's raw evaluator observation/streams can replace A's under A's original descriptor names. |
| F3 | P1 | Nested receipt/profile/artifact validation is incomplete. Closed outer descriptors do not establish the promised full payload joins. | Changed profile payload, invalid source, map plus compiler-output digest, missing receipt file inventory, and unknown receipt fields all pass the component validator. |
| F4 | P2 | JSON Boolean constructor tags satisfy the new Data validation path and compare equal to frozen integer tags. | Actual selected source reference changed from constructor tag `0` to `false` passes source53 validation. Float tag `0.0` correctly fails. |
| F5 | P2 | A failure writing the prepublication failure record prevents owned staging cleanup, and the producer then marks itself closed. | Direct source control flow in the new producer abort path. No native fault injection was run under this review's execution limit. |

**F1 — Preserve and compare the same compiler path identity at the producer/checker join.**

Concrete locations:

- `test/family/test_live_d123_composition.ml:1407` constructs the archive directory from `Filename.get_temp_dir_name ()`; line 1411 constructs its installed bin directory without canonicalizing that spelling.
- `test/family/test_live_d123_composition.ml:625` passes `Unix.realpath closure.root` to the new producer, while `publish_one` continues to capture the installed executable from the original `closure.bin` at lines 371–416.
- `test/family/qualification_candidate_inputs.ml:144` constructs the inventory executable paths from that canonical closure root.
- `scripts/test/family/qualification_envelope.py:434` requires literal equality between the retained process compiler path and that inventory path.

The real retained component uses:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-d123-closure-84cf97a513a573659c9984374b7222fec62e70e6/_build/install/default/bin/karda`

The new native input producer constructs:

`/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-d123-closure-84cf97a513a573659c9984374b7222fec62e70e6/_build/install/default/bin/karda`

These are the same installed file. `os.path.samefile` returns true. Their binary hashes agree. The review environment's actual `TMPDIR` uses `/var/folders/.../T/`. The runner inherits it; it does not remove this mismatch. The raw archive owner is deliberately unchanged, so the same spelling distinction applies to a new tree-named archive on this host.

The actual component passes when the executable argument is taken directly from its own execution record, as in the controller's supplementary script. It fails when that argument is built the way `Qualification_candidate_inputs.capture` builds the real producer inventory. The latter check raises `route compiler identity mismatch` without changing any retained evidence bytes. This is a positive-control regression, not a malformed-evidence rejection.

Evidence: `CANONICAL-CLOSURE-CONTROL.json` and `check_actual_component.py`. The controller's existing `check-envelope-real-component.py` obtains `executable` from `execution['A']['compiler_path']`; it therefore never exercises this cross-component mismatch.

Required repair/control: establish one explicit path-identity rule between the actual invocation and the archive inventory, while retaining raw argv for provenance. Add a positive control using the actual `/var` and `/private/var` aliases of the same installed compiler and a negative control for a different compiler. Do not remove binary/hash checks or normalize artifact bytes. No final native run was needed to expose this deterministic source composition defect.

**F2 — Consume the raw evaluator result and validate process association at the serialized boundary.**

Concrete locations: `scripts/test/family/qualification_envelope.py:423`, `:456`, and especially `:521–532`.

The evaluator observation is parsed into a closed object, and the checker validates message, wall limit, retained-input label, part of argv, context bytes, and before/after evaluator binary hashes. It never reads `observation['status']` after its type check. It never classifies the retained evaluator stdout, and does not compare either copied evaluator stream with the corresponding retained live directory. It does not check the evaluator cwd or the final input argv operand. The outer process generation string and retained-directory name are also not bound back to their actual generation contents. The compiler branch checks only argv[0], rather than the actual compile/source/output argument contract.

Independent controls on the actual Karda FC00 A/B component showed:

- Changing a reject observation to `signal:9` passes. The unchanged native `observe_vector` at `live_d123_composition_seam.ml:500–505` classifies a signal as `Actual_execution_error`, which cannot be a qualified retained reject.
- A stronger paired control changes both status to `exit:0` and stdout to `(program 1.1.0 (con unit ()))\n`, while leaving the vector/receipt outcome as reject. This also passes. It contradicts the current native classification without proposing a change to that classification.
- Copying B's actual observation/stdout/stderr bytes into A's corresponding payloads, retaining all A payload names and updating their ordinary descriptors, passes. All descriptor names, byte counts, and SHA256 values remain internally bound. The raw input argv and process association now name B's call.
- Changing a compiler argv to a one-element list containing only the correct compiler path passes. Changing its source path or removing the complete invalid-output inventory also passes.
- Wrong generation text, a nonexistent retained directory, and arbitrary evaluator cwd/input operand pass.

Evidence: `ACTUAL-COMPONENT-CONTROLS.json`, `PROCESS-FOLLOWUP-CONTROLS.json`, and their scripts/stdout/stderr. The follow-up controls specifically retain the original descriptor-name set, so their result does not depend on leaving an orphan payload that `load_bundle` would reject. The unchanged actual component passes before and after the mutations.

These are in-memory mutation controls, not claims that the native owner emitted these bad records. Native `Qualification_execution.capture` still validates opaque generation membership, retained-directory bytes, terminal status, and the accepted outcome before exporting. The new inspector fails to establish the corresponding serialized consistency checks. A trusted native run record does not make the copied JSON self-authenticating.

Required repair/control: apply the existing outcome classification to the raw status/stdout, reject execution errors, validate the exact compiler argv/source/output contract, and bind the copied process observation and stream bytes to the correct retained generation/call. Keep raw path/argv values and ownership evidence. Add the positive genuine A/B control and these negative controls to the checker seam. Do not change R3 classification or refresh expected outcomes to permit them.

One initial exploratory control changed only exit status or only stdout on a reject. Such a single change need not flip the unchanged native classification; those controls demonstrate unconsumed bytes, not by themselves a semantic contradiction. The combined exit-0/Unit control and signal control are the decisive classification defects.

**F3 — Validate the nested receipt and its complete artifact/profile joins.**

Concrete locations: `scripts/test/family/qualification_envelope.py:403–520`, particularly receipt parsing at line 444, partial identity checks at 445–455, the digest multiset comparison at 477–481, and serialization comparisons at 504–519.

The new `shape` definitions close the top candidate/provenance objects, but `publication_receipt` is an opaque byte payload until `loads` at line 444. No closed recursive receipt schema is applied. Only selected fields are compared. The complete D3 file inventory, source and invalid-source logical paths, invalid diagnostic, route source hashes/status/disposition, and several vector/tool identity fields are not consumed. The copied profile JSON is never parsed or bound to the route-profile digest. R2 artifact bytes are not checked against the receipt's complete file inventory/content, and A/B artifact equivalence is not re-established by the checker.

Concrete actual-component controls that pass:

- Replace the profile payload with `{}` while retaining the advertised profile identity/root and updating only the ordinary payload descriptor.
- Replace A's invalid-source payload with different bytes, leaving the accepted D3 source hash unchanged.
- Replace A's source map with invalid bytes and update its process output digest to match. The original D3 receipt and R5 roots remain unchanged; B still has the original map.
- Change core diagnostic codes consistently in the public core and both generation summaries, leaving the real invalid diagnostic stderr/receipt unchanged.
- Change an R2 logical source path or the R3 vector tool name.
- Remove the entire `files` inventory from the copied D3 receipt, or add unknown top-level/nested receipt fields. Updating the receipt's byte descriptor and the typed provenance's receipt-byte hash is enough to pass. The retained D3 content/root assertions do not establish the new receipt's actual internal contents.
- Change a receipt route source hash/status or use a Boolean invalid-diagnostic line value. These unvalidated receipt fields also pass.

These controls preserve strict JSON parsing and descriptor hash/length agreement. They do not fabricate forty routes or reviewer facts. They show that several advertised roots and payloads can disagree within one route and still pass the exact function that `validate()` calls for every route. No later code in `validate()` revisits these receipt/profile/artifact fields. A complete final bundle remains unavailable, so this report does not claim an end-to-end full40 mutant run.

Some controls do work: a raw receipt change without its descriptor/provenance-byte hash fails; wrong source role/root, A/B label swap, wrong compiler executable, and fake bytes for an unavailable serialization fail. R4 serialization role/state/length/hash checks compare retained raw bytes and preserve unavailable states. Those useful checks do not cover the missing receipt inventory and profile/artifact joins.

Required repair/control: validate the full closed nested receipt/schema and join its recorded files, paths, diagnostics, source hashes, route/vector identities, and serialization records to the exact copied payloads. Validate the profile payload under its existing identity/hash rules. Establish the promised A/B artifact/reproducibility consistency rather than only comparing supplied root strings. Reuse existing domains and native authority contracts; do not invent a new accepted projection or reclassify artifacts. Add paired tests for the concrete inconsistent cases above.

**F4 — Reject Boolean Data constructor tags.**

Concrete locations: `scripts/test/family/qualification_envelope.py:105–109` delegates Data validation; `:340` compares reference inputs with frozen inputs. The delegated implementation is `scripts/test/family/check_family_contract_coverage.py:471–474`.

The integer Data branch rejects bool explicitly. The constructor branch uses `isinstance(value[1], int)` without excluding bool. Python therefore accepts `false` as integer zero and `true` as integer one. The subsequent ordinary list equality also treats them as equal to the corresponding frozen integer tags.

The independent actual53 control selects an actual selected-source semantic reference whose outer constructor tag is zero and changes that tag to `False`. `validate_source_observations` passes, even though this is not the same tagged JSON Data value emitted from the OCaml integer constructor. The companion `0.0` mutation is rejected as `DATA-CONSTR`. All source bytes, machine roots and the other 52 sources remain unchanged. This is a new use-site defect in the composed private boundary, even though the permissive helper predates this range.

Evidence: `ACTUAL-SOURCE53-CONTROLS.json` and `check_actual_sources.py`.

Required repair/control: require an exact non-Boolean integer constructor tag recursively before comparing to frozen authority. Add positive integer-zero/one and negative Boolean-tag tests through the new source-observation boundary. Keep finite JSON numbers legal where the schema permits them. The repaired nonfinite parser already correctly rejects NaN, infinities and overflowed float tokens; this finding does not retract that c074 repair.

**F5 — Attempt owned staging cleanup even if the failure-record write fails.**

Concrete locations: `test/family/qualification_producer.ml:35–48`.

For an unpublished output, `abort_output` first calls `write_outcome` and only then calls `Bundle.abort`. If `Unix.write`, `ftruncate`, or publisher fsync raises, control jumps to the `Fun.protect` finalizer, which closes only the publisher descriptor. The staging bundle is not aborted. `abort` has already set `t.closed <- true` and merely collects the error, so a second call does not recover the staging cleanup. The bundle's staging directory and descriptors are left to process termination without the promised owned-file cleanup.

This is a direct source control-flow finding. I did not execute native I/O fault seams because native execution was prohibited for this review. The existing publisher tests exercise normal Confirmed and post-rename parent-sync Uncertain results; they do not inject a failure writing the prepublication failure record.

Required repair/control: independently attempt failure-record persistence and owned `Bundle.abort`, collect both errors, and close the appropriate handles. Add paired producer-level controls for normal abort and injected publisher write/fsync failure after partial staging. Preserve the distinct postpublication rule: an already-published uncertain candidate must survive, and failed final outcome recording must remain an explicit caller failure.

**3. What the actual source does establish**

The following positive conclusions are source-review conclusions within this pin, subject to the findings and execution limits above.

The public five-field L4 core remains closed: `schema`, `publication_input_root`, `reproducibility_root`, `diagnostic`, and `route_enrolled`. The private envelope keeps source/process/producer provenance outside that public core. Native core capture constructs the public core through the existing public parser and checks its actual first publication/R5 pair. The Python boundary rejects the tested provenance extension and false enrollment. No reviewer identity, accepted ledger row, or root-only accepted reconstruction is generated by the new pipeline.

The same-compile sidecar retains the actual source string passed to the public compile function, the entire selected SPEC bytes, and the `Backend_artifacts.uplc_text` from that compile. Its callback observes the result of the same `Eval_reference.evaluate_validator_with_data` call used to derive the machine Boolean. It does not compile or evaluate a second time to construct the sidecar. `success-unit`, `success-closure`, `success-other`, `failure`, and `unsupported` are distinct native observations. Leading lambda counts are syntactic leading lambdas from the artifact term, not a claim about runtime application arity. Effective optimization and residual mode come from the actual artifact record.

The source output has exclusive scratch ownership, source/path uniqueness, a required source count of 53 before completion, and a final UNACCEPTED manifest. Final policy mode captures the frozen preview manifest hash before the run and verifies it again at finish. It reads exact whole-SPEC bytes against a preview descriptor; it does not narrow the `cabol.family.policy` domain to manual text or omit generated blocks. The preliminary mode remains distinguishable from the final frozen-policy mode.

The native inputs object copies the execution census and frozen authority, both preview manifests, all 160 source payloads, and all 22 proposed document files. It rejects duplicate source payload names, wrong payload descriptors, hard links, symlinks and changed descriptor-validated bytes during copying. It stores copies of the bytes it checks and re-reads them before finalization. It checks source/emitter/compiler/exporter binaries at capture and verification. The b883 change preserves already-validated bytes instead of silently accepting a later reread. `bind_candidate` compares every selected A/B source and pretty UPLC payload byte-for-byte with the corresponding same-compile sidecar.

The full40 integration preserves live ownership. `publish_one` seals each opaque generation while its real member, publication, D2 snapshot, retained directory, jobs and before-execution compiler hash are held together. The full40 owner retains `(bundle, publication, generation)` separately for A and B, obtains the real R5 seal, captures the core/process objects, and adds those same held objects to each candidate writer. The c074 protections against A-for-B reuse, swap, another independently sealed pair, or borrowed compiler invocations remain in the native capture path. The controller never reconstructs accepted objects from a root list.

There is exactly one `Qualification_producer.from_environment` call, in the existing full40 owner. All five required environment values must be present together, optional second output names must differ, and KEEP_OUTPUTS is required. The other D123 cases do not consume the export destinations. Candidate finalization is reached only after the existing mismatch/568-vectors-per-generation/40-attempted checks and exact40 root assertion succeed. Native bundle finalization independently requires the exact40 route set. Both candidate outputs use the same held inputs and Core/Execution objects; there is no second full40 run for byte-identity comparison.

The source suite contains 34 cases. Full40 is case 14; the private real-route component is case 32 and publisher controls are case 33. The runner calls the complete sequential suite, without `-only-test`, after producing the source/preview inputs. This establishes intended scheduling only. It does not establish that the complete suite has executed at this pin.

The native publisher records actual candidate/provenance hashes in its sibling outcome. Confirmed and Uncertain remain distinct. It records Uncertain with a nonempty reason and then explicitly fails the caller; completion bytes alone make no durability assertion. The Python CLI prints the retained uncertainty and returns 2 rather than ordinary confirmed success. The runner requires a confirmed outcome. These are correct uses of the c074 contract, subject to F5's prepublication cleanup issue.

**4. Frozen preview sequencing and exact scope**

The runner's source order is:

1. Verify the expected clean commit and staged tree; ask the unchanged archive owner to describe/build its real archive install.
2. Check the real archive marker and all four installed compiler hashes; build the two private native targets in that archive with Dune `-j 1`.
3. Run preliminary real53 source observations.
4. Render an explicit pure UNACCEPTED proposed-row preview and freeze its 22 document files and raw manifest.
5. Run final real53 observations using that frozen policy preview.
6. Render a bound preview and require every manifest field except `observations_sha256`, plus every frozen document byte, to match the original preview.
7. Run the complete sequential 34-case D123 suite, with case 14 performing its existing full40 A/B once and exporting the two candidates.
8. Recheck archive/native binary hashes, require confirmed publisher outcomes, and compare candidate/provenance bytes. Leave the candidates UNACCEPTED for strict inspection and later independent final review.

The Python preview tests independently pass: exact40 proposals, source-bound53 summary, unchanged manual document bytes, unchanged R3, exact22 descriptors, stale/borrowed/duplicate source rejection, pure renderer behavior, repeatability and exclusive scratch output. The sequence tests also pass. The sequence test is mostly a source-level guard and pure manifest comparison; it does not execute the pipeline.

The full envelope validator recomputes the pure preview, checks all22 document byte payloads, final machine-observation binding, the original frozen manifest digest, and each source sidecar's whole-SPEC bytes against the corresponding proposed document. These source checks preserve the intended sequencing. There is no completed actual final preview/final53/full40 bundle available to test that composition yet. No document proposal was rendered for acceptance by this reviewer, and no tracked file was projected.

**5. Independently verified 52/53/40 and nine-helper evidence**

The retained original actual53 directory is:

`/private/tmp/cabol-completion-20260908/family-qualification-implementation/UNACCEPTED-source-sidecar-3p_xx3bl/candidate`

Its source manifest SHA256 is `cecafee19c220e95d4cb755b804e5b1b173cc489ec298653362ee9a8dde2022c`. I independently verified all 160 inner payload descriptors, the exact directory file set, and all 161 output files listed in the author's run attestation, including the manifest. All 53 source payloads match the current reviewed source bytes. The actual source-observation component validates at this pin before and after independent mutations.

| Inventory/outcome | Independently read value |
|---|---:|
| Distinct machine observations and same-compile source rows | 53 / 53 |
| Distinct implementation-bound source paths | 52 |
| Distinct selected public routes/source paths | 40 / 40 |
| Observed source paths not selected for route qualification | 13 |
| Selected semantic/ABI mismatches in the retained old run | 0 |
| Semantic/ABI mismatches on unselected sources | 52 |
| Unselected sources with those mismatches | 9 |

The extra observed but unbound path is `examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog`. It remains measured and has no selected route attached to it.

Each of the eight FC05 claim/cancel helpers has six frozen semantic/ABI mismatches, totaling 48. The CardaLog FC06 port has four, totaling 52. Their exact case IDs and raw outcome distributions are in `ACTUAL-SOURCE53-CONTROLS.json`.

| Source group | Actual retained behavior | Scope |
|---|---|---|
| AdaBasic FC05 claim/cancel | 4 / 2 leading syntactic lambdas; O1; each returns `success-closure` for all 31 retained reference calls | Under-application, not validator rejection or acceptance |
| PasCard, Karda, CardaLog FC05 claim/cancel (six files) | One leading lambda; O1; each has one Unit success and 30 failures | Separate teaching/helper behavior; do not attach the selected action-dispatch route's facts |
| CardaLog FC06 port | Zero leading syntactic lambdas; O3; one Unit success and 34 failures across 35 calls | Zero leading lambdas does not assert zero runtime arguments; preserve raw observations |

The native sidecar source records these values directly. The envelope preserves all source records; it does not qualify the unselected helpers. Additional controls show that the inspector currently permits a changed generic input, an impossible negative leading-lambda count, an unknown optimization label, and failure text changed to `Success(unit)` while `outcome_kind` remains failure. Those are further metadata/consistency gaps in the source-inspection boundary, recorded in the same RED output. The Boolean constructor-tag defect is the concrete strict numeric finding F4. No claim is made that a Python source-only checker independently reran the reference evaluator or proved the raw explanatory failure strings.

The original source53 manifest comes from ca337 before final frozen-preview binding was added. It is a preliminary component, not a valid final `SOURCE_MANIFEST` for the complete envelope. The component validator deliberately supports auditing these old observations; that is why the controller's and reviewer's source53 component checks can pass while final native input capture/whole-envelope checks would require the new non-null frozen policy binding. This distinction is essential.

**6. Retained native evidence: actual byte checks, not a reviewer rerun**

Read the author's machine attestation and exact patch. The raw `ca3376fc3b9284f3d2374f28d91c5505d3bba67e..24a91c2dc8cfbe8b41a2f3dc52bdd339de59c9cc` Git diff matches `native-producer-final.patch` byte-for-byte and hashes to `174b174f98e556f5242ab690913e836d01b0261f3e1a2aaaec1ccbd976ae5afe`. All 17 files changed by that author range match the composed candidate exactly.

For the six supplied native control directories, independently checked each recorded JSON file against the supplied attestation, all current copied source files against the latest build record, and all six current native binaries against their recorded SHA256 values. All 79 latest-build source comparisons pass. Older build records in a directory describe earlier attempts and are retained as such; I did not pretend that the last copy of a source file also represented every earlier attempt.

| Retained control | Recorded execution result | Latest copied sources matching the candidate | Actual executed scope |
|---|---|---:|---|
| `native-full40-wiring` | Exit 0; 52.747877167 s | 11/15 | One real Karda FC00 selected component, case 32; 33 skipped |
| `native-producer-outcomes` | Exit 0; 2.762599333 s | 11/15 | Publisher filesystem fixture, case 33; 33 skipped |
| `native-producer-identity-red` | Exit 1; 3.558388958 s | 13/15 | Expected `Not_found` from display-language compiler lookup; 33 skipped, no timeout |
| `native-producer-identity-green` | Exit 0; 2.860476334 s | 15/15 | Forty ID lookups and publisher fixture, case 33; 33 skipped |
| `native-inputs` | Exit 0; 0.553029167 s | 12/15 | Three pure private input tests; no full native capture/export |
| `native-source-sidecar-tests` | Exit 0; 1.784388959 s | 4/4 | Three source-output/frozen-manifest filesystem tests |

The separate original source53 emitter has five copied source files. All five match the ca337 source, its build record, and its run record. Three of those five files differ from the composed candidate because later preview binding changed the emitter/sidecar interface. Its retained execution is exit 0 in 6.042245750 s, binary SHA256 `f4a74c3225a6ee343c5511283775c73fbbccef8c65faab7bdc91824dc3045985`. This proves byte consistency of the historical control, not current final execution.

The native runs used the historical f7 compiler closure: commit `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, tree `84cf97a513a573659c9984374b7222fec62e70e6`. Independently read and hashed the current retained archive marker and all four installed compiler binaries against the run-start records. They match. Marker SHA256: `72459446cf8b0b1df38d20cd42548d2865e083b232babfe88ca32d569dac1179`. The fail-only Dune sentinel is retained and was read. It is not an install admission mechanism.

The native writer GREEN files under `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-8812bf.tmp/writer` were independently inspected. Confirmed and Uncertain directories contain identical candidate/provenance/completion bytes. Both publisher files bind candidate SHA256 `5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3` and provenance SHA256 `a5841bee833cb943555d0616ab916a201dc755f00f03b35adad93b56904134bb`. The uncertain reason is `fsync: injected parent sync failure`; the caller failure was asserted in the retained native test. The unrelated sentinel still contains `unrelated user bytes`. These files use the explicit writer fixture schema and are not fabricated route evidence.

The timing record reports 117 executable hashes taking 48.380323 s of the 52.747877167-s selected run. Freeze/validation timers nest; they must not be summed as independent time. This review adds no optimization and makes no full40 timing prediction.

All native argv, source hashes, actual current binary hashes, stream bytes/hashes, exit records, archive checks, and paired writer observations are retained in `RETAINED-NATIVE-VERIFICATION.json`. These are trusted pinned author/controller records plus independent read-only consistency checks. They are not portable, independently cryptographic proof of execution history, source-to-binary compilation, or in-memory object ownership. No native rebuild or execution was performed by this reviewer.

**7. Source integrity and unchanged authority**

Twenty-eight protected paths are byte-identical from c074 to the candidate, including the frozen cases, census, machine evidence, review/overlay records, R3 implementation/interface, and generated documentation set. The R3 implementation SHA256 remains `48c9102bfea1556b8ee909c33721f51a07991b7695def2843164a21c912b10cd`. The unchanged function-body checks cover the actual archive install owner, evaluator Unit classifier, evaluator observation function, and Flat encode/validate functions. Their hashes and exact source comparisons are in `SOURCE-INTEGRITY.json`.

The scoped test diff includes the previously integrated process-directory expectations, S-01 parameter/raw-credential/strict Unit controls, and RP01 golden update. I read their test-side changes without reopening the already-reviewed shared compiler implementation. S-01 now supplies the authored AdaBasic helper parameters and uses the raw teaching beneficiary where that sample requires it; omitted parameters and wrong canonical credential have explicit negative cases. That separate S-01 Unit predicate does not change the D123/R3 classifier. The RP01 test changes one expected fact-root string; this review did not refresh it or claim a new independent derivation of that already-integrated golden from the historical native controls.

The source suite scanner initially included the `>:::` suite group as if it were a `>::` test. `SOURCE-SUITE-CORRECTION.json` preserves the corrected exact inventory: 34 tests and full40 at index 14. This was a reviewer text-inventory correction, not a candidate source change or a native execution result.

The new Make targets use bounded commands and sequential native test execution. The runner uses small Dune job counts, and each external phase retains its argv, cwd, status and raw stream hashes. USAGE correctly distinguishes checker exit 0 (unaccepted checks and reported Confirmed), exit 2 (valid but Uncertain), and exit 1 (rejection). Its statement that exit 0 means the input checks pass is subject to the implementation defects above; exit 0 is never acceptance. The Make boundary test target currently runs the six envelope boundary tests only, not the sequence/native-input tests or a complete-envelope round trip.

**8. Reviewer execution and exact limits**

Reviewer Python commands, with scripts/evidence under the designated directory, were:

```text
python3 -B /private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence/run_python_checks.py
python3 -B /private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence/check_actual_component.py
python3 -B /private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence/check_actual_sources.py
python3 -B /private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence/check_process_followup.py
python3 -B /private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence/verify_retained_native.py
python3 -B /private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence/verify_source_integrity.py
```

Every listed script installs a 120-second alarm. The first also uses `subprocess.run(..., timeout=120)` for each pinned repository test, sets `PYTHONDONTWRITEBYTECODE=1`, uses `-B`, and places temporary files under the review evidence directory. None timed out.

The repository tests invoked from the exact candidate were:

```text
python3 -B scripts/test/family/test_qualification_envelope.py
python3 -B scripts/test/family/test_qualification_sequence.py
python3 -B scripts/test/family/test_qualification_join.py
python3 -B scripts/test/family/test_qualification_preview.py
```

All pass: 6 + 2 + 10 + 6 = 24 tests. Their complete argv, cwd, environment overrides, elapsed times, exit codes and stdout/stderr are preserved. These tests are useful boundary controls; their success does not cover the omitted joins.

The independent mutation scripts intentionally exit 1 after preserving their findings. They assert that inconsistent mutations must reject; they do not refresh the expected result to match the defect. The actual-component script records 29 mutation controls: five correctly reject and 24 pass unexpectedly, plus the failing canonical-path positive control. The source53 script records nine controls: four correctly reject and five pass unexpectedly. The process follow-up records two stronger mutations, both unexpectedly passing. Genuine component/source observations pass before and after these in-memory mutations. No retained raw file was edited.

The retained-native and source-integrity scripts exit 0. The scoped `git diff --check` exits 0. Other reviewer execution consisted of bounded Python hashing/JSON/file checks and read-only Git/source commands, including `git status --short`, `git rev-parse`, exact-range `git diff`, `git show`, `git ls-tree`, `rg`, `cat`, `sed`, and `nl`. Final verification confirms the same HEAD, a clean status, and unchanged hashes for every scoped source and requested existing authority/report file.

Skipped by explicit instruction: all Dune builds, native/PluC/compiler executions, actual source53 generation, archive installation, full34/full40 execution, and full final envelope validation. There is no complete final candidate to validate yet. The old f7 controls cannot substitute for repaired final compiler evidence. No artifact promotion, acceptance projection, tracked evidence update, push, or FE edit occurred.

The checker at `qualification_envelope.py:373–400` checks supplied expected commit/tree values, the archive marker, actual installed binary hashes, and emitter/exporter hashes. It does not independently establish from those unsigned fields alone that a Git commit owns the asserted tree or that an arbitrary hashed exporter binary was built from that tree. It also does not enforce the exporter's exact archive path there. The intended runner does build/select the exporter at that archive path and supplies the source checks. Accordingly, final review must keep the actual runner/build/source provenance and exact pin association, rather than interpreting a marker plus self-reported hashes as a portable proof. This is an explicit trust/evidence limit; it is not a request for a new architecture or cryptographic attestation system.

**9. Next steps within the already-authorized completion scope**

Repair F1–F5 and preserve paired tests that fail on this exact pin. Keep the frozen R3 cases/classification, accepted-source ownership boundary, public five-field core, and archive owner intact. Add the omitted source metadata controls or explicitly narrow what the inspector claims to validate. Do not erase the current RED evidence or change semantic expectations to make it green.

After the repairs and M1/M2 shared source-map composition are independently reviewed, select one new clean exact final commit/tree. In the controller's serial heavy slot, run the existing main-worktree/package gates and the distinct real archive install at their intended boundaries, then the actual reviewed preliminary53 → frozen22 → final53 → bound22 → complete34/full40 sequence. Verify the actual suite summary, exact40 routes, 568 vectors per generation, all53 records, raw UPLC joins, actual binaries/marker/source association, both held-input candidate byte sets, and recorded publisher outcomes. Run the repaired strict checker on the actual complete bundle and preserve both positive and mutation results against that bundle.

The smallest useful next checks are the repaired Python component controls, followed when scheduled by a bounded native prepublication cleanup fault control. A broad final run should not be used to discover the already-demonstrated canonical path mismatch. No further permission is required for the ordinary repair work already authorized to the root controller; this reviewer was instructed only to report it and made no fixes.

No conclusion about final artifact acceptance, current-root source reviews, exact document acceptance, Wave 6, or PREP_CEK follows from this source review. The final candidate's compile/evidence freeze remains future work. The existing c074 bounded approval remains accurately scoped; it does not cover the defects in the later composed inspector/producer.

**10. SHA inventory**

The following identities were computed from the actual bytes read by this review. Paths in source tables are relative to the exact candidate worktree. Complete inventories, including evidence streams and retained native records, are available in the named JSON evidence files. The report's own final byte count/SHA256 is printed after writing it, because a report cannot include its own hash without changing that hash.

**Pinned changed source files**

| Path | Bytes | SHA256 |
|---|---:|---|
| `Makefile` | 54286 | `20bb247fb56ccbe44e7e456b415d2ec8047f869a4b98507486e67c392dd1b11e` |
| `USAGE.md` | 13008 | `71dfe3de7bedf9d87da98ca834ecf6bee24af907e1a8c472feaacea977908fd2` |
| `scripts/test/family/qualification_envelope.py` | 40965 | `c8d11a7c1aaa0967aaf80c802d1b9ea6026ea7b6f1279131b925ed33a2c5c1eb` |
| `scripts/test/family/run_qualification_candidate.py` | 10171 | `00e007207aa7ab9aafa677416746f23b8a44dafd88a469949e6c44624f1ea1ea` |
| `scripts/test/family/test_qualification_envelope.py` | 6061 | `48484ebfdd01fb6baa08ee2b7537ce692f9f436c51c46c9a5e0d4c391c8695b9` |
| `scripts/test/family/test_qualification_sequence.py` | 1652 | `eb02af56b6c27047527860113df4fb6ef913ac462a40649fb6e65a0caab68164` |
| `test/family/dune` | 9151 | `f9899f09ba51755c4797e18bc436812529456d0111e363f34b1566684717a369` |
| `test/family/emit_cell_evidence.ml` | 27382 | `ea2162dafa0df4d7e4686eed4b6d440de7884dddfa4e19b7606d23942ceeb9f6` |
| `test/family/live_d123_composition_seam.ml` | 57328 | `b878f4f205eeffa07bb9b9e1e77adf81ff79fa5ea60785460beaf6ba66480783` |
| `test/family/qualification_candidate_bundle.ml` | 9927 | `ecf637cb59277e6ec585cf8cf0f0f8199754605443241d86017fc1841a770187` |
| `test/family/qualification_candidate_bundle.mli` | 1164 | `e2fec5bdecaf802011b65234436b6dfe2e8e31e14658caec55eadef518db608c` |
| `test/family/qualification_candidate_inputs.ml` | 11806 | `ed0399e050bf95f5dfe8ad386573149721f7739d4acaec12ee4c69287668d185` |
| `test/family/qualification_candidate_inputs.mli` | 764 | `8bd2d9469016dd516817a523c83d1c179d9fd5a29c7611955db887b3fcff597b` |
| `test/family/qualification_execution.ml` | 16443 | `12470c39540cade3b147e175bd1692ab3383946b687f485f28bdf030a91272e0` |
| `test/family/qualification_producer.ml` | 8160 | `21175a51f949fde33c42509cd68142ab095f54490b3ba2b34776ec60bf16cddf` |
| `test/family/qualification_producer.mli` | 1091 | `652aaa11934304251127884bff00d7a89c1bb9ae776fda5a84727757ad6b4156` |
| `test/family/qualification_source_output.ml` | 8448 | `6161d548d6e3198ed801d60fbe714766760da46f59ca12f516d6c3f101759ee7` |
| `test/family/qualification_source_output.mli` | 606 | `8c3e1c5a71ceb1b3ef3c681b7c0cbd8865ddbb968557943480d31b0a869dc59d` |
| `test/family/receipt_d3_input_test_seam.ml.inc` | 9009 | `cc5c64d51bf1fd98a3355ba4df7b51a64ac98de5e187c7369052ac162d6b6d42` |
| `test/family/test_l4_public_route_runner.ml` | 23115 | `b88cda76e5f91176b4037ffa22138b7be2b13518838aef647228ba338c77974d` |
| `test/family/test_live_d123_composition.ml` | 99283 | `5d0e6cdc90edee1fb458e65782f543304541d5c517ad8f329d68ac4a064038e4` |
| `test/family/test_qualification_candidate_inputs.ml` | 3282 | `b88abccb9869151f0952997d9b544240d8f8a0090a620cb859fe990ff949f718` |
| `test/family/test_qualification_source_output.ml` | 4423 | `2a853efabb2264e2f0eeafc13429376190850f2e940fd2d0abe80c8c30484021` |
| `test/family/test_validity_arity_pluc.ml` | 13724 | `9cd933d5e1f9c7503cfa05805a5aee48a1509e4784df8c17ff4dd14df4c1ba09` |

**Requested existing reports, contract, and supplementary controls**

| Path under `/private/tmp/cabol-completion-20260908` | Bytes | SHA256 |
|---|---:|---|
| `PRIVATE-QUALIFICATION-C074-INDEPENDENT-ASTRA-REVIEW.md` | 34828 | `e1cfd8158d19b8c217e0e70b09ac12c64a916ec7e0767ab6ec5f93945310d036` |
| `FAMILY-QUALIFICATION-NATIVE-PRODUCER-ASTRA-REPORT.md` | 12835 | `d434259a7c87664781ade32e9d9ac7b3b6bc700e9164f8f477e106d7b80b7862` |
| `family-qualification-implementation/ENVELOPE-CONTRACT.md` | 10297 | `19beaba76884985bbc52daa23788b021cccc61a929000b71da200b24dcdcb3bc` |
| `family-qualification-implementation/HANDOFF.md` | 22592 | `1ea8eb84b133c83dd916fcfce3c9fc46340d82a33499f25dce6ef5fbb39ea80b` |
| `family-qualification-implementation/native-producer-final.patch` | 61074 | `174b174f98e556f5242ab690913e836d01b0261f3e1a2aaaec1ccbd976ae5afe` |
| `family-qualification-implementation/native-producer-final-attestation.json` | 45046 | `33364b8b562471082fb21184fc77c07b55ea8dc2b11f17817dc33c21e42dfa41` |
| `check-envelope-real-component.py` | 1943 | `4f5bee52cefe5c6be10f551b5bbe118f9d570e51aa40a12fd94460b774f4e797` |
| `check-envelope-real-pairs.py` | 2887 | `865341503a8b2a4633d769a028020595d3fab1ae84289bdbd928168e70d4a924` |
| `envelope-real-paired-results.json` | 1888 | `5020c0895e1adf9ad5ecbe903cd74d755b4c41af3bfca13785d8c17ac316ee2f` |
| `envelope-real53-paired-results.json` | 1559 | `3c30a04d17e02114f0614af8f8917dc7597300984687df837310886fb7acc8c7` |

The current envelope SHA256 is `c8d11a7c1aaa0967aaf80c802d1b9ea6026ea7b6f1279131b925ed33a2c5c1eb`. The supplied source53 paired-result record names that same hash. The earlier supplied one-route paired-result record names `ec559191185eee8f7e9ef4a49c037fe4f0d7d8e66abf5e55e5259e628f19f85b`; this review re-ran the real component checks against the current pinned module instead of relying on that older result.

**Retained native binary identities read during review**

| Binary under `family-qualification-implementation` | Bytes | SHA256 |
|---|---:|---|
| `native-full40-wiring/test_private_execution.exe` | 5676856 | `6300eae7f94a919683b94e01f5ef1b68eb9610aa3b1f617921e72e964465d129` |
| `native-producer-outcomes/test_private_execution.exe` | 5695480 | `99d63ca7517f9f32d0fe6d55cc528c1b573d07df05067db80d8813441948f7f1` |
| `native-producer-identity-red/test_private_execution.exe` | 5696216 | `d2897d48cb4c06f0caa8410536d9689d6307bfde614bd81b718ecc52ef2ed37e` |
| `native-producer-identity-green/test_private_execution.exe` | 5696328 | `7348df281fc664273aa8aa767a6862ce5209c436a2310adff903abeeea600439` |
| `native-inputs/test_private_inputs.exe` | 5427672 | `78b614ab40962207c62a0b1390a3c4d9be74cd4ce9cf206249fed54069d07e00` |
| `native-source-sidecar-tests/test_source_output.exe` | 3571960 | `6dab0f358636ab1b3029e1517d000d110da187118192fe6d44c829109a0bc788` |
| `native-source-sidecar/emit_source_observations.exe` | 13301152 | `f4a74c3225a6ee343c5511283775c73fbbccef8c65faab7bdc91824dc3045985` |

**Actual selected component roots of the retained file inventory**

The component has 136 inventoried files plus its UNACCEPTED manifest. All were hashed and checked against the actual retained manifest. This is one real route, not a complete qualification candidate.

| Component file | Bytes | SHA256 |
|---|---:|---|
| `UNACCEPTED.json` | 23065 | `24cea8a22f45ac3f97225bd1be513d03a207a2918218d4cbf15709d3f4dd1196` |
| `core-provenance.json` | 831 | `8bba40d2991b768ef80ed11ca6d642fe6e9b9204aa73f5f51ee9b6447ff986ab` |
| `core-row.json` | 35705 | `b9758194a9bfbe8603f3142ea83c3572fa595d964a6f74d53a80cc4551a4c69b` |
| `execution.json` | 24372 | `8aa5185332fb9f13abb5df1fbc64b96f00952557077b58c101d52d5cb4df9549` |

**Reviewer-created evidence inventory**

Paths below are under `/private/tmp/cabol-completion-20260908/private-native-envelope-independent-evidence`. The raw mutation scripts intentionally retain their RED assertion failures. Empty stdout/stderr files are still listed so their absence of output is explicit.

| File | Bytes | SHA256 |
|---|---:|---|
| `ACTUAL-COMPONENT-CONTROLS.json` | 5843 | `19f51eaa3dce0120494c1b06ba40d8aa1e08b787911c644c978b14d49e8b3fbd` |
| `ACTUAL-COMPONENT-INVENTORY.json` | 42338 | `756cf3a9665159f1211a9f9ede1ab184790866d9e6ce3439100e01996b9985dc` |
| `ACTUAL-SOURCE53-CONTROLS.json` | 33638 | `f5ea485196b5f2c3a02d49ae9c2b024f77985d7ac78b1691f29243abb37d0926` |
| `CANONICAL-CLOSURE-CONTROL.json` | 525 | `11e0108b00ac2a9b78a2b04a4287be92f56d4cacd78a13e995527d6b066304dd` |
| `FINAL-READONLY-CHECK.json` | 9570 | `a509d5a91961623b886bf0fc24522588d03310fd34e13bab0c837406a624a9d4` |
| `INITIAL-INVENTORY.json` | 10359 | `e595468cac135ebc19e78cac5fc07f0b826a33fb524b0d61e81ad9203f3b6bbb` |
| `PROCESS-FOLLOWUP-CONTROLS.json` | 588 | `06bea732228e1541a8dcdd8b37767e55b218f431eb3f87dea0756fde6f2e10c4` |
| `PYTHON-TEST-RESULTS.json` | 2262 | `227c8e1bb091b03a89e3f0812043057d0a45add0d4a54978ce22e79bec247e27` |
| `RETAINED-NATIVE-VERIFICATION.json` | 146832 | `488faba8597f41087bbe9a4ceb6c5052f2428dc45f95cfcfe86967ad753a8d78` |
| `SOURCE-INTEGRITY.json` | 12736 | `a664ee94276bcd2bf37accd419dd94dad1f16818e4bafe25ae40ee6b13b0e6c5` |
| `SOURCE-SUITE-CORRECTION.json` | 1629 | `0b339cb6bf647d101e92bc59048735933c767c3c1dec82342f83b4b0753b23ad` |
| `check_actual_component.py` | 8562 | `148c861df53adb0627a5f3c68ca73a4d6582d4eb1f70eefff2fbabc6d586c000` |
| `check_actual_component.stderr` | 542 | `573f7e04f7e37b0f4ab6b8278bdcdc073e933dbf87f066aca07df75c0a61ff2e` |
| `check_actual_component.stdout` | 2293 | `41bcc1ea7c61a3b1a1dd3191e796f7d88dc56c0344a704ec64a25f92f39a712c` |
| `check_actual_sources.py` | 5226 | `7b789a030f56f44136ec0a1aac9258c6da44df9bc9ac307f5dc604b66e02d256` |
| `check_actual_sources.stderr` | 453 | `edb1c405043e35c660b8fa6fc8176d52e98d138eb532e8c0efd1d821b5c8edaf` |
| `check_actual_sources.stdout` | 482 | `063bfc3d7c70a9446f9db9be86171f2e9949e7e5b4e553194e4ff23fc8e19c22` |
| `check_process_followup.py` | 2002 | `e48647be96b72b548705e4a0fc022de8e6408fd83605497ae27fff568589ebf8` |
| `check_process_followup.stderr` | 398 | `405fafc6081a405b2ca37d5b4f4ce3035a8d70af76317a82629c3c1e90d06932` |
| `check_process_followup.stdout` | 369 | `0da3ab526b46eb807c49c1955701144a2c319550736bc00b06a849cd53fb84f8` |
| `report-body.md` | 42182 | `5c7c81d0695494e72b55e30e038d67b93390a70009cef1ee05ccd62e60e229bc` |
| `run_python_checks.py` | 1021 | `b581271e855d1ea80f714670dadbd0a7106399cc9ae171fa9af835d4dca3a4de` |
| `scoped.diff` | 140670 | `21cd848a51371a7de2938addecd5baf9fee27be04e93f73f809603761dd9c1f5` |
| `seal_report.py` | 4909 | `44308489f13a55f069047ff6bb0b20ff699a1e0d9e7872066ceada310df8ff0d` |
| `test_qualification_envelope.stderr` | 104 | `b95b5805bef96b568b1b2424b637003cd6f306e6312d682e4f2e4e23f635b26a` |
| `test_qualification_envelope.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `test_qualification_join.stderr` | 109 | `e0f44b1e2dff5a2fa49e3a17f427cf369e1753bd378858f4e9294c7986ebe218` |
| `test_qualification_join.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `test_qualification_preview.stderr` | 104 | `2892d2666df6ed9ac60ba57c02cf71b04c9199168aabefd30dbfd165b3d7f2cd` |
| `test_qualification_preview.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `test_qualification_sequence.stderr` | 100 | `fe008aab760eb03ccac7578e2b84665b1b50b0d7f855b17a0c7a8d039435b658` |
| `test_qualification_sequence.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `verify_retained_native.py` | 6276 | `71a1f923b2a3b8f856ba3d01598017547665c33adda5f93473313702290e9b91` |
| `verify_retained_native.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `verify_retained_native.stdout` | 487 | `eafd0a76b0dcfbfeb5c5203b967168eec63c7e181c6837606ec8444c59fc4ce4` |
| `verify_source_integrity.py` | 3254 | `6b351e45d8fac0d583e8257ca2a29faa53e554c8bf6359748c7bfb0ec0b365ec` |
| `verify_source_integrity.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `verify_source_integrity.stdout` | 1086 | `be5ac3980695b50754b352e7c8857902cd8b23dc33e7044f38309c421a0a9ea4` |

**Final source-review disposition: REQUIRES REPAIR for F1–F5. The retained controls support the bounded source findings and positive ownership/byte-preservation conclusions above. They do not validate a complete final compiler qualification bundle. Preserve this report verbatim; the final chat message is only a pointer to it.**
