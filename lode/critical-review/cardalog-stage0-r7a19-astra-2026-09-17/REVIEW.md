REJECT. R7a19 is not independently acceptable. Nested helper ownership and
large-pipe drainage are corrected, and the exact prior stanza-grammar witnesses
now refuse. However, a genuine new seal fails its verifier, a freshly generated
pinned Dune certificate fails its independent comparison, reproduction is still
not a closed qualification sequence, and strict receipt/grammar checks remain
incomplete. Approval of held tests is not the sole remaining blocker. Do not
integrate this candidate or grant a heavy regeneration lease.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a19-luna`, branch
`family/cardalog-stage0-r7a19-luna`, HEAD
`8d7af3c3a7e972a54af86dbb06ef0dfa811a83d2`, base
`6268b359302dbd560edcd2dbbdce101d1f054213`. Reviewed commits:

```text
d62d227  test: add CardaLog R7a19 blocker controls
d31def2  fix: close CardaLog R7a19 foundation blockers
58e75c5  refactor: isolate CardaLog pipe drainers
8d7af3c  fix: bind reproduction tool provenance
```

Authority: applicable agent instructions; the locked five-language goal and
Phase 8 language/evidence boundaries; `STAGE0-WORK-ORDERS.md`; the shared
OCaml host-evidence design; semantic correction `85010f58d`; and the complete
[R7a18 rejection](../cardalog-stage0-r7a18-astra-2026-09-17/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review neither changes locked
semantics nor accepts shared C–F, R7b/R7c, or Stage 0.

Raw drivers, sources, certificates, command vectors, results and logs are at
`/tmp/cardalog-r7a19-astra-review` (`$E`). Tiny Dune controls use installed
Dune 3.18.2, `(lang dune 3.0)`, `--no-config --cache=disabled -j 1`, and ten-second
subprocess limits. All probes and focused targets ran serially.

**1. P1 — The real seal and verifier disagree on the required tool set.**

In a metadata-free scratch copy, the unchanged `artifact_evidence.py` succeeds
with the actual candidate repository and HEAD. Immediately running the unchanged
`validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol
--candidate-repo /tmp/cabol-cardalog-stage0-r7a19-luna` rejects that fresh seal:

```text
FAIL: candidate tool blobs are incomplete
```

`artifact_evidence.tool_files` and `reproduce_foundation.TOOL_FILES` contain 16
implementation files. `validate_candidate_provenance` requires
`EXPECTED_FILES[:17]`, whose seventeenth item is `scope.json`. Thus neither real
producer can satisfy its verifier's new provenance check. This occurs before
old reproduction evidence or any expensive host reconstruction is read. It is
not an expected refusal of inherited artifacts.

Define and check the exact intended tool/source sets consistently. Do not
weaken completeness to make this pass. A real generated seal and reproduction
object must pass their own strict schema and Git-identity checks, with paired
missing/extra/changed-field refusals.

The prior missing repository, missing/malformed/invented commit, wrong repository,
old tool commit and altered `freeze_scope.py` controls all still refuse. Exact
HEAD and unchanged tools seal successfully. This preserves a useful real Git
boundary, but does not resolve the set disagreement.

Code: `validate_foundation.py:28–39,98–100`, `artifact_evidence.py:18–26,76–95`,
`reproduce_foundation.py:21–28,245–246`.
Evidence: `$E/provenance-current.{py,json,log}`, `$E/real-seal.json`.

**2. P1 — The independent ancestor audit was not corrected; pinned reconstruction now disagrees.**

A source-only Dune generation from the exact 171-row pinned scope succeeds.
Independent reconstruction succeeds separately. The real comparison rejects:

```text
dune certificate comparison mismatch: dune_context
```

All other top-level fields compare equal: original Dune files, module ownership,
support inputs, template bindings, copies, obligations, gaps and qualification
status. The failure is specifically the governing context. The producer now
records the actual pinned root's complete `dev` and `release` profiles:

```json
[
  {"profile":"dev","expression":"(:standard)","source_span":[6,33]},
  {"profile":"release","expression":"(:standard)","source_span":[35,66]}
]
```

The checker still records only:

```json
[{"profile":"dev","expression":"(:standard","source_span":[0,33]}]
```

`dune_checker._authenticated_support` retains the R7a18 regex audit unchanged.
Its release-only change and multiline-flags omissions remain. It still accepts
recursive `(include dune)` and unknown `(banana whatever)`, and still refuses
the legal comment `; (include absent.inc)`. The producer fixes these exact
controls. These observations use tiny authenticated Git repositories with
locally selected pins, not forged acceptance at the production source pin.

The new producer parser also needs correction before it is a reliable model
for an independent implementation:

| Tiny root configuration | Producer audit | Actual Dune |
|---|---|---|
| `(env (dev (flags (:standard))))` | Complete profile | Accepts |
| Same profile with `; comment` immediately before its closing parentheses | Refuses `unsupported env profile field` | Accepts |
| Top-level `)` | Does not advance; outer one-second limit returns 124 | Refuses unmatched parenthesis |
| `(env (dev (flags ("\q"))))` | Accepts invalid escape | Refuses unknown escape |
| Two `flags` fields in one profile | Accepts both as effects | Refuses duplicate field |

`_sexps.one` can return an empty atom with its input index unchanged.
The caller repeatedly appends it for a stray top-level right parenthesis.
The string branch skips escaped bytes without validating them. Configuration
validation still needs proper field/cardinality checks and complete supported
context semantics. `dune-project` remains a whole-file metadata label, and
`src/dune` still recognizes `include_subdirs` with a regex.

Keep the independent comparison strict. Add production-path controls for the
exact pinned audit, source-located profiles, legal comments, malformed syntax,
include closure and cycles, before running expensive generation.

Code: `support_manifest.py:71–180,203–223`, `dune_checker.py:854–940`.
Evidence: `$E/audit.json`, `$E/pinned-structure.json`,
`$E/config-controls.{py,json}`, `$E/config-parser-current.{py,json}`.

**3. P1 — Reproduction order, authority, and receipts are still incomplete.**

The exact local cycle inside `_clean_generation` is removed: its command now
ends with `analyze evidence`, without `verify`. That is a real improvement.
The complete qualification path still does not close:

- `make check` schedules `analyze evidence verify test mutate reproduce`.
  `verify` requires `out/reproducibility.json` before `reproduce` creates it.
  The reproduction driver does not verify its completed output afterwards.
  A fresh run cannot establish its required reproduction evidence through this
  target, and an old receipt must not satisfy the prerequisite.
- Make now passes source/candidate repository and commit to the test and attack
  recipes. Their verifier argv includes `--candidate-repo`. The earlier normal
  test/attack repository-loss defect is corrected.
- Reproduction still ignores `make REPO=...` unless the caller separately sets
  `CARDALOG_AUTH_REPO` or supplies the script's `--repo`. Its recipe supplies
  neither. A recipe-environment probe shows `REPO` reaches the process, but the
  real argument parser selects the hardcoded controller repository instead.
- Both reproduction and verification ignore the independently supplied
  `CARDALOG_CANDIDATE_COMMIT`. Reproduction reads `ROOT`'s HEAD; verification
  takes the commit from the submitted seal. A bounded entry-point interception
  supplied `6268b35...` and observed both authenticate `8d7af3c...` instead.
  The verifier probe added only the missing authentic `scope.json` blob in a
  scratch seal to reach that boundary, and stopped before corpus verification.

Pass and enforce the independently selected source authority and implementation
pin through every phase. Use an acyclic sequence with final verification after
real reproduction production. A Make environment variable that a consumer
ignores is not pin enforcement.

The new receipt validator rejects the old skeletal object, but checks mostly
shape and hexadecimal length. Its actual public validation functions accept a
synthetic object with all of the following defects at once:

```text
all 17 claimed tool blob IDs = 0000000000000000000000000000000000000000
first generation: each of six hashes = 64 zeroes
second generation: each of six hashes = 64 ones
four receipts: argv=[null,42,{}], cwd=/not/a/reproduction/root,
               exit=false, timeout_seconds="not-a-budget",
               stdout_sha256=64 zeroes, stderr_sha256=64 zeroes
