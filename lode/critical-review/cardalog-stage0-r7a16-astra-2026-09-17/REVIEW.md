REJECT. R7a16 is not acceptable independently of the unchanged tests. Repairing
those tests alone would leave verified grammar, copy-conflict, process-cleanup,
reproduction and ancestor-audit defects. Do not integrate or run heavy
regeneration yet. The test repairs below require the user's explicit approval;
code corrections and their bounded review must also precede regeneration.

Reviewed immutable candidate: `/tmp/cabol-cardalog-stage0-r7a16`, branch
`family/cardalog-stage0-r7a16`, tip
`2d2a0bf2c1877496365a71dc3925c345419da096`, from base
`4fbd934185afa0851c2d652f8ff3f6a07a9f5f7d`. Reviewed commits, in order:

```text
bc7061635e9ffa708adfe3139ca281fe2129c390  R7a16 red controls
6be595a5d77af2240dc83e382e9e7d87d97706f4  Dune boundaries/support/cleanup
875a70dc0cb13e296554f82b4281573a10536054  clean reproduction
36f6bc56e8d782ac5f0c0bdc9c60b9e878a5ea16  reproduction bounds
2d2a0bf2c1877496365a71dc3925c345419da096  supported dependency forms
```

Authority: applicable supplied and repository agent instructions; the locked
five-language goal; `STAGE0-WORK-ORDERS.md`; the shared OCaml host-evidence
foundation design; semantic correction report `85010f58d`; and the complete
R7a15 rejection. No applicable `CONTEXT.md` was found. Source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e` in the controller repository.
Nothing here accepts shared milestones C–F, R7b/R7c or Stage 0, changes a locked
surface, or changes the 171-row physical denominator.

Raw source controls, actual certificates, command vectors, stdout/stderr,
source-only sidecar, hash audits and unapplied diff text are retained in
`/tmp/cardalog-r7a16-astra-review` (`$E`). Its `controls.py` runs the real producer
in isolated roots, reconstructs with the candidate checker, invokes the actual
`compare_dune_certificate`, and asks installed Dune about the same source.
All 56 controls completed. Dune is 3.18.2 with project language 3.0,
`--no-config --cache=disabled -j 1`, and 10-second individual bounds. These
were tiny `dune rules` or echo-alias probes, not frontend/corpus builds.

**1. P1 — The grammar is still admitted conditionally or incompletely.**

Every row below produced a certificate that the checker reconstructed and its
real comparison accepted. Installed Dune rejected the same source with exit 1:

| Source fragment | Dune diagnostic / witness |
|---|---|
| `(test (name smoke) (modules smoke) (action done))` | `Unknown constructor done` |
| The same with `(action "done")` | S-expression constructor expected |
| `(modes (native byte))` with `(action (echo done))` | `Unknown constructor native` |
| `(modes bogus)` with `(action (echo done))` | `Unknown constructor bogus` |
| `(test (name smoke other) (modules smoke) (action (echo %{test})))` | Too many arguments for `name` |
| `(test (name (smoke)) (modules smoke) (action (echo done)))` | Atom or quoted string expected |
| `(library (name smoke) (modules smoke) (wrapped banana))` | `Unknown constructor banana` |
| The same library with `(wrapped false) (wrapped true)` | `wrapped` present too many times |
| `(library (name smoke) (modules smoke) (deps input.txt))` | Unknown field `deps` |
| A valid test stanza followed by one extra `)` | Right parenthesis without matching left parenthesis |

`dune_parse.py:224–230,290–301` still uses the scalar walker at the root of
`action`. `_test_bindings:328–330` returns before validating modes whenever
there is no `%{test}`. `name` is flattened and its first value retained at
`:594–600`; test cardinality is not established. Duplicate-field validation
at `:437–444` covers seven names and excludes `wrapped`. Stanza-field legality
is not checked. `top_level:93–108` silently ignores an unmatched closing
parenthesis. The checker repeats these decisions at
`dune_checker.py:105–125,224–299,312–342,514–543`.

Thus the specific R7a15 malformed mode controls now refuse only on their tested
path; removing a template exposes the same malformed modes. Validate the whole
admitted source grammar independently of whether it contains a retained
occurrence. Unsupported valid forms may refuse explicitly. Unknown or invalid
forms must not silently contribute accepted ownership facts. The accepted
authority also required retention of the action tree; both stanza records still
retain only template paths and a raw stanza hash.

Verified improvements: the five exact R7a15 action/dependency witnesses now
refuse, as do all three malformed compound modes when `%{test}` occurs.
Duplicate `name`, `action`, `deps`, `modes`, `modules` and `private_modules`
refuse. Valid `setenv`, `run`, `echo`, quoted templates, `write-file`,
`glob_files` and `package` controls admit; malformed nested dependency arity
and operands refuse. `chdir` remains an explicit bounded refusal, including
when its contents are literal. Empty `progn` is valid in installed Dune but
refused by this bounded analyzer; this is a support limitation, not evidence
that Dune rejects it.

Evidence: `$E/controls-summary.json` and each named control's `result.json`.

**2. P2 — Copy conflicts remain incomplete at the actual production boundary.**

The exact previous duplicate-copy, physical-source and singular `(target ...)`
conflicts now refuse in both production paths and in Dune. The R7a16 helper
control also refuses an explicitly supplied `generated_paths` collision.

However, add any one of these after the actual pinned copy recipe
`(copy_files# ../family/family_frozen_data.ml)`:

```lisp
(rule (targets family_frozen_data.ml)
      (action (write-file family_frozen_data.ml "let x=1")))

(rule (action (write-file family_frozen_data.ml "let x=1")))

(ocamllex family_frozen_data)

(copy_files ../family/family_frozen_data.ml)
```

Each isolated control supplies its required source files; the lexer case has a
minimal `.mll`, and all use the real pinned helper bytes. Every producer/checker
comparison accepts. Installed `dune rules` rejects all four with multiple rules
for `_build/default/test/cardalog/family_frozen_data.ml`.

`dune_parse.py:540–583` and `dune_checker.py:560–605` collect only singular
ordinary-rule `target` fields. The production generated-target map covers
named executables, not generated module targets. Other producer forms are
silently skipped. A helper accepting a manually supplied generated set does
not prove that production discovers that set. Enumerate every admitted target
producer before ownership selection, or refuse an unsupported producer that
could affect the destination. Keep the fixed physical/singular cases.

Evidence: `$E/{plural-rule-copy-conflict,inferred-rule-copy-conflict,generated-lexer-copy-conflict,plain-copy-conflict}/result.json`.

**3. P1 — All three timeout helpers can return while owned children continue.**

`test_foundation.run_phase`, `r7a4_attacks.run_bounded`, and
`reproduce_foundation._run` now start a process group, send group SIGTERM,
and wait for the direct parent. SIGKILL is conditional on that parent's wait
(or pipe communication) timing out. If the parent exits promptly and a child
ignores SIGTERM, escalation is skipped.

Real controls passed a parent and child through each helper with a 0.2-second
limit. The child installed `SIG_IGN`, closed inherited output pipes in the
attack case, and wrote a marker after 0.8 seconds. All three helpers returned
at approximately 0.20 seconds and all three markers appeared. Default-signal
children were killed in the paired controls. A further ordinary child launched
with `start_new_session=True` also survived the outer phase and wrote its
marker. This matches the nested-session structure used when the attack helper
launches a validator inside the phase helper.

Locations: `test_foundation.py:25–44`, `r7a4_attacks.py:19–43`,
`reproduce_foundation.py:35–55`. Waiting for the group leader does not establish
that its group is gone. Nested owned sessions also need a cleanup protocol.
Keep termination propagation and escalation active after the leader exits;
verify the owned descendants have stopped before returning. Test default,
TERM-ignoring and nested-session children, while preserving direct status and
diagnostic semantics. Signal only processes owned by the invocation.

The existing R7a16 cleanup test covers only the default-child case and passes.
Actual positive exit 0 and negative exit 7 are preserved by `run_phase`, with
the expected diagnostic for 7. Timeout remains 124 with the expected diagnostic.
Every review child had a finite lifetime of at most three seconds; all had
exited by the post-probe check. No unrelated processes were signalled.

Evidence: `$E/runtime-probes.json`, `$E/extra-probes.json`, and their small
parent/child source files.

**4. P2 — Clean reproduction cannot reach its seal; comparison and measurement bindings remain incomplete.**

`reproduce_foundation.py:60–67` copies a fixed tool list into a temporary root
without Git metadata, then runs `make ... evidence verify`. But
`artifact_evidence.py:36–38` requires `git -C ROOT rev-parse HEAD`. A lightweight
execution of that exact seal writer in the metadata-free review copy, with all
its real input files present, exits 1 because Git exits 128:

```text
fatal: not a git repository (or any of the parent directories): .git
```

This confirms a deterministic prerequisite failure without running the costly
double generation. Pass authenticated implementation identity explicitly or
provide a clean checkout tied to it; do not infer identity from an unrelated
working directory.

The new driver does improve the intended scope from archive/inventory only to
two fresh foundation/Dune/inventory generations, bounded at 900 seconds each
and 1900 seconds outside. It still compares only the four `COMPARE_FILES`
(`:26–27`), excluding the seal, scope and implementation bindings. It compares
fresh outputs to each other without requiring them to equal the supplied
candidate's corresponding artifacts. Its command list is static, and
`current_candidate_bound: true` is not such a comparison. The validator still
does not verify receipt/reproduction lineage or command/measurement evidence.

The seal's fixed tool set omits the changed reproduction, phase and attack
runners. The preserved R7a15 measurement logs still establish the previous
228.698-second attack split and support separate 120/300/60-second budgets
with 420 seconds outside. Instrumentation remains default-off and its tests
pass. Neither the new driver nor the inherited receipt binds those logs and
their actual commands/exit receipts. Copied log hashes in `$E/extra-probes.json`
match the R7a15 review, including:

```text
f20e9bc9d3849ff29f3d54e81c6252c8152284235ed3efa515fdba0bb704bc7b  instrumented attacks
150753a24b0c1a4739536a43f6843c69c9a4123dcb4f5d2aaea0faf50cf58efc  post-budget check
ae8aa9a5953c1667ba91e6b10626dc0493e5d8a3bdd8be84a3967c4d0ece148d  post-seal validator
```

No new performance comparison or complete reproduction is claimed. Evidence:
`$E/extra-probes.json` and `reproduction-seal-preflight.log`.

**5. P2 — Ancestor bytes are now authenticated, but the claimed configuration audit is still only a hash list.**

All eight current support records match their pinned Git blob, SHA-256 and
byte length. Both producer and checker read `src/dune` and `test/dune`; denying
either blob causes both paths to fail. The previous omitted-input defect is
fixed. Language 3.0 and installed executable 3.18.2 remain separately bound.

The remaining issue is semantic closure: `support_manifest.py:73–100` and
`dune_checker.py:642–670` still build `configuration_audit` from four fixed
path/blob/hash triples. They do not inspect ancestor fields or record their
scope/effect. The authenticated root file has dev/release `env` flag settings;
`src/dune` has `include_subdirs no` followed by unrelated libraries/executables;
`test/dune` has unrelated tests/rule. A complete audit must distinguish these
governing settings from unrelated compilation stanzas and establish any
include/context inputs or their absence. Merely enrolling the missing filenames
does not implement the R7a15 audit requirement. Do not add the unrelated
ancestor stanzas to CardaLog ownership or to the physical denominator.

The fresh sidecar still has two copied units and six owning-test edges, with
separate generated-byte obligations. No wrapper/export or installed-client
acceptance follows from these records. Raw authenticated files and Git call
traces are retained in `$E/support-*` and `$E/audit.json`.

**6. The unchanged test failures include stale expectations, not a reason to accept the code.**

The R7a14 exact-record test is stale: its two expected records omit
`source_span` and `coordinate_system`. The reported offsets are still 57–73
and 79–86, and direct byte slicing confirms them. Adding the two explicit
fields preserves and strengthens the intended exact-record assertion.

Running each R7a14 test separately reveals two more old expectations hidden
behind that first failure. The negative list rejects `echo %{test}`, although
semantic authority `85010f58d` and installed Dune establish it as a valid test
action. Move it to a positive binding control; retain all actually illegal
positions. The support test supplies no Git authority and lists only five
support inputs. With an explicit authority it reaches, then fails, that stale
list. Supply the independent authority and expect all eight authenticated
support paths while keeping `len(scope) == 171` and `physical == false`.

That file also contains `(deps hidden.ml)` in a **library** positive fixture.
Installed Dune rejects that field. Removing it from the library while keeping
the ordinary rule's dependency preserves the intended check that a data
reference does not create module ownership. This fixture correction does not
excuse the production field-legality defect in finding 1.

The budget tests mock `subprocess.run`; production now uses `Popen.wait`.
Consequently they really launch nonexistent `phase.py`, receive status 2,
and fail the expected 124/7 checks. Mock the new boundary while preserving
those exact statuses, diagnostics and finite budgets. This is a stale test seam.
It is separate from the real cleanup defects demonstrated in finding 3. The
minimal mock repair below must not replace real child-cleanup regressions.

The following diffs are **unapplied proposals**. No candidate or test source
was changed. Applying them needs explicit user approval under the supplied rule
“Never change tests ... unless the user explicitly approves” and the review's
explicit no-test-edit instruction. Approval of these diffs alone would not
approve regeneration or the candidate.

```diff
--- a/r7a14_red_tests.py
+++ b/r7a14_red_tests.py
@@ -43,0 +44,2 @@
+                "source_span": [57, 73],
+                "coordinate_system": "utf8-byte-offsets",
@@ -51,0 +54,2 @@
+                "source_span": [79, 86],
+                "coordinate_system": "utf8-byte-offsets",
@@ -80 +83,0 @@
-        b"(test (name smoke) (action (echo %{test})))",
@@ -93,0 +97,11 @@
+def test_echo_test_template_is_bound() -> None:
+    data = b"(test (name smoke) (action (echo %{test})))"
+    for item in both_stanzas(data):
+        assert len(item["templates"]) == 1
+        assert item["templates"][0]["kind"] == "test"
+        assert item["templates"][0]["action_path"] == ["action", "echo", "arg", "0"]
+        assert item["test_bindings"] == [
+            {"name": "smoke", "mode": "exe", "target": "_build/default/smoke.exe"}
+        ]
+
+
@@ -105 +119 @@
-            "(library (name x) (modules good) (deps hidden.ml))\n"
+            "(library (name x) (modules good))\n"
@@ -146 +160,2 @@
-    certificate = reconstruct_dune_certificate(root / "source", scope)
+    repo = "/Users/angerman/Projects/zw3rk/cabol"
+    certificate = reconstruct_dune_certificate(root / "source", scope, repo)
@@ -148,0 +164 @@
+        "dune",
@@ -150,0 +167,2 @@
+        "src/dune",
+        "test/dune",
@@ -159 +177 @@
-    compare_dune_certificate(certificate, reconstruct_dune_certificate(root / "source", scope))
+    compare_dune_certificate(certificate, reconstruct_dune_certificate(root / "source", scope, repo))
```

```diff
--- a/test_harness_budgets.py
+++ b/test_harness_budgets.py
@@ -7,0 +8 @@
+import signal
@@ -37 +38,4 @@
-    with mock.patch.object(harness.subprocess, "run", side_effect=error):
+    process = mock.Mock(pid=12345)
+    process.wait.side_effect = [error, -signal.SIGTERM]
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness.os, "killpg"):
@@ -47,2 +51,3 @@
-    completed = subprocess.CompletedProcess(["python3", "phase.py"], 7)
-    with mock.patch.object(harness.subprocess, "run", return_value=completed):
+    process = mock.Mock()
+    process.wait.return_value = 7
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process):
```

**7. Verified preservation, focused results, and the remaining gate.**

The UTF-8 defect is fixed for the reviewed sources. Both implementations now
convert offsets through the byte-preserving cleaned text. The exact R7a15
Unicode-comment witness, Unicode strings, combined accented/Korean/emoji
comments and strings, quoted templates, and two separate test stanzas all have
correct direct source-byte slices. All 46 pinned occurrences slice exactly;
there remain 25 test and 21 dependency occurrences. Dependency edges retain
`ownership: false`. The fresh producer sidecar equals independent reconstruction.

The checker imports no producer semantic module; its only import from
`support_manifest` is `PIN`. This module separation is useful. Its repeated
lexical/grammar/conflict algorithms nevertheless accept the same invalid source
witnesses as the producer. The independent installed-Dune oracle disproves their
agreement as a semantic acceptance argument. The action tree and context audit
must also be independently reconstructed, not just hashed or copied.

Independent pinned Git selection and byte comparison confirm all 171 physical
rows and scope path hash
`1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`
(the manifest's newline-terminated path encoding). A fresh read-only run of the
unchanged independent inventory binary on the exact 124 pinned hosts exits 0
and is byte-for-byte equal to the retained inventory, SHA-256
`ba8845bb3d58554e3734e98215272f5423fc054a7837da523d52d6ccfe4ee58b`.
It takes 4.325 seconds under a 60-second bound; no speed comparison is implied.

| Physical rows | Hosts | Applications | Patterns | Binders | Forms | Module declarations | Signature declarations |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 171 | 124 | 36,198 | 42,402 | 22,925 | 15,648 | 315 | 2,903 |

The fresh Dune-only sidecar retains two copied units, four generated-target
context obligations, two copy-byte obligations, two installed-client context
obligations and the shared C–F blocker. Qualification remains partial.

These counts are compatible with the old seal; the **seal itself is not current**.
Five of its 18 hashes differ from the candidate: `Makefile`, `dune_checker.py`,
`dune_ownership.py`, `dune_parse.py`, and `support_manifest.py`. The inherited
receipt's seven artifact hashes still match the inherited artifacts. Seal,
receipt and reproduction all name old tool commit `0a563830bec7424b2c38e3207390fe57ed263147`.
The current immutable validator exits 1 at `FAIL: hash evidence Makefile`.
Comparing the old Dune sidecar to current reconstruction independently fails
at `dune_context`. This is expected for an unregenerated correction; it cannot
serve as R7a16 acceptance. Do not hand-edit its receipt into a current claim.

Focused Make targets ran serially in a byte-identical copy at
`$E/focused-copy`, because older OCaml fixture compiles write intermediates
beside their input source. Python bytecode was disabled for the Make runs.
Each target was invoked separately so an early failure could not hide later
results. Commands and complete outputs are in `$E/focused.json`:

| Exact command | Outcome |
|---|---|
| `make -j1 r7a5-focused` | Exit 0 |
| `make -j1 r7a6-focused` | Exit 2: inherited recursive Make directory banners break its one-line dry-run assertion |
| `make --no-print-directory -j1 r7a6-focused` | Exit 0; no test edit needed for this invocation issue |
| `make -j1 r7a7-focused` | Exit 0 |
| `make -j1 r7a8-focused` | Exit 0; retained `write-file` control restored |
| `make -j1 r7a9-focused` | Exit 0; retained declaration/ownership controls preserved |
| `make -j1 r7a10-focused` | Exit 0 |
| `make -j1 r7a11-focused` | Exit 0 |
| `make -j1 r7a12-focused` | Exit 0 |
| `make -j1 r7a13-focused` | Exit 0 |
| `make -j1 r7a14-focused` | Exit 2 at stale exact-record assertion; individual failures described above |
| `make -j1 r7a15-focused` | Exit 0 |
| `make -j1 r7a16-focused` | Exit 0 |
| `python3 -B test_harness_budgets.py` | Exit 1 at stale timeout mock |
| `python3 -B test_r7a4_instrumentation.py` | Exit 0 |
| `python3 -B tdd_red_tests.py` | Exit 0 |

Make recipes retain their own 60–240-second bounds; each review driver
invocation additionally had a 260-second limit. The three Python controls
above had the same finite outer limit. Adapter/source-order unit suites ran
through R7a5 and R7a7. The normal `check` target still does not run these
focused targets or the budget/instrumentation unit scripts, so its success
would not prove regression closure even after code correction and resealing.

Other exact review commands and bounds:

| Command | Bound | Outcome |
|---|---:|---|
| `python3 -B $E/controls.py` | `timeout --kill-after=5s 180` | Exit 0; 56 actual-source controls recorded |
| `python3 -B $E/audit.py` | `timeout --kill-after=5s 120` | Exit 0; physical/support/seal audit and Dune-only producer/checker comparison |
| `python3 -B $E/runtime-probes.py` | `timeout --kill-after=5s 25` | Exit 0; paired cleanup outcomes and status controls recorded |
| `python3 -B $E/extra-probes.py` | `timeout --kill-after=5s 40` | Exit 0; nested-session leak, seal prerequisite failure, explicit-authority stale support test and log hashes recorded |
| `python3 -B artifact_evidence.py` in the metadata-free copy | Python subprocess 10s | Exit 1, underlying Git exit 128; no full generation |
| `python3 -B validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol` in the candidate | `timeout --kill-after=5s 120` | Exit 1; stale Makefile seal hash |
| `build/independent_inventory source <124 exact pinned paths>` using absolute candidate paths | Python subprocess 60s | Exit 0; bytes and counts equal retained inventory; complete argv in `$E/current-inventory.json` |
| `git diff --check 4fbd934..2d2a0bf` | Short read-only Git command | Exit 0 |

No full report regeneration, archive double reproduction, 32-case mutation
suite, R7a4 attack gate, repository/corpus/frontend/Lean/Blaster build,
integration or push was run. The actual-source probes and focused suites are
sufficient to reject this code without that work.

**8. Candidate integrity and disposition.**

All 278 tracked candidate files match their pre-review hashes and its HEAD is
unchanged. One review helper that invoked individual tests omitted Python's
bytecode flag and created four untracked CPython 3.12 cache files. Their exact
bytes/hashes were preserved under `$E/incidental-python-products`; only those
four newly created files were removed. No source, test, sealed artifact or
pre-existing cache file was edited. Candidate `git status --short` is clean.

Controller preflight was branch `integration/four-language-completion-20260908`,
HEAD `9f73edc6b1cf2abe7c18ab4a40121562d1f7ae90`, with the pre-existing modified
migration ledger. Its SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed, using `git commit --only`; the ledger is not
staged or modified. No candidate commit is approved for an accepted-package
cherry-pick.

Preserve this rejected candidate. Continue bounded correction of findings 1–5
in its owning worktree, with real source and subprocess controls. Obtain the
user's explicit approval for the exact test repairs, then rerun the complete
focused set and obtain fresh code review. Only after those conditions pass
should the controller schedule full clean reproduction and current evidence
sealing. The two stale test files are real maintenance issues; they are not the
sole barrier to that next gate.
