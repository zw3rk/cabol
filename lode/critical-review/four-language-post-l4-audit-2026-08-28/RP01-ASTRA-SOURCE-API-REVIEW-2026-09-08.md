**Independent RP01 correctness review — SOURCE/API APPROVE; INTEGRATION HOLD**

Reviewed at 2026-09-08T01:29:45+00:00. The production/API change is correct within the supervisor-approved RP-01 boundary. No open production correctness or authority-bypass finding remains. The test-harness defect found during review is repaired and its installed runtime checks pass. This is independent source/API approval, not approval to integrate or qualify final artifacts before the remaining required gates pass.

**Exact scope.** Repository: `/Users/angerman/Projects/zw3rk/cabol-rp01-astra-20260908`.

- Base: `81310e7b014b6d49b6e81068dfe09cf6d2d75243`.
- Production candidate: `fe45a198fc00062481e0a6e7214dadaae9503e63`.
- Complete reviewed tip, including subsequent tests/harness/docs: `0d3c67b4a9898bee921c9d616e6670f6d65ffdb3` (tree `9ca6a8dd39f0178f5d602a77e3496ab2ecae7f88`).
- Reviewed range: `81310e7b014b6d49b6e81068dfe09cf6d2d75243..0d3c67b4a9898bee921c9d616e6670f6d65ffdb3`. Production source is unchanged after `fe45a198f`. Worktree was clean at the final scope check.

Read root `CLAUDE.md`, RP-01 in the supervisor repository's `APPROVAL-PACKET.md`, and `D123-MAP-PATH-ARCHITECTURE-2026-09-08.md`. The later approved `Invocation.cwd : string option` supersedes the architecture note's plain-string signature. No applicable `CONTEXT.md` existed along the reviewed source/test paths. I made no repository edits or commits, ran no Dune/build/compiler jobs, and dispatched no provider jobs. All executable OCaml/build evidence below is parent-run evidence; my checks were independent read-only source, shell-syntax, Git and Python checks.

**Correctness and authority.** In `src/family_evidence/cabol_family_evidence.ml:357`, the constructor checks canonical absolute cwd/path, a nonempty exact slot leaf, no `/`, backslash, traversal or control bytes in that leaf, and `absolute_path = Filename.concat route_cwd argv_token`. Its typed payload has no absolute-only output fallback. `instantiate` rechecks the triple against the accepted slot/profile, rejects foreign/duplicate/missing bindings, rejects mixed output directories, keys duplicate outputs by absolute path, expands only the accepted leaf into argv, and retains one optional cwd. Its temporary state cannot escape a rejected invocation. Profiles without outputs retain `None`; omitting required outputs is rejected rather than treated as a no-output profile.

D1 retains its unchanged random 128-bit nonce allocator, exclusive mode-0700 root/directory reservations and absolute ownership facts. Source and file-input binding construction stays absolute. At `src/family_driver/driver_d1_core.ml:1255`, it accepts `None` only with zero outputs, or accepts a cwd exactly equal to its reserved route directory with outputs. It preserves all accepted argv except the existing absolute executable resolution. `Entry.cwd` exposes that accepted directory, or the captured caller cwd for no-output routes.

At `src/family_driver/driver_d2_core.ml:990`, D2 sends each `Entry.cwd` to the existing child-spawn primitive. It no longer uses the plan-wide cwd for output entries. The parent process is not changed to the route directory. Public Entry/Plan/Binding/Invocation types remain abstract; internal factories, cores and test authorities remain hidden. No installed setter or generic invocation constructor was added.

Only seven production files changed, all in family evidence/driver. No frontend source, frontend test or frontend example changed. Independent byte comparison confirms production evidence code from `Artifact_receipt_r2_internal` onward, including R5, is identical to base. There is no R5 normalization, retained-map rewriting, fixed allocator naming, new frontend flag or changed vector verdict.

**Independent descriptor check — PASS.** I decoded all saved payloads using the v2 domain and unsigned big-endian 64-bit tag/value lengths, required complete consumption, and re-encoded each payload exactly. I transformed only `(slot.path-policy, private-route-output)` fields in the saved old payloads, then compared complete reconstructed bytes with the actual after dumps. I separately recomputed SHA-256 and checked every entry in `astra-rp01-profile-predicted.json`, both production TSVs and all 43 rows of the committed approval appendix.

| Profiles | Changed policy fields per profile | Byte delta per profile | Result |
|---|---:|---:|---|
| All 40 production profiles | 5 | +45 | Exact predicted bytes and hashes |
| Synthetic compile | 2 | +18 | Exact predicted bytes and hash |
| Synthetic eval and arguments | 0 | 0 | Byte-identical to before |