commands=[null,null,null,null]
no archive_sha256, inventory_sha256, current_candidate_bound, or actual logs
```

This is a validation-function acceptance, not a claim that the complete verifier
passes: findings 1–2 independently block it. The separate Git authentication
checks real tool bytes, but never compares the claimed `tool_blobs` values to
those Git objects. The validator also never compares the two generations to
each other or current files, checks their actual command sequence/budgets,
binds log hashes to retained logs, or reads `r7a7-receipt.json`.

The producer itself emits an inaccurate archive receipt. Its actual calls are
`git -C <authority> archive --format=tar <PIN>` and a separate
`build/analyzer <scratch> <124 paths>`. Its receipt claims the single command
`git archive --format=tar <PIN> analyzer`, with timeout zero, no analyzer
receipt, and an assumed empty stderr digest. Clean generation `_run` hashes
actual temporary logs, but discards them and omits the supplied environment.
Replace descriptive receipt fields with exact executed commands, bounded
budgets, environment/source bindings, measured outcomes and verifiable logs.
Reconstruct expected evidence independently and compare it completely.

Code: `Makefile:25–34`, `reproduce_foundation.py:137–257`,
`validate_foundation.py:28–68,89–112`, `test_foundation.py:24–27`,
`r7a4_attacks.py:252–253`.
Evidence: `$E/provenance-current.json`, `$E/synthetic-invalid-reproduction.json`,
`$E/authority-current.{py,json}`. Archive/analyzer calls were intercepted for
receipt inspection; no corpus archive reproduction or analyzer rerun occurred.

**4. P1 — Exact old grammar witnesses are fixed, but the admitted grammar remains unsound.**

Both source paths now refuse all R7a18 malformed cardinality, foreign-language,
foreign `modes`/`c_flags`, public-name length, whitespace-name and invalid
library-escape witnesses. Valid public libraries, packages, aliases and foreign
libraries still parse, including `flags (:standard -O2)` and `include_dirs .`.
The unchanged R7a10 focused target passes.

Adjacent controls still produce certificates and independent reconstructed
facts from malformed admitted syntax:

| Fragment in an otherwise tiny valid project | Installed Dune refusal |
|---|---|
| Library `(name bad-name)`, `(name bad/name)`, `(name @bad)` | Invalid library name |
| Library `(public_name "")` | Invalid library name |
| Rule `(alias "")`, `(alias bad/name)` | Invalid alias name |
| Rule `(target "")` | Target outside the current directory |
| Foreign library `(extra_objects (nope))` | Unknown field `extra_objects` |
| Foreign library `(flags "\q")` or `(include_dirs "\q")` | Unknown quoted escape |
| Foreign library `(include_dirs (bad))` | Unexpected list |
| `(copy_files "\q")` | Unknown quoted escape |

Every row is admitted by both production source parsers; actual Dune refuses.
Full certificate comparison currently fails at the unrelated `dune_context`
defect in finding 2, so these are not reported as successful whole-verifier
acceptances. Fixing that comparison alone will expose these invalid facts.
The tests include an actual `smoke.opam`, avoiding missing-package ambiguity.

Whitespace rejection is insufficient name validation. Lexical escape validation
must not depend on whether a particular consumer later decodes an atom. Validate
all admitted fields and constructors, or give a precise unsupported refusal.
The valid byte-executable control is explicitly unsupported by this bounded
analyzer; it is not classified here as a malformed-input acceptance or a new
regression.

Code: `dune_parse.py:373–450`, `dune_checker.py:361–441`.
Evidence: `$E/grammar-extra.json`, `$E/grammar-current.{py,json}` and each
`r7a19-extra-*/result.json`.

**5. Independently confirmed corrections and retained facts.**

All nine inner/outer combinations of `run_phase`, `run_bounded`, and `_run`
now preserve the successful parent and its result marker. Direct exit 0 and
exit 7 retain the expected status and diagnostic. Direct timeout, TERM-ignoring
children, nested timeout, detached timeout and early-parent-exit probes all
remove the observed descendants: no child is alive at return in the nested
matrix and no delayed marker appears. No cleanup warning was observed.
The helpers now check cleanup results rather than discarding them.

The attack helper captures all 1,000,000 stdout bytes, all 1,000,000 stderr
bytes, and both million-byte streams in one command, with exit 0 and no timeout
under the unchanged two-second budget. The 10-byte positive also passes.
These are real process tests, not replacement mocks. No unrelated process was
signalled. No general performance claim follows from these tiny controls.

Quoted literal actions, Unicode strings/comments, quoted environment values,
escaped-percent and hex-percent literals, whole-token templates and `write-file`
literals retain JSON-stable stanza trees. All 46 pinned action-tree template
spans and all 46 separate binding spans slice the original whole file exactly
(25 test bindings and 21 dependency bindings). The Unicode adjacent controls
also retain correct UTF-8 byte coordinates. Pinned producer/checker records
agree on every top-level field except the governing context named above.

Plain `copy_files` retains its constructor, `origin.kind: copy_files` and
`line_directive: false`. Actual tiny Dune builds prove its bytes equal the
source; `copy_files#` instead prepends
`# 1 "test/family/family_frozen_data.ml"`. Duplicate, physical-source,
singular/plural/inferred-rule, lexer and mixed-copy collisions still refuse.
The two pinned copies retain separate generated-byte obligations. Dependencies
remain nonownership facts. All eight support rows match pinned Git objects,
hashes and lengths; denied support blobs fail both reconstruction paths.

