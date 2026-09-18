**REJECT — K31 is not an accepted red contract. Keep production ACLs closed.**

Reviewed immutable test commit `a989d48c807f5968e389a93a1276065ae683eea9`
against its direct parent `a9e64aaec6a3171a07d260f82526c291637d54e4`, in
`/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna`.
Authority is the exact K31 section and common acceptance requirements in
[the Stage 0 work order](../../language-family/locked-surface-migration-2026-09-14/STAGE0-RED-CONTRACT-WORK-ORDERS-2026-09-18.md).
No applicable `CONTEXT.md` was found. The review used the existing Nix tools:
OCaml 5.3.0 and Dune 3.18.2.

The test makes useful progress. Its 39 source inputs are authentic, its explicit
forms match the retained real adapter calls, and its runner matrix now asserts
adapter outcomes separately from native outcomes. However, one dependency case
runs through the wrong adapter, complete certificates are not checked, required
writer and namespace pairs are absent, and the Dune oracle is incomplete.
These are defects in the proposed test contract. A failing gate alone does not
establish the required red contract.

**Immutable inputs and ACL.** The candidate changes only `Makefile` and new
`test_r31_red.py`. Its parent is the specified base, and `git diff --check` passes.
All production sources and existing tests are unchanged. All ten decoded
`test_r30_red._EVIDENCE` objects equal their original R29 evidence files under
`/tmp/karda-r29-astra-review-20260918`. All 39 registry entries are unique, all
39 explicit form tuples match the actual `requires` inputs retained in
`/tmp/karda-r30-astra-review-20260918/real-adapter-results.json`, and all source,
path and adapter values match that authority. No inferred forms or altered
specimens were found in this registry.

The fresh authority root selects each supplied source at its physical adapter
path before calling the adapter. This avoids counting the production
candidate-byte-equality shortcut as a dependency refusal. `_record_for_text`
invokes the real independent compiler-libs walker for those bytes. These are
valid improvements; preserve them.

1. **The located-client dependency has a false passing result.**

   `test_r31_red.py:141` selects the first adapter whose path matches. Both
   `mode-and-local-call-control` and `located-client-exact-bytes` own
   `test/karda/clients/ox_fl_w2_compile_located_client.ml`. Consequently, the
   latter case is sent to the former adapter. Its receipt claims a located-client
   refusal, but the actual reason is `missing executable declaration: legacy_empty`
   from the wrong contract. Independently invoking each named adapter with its
   actual manifest assertion gives:

   | Dependency case | K31 recorded outcome | Correct adapter outcome |
   | --- | --- | --- |
   | Mode/local control | Accept | Accept |
   | Located client | Refuse for missing `legacy_empty` | **Accept** |
   | Migration file/argv | Refuse for missing `Karda.Surface.compile_auto` | Same form refusal |

   The third refusal also does not prove the selected external dependency's
   identity. The test accepts any non-null error, including a spelling/form
   failure. Pass the explicit adapter ID and its manifest assertion; require
   the intended dependency evidence independently of acceptance/refusal wording.
   The unused `assertions` local at line 263 currently provides no such binding.

   Native validation at lines 277–280 runs `ocamlc -i` on these three sources.
   It does not compile/link/run their selected clients. `-linkpkg` combined with
   `-i` does not make this an executable witness. Retain actual dependency build,
   client link and execution commands and their results.

