REJECT. R7a18 is not independently acceptable. The quoted-action, byte-span,
plain-copy, missing-commit and exact R7a17 grammar witnesses are substantially
corrected. However, successful nested helpers now kill their own callers,
pipe output can cause false timeouts, clean reproduction has a prerequisite
cycle, malformed Dune forms still certify, and ancestor configuration remains
incomplete. Test approval alone cannot close these code defects. Do not
integrate this candidate or run heavy regeneration.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a18-luna`, branch
`family/cardalog-stage0-r7a18-luna`, HEAD
`6268b359302dbd560edcd2dbbdce101d1f054213`, base
`687d78495a21ec70bb1aa0ed95fc6f2e8d3096c1`. Reviewed commits:

```text
5de228d  test: add CardaLog R7a18 blocker controls
57f6ac5  fix: compose CardaLog timeout ownership across helpers
ec36dfa  fix: canonicalize CardaLog Dune action trees and grammar
95b76d3  fix: preserve plain CardaLog copy origins
079930b  fix: authenticate CardaLog implementation provenance
aa98219  test: cover CardaLog ancestor configuration provenance
d89d44b  fix: bind CardaLog ancestor configuration effects
7441158  test: expose CardaLog R7a18 focused gate
6268b35  fix: reap CardaLog attack descendants before pipe timeout
```

Authority: applicable agent instructions; the locked five-language goal and
Phase 8 language/evidence boundaries; `STAGE0-WORK-ORDERS.md`; the shared
OCaml host-evidence design; semantic correction `85010f58d`; and the complete
[R7a17 rejection](../cardalog-stage0-r7a17-astra-2026-09-17/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review neither changes locked
language semantics nor accepts shared C–F, R7b/R7c or Stage 0.

Raw source controls, actual command vectors/results, certificates and review
drivers are retained at `/tmp/cardalog-r7a18-astra-review` (`$E`). Candidate
files and retained tests were not edited. Tiny installed-Dune controls use
Dune 3.18.2, `(lang dune 3.0)`, `--no-config --cache=disabled -j 1`, and
individual ten-second limits. All 56 earlier source controls and 28 R7a17
adjacent controls were replayed; 27 additional grammar cases were added.

**1. P1 — Shared timeout tokens make successful nested helpers terminate themselves.**

The exact prior outer-timeout witness now stops its nested TERM-ignoring
child through all three helpers. Each returns its expected timeout result;
no child is alive at return and no delayed marker is written. Direct timeout
and detached-child controls were also retained.

But the new ownership rule is not compositional. Each helper reuses the
inherited `CARDALOG_OWNED_PROCESS_TOKEN`. `_owned_pids` selects every process
with that token, including the process executing the inner helper. After its
child exits, the inner helper treats its own caller as a surviving descendant
and `_terminate_owned` sends it SIGTERM. Excluding only the launched child
PID does not define the current invocation's subtree.

The independent positive control launches a parent which calls an inner
helper on `[sys.executable, '-c', 'pass']`, then writes its returned result.
The inner deadline is two seconds; the outer deadline is four seconds. All
nine inner/outer combinations fail:

| Outer helper | Each inner helper: phase, attack, reproduction | Parent result file |
|---|---|---|
| `test_foundation.run_phase` | Returns `-15` | Absent |
| `r7a4_attacks.run_bounded` | Returns `124, True` | Absent |
| `reproduce_foundation._run` | Raises `reproduction command failed (-15)` | Absent |

These are successful, output-free commands, not deadline races. The outer
attack path additionally mislabels an observed process failure as timeout
because its historical `seen` set is nonempty. The standalone phase controls
still preserve exit 0 and exit 7 with the correct diagnostic.

Relevant code: `test_foundation.py:27,98,124`, `r7a4_attacks.py:20,86,113`,
`reproduce_foundation.py:35,86,115`. Use invocation-specific ownership with
retained ancestry: an outer invocation must own nested descendants without
an inner invocation owning itself, its ancestors or sibling invocations.
Retain real success, nonzero, timeout, detached-child and parent-exit pairs.
The three cleanup routines also continue to discard `_pids_gone`'s Boolean
result; do not claim reaping without checking its outcome.

Evidence: `$E/nested-success.{py,json}`, `$E/nested-probes.json`,
`$E/runtime-probes.json`, `$E/cleanup-final.json`. All recorded child PIDs
were gone at the final check. No unrelated process was signalled.

**2. P1 — The attack helper blocks its own captured output until timeout.**

`r7a4_attacks.py:120–139` launches stdout/stderr pipes, polls until child exit,
and calls `communicate()` only afterwards. A child that fills either pipe
cannot exit while the parent waits for it. This is a regression from the
previous `communicate(timeout=...)` boundary.

| Child command output | `run_bounded(..., 2)` | Captured bytes | Direct `subprocess.run(..., timeout=2)` |
|---|---|---:|---|
| 10 stdout bytes | Exit 0, no timeout | 10 | Exit 0 |
| 1,000,000 stdout bytes | Exit 124, timed out | 65,536 | Exit 0, all 1,000,000 bytes |
| 1,000,000 stderr bytes | Exit 124, timed out | 65,536 | Exit 0, all 1,000,000 bytes |

The exact child is `python -c 'import sys;sys.stdout.write("x"*1000000)'`,
with `stderr` substituted for the second case. The helper returned after
2.59 and 2.49 seconds respectively. Drain pipes while the child is running,
while retaining bounded descendant cleanup when an exited parent leaves a
pipe open. Do not fix the false timeout by extending the test deadline or
truncating legitimate output. Evidence: `$E/pipe-controls.{py,json}`.

**3. P1 — Authenticated provenance is improved, but the clean driver cannot finish and evidence checks remain incomplete.**

The nonexistent-commit hole is closed. In a metadata-free scratch copy:

| Seal input | Result |
|---|---|
| Missing explicit repository or commit | Refused |
| Malformed ID | Refused |
| `ffffffffffffffffffffffffffffffffffffffff` | Refused: commit absent |
| Real candidate ID with the source-authority repository | Refused: commit absent there |
| Older implementation commit with current tools | Refused: tool blob differs |
| Correct candidate repository and exact HEAD | Exit 0 |
| Changed `freeze_scope.py` with that same HEAD | Refused: tool blob differs |

The actual verifier also refuses the invented commit. `freeze_scope.py` is
now in both the seal and reproduction tool sets. Make's seal/verify recipes
now supply the repository and commit. These are real corrections.

Three production gaps remain:

- **Clean reproduction prerequisite cycle.** `_clean_generation` copies only
  `TOOL_FILES`, then runs `make build manifest inventory analyze evidence
  verify`. `validate_foundation.py:61–66` now requires
  `out/reproducibility.json`. No preceding generator creates that file; the
  reproduction driver writes it only after both `_clean_generation` calls
  return. The actual verifier with otherwise valid scratch artifacts and a
  current authenticated seal fails with `reproduction evidence: [Errno 2]
  No such file or directory: 'out/reproducibility.json'`. This establishes
  the failure without running the prohibited full regeneration. Separate
  immutable semantic verification from final reproduction-evidence
  verification, and verify final evidence after its real production. Do not
  copy a stale or invented success receipt into the clean scratch roots.
- **Normal test/attack driver loses repository authority.** Make's variables
  are passed with `env` only to the seal/verify recipes. The next recipe is
  plain `timeout 420 python3 test_foundation.py`; `PHASES` invokes the verifier
  with only `--repo`. With the normal unset caller environment, that exact
  verifier argv fails `candidate repository authority is required`.
  Propagate the independently chosen implementation authority through every
  phase and attack invocation. A successful prerequisite recipe cannot
  export its process environment back into Make.
- **A success-shaped reproduction object is still enough.** The real verifier
  accepts the minimal JSON below, with the old R7a7 receipt untouched. There
  are no generation hashes, archive hashes, commands, results or log digests.
  It also accepts an empty seal `provenance.tool_blobs` object. Actual Git
  authentication still binds tool bytes, but these claimed evidence fields
  are not checked for completeness or equality.

```json
{
  "schema": "cardalog-stage0-reproducibility-r7a18-v1",
  "status": "r7a18-clean-double-reproduction",
  "candidate_commit": "6268b359302dbd560edcd2dbbdce101d1f054213",
  "provenance": {
    "commit": "6268b359302dbd560edcd2dbbdce101d1f054213",
    "repo": "/private/tmp/cabol-cardalog-stage0-r7a18-luna"
  }
}
```

Both minimal-reproduction and empty-tool-blobs verifier probes exit 0 and
print the real foundation counts. Old reproduction lineage is correctly
refused, but replacing its label/commit is insufficient evidence of two
clean runs. `r7a7-receipt.json` remains unread. The reproduction driver's
`commands` remain four descriptive strings, without actual argv,
environment, exit receipts or measured-log bindings. Reconstruct the exact
expected evidence and compare it. Do not turn these synthetic review inputs
into acceptance artifacts.

Code: `reproduce_foundation.py:138–152,177–199`,
`validate_foundation.py:48–66`, `Makefile:4–5,25–29`,
`test_foundation.py:20–24`. Evidence: `$E/provenance-probes-v2.py`,
`$E/provenance-v2.json`, `$E/real-seal.json` and `$E/provenance-copy`.

**4. P1 — Admitted Dune grammar still accepts malformed source.**

The exact R7a17 quoted top-level atom, rule-mode, missing-action, duplicate
field, library-list, empty-name and duplicate-test-name witnesses now refuse
through both source paths. Invalid escapes in quoted action literals also
refuse. That does not close the whole admitted grammar.

The following source fragments still produce a serialized certificate which
the real checker comparison accepts; installed Dune refuses each. These
controls include a valid `smoke.opam` to avoid the prior missing-package
ambiguity.

| Context and field | Independent Dune result |
|---|---|
| Library `(public_name smoke extra)` / `(public_name)` | Too many / not enough arguments |
| Test `(package smoke extra)` / `(package)` | Too many / not enough arguments |
| Rule `(alias one two)` / `(alias)` | Too many / not enough arguments |
| Rule `(target out other)` / `(target)` | Too many / not enough arguments |
| Rule `(target (out))` | Unknown constructor `out` |
| Foreign library `(language bogus)` / `(language c cxx)` | Unknown language / too many arguments |
| Foreign library `(archive_name c_stubs other)` | Too many arguments |
| Foreign library `(modes bogus)` / `(c_flags -O2)` | Unknown fields; actual fields are not those names |
| Executable `(public_name smoke extra)` | Too many arguments |
| Executables `(names smoke)` with `(public_names smoke extra)` | Different list lengths |
| Library `(name "bad name")` | Invalid library name |
| Library `(libraries "\q")` | Unknown quoted escape |

The last row proves lexical validation still depends on whether a consumer
happens to decode the atom. The singular-target checks in copy-conflict
discovery do not validate ordinary rules when no copy needs that path.
`_validate_form_shape` in `dune_parse.py:371` and `dune_checker.py:361`
validates some scalar shapes but leaves cardinalities and admitted foreign
fields incomplete. Validate the entire admitted syntax before deriving facts;
unsupported valid syntax may explicitly refuse, malformed admitted syntax
must not certify.

Valid public-library, package, rule-alias and foreign-library controls pass
both paths and Dune. The unchanged R7a10 foreign-library test now passes;
valid foreign `flags (:standard -O2)` and `include_dirs .` also pass. Preserve
these positives. Do not repair strictness by dropping valid foreign-library
support again. Evidence: `$E/adjacent-summary.json`,
`$E/grammar-extra.{py,json}` and each `extra-*/result.json`.

**5. P2 — The actual pinned ancestor configuration is still misrepresented.**

All eight support rows match pinned Git blobs, hashes and lengths. Both paths
refuse denied ancestor/copy-source blobs. They now query the pinned tree for
`dune-workspace` and `dune-workspace.sexp`, rather than assuming absence.
Unrelated ancestor owners remain outside the CardaLog owner set.

However, the pinned root Dune file is:

```lisp
(env
 (dev
  (flags (:standard)))
 (release
  (flags (:standard))))