Evidence: `$E/nested-success.json`, `$E/runtime-probes.json`,
`$E/nested-probes.json`, `$E/pipe-controls.json`, `$E/controls-summary.json`,
`$E/adjacent-summary.json`, `$E/extra-probes.json`, `$E/pinned-structure.json`.

**6. Held tests: exact current proposals, not applied.**

The R7a6, R7a9 and R7a14 failures remain stale expectations/fixtures at the
specific seams below. They must not be used to hide findings 1–4.

- R7a6: preserve the one-command read-only verification assertion; recognize
  its explicit authority wrapper.
- R7a9: reject invalid `(rule (modules unrelated))`; retain a legal ordinary
  rule as the nonownership positive. All declaration fixtures still pass.
- R7a14: add the exact new byte-coordinate fields, move only legal
  `echo %{test}` to a positive binding assertion, remove only illegal library
  `deps`, and pass authority/expect all eight support inputs. All original
  semantic negative controls and the 171 physical rows remain.
- Harness budgets: replace obsolete `subprocess.run` mocks at the actual
  poll/deadline seam. Preserve status, diagnostics and 120/300/60 budgets;
  assert cleanup and direct-child wait. The Make assertion also needs to
  recognize the authority wrapper without changing its 420-second budget.
  The earlier `Popen.wait` timeout mock remains invalid because it intercepts
  the helper's own `ps` subprocesses.

