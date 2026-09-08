**APPROVE — bounded private implementation repair only. No blocking source defect found in the reviewed range. R1, R2, and R3 from the independent 968 review are addressed. The preview and promotion follow-ups are suitable within their stated private, UNACCEPTED scope. Whole-producer qualification and artifact acceptance remain ungranted.**

Review date: 2026-09-08. Reviewer: this independent Astra review session; no further agents or model providers were dispatched. Exact range: `968c5a0381308788054a86ff36412b54d7f73fbc..c074563910953ca9cd130387f492e5ee89ae33b6`. Reviewed tree: `c8d66e0543d4a904b1d2a1bb2b0386e8c631d793`. Source repository: `/Users/angerman/Projects/zw3rk/cabol-family-qualification-20260908`.

The disposition covers the concrete private ownership, JSON, publisher-result, proposed-document rendering, and promotion-selection changes. It does not qualify the final compiler, any of the forty route artifacts, any source-observation sidecar, the unfinished strict envelope/checker adapter, or a full40 producer. It grants no reviewer signature, accepted ledger row, map approval, census promotion, tracked document projection, Wave 6 change, PREP_CEK qualification, provider exception, or push permission.

**1. Authority, isolation, and method**

Read the applicable root `CLAUDE.md` and `AGENTS.md` adapter from the immutable pin, the user-provided global/project instructions, and these requested documents:

- `/private/tmp/cabol-completion-20260908/PRIVATE-QUALIFICATION-968-INDEPENDENT-ASTRA-REVIEW.md`.
- `/private/tmp/cabol-completion-20260908/FAMILY-QUALIFICATION-R1-R3-ASTRA-REPAIR.md`.
- `/private/tmp/cabol-completion-20260908/family-qualification-implementation/HANDOFF.md`, including its later checkpoint sections. Earlier checkpoint statements are historical; they are not used to replace the reviewed Git pin.

The tracked inventory contains no `CONTEXT.md` or nested `CLAUDE.md`/`AGENTS.md` along the inspected paths. The root Makefile exists. No skill, architecture permission wait, or delegated worker was needed for this authorized review.

The initial author HEAD was c074. Initial status showed modified `test/family/dune` and `test/family/emit_cell_evidence.ml`, plus untracked `qualification_source_output.{ml,mli}` and its test. These active drafts were excluded. The source review used `git show`, exact-range diffs, and a clean `git archive` extracted to `/private/tmp/cabol-completion-20260908/review-private-c074/source`. The archive SHA256 is `174606ae7631308c489816c6599db63107669ef96f06e541e698fae487e968c5`.

The author continued work during this review: a later status read showed clean HEAD `ca3376fc3b9284f3d2374f28d91c5505d3bba67e`. That later commit was not reviewed. All conclusions below still refer to c074. The reviewer made no writes to the author worktree or controller/root repository. Only review files and temporary Python test outputs were created outside them. No repository test or expected result was edited.

Read all eleven changed files, the unchanged private core, the live owner and composition seam, and the relevant manifest, emitter policy hashing, checker loader/resolver/renderer, D1/D2/D3 interfaces, and R5 comparison context. Scope remained the requested local implementation review. No whole-repository review, network access, Dune, installation, native build, native test execution, compiler/evaluator run, or full40 run was performed.

The diff is eleven files, 592 insertions and 68 deletions. It has no frontend, installed public API, tracked evidence/review/overlay, generated document, SPEC, or frozen R3 source edit. Independent byte comparisons covered 28 protected paths, including the emitter, evidence implementation/interface, census/evidence/review/overlay files, and all 21 generated documents. Every compared file is identical from base to pin.

All source locations below are relative to the archived c074 tree. They must not be interpreted as references to the author's moving HEAD.

**2. Findings and exact dispositions**

