**REJECT H1 Stage 1 candidate `3c00f209630c1fac17757391d7362a8c52efe23b`.** One publication defect remains. The submitted gate package also lacks the required full test diagnostics.

I reviewed the exact range `9b62e014758005b16a6bd4fc1dc8c59af9ac1e54..3c00f209630c1fac17757391d7362a8c52efe23b`, the active five-language goal, frozen H1 design/audit, both preserved Stage 1 rejections, and the submitted control archive. The candidate remained clean at the requested SHA. No compiler, Dune command, or full gate ran during this review.

1. **P2 — The CLI resolves a dangling final symlink before exclusive publication can reject it.**

   [run.py:86](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/run.py:86) sets the worker’s evidence destination using:

   ```python
   str(args.evidence_dir.resolve())
   ```

   `Path.resolve()` follows the final symlink. If the controller-selected path is a dangling symlink, the worker receives its absent target. `retain_controls` and `publish_bundle` then see an ordinary absent destination and can publish there.

   This bypasses the deliberate final-component protection in [evidence_store.py:50](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/evidence_store.py:50). Both supervisor and worker parse the same arguments, so the worker repeats the problematic normalization.

   I reproduced the boundary with temporary files, a patched supervisor, and the actual publication function. No compiler or Dune process ran:

   ```text
   cli_returncode: 0
   requested_destination_is_dangling_symlink: True
   worker_destination_equals_symlink_target: True
   publication_through_cli_path_created_symlink_target: True
   original_symlink_still_present: True
   direct_publication_correctly_refuses_dangling_symlink: True
   ```

   The original symlink remains, but its previously absent target acquires the evidence bundle. The CLI therefore fails the contract that an existing final symlink is refused without redirecting publication.

   **Correction:** preserve the final path component when normalizing the CLI destination, as the retention/publication functions already do. Add a regression through the CLI-to-worker boundary for a dangling final symlink, alongside successful publication to a new ordinary path. Keep the existing destination-race and exclusive-rename tests.

2. **P2 — The passing gate package does not retain full per-test diagnostics.**

   [GATE-RESULT.md:16](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/shared-host-evidence-h1-stage1-3c00f2096-controls-2026-09-15/GATE-RESULT.md:16) records the 47-test result and three Make-gate summaries. The package contains this summary and the raw compiler/Dune controls. It does not contain the complete contract-runner output or Make-gate stdout/stderr. The controller confirmed that these logs were not retained.

   The frozen H1 design §10 and follow-up audit §9 require full per-test diagnostics, not only counts. The 11 raw control commands establish compiler/build observations; they do not record which contract tests passed or the detailed Make-gate outcomes.

   Static inspection confirms that `run.py --contracts` selects exactly **47 test methods**:

   | Module | Methods |
   |---|---:|
   | `test_boundary_red` | 3 |
   | `test_schema` | 9 |
   | `test_stage1` | 8 |
   | `test_evidence_retention` | 5 |
   | `test_output_tamper` | 2 |
   | `test_source_contract` | 8 |
   | `test_dune_contract` | 5 |
   | `test_checker_contract` | 7 |

   The three recorded Make commands select the intended targets. Their recipes bound the host-tool build with `dune build -j1`, then run the existing syntax and independent-checker tests. The reported two expected failures belong to the older syntax suite; Stage 1 itself has no expected-failure allowance.

   **Correction:** after fixing the CLI defect and freezing a new SHA, rerun the bounded contract command and all three Make gates under the controller lease. Retain complete output and each command’s true exit status, with a new raw-control destination. Preserve this package as historical evidence.

The earlier findings have these dispositions:

- **Wrong-owner identity collision — repaired.** Units retain distinct observed `Library {name}` compilation groups. Redirecting A’s stanza no longer merges A/B identities. The regression requires both certificates to decode, two distinct units and contexts, unchanged B, and the one-fact guard. The real-control test requires exactly `WRONG_UNIT_OWNER`.