All 21 proposed test functions pass when evaluated in memory. No retained test
file was changed. The R7a14 pinned comparison reconstructs with the checker
on both sides; its proposed pass does not test the real producer/checker context
mismatch. Add a separate production-path regression for finding 2.

The complete minimal current diffs follow. They require the held approval and
must be reassessed if production recipe shape changes. Evidence:
`$E/held-tests.{py,json}`, `$E/held-test-repairs.diff`.

```diff
--- a/r7a6_red_tests.py
+++ b/r7a6_red_tests.py
@@ -19,7 +19,9 @@
         capture_output=True, check=True,
     )
     lines = [line for line in result.stdout.splitlines() if line.strip()]
-    assert len(lines) == 1 and lines[0].startswith("timeout 120 python3 validate_foundation.py --repo "), lines
+    assert len(lines) == 1 and lines[0].startswith("timeout 120 env CARDALOG_CANDIDATE_REPO="), lines
+    assert " python3 validate_foundation.py --repo " in lines[0], lines
+    assert " --candidate-repo " in lines[0], lines
 
 
 def test_producer_and_independent_binder_rows_agree() -> None:

--- a/r7a9_red_tests.py
+++ b/r7a9_red_tests.py
@@ -105,7 +105,15 @@
     assert absent["modules_present"] is False
     assert empty["modules_present"] is True
     assert not owns_module(empty, "unrelated")
-    false_kind = parse_stanza(b"(rule (modules unrelated))", 0, len(b"(rule (modules unrelated))"))
+    invalid = b"(rule (modules unrelated))"
+    try:
+        parse_stanza(invalid, 0, len(invalid))
+    except ValueError:
+        pass
+    else:
+        raise AssertionError("illegal rule modules field was accepted")
+    valid = b"(rule (alias runtest) (action (echo okay)))"
+    false_kind = parse_stanza(valid, 0, len(valid))
     assert not owns_module(false_kind, "unrelated")
 
 

--- a/r7a14_red_tests.py
+++ b/r7a14_red_tests.py
@@ -41,6 +41,8 @@
                 "action_path": ["action", "setenv", "value"],
                 "start": 57,
                 "end": 73,
+                "source_span": [57, 73],
+                "coordinate_system": "utf8-byte-offsets",
             },
             {
                 "kind": "test",
@@ -49,6 +51,8 @@
                 "action_path": ["action", "setenv", "action", "run", "program"],
                 "start": 79,
                 "end": 86,
+                "source_span": [79, 86],
+                "coordinate_system": "utf8-byte-offsets",
             },
         ]
         assert item["test_bindings"] == [
@@ -77,7 +81,6 @@
         b"(library (name x) (modules %{env:MODULE=good}))",
         b"(rule (action (run %{test})))",
         b"(rule (action (run %{unknown})))",
-        b"(test (name smoke) (action (echo %{test})))",
         b"(test (name smoke) (action (setenv %{dep:name.txt} VALUE (run %{test}))))",
         b"(test (name smoke) (action (run (echo %{dep:arg.txt}))))",
     )
@@ -91,6 +94,17 @@
             raise AssertionError(f"R7a14 invalid template accepted: {data!r}")
 
 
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
 def test_escaped_percent_is_literal_and_not_a_template() -> None:
     data = b'(test (name smoke) (action (echo "\\%{test}" "\\x25{dep:nope}")))'
     producer, checker = both_stanzas(data)
@@ -102,7 +116,7 @@
     with tempfile.TemporaryDirectory(prefix="cardalog-r7a14-source-") as td:
         root = pathlib.Path(td)
         (root / "dune").write_text(
-            "(library (name x) (modules good) (deps hidden.ml))\n"
+            "(library (name x) (modules good))\n"
             "(rule (deps hidden.ml) (action (run %{dep:hidden.ml})))\n"
         )
         (root / "good.ml").write_text("let value = 1\n")
@@ -143,11 +157,15 @@
 
     root = pathlib.Path(__file__).parent
     scope = json.loads((root / "scope.json").read_text())["rows"]
-    certificate = reconstruct_dune_certificate(root / "source", scope)
+    repo = "/Users/angerman/Projects/zw3rk/cabol"
+    certificate = reconstruct_dune_certificate(root / "source", scope, repo)
     assert len(scope) == 171
     assert [row["path"] for row in certificate["support_inputs"]] == [
+        "dune",
         "dune-project",
         "examples/family/contracts/FC04-nft-mint-one-shot/STATUS.md",
+        "src/dune",
+        "test/dune",
         "test/family/family_frozen_data.ml",
         "test/family/family_strict_json.ml",
         "test/family/frozen_semantic_cases.json",
@@ -156,7 +174,7 @@
         "family_frozen_data", "family_strict_json"
     ]
     assert all(unit["physical"] is False for unit in certificate["derived_units"])
-    compare_dune_certificate(certificate, reconstruct_dune_certificate(root / "source", scope))
+    compare_dune_certificate(certificate, reconstruct_dune_certificate(root / "source", scope, repo))
 
     for mutate in ("obligation-delete", "obligation-duplicate", "obligation-resolve",
                    "support-substitute", "copy-source-substitute"):

--- a/test_harness_budgets.py
+++ b/test_harness_budgets.py
@@ -5,7 +5,7 @@
 import importlib.util
 import io
 import pathlib
-import subprocess
+import signal
 from unittest import mock
 
 
@@ -32,11 +32,18 @@
 
 def test_phase_timeout_is_fail_closed_with_diagnostic() -> None:
     harness = load_harness()
-    error = subprocess.TimeoutExpired(["python3", "phase.py"], 120)
+    process = mock.Mock(pid=12345)
+    process.poll.return_value = None
+    process.wait.return_value = -signal.SIGKILL
     stderr = io.StringIO()
-    with mock.patch.object(harness.subprocess, "run", side_effect=error):
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness, "_owned_pids", return_value=set()), \
+            mock.patch.object(harness, "_terminate_owned", return_value=True) as cleanup, \
+            mock.patch.object(harness.time, "monotonic", side_effect=[0.0, 120.0]):
         with contextlib.redirect_stderr(stderr):
             status = harness.run_phase("validate_foundation", ["python3", "phase.py"], 120)
+    cleanup.assert_called_once()
+    process.wait.assert_called_once()
     assert status == 124
     assert "FAIL foundation phase validate_foundation timed out after 120s" in stderr.getvalue()
 
@@ -44,8 +51,11 @@
 def test_phase_nonzero_is_preserved_with_diagnostic() -> None:
     harness = load_harness()
     stderr = io.StringIO()
-    completed = subprocess.CompletedProcess(["python3", "phase.py"], 7)
-    with mock.patch.object(harness.subprocess, "run", return_value=completed):
+    process = mock.Mock(pid=12345)
+    process.poll.return_value = 7
+    process.wait.return_value = 7
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness, "_owned_pids", return_value=set()):
         with contextlib.redirect_stderr(stderr):
             status = harness.run_phase("r7a4_attacks", ["python3", "phase.py"], 300)
     assert status == 7
@@ -54,7 +64,7 @@
 
 def test_make_test_has_finite_headroom_budget() -> None:
     makefile = (ROOT / "Makefile").read_text()
-    assert "@timeout 420 python3 test_foundation.py" in makefile
+    assert '@timeout 420 env CARDALOG_AUTH_REPO="$(REPO)" CARDALOG_CANDIDATE_REPO="$(CARDALOG_CANDIDATE_REPO)" CARDALOG_CANDIDATE_COMMIT="$(CARDALOG_CANDIDATE_COMMIT)" python3 test_foundation.py' in makefile
 
 
 if __name__ == "__main__":
```

