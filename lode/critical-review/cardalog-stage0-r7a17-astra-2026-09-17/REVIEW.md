REJECT. R7a17 is not acceptable independently of the unchanged tests. The
exact R7a16 grammar and copy-conflict witnesses now refuse, and ordinary
TERM-ignoring descendants are stopped. However, verified defects remain in
nested cleanup, implementation provenance, grammar closure, action-tree
serialization/coordinates, copy origins and support semantics. Approval of
stale-test repairs would not close these defects. Do not integrate this
candidate or run heavy regeneration yet.

Reviewed immutable candidate: `/tmp/cabol-cardalog-stage0-r7a17-luna`, branch
`family/cardalog-stage0-r7a17-luna`, HEAD
`687d78495a21ec70bb1aa0ed95fc6f2e8d3096c1`, base
`2d2a0bf2c1877496365a71dc3925c345419da096`. The reviewed sequence is:

```text
2d86eed  test: add CardaLog R7a17 boundary controls
872430a  fix: close CardaLog R7a17 Dune grammar and target conflicts
aa61e9b  fix: reap CardaLog owned descendant processes
e4f58c6  fix: bind CardaLog R7a17 support and reproduction provenance
6548e3b  fix: validate explicit CardaLog candidate provenance
7d3bb97  test: cover CardaLog early-exit descendant cleanup
ff81ef3  fix: bind CardaLog timeout ownership after parent exit
687d784  test: cover CardaLog detached timeout cleanup
```

Authority: applicable agent instructions; the locked five-language goal and
Phase 8 authority; `STAGE0-WORK-ORDERS.md`; the shared OCaml host-evidence
foundation design; semantic correction report `85010f58d`; and the complete
R7a16 rejection. No applicable `CONTEXT.md` was found. Physical source authority
remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. This review does not accept
shared milestones C–F, R7b/R7c or Stage 0, or change locked language semantics.

Raw sources, command vectors, stdout/stderr, actual certificates, small
reproduction drivers and integrity records are retained at
`/tmp/cardalog-r7a17-astra-review` (`$E`). The 56 earlier actual-source controls
were rerun against this candidate; 28 adjacent controls and two retained-test
fixture controls were added. Each uses the real producer, independent
reconstruction and `compare_dune_certificate`, with installed Dune 3.18.2 as
an external semantic oracle under `(lang dune 3.0)`. Tiny Dune commands use
`--no-config --cache=disabled -j 1` and individual ten-second limits.

**1. P1 — Nested production helpers still return while owned work continues.**

The direct-child fixes work. For every helper, default and TERM-ignoring
children in the original group are stopped. Detached children retaining the
outer token are also stopped after either timeout or early parent exit.
Those controls leave no marker and no live recorded child.

The real nesting used by `test_foundation` remains broken. A parent executing
this bounded helper call reproduces the leak:

```python
import r7a4_attacks as attacks
attacks.run_bounded([sys.executable, "-B", child_path], 2)
```

The child ignores SIGTERM, sleeps 0.8 seconds, writes a marker, then exits.
Run that parent through each outer helper with a 0.2-second limit:

| Outer helper | Return | Child alive at return | Delayed marker |
|---|---|---|---|
| `test_foundation.run_phase` | 124 | Yes | Written |
| `r7a4_attacks.run_bounded` | 124, timed out | Yes | Written |
| `reproduce_foundation._run` | Timeout exception | Yes | Written |

`_owned_pids` returns token matches immediately and does not union them with
the process tree. Each nested helper replaces `CARDALOG_OWNED_PROCESS_TOKEN`.
The inner subprocess therefore has a different token and a separate process
group. Killing the outer group removes its parent but leaves the inner work
running. This is a production composition failure, not a child deliberately
removing its environment. The timeout implementations repeat it in
`test_foundation.py:27,92,118`, `r7a4_attacks.py:20,84,110`, and
`reproduce_foundation.py:35,84,111`.

