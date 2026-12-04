# Private qualification native producer and runner — source-review handoff

Status: implementation complete for independent source review; no final candidate qualified or accepted.

Exact clean tip: `24a91c2dc8cfbe8b41a2f3dc52bdd339de59c9cc` in `/Users/angerman/Projects/zw3rk/cabol-family-qualification-20260908`. Follow-up range is `ca3376fc3b9284f3d2374f28d91c5505d3bba67e..24a91c2dc8cfbe8b41a2f3dc52bdd339de59c9cc`. Raw diff SHA256 `174b174f98e556f5242ab690913e836d01b0261f3e1a2aaaec1ccbd976ae5afe` is retained at `family-qualification-implementation/native-producer-final.patch` beside this report. Machine attestation is `family-qualification-implementation/native-producer-final-attestation.json`; it includes copied source hashes, exact compiler and execution argv, binary hashes, results and timings.

This follows the independently approved c074 R1–R3 repair and ca337 same-compile sidecar. The controller owns `qualification_envelope.py`, its tests and Make/USAGE wiring in a separate worktree. No changes here overlap those files. The stable private format is `family-qualification-implementation/ENVELOPE-CONTRACT.md`. Inputs and outputs remain UNACCEPTED; provenance remains unsigned. Existing public five-field L4 schema is unchanged. There are no fabricated accepted inputs, root-only accepted reconstruction, reviewer rows or verdicts.

## Source scope

17 changed files, 786 insertions/19 deletions. All changes are under `test/family` and `scripts/test/family`. No `src`, `examples`, tracked census, machine evidence or frozen semantic cases changed. This preserves the entire R3 authority, policy/vector block, source/API/artifact bytes and existing assertions. Existing `build_isolated_closure` archive/install/marker implementation is unchanged.

- `4088ff591`: sidecar start captures the exact frozen-preview manifest path/hash; finish checks it again and emits mandatory `policy_preview` (`null` for preliminary emission). All source/SPEC/UPLC payloads still come from the same compile and all reference records from the same evaluator call.
- `9014305df`: default-off `CABOL_QUALIFICATION_TIMING=1` instrumentation around executable hashing and retained freeze/validation. No identity check removed, cached, or weakened.
- `140106a4d`: private native inputs capture, live full40 opt-in, publisher outcome and actual selected component output. The bundle gains only a private input-payload copy operation before any route rows. Inputs retain actual census/frozen cases, all160 sidecar payloads and both preview manifests/all22 proposed files. Source/SPEC/pretty bytes and producers are checked. Every selected candidate source and both accepted pretty UPLC payloads must equal the same-compile sidecar bytes.
- `098e8f2f8`: producer caller durability controls and compiler identity RED. Also adds the private `--describe-qualification-closure` mode, which calls the unchanged real archive/install owner and describes its exact result. Canonicalizes the existing TMPDIR alias only at private input/provenance boundaries.
- `b8838e339`: uses existing `Route.language_id` to select the compiler hash. Concrete RED arose because actual route display text is `Karda` while the compiler inventory key is `karda`. Also compares bytes copied into the candidate with the bytes just validated against descriptors, rejecting intervening source/preview payload changes.
- `24a91c2dc`: explicit runner sequence and two pure controls. No broad execution performed.

The full40 owner now optionally retains `(bundle, actual D3 publication, opaque generation)` from each actual `publish_one`. The original R5 seal is followed by Core/Execution capture and private input binding, then Bundle.add. All80 compiler cases/568 vectors per generation and existing mismatch/workspace checks remain. Producer finalization occurs only after the original exact40 assertions pass. Every candidate includes all40 real routes. Optional second output uses exactly the same held Core/Execution objects, avoiding a second40 run while checking candidate/provenance byte identity.

