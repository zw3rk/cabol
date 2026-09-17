REJECT. R7a21 is not independently acceptable. It fixes the independently
selected candidate pin, strict Git object type, serial Make ordering, the five
previous physical-stanza grammar witnesses, and the observed cleanup regression.
It also restores separate checker configuration code. However, reproduction
receipts still do not prove the claimed generation roots and tool execution.
The Dune paths still agree on malformed governing inputs and disagree on legal
ones. Explicit approval of held tests is not the sole blocker. Do not integrate,
accept the inherited artifacts, or grant a heavy regeneration lease.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a21-luna`, branch
`family/cardalog-stage0-r7a21-luna`, HEAD
`65d5dde98002cf72600531b4a5b01f995d9ffd86`, base
`7a356f4e93b180b6a57a6efa76f1c37d1518d389`. Reviewed commits:

```text
321d82a  R7a21 red controls
7c33ce9  evidence and configuration fixes
d1801f9  boundary corrections
6421303  cleanup correction
65d5dde  independent Dune audit
```

Authority: applicable agent instructions; the locked five-language goal and
Phase 8 language/evidence boundaries; `STAGE0-WORK-ORDERS.md`; the shared
OCaml host-evidence foundation design, especially independent reconstruction;
semantic authority `85010f58d`; and the complete
[R7a20 rejection](../cardalog-stage0-r7a20-astra-2026-09-17/REVIEW.md).
No applicable `CONTEXT.md` was found. The physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review does not accept shared
milestones C–F, R7b/R7c, Stage 0, or any changed language semantics.

Raw drivers, source fixtures, logs, certificates, command vectors and results
are retained at `/tmp/cardalog-r7a21-astra-review` (`$E`). Focused tests ran
serially in a separate local Git scratch repository with byte-identical
candidate inputs. The tiny Dune controls used installed Dune 3.18.2,
`(lang dune 3.0)`, `--no-config --cache=disabled -j 1`, and ten-second limits.
Candidate files, including existing compiler outputs and bytecode caches,
were not changed.

**1. P1 — exact command spellings still do not establish double generation.**

The prior six `python3 -B -c 'print(...)'` receipts now refuse with real
candidate provenance and genuine logs. The new validator enforces command
roles, 900/900/120/120/120/120 budgets, the archive pin, inventory executable
and source path vector, current generation-file presence, and finite numeric
budgets with nonboolean exit status. These corrections are effective.

A deeper unmocked boundary control still passes without generating the
claimed files. It selects a tiny local Git source pin containing one OCaml
file and a local candidate fixture whose tool files match the reviewed code;
only its separately authenticated scope is reduced to that one source. The
validator and reproduction helper use that tiny source pin in memory. The
candidate worktree and production source pin are untouched. The control:

1. Authenticates the fixture's actual Git candidate/tool blobs.
2. Runs the exact allowed `make --no-print-directory build manifest inventory
   analyze evidence REPO=<authority>` twice, with the actual 900-second budgets,
   in two separate scratch directories. Their unrelated Makefiles only print
   `no generation took place`. They do not generate the six claimed outputs.
3. Uses the production helper to run two real bounded Git archives and two real
   analyzer commands over the single tiny source. It retains all twelve real
   stdout/stderr logs and their actual hashes.
4. Supplies the real hashes of six already-present fixture files as both
   generation maps. The actual reproduction validator, including real Git
   provenance and independent archive/inventory reconstruction, ACCEPTS.

This is a receipt-boundary acceptance, not a claim that the complete production
foundation verifier passes the tiny fixture. It isolates the still-unchecked
relationship: the two launched Makefiles and resulting generation maps are
not bound to the independently selected candidate tool tree. Authenticating
the verifier's working files does not authenticate the Makefiles executed in
the submitted generation directories.

The same accepted fixture exposes two narrower failures:

- Two generation cwd strings naming one directory, `/.../generation-1` and
  `/.../generation-1/.`, pass the independent-root test. Exact equal strings
  correctly refuse. The check compares strings rather than directory identity.
- Replacing an inventory command's source-root argument with
  `/this/source/root/never/existed`, or making both inventory roots equal,
  still passes. `expected = [analyzer, receipt['argv'][1], *inventory_paths]`
  copies the submitted root into its own expected command. Archive content is
  independently checked, but the claimed command lineage remains false.

Require independently established generation tool inputs, each generation's
output identity, and separate normalized scratch roots. Bind each inventory
root to the corresponding archive extraction. A trusted verifier-controlled
replay can establish these facts; additional self-reported strings alone do
not. Keep the successful independent archive/inventory content checks.

The controls reject wrong generation/source authority, archive cwd/command,
inventory tool/path vector/cwd, wrong role budgets, billion-second and
nonfinite budgets, boolean status/budgets, missing logs, zero digests,
missing current files, changed generation hashes, and consistently replaced
archive/inventory output content. Thus the remaining finding is more specific
than the R7a20 arbitrary-command bypass.

Code: `validate_foundation.py:111–158`; `reproduce_foundation.py:238–292`.
Evidence: `$E/provenance-current.{py,json,log}`,
`$E/receipt-boundaries.{py,json,log}`, `$E/real-receipt-fixture.json`, and the
retained `receipt-generation-*` Makefiles and `receipt-fixture` logs.

**2. P1 — governing Dune grammar still accepts actual-Dune refusals.**

Every row below passes both configuration reconstructions and the complete
`compare_dune_certificate` boundary on tiny, authenticated source fixtures.
The actual Dune command refuses each one. The probes run the real producer
sidecar code, then independently reconstruct the checker side; they do not
compare checker output with itself.

| Authenticated input | Actual Dune refusal |
|---|---|
| `src/dune`: `(library (name smoke) (public_name))` | Not enough arguments for `public_name` |
| `dune-project`: valid lang followed by `(name)` | Not enough arguments for `name` |
| `dune-project`: valid lang followed by `(name one two)` | Too many arguments for `name` |
| `dune-project`: `(name smoke)` before its lang declaration | Invalid first line |
| `dune-project`: commented lang line before the real lang declaration | Invalid first line |
| Root Dune: `(env (dev (flags ((bad)))))` | Invalid unquoted ordered-set element |
| Root Dune: `(include dune-project)` | Unknown constructor `lang` in included Dune file |
| Root Dune: include `src/dune` twice, where it defines `env` | `env` stanza appears more than once |

The `(name one two)`, commented-first-lang and nested-flags witnesses are
unfixed R7a20 findings. Empty optional fields still collapse to the same value
as absent fields in the configuration grammar. This is distinct from the now
correct physical-stanza grammar: a direct physical `(public_name)` refuses,
but the same malformed field in governing `src/dune` is accepted.

Include validation now rejects missing/extra include arguments, JSON support
files used as Dune includes, self-includes and two-file cycles. Duplicate
project lang declarations and the foreign-library `extra_objects` field also
refuse on both paths. Preserve those fixes while validating the remaining
project, ordered-set and included-stanza semantics. An admitted but unsupported
feature must block explicitly; it must not become a successful context record.

Code: `support_manifest.py:172–240,290–370`;
`dune_checker.py:967–1032,1059–1160`.
Evidence: `$E/config-adjacent.{py,json,log}` and
`$E/config-comparison.{py,json,log}`. The fixtures have independent local Git
pins. They do not replace the production source authority.

**3. P1 — separate configuration implementations still disagree and omit effects.**

The checker no longer calls the producer's configuration audit. It owns its
parser, grammar decisions, effect enumeration and include traversal. Sharing
only the source-pin constant does not recreate the previous semantic import.
The fresh complete sidecar for the production 171-row scope compares exactly.
Those are real corrections, but they do not establish general configuration
parity.

This exact legal R7a20 `src/dune` witness still fails the complete comparison:

```lisp
(include_subdirs no)
(env (dev (flags (-nopervasives -open Hidden))))
```

Both sides now retain the flags. The producer emits the env effect before the
subdirectory effect; the checker emits them in source order. The real producer
sidecar and checker therefore fail with
`dune certificate comparison mismatch: dune_context`.

Two further legal empty-flag controls distinguish the paths:

| Root Dune input | Producer | Checker | Actual Dune |
|---|---|---|---|
| `(env (dev (flags ())))` | Expression `()` | Expression `([])` | Accept |
| `(env (dev (flags)))` | Expression `()` | Refuses empty expression | Accept |

Do not hide these differences by excluding context from equality or importing
producer semantics again. Define and independently implement the admitted
ordered-set representation and deterministic effect order.

The audits also accept `(include_subdirs unqualified)` in either `src/dune`
or `test/dune` with no corresponding effect. Actual Dune accepts both. The
code records only `no` in the literal path `src/dune`, despite admitting
`unqualified` and includes. This can affect compilation groups and must be
represented or explicitly refused. A legal root include of `test/dune` that
contains `include_subdirs no` also loses the included effect. Quoted flags are
flattened as well: the one atom `"-open Hidden"` and the two atoms `-open Hidden`
produce the same expression text, although source spans/hashes remain distinct.
Retain atom boundaries when encoding governing expressions.

Adjacent controls confirm valid `test/dune` release flags, ordinary root
profiles, multiline flags, legal comments, Unicode comments, and a simple
valid root include of `src/dune` are retained. Commented `include_subdirs no`
no longer creates a fake effect. Invalid escapes, stray parentheses, duplicate
flags and unknown constructors refuse. A duplicate `dev` profile is accepted
by actual Dune and is not an invalid-grammar finding.

Code: `support_manifest.py:264–305,370–380`;
`dune_checker.py:960–964,991–1001,1037–1058,1143–1155`.
Evidence: `$E/config-comparison.json`, `$E/config-adjacent.json`,
`$E/config-extra.{py,json,log}`, `$E/config-controls.json`, and
`$E/config-parser-current.json`.

**4. Corrected — authority, serial ordering, physical grammar and observed cleanup.**

The real seal producer succeeds with the actual candidate Git repository and
HEAD. All 17 tool/scope provenance entries agree across producer, verifier and
reproduction. Its real provenance passes verification. The full entry point
with that fresh seal reaches the expected inherited `reproduction lineage`
refusal. Missing authority, malformed/invented/old candidate pin, changed tool
or scope, and missing/extra/wrong blob identities still refuse.

The actual verifier now rejects a seal/current-pin mismatch before host
reconstruction. Both authentication helpers accept an actual commit and refuse
annotated-tag and tree object IDs. The annotated tag is no longer silently
peeled and mislabeled as a commit.

Real Make recipe transport probes preserve source authority, candidate
repository and candidate commit through the verifier, test, mutation and
reproduction entry points. The serial dry run is now:

```text
analyze -> evidence -> reproduce -> test -> mutate -> verify
```

`_clean_generation` still ends at `analyze evidence`, so the reproduction
subroutine has no verifier dependency cycle. This verifies the required
`make -j1` sequence; it does not authorize parallel qualification builds. The
old R7a20 source-string assertion is now satisfied by a comment containing
the obsolete order, so that focused assertion alone is not ordering evidence.
The actual dry run and current recipe were checked independently.

All five R7a20 physical-stanza witnesses now refuse on both paths: empty
`public_name`, empty alias, slash-containing alias, empty target, and foreign
library `extra_objects`. Private-name, quoted-escape, include-directory,
foreign-language and mode negatives also refuse. Valid foreign flags pass.
Byte executables remain explicitly unsupported although actual Dune accepts
them; this is not described as invalid Dune.

The unchanged R7a17 focused target passes the serial run and two bounded
repeats: 3/3. R7a21's repeated cleanup target also passes. Ten additional
unchanged early-exit reproduction shapes use the original 0.5-second budget,
the TERM-ignoring detached child, inherited pipes, and the forbidden marker at
0.7 seconds. All ten return status 0, produce no marker and print no cleanup
warning. Helper elapsed time is 1.51–1.88 seconds including cleanup; the command
budget has not been increased. This fixes the observed R7a20 reproduction;
finite successful repetitions are not a universal scheduling proof.

All nine nested-success helper combinations preserve the caller. Direct status
0/7 is preserved. Direct, nested and detached timeout controls remove the
observed children, with no survivor or marker in the probes. The attack helper
captures 1,000,000 stdout bytes, 1,000,000 stderr bytes, and both streams
together, each with exit 0 and no timeout at the unchanged two-second budget.
The ten-byte positive also passes. No unrelated process was signalled.

Evidence: `$E/provenance-current.json`, `$E/real-seal.json`,
`$E/authority-recipes.json`, `$E/grammar-current.json`,
`$E/final-controls.json`, `$E/early-exit-repeats.{py,json,log}`,
`$E/nested-success.json`, `$E/runtime-probes.json`, `$E/nested-probes.json`,
and `$E/pipe-controls.json`.

**5. Held tests — exact current proposals, not applied.**

The four held files were reassessed function by function in memory with roots
bound to the scratch copy. The retained versions have 11/20 passing functions;
all 21 proposed functions pass. No candidate or retained test was edited.
These proposed corrections preserve the substantive assertions:

- R7a6: one read-only verifier command, including its authority wrapper.
- R7a9: refuse illegal rule `modules`; keep a legal nonowning rule positive.
- R7a14: exact byte-coordinate fields, legal `echo %{test}` positive, illegal
  library `deps` removal, explicit authority and all eight support inputs.
  Keep 171 physical rows and the semantic mutation controls.
- Harness budgets: mock the current Popen/poll/deadline seam. Keep the
  120/300/60 phase budgets, 420-second Make budget, status and diagnostics.
  Assert cleanup and direct-child wait. The R7a20 proposal needs one additional
  update: nonzero completion now also calls cleanup unconditionally, so that
  mock/assertion is required there too. The mock PID is never signalled.

R7a14's pinned comparison still uses checker reconstruction on both sides.
Its proposed green result is not independent-producer evidence and cannot
close findings 1–3. The independent production-sidecar probes above supply
that separate boundary check. The following exact diff, with zero context, is the current
approval proposal, not an applied change. Evidence:
`$E/held-tests.{py,json,log}` and `$E/held-test-repairs.diff`.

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

**6. Exact verification and preserved evidence.**

Every non-held R7a5–R7a21 focused target ran serially. The focused driver was
`timeout --kill-after=5s 900 python3 -B $E/focused-driver.py`; it applies a
260-second outer bound to each command in addition to each Make recipe's
own timeout. All commands below exited 0.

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
| `python3 -B test_r7a4_instrumentation.py` | 0 |
| `python3 -B tdd_red_tests.py` | 0 |
| `git diff --check 7a356f4..HEAD` in candidate | 0 |

Two repeats of `timeout --kill-after=5s 90 make --no-print-directory -j1
r7a17-focused` also exited 0. The observation drivers ran sequentially as
`timeout --kill-after=5s <bound> python3 -B $E/<script>`. Their successful
exit means the observations completed; accepted invalid inputs are recorded
explicitly in the result files and findings above.

| Driver | Bound (seconds) | Exit |
|---|---:|---:|
| `provenance-current.py` | 120 | 0 |
| `audit.py` | 120 | 0 |
| `config-adjacent.py` | 120 | 0 |
| `config-controls.py` | 100 | 0 |
| `config-parser-current.py` | 40 | 0 |
| `grammar-current.py` | 120 | 0 |
| `authority-recipes.py` | 60 | 0 |
| `final-controls.py` | 230 | 0 |
| `nested-success.py` | 80 | 0 |
| `pipe-controls.py` | 30 | 0 |
| `runtime-probes.py` | 60 | 0 |
| `nested-probes.py` | 90 | 0 |
| `held-tests.py` | 100 | 0 |
| `config-comparison.py` | 120 | 0 |
| `receipt-boundaries.py` | 150 | 0 |
| `early-exit-repeats.py` | 50 | 0 |
| `config-extra.py` | 40 | 0 |

No full foundation generation, production-pin archive inventory, full mutation
or attack gate, corpus/frontend build, integration, or push was run. The only
archives/inventory executions outside focused fixture tests were the single-file
receipt probe. Make transport used an argv/environment logger; planning probes
intercepted generation/archive execution. Small Dune sidecar generation was
permitted and performed separately from the immutable candidate. The normal
`check` target still omits focused and budget/instrumentation unit scripts.

All 171 physical rows and their original source bytes still match pinned Git.
All eight support blobs match authenticated hashes, OIDs and lengths. Denying
a required support blob refuses both paths. The fresh small production Dune
sidecar compares with independent reconstruction. The inherited sidecar does
not compare with current reconstruction (`dune_files` mismatch) and is not
qualified. The retained inventory still reports:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The sidecar remains partial: two copied units, four generated-target context
obligations, two copy-byte obligations, two installed-client context
obligations, and the shared C–F dependency. The inherited seal, receipt and
reproduction still name `0a563830bec7424b2c38e3207390fe57ed263147`. Seven of
the inherited 18 sealed file hashes differ from current files. Preserve them
as historical evidence; do not reseal or relabel them by hand as R7a21 acceptance.

Final byte-by-byte SHA-256 comparison covers all 283 observed candidate files:
no added, removed or changed file; HEAD and clean status are unchanged. The
protected ledger retains SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Controller preflight was branch `integration/four-language-completion-20260908`
at `ba5e228493d84095c7b16c2177a62d339dc3ff40`. Its pre-existing ledger edit
and untracked corpus goal/plan files are preserved. Only this report is
committed with `git commit --only`; no protected file is staged or modified.
Evidence: `$E/preflight.json`, `$E/final-integrity.json`, `$E/audit.json`.

Preserve this rejected candidate. The next bounded package must authenticate
the generation execution/root relationships, correct independent configuration
parity, and reject the remaining malformed governing inputs. Add paired
controls at both production reconstruction paths and the real comparison
boundary. Obtain approval for the exact held-test changes and a fresh immutable
review of the fixes before requesting controller-scheduled heavy regeneration.