| Item | Disposition | Basis and boundary |
|---|---|---|
| R1: live generation/process ownership | Addressed for the reviewed owner path | An opaque generation is formed inside `publish_one` from the actual member, publication, snapshot, retention, compiler capture, and jobs. Later export checks pair membership and distinct invocation identities. |
| R2: nonfinite JSON conversion | Addressed | `parse_float` rejects overflowing finite-syntax numbers; named nonfinite tokens and decoded-key duplicates remain rejected. Independently executed Python controls pass. |
| R3: visible completion versus publisher result | Addressed under the explicit result contract | Publication returns `Confirmed` or `Uncertain`; completion does not assert durability. Paired late-write cleanup and visible-state proofs agree with that contract. |
| a14: pure proposed document preview | Suitable as an UNACCEPTED preview | Uses explicit proposed levels, preserves manual document bytes and frozen R3, includes derived declaration fields and 21 documents, and does not load review acceptance. It is not a qualifying evidence validator. |
| ecb: exact promotion selection | Addressed | Promotion uses the validated manifest-selected path/stem/role; wrong source keys and ownership fail. FC01 ABI checks run through promotion. |
| Strict envelope, source sidecars, full40 owner integration | Unfinished and excluded | No approval of those implementations or of whole-producer qualification is inferred. |

There are no additional blocking findings from this bounded review. The limitations below are explicit limits on the evidence and on future composition; they are not claims that unfinished work has passed.

**3. R1: actual live ownership and substitution controls**

At `test/family/test_live_d123_composition.ml:365`, `publish_one` stages a route, captures the selected installed executable hash before D2 execution, executes with its actual `jobs`, retains the resulting snapshot and vector observations, composes the accepted input from that snapshot, publishes that input, and validates the resulting D3 publication. At line 412 it calls `Qualification_execution.seal_generation` while those same local values are available. The callback now receives only the resulting opaque generation.

`test/family/qualification_execution.mli:2` hides the record representation. The implementation at `qualification_execution.ml:73` stores the accepted member, D3 publication, D2 snapshot, frozen retained files, compiler path, compiler-before hash, actual jobs, and compiler invocation directories. Sealing checks the job range, compiler-hash presence, D3/member validation, and the two distinct compiler invocation directories.

Pair capture at `qualification_execution.ml:106` now compares each record's accepted fact root and generation with the corresponding `R5.Reproducible.first` or `.second`. It compares publication directory and receipt identity with the corresponding supplied publication handle. It rejects a reused retained directory, reused publication directory, or any shared compiler invocation directory between A and B. It then performs the existing route, compiler argv/hash, terminal status, logical source, artifact, diagnostic, retained-input/context, evaluator identity, and outcome checks. The private JSON carries the actual publication and compiler invocation directories as provenance.

The unchanged typed core independently derives its inputs from R5, checks the census-selected source/role/path/ID and source bytes, verifies the production route identity, and validates both D3 receipts against their own members. `qualification_candidate_bundle.ml:109` joins each execution publication directory back to the corresponding typed-core publication provenance in addition to the existing route/profile and root comparisons.

The specific previous A-for-B substitution is therefore blocked before output: an A record retains A's member identity; it cannot pass the B comparison. A/B swap and another independently sealed same-route pair also fail. Equal artifact bytes no longer provide the missing process association.

The selected test at `test_live_d123_composition.ml:2083` covers genuine A/B success; reuse A as B; swapping A/B; independently successful other-A/other-B substitution; changed expected compiler identity; repeated byte-identical capture; retained stdout, stderr, input and observation mutations; wrong publication member; wrong route and source bytes; wrong source role/path/ID; and changed receipt bytes. Existing partial-output and sentinel assertions remain in place.

The important trust boundary remains the live owner: the private sealing function takes raw fields so that the owner can create the opaque record. Its job/hash arguments are not self-authenticating attestations, and it is not a general verifier for arbitrary caller-assembled bundles. The only production-style sealing call at this pin uses the correct local values in `publish_one`; later pairing callers cannot edit the sealed record. Future full40 integration must preserve that owner boundary. In particular, it must not reconstruct records from roots, directories, or separately collected summaries. This is a composition requirement, not a new defect in the reviewed call path.

