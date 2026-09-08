# Independent Astra review of the final private-envelope delta

**Disposition: PASS for this source delta. No blocking correctness defect found.** This is a scoped source/correctness disposition, not artifact acceptance, final compiler qualification, or a disposition on the concurrently reviewed cfb F1–F5 repair. No source was edited, no native build or native test was launched, no subagent was started, and nothing was pushed.

## Exact scope and identity

Reviewed in `/Users/angerman/Projects/zw3rk/cabol-final-qualified-composition-20260908` on 2026-09-08:

- Base: `cfb528fdbc6dc8be75da932de05c249180998c7f`, tree `5eb0eb691271d161f25704f93f1158cef898b405`.
- Head: `ee9174a696f971f443f801793c2d3b473963e44b`, tree `680dd1a38e90762b8691706c502b6c0ee83b8d8a`.
- Exact range: `cfb528fdbc6dc8be75da932de05c249180998c7f..ee9174a696f971f443f801793c2d3b473963e44b`.
- Four files, 53 insertions and one deletion. HEAD remained at the reviewed pin; working-tree status was empty before and after the review.
- `git diff --no-ext-diff --full-index <base> <head>` is retained as `private-envelope-final-delta-independent-evidence/reviewed-delta.patch`; SHA256 `c657a642f0bf0bdf388daf7f10639a49c050b2a3b6d5ed1f6d717cead6650ef7`.

| File | Head SHA256 |
|---|---|
| `scripts/test/family/qualification_envelope.py` | `0585db2b26a49f927ff96074e9a6cfcb2a01dbaebc3fd28b5e3a75a6ce146f76` |
| `scripts/test/family/test_qualification_envelope.py` | `1526573e92676d9accca81d68cae1783f5c7c4329279cc6442ba102962d7c534` |
| `test/family/qualification_producer.ml` | `1107bc4375bbc9f2d712099be340a93c39e7a7637536d7eab91fa2ed5d0f8cee` |
| `test/family/test_qualification_source_output.ml` | `8fc1d9b197cf1650e6255d421b4e24d018e0b162679dbf2427f2519ec3af145d` |

Both supplied final patches are byte-identical to the corresponding file-restricted default Git diffs in this composition. Native patch SHA256: `0d9c276746e1296e3e32443f041e0e38439470868b9311c1a5632a01ca6fa75e`. Python patch SHA256: `5f7bbd040b7feb5274c5ac3bcc97ad2878593ebcadede7531630ae4a899b29fa`. Copies are in the evidence directory. `pins.json` records byte counts, Git blob IDs, trees, and these comparisons.

Read the user-supplied global/project instructions and the applicable root `AGENTS.md` / `CLAUDE.md`. Checked ancestor and working-path locations; no applicable `CONTEXT.md` or deeper `AGENTS.md` was found for these files. Honored the direct Astra-only override, the no-additional-agents instruction, serialized native scheduling, and the read-only source scope. Read the author handoff `PRIVATE-NATIVE-ENVELOPE-F1-F5-ASTRA-REPAIR.md` and relevant attestation/native evidence. Did not repeat the concurrent main F1–F5 review or load its entire historical logs.

The author attestation `private-envelope-repair/REPAIR-ATTESTATION.json` was copied into this review's evidence. Its independently computed SHA256 is `b44039773ab0864db64dccdafd842ed65e92a4919985416b3ea20403f4fe3fcc`.

## Source and join assessment

**Original manifest association — correct within the retained-owner trust boundary.** `qualification_envelope.py:312–315` requires an absolute directory and reads `UNACCEPTED.json` through `read_regular`. It compares raw bytes, without JSON normalization. The existing reader rejects missing files, terminal symlinks, nonregular files, hardlinks, ownership mismatch, and identity changes during the read.

The three calls at lines 864–868 correctly pair the producer's source-observation directory with the copied source manifest, the bound-document directory with the copied bound manifest, and the frozen-document directory with the copied frozen manifest. Existing descriptor/hash checks bind the referenced copied payloads. Existing preview checks bind the frozen manifest hash recorded by the source run, the bound observations digest, the common document inventory and bytes, and pure preview rendering. The new association therefore closes the missing link from copied manifest metadata—including the actual generic-vector table—to each retained original manifest. No directory/descriptor pair is omitted or crossed in this delta.

