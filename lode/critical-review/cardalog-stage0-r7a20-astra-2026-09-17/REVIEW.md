REJECT. R7a20 is not independently acceptable. The real seal/tool-set mismatch
is fixed, and the pinned Dune certificate now compares successfully. However,
reproduction receipts still accept commands that perform no reproduction, the
verifier ignores the independently selected candidate commit, the complete
Make sequence still consumes reproduction before producing it, and malformed
Dune source/configuration remains accepted. The checker now delegates its
configuration semantics to the producer. The unchanged R7a17 cleanup target
also fails repeatedly. Explicit approval of held tests is not the sole
remaining blocker. Do not integrate this candidate, accept its evidence, or
grant a heavy regeneration lease.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a20-luna`, branch
`family/cardalog-stage0-r7a20-luna`, HEAD
`7a356f4e93b180b6a57a6efa76f1c37d1518d389`, base
`8d7af3c3a7e972a54af86dbb06ef0dfa811a83d2`. Reviewed commits:

```text
81ade0d  R7a20 red controls
728e37b  evidence, grammar and ordering correction
ce20f1f  Dune audit correction
7a356f4  cleanup race correction
```

Authority: applicable agent instructions; the locked five-language goal and
Phase 8 language/evidence boundaries; `STAGE0-WORK-ORDERS.md`; the shared
OCaml host-evidence foundation design, especially its independent-checker
boundary; semantic correction `85010f58d`; and the complete
[R7a19 rejection](../cardalog-stage0-r7a19-astra-2026-09-17/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review does not change locked
semantics or accept shared C–F, R7b/R7c, or Stage 0.

Raw drivers, sources, certificates, command vectors, results and logs are at
`/tmp/cardalog-r7a20-astra-review` (`$E`). Focused tests ran serially in a
separate local Git scratch repository containing byte-identical candidate
inputs. Tiny actual-Dune controls used installed Dune 3.18.2,
`(lang dune 3.0)`, `--no-config --cache=disabled -j 1`, and ten-second
subprocess limits. No candidate file was edited, including compiler outputs
and pre-existing bytecode caches.

**1. Corrected — the exact tool set and fresh seal now agree.**

All three implementations name the same 17 provenance files, including
`scope.json`. Running the real `artifact_evidence.py` in a metadata-free copy
with the actual candidate repository and HEAD succeeds. Its actual provenance
passes `validate_candidate_provenance` with real Git reads. The unchanged full
verifier passes that boundary and stops at `FAIL: reproduction lineage` for
the inherited reproduction object. This is the expected next refusal; it is
not the old tool-set mismatch and is not a claim that the foundation passes.

Missing repository/commit, malformed or invented commit, wrong repository,
old tool commit, changed `freeze_scope.py`, and changed `scope.json` refuse.
The verifier also rejects a missing/extra tool, all-zero or wrong blob OID,
and inconsistent repository/commit metadata. No weakened completeness check
was needed for the positive.

Code: `artifact_evidence.py:18–26,37–95`,
`validate_foundation.py:5–47`, `reproduce_foundation.py:21–40`.
Evidence: `$E/real-seal.json`, `$E/provenance-current.{py,json,log}`.

**2. P1 — current authority and reproduction meaning are still not enforced.**

The verifier still obtains `candidate_commit` from the submitted seal, not
from `CARDALOG_CANDIDATE_COMMIT`. With the independently supplied value set to
base `8d7af3c...`, the real entry point authenticates seal HEAD `7a356f4...`.
The observation intercepts only after the real Git authentication succeeds
and stops before corpus reconstruction. No fabricated seal is needed.

Reproduction itself now honors the explicit candidate commit and `--repo`.
Actual Make recipe transport checks confirm source repository, candidate
repository and commit reach `verify`, `test`, `mutate` and `reproduce`.
Reproduction's previous source-authority loss is fixed. Passing the commit
through Make still does not make the verifier consume it.

A separate strict-object control finds both authentication helpers accept an
annotated tag object's 40-digit OID as `candidate_commit`. The raw object is a
`tag`, not a `commit`; `${commit}^{commit}` peels it before testing its type.
The real commit positive passes and the tree-object negative refuses. Check
the supplied object's actual type, or record and independently enforce a
canonical peeled commit instead of labelling the tag OID a commit.

The reproduction validator now requires six complete receipt objects, real
log files with matching hashes, two equal generation maps, nonzero digest
syntax, and command-list/receipt-list equality. Those are useful corrections.
It still does not verify what the six commands are or bind their working
directories and budgets to the six declared roles.

A direct, unmocked receipt-boundary probe runs this real bounded command six
times using the production `_run` helper:

```text
python3 -B -c 'print("not an archive or an inventory")'
```

Every command runs in the same scratch directory with a two-second budget.
The production helper retains all twelve stdout/stderr logs. The probe uses
real candidate Git provenance, exact current file hashes in both generation
maps, and the harmless text's real stdout digest for archive and inventory.
`validate_reproduction_evidence` ACCEPTS this object as
`r7a20-clean-double-reproduction`. No generation, Git archive, or inventory
command ran. This is a receipt-verifier acceptance, not a claimed successful
full foundation verification.

Adjacent controls also accept a one-billion-second budget, a nonfinite `NaN`
budget, boolean exit/budget values, and an absent `out/independent.lines`.
The last bypass comes from checking a generation hash only when its current
file exists. Zero digests, zero budgets, malformed argv types, missing
receipts, missing/mismatched logs, and changed current generation hashes
correctly refuse. The new zero/skeletal test stops at empty provenance and
does not exercise these later boundaries.

Require the actual two generation commands and their independent scratch
roots; the exact two source-pin archive commands; the exact two inventory
commands, tool and path vector; role-specific finite budgets (currently
900/900/120/120/120/120); required current generation files; and archive and
inventory content/identity relationships. Comparing six submitted commands
with six copies of the same submitted commands proves no such relationship.

The Make dependency cycle is also only partly corrected:

```text
check: analyze evidence test mutate reproduce verify
                         |
                         +-- test_foundation.PHASES[0]
                             = validate_foundation
                             -> requires out/reproducibility.json