Native execution was not repeated by this reviewer. The retained generation GREEN ran at exact `64686c64828213b16634143b3ed7c847c299e83b`. Both execution module files, the sealing call, and the complete generation test body are unchanged through c074. The later differences are the writer-result change and the added writer-only test. This supports the bounded R1 source conclusion; it is not described as a c074 native rerun.

**4. R2: strict numeric parsing**

`scripts/test/family/check_family_contract_coverage.py:47` now converts each JSON float token and rejects it when `math.isfinite` is false. It retains the `parse_constant` rejection and recursive decoded-key duplicate check. Valid integer handling is unchanged. Finite numeric values remain usable; nonfinite values cannot enter through `1e999`, `-1e999`, or nested array/object occurrences.

The pinned ten-test join suite passed independently. Additional independent controls accepted finite positive/negative values, `1e100`, the largest finite example `1.7976931348623157e308`, a string containing `1e999`, and finite underflow to zero. They rejected positive and negative overflow, `NaN`, both infinities, and an escaped duplicate key inside an array. Underflow was treated as a finite value; this repair does not claim exact decimal arithmetic or impose a new integer representation.

The retained RED log shows three expected overflow failures before the fix; the GREEN log shows ten passing tests. The independent execution is stronger evidence for the current Python boundary than those author logs alone. No evidence/hash domain or stored expectation was changed.

**5. R3: truthful publication result and cleanup**

`test/family/qualification_candidate_bundle.mli:10` declares a result with `candidate_sha256` and `Confirmed | Uncertain of string`. Its contract requires callers to retain the outcome and states that `completion.json` does not assert it.

At `qualification_candidate_bundle.ml:137`, the shared I/O transaction writes and syncs candidate/provenance files, builds their file manifest, writes completion with `publication_durability = "not-asserted; consume publisher outcome"`, syncs the staging directory, and publishes with no-replace rename. After rename it closes the stage and reports parent-sync failure as `Uncertain`, preserving the visible files. Successful parent sync returns `Confirmed`. The previous postpublication exception with ineffective abort is removed.

This contract is internally consistent: completion means the candidate file set was published; filesystem durability comes from the returned publisher outcome. Identical completion bytes for Confirmed and Uncertain are intentional and truthful because those bytes explicitly make no durability claim. The code does not delete published evidence to conceal uncertainty. A later consumer must not infer Confirmed from completion-file existence or ignore the returned status.

The test-only fixture at line 184 has the distinct `cabol.family.writer-fixture/1` schema and `TEST-ONLY-NOT-EVIDENCE` candidate status. It exercises the same I/O transaction without inventing forty accepted routes or reviewer facts. Real `finish` at line 176 still requires the exact expected forty route keys.

The writer test at `test_live_d123_composition.ml:2216` asserts Confirmed on normal completion, a nonempty Uncertain reason on injected parent-sync failure, the exact three visible files at both destinations, identical candidate/provenance/completion bytes, and matching returned candidate hashes. It writes the actual two return values to `writer-outcomes.json`. Faults after candidate write and after provenance write must remove the owned staging output; the test checks the remaining directory entries and unchanged unrelated sentinel.

Independent retained-file verification found exactly `good`, `sentinel`, and `uncertain` in the writer parent. Both destination manifests match the actual file lengths and hashes. Their provenance candidate hash matches the actual candidate and both returned hashes. The sentinel still contains its original 20 bytes. The raw return record distinguishes the two durability states as claimed.

These are bounded fault-seam and retained-filesystem proofs. They do not simulate a power loss, prove storage hardware behavior, exercise every filesystem failure, or establish successful real forty-route finalization. Cleanup failure reporting exists in `abort`, but no new cleanup-failure injection is claimed here. Final producer persistence/consumption of the publisher result remains unfinished and excluded.

**6. a14 preview: exact proposed bytes before final policy measurement**