Only full40 calls `Qualification_producer.from_environment`. All five export variables are required together and KEEP_OUTPUTS=1 is mandatory. Other D123 test cases do not consume candidate destinations. Missing/stale inputs, duplicate destinations, existing outputs, source/pretty mismatch and changed native binaries reject. Actual D3 and raw execution directories remain retained for independent inspection.

Publisher outcome is a sibling file, outside immutable candidate inventory. It begins RUNNING-UNACCEPTED before live route execution. Prepublication cleanup records FAILED-INCOMPLETE and removes only owned staging files. A returned `Confirmed` or `Uncertain reason` is printed and written with actual candidate/provenance SHA256s. Uncertain output survives and the caller raises an explicit uncertainty failure after recording it. Completion.json itself does not attest durability. If publisher writing fails after publication, the caller fails and preserves the published directory; it does not delete evidence or silently return success.

## Exact verification and retained results

All native checks below used copied source and the previously attested f7 installed libraries/cache. These are implementation controls only. The final repaired compiler source composition was NOT built or evaluated here. Native executions used timeout120, sequential OUnit, exact f7 checkout/cache marker/four CLI hash preflight, KEEP_OUTPUTS=1 and the fail-only Dune sentinel. No Dune/full install/full40 ran during this slice.

Commands are reproducible scripts under `/private/tmp/cabol-completion-20260908/family-qualification-implementation/`; their build JSONs contain full ocamlfind/ocamlopt argv and every copied source hash.

1. `python3 .../build_source_sidecar_tests.py`, then `timeout 120 .../native-source-sidecar-tests/test_source_output.exe -runner sequential`: exit0, 3/3. Includes valid/stale frozen-manifest binding, original policy/default controls and exclusive/incomplete output controls. Raw `binding-run.*` retained.
2. `python3 .../build_inputs.py .../native-inputs`, then `timeout 120 .../native-inputs/test_private_inputs.exe -runner sequential`: exit0, 3/3. Valid and duplicate/escaped-duplicate/nonfinite/nested JSON; exact source/pretty versus missing/duplicate/wrong path/stale bytes; actual valid/stale/hardlinked/symlink descriptor controls. Neutral byte fixtures carry no accepted route/review facts.
3. `python3 .../build_execution.py .../native-full40-wiring`, then `CABOL_QUALIFICATION_TIMING=1 python3 .../run_execution.py .../native-full40-wiring`: exit0, 52.747877 seconds, 1 selected/33 skipped at exact140. Existing real Karda A/B, reuse/swap/other-pair/stream/identity/route/receipt controls pass. Actual component directory:
   `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-9d51ec.tmp/UNACCEPTED-component`.
   It contains Core.row/Core.provenance/Execution.json plus every exact payload and an explicit UNACCEPTED inventory. This is one real route, never a reconstructed40. The controller independently consumed these bytes and reported positive and mutant adapter joins; that evidence remains controller-owned.
4. Publisher outcome controls: `python3 .../run_execution.py .../native-producer-outcomes 'live-d123-composition:33:private candidate finalization outcomes'`: exit0, 2.762599 seconds, 1 selected/33 skipped. Real filesystem transaction fixture from the existing explicit TEST-ONLY-NOT-EVIDENCE Bundle seam; no synthetic accepted facts.
5. Concrete compiler-ID RED at098: copied build exit0; `python3 .../run_execution.py .../native-producer-identity-red 'live-d123-composition:33:private candidate finalization outcomes'`: exit1, 3.558389 seconds, one `Not_found` at the display-language lookup. No timeout/relabel.
6. GREEN atb883: copied build exit0; corresponding `.../native-producer-identity-green` command: exit0, 2.860476 seconds, 1 selected/33 skipped. Forty manifest route IDs select correct compiler identities; both publisher outcomes and prior residue/sentinel assertions pass. Actual final caller/outcome fixture resides under `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-8812bf.tmp/writer/`.
   Confirmed/Uncertain preserve identical candidate SHA `5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3` and provenance SHA `a5841bee833cb943555d0616ab916a201dc755f00f03b35adad93b56904134bb`. The uncertain sibling records `fsync: injected parent sync failure`; caller failure is asserted and all candidate/provenance/completion bytes plus unrelated sentinel survive.
