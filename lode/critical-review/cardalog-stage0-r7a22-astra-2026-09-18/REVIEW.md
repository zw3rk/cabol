REJECT. R7a22 is not independently acceptable. It corrects the eight named
R7a21 governing-grammar witnesses, empty flags, direct effect order, quoted
flag boundaries, and the repeated-generation-root alias. However, its new
replay has an authentication gap and bypasses descendant cleanup. Governing
Dune grammar still accepts actual-Dune refusals, and includes still produce
incorrect context facts. Approval of the held tests is not the sole blocker.
Do not integrate, qualify the inherited artifacts, or grant a heavy regeneration
lease. The campaign lease was also occupied during this review.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a22-luna`, branch
`family/cardalog-stage0-r7a22-luna`, HEAD
`106abb40ef8d318b44df09986b126b6f9755077e`, base
`65d5dde98002cf72600531b4a5b01f995d9ffd86`. Reviewed commits:

```text
6607e9a test: add CardaLog R7a22 blocker controls
b2f02ff fix: align independent CardaLog Dune context audits
5d8bb71 fix: bind CardaLog R7a22 generation receipts
250f837 refactor: expose CardaLog R7a22 focused gate
69a74de refactor: advance CardaLog evidence schema to R7a22
106abb4 fix: preserve bounded generation test seam
```

Authority: applicable agent instructions; the locked five-language goal and
Phase 8 language/evidence boundaries; `STAGE0-WORK-ORDERS.md`; the shared
OCaml host-evidence foundation design; semantic authority `85010f58d`; and
[R7a21's complete rejection](../cardalog-stage0-r7a21-astra-2026-09-18/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review accepts no shared
milestone C–F, R7b/R7c, Stage 0, or change to locked language semantics.

Raw drivers, fixtures, source pins, receipts, command vectors, full logs and
results are retained in `/tmp/cardalog-r7a22-astra-review` (`$E`). Candidate
files were never edited. Focused targets ran serially in a separate local Git
scratch repository with byte-identical candidate inputs. Tiny Dune oracle
controls used installed Dune 3.18.2, language 3.0, `--no-config`,
`--cache=disabled`, `-j 1`, and ten-second limits. They inspected rules; they
ran no `dune build`. The controller explicitly permitted these tiny controls
while withholding the heavy lease.

**1. P1 — new trusted replay loses the required cleanup guarantee.**

`validate_foundation.py:59–79` introduces a new process runner using bare
`subprocess.run(..., capture_output=True, timeout=900)`. It does not use the
existing owned-process token, detached-descendant enumeration, cleanup,
cleanup-failure check or bounded post-exit observation.

A tiny Make fixture runs one Python parent, which starts a detached,
TERM-ignoring child in a persistent scratch directory. The parent waits until
the child writes its readiness/PID file. The child writes a forbidden marker
at 0.6 seconds and then exits by itself. The actual replay helper produces:

| Parent result | Replay result | Child marker after return |
|---|---|---|
| Success, expected output present | Accepts in 0.048 seconds | Present |
| Nonzero exit | Refuses in 0.047 seconds | Present |
| Deadline expiry | Refuses in 0.210 seconds | Present |

The success and nonzero probes run the real subprocess at its unchanged
900-second budget. Only the timeout probe substitutes a 0.2-second deadline
at the subprocess seam; it still launches a real process and child. No mock
pretends that cleanup occurred. All fixture processes are short-lived; no
unrelated process was signalled. The first unsynchronized prototype did not
establish child readiness on success and is retained as inconclusive. The
ready-child rerun above is decisive.

The existing helpers remain correct on the retained controls: R7a17 passes
its serial run and two repeats; ten original early-exit/inherited-pipe
reproduction cases preserve status 0, forbid the 0.7-second marker, and print
no cleanup warning at the original 0.5-second command budget. Nine nested
success combinations preserve their caller. Direct, nested and detached
negative controls remove observed descendants. The attack runner drains
1,000,000 bytes on stdout, stderr, and both streams at its original two-second
budget. This is a regression in the added replay path, not evidence that the
old cleanup correction failed.

Replay also introduces two 900-second generation commands inside the unchanged
120-second `make verify` recipe and the test harness's 120-second verification
phase. No full-generation duration was measured or inferred. Those nested
budgets do not demonstrate a safe aggregate deadline. Cleanup must work when
the enclosing verifier is interrupted, as well as on local completion. Do not
raise existing test budgets or weaken marker assertions to hide this problem.

Evidence: `$E/replay-ready-controls.{py,json,log}`,
`$E/replay-controls.{py,json,log}` (initial prototype),
`$E/final-controls.json`, `$E/early-exit-repeats.json`,
`$E/nested-success.json`, `$E/pipe-controls.json`, `$E/runtime-probes.json`,
and `$E/nested-probes.json`.

**2. P1 — replay is not bound to the authenticated tool root at its API boundary.**

The new generation receipts contain the exact sixteen tool hashes and six
output hashes. The validator compares the claimed tool map with candidate Git
and the claimed output map with current outputs. Wrong maps now refuse.
The new root helper also refuses absent files and changed tool/output bytes.
These checks are real improvements.

However, `validate_candidate_provenance` authenticates files relative to the
process cwd. `_trusted_generation_replay` copies files from its separate
`root` argument at lines 63–64. It does not extract the authenticated Git blobs
or authenticate that supplied root before executing its Makefile. The words
“from authenticated tool blobs” in the helper's docstring are not established
by its implementation.

The unchanged validator and actual replay accept this bounded counterexample:

1. Create a local Git candidate fixture with all sixteen reviewed tool files
   unchanged and an explicitly authenticated one-file scope. A second tiny
   Git repository supplies that OCaml file as the source authority. Only the
   probe's in-memory source-pin constants change; the production pin and
   candidate worktree remain untouched.
2. Run verification from the authenticated candidate fixture. Pass a distinct
   artifact root containing the same scope and retained outputs, but a different
   Makefile. That Makefile copies the six retained files; it performs no
   source/report generation.
3. Run the exact allowed generation commands in two real separate directories,
   with the real 900-second budgets. Record their actual logs. Supply the
   authenticated candidate tool hashes as the receipt's claimed tool map.
4. Run two real bounded Git archives and two real analyzer commands over the
   one-file source. Keep all twelve real stdout/stderr logs and hashes.
5. Call `validate_reproduction_evidence` with the real candidate provenance and
   explicit source authority. Both new verifier-controlled replays execute the
   substituted artifact-root Makefile. Their output/log hashes agree with the
   submitted receipts, and validation ACCEPTS.

This is an unmocked acceptance at the reproduction helper boundary. It is not
a claim that the complete production foundation verifier accepts the tiny
fixture: the CLI currently fixes `root` to its own cwd and performs further
foundation checks. Nevertheless, a helper accepting a distinct `root` cannot
claim that it replayed the authenticated implementation when it executed other
bytes. Extract exact candidate Git blobs into verifier-owned roots, or enforce
and authenticate the same root at this boundary before executing anything.

The accepted fixture independently reproduces the unchanged inventory-root
failures. Replacing an inventory source-root argument with
`/this/source/root/never/existed`, or assigning both inventories one source
root, still ACCEPTS. Line 222 constructs its expected argv by copying
`receipt['argv'][1]` from the claim. Independent archive extraction and inventory
content reconstruction still work: coherently replaced archive/inventory bytes
refuse. Content equality does not prove the submitted command's source-root
lineage. Preserve those content checks and bind the claimed inventory execution
to its own extraction, or record verifier-owned executions as the evidence
instead of endorsing invented historical command fields.

The canonical root correction is effective for equal paths, `/.` aliases to
the same directory, symlink aliases, nesting and relative paths. Actual `_run`
receipts resolve macOS `/var` to `/private/var` and pass the positive distinct
root check. A `/.` suffix on an otherwise distinct root is normalized and
accepted; it no longer defeats the independence comparison. Two entirely
invented distinct absolute cwd strings still pass as historical claims. Fresh
trusted replay could provide independent-root evidence, once its tool trust
and cleanup defects are corrected.

A further transport control shows replay preserves an ambient
`CARDALOG_AUTH_REPO=/ambient/wrong/source` while placing
`REPO=/explicit/correct/source` in the command. `dune_ownership.py:21` prefers
the ambient variable. The original reproduction `_run` sets this authority
explicitly. Bind it explicitly in replay as well. This control intercepted the
launch to inspect the actual environment; it did not run production generation.

Wrong command roles, source authority, archive cwd/command, inventory
executable/path vector/cwd, budgets, nonfinite and boolean numeric fields,
missing logs, zero hashes, missing current files, and changed generation hashes
continue to refuse. The six irrelevant Python commands also refuse under the
new schema. Evidence: `$E/receipt-boundaries.{py,json,log}`,
`$E/real-receipt-fixture.json`, the retained authenticated/artifact/generation
fixture roots, `$E/provenance-current.json`, and `$E/last-controls.json`.

**3. P1 — both configuration paths still certify malformed governing Dune.**

R7a21's eight exact governing witnesses now refuse on both paths: empty
`public_name`; missing/extra project name arguments; name before lang;
commented first lang; `((bad))` flags; including `dune-project`; and a repeated
direct include of an env file. The old five physical-stanza negatives also
still refuse. Do not discard these corrections.

The following new adjacent cases all pass the real producer sidecar, independent
checker reconstruction, and complete `compare_dune_certificate`. Actual Dune
refuses every row. These are tiny, individually authenticated Git fixtures,
not edited production source. Every project has `(lang dune 3.0)` unless the
row changes the first line.

| Governing input | Actual Dune refusal |
|---|---|
| `dune`: `(env (dev (flags ())))` followed by `(env (release (flags ())))` | `env` stanza appears more than once |
| `dune` includes `src/dune` containing env and also declares its own env | `env` stanza appears more than once |
| `dune` includes both `src/dune` and `test/dune`; src also includes test; test declares env | `env` stanza appears more than once |
| `src/dune`: `(include_subdirs no)` then `(include_subdirs unqualified)` | `include_subdirs` appears more than once |
| `dune-project`: `(env (dev (flags ())))` | Unknown field `env` |
| `dune-project`: `(library (name smoke))` | Unknown field `library` |
| `dune`: `(lang dune 3.0)` | Unknown constructor `lang` |
| `dune`: `(name smoke)` | Unknown constructor `name` |
| `dune-project`: `(name one)` then `(name two)` | `name` present too many times |
| `dune-project`: `(generate_opam_files maybe)` | Unknown value `maybe` |
| `dune-project`: `(source)` | Not enough arguments |
| `dune-project` first line: one space before `(lang dune 3.0)` | Invalid first line |
| `dune-project`: blank line before `(lang dune 3.0)` | Invalid first line |
| `dune`: `(env (dev (flags (:bogus))))` | Undefined symbol `:bogus` |
| `src/dune`: `(rule (alias okay) (action (bogus)))` | Unknown constructor `bogus` |
| `src/dune`: `(rule (alias okay) (action (echo one) (echo two)))` | Too many action arguments |
| `src/dune`: `(library (name smoke) (modules) (modules))` | `modules` present too many times |
| `src/dune`: `(rule (alias okay) (deps) (deps) (action (echo okay)))` | `deps` present too many times |

The central problems are a common constructor allowlist for different file
grammars, incomplete per-field validation, and duplicate validation before
include expansion. The two implementations remain separately written; the
checker imports only the pin constant from the producer support module. Yet
independent code can share an incorrect grammar assumption. Equality between
these two certificates is not the Dune oracle.

The new R7a22 test named `test_legal_empty_flags_and_subdirs_are_identical_and_ordered`
itself uses two env stanzas. Its expected acceptance is wrong. Keep both legal
empty spellings, profiles, subdir effect and source order, but put the profiles
inside one env stanza. Add a separate repeated-env refusal. The exact proposed
fixture correction appears below; it was evaluated only in memory.

Code: `support_manifest.py:177–259,364–392` and
`dune_checker.py:978–1055,1144–1187`.
Evidence: `$E/config-adjacent.{py,json,log}` (54 cases),
`$E/config-comparison.{py,json,log}` (actual producer/checker boundary),
`$E/grammar-current.{py,json,log}` and the retained source/CLI fixture trees.

**4. P1 — legal context effects remain incomplete, duplicated and mislocated.**

The exact R7a21 direct `include_subdirs no` followed by env witness now compares
successfully. `(flags)` and `(flags ())` both produce `()` with an empty atom
list on both paths. `src/dune` and `test/dune` unqualified subdirectories now
have effects. A simple include of `test/dune` retains its subdir effect.
Quoted `"-open Hidden"` now remains one quoted atom and differs from two
unquoted atoms `-open Hidden`. These fixes are effective.

The new actual-Dune legal controls expose the remaining context defects:

- Root `dune` containing `(include_subdirs unqualified)` is accepted with an
  empty root effect list. The implementation still restricts this effect to
  the literal paths `src/dune` and `test/dune`.
- `dune` includes `src/dune`; src includes `../test/dune`; test contains one
  `(env (dev (flags ())))`. Each runtime directory has one applicable included
  env. Both audits give src **two identical** env effects. The outer loop calls
  the mutating `inherit` function again after src was already expanded while
  processing root. The same duplication occurs for a single included
  `include_subdirs no`.
- Included effects have spans but no originating file. In the env-chain example,
  root is 19 bytes long yet receives span `[5,21]` from test. That span is not a
  slice of the containing root record. There is no per-effect include edge or
  source identity to make it an authenticated source coordinate.
- With src's include before its local `include_subdirs no`, both audits append
  included env effects after the local subdir effect, then duplicate the env
  during another expansion. Direct source order was fixed; include-expanded
  source order was not.

All four cases pass the full producer/checker comparison. Preserve source
identity and expansion position in each included fact. Expand immutable local
facts once per context; do not mutate reusable already-expanded rows. Until an
include form has this evidence, refuse it explicitly as unsupported.

Independent implementations also still disagree on adjacent inputs:

| Input | Producer | Checker | Actual Dune |
|---|---|---|---|
| `(env (dev (flags (() ))))` | Refuses | Accepts with an `[]` atom string | Accepts |
| `(env (() (flags ())))` | Accepts | Refuses | Refuses |
| `(executables (names a b) (public_names a))` in src | Refuses | Accepts | Refuses |
| Foreign library with `(include_dirs (bad))` in src | Refuses | Accepts | Refuses |

Both paths reject nested `((:standard))` flags and repeated empty includes,
although actual Dune accepts them. A bounded analyzer may reject a valid
unsupported feature, but it must say so and agree on its admitted subset.
Do not describe every nested ordered-set form or repeated include as invalid
Dune. A duplicate profile within one env is accepted by actual Dune and is not
listed as a grammar defect. `(generate_opam_files)` also succeeds in the tiny
Dune control; the bad enum above is the negative.

Code: `support_manifest.py:267–304,385–392` and
`dune_checker.py:1019–1024,1063–1090,1175–1187`.
Evidence: `$E/config-extra.json`, `$E/config-adjacent.json`,
`$E/config-more.{py,json,log}`, `$E/config-more-comparison.{py,json,log}`,
`$E/config-controls.json` and `$E/config-parser-current.json`.

**5. Preserved authority, schema, source and artifact boundaries.**

Producer, verifier and reproduction still agree on all 17 provenance files,
including scope. The actual seal producer succeeds against the real candidate
repository and HEAD. Its provenance verifies. Missing/old/invented/malformed
candidate identity, changed tool/scope bytes and missing/extra/wrong blob rows
refuse. Both authenticators accept a commit and refuse annotated-tag and tree
object IDs. The verifier rejects a seal versus independently supplied candidate
pin mismatch before host reconstruction.

The fresh seal uses the R7a22 schema and lineage. With that seal, the real entry
point refuses the inherited reproduction lineage. This expected refusal is not
full verification success. The retained original seal, receipt and reproduction
still name `0a563830bec7424b2c38e3207390fe57ed263147`; seven of the inherited
18 sealed file hashes differ from current files. Preserve these artifacts as
historical evidence, not R7a22 acceptance.

All 171 physical rows and original source bytes still match the production Git
pin. All eight support identities, lengths and hashes agree with authenticated
Git. Denying required support blobs refuses both reconstruction paths. A fresh
small Dune sidecar generated outside the candidate compares with independent
reconstruction at the production scope. The inherited sidecar still fails
current comparison with `dune_files` mismatch. The current sidecar stays
partial: two copied units; four generated-target context obligations; two
copy-byte obligations; two installed-client context obligations; and the
shared C–F dependency.

The retained inventory is unchanged:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

Actual Make transport controls preserve explicit source/candidate authority.
The serial dry-run order remains:

```text
analyze -> evidence -> reproduce -> test -> mutate -> verify
```

The reproduction generation command ends at `analyze evidence`, so no verifier
cycle was introduced. The new verifier now performs two additional generation
replays; that execution and its cleanup are the new issue. The normal `check`
target still does not include the focused, budget or instrumentation scripts.

The green focused results have two material limits. R7a20's ordering assertion
still matches obsolete text retained in a comment. R7a20 and R7a21's receipt
negatives still submit the old schema; instrumenting their exact calls shows
both now return at `reproduction lineage`. They no longer exercise their named
receipt defects. Add current-schema positive and negative boundary controls;
do not treat those green counts as proof of command authentication.

Evidence: `$E/audit.json`, `$E/provenance-current.json`, `$E/real-seal.json`,
`$E/authority-recipes.json`, `$E/final-controls.json`, `$E/last-controls.json`.

**6. Held tests — exact current proposals, not applied.**

The four requested held files were reassessed function by function in memory
with test roots bound to the isolated scratch copy. Current versions pass
11/20 functions; the proposals pass 21/21. These are the same semantic
corrections as R7a21: authority-wrapped single verifier invocation; illegal
rule-modules refusal plus a legal nonowner; exact byte coordinates, legal
`echo %{test}`, support closure and source authority; and current
Popen/poll/deadline mocks with cleanup and wait assertions on timeout and
nonzero completion. The mock PID is never signalled. Existing 120/300/60 phase
budgets and 420-second Make budget are unchanged.

R7a14's pinned positive still reconstructs with checker code on both sides.
Its green proposal is not independent producer evidence. The independent
sidecar controls above supply that separate check.

The exact zero-context approval diff follows. It is a proposal only. No
candidate or retained test was changed.

```diff
--- a/r7a6_red_tests.py
+++ b/r7a6_red_tests.py
@@ -22 +22,3 @@
-    assert len(lines) == 1 and lines[0].startswith("timeout 120 python3 validate_foundation.py --repo "), lines
+    assert len(lines) == 1 and lines[0].startswith("timeout 120 env CARDALOG_CANDIDATE_REPO="), lines
+    assert " python3 validate_foundation.py --repo " in lines[0], lines
+    assert " --candidate-repo " in lines[0], lines