```

Both fresh producer and checker emit only:

```json
{"kind":"env-flags","profile":"dev","expression":"(:standard",
 "source_span":[0,33],"coordinate_system":"utf8-byte-offsets"}
```

The expression lacks its closing parenthesis, the span is an incomplete
outer stanza, and the release profile disappears. Changing only release
flags to `(-nopervasives -open Hidden)` leaves the effects identical. Multiline
flag expressions produce no effects at all. This is a defect in the current
pinned audit, not merely a future unsupported feature.

Additional configuration controls use tiny Git repositories containing the
required support blobs and independently selected local commits. The
functions' pin constants are changed in memory for these configuration-only
controls; this is not a forged acceptance at the production source pin.
Both reconstruction paths:

- accept `(include dune)` as a closed known include, while actual Dune reports
  recursive inclusion;
- accept `(banana whatever)` with no effects, while Dune rejects its constructor;
- reject the legal comment `; (include absent.inc)` as an unauthenticated include.

The regex audit neither parses includes nor traverses them with cycle checks.
`dune-project` is still represented by a whole-file metadata label; unrelated
ancestor stanza spans contain only the opening constructor, without complete
stanza identity. Parse the governing syntax, preserve complete source-located
profiles/expressions, and authenticate or precisely refuse its full include
and context closure. Hash equality is source identity, not semantic closure.
Code: `support_manifest.py:71–155`, `dune_checker.py:826–924`.
Evidence: `$E/audit.json`, `$E/config-controls.{py,json}`.

**6. Corrected action trees and copy origins are independently confirmed.**

The real JSON round trip now accepts quoted literal actions, Unicode strings,
quoted environment values, escaped-percent/hex-percent literals, whole-token
quoted templates and `write-file` literals. Both canonical trees are JSON
stable. All 46 pinned action-tree token spans now slice the original whole
file exactly; so do all 46 separate binding spans (25 test, 21 dependency).
Unicode comments, accented/Korean/emoji text and multiple stanzas retain
correct UTF-8 byte coordinates. Invalid action escapes now fail directly.

A solitary plain `copy_files` now records `origin.kind: copy_files` and
`line_directive: false`; hash-copy retains `copy_files#` and `true`. Their
identities retain the constructor. Actual tiny Dune builds confirm plain
copy bytes equal source and hash-copy adds
`# 1 "test/family/family_frozen_data.ml"`. Duplicate, physical-source,
singular/plural/inferred-rule, lexer and mixed-copy collisions still refuse.
The pinned two hash-copy units retain separate generated-byte obligations.