- **Compiled output substituted for implementation — repaired.** [authority_inventory.py:30](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/authority_inventory.py:30) requires each library unit to reference its expected physical artifact. It checks origin, source identity, logical root, mapped path, bytes, digest, and mode. Both structural and real-oracle regressions cover the correct link and CMI substitution.

- **Selected source environment — repaired and corroborated by retained observations.** [compiler_probe.ml:43](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/compiler_probe.ml:43) reads the selected expression’s actual `Env.summary`, retaining source-local value descriptors in order. The archived Typedtree observation identifies the `direct` use at bytes 44–50, its declaration at 4–10, and the environment containing `direct` then `other`; `selected` is absent. The oracle checks this observation and the complete reviewed environment/lookup inventory. Missing and extra environment observations have exact negative controls.

- **Adapter expectation leak — repaired.** Mutation registration, expected codes, transports, and adapter inventory are in the harness-only manifest. Checker-visible authority inputs exclude those fields. The harness supplies authority, observations, candidate path, and subject identity, and requires exact results and unchanged candidate bytes.

- **Unauthorized rejection phase — repaired.** Candidate-time integrity failures use `semantic`. `Rejected` enforces the closed `schema | selection | semantic` vocabulary.

- **Aggregate timeout — repaired.** [run.py:22](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/run.py:22) supervises a separate worker process group outside unittest. Deadline expiry terminates that group and returns 124. The lightweight regression includes a successful worker and a timeout-swallowing worker whose later sentinel must not run.

- **Intermediate/final write failures — repaired in the publication layer.** The complete bundle is written and read back in a sibling staging directory before one native exclusive rename. Darwin uses `renameatx_np(RENAME_EXCL)`; Linux uses `renameat2(RENAME_NOREPLACE)`. Native errors propagate, and unsupported platforms have no unsafe fallback. Fault tests cover writes before/after bytes reach disk, receipt failure, truncation, existing destinations, and destinations created during staging. Linux is covered by the inspected native-call contract test, not by an actual Linux run in this evidence. The CLI defect above prevents accepting the complete publication path.

- **Read-only output tampering — repaired.** [test_dune_contract.py:50](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/test_dune_contract.py:50) records exact permissions, adds owner-write permission, verifies changed bytes, coherently updates candidate hashes, and requires the exact `OBSERVATION_CHANGED` result. It restores bytes and permissions. Separate controls use a 0444 file and an injected write failure; a write failure cannot count as semantic rejection.

- **Span-test isolation — repaired.** Reversed endpoints are nonnegative. Both span attacks relink identities and require the intended exact structural diagnostic.

The raw-control archive itself passed independent read-only verification:

- **All 72 files are tracked in controller HEAD**, with no missing or extra archive files.
- Every file matches its tracked Git blob and mode.
- Every receipt SHA-256, byte length, and recorded file mode matches the retained bytes.
- The inventory comprises **11 command records and 22 streams, 43 captured files, 3 observations, 3 authority inputs, and 1 receipt**.
- All 11 command records report exit 0 and match the expected OCaml/probe/Dune/CMI observation sequence.
- The eight pinned source/support files match their Git modes, blobs, lengths, hashes, and materialized copies. The authority tree, authority/toolchain references, and three pinned executable hashes verify.
- Archived Parsetree/Typedtree observations equal their frozen witnesses and corresponding command stdout. Dune rule/environment observations match their retained command streams.
- The receipt correctly states `evidence_kind=raw-controls`, `qualification=not-evaluated`, and `complete_h1=false`. It contains no acceptance or contract verdict.

Additional verification: `git diff --check` passed for the exact requested range. All **20 changed Python files** parsed with `ast.parse`, and all **4 changed JSON files** decoded from immutable Git objects. No repository files were changed.

The package honestly limits itself to two Stage 1 decisions, two positives, and two semantic negatives. It refuses product-gap modes and does not count the placeholder product adapter or deferred R3/R4 replacement. This rejection concerns **H1 Stage 1 only**; it grants no H1 completion, H2, H3, or product qualification.
