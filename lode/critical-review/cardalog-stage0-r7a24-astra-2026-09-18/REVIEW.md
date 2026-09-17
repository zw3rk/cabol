REJECT. R7a24 closes the exact R7a23 grammar witnesses, fixes reverse include
expansion and UTF-8 ordering, rejects conflicting supplied tool bytes, and
repairs direct replay cancellation. It introduces an immediate reproduction
entry-point failure and a source-authority regression. Historical execution
lineage, enclosing-phase cancellation, aggregate deadlines, and admitted Dune
grammar still have demonstrated defects. The five held test approvals are
separate dependencies. Do not integrate or grant production qualification a lease.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a24-luna`, branch
`family/cardalog-stage0-r7a24-luna`, HEAD
`46f3b7be8a2821e3182ab343708859b22df2dabb`, base
`7aa03f53621601c479ca132aef2f7b0546cb04fb`. Reviewed commits:

```text
0b2ec71 test: add CardaLog R7a24 boundary controls
46f3b7b fix: close CardaLog R7a24 trust boundaries
```

Authority: applicable global/project instructions, the locked five-language
migration goal, the complete Phase 8 authority, Stage 0 work orders, and the
complete [R7a23 rejection](../cardalog-stage0-r7a23-astra-2026-09-18/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review accepts no shared C–F
milestone, R7b/R7c, Stage 0 closure, artifact qualification, or language change.

Evidence is retained in `/tmp/cardalog-r7a24-astra-review` (`$E`): executable
review drivers, authenticated tiny Git fixtures, full logs, and JSON results.
The candidate was not edited. Focused targets ran serially in `$E/focused-copy`,
a separate local Git repository initialized from identical candidate files.
The controller expressly allowed the bounded tiny OCaml compilation within
R7a5/7/8/10/11 controls. That permission did not grant a production/heavy lease.

**1. P1 — reproduction fails before the first generation.**

`reproduce_foundation.py:366` imports only `authenticate_candidate` from
`artifact_evidence`. Line 369 calls `candidate_tree`, which is neither imported
nor defined. With the exact candidate repository and commit supplied, `main()`
raises:

```text
NameError("name 'candidate_tree' is not defined")
```

The bounded entry-point control authenticated the real candidate. It replaced
only `_clean_generation` with a forbidden-launch sentinel to prevent production
work. The sentinel recorded zero calls; the failure occurs before it. No
generation or reproduction was performed to establish this finding.

Import the helper and add a paired entry-point control that reaches the first
authorized generation seam with valid provenance and refuses invalid provenance
before that seam. The current focused gate never calls this path.

Evidence: `$E/entry-seam.py`, `$E/entry-seam.log`.

**2. P1 — protecting ownership identity now overwrites the selected source authority.**

The fresh ownership token and inherited lineage are protected correctly from
`extra_env`. However, `reproduce_foundation.py:197-201` also overwrites
`CARDALOG_AUTH_REPO` after applying deliberate overrides. When the verifier
imports this module, `AUTHORITY` defaults to the tool checkout. It is assigned
the requested source repository only by the reproduction program's `main()`.

In a real child, passing `CARDALOG_AUTH_REPO=/explicit/correct/source` produces
`/tmp/cabol-cardalog-stage0-r7a24-luna` instead. A separate authenticated tiny
Makefile writes its received authority to its output. Actual
`_trusted_generation_replay` with an explicit independent source repository
refuses because its generated output contains the wrong repository. The paired
control setting the module global to that same source repository accepts.

The earlier Make transport check still observes the correct value passed to
`_run`; it cannot detect this later overwrite. Preserve the fresh ownership
fields while honoring the deliberate source-authority argument. Do not require
the verifier to mutate a module global to transport an explicit input.

Evidence: `$E/replay-input-controls.{py,json,log}`,
`$E/authority-replay.{py,json,log}`, `$E/final-controls.json`.

**3. P1 — current-schema receipts still certify invented execution lineage.**

The supplied root is now authenticated against all seventeen pinned inputs.
The original distinct-root Makefile that merely copies retained outputs refuses
before any trusted replay. Mismatching `Makefile`, `reproduce_foundation.py`,
or `scope.json`, and a missing Makefile likewise refuse with zero launches.
The independently authenticated tree field also participates in provenance.
These improvements should remain.

The complete reproduction helper nevertheless still accepts false historical
claims. The review uses a one-file Git source authority, the unchanged candidate
helper implementations, and an independently selected tiny candidate whose
Makefile generates six deterministic fixture outputs. No production output is
generated. Actual Git archive and analyzer commands produce the current-schema
inventory receipts and logs.

There are two distinct accepted controls:

- A genuine positive executes the authenticated generator in two separate roots
  and submits its actual logs and outputs. The full helper accepts after two
  verifier replays and independent archive/inventory reconstruction.
- Real historical commands in two other roots execute a different Makefile
  that copies retained outputs. After the submitted verifier root's own tool
  bytes match the selected candidate, those same copy-command receipts also
  accept. Their claimed tool hashes name the generator, not the Makefile that
  actually executed. Empty logs and equal outputs do not distinguish them.

Changing the genuine positive's generation cwd values to `/nonexistent-one`
and `/nonexistent-two` also accepts. The verifier's own replay executes neither
claimed root. Do not solve this by requiring deleted temporary directories to
remain on disk. Either establish execution lineage when commands actually run,
or make the verifier-owned executions the evidence. Replaying content does not
authenticate an arbitrary historical cwd/tool claim.

The inventory extension has the same defect. At
`validate_foundation.py:278-283`, `expected_root` comes from the submitted
receipt itself. `input_root_id` is a deterministic hash of the archive digest
and inventory index; it contains no authenticated execution relationship.
`validate_inventory_receipt` then checks only path form and the basename prefix
`cardalog-r7a16-archive-`.

From the real current-schema positive, coherently changing `input_root` and
`argv[1]` to `/private/tmp/cardalog-r7a16-archive-coherent-never-existed` accepts
through the complete boundary. Its hashes and deterministic extraction ID are
unchanged. Coherent `/.` and parent-component spellings also accept.
Changing only argv refuses, and coherently making both inventory roots equal
refuses before launch. The latter controls do not establish where either
accepted inventory command actually ran.

Preflight is also incomplete. Malforming the second generation's command,
authority, or tool hash causes the first trusted generation to run before
refusal. A wrong inventory `input_paths` list is compared against itself during
preflight and refuses only after both launches. The original wrong input-root
digest also incurs both launches before independent reconstruction rejects it.
All structural role, command, path-vector, and tool checks must precede the
execution loop. Content reconstruction can then run under the common deadline.

Evidence: `$E/receipt-boundaries.{py,json,log}` (38 observations),
`$E/receipt-current-controls.{py,json,log}` (13 observations),
`$E/real-receipt-fixture.json`, `$E/real-current-positive.json`, and the retained
`receipt-*` / `true-generation-*` fixtures. These are complete helper-boundary
results, not a claim that the full production verifier accepts a tiny report.

**4. P1 — enclosing phase cancellation still leaves ready replay descendants alive.**

Direct replay cleanup now works for ready detached TERM-ignoring children under
success, nonzero exit, local timeout, inherited ownership, SIGINT, SIGTERM, and
an enclosing `timeout` command. Nesting replay under `reproduce_foundation._run`
also cleans those children. One million bytes on each output stream are drained
with the exact expected hashes. The unrelated sentinels remain alive and exit 0.

The actual `test_foundation.run_phase` composition remains incomplete. That
runner creates a separate session for the verifier, but has no cancellation
cleanup around its polling loop (`test_foundation.py:167-209`). After a real
child readiness handshake, signalling the outer phase process leaves its
verifier and detached child running. A real outer `timeout` has the same result.

| Enclosing runner and condition | Exit | Forbidden child marker |
|---|---:|---|
| Phase: success | 0 | Absent |
| Phase: nonzero inner replay | 1 | Absent |
| Phase: local 0.8-second timeout | 124 | Absent |
| Phase: SIGINT after readiness | -2 | **Present** |
| Phase: SIGTERM after readiness | -15 | **Present** |
| Phase: `timeout --kill-after=1s 0.8` | 124 | **Present** |
| Phase: inherited pipes with local timeout | 124 | Absent |
| Phase: large streams | 0 | Absent |
| Reproduction runner: the same eight conditions | Expected success/failure | Absent in all eight |

Children write at 1.5 seconds and then exit themselves. Every observed child
was gone after observation. No unrelated process was signalled. The original
helper early-exit test also passes ten times at its unchanged 0.5-second budget
with no 0.7-second marker or cleanup warning. All nine helper-success nesting
combinations preserve the caller. Attack-runner stream controls retain their
original two-second budget.

The original 0.3-second replay inherited-pipe probe expired during the newly
added authentication work before its child became ready. It is not evidence
of child cleanup. Separate direct and nested replay controls with a 0.8-second
aggregate input reach ready inherited-pipe children, accept the successful
generation, and remove the children. The original committed helper budgets and
marker assertions were not changed.

Cover the enclosing phase's lifetime as well as the inner command. Keep
ownership restricted to this invocation and preserve signal/exit semantics.
Also keep handlers active through post-command cleanup: the new `_run` restores
them at line 254 before its final descendant observation and cleanup at 260-265.
That last window is a code-review concern, not an additional claimed runtime
counterexample.

Evidence: `$E/replay-runtime-corrected.{py,log}` and
`$E/runtime-corrected/replay-runtime.json`; `$E/runtime-nested-controls.{py,log}`
and `$E/runtime-nested/results.json`; `$E/replay-pipes-adjacent.{py,log}` and
`$E/runtime-pipes-adjacent/replay-runtime.json`; `$E/early-exit-repeats.json`,
`$E/nested-success.json`, `$E/pipe-controls.json`.

**5. P2 — the aggregate deadline does not cover authentication and cleanup.**

The verifier still creates its own 1800-second deadline rather than inheriting
the 120-second Make/phase contract. `_trusted_generation_replay` authenticates
and materializes the Git inputs before checking its supplied deadline. Those
Git calls have no subprocess timeout. Later tool-hash Git reads have the same
problem. Only generation and the final archive/inventory commands receive the
remaining budget.

A bounded Git shim sleeps 0.03 seconds and then execs the real Git command.
With a 0.05-second aggregate deadline, replay still performs 52 real Git calls
and refuses only after 3.249 seconds. No generation launches. The valid direct
inherited-pipe control with a 0.8-second aggregate input returns after 1.542
seconds, including cleanup. These observations establish incomplete deadline
coverage; they do not estimate production generation time.

Pass one caller-owned deadline through authentication, materialization, command
execution, output reads, and bounded cleanup. Handle cancellation while any
owned work remains. Increasing held test budgets cannot close this defect.

Evidence: `$E/replay-input-controls.{py,json,log}` and the runtime evidence above.

**6. P1 — all 33 frozen grammar negatives close, but eight adjacent malformed forms pass.**

All eighteen R7a22 cases and all fifteen R7a23 additions now refuse through
both the actual producer sidecar and independent checker. Tiny Dune 3.18.2
projects independently refuse those forms too. Legal metadata, one env with
two profiles, empty flag forms, quoted flags, valid include chains, and valid
`echo`, `run`, `progn`, `chdir`, and `setenv` neighbors remain admitted.

The new action validator explicitly accepts the nonexistent `redirect`
constructor when it has three arguments. Metadata checks also remain partial.
Each row below passes both complete certificate paths and
`compare_dune_certificate`, while actual Dune refuses:

| Governing form | Dune diagnostic |
|---|---|
| `(rule (alias okay) (action (redirect output x (echo yes))))` | Unknown constructor redirect |
| `(rule (alias okay) (action (progn (redirect output x (echo yes)))))` | Unknown nested constructor redirect |
| `(using nonsense 1.0)` | Unknown extension |
| `(using menhir 99.0)` | Unsupported extension version for Dune language 3.0 |
| `(source (github nobody))` | Repository must have form user/repo |
| `(license (MIT))` | Atom or quoted string expected |
| `(maintainers (bob))` | Atom or quoted string expected |
| `(license MIT)` followed by `(license BSD)` | Field present too many times |

Action rows live in `src/dune`; metadata rows live in `dune-project` after
`(lang dune 3.0)`. The legal `with-stdout-to` neighbor and valid
`(authors Alice)` / `(using menhir 2.1)` controls pass all three paths.

Complete the grammar of every admitted constructor, including nested actions,
argument types, singleton rules, and applicable extension versions. Reject
unnecessary unsupported constructors explicitly. Producer/checker equality is
not an independent grammar oracle. Relevant code is
`support_manifest.py:265,315,336,344` and
`dune_checker.py:996,1055,1088,1096`.

Keep subset refusals distinct from invalid grammar. Dune accepts `(progn)` and
`(authors Alice Bob)`, while both certificate paths refuse them. Dune also
accepts the retained nested ordered-set and repeated-empty-include neighbors
that this bounded subset rejects. Empty nested actions refuse with an
`IndexError`; they do not produce false certificates, but should have a located
unsupported/malformed diagnostic. One unchanged physical byte-executable
control is likewise outside the certificate subset; its Dune success is not
counted as a certificate success.

Evidence: `$E/config-adjacent*` (54 cases), `$E/config-r7a23*` (29 cases),
`$E/config-more*` (five cases), `$E/grammar-current.json` (15 physical-stanza
controls), and `$E/config-r7a24*` (17 new cases), including full sidecar
comparison logs. Each Dune oracle used `dune describe rules --root <tiny-root>
--no-config --cache=disabled -j 1` with a ten-second subprocess limit. No Dune
build ran.

**7. Immutable include facts are repaired in the tested scope.**

Producer and checker now derive expanded contexts from unchanged local rows.
Forward and reverse env/subdir chains, mixed local/include chains, and ASCII
and multibyte-prefix controls agree with each other and pass Dune. Reverse
chains contain one originating env effect, not the former duplicate attributed
to the wrong file. Every tested effect span is within the authenticated source
file's UTF-8 bytes. The UTF-8 local-before-include control retains local offset
203 and include position/span start 224 in the correct order.

Fourteen independent comparison mutations refuse: missing, duplicate, reordered,
moved, or mislocated effects; changed source paths/spans/include chains; missing,
duplicate, moved, or altered include occurrences; and wrong occurrence ID,
resolved path, or position. No candidate or held fixture was changed to obtain
these results. This closes the demonstrated R7a23 immutable-fact and UTF-8
ordering defects, without asserting general Dune include support.

Evidence: `$E/context-mutations.{py,json}` and
`$E/context-extra-controls.{py,json,log}` plus the configuration fixtures above.

**8. Held tests and historical artifacts remain separate.**

All five held files are byte-identical to the base: `r7a6_red_tests.py`,
`r7a9_red_tests.py`, `r7a14_red_tests.py`, `test_harness_budgets.py`, and
`r7a22_red_tests.py`. The first four current files pass 11/20 functions; their
unchanged proposed repairs pass 21/21 when evaluated in memory against scratch
roots. R7a22 passes 3/4 current functions and 4/4 with its existing in-memory
one-env/two-profile proposal. Its current failure is the correct refusal of
the old two-env positive. That is an inherited fixture dependency, not a new
product regression. No proposal is approved by this report.

R7a14's proposed positive still reconstructs through the checker on both sides;
the independent full-sidecar controls above provide separate producer evidence.
R7a20/R7a21 receipt negatives still stop at `reproduction lineage`, because they
submit obsolete schemas. R7a24's inventory test supplies its own expected root;
it does not exercise the complete current-schema lineage counterexample.
The R7a23 replay test still mocks `_run`. Green focused status does not close
these untested boundaries.

Read-only authentication reconfirmed all 171 physical rows and their pinned
source bytes, all eight support blobs/hashes/byte lengths, and all seventeen
candidate provenance inputs on both authentication paths. Annotated tag and
tree object IDs refuse. Production governing contexts agree; the inherited
sidecar still refuses with `dune_files` mismatch.

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The inherited seal, receipt, and reproduction still name
`0a563830bec7424b2c38e3207390fe57ed263147`; seven of eighteen sealed hashes
differ from current inputs. Preserve those artifacts as historical. Remaining
reconstructed obligations include two copied units, four generated-target
contexts, two copy-byte obligations, two installed-client contexts, and shared
C–F. No production generation, seal refresh, reproduction, or qualification ran.

Evidence: `$E/held-tests.{py,json,log}`, `$E/held-test-repairs.diff`,
`$E/final-controls.{py,json,log}`, `$E/read-only-audit.{py,json,log}`.

**9. Exact checks and integrity.**

`timeout --kill-after=5s 1000 python3 -B $E/focused-driver.py` exited 0.
Each serial child retained its recipe timeout and had a 260-second outer limit.
Every following command exited 0 in the scratch repository:

```text
make --no-print-directory -j1 r7a5-focused
make --no-print-directory -j1 r7a7-focused
make --no-print-directory -j1 r7a8-focused
make --no-print-directory -j1 r7a10-focused
make --no-print-directory -j1 r7a11-focused
make --no-print-directory -j1 r7a12-focused
make --no-print-directory -j1 r7a13-focused
make --no-print-directory -j1 r7a15-focused
make --no-print-directory -j1 r7a16-focused
make --no-print-directory -j1 r7a17-focused
make --no-print-directory -j1 r7a18-focused
make --no-print-directory -j1 r7a19-focused
make --no-print-directory -j1 r7a20-focused
make --no-print-directory -j1 r7a21-focused
make --no-print-directory -j1 r7a23-focused
make --no-print-directory -j1 r7a24-focused
python3 -B test_r7a4_instrumentation.py
python3 -B tdd_red_tests.py
```

The five held full targets were not run; their current/proposed functions were
assessed separately as described above. Make transport probes intercepted
Python execution, and `make --no-print-directory -n -j1 check` remained a dry
run. It retains `analyze -> evidence -> reproduce -> test -> mutate -> verify`;
the normal check target still omits the focused/budget/instrumentation checks.
`git diff --check 7aa03f5..HEAD` exited 0.

All completed drivers below used
`timeout --kill-after=5s <seconds> python3 -B $E/<driver>` and exited 0.
Driver completion records observations, including the failures above; it does
not turn invalid acceptances into passing requirements.

| Driver(s) | Bound, seconds |
|---|---:|
| `entry-seam.py`, `authority-replay.py` | 20 each |
| `receipt-boundaries.py` | 160 |
| `receipt-current-controls.py` | 100 |
| `replay-runtime-corrected.py` | 150 |
| `runtime-nested-controls.py` | 160 |
| `replay-pipes-adjacent.py` | 25 |
| `replay-input-controls.py`, `context-extra-controls.py` | 30 each |
| `config-adjacent.py`, `config-comparison.py` | 160 each |
| `config-r7a23.py`, `config-r7a23-comparison.py` | 160 each |
| `config-more.py`, `config-more-comparison.py` | 80 each |
| `config-r7a24.py`, `config-r7a24-comparison.py` | 120 each |
| `grammar-current.py`, `read-only-audit.py` | 120 each |
| `context-mutations.py`, `pipe-controls.py` | 40 each |
| `held-tests.py` | 100 |
| `final-controls.py` | 80 |
| `authority-recipes.py`, `early-exit-repeats.py` | 60 each |
| `nested-success.py` | 90 |

The first grammar group ran under an 800-second serial driver; the held/final/
helper group ran under a 420-second serial driver. The initial grammar-current
invocation failed because its reviewer-side `controls.py` dependency had not
been copied. That failed log is preserved; after copying the unchanged driver
dependency and updating only scratch paths, the bounded rerun completed.

No Dune build, production generation/regeneration/reproduction, full mutation
or attack gate, corpus gate, integration, frontend/Lean build, push, or
deployment ran. Tiny compilation occurred in the expressly permitted serial
focused controls and in the existing R7a9 functions during the bounded
in-memory held-test assessment. The latter also compile tiny declaration
fixtures; no full held target ran. The real receipt probes executed only tiny
fixture generators and the existing analyzer on one source file.

Final SHA-256 comparison covers all 286 observed candidate files: no changed,
added, or missing file. Candidate HEAD and clean status are unchanged. Controller
preflight and report preparation were on
`integration/four-language-completion-20260908` at
`a0bdec6919f7834c3c9f511cc412b094b2351dd4`. The existing migration-ledger edit
and untracked corpus goal/plan bytes are preserved. The ledger SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`.