```

With a real fresh seal and no reproduction file, that first test verifier
returns `FAIL: reproduction evidence: ... No such file or directory`.
Therefore moving only the final `verify` prerequisite after `reproduce` does
not let a clean `make -j1 check` reach reproduction. `_clean_generation` itself
is acyclic and its exact command ends at `analyze evidence`. The complete
qualification sequence must produce reproduction before any verifier consumer.

Code: `validate_foundation.py:11–26,49–100,121–144`,
`artifact_evidence.py:37–49`, `Makefile:24–34`, `test_foundation.py:21–26`,
`reproduce_foundation.py:237–327`.
Evidence: `$E/provenance-current.json`,
`$E/synthetic-invalid-reproduction.json`, `$E/authority-recipes.{py,json}`,
`$E/final-controls.json`. Generation/archive planning calls were intercepted;
no full regeneration or archive inventory was executed.

**3. P1 — matching governing-context records are no longer independent and remain incomplete.**

Fresh source-only generation from the exact 171-row pinned scope now passes
`compare_dune_certificate` against reconstruction on every top-level field.
The pinned `dev` and `release` profiles, complete expressions and source spans
are retained. The exact prior root controls for changed release flags,
multiline flags, legal comments, unmatched parentheses, invalid escapes,
duplicate flags, unknown constructors, and self-includes now behave correctly.
The stray `)` no longer loops. A two-file include cycle also refuses.

However, `dune_checker.py:11,873–879` imports and calls
`support_manifest._configuration_audit`. That function does much more than
lexical parsing: it decides admitted configuration, governing effects,
unrelated stanzas, source spans and include edges. Thus agreement at the
previously failing boundary comes from sharing the producer's semantic audit.
This violates the independent reconstruction required by the foundation
review. Sharing a low-level parser does not justify sharing these decisions.

Tiny authenticated Git repositories expose common failures on both paths:

| Input | Both source audits | Actual Dune |
|---|---|---|
| `src/dune`: `; (include_subdirs no)` | Invent a governing `include_subdirs` effect from the comment | Accepts the comment |
| `src/dune`: valid `env` with `dev` flags `-nopervasives -open Hidden` | Accept but omit the env effect | Accepts |
| `test/dune`: valid `env` with the same `release` flags | Accept but omit the env effect | Accepts |
| `src/dune`: `(include missing extra)` | Accept, with no include edge | Refuses extra argument |
| Root includes authenticated `test/family/frozen_semantic_cases.json` containing JSON | Accept; the known support file is never parsed as an include | Refuses included bytes |
| `dune-project`: duplicate `(lang dune 3.0)` | Accept | Refuses second lang declaration |
| `dune-project`: `(name one two)` after valid lang | Accept | Refuses extra argument |
| Root: `(env (dev (flags ((bad)))))` | Accept | Refuses invalid unquoted ordered-set element |

A valid root include of `src/dune` also loses the included `env` effect because
semantics are selected by the file's literal pathname. The project-language
regex accepts a commented lang before the actual lang, while real Dune refuses
that malformed first line. These observations use locally selected,
authenticated scratch pins; they are not forged production-pin certificates.
A duplicate `dev` profile is accepted by actual Dune and is not reported as
an invalid-input witness.

Keep full comparison strict. Independently reconstruct semantic configuration
from parsed forms, including admitted ancestor effects and recursively audited
includes. Unknown or unsupported configuration must be an explicit refusal.
A whole-file project metadata label and regex matches over comments are not
complete governing context.

Code: `support_manifest.py:223–363`, `dune_checker.py:11,856–931`.
Evidence: `$E/audit.json`, `$E/pinned-sidecar/out/dune-ownership.json`,
`$E/config-controls.json`, `$E/config-parser-current.json`,
`$E/config-adjacent.{py,json}`.

**4. P1 — five exact R7a19 malformed grammar witnesses still pass the complete Dune comparison.**

| Fragment in a tiny otherwise valid project | Actual Dune refusal |
|---|---|
| Library `(public_name "")` | Invalid library name |
| Rule `(alias "")` | Invalid alias name |
| Rule `(alias bad/name)` | Invalid alias name |
| Rule `(target "")` | Target outside the current directory |
| Foreign library `(extra_objects (nope))` | Unknown field `extra_objects` |

For every row, the real producer emits a sidecar, the checker reconstructs it,
and `compare_dune_certificate` returns success. The former unrelated context
mismatch no longer masks these acceptances. The projects include a real
`smoke.opam`, so missing-package diagnostics cannot explain the distinction.

Malformed private library names, invalid quoted escapes in flags/include
paths/copy rules, nested foreign include paths, and the earlier cardinality,
foreign-language and executable-mode negatives now refuse. Valid foreign
flags, public libraries, packages and aliases still pass. Byte executables,
`chdir`, and empty `progn` remain explicit unsupported cases; their refusal is
not evidence that Dune considers them malformed.

Code: `dune_parse.py:373–463`, `dune_checker.py:370–455`.
Evidence: `$E/grammar-current.{py,json}`, especially the five corresponding
`r7a19-extra-*/result.json` files; `$E/adjacent-summary.json` and
`$E/extra-probes.json` retain positive and adjacent negative controls.

**5. P1 — the unchanged R7a17 early-exit cleanup assertion repeatedly fails.**

The serial focused run and two separate bounded repeats all fail at
`r7a17_red_tests.py:139`, after `_run` returns successfully for an early-exiting
parent whose detached, TERM-ignoring child inherits its pipes. The helper's
budget is unchanged at 0.5 seconds. The child writes its forbidden marker
after sleeping 0.7 seconds. The three target runs take 10.09, 9.29 and 9.88
seconds overall and fail the same assertion. This is an existing required
negative, not one of the held stale expectations.

The adjacent controls give a narrower picture: all nine nested-success helper
combinations preserve the caller; direct status 0/7 is preserved; direct,
nested and detached 0.2-second timeouts remove observed descendants; early
parents whose children redirect their pipes also clean up. No child remains
alive at return in that matrix, no marker appears, and no cleanup warning is
printed. The attack helper captures 1,000,000 stdout bytes, 1,000,000 stderr
bytes, and both million-byte streams together with exit 0, no timeout, and the
unchanged two-second budget. The ten-byte positive passes.

Three timestamped isolated versions of the failing reproduction shape pass,
and one instrumented run of the exact test function also passes. They do not
erase the three unchanged target failures. The exact trace shows cleanup
starts only after the 0.5-second `communicate` deadline and takes another
0.37 seconds; the source checks an exited parent only after that deadline.
The failure is timing-sensitive. The measurements do not establish that host
contention alone caused it. The required target is not green, and the late
cleanup is not qualified. Preserve its assertion and budget while correcting
and independently rechecking this sequence.

Code: `reproduce_foundation.py:158–214`,
`r7a17_red_tests.py:126–139`. Evidence: `$E/focused.json`,
`$E/final-controls.{py,json}`, `$E/cleanup-timing.{py,json}`,
`$E/exact-cleanup-trace.{py,json}`, `$E/nested-success.json`,
`$E/runtime-probes.json`, `$E/nested-probes.json`, `$E/pipe-controls.json`.
No unrelated process was signalled.

**6. Held tests — exact minimal current proposals, not applied.**

The same four files still need the previously held approval. Their assertions
were reassessed function by function, with all fixture/compiler roots bound to
the scratch copy. All 21 proposed functions pass in memory. No retained test
file was edited, and no candidate compiler intermediate was rewritten.

- R7a6: keep the single read-only command assertion and recognize its authority wrapper.
- R7a9: reject the illegal rule `modules` field; retain a legal nonowning rule positive.
- R7a14: add exact byte-coordinate fields; move only legal `echo %{test}` to an explicit positive; remove only illegal library `deps`; supply authority and expect all eight support inputs. Keep the 171 physical rows and all semantic negative controls.
- Harness budgets: mock the actual poll/deadline seam. Keep 120/300/60 phase budgets, the 420-second Make budget, status and diagnostic checks; assert cleanup and direct-child wait.

R7a14's pinned comparison still reconstructs with the checker on both sides.
Its proposed green result does not prove production/checker independence or
repair findings 2–5. These diffs apply to current R7a20 and must be reassessed
if the production recipe changes. Evidence: `$E/held-tests.{py,json}` and
`$E/held-test-repairs.diff`.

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

**7. Verification, retained evidence and disposition.**

All non-held R7a5–R7a20 focused targets ran serially. Each command below is
exact; the driver gives every command a 260-second outer limit and itself a
900-second limit. The Make recipes retain their own bounds.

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
| `make --no-print-directory -j1 r7a17-focused` | 2 |
| `make --no-print-directory -j1 r7a18-focused` | 0 |
| `make --no-print-directory -j1 r7a19-focused` | 0 |
| `make --no-print-directory -j1 r7a20-focused` | 0 |
| `python3 -B test_r7a4_instrumentation.py` | 0 |
| `python3 -B tdd_red_tests.py` | 0 |
| `git diff --check 8d7af3c..HEAD` in candidate | 0 |

Two exact repeats of `timeout --kill-after=5s 90 make --no-print-directory -j1 r7a17-focused` both return 2 at the same assertion. No test expectation was changed.

The observation drivers below ran as `timeout --kill-after=5s <bound> python3 -B $E/<script>`. Exit 0 means the driver completed; the recorded results distinguish refusals and accepted invalid evidence.

| Driver | Bound (seconds) | Exit |
|---|---:|---:|
| `provenance-current.py` | 120 | 0 |
| `audit.py` | 120 | 0 |
| `config-controls.py` | 100 | 0 |
| `config-parser-current.py` | 40 | 0 |
| `grammar-current.py` | 120 | 0 |
| `nested-success.py` | 80 | 0 |
| `pipe-controls.py` | 30 | 0 |
| `runtime-probes.py` | 60 | 0 |
| `nested-probes.py` | 90 | 0 |
| `held-tests.py` | 100 | 0 |
| `config-adjacent.py` | 100 | 0 |
| `authority-recipes.py` | 60 | 0 |
| `cleanup-timing.py` | 40 | 0 |
| `controls.py` | 180 | 0 |
| `adjacent.py` | 180 | 0 |
| `extra-probes.py` | 100 | 0 |
| `final-controls.py` | 230 | 0 |
| `exact-cleanup-trace.py` | 60 | 0 |

The Make transport probes use an argv/environment logger and omit generation
prerequisites. Entry-point probes stop before expensive host verification.
Only the small Dune sidecar and tiny independent Dune projects were generated;
there was no full foundation regeneration, double reproduction, full mutation
or attack gate, corpus/frontend build, integration or push. The normal `check`
target still omits focused targets and budget/instrumentation unit scripts.

All 171 physical rows and their source bytes still match pinned Git. All eight
support blobs match their authenticated hashes, OIDs and lengths. Denying a
required support blob refuses both reconstruction paths. Template byte spans,
Unicode/quoted/literal action controls, separate dependency versus ownership
facts, and copy conflicts retain their expected behavior. Actual copy builds
confirm plain `copy_files` preserves source bytes while `copy_files#` adds the
line directive. Retained independent inventory counts remain:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The Dune sidecar remains partial, with two copied units, four generated-target
context obligations, two copy-byte obligations, two installed-client context
obligations, and the shared C–F dependency. The inherited seal, receipt and
reproduction still name `0a563830bec7424b2c38e3207390fe57ed263147`. Seven of
the inherited 18 sealed file hashes differ from current files. These artifacts
are historical evidence, not an R7a20 qualification. Do not reseal or relabel
them by hand to close this review.

Final byte-by-byte SHA-256 comparison covers all 282 observed candidate files:
no added, removed or changed file; candidate HEAD and clean Git status are
unchanged. The protected migration ledger also retains SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Controller preflight was branch `integration/four-language-completion-20260908`
at `18600e2eef07e8e5e1008b9f6febbb0ca7e3714e`. Its pre-existing ledger edit
and untracked corpus goal/plan files are preserved. Only this report is
committed with `git commit --only`; the ledger is not staged or modified.
Evidence: `$E/preflight.json`, `$E/final-integrity.json`.

Preserve this rejected candidate. The next bounded package must enforce the
independent candidate pin and exact receipt roles, place reproduction before
all verifier consumers, restore independent complete configuration semantics,
reject the remaining actual-Dune negatives, and make the unchanged cleanup
control green. Obtain explicit approval for the held test repairs and a fresh
immutable review before requesting controller-scheduled heavy regeneration.
