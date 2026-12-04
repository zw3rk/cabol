**ACCEPT H1 Stage 1 candidate `091d283b548eb2c42a6a796276246c7f6a7cbc6d`.** No remaining Stage 1 blocker found.

I reviewed the exact range `9b62e014758005b16a6bd4fc1dc8c59af9ac1e54..091d283b548eb2c42a6a796276246c7f6a7cbc6d`, the applicable instructions, active locked migration goal, frozen H1 design and audit, and all three preserved Stage 1 reviews. I independently checked the [complete gate package](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/shared-host-evidence-h1-stage1-091d283b5-full-gate-2026-09-15/GATE-RESULT.md) against controller HEAD `7c464087dc28149ce10f03643e83b76b0eefbec5`.

The former blockers have these dispositions:

1. **CLI final-component preservation — resolved.** Both supervisor and worker resolve only the destination’s parent. The final component remains unchanged. The regression invokes the actual supervisor and worker processes, verifies their separate PIDs and parent relationship, and exercises actual publication through a clearly labelled test double. Ordinary publication succeeds. A dangling final symlink produces `FileExistsError`, preserves the symlink, leaves its target absent, and leaves no staging directory.

2. **Invalid final components — resolved.** Validation examines the raw argument before `Path` can normalize it. The tests reject `""`, `.`, `..`, `new/.`, `new/..`, and `new/` with exit 2 before starting a worker or creating `new`.

3. **Atomic publication without replacement — resolved.** The complete bundle is written, closed, and read back in a sibling staging directory before publication. Darwin uses `renameatx_np(RENAME_EXCL)`; Linux uses `renameat2(RENAME_NOREPLACE)`. Native errors propagate. Missing native functions and unsupported platforms fail explicitly, without an unsafe fallback. Tests cover intermediate and receipt failures before and after bytes are written, silent truncation, existing destinations, and destinations created during staging. The native Darwin path ran during this review. Linux received argument/signature/error contract coverage; this review does **not** claim a Linux runtime test.

4. **Wrong-owner identity collision — resolved.** Distinct observed `Library {name}` compilation groups preserve separate A/B unit identities after A’s owner changes to B’s stanza. Both certificates decode. Units and contexts remain distinct, B remains unchanged, the selected physical subject remains fixed, and the normalized one-fact guard passes. The retained real-control test requires exactly `Rejected("semantic", "WRONG_UNIT_OWNER", subject, fact)`.

5. **Compiled output substituted for implementation — resolved.** The common inventory requires each unit to reference its independently expected physical source artifact. It checks origin, source identity, logical root, mapped path, bytes, digest, and mode. The correct-link positive and CMI-substitution negative are covered by lightweight and retained real-control tests.

6. **Selected source environment — resolved.** The independent compiler-libs probe reads the selected expression’s actual `Env.summary`. The retained observation identifies the `direct` use at bytes 44–50, its declaration at 4–10, and the ordered local environment containing `direct` and `other`, with `selected` absent. The oracle validates fresh observations and the complete reviewed source inventory, including environment, lookup proof, and nonselected declarations. Missing or extra environment observations fail precisely.

7. **Adapter metadata and result protocol — resolved.** Mutation IDs, expected diagnostic codes, transport plans, and adapter registration remain in the harness-only manifest. They do not enter checker-visible authority inputs. The harness requires exact result type, subject, obligations, rejection phase, code, and fact identity. The permitted rejection phases remain `schema | selection | semantic`. Candidate bytes are checked before and after every invocation.

8. **Trust, schema, identity, and mutation semantics — sound for this stage.** Authority and controls precede certificate construction. The fixture oracles do not call the certificate builder or use product reports as authority. Active variants have exact fields, typed foreign keys, recomputed identities, and structural checks; deferred tables cannot carry generic payloads. Both registered semantic negatives pass structural validation and retain their selected subjects. Reused filenames, unrelated filenames, reversed order, bad adapters, correct independent adapters, and candidate mutation are exercised.