Evidence: `$E/preflight.json`, `$E/final-integrity.json`, `$E/focused.json`,
`$E/grammar-driver.json`, `$E/serial-controls.json`, `$E/authority-recipes.json`.

**10. Frozen next package: R7a25, tool-only, before any heavy lease.**

Preserve this tip and all historical artifacts. Use a new task worktree with
paired red tests frozen before fixes. Keep the five held files and proposals
unchanged pending explicit approval.

1. Repair the missing `candidate_tree` import with entry-point positive and
   negative controls that cannot launch production generation.
2. Preserve the fresh ownership identity without overriding explicit source
   authority. Freeze the real authority-sensitive replay pair.
3. Replace self-attested generation/inventory root claims with actual execution
   lineage or verifier-owned execution evidence. Retain the genuine tiny
   current-schema positive, separate-root old-output-copy counterexample,
   invented generation roots, prefixed nonexistent inventory roots, and coherent
   equal/aliased-root controls. Compare every structural command/root/tool/path
   claim before the first launch, including the second receipt.
4. Make enclosing phase cancellation clean its complete owned subtree. Cover
   direct and nested success, nonzero, local timeout, SIGINT, SIGTERM, outer
   timeout, inherited pipes, and large streams with ready children and unrelated
   sentinels. Carry one caller deadline through preflight, execution, and cleanup.
   Preserve all original budgets and marker assertions.
5. Close all eight newly demonstrated malformed Dune forms and retain all 33
   earlier negatives with independent tiny Dune oracles and legal neighbors.
   Fully validate the admitted subset or explicitly refuse unsupported forms;
   do not expand this into a general Dune interpreter. Keep the repaired
   immutable context, source-order, multiplicity, and UTF-8 controls.
6. Run every non-held focused control and obtain a fresh immutable Astra review.
   Held approvals and production qualification remain separate. Do not change
   the locked languages, accepted shared checker, artifacts, or migration ledger
   to manufacture green evidence.

The first next useful checks are the non-generation entry-point pair and the
real current-schema prefixed-nonexistent-root refusal with a zero-launch
assertion. R7a24 is not ready for integration or production qualification.