2. **Required positive identity controls and writer dataflow are incomplete.**

   The twelve executable sources do compile, link to real OUnit, and run. The
   direct and value-alias controls exit 1 against the deliberately false mock
   compiler; the ten attacks exit 0. That mock is a useful runner/value-flow
   witness, but it is not evidence of an installed product compiler identity.
   Adapter verdicts are now recorded separately. Four attacks remain accepted:
   imported fake suite, local false comparison, imported false comparison, and
   local fake selected `Surface`.

   The exact qualified native/fake assertion pair is still absent. A fresh
   replay of the authentic `OUnit2.assert_bool` control compiles, runs the real
   failing assertion (exit 1), and is incorrectly refused as
   `untrusted imported identity: OUnit2.assert_bool`. K31 also counts its
   imported-fake-runner case as a successful refusal for that same unrelated
   native assertion diagnostic. Rejection alone does not authenticate the
   runner that caused the intended negative.

   The installed positive at lines 347–395 introduces a three-parameter writer
   and a generated client containing its own local
   `module Surface=struct let compile_located _=false end`. It compiles and runs
   real filesystem/compiler operations, but cannot serve as a positive selected
   installed compiler identity. It also omits the manifest assertion. The
   authoritative installed source has the ordinary two-parameter writer.
   Fresh `make characterize-r8` refuses that actual source with
   `write_text parameters are not authenticated`; K31 does not freeze this
   authentic positive regression.

   The two installed negatives only use the older unnamed-parameter specimens,
   which already refuse at the parameter regex. The required case with named
   parameters shadowed inside the writer is absent. A fresh replay of the
   preserved R30 specimen produces the decisive result:

   - Adapter accepts; OCaml compile/link exits 0; real OUnit execution exits 0.
   - `requested-client.ml` does not exist.
   - `nonexistent-client-executable` does not exist.
   - `unrelated-empty-output` exists and has zero bytes.

   This case must be in the contract. The positive assertions currently require
   only a nonempty output source and an existing executable, not exact source
   bytes. The retained outer compile argv does not record the generated client's
   actual ordered compiler argv. Retain and assert destination-to-bytes flow,
   selected compiler/input/output relationships and checked execution, with the
   authentic positive and parameter-shadowed negative. Do not satisfy the
   contract with regex parameter names or literal command blacklists.

3. **The namespace test does not validate complete certificates or exact selected identities.**

   Lines 428–472 call two raw walkers and a per-application checker helper.
   They never generate and validate the complete producer certificate through
   the real independent checker. Presence of nine namespace kinds and equality
   of the two raw tables do not establish independently correct declarations,
   child identities, exports or module environments.

   Selected-view assertions require `resolution="bound"`, non-null IDs and
   an internally composed `module_id:member_id` string. They do not bind those
   IDs to the independently expected source declaration selected by OCaml, or
   even require the two selected IDs to agree. Valid namespace sources are
   only compiled with `-c`; no linked native executions are recorded.

   The hidden nested source is correctly rejected by OCaml at
   `X.M.N.hidden`, but lines 440 and 506–509 then skip both analyzer paths.
   An analyzer that exports the hidden member therefore passes this negative.
   The explicitly required unrelated abstract and empty siblings are absent.
   The embedded destructive signature-export specimen is also unused.

   Both valid ordinary/destructive type-constraint fixtures compile. K31 catches
   the producer exception, skips the checker walker and records only its repr.
   Independent replay confirms genuine product failures: both producer and
   checker walker exit 2 with `Pattern matching failed`, at `semantic.ml:505`
   and `independent_scope.ml:676`, respectively. These are real production
   regressions, not missing modules. Preserve their actual argv, exit and
   stderr independently; they cannot substitute for the required certificate
   and selected-identity assertions after the crash is repaired.

4. **Dune execution does not establish the asserted physical source/argv contract.**

   The test's multiline source produces an import obligation at `0:0` in both
   paths instead of its actual `58:70` span. This is a useful red assertion.
   But the native `dune describe rules` invocation at lines 583–597 installs only
   the different, simple `(:standard "-open" "List")` fixture. It asserts only
   process exit 0; its emitted argument vector is never compared with either
   parser. The failing multiline source and inherited invalid source are not
   described by Dune. A semicolon inside a quoted atom is not a separate
   actual-comment control.

   The known valid quoted pair without `:standard`, actual comments, repeated
   physical atoms, invalid single-atom flags and global blocking obligations
   for an inherited invalid context with no application are absent. Checking
   only `context.import_obligations` and `compilation_enabled` does not test the
   complete graph's missing global blocker. Bind each concrete physical Dune
   input to its real ordered argv and original spans, then validate its complete
   producer/checker context and blocking outcome.