Preserve invocation ownership across nesting and parent exit, including
escalation and reaping. Do not replace one invocation's ownership with another
without retaining their relationship. Check the cleanup result: all three
helpers currently discard `_pids_gone`'s Boolean result. Keep the new direct
and detached controls, and add the actual nested-helper case. Only owned
processes may be signalled.

Evidence: `$E/runtime-probes.json`, `$E/nested-probes.json` and their retained
parent/child sources. All review children have short finite lifetimes; all
recorded PIDs were gone at the post-probe check. No unrelated process was
signalled. Actual exit 0, exit 7 with its diagnostic, and timeout 124 with its
diagnostic remain preserved by `run_phase`.

**2. P1 — A nonexistent implementation commit passes the real verifier.**

The metadata-free seal prerequisite is improved: with an explicit real
candidate ID, `artifact_evidence.py` now exits 0 outside a Git checkout.
Missing and malformed IDs refuse. But its authentication checks only the
length and hexadecimal spelling. The verifier repeats the same check.

In a metadata-free copy, with unchanged host artifacts and a freshly produced
Dune-only sidecar, set:

```text
CARDALOG_CANDIDATE_COMMIT=ffffffffffffffffffffffffffffffffffffffff
```

The real seal writer exits 0. `git cat-file -e <that-id>^{commit}` in the
candidate repository exits 128: the object does not exist. Nevertheless:

```text
python3 -B validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol
Exit 0
PASS foundation R7a4 {"applications": 36198, "binders": 22925,
"forms": 15648, "module_declarations": 315, "ocaml_hosts": 124,
"patterns": 42402, "physical_rows": 171, "signature_declarations": 2903}
```

The probe did not regenerate the host corpus/report or run the mutation gate.
It used the real immutable verifier; it did not mock its Git or reconstruction
boundary. Evidence: `$E/provenance-probes.json`, `invented-seal.json` and
`provenance-copy`.

`artifact_evidence.py:26–46` and `validate_foundation.py:29–38` must bind the
implementation identity to an independently supplied Git authority and exact
tool blobs, not to a self-consistent pair of JSON strings. Source-pin Git
authentication is separate and continues to pass. The candidate's Git history
is in `/private/tmp/cardalog-stage0-r7a5-work/.git`; the source-authority
repository is not automatically an authority for that implementation commit.

The normal `Makefile` seal recipe also does not supply the newly mandatory
variable. Invoking the exact seal writer with the normal unset environment
fails with `CARDALOG_CANDIDATE_COMMIT must be an explicit 40-digit pinned
provenance value`. Wire an authenticated identity into the normal driver as
well as scratch reproduction. Do not run the expensive prerequisites merely
to rediscover that failure.

**3. P1 — Adjacent malformed Dune syntax still obtains accepted certificates.**

All ten R7a16 grammar witnesses now refuse in both production paths. The fixes
cover scalar actions, template-free bad modes, `name` arity/shape, invalid and
duplicate `wrapped`, illegal library `deps`, and an unmatched closing
parenthesis. Existing action/dependency refusals remain intact.

The following actual source still produces a certificate that the real
checker comparison accepts, while installed Dune refuses:

| Witness | Dune refusal |
|---|---|
| Valid test followed or preceded by `"garbage"` | Expected a stanza S-expression |
| `(rule (target out) (mode banana) (action (write-file out ok)))` | Unknown mode constructor |
| The same with `(mode fallback extra)` | Too many mode arguments |
| `(rule (target out))` | Missing action |
| Two `(target ...)` fields | Duplicate target field |
| Both `(target out)` and `(targets other)` | Mutually exclusive fields |
| Two `(mode ...)` fields | Duplicate mode field |
| Library `(libraries (foo bar))` | Expected library atom |
| Library with two `(libraries)` fields | Duplicate libraries field |
| Library `(public_name (smoke))` | Expected atom |
| `(executables (names) (modules smoke))` | Missing names |
| `(tests (names smoke smoke) ... (action (echo %{test})))` | Multiple rules for `smoke.exe` |

Additional public-name/package arity controls are accepted by both paths and
refused by Dune, though the tiny project's missing package is an earlier Dune
diagnostic; the table above uses unambiguous witnesses.