**7. Verification and scope.**

Focused targets ran serially in a byte-identical scratch copy, with an outer
260-second subprocess limit and their unchanged Make recipe limits. The driver
had an outer 900-second limit. The held targets were reassessed function by
function in memory, as above, without changing their files.

| Exact command | Result |
|---|---|
| `make --no-print-directory -j1 r7a5-focused` | 0 |
| `make --no-print-directory -j1 r7a7-focused` | 0 |
| `make --no-print-directory -j1 r7a8-focused` | 0 |
| `make --no-print-directory -j1 r7a10-focused` | 0 |
| `make --no-print-directory -j1 r7a11-focused` | 0 |
| `make --no-print-directory -j1 r7a12-focused` | 0 |
| `make --no-print-directory -j1 r7a13-focused` | 0 |
| `make --no-print-directory -j1 r7a15-focused` | 0 |
| `make --no-print-directory -j1 r7a16-focused` | 0 |
| `make --no-print-directory -j1 r7a17-focused` | 0 |
| `make --no-print-directory -j1 r7a18-focused` | 0 |
| `make --no-print-directory -j1 r7a19-focused` | Scratch 2; unchanged candidate 0, explanation below |
| `python3 -B test_r7a4_instrumentation.py` | 0 |
| `python3 -B tdd_red_tests.py` | 0 |
| `git diff --check 6268b35..HEAD` in candidate | 0 |