Fresh source-only Dune generation and independent reconstruction compare
successfully for the exact pinned files. Dependency edges remain nonownership
facts. The checker imports no producer semantic module; its sole
`support_manifest` import is `PIN`. Nevertheless the repeated parser/audit
algorithms make the same mistakes in findings 4–5. Module separation and
helper equality cannot replace the independent Dune oracle.

Evidence: `$E/controls-summary.json`, `$E/extra-probes.json`,
`$E/pinned-action-tree-slices.json`, `$E/pinned-sidecar`.

**7. Held tests: exact current decisions, with no edits applied.**

The following are proposals for explicit approval, not authorized test edits.
Do not change a valid expected result to accommodate findings 1–5.

- **R7a14:** the prior minimal proposal remains valid. Add
  `source_span: [57,73]` and `[79,86]` respectively, plus
  `coordinate_system: "utf8-byte-offsets"`, to the two exact template records.
  Remove only legal `(test (name smoke) (action (echo %{test})))` from the
  negative list and add its positive binding test below. Remove only
  `(deps hidden.ml)` from the library fixture; retain the ordinary rule
  dependency and its nonownership assertions. Pass the explicit repository
  authority to both `reconstruct_dune_certificate` calls. Add `dune`,
  `src/dune`, `test/dune` to the expected support set, retaining 171 physical
  rows and nonphysical copies. All nine proposed tests pass in memory.