No other field, ordering, framing, template, leaf, capability, identity component or exit policy changed. Synthetic compile is 1912 → 1930 bytes, SHA-256 `feb0f6ed5c051a5a94eff4f545423ad6cde3472438b5e23d531f1992075ca835` → `4c2828e3fc933d6ef8385a7e4e6fdddd98b8ab6c14e228f58754a7405c311789`. The receipt test rejects the old enrolled production digest.

Exact independently executed verification command, from the repository cwd:

```sh
python3 /private/tmp/cabol-completion-20260908/astra-rp01-review-check.py > /private/tmp/cabol-completion-20260908/astra-rp01-review-check.log
```

Exit 0. The script also runs `bash -n` on both changed installed-boundary scripts, `git diff --check` on the exact reviewed range, verifies no frontend edits, checks unchanged post-candidate production source, and compares R2/R5 code with base. Detailed profile evidence: `astra-rp01-review-profile-check.json`; reproducible check source/output: `astra-rp01-review-check.py` and `.log`, all in the same external evidence directory.

**Paired tests and parent-run evidence.** Reviewed the R1 synthetic seam, D1/D2 helper and tests, installed bytecode/native boundary source, and retained D123 harness. The pairs cover mismatched joins/leaves, absolute/nested/traversal/control tokens, mixed cwd, legacy absolute-only payloads, missing/duplicate/foreign slots, defensive argv copies, distinct random exclusive roots with identical argv and distinct absolute outputs, correct-cwd execution, wrong-cwd rejection before any output, and preserved caller cwd without outputs. The installed R1 clients exercise all 40 accepted authorities in both runtimes, with exact argv checks and mixed/omitted-output negatives. Private/test-authority rejection checks remain. The D123 harness adds an exact `map.file = "out.uplc"` assertion and diagnostic copies; R5 continues to consume the original accepted facts.

| Parent-run gate/evidence | Observed result |
|---|---|
| R1 RED, `astra-rp01-api-red.log` | Old constructor rejects new required labels at compile time |
| `make test-receipt-r1`, driver-gates-2 log | 18/18; 1145 positive, 187 negative, 28 nominal swaps |
| `make test-receipt-r1a1`, r1-green-3 / driver-gates-2 logs | 3/3 grouped seam tests |
| `make test-driver-d1`, driver-gates-4 log | 58/58 after approved leaf expectation update |
| Focused D2 cases 26/27/28, d2-focused-1 log | All 3 pass; 47 unrelated cases skipped |
| `make test-receipt-r1-api-boundary`, install-d23-gates-2 log | Full boundary passes; `ocamlc` and `ocamlopt` each report 40 routes passed |
| `make test-driver-d2`, install-d23-gates-2 log | 50/50 in 26.41s; installed boundary passes: 26 files, 2 runtimes, 8 negative probes |
| `make test-driver-d3`, install-d23-gates-2 log | 27/27 in 63.51s; installed boundary passes: 26 files, 2 runtimes, 8 negative probes |
| Focused retained Karda FC00/CardaLog FC04 R5, focused-r5-1 log | Still pending; no completed 1/1, 1/8, 8/8 result available |
| Full retained D123 | No completed 40-route, 80-case, 568-vector-per-generation result available |

All named logs are under `/private/tmp/cabol-completion-20260908/`. Earlier D2/D3 runs failed existing 1s/2s wall policies, including the new positive case in one run. Later complete unit reruns pass without changing those policies. I do not infer a production root cause from host-load observations or erase the failed runs.

**Finding found and resolved: P2, installed-client fixture path.** At pre-fix tip `d63141f65`, the new runtime received `$workdir/route-left` verbatim. On this host, trailing-slash TMPDIR produced `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//cabol-receipt-r1.StJSy0/route-left`. The directory existed but contained an empty path component. R1 correctly rejected it, so the positive installed client failed with `Failure("valid private output")`. The raw failure and generated client were retained. Commit `0d3c67b4a` resolves each route directory through `cd` and `pwd -P` before passing it to either runtime. I reviewed that exact repair. Both runtime and full installed-R1 boundary GREEN in `astra-rp01-install-d23-gates-2.log` close the finding. No production check was weakened.

**Final decision and remaining boundary.** APPROVE the RP01 production/API change and reviewed profile re-enrollment. HOLD supervisor integration and final RP01/D123 artifact qualification until the required focused R5 and full D123 gates complete and their exact candidate/artifact evidence is reviewed. The smallest next checks are `make test-live-d123-composition-focused` and `make test-live-d123-composition` with the required retained outputs. The active focused closure is reported as tree `48472afbb0a2175fdd04488d6cc700d3a565545f` (`d63141f65`); its production source matches the reviewed candidate, while the later fixture correction changes only a test script. Preserve this provenance in final evidence.

No frontend readiness claim follows from this review. Pre-existing frontend completion, corrected D123 composition, exact map/artifact approval, Wave 6 and PREP_CEK gates retain their existing status. Pending or failing frontend/D123 gates must not be relabeled as an RP01 API defect without evidence, and source/API approval must not be relabeled as those gates passing.