R7a19's acyclic-generation test calls `git -C ROOT rev-parse HEAD` even after
replacing the generation runner. The metadata-free scratch run therefore stops
at that environmental dependency. The smallest repeat was
`timeout --kill-after=5s 130 make --no-print-directory -j1 r7a19-focused` in the
unchanged candidate, with bytecode writes disabled by its recipe: exit 0,
`PASS R7a19 red controls`. This is not counted as a code regression. Its passing
controls do not test a genuine producer seal against the verifier or both
ancestor-audit implementations.

The following drivers ran with `python3 -B $E/<script>` and the listed
`timeout --kill-after=5s` outer bounds. Every driver exited 0; the JSON and
report distinguish observed refusals from semantic passes.

| Script | Bound in seconds |
|---|---:|
| `nested-success.py` | 60 |
| `pipe-controls.py` | 20 |
| `runtime-probes.py` | 30 |
| `nested-probes.py` | 40 |
| `controls.py` | 180 |
| `adjacent.py` | 180 |
| `grammar-extra.py` | 150 |
| `config-controls.py` | 100 |
| `audit.py` | 120 |
| `extra-probes.py` | 60 |
| `test-review.py` | 60 |
| `provenance-current.py` | 120 |
| `grammar-current.py` | 120 |
| `config-parser-current.py` | 40 |
| `held-tests.py` | 90 |
| `authority-current.py` | 60 |