`dune_parse.py:106–126` and the checker's `_spans` consume a quoted top-level
atom without retaining or refusing it. `_validate_form_shape` validates some
fields but leaves other admitted fields unchecked. `_raw_field` detects
only duplicate fields that a caller actually reads. `rule` does not require
an action. Executable names and repeated test names remain incomplete.

Validate the whole admitted grammar, including field legality, value shape,
cardinality and mutually exclusive fields, before deriving ownership. An
unsupported valid form may receive an explicit bounded refusal. An admitted
malformed form cannot silently certify. Also validate quoted escapes in action
literals: `(echo "\q")` and `(write-file out "\q")` reach both parsers without
lexical refusal. Their current full comparison fails only because of finding
4's unrelated tuple/list bug; correcting that bug must not expose them as
accepted syntax.

Evidence: `$E/controls-summary.json`, `$E/adjacent-summary.json`, and each
control's source and `result.json`.

**4. P1 — Action-tree retention breaks valid JSON round trips and has wrong source coordinates.**

The new `action_tree` is the parser's raw object at `dune_parse.py:741–752`
and `dune_checker.py:640–652`. Quoted literal atoms are Python tuples. JSON
turns those tuples into lists, while reconstruction retains tuples. Thus
producer/checker helper equality passes, but the real serialized certificate
comparison rejects legal source:

```lisp
(test (name smoke) (modules smoke) (action (echo "hello")))
(test (name smoke) (modules smoke) (action (echo "é" %{test})))
(rule (target out) (action (write-file out "literal")))
(rule (alias runtest) (action (echo "\%{test}" "\x25{dep:nope}")))
```

Each producer exits 0 and installed Dune accepts. Real comparison raises
`dune certificate comparison mismatch: dune_files`. Unquoted literal actions
and whole-token quoted templates pass. Nested quoted `setenv` values fail as
well. These are previously supported positives; do not change their tests to
require refusal. Construct an explicit JSON-stable tree in both independent
paths and verify its serialized round trip.

Tree template nodes also retain stanza-relative character offsets without a
coordinate-system tag, while the separate `templates`/`template_bindings`
records have absolute UTF-8 byte offsets. All **46** tree token offsets in the
fresh pinned sidecar fail direct whole-file slicing. The first `%{test}` tree
node has `[266,273]`, which slices ` cardal`. Unicode literals additionally
shift character offsets relative to byte offsets. Preserve exact source
positions in the tree with a declared coordinate system; do not expose these
unlabelled local indices as source locations.

The prior UTF-8 correction remains sound in the separate binding records:
all 46 pinned binding spans slice exactly, including 25 test and 21 dependency
occurrences. Unicode comments, Unicode strings, combined accented/Korean/emoji
text, quoted templates and multiple stanzas also have correct binding spans.
Their correct fields do not cure the new tree fields.

Evidence: `$E/{plain-quoted-literal,unicode-string,write-file-valid,quoted-literal}/result.json`,
`$E/extra-probes.json`, and `$E/pinned-action-tree-slices.json`.

**5. P2 — Copy collision fixes introduce a false plain-copy origin.**

The exact duplicate, physical-source, singular-rule, plural-rule,
action-inferred-rule, `ocamllex`, and mixed plain/hash-copy collision controls
all now refuse through the real producer and checker, as installed Dune does.
This closes the four specific R7a16 target-discovery holes.

But `copy_files_rules` now admits plain `copy_files` and feeds it to code that
unconditionally records `origin.kind: copy_files#` and `line_directive: true`.
A solitary `(copy_files ../family/family_frozen_data.ml)` receives that false
origin in both paths and their comparison accepts. The actual pinned support
bytes were used. Tiny Dune builds of the single copied file establish:

| Rule | Generated bytes equal source | Line directive |
|---|---|---|
| `copy_files` | Yes | Absent |
| `copy_files#` | No | `# 1 "test/family/family_frozen_data.ml"` |