9. **Dune provenance — sound for the bounded ownership pair.** The evidence contains the two physical collision sources and stanzas, isolated project/workspace inputs, named serial Dune builds, rule/environment output, and actual CMI observations. Unit names are `Collision_a__A` and `A`. The oracle authenticates both units, ownership links, physical implementation artifacts, and observed outputs. This establishes the Stage 1 ownership contract, not the deferred general Dune matrix.

10. **Tampering and isolated diagnostics — resolved.** The output-tamper test makes only its temporary artifact owner-writable, verifies changed bytes, requires the exact `OBSERVATION_CHANGED` result, and restores bytes and exact permissions. A write failure cannot count as semantic rejection. Source-root tampering remains detectable despite coherent candidate hashes. Span tests now recompute identities and reach their intended structural diagnostics.

11. **Aggregate timeout — resolved.** The supervisor bounds a separate worker process group outside unittest’s exception handling. Timeout stops that group and returns 124. The successful-worker control and timeout-swallowing worker’s forbidden later sentinel both passed.

12. **Full diagnostics and honest qualification — resolved.** The new package retains complete contract-runner and Make-gate stdout/stderr. The raw-control receipt remains `evidence_kind=raw-controls`, `qualification=not-evaluated`, and `complete_h1=false`; it contains no contract acceptance verdict.

Independent archive verification passed:

- **All 82 files** are tracked at the specified controller HEAD, with no missing or extra files. Every file matches its Git blob and mode.
- The raw archive contains exactly **72 files**: 22 command streams, 43 captured files, three observations, three authority inputs, and one receipt.
- Every recorded SHA-256, byte length, and captured-file mode matches. Exact retained POSIX permissions also match the receipt modes.
- All eight pinned source/support files match their Git modes, blobs, lengths, hashes, and materialized copies.
- Authority commit/tree, witness hashes, authority/toolchain references, and all three pinned executable hashes verify.
- Parsetree/Typedtree observations match their frozen witnesses and command stdout. Dune rule/environment files match their command streams.
- All four gate commands and eight gate streams match `gate-results.json`.

The retained gate results are:

| Exact command | Exit | Retained result |
|---|---:|---|
| `timeout --kill-after=10s 190 python3 -B test/family/host_evidence/h1_contract/run.py --contracts --evidence-dir /Users/angerman/Projects/zw3rk/cabol/lode/critical-review/shared-host-evidence-h1-stage1-091d283b5-full-gate-2026-09-15/raw-controls` | 0 | 50 tests passed in 7.515s; no expected failures |
| `timeout --kill-after=10s 180 make -j1 host-evidence-build` | 0 | Build passed; empty stdout/stderr |
| `timeout --kill-after=10s 300 make -j1 test-host-evidence-syntax` | 0 | 13 tests with two expected failures; four additional tests passed |
| `timeout --kill-after=10s 240 make -j1 test-host-evidence-checker` | 0 | One test passed |

I matched all **50 individual contract test identities and successful statuses** against the frozen Python AST. The Make recipes use bounded commands and `dune build -j1`. The two expected failures belong solely to the existing syntax suite.

The controller confirmed that each gate status came directly from the execution tool, without a masking pipe or subsequent command. The contracts invocation completed through `write_stdin`; the three Make invocations returned directly. All four reported `exit_code: 0`. I verified those retained records and status propagation; I did not rerun these gates.

Additional verification performed:

- `python3 -B test/family/host_evidence/h1_contract/run.py --lightweight` — **30 tests passed**, exit 0.
- `git diff --check 9b62e014758005b16a6bd4fc1dc8c59af9ac1e54..091d283b548eb2c42a6a796276246c7f6a7cbc6d` — passed.
- All **21 changed Python files** parsed and all **four changed JSON files** decoded from immutable Git objects.
- All 30 changed paths remain within `test/family/host_evidence/h1_contract/`.
- Candidate worktree remained clean at the requested SHA.

This acceptance covers **H1 Stage 1 only**: two registered decisions, two positives, and two semantic negatives. The full source matrix, remaining Dune matrix, product-gap classification, and R3/R4 replacement remain deferred. This is not H1 completion, H2/H3 acceptance, or product qualification.

No repository files were changed or archived. No compiler, Dune command, or full gate ran during this review.