- **Budget mocks:** the R7a17 replacement remains correct for this candidate.
  Replace the obsolete `subprocess.run` mocks at the poll/deadline seam, as
  shown below. Exact statuses, diagnostics and 120/300/60/420 budgets stay
  unchanged. The earlier `Popen.wait`-timeout proposal still fails because it
  intercepts the helper's `ps` subprocesses. Real cleanup tests remain required.
- **R7a9:** the source `(rule (modules unrelated))` is invalid Dune. Retain an
  explicit refusal for it; use a legal ordinary rule for the nonowner positive.
  The exact small replacement below passes in memory. Do not restore acceptance
  of the invalid source.
- **R7a10:** no repair is needed. The valid foreign-library compatibility defect
  is fixed, and the unchanged full focused target passes.
- **R7a6, newly affected:** its exact Make dry-run prefix no longer matches the
  inserted `env` wrapper. The one-command, read-only property still holds. The
  current assertion-only proposal below passes in memory. Reassess it after
  fixing production authority propagation; restoring a compatible valid
  recipe may avoid this test change entirely.

R7a14 positive addition:

```python
def test_echo_test_template_is_bound() -> None:
    data = b"(test (name smoke) (action (echo %{test})))"
    for item in both_stanzas(data):
        assert len(item["templates"]) == 1
        assert item["templates"][0]["kind"] == "test"
        assert item["templates"][0]["action_path"] == ["action", "echo", "arg", "0"]
        assert item["test_bindings"] == [
            {"name": "smoke", "mode": "exe", "target": "_build/default/smoke.exe"}
        ]
```