Preserve the actual rule constructor through discovery, identity and origin,
or explicitly refuse the unsupported plain-copy evidence path. Do not change
collision discovery back to skipping it. Relevant code:
`dune_parse.py:639–650`, `support_manifest.py:150–170`, and
`dune_checker.py:658–668,986–992`.

Evidence: `$E/plain-copy-only`, `$E/hash-copy-only`, `$E/extra-probes.json`.
The two actual pinned hash-copy units and their separate generated-byte
obligations remain present.

**6. P2 — Support classification and reproduction evidence still fall short of semantic closure.**

All eight support rows continue to match pinned Git blobs, hashes and lengths.
Denying `src/dune`, `test/dune`, or a copy-source blob causes both paths to
refuse. Physical scope remains 171. Fresh source-only Dune generation and
independent reconstruction compare successfully for the exact pinned files.
Language 3.0 and executable 3.18.2 are separately recorded.

The new ancestor audit is an improvement over hash-only rows: it distinguishes
root configuration from mixed ancestor files and labels `include_subdirs:no`.
It still does not reconstruct the governing configuration. Both paths duplicate
the same regular expressions and labels. The actual root's dev/release
`flags (:standard)` are collapsed to `root-env-flags`, with neither profile,
flag expression nor source position. A helper control changes those flags to
`-nopervasives -open Hidden`; its effect record remains identical. This is a
semantic-projection control, not a claim that a forged Git hash was accepted.

`dune-project` becomes the label `dune-language-and-project-metadata`; unrelated
ancestor stanzas become a list of constructor names without stanza identity.
Includes are a regex over raw text, with no parsing, included-input traversal
or precise refusal for unauthenticated includes. The fixed four-path list does
not query the tree to establish workspace/context absence. This review checked
that the current pin has no `dune-workspace` at the queried root paths; the
certificate does not perform or record that check. Preserve source-located
profile/flag and directory effects, establish the complete relevant
include/context closure or its explicit obligations, and keep unrelated
ancestor owners out of CardaLog. Code: `support_manifest.py:71–124` and
`dune_checker.py:793–835`.

Reproduction now compares six files, including scope and seal, both against
each other and against the candidate reference. It copies/seals the phase,
attack and reproduction runners. Those are real improvements. Remaining gaps:

- `freeze_scope.py` is executed and copied but absent from the seal's exact
  tool set and verifier's `expected_files`.
- The reproduction driver copies working files and reads HEAD; it does not
  authenticate those bytes against that commit. Finding 2 proves the verifier
  does not supply that missing binding.
- Receipt and reproduction lineage are still not read by the validator.
  The probe in finding 2 passes with inherited receipt/reproduction records
  naming `0a563830bec7424b2c38e3207390fe57ed263147` and a seal naming an invented
  commit.
- `commands` remains four descriptive strings, not actual argv, environment,
  exit receipts and log digests. The measured phase logs are not bound into
  the new seal/reproduction or independently checked.

The retained measurement log hashes still match the R7a16 review:

```text
f20e9bc9d3849ff29f3d54e81c6252c8152284235ed3efa515fdba0bb704bc7b  instrumented attacks
150753a24b0c1a4739536a43f6843c69c9a4123dcb4f5d2aaea0faf50cf58efc  post-budget check
ae8aa9a5953c1667ba91e6b10626dc0493e5d8a3bdd8be84a3967c4d0ece148d  post-seal validator
```

No new performance claim or double reproduction is made. Preserve actual
commands/results and their measured-log bindings when a corrected candidate
reaches the scheduled generation gate. Evidence: `$E/audit.json`,
`$E/extra-probes.json`, and the provenance probe.

**7. Test decisions: one prior patch remains valid; the other is obsolete; two more retained gates fail.**

Neither approval-held test file was edited, on disk or in the candidate.
The earlier R7a14 proposal remains minimal and correct for its four stale
expectations:

- Add `source_span` and `coordinate_system` to the two exact expected records.
- Move legal `echo %{test}` to its positive binding control.
- Remove illegal library `deps` from the ownership fixture, preserving the
  ordinary rule dependency and its nonownership assertion.
- Supply the explicit Git authority and expect all eight support paths,
  retaining the 171 physical rows and nonphysical copied units.