7. `python3 -m py_compile scripts/test/family/run_qualification_candidate.py scripts/test/family/test_qualification_sequence.py`; `python3 scripts/test/family/test_qualification_sequence.py`: exit0, 2/2. Changed downstream observation binding is permitted; frozen document/R3/row/status/schema changes reject. Runner keeps the entire34-case sequential suite and only one producer owner.
8. `git diff --check`: exit0. Final tracked/untracked status clean.

Measured phase split is `native-full40-wiring/timing-summary.json`: 117 executable SHA checks took48.380323 seconds of52.747877 wall (~91.7%). Retained freeze total0.087149 seconds; validate-retained0.057881 is nested and must not be added. This is a measured selected-test profile, not a predicted full40 result. Per controller instruction no optimization was added to the critical path; all checks stay for the actual bounded final measurement.

## Intended reviewed-source execution

The controller must merge this source and its separately reviewed adapter with the repaired shared compiler into a clean final composition first. The main-worktree install for public/package gates and distinct archive-owned install each keep their existing trust boundary. No fake cache or marker may replace the real owner.

The controller-owned Make target should bounded-build `test/family/test_live_d123_composition.exe` through Dune-j1, then invoke:

```
python3 scripts/test/family/run_qualification_candidate.py \
  --expected-commit "$CABOL_FAMILY_EXPECTED_COMMIT" \
  --proposed-rows "$CABOL_FAMILY_PROPOSED_ROWS" \
  --output "$CABOL_FAMILY_QUALIFICATION_OUTPUT"
```

The output must be one new canonical temporary directory. Proposed rows are explicit `cabol.family.proposed-levels/1`, status UNACCEPTED, exactly40 current route proposals. These are conditional document proposals, not reviewer or acceptance rows.

The runner performs these exact ordered phases, preserving argv/status/raw streams/hashes in `RUN-UNACCEPTED.json`:

1. Private owner describes/builds the real staged archive via unchanged owner, bounded1800. Exact commit/tree/marker/four compiler hashes checked.
2. Builds only archive-private emitter and native owner, Dune-j1 bounded900; marker/four compiler hashes must remain unchanged.
3. Emits actual preliminary53 from that archive emitter, bounded120.
4. Renders and freezes the explicit pure UNACCEPTED22-file document preview.
5. Emits actual final53 from the same emitter with the frozen SPEC snapshot, bounded120.
6. Renders bound preview; all22 document descriptors/bytes, proposed rows and R3 SHA must remain identical. Only downstream observations_sha256 may differ. No policy hash-domain change.
7. Runs the COMPLETE34-case native D123 suite sequentially, bounded1800. Case14 performs its existing full40 A/B once and exports candidate-a/candidate-b from the same held inputs. Other assertions remain covered in that invocation.
8. Requires unchanged marker/native binaries, explicit confirmed publisher outcomes and identical candidate/provenance bytes. It leaves both candidates UNACCEPTED for the separate strict adapter and independent final review.

## Proof limits / remaining gate

No complete final input envelope has been emitted or validated yet. No final proposed documents have been frozen. The current sources are ready for independent review and repaired final composition, not whole-candidate qualification. The runner's real archive/private-target/53/full34 sequence still requires the serialized slot after source review. Whole-candidate validation belongs to the separate controller adapter and must use final actual output.

All53 observations remain required, including52 implementation-bound source paths and the unbound CardaLog FC06 claim. Selected40 have previously measured zero semantic/ABI mismatches. The52 measured mismatches on9 unselected teaching/parameter sources remain in retained preliminary evidence and are not relabeled, omitted or qualified. All40 current artifact/source reviews and exact-byte supervisor decisions remain prerequisites to any later accepted projection. This implementation neither grants nor writes that projection.