5. **The baseline receipt does not enforce exact independent leaf outcomes.**

   The 39 adapter rows are all freshly recorded. Their native execution results
   remain historical R29 evidence; K31 does not replay or assert them. For the
   other groups, setup exceptions can stop a loop before later leaves execute.
   `_run_independently` catches any exception, and `--baseline` succeeds whenever
   at least one test function failed. It does not verify the declared base,
   expected failure set, completed leaf registry or intended failure reasons.
   A missing executable or a setup error can therefore count as a successful
   baseline receipt. Retain each source, actual adapter/input, command, expected
   verdict, native outcome and semantic outcome independently. Treat setup
   failure as invalid evidence and continue recording independent leaves.

**Focused verification and retained evidence.** The review leaves no production,
existing-test or authority-artifact change. No heavy lane gate, full regeneration,
Lean job or push ran. The candidate was clean before review and is clean after
review. The focused calls generated untracked `build/semantic` and
`build/semantic.stamp`; those files were removed. The authentic runner refreshed
`out/characterize-r8.json`; it was restored from the exact candidate commit after
the command outcome was retained separately.

Commands ran from the candidate worktree unless stated otherwise:

```text
git diff --check a9e64aaec6a3171a07d260f82526c291637d54e4 a989d48c807f5968e389a93a1276065ae683eea9
  exit 0
make test-r31-red > /tmp/karda-r31-astra-make-test.log 2>&1
  make exit 2; underlying Python exit 1; bounded by the target's timeout 300
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD" timeout 120 python3 /tmp/karda-r31-astra-focused-review.py
  exit 0; focused observations retained, including the expected failing runner
make characterize-r8
  make exit 2; underlying runner exit 1; invoked serially by the focused script
```

The fresh K31 gate reproduces the same six failing functions as the supplied
receipt, with these outcomes:

| Group | Observed result |
| --- | --- |
| 39 retained adapter inputs | 34 refuse; five discarded-result negatives accept: R27 indices 8–12, GEN5/7/10/11 and FC05–06 |
| Twelve executable controls | All compile/link; direct/alias runtime 1, ten attacks runtime 0; four false adapter acceptances listed above |
| Three dependencies | All `-i` checks exit 0; mode accepts; located has the false refusal; migration refuses its required form |
| Two old installed negatives | Compile/link/run exit 0; both adapters refuse unnamed parameters |
| New installed positive | Compile/link/run exit 0; adapter refuses `installed source was not compiled` |
| Namespace/constraints | Raw namespace check passes; two valid constraints fail producer generation; nested positive passes limited checks; native hidden refusal skips analyzer checks |
| Dune | Both span results `0:0`, expected `58:70`; local inherited context and simple native describe checks pass |

Evidence hashes:

```text
/tmp/karda-r31-red-results.json
95463176b748c03bda8e4e2cfd3eb89d8a7ee4c59cfa2e0f102f33f83c3655d7
/tmp/karda-r31-astra-make-test.log
00413c0c4494ab76379986a230f339a85de83862990baf2e9cb5f3620942ddb1
/tmp/karda-r31-astra-focused-review.py
8807b42ac17d0fecc2c29bbbb1f886dd9a450ec618ba07590d53e32e7ab13990
/tmp/karda-r31-astra-focused-review.json
cf68a2d5c9047a95c143a4050435d596cea7f2f26a18aaf1b376c0011d413a31
```

The next useful check is a corrected, immutable **test-only** candidate with
these missing seams and paired cases, followed by another fresh Astra review.
This review grants no production ACL, artifact/test-approval expansion, heavy
build lease, integration approval or push authorization.