Budget-mock replacement (import `signal` instead of `subprocess`):

```python
# Timeout test: keep the existing status and diagnostic assertions.
process = mock.Mock(pid=12345)
process.poll.return_value = None
process.wait.return_value = -signal.SIGKILL
stderr = io.StringIO()
with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
        mock.patch.object(harness, "_owned_pids", return_value=set()), \
        mock.patch.object(harness, "_terminate_owned") as cleanup, \
        mock.patch.object(harness.time, "monotonic", side_effect=[0.0, 120.0]):
    with contextlib.redirect_stderr(stderr):
        status = harness.run_phase("validate_foundation", ["python3", "phase.py"], 120)
cleanup.assert_called_once()
process.wait.assert_called_once()

# Nonzero test: keep the existing status and diagnostic assertions.
process = mock.Mock(pid=12345)
process.poll.return_value = 7
process.wait.return_value = 7
with mock.patch.object(harness.subprocess, "Popen", return_value=process), \
        mock.patch.object(harness, "_owned_pids", return_value=set()):
    with contextlib.redirect_stderr(stderr):
        status = harness.run_phase("r7a4_attacks", ["python3", "phase.py"], 300)
```

R7a9 replacement for the final two lines of its Dune ownership test:

```python
invalid = b"(rule (modules unrelated))"
try:
    parse_stanza(invalid, 0, len(invalid))
except ValueError:
    pass
else:
    raise AssertionError("illegal rule modules field was accepted")
valid = b"(rule (alias runtest) (action (echo okay)))"
false_kind = parse_stanza(valid, 0, len(valid))
assert not owns_module(false_kind, "unrelated")
```

R7a6 replacement for the dry-run assertion, if this recipe shape remains:

```python
assert len(lines) == 1 and lines[0].startswith("timeout 120 env CARDALOG_CANDIDATE_REPO="), lines
assert " python3 validate_foundation.py --repo " in lines[0], lines
assert " --candidate-repo " in lines[0], lines
```

Evidence: `$E/test-review.json`, `$E/additional-test-proposals.json` (complete
unapplied R7a6/R7a9 diffs), and the prior exact R7a14 repair. No expectation,
fixture, timeout or cleanup assertion was edited on disk.

**8. Verification, unchanged scope, and next gate.**

Focused targets ran separately and serially in a byte-identical scratch copy;
OCaml fixture tests write intermediates beside their source. Each invocation
had an outer 260-second bound in `$E/focused-driver.py`, plus Make's retained
60–240-second recipe bounds. The whole driver had a 900-second limit.