All nine tests from that exact proposal pass when evaluated in memory against
R7a17, without writing a test file. The unmodified file independently fails
at the exact-record assertion, legal-echo negative, illegal-library fixture,
and missing support authority. The escaped-literal helper test passes but does
not exercise serialization; it does not excuse finding 4.

The prior `test_harness_budgets.py` proposal is **no longer correct**. Production
now polls and enumerates processes, rather than timing out in `Popen.wait`.
The proposed global `Popen` mock also intercepts `ps` through
`subprocess.check_output`, raising `TypeError: 'Mock' object does not support
the context manager protocol`. The unchanged old `subprocess.run` mock raises
`TimeoutExpired` from the `ps` call and launches nonexistent `phase.py`.

A narrow replacement must mock the current deadline/poll boundary and prevent
real process scanning/signalling, while preserving exact 124/7 statuses,
diagnostics and 120/300/60/420-second budget assertions. This is an **unapplied
replacement proposal**, tested through a separate review driver:

```diff
--- a/test_harness_budgets.py
+++ b/test_harness_budgets.py
@@
 import pathlib
-import subprocess
+import signal
@@
-    error = subprocess.TimeoutExpired(["python3", "phase.py"], 120)
+    process = mock.Mock(pid=12345)
+    process.poll.return_value = None
+    process.wait.return_value = -signal.SIGKILL
     stderr = io.StringIO()
-    with mock.patch.object(harness.subprocess, "run", side_effect=error):
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness, "_owned_pids", return_value=set()), \
+            mock.patch.object(harness, "_terminate_owned") as cleanup, \
+            mock.patch.object(harness.time, "monotonic", side_effect=[0.0, 120.0]):
         with contextlib.redirect_stderr(stderr):
             status = harness.run_phase("validate_foundation", ["python3", "phase.py"], 120)
+    cleanup.assert_called_once()
+    process.wait.assert_called_once()
@@
-    completed = subprocess.CompletedProcess(["python3", "phase.py"], 7)
-    with mock.patch.object(harness.subprocess, "run", return_value=completed):
+    process = mock.Mock(pid=12345)
+    process.poll.return_value = 7
+    process.wait.return_value = 7
+    with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
+            mock.patch.object(harness, "_owned_pids", return_value=set()):
```

Do not replace real descendant-cleanup tests with these unit mocks. Findings
1's actual subprocess controls remain necessary. Reassess this mock proposal
if the correction changes the process boundary again.

Two additional retained gates now fail:

- R7a9's `(rule (modules unrelated))` fixture is invalid Dune. Its new refusal
  is correct, independently confirmed with installed Dune. Repair that test
  only with approval: retain an explicit invalid-form refusal and a valid
  rule/nonowner positive. Do not restore acceptance of the invalid fixture.
- R7a10's `foreign_library` fixture is valid Dune and previously supported.
  Installed `dune rules` accepts the exact stanza with its source present.
  The new stanza allowlist excludes it. This is a compatibility regression,
  not an incorrect expectation. Restore bounded parsing with no OCaml module
  ownership; do not change the expected result to match the regression.

Evidence: `$E/test-review.json`, `$E/focused.json`,
`$E/foreign-library/result.json` and `$E/invalid-rule-fixture/result.json`.
Explicit user approval is required before applying the held test repairs under
the supplied test-change rule and this review's no-test-edit instruction.
Approval is not permission to accept the code defects or start heavy work.

**8. Verification, preservation and next gate.**

Focused Make targets ran separately and serially in a byte-identical scratch
copy, since OCaml fixture compiles write intermediates beside sources. Every
invocation had an outer 260-second limit and retained Make's 60–240-second
recipe limits. `--no-print-directory` avoids the known recursive-Make banner
issue without editing R7a6. Complete outputs are in `$E/focused.json`.