The configuration parser's unmatched-parenthesis child is deliberately bounded
at one second and returns 124; its enclosing observation driver returns 0.
Make recipe-transport probes used a Python argv/environment logger and omitted
prerequisite execution. They did not run the full test, mutation or reproduction
gates. The archive/analyzer receipt probe intercepted those subprocesses.

Pinned physical bytes still match Git, including the unchanged 171 rows and
path hash. Counts recomputed from the retained independent inventory remain:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The Dune sidecar remains partial, with two copied units, four generated-target
context obligations, two copy-byte obligations, two installed-client context
obligations and the shared C–F blocker. Seven of the 18 inherited sealed file
hashes differ from current files. The inherited seal, receipt and reproduction
still name `0a563830bec7424b2c38e3207390fe57ed263147`. They do not qualify
R7a19. No full regeneration, double reproduction, full mutation/attack gate,
corpus/frontend build, integration or push was run. The normal `check` target
still omits all focused targets and budget/instrumentation unit scripts.

A review-process deviation is recorded explicitly: the held R7a9 in-memory
assessment used the candidate's `ROOT`, so its OCaml commands rewrote four
adjacent compiler intermediates (`analyzer.cmi`, `analyzer.cmo`,
`independent_inventory.cmi`, `independent_inventory.cmo`). No source or test was
edited. After detection, all four outputs were restored byte-for-byte from the
pre-probe scratch copy. Final SHA-256 verification confirms all 281 tracked and
observed files equal the pre-review snapshot; candidate HEAD and clean Git
status are unchanged. Evidence: `$E/review-intermediate-restoration.json` and
`$E/final-integrity.json`. Future such assessments must bind fixture `ROOT`
to the scratch copy before invoking compilers.

The protected migration ledger is unchanged, SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The pre-existing ledger edit and untracked corpus-planning files were preserved.
Only this report is committed with `git commit --only`; the ledger is neither
staged nor modified.

Preserve this rejected candidate. The smallest next gate is real seal-to-checker
schema compatibility, exact pinned producer/checker Dune comparison, strict
receipt/current-authority tests, and the listed grammar/configuration controls.
Complete those bounded fixes, obtain explicit approval for the held test
repairs, run the retained focused gates, and obtain fresh immutable review
before any controller-scheduled heavy regeneration.