Reviewed `a14a7b1be84fb615bd637e525efcba55e3d28403` and the resulting c074 renderer. `qualification_preview.py:22` validates the manifest and selected source ownership, requires exactly forty distinct proposed route rows, checks current declared levels and proposed level/gate shape, and requires exactly 53 unique source paths with matching current source roots and Boolean location-summary fields.

The observation summary is explicitly descriptive input. It does not authenticate a compiler run or independently certify outcomes, artifacts, roots, or reviewer status. Accepting neutral source-summary fixtures for rendering is therefore not acceptance of fabricated evidence. The user-facing invocation requires real observations for an actual proposal, while final machine-evidence validation remains separate.

The renderer copies the manifest and changes only implementation declaration slots `[4:6]` and cell declaration slots `[2:4]`. Cell levels and gates use the existing minimum-level and primary-owner rules. It passes explicit promotion and observation inputs into the renderers; the default checker calls continue to obtain their own evidence-derived inputs. Tests prove explicit/default render equivalence and fail if the preview reaches `promotion_rows`, `load_evidence`, or `load_accepted_roots`.

The returned file set contains one census manifest plus 21 documents: four family overview documents, sixteen FC00–FC07 SPEC/STATUS documents, and the family coverage report. The 20 documents with generated blocks preserve their surrounding manual bytes. The report uses the existing full-report renderer. The code validates the frozen R3 block and records the full R3 source hash; it does not rewrite R3.

Scratch writing at `qualification_preview.py:89` reserves a new temporary destination, rejects existing output and checkout/publication ancestry, writes files exclusively, records exact byte lengths and SHA256 values, and writes `UNACCEPTED.json` last. The Python controls exercised repeatability, exact sets, stale/borrowed/duplicate source rejection, cell minimum, source/document preservation, full file hashes, and destination exclusivity. No real document proposal was produced or approved by this reviewer.

Whole-SPEC hash scope is preserved. The unchanged emitter at `test/family/emit_cell_evidence.ml:503` hashes the entire SPEC text with the existing `cabol.family.policy` domain. It does not omit the generated block. An independent in-memory all-L4 renderer fixture changed all eight full-SPEC policy roots when the generated block changed, while preserving all manual bytes. That is the expected sequencing constraint: freeze the exact proposed SPEC/document/declaration bytes first, then measure final policy evidence against those bytes. Preliminary observations hashed against current tracked SPECs cannot supply final policy roots after a changed preview.

The renderer itself neither enforces the later measurement sequence nor validates final policy sidecars; that orchestration is expressly unfinished. No policy-root rebasing, normalization, hash-scope narrowing, fake accepted reviewer row, or tracked projection was introduced by this slice. Proposed document text remains unaccepted even where it previews a future L4 boundary.

**7. ecb promotion and the 52/53/40 distinction**

Reviewed `ecb0b7027e1f1223fec561acdf0b880de791eacb` and resulting c074 promotion. `check_family_contract_coverage.py:1947` now obtains `publication_source_bindings(manifest)`, the same validated resolver used for the private publication join. That resolver checks declared identities, source topology and ownership, selects the sole source or `action-dispatch` binding, and requires distinct selected review keys.

Promotion first requires exactly one observation for each implementation-bound policy/language/path. For each route it then selects by the resolver's exact policy/language/path and rejects a machine variant different from the selected path stem. It uses that selected stem for review and expectation lookup. Unused-source notes derive from the same selected review-key set. Legacy support selectors and caps remain present for their existing uses; they no longer independently choose the main promotion source.

The pinned tests exercise FC01 claim, port, and refund through actual promotion, with frozen vesting-claim/vesting-refund ABI sets. Positives reach L3 with publication facts missing; missing, duplicate, wrong-action, and wrong-outcome ABI cases stay at L2. Wrong manifest role is rejected. These in-memory test review fixtures are not stored or offered as real approval.