--- a/r7a9_red_tests.py
+++ b/r7a9_red_tests.py
@@ -108 +108,9 @@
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

--- a/test_harness_budgets.py
+++ b/test_harness_budgets.py
@@ -8 +8 @@
-import subprocess
+import signal
@@ -35 +35,3 @@
-    error = subprocess.TimeoutExpired(["python3", "phase.py"], 120)
+    process = mock.Mock(pid=12345)
+    process.poll.return_value = None
+    process.wait.return_value = -signal.SIGKILL
@@ -37 +39,4 @@
-    with mock.patch.object(harness.subprocess, "run", side_effect=error):
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness, "_owned_pids", return_value=set()), \
+            mock.patch.object(harness, "_terminate_owned", return_value=True) as cleanup, \
+            mock.patch.object(harness.time, "monotonic", side_effect=[0.0, 120.0]):
@@ -39,0 +45,2 @@
+    cleanup.assert_called_once()
+    process.wait.assert_called_once()
@@ -47,2 +54,6 @@
-    completed = subprocess.CompletedProcess(["python3", "phase.py"], 7)
-    with mock.patch.object(harness.subprocess, "run", return_value=completed):
+    process = mock.Mock(pid=12345)
+    process.poll.return_value = 7
+    process.wait.return_value = 7
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness, "_owned_pids", return_value=set()), \
+            mock.patch.object(harness, "_terminate_owned", return_value=True) as cleanup:
@@ -50,0 +62,2 @@
+    cleanup.assert_called_once()
+    process.wait.assert_called_once()
@@ -57 +70 @@
-    assert "@timeout 420 python3 test_foundation.py" in makefile
+    assert '@timeout 420 env CARDALOG_AUTH_REPO="$(REPO)" CARDALOG_CANDIDATE_REPO="$(CARDALOG_CANDIDATE_REPO)" CARDALOG_CANDIDATE_COMMIT="$(CARDALOG_CANDIDATE_COMMIT)" python3 test_foundation.py' in makefile
```

The new R7a22 fixture also needs this exact correction, subject to the same
held-test approval rule. Its revised positive passes when evaluated in memory.
It preserves both empty-flag spellings and the three ordered effects.

```diff
--- a/r7a22_red_tests.py
+++ b/r7a22_red_tests.py
@@ -41 +41 @@
-    data = b"(include_subdirs unqualified)\n(env (dev (flags)))\n(env (release (flags ())))\n"
+    data = b"(include_subdirs unqualified)\n(env (dev (flags)) (release (flags ())))\n"
```

Add a distinct negative for the original two-env input. Do not silently change
that expected result or remove the assertion. The old-schema receipt tests also
need current-schema paired coverage; no edits to those existing tests are
approved by this report. Evidence: `$E/held-tests.{py,json,log}`,
`$E/held-test-repairs.diff`, `$E/held-test-repairs-zero-context.diff`,
`$E/r7a22-test-fixture-proposal.diff`, and `$E/last-controls.json`.

**7. Exact verification and review integrity.**

Every non-held R7a5–R7a22 focused target ran serially. The driver was
`timeout --kill-after=5s 900 python3 -B $E/focused-driver.py`; each command
also had a 260-second outer limit and its existing Make recipe timeout.
All commands below exited 0:

| Command | Exit |
|---|---:|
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
| `make --no-print-directory -j1 r7a19-focused` | 0 |
| `make --no-print-directory -j1 r7a20-focused` | 0 |
| `make --no-print-directory -j1 r7a21-focused` | 0 |
| `make --no-print-directory -j1 r7a22-focused` | 0 |
| `python3 -B test_r7a4_instrumentation.py` | 0 |
| `python3 -B tdd_red_tests.py` | 0 |
| `git diff --check 65d5dde..106abb4` in candidate | 0 |

Two additional `timeout --kill-after=5s 90 make --no-print-directory -j1
r7a17-focused` runs exited 0. All independent drivers used
`timeout --kill-after=5s <bound> python3 -B $E/<script>`, serially:

| Driver | Bound (seconds) | Exit |
|---|---:|---:|
| `audit.py` | 120 | 0 |
| `provenance-current.py` | 120 | 0 |
| `config-adjacent.py` | 160 | 0 |
| `config-comparison.py` | 160 | 0 |
| `config-extra.py` | 60 | 0 |
| `config-controls.py` | 100 | 0 |
| `config-parser-current.py` | 40 | 0 |
| `grammar-current.py` | 120 | 0 |
| `authority-recipes.py` | 60 | 0 |
| `held-tests.py` | 100 | 0 |
| `receipt-boundaries.py` | 150 | 0 |
| `replay-controls.py` | 100 | 0 |
| `replay-ready-controls.py` | 100 | 0 |
| `final-controls.py` | 230 | 0 |
| `early-exit-repeats.py` | 50 | 0 |
| `nested-success.py` | 80 | 0 |
| `pipe-controls.py` | 30 | 0 |
| `runtime-probes.py` | 60 | 0 |
| `nested-probes.py` | 90 | 0 |
| `config-more.py` | 80 | 0 |
| `config-more-comparison.py` | 80 | 0 |
| `last-controls.py` | 40 | 0 |

Driver exit 0 means its observations completed, not that invalid acceptances
are passing requirements. The first `grammar-current.py` invocation exited 1
because the review scratch directory lacked its helper `controls.py`. The
missing review helper was copied, inspected and restricted to rule inspection;
the unchanged-candidate rerun exited 0. No product file or assertion was edited
to fix that driver setup. The first unsynchronized replay prototype is likewise
retained separately from the ready-child result.

No full foundation generation/reproduction, production-pin archive inventory,
full mutation/attack gate, corpus or frontend build, integration, or push was
run. Tiny receipts used one source file. The replay fixtures copied retained
small files or wrote one probe output. Authority transport intercepted launches.
Only the small Dune sidecar was regenerated, in separate scratch space. The
smallest next useful checks are the R7a23 paired helper/sidecar controls below;
full regeneration remains withheld for code and lease reasons.

Final SHA-256 comparison covers all 284 observed candidate files: none
added, removed or changed. HEAD and clean status are unchanged. Controller
preflight was `integration/four-language-completion-20260908` at
`66c656e061458b31c74876bed49c2140a2c35fa4`. Its existing migration-ledger
edit and untracked corpus goal/plan files are byte-preserved. The ledger SHA-256
remains `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`; no protected file is
staged or modified. Evidence: `$E/preflight.json`, `$E/final-integrity.json`.

**8. Smallest R7a23 correction and next gate.**

Preserve this rejected candidate and its inherited artifacts. Freeze a new
bounded tool-only package with paired tests before changes:

1. Establish one authenticated replay input root from the independently selected
   candidate commit. Refuse mismatched supplied roots before launch. Bind source
   authority explicitly. Test an actual tiny positive and the separate-root
   copied-output counterexample through the real reproduction boundary. Keep
   all 17 provenance files and independent archive/inventory derivation.
2. Run replay through a bounded descendant-aware executor. Apply its ownership
   and cleanup contract to success, nonzero status, timeout and enclosing
   cancellation. Retain ready detached children, inherited pipes, nested
   callers and large-output controls. Define the aggregate verification budget
   explicitly without weakening the existing held tests. Validate receipt
   structure/root/command relationships before expensive execution.
3. Bind inventory source roots to their archive/extraction executions. If
   verifier-controlled runs are the trusted evidence, retain their actual
   commands, roots, logs and output hashes as such. Do not authenticate invented
   historical roots merely because replayed output bytes match.
4. Give each Dune file kind its admitted grammar. Validate every admitted field,
   required arity/type, singleton/duplicate rule and action shape; expand
   includes before context singleton checks. Use the exact 18 negative rows
   above and their valid neighbors as fixtures through both production paths
   and the real comparison. Unneeded valid features may refuse explicitly as
   unsupported; do not implement a general Dune interpreter in this correction.
5. Derive include effects from immutable local facts, with exact source file,
   span and include position. Represent root subdir effects. Preserve order and
   multiplicity. Add legal chain, mixed local/include, empty flags and quoted
   atom positives; reject deleted, duplicated, moved or mislocated facts.
   Unsupported expansion forms must block, not become empty successful records.
6. Preserve the four held proposals and the newly identified R7a22 fixture
   proposal for explicit approval. Add current-schema receipt positives and
   meaningful negatives so stale lineage cannot satisfy a command-authentication
   test. Obtain a fresh immutable Astra review of the bounded correction before
   requesting any controller-scheduled heavy lease.

Acceptance of that bounded correction would still not accept the stale
artifacts or shared C–F dependencies. Fresh qualification needs its own final
candidate pin, complete serial gates and artifact review after code review and
held-test approval. R7a22 is not ready for that step.