The new unit test has an exact-byte positive and rewritten/missing negatives. Independent controls also rejected a relative directory, terminal symlink, and hardlink. This establishes the reader boundary; it is not a new authentication scheme for originals supplied or rewritten by an arbitrary party.

**R5 A/B joins — complete for the represented semantics.** Compared the added block at lines 612–638 with public `Reproducibility_r5_internal` in `src/family_evidence/cabol_family_evidence.ml:3321–3563`, and followed the existing per-generation joins needed to interpret that block.

- Distinct generation SHA identities are required. Existing code separately hashes each recorded generation string and joins it to its original D3 generation.
- Source, invalid source, pretty UPLC, compact UPLC, source map, fingerprint, and optional blueprint compare logical paths and exact payload bytes. Optional absence must agree. Exact bytes imply equal lengths and digests under the existing descriptor verification. Diagnostic code/span equality is retained through the whole diagnostic object.
- The vector sets require unique IDs and equal membership. Input and context payload descriptors reduce to their exact bytes. Expected/actual outcomes, tool name/version, all cost fields, all three serialization records, their tool states, availability, lengths, hashes, reasons, and available byte payloads remain in the comparison.
- Only the generation-dependent vector/R4 roots and copy-descriptor filenames are excluded. Purpose and route profile are not omitted semantically: existing per-generation D3 checks join both generations to the same route purpose/profile and require supported R3 tool state. Source route identity is likewise joined through the one profile transcript and both D3 identities.
- Descriptor dictionaries have an exact closed shape, and their bytes/hash/length have already been validated at the full entry point. Replacing them with bytes in this comparison does not silently discard unchecked descriptor facts.

The copied vector list is joined by ID, so copied list reordering is accepted. This is appropriate for semantic comparison of the exported copies; it does not assert that the public native complete-set canonical-order requirement was changed. Original native/D3 ownership remains the authority for that property. Generation-specific publication roots, receipts, process paths, and vector roots are not expected to be equal across independent runs; their existing individual joins remain in force.

An independent negative changed only B's compact artifact logical path. The exact cfb base accepted that component; ee rejected it at the new R5 artifact check. This demonstrates a real missing join closed by this delta, without repeating the earlier F1–F5 mutation campaign. Genuine A/B evidence passed before and after all mutations. Renaming B's copied payload descriptors while preserving their bytes also passed, which checks the intended exclusion of copy filenames.

**Native fixture relevance — improved without changing production behavior.** The new `Bundle.add_inputs` call in `Qualification_producer.For_test.abort_fixture` executes only when `publish` is false. It writes owned, explicitly non-evidence bytes through the actual bundle writer before the injected report failure. `Bundle.abort` must now unlink a registered file before it can remove the staging directory. The existing finalization test compares the complete parent inventory, checks caller failure and both sibling outcome states, and preserves the unrelated sentinel. Thus it now exercises cleanup of nonempty staging, rather than only cleanup of an empty directory. Published confirmed/uncertain paths remain outside the added branch.

The duplicate-ID correction retains twelve entries: IDs 0, 0, 2 through 11. It now reaches the distinct-ID check instead of failing the eleven-entry cardinality check. The same native test has a valid twelve-vector positive and wrong/missing/duplicate observation negatives. It remains a neutral test fixture, not historical evidence.

## Commands and results

All new review evidence is under `/private/tmp/cabol-completion-20260908/private-envelope-final-delta-independent-evidence`.