An additional independent structural probe used an empty accepted-root map and a visibly neutral level stub solely to record selected calls. It confirmed forty exact selected review keys and thirteen unused-source notes. Wrong selected source key, borrowing a support source path, duplicate selected path, wrong language, and wrong manifest role all failed. This probe validates selection and rejection paths; it is not a semantic or L4 qualification run.

Independent inventory at c074:

| Quantity | Verified value |
|---|---:|
| Total census source rows | 153 |
| Distinct implementation-bound paths | 52 |
| Machine observation records / distinct observed paths | 53 / 53 |
| Selected public routes / distinct selected review keys | 40 / 40 |
| Observed source paths not selected for route publication | 13 |

All 52 bound paths are observed. The one measured but unbound path is `examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog`. Keep its observation without attaching a selected route's publication facts. There are not 53 selected routes or 53 implementation bindings. This review did not re-evaluate or reclassify the preliminary 53-source run's semantic outcomes.

**8. Retained native proof verification — not reviewer execution**

For each of the four native proof directories, independently compared all eleven copied source files with both the build JSON hash map and the exact stated Git pin. All 44 comparisons passed. Independently hashed each current native executable and matched its recorded preflight hash. Independently checked the cached closure marker, all four cached frontend executable hashes, the fail-only Dune sentinel, and the build/run result records. These are source/copy/binary/record consistency checks; they are not independent native rebuilds, runtime executions, or cryptographic attestations of process history.

| Retained control | Source pin | Recorded result | Scope |
|---|---|---|---|
| `native-generation-red` | `3a8ee81117d43af6be6631c5cf24500181bb5624` | exit 1; 33.754739416 s; 1 failure, 0 errors, 32 skipped, 0 timeouts | Expected A-for-B assertion failure |
| `native-generation-green` | `64686c64828213b16634143b3ed7c847c299e83b` | exit 0; 38.326795375 s; 1 selected pass, 32 skipped | Real Karda FC00 A/B and independent other pair, substitution/identity controls |
| `native-durability-red` | `5a1fa75322510204edfe8e9b27736f11c824eb2b` | exit 1; 4.276652500 s; 1 error, 33 skipped, 0 timeouts | Expected old postpublication exception |
| `native-durability-green` | `c074563910953ca9cd130387f492e5ee89ae33b6` | exit 0; 2.402411083 s; 1 selected pass, 33 skipped | Writer filesystem fixture and actual paired return records |

The exact source counts matching c074 are respectively 6/11, 8/11, 9/11, and 11/11. The generation GREEN contains the unchanged R1 logic/test but predates R3. The exact c074 binary contains all current private modules but executed only the selected writer case. Do not combine those statements into a claim that every c074 native case was executed.