| Exact command | Result |
|---|---|
| `make --no-print-directory -j1 r7a5-focused` | 0 |
| `make --no-print-directory -j1 r7a6-focused` | 2; Make prefix assertion |
| `make --no-print-directory -j1 r7a7-focused` | 0 |
| `make --no-print-directory -j1 r7a8-focused` | 0 |
| `make --no-print-directory -j1 r7a9-focused` | 2; invalid rule fixture |
| `make --no-print-directory -j1 r7a10-focused` | 0 |
| `make --no-print-directory -j1 r7a11-focused` | 0 |
| `make --no-print-directory -j1 r7a12-focused` | 0 |
| `make --no-print-directory -j1 r7a13-focused` | 0 |
| `make --no-print-directory -j1 r7a14-focused` | 2; exact-record assertion |
| `make --no-print-directory -j1 r7a15-focused` | 0 |
| `make --no-print-directory -j1 r7a16-focused` | 0 |
| `make --no-print-directory -j1 r7a17-focused` | Initial 2; isolated repeat 0 |
| `make --no-print-directory -j1 r7a18-focused` | 0 |
| `python3 -B test_harness_budgets.py` | 1; obsolete mock boundary |
| `python3 -B test_r7a4_instrumentation.py` | 0 |
| `python3 -B tdd_red_tests.py` | 0 |

The initial R7a17 cleanup marker failure and a detached early-exit marker in
`nested-probes.json` occurred while other small review controls were active.
They are preserved as inconclusive timing results, not silently discarded.
After those controls completed, the smallest affected target was rerun alone
with `timeout --kill-after=5s 75 make --no-print-directory -j1 r7a17-focused`:
exit 0, all retained cleanup assertions unchanged. No general timing or
performance claim is made. The deterministic nested-success and pipe failures
above remain independent blockers. The normal `check` target still omits all
focused targets and the budget/instrumentation unit scripts.

Additional exact commands and their outer bounds:

| Command (each uses `python3 -B $E/…`) | `timeout --kill-after=5s` bound | Driver exit |
|---|---:|---:|
| `controls.py` | 180 | 0 |
| `adjacent.py` | 180 | 0 |
| `grammar-extra.py` | 150 | 0 |
| `audit.py` | 120 | 0 |
| `runtime-probes.py` | 30 | 0 |
| `nested-probes.py` | 40 | 0 |
| `nested-success.py` | 60 | 0 |
| `pipe-controls.py` | 20 | 0 |
| `provenance-probes-v2.py` | 360; each verifier at most 120 | 0 |
| `config-controls.py` | 100 | 0 |
| `test-review.py` | 60 | 0 |
| `extra-probes.py` | 60 | 0 |

Driver exit 0 means observations were collected, not that every semantic case
passed. The unchanged candidate command
`timeout --kill-after=5s 120 python3 -B validate_foundation.py --repo
/Users/angerman/Projects/zw3rk/cabol --candidate-repo
/tmp/cabol-cardalog-stage0-r7a18-luna` exits 1 at the inherited seal schema.
`git diff --check 687d784..6268b35` exits 0. Make dry-runs do not execute the
heavy prerequisites.

Pinned source and retained independently reconstructed counts remain:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The fresh Dune sidecar is still partial: two copied units, four generated-target
context obligations, two copy-byte obligations, two installed-client context
obligations and the shared C–F blocker. Existing artifacts cannot qualify this
candidate: seven of 18 inherited sealed hashes differ; seal, receipt and
reproduction still name `0a563830bec7424b2c38e3207390fe57ed263147`.
No full regeneration, double reproduction, full mutation/attack gate, corpus
or frontend build, integration or push was run. Scratch Dune-only generation,
tiny seals and narrowly targeted provenance probes are not acceptance evidence.

All 280 tracked candidate files and all 281 observed files retain their
pre-review hashes. Candidate HEAD is unchanged and its status is clean.
Controller HEAD before this report was
`238be9837eca91df256817879dec223a5119b904`. The pre-existing ledger edit and
two untracked corpus-planning files were preserved. Ledger SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`; the ledger is neither
staged nor modified.

Preserve the rejected candidate. Correct the bounded code defects with real
positive/negative controls, obtain explicit approval for the held test repairs,
rerun the affected and retained focused gates, and obtain fresh immutable review.
Heavy regeneration must wait for that approval and code/test closure under
controller scheduling. This is not an accepted-package cherry-pick.