| Exact command | Result |
|---|---|
| `make --no-print-directory -j1 r7a5-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a6-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a7-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a8-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a9-focused` | Exit 2; invalid rule fixture |
| `make --no-print-directory -j1 r7a10-focused` | Exit 2; valid foreign-library regression |
| `make --no-print-directory -j1 r7a11-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a12-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a13-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a14-focused` | Exit 2; stale exact-record expectation |
| `make --no-print-directory -j1 r7a15-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a16-focused` | Exit 0 |
| `make --no-print-directory -j1 r7a17-focused` | Exit 0 |
| `python3 -B test_harness_budgets.py` | Exit 1; stale mock boundary |
| `python3 -B test_r7a4_instrumentation.py` | Exit 0 |
| `python3 -B tdd_red_tests.py` | Exit 0 |

The normal `check` target still omits these focused targets and the budget and
instrumentation unit scripts. Its eventual success alone cannot prove their
regression closure.

| Additional exact command | Bound | Result |
|---|---:|---|
| `python3 -B $E/controls.py` | `timeout --kill-after=5s 180` | Exit 0; 56 actual-source controls |
| `python3 -B $E/adjacent.py` | `timeout --kill-after=5s 180` | Exit 0; 28 adjacent controls |
| `python3 -B $E/audit.py` | `timeout --kill-after=5s 120` | Exit 0; pinned source/support/certificate audit |
| `python3 -B $E/runtime-probes.py` | `timeout --kill-after=5s 30` | Exit 0; direct cleanup and status controls |
| `python3 -B $E/nested-probes.py` | `timeout --kill-after=5s 40` | Exit 0; nested-helper leak, paired detached controls |
| `python3 -B $E/provenance-probes.py` | `timeout --kill-after=5s 180` | Exit 0; seal cases and actual verifier result retained |
| `python3 -B $E/test-review.py` | `timeout --kill-after=5s 60` | Exit 0; individual held tests and in-memory proposals |
| `python3 -B $E/extra-probes.py` | `timeout --kill-after=5s 60` | Exit 0; copy-byte, fixture, span and audit controls |
| `python3 -B validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol` in candidate | `timeout --kill-after=5s 120` | Exit 1; inherited seal schema/pin |
| `git -C /tmp/cabol-cardalog-stage0-r7a17-luna diff --check 2d2a0bf..687d784` | 10 seconds | Exit 0 |

Probe-driver exit 0 means the observations were collected successfully, not
that the candidate passed their semantic cases. The scratch provenance
verifier recomputed the independent inventory and exact counts from the pinned
source. Physical rows and path hash remain authenticated:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The fresh pinned Dune sidecar remains `partial`, with two copied units, four
generated-target context obligations, two copy-byte obligations, two installed
client context obligations and the shared C–F blocker. Dependency edges remain
nonownership facts. The checker imports no producer semantic module; its only
`support_manifest` import is `PIN`. This module separation does not make the
repeated grammar, raw-tree and audit algorithms independently correct: the
external Dune and process oracles above disprove that inference.

The inherited artifacts are not current acceptance evidence. Eight of their
18 sealed hashes differ from candidate files; inherited receipt hashes still
match the inherited artifacts. Seal, receipt and reproduction name old commit
`0a563830bec7424b2c38e3207390fe57ed263147`. The untouched candidate verifier
refuses the old seal schema before semantic verification. No full report
regeneration, double reproduction, full mutation/attack gate, corpus/frontend
build, integration or push was run. Only small source-only sidecars, seals in
scratch space and the stated immutable verification probes were produced.

All 279 tracked candidate files and all 280 observed files retain their
pre-review hashes. Candidate HEAD is unchanged; `git status --short` is clean.
No candidate source, test, artifact or cache was changed. Controller HEAD at
preflight and final integrity check was
`037059bf58b735daf70b542d1e307dccb84081aa`, with the pre-existing ledger change
and two untracked corpus-planning files. The ledger hash remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`; the protected ledger
is neither staged nor modified.

Preserve the rejected candidate. Complete bounded code corrections and real
positive/negative controls, obtain explicit approval for the revised test
repairs, rerun the complete focused set, then obtain fresh immutable review.
Heavy regeneration must wait for that approval and code/test closure under
controller scheduling. This candidate is not an accepted-package cherry-pick.