All retained native runs used cwd `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908` and a cached compiler closure with source commit `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, tree `84cf97a513a573659c9984374b7222fec62e70e6`. The marker SHA256 is `72459446cf8b0b1df38d20cd42548d2865e083b232babfe88ca32d569dac1179`. This old closure is useful for bounded private implementation controls. It does not qualify the controller's repaired final compiler composition mentioned in the handoff.

The generation GREEN retained root is `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-928139.tmp`. Independently verified all 38 listed files in each of A, B, other-A and other-B: 152 length/SHA256 matches. Each receipt contains nine vectors and the Karda FC00 route. The four receipts have distinct generation and fact roots. Four retained observation directories record eight distinct compiler invocation directories. Their raw file hashes are recorded in `INDEPENDENT-CONTROLS.json`.

This disk inspection does not recreate opaque in-memory handles or independently rerun D3 validation/R5 sealing. Because valid generations intentionally have matching artifact bytes, byte equality alone must not be used to infer which retained directory belongs to which member. The association is established by the reviewed live owner and exercised by the recorded native test.

The writer GREEN retained root is `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-86b7e2.tmp`. Its actual candidate hash is `5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3`; provenance hash `a5841bee833cb943555d0616ab916a201dc755f00f03b35adad93b56904134bb`; completion hash `1b8ea439d3de768702c47738658556e873eb1569fd6c7dcde17a81a3672af759`. Both destinations match these values. `retained-writer-states.json` recomputes to `6e321cec82a361c19c974eeabccedbcd8dbb0575edb1cdab10f2bea29d3fd354`, matching the repair report. The sentinel SHA256 is `aaaeb4ac066300057e738fbedce7e6b3a87721140d2501a05d63a8342047d245`.

**9. Commands, outcomes, and execution limits**

Reviewer-executed source/inventory commands included:

```text
git status --short
git rev-parse HEAD
git log --oneline --no-decorate 968c5a0381308788054a86ff36412b54d7f73fbc..c074563910953ca9cd130387f492e5ee89ae33b6
git ls-tree -r --name-only c074563910953ca9cd130387f492e5ee89ae33b6
git diff --stat 968c5a0381308788054a86ff36412b54d7f73fbc..c074563910953ca9cd130387f492e5ee89ae33b6
git diff --name-only 968c5a0381308788054a86ff36412b54d7f73fbc..c074563910953ca9cd130387f492e5ee89ae33b6
git diff --check 968c5a0381308788054a86ff36412b54d7f73fbc..c074563910953ca9cd130387f492e5ee89ae33b6
git rev-parse c074563910953ca9cd130387f492e5ee89ae33b6^{tree}
git archive --format=tar c074563910953ca9cd130387f492e5ee89ae33b6
git show <exact-pin>:<reviewed-path>
git diff 968c5a038..c07456391 -- <scoped-paths>
git diff 64686c648..c07456391 -- test/family/test_live_d123_composition.ml test/family/qualification_execution.ml test/family/qualification_candidate_bundle.ml
```

The exact-range whitespace check exited 0. Archive extraction used bounded Python local file I/O. Routine reads used `rg`, `cat`, `sed`, and `nl`. One incidental `git log -1 --format='%H %s'` was issued with the archive as cwd and returned exit 128 because the archive has no `.git`; preceding file reads in that command completed. It had no effect on the review or filesystem. Pin resolution and diffs used the actual repository.

Reviewer-executed Python commands from the archived source:

```text
python3 -B scripts/test/family/test_qualification_join.py
python3 -B scripts/test/family/test_qualification_preview.py
python3 -B /private/tmp/cabol-completion-20260908/review-private-c074/verify_retained.py
python3 -B /private/tmp/cabol-completion-20260908/review-private-c074/verify_controls.py
```

The two test commands were each wrapped in `subprocess.run(..., timeout=30)` with a 40-second wrapper alarm. Interpreter: `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12`. The join suite exited 0: ten tests, 5.993 seconds reported by unittest, 6.461 seconds wrapper elapsed. The preview suite exited 0: six tests, 3.437 seconds reported by unittest, 3.844 seconds wrapper elapsed. Their exact argv/cwd/results/stdout/stderr are retained next to this report's evidence scripts. The two verification scripts exited 0 under their 60-second and 40-second alarms. They performed only Python logic, hashing, and read-only Git operations.

The following native commands are retained author/controller executions, not reviewer executions:

```text
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-generation-red/test_private_execution.exe -runner sequential -only-test 'live-d123-composition:32:private candidate exports exact accepted pair'
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-generation-green/test_private_execution.exe -runner sequential -only-test 'live-d123-composition:32:private candidate exports exact accepted pair'
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-durability-red/test_private_execution.exe -runner sequential -only-test 'live-d123-composition:33:private candidate finalization outcomes'
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-durability-green/test_private_execution.exe -runner sequential -only-test 'live-d123-composition:33:private candidate finalization outcomes'
```

Their bounded build argv, complete source hash maps, run-start/result records and stream hashes are retained in `RETAINED-PROOF-VERIFICATION.json`; the common build was `timeout 120 ocamlfind ocamlopt -package cabol.family_driver,cabol.family_evidence,cabol.backend,cabol.common,cabol.uplc,yojson,unix,ounit2 -linkpkg -o test_private_execution.exe` followed by the eleven named private source/interface inputs listed in each recorded argv.

Dune, broad Make self-tests, compiler/native rebuilds and live evaluator tests were intentionally skipped under the user's review constraints. No newly found source defect requires a native reproducer. The smallest scheduled native follow-up for final composition is the generation case 32 and writer case 33 against the next exact integrated producer/compiler source, before any full40 gate. The strict envelope and sidecar implementation need their own bounded review and controls before that composition can be qualified.

**10. Remaining composition and acceptance gates**

The following work remains outside this approval: a closed final private envelope and checker adapter; exact same-compile source/pretty-UPLC and policy sidecars for all 53 observations; binding the final producer to the repaired compiler closure; full40 live owner/export integration; successful complete real output and strict final file/provenance validation; preserving and consuming publisher durability results; and deterministic frozen-preview-to-final-policy sequencing.

Later artifact review must cover the exact candidate/provenance hashes, the exact forty route/source/root set, derived declaration fields, and all 21 generated document bytes. Source approval cannot create accepted reviewer rows or authorize their projection. Preliminary source observations and selected fixture results must remain labeled with their actual producing closure and scope.

**Final disposition: APPROVE the bounded c074 private repair and preview/promotion slices. No blocking findings in this scope. Do not treat this as whole-producer qualification, permission for full40 execution, or artifact acceptance.**

**11. Exact source and evidence identities**

The following tables are generated from independently read bytes. Complete protected-path hashes, source/blob identities, build/run records and retained file details remain in the named review evidence files. The full unchanged R3 authority SHA256 is `48c9102bfea1556b8ee909c33721f51a07991b7695def2843164a21c912b10cd`.

| Pinned changed path | SHA256 |
|---|---|
| `Makefile` | `13dd7c1f84b64dba766d213944f72550b428b13a551d960aa6dfc31560184a2a` |
| `USAGE.md` | `82758e8b57384f1b3551e26c836f76c00e5b3cc4cf68d631f8442280709c5188` |
| `scripts/test/family/check_family_contract_coverage.py` | `a0c11ba031a8871e314553a5118c6d47162504095aced2e48fadcd61a6b9c794` |
| `scripts/test/family/qualification_preview.py` | `d91919948b6a2e8328a0fd10fa66d851261bd6f62279310fdec97ec4794e8a59` |
| `scripts/test/family/test_qualification_join.py` | `83601cc1fc757532ebbb17b8007a74b70b0561f267529c7446fc3098447e3a44` |
| `scripts/test/family/test_qualification_preview.py` | `39bd9bced89708c73c2828e4f98637c42b380096a04013e75f487660ee7dfcb7` |
| `test/family/qualification_candidate_bundle.ml` | `61099d80b12c4b64e7a7b5b1ed6ef911c828d7242a1de10528b29a2f6f5803e7` |
| `test/family/qualification_candidate_bundle.mli` | `a0d5b2bd6e30a933f8c49ffc92cbf5eb02a322b974f84a801549d87589358820` |
| `test/family/qualification_execution.ml` | `89b98cf21908b31474c7aec8cce8131dad9caa1ee5725b99800b43c1c01245c0` |
| `test/family/qualification_execution.mli` | `69ee67bb31789c2937f1eabc40c69f2254bdc321fc78e0bec7c7c1e1048bc8ec` |
| `test/family/test_live_d123_composition.ml` | `0b045c79af43d1763b716f34dda830e8e1ca9a53963ec885ab40273d6b233258` |

| Native binary | SHA256 |
|---|---|
| `native-durability-green/test_private_execution.exe` | `74044281f57238f8e56baf3e81bbee1623edd50dc5f24524bf458b17647eca24` |
| `native-durability-red/test_private_execution.exe` | `f50f52e18a95e73d5ba2b1caffa9068a0026e015b0521cce8936fdae817fc105` |
| `native-generation-green/test_private_execution.exe` | `fefd6b4fd539aec7e0eaad2117b937e8e4272a648768cb4fc5d65fe6f4916b33` |
| `native-generation-red/test_private_execution.exe` | `04bd3d11aa5ea6dd457b9cb3fa82b3270237bb466769c9be4ced11e5e947a028` |

| Review evidence file | SHA256 |
|---|---|
| `review-private-c074/RETAINED-PROOF-VERIFICATION.json` | `8bb474e6bf6b539292798f517600f5bd0bfd1c3d8683c243959902ec957a9a8b` |
| `review-private-c074/INDEPENDENT-CONTROLS.json` | `2fa2f89b8cf8f59ad0afdc7c46178f6091db6e59474270b132b7e1dd65ebe111` |
| `review-private-c074/verify_retained.py` | `fe5d6f62cf86f1f35c318a9dd476abe1c21d30c1752d1f6029b144a040e97a70` |
| `review-private-c074/verify_controls.py` | `a5eb67bccb179af7a0be71bb781f63dbc24350691b432675b39d8a3408b1453f` |
| `review-private-c074/test_qualification_join.json` | `677ed0f61d37025f4275d7c309b66c0ad22b51081c958e60fe2e5df274183dfb` |
| `review-private-c074/test_qualification_join.stdout` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `review-private-c074/test_qualification_join.stderr` | `752fab0457ce16e83d8aced71795797f6e567501f32d8dfd44ad0c9fcc287e33` |
| `review-private-c074/test_qualification_preview.json` | `e54d7744e22aa46b600ea28258f5c9783db8b8d931af45036dd956886a840e14` |
| `review-private-c074/test_qualification_preview.stdout` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `review-private-c074/test_qualification_preview.stderr` | `d8f76759d5a662ac1e7de7e9b732e7b9cfa2a897995917a79d7c8731c7b55370` |

| Requested authority/context file | SHA256 at verification |
|---|---|
| `FAMILY-QUALIFICATION-R1-R3-ASTRA-REPAIR.md` | `1f4f6e5aa62aa4c9d3570809c53dd918eb3282c4a3bee66c0b6a8b052d43da76` |
| `PRIVATE-QUALIFICATION-968-INDEPENDENT-ASTRA-REVIEW.md` | `c872d24b15839b8c4b1ad13ffe3533398ddbbd6eb27aed5ecd37c1a7fd2420a5` |
| `family-qualification-implementation/HANDOFF.md` | `a36b0a4c94f73dea0e474cebd49606a0c6f1252935b2ea7c24f4a1f240dffa8f` |

Exact commits in the reviewed range, newest first:

```text
c074563910953ca9cd130387f492e5ee89ae33b6 test(family): retain paired candidate durability outcomes
e6cb2bb9c17eb635648d2251e9c767030b4a4801 fix(family): report published candidates with explicit durability uncertainty
5a1fa75322510204edfe8e9b27736f11c824eb2b test(family): characterize late candidate publication and sync failures
64686c64828213b16634143b3ed7c847c299e83b fix(family): bind process captures to opaque live generation ownership
3a8ee81117d43af6be6631c5cf24500181bb5624 test(family): reject reuse of one live generation as an R5 pair
6c67fe02d9981d3b3b7a36d0d51ed068cf4cd1f0 fix(family): reject nonfinite results of JSON float conversion
9dd925a0b561907174d2317fcd314ab14d6f69b0 test(family): reject overflowed JSON numbers at private evidence boundary
ecb0b7027e1f1223fec561acdf0b880de791eacb fix(family): derive promotion from validated manifest source ownership
5971b4520446328beb865cb6218a7c377759bcf7 test(family): check manifest roles and FC01 ABI through promotion
a14a7b1be84fb615bd637e525efcba55e3d28403 feat(family): freeze unaccepted document previews without review projection
b120dae5746348784049ba4ab0859b4a21b34f85 test(family): require pure unaccepted qualification document previews
```

This standalone report is the detailed review record. Preserve its bytes separately from the final response; the final response is not a replacement report.