1. `git diff --stat <base> <head>`, `git diff --name-only <base> <head>`, `git diff --no-ext-diff --full-index <base> <head>`, `git rev-parse HEAD`, and `git status --short`: requested range and clean pin confirmed. `git diff --check <base> <head>` exited 0.
2. `make test-family-qualification-envelope`: exit 0, **14 tests passed**. The target runs `timeout 120 python3 -B scripts/test/family/test_qualification_envelope.py`; the review also bounded the subprocess at 130 seconds. Raw streams and invocation/result metadata are retained in `unit.*` and `unit-result.json`.
3. `python3 -B /private/tmp/cabol-completion-20260908/private-envelope-final-delta-independent-evidence/delta_controls.py`: exit 0, bounded by `signal.alarm(120)`. **71 recorded controls: 67 expected rejections and four passing controls**, plus unchanged real-component checks before and after. The script reused only the author's retained-component loader and defined its own delta-focused mutations. It imports the ee module from this worktree. It does not modify original evidence or produce a candidate. Results are in `delta-controls.json`, SHA256 `30bd40441201553c0bbba4bec5cf799e4a463d8577a28980f638dad39be94e35`. An initial launch had a reviewer-script `PosixPath` NameError before loading the component; that script setup error was corrected before the successful run and was not a product failure.
4. `python3 -B /private/tmp/cabol-completion-20260908/private-envelope-final-delta-independent-evidence/verify_retained.py`: exit 0, bounded by `signal.alarm(120)`. **All 19 retained `.ml`/`.mli` source copies matched this worktree**, including both changed native files and their relevant test dependencies. Both retained binary hashes matched their run metadata. Retained build/run metadata and stream hashes matched the author's attestation. All **25 retained writer file hashes**, exact top-level inventory, recorded outcomes, and sentinel bytes matched. Results are in `retained-verification.json`; relevant raw records are copied under `retained/`.
5. An AST comparison confirmed `validate_evaluator_result` unchanged between the exact pins. A file-restricted Git diff confirmed the public R3 implementation/interface and public Python law unchanged. Results and final clean HEAD/status are in `final-checks.json`.

Retained native runs were inspected, **not rerun**:

- `timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/private-envelope-repair/native-source-final/test_source_output.exe -runner sequential`: recorded exit 0, **4/4 tests**, 1.4756008749827743 seconds of wrapper time. Binary SHA256 `7c575540a6e5d1c1aef452618e102b966c0bf59231a9eebded8b8489095b4267`.
- `timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/private-envelope-repair/native-abort-final/test_private_execution.exe -runner sequential -only-test 'live-d123-composition:33:private candidate finalization outcomes'`: recorded exit 0, **one selected test passed, 33 skipped**, 2.584832875058055 seconds of wrapper time. Binary SHA256 `1d180d7ed7610a533c8c0d96cc1367219fc09b9d005fca9fee85477c8e6b9030`.

Both used the historical `cabol-four-language-final-20260908` cwd and installed libraries; the selected run records historical compiler commit `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, tree `84cf97a513a573659c9984374b7222fec62e70e6`. The copied test sources match ee, but that is not an ee compiler-closure build. Exact bounded `ocamlfind ocamlopt` build argv and exit-0 results remain in the copied build JSON.

Retained writer directory: `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-94c62b.tmp/writer`. There is no owned staging residue. Normal abort is `FAILED-INCOMPLETE`; injected report failure retains `RUNNING-UNACCEPTED` with caller failure. Published confirmed/uncertain fixture bytes remain present, and `sentinel` remains `unrelated user bytes`. Their presence is fixture evidence only.

## Limits and disposition boundary

There are no source findings requiring a change in this four-file delta. The committed suite adds direct manifest tests; the new broad A/B negative coverage from this review is retained privately, not added to repository tests. That limits durable regression coverage but does not invalidate the observed joins.

No complete forty-route envelope was available or fabricated for this review. The dynamic A/B controls use one genuine historical retained component plus the genuine retained source observation; neutral helper and mutation values are explicitly test-only. Original manifest call-site wiring and the full-entry descriptor/preview association were checked in source, not demonstrated by a new full-envelope run. Available-serialization production behavior is supported by the recursive comparison and descriptor rules; these controls do not establish every real serialization/tool-state combination across all routes.

This review relies on unchanged retained originals and their recorded live-owner/build/run provenance. File hashes and byte equality do not independently prove execution, source-to-binary compilation, native opaque membership, race freedom against arbitrary concurrent rewrites, or authenticity of a wholly substituted original evidence tree. No such stronger claim is made.

Exact complete-Unit semantics and the public R3 law are unchanged. No reviewer rows, acceptance files, overlays, final candidate, or accepted artifacts were created. The concurrent cfb source review and the controller's separately scheduled final current-root qualification remain separate gates. The next envelope-level check, once its real complete candidate exists, is the existing bounded `make check-family-qualification-envelope` with explicit candidate/commit/tree inputs. It was skipped here because this task authorizes the delta review and retained evidence inspection, not a new full native campaign.
