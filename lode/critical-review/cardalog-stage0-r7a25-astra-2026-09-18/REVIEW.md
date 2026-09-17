REJECT. R7a25 repairs the entry import, explicit source authority, the eight
R7a24 grammar witnesses, and enclosing-phase cancellation. A new contradictory
receipt schema rejects every genuine reproduction. Isolating that defect shows
that historical execution claims remain unauthenticated and that the normal
120-second verifier budget rejects a valid replay. Deadline coverage, direct
post-command cancellation, and the admitted Dune grammar remain incomplete.
Do not integrate or grant a production qualification lease. The five held test
approvals remain separate dependencies.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a25-luna`, branch
`family/cardalog-stage0-r7a25-luna`, HEAD
`677fdd23ddaad01169f47a5966d9ac7d0046bd28`, base
`46f3b7be8a2821e3182ab343708859b22df2dabb`. Base ancestry and clean status were
verified. The exact range contains one commit:

```text
677fdd23ddaad01169f47a5966d9ac7d0046bd28 fix: close CardaLog R7a25 reproduction boundaries
```

Authority: applicable global/project instructions, the locked five-language
migration goal, the complete Phase 8 HTML authority, Stage 0 work orders, and
[R7a24's complete rejection](../cardalog-stage0-r7a24-astra-2026-09-18/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review accepts no shared C–F
milestone, R7b/R7c, Stage 0 closure, language change, or artifact qualification.

Evidence is retained in `/tmp/cardalog-r7a25-astra-review` (`$E`): executable
review drivers, exact tiny Git fixtures, logs, and JSON observations. The
candidate was not edited. Focused targets ran serially in `$E/focused-copy`, a
separate local Git repository initialized from identical candidate files.
Only the controller-authorized tiny OCaml compilation and tiny Dune description
oracles ran. No production generation or reproduction ran.

**1. P1 — the current receipt schema has no valid archive receipt.**

`validate_foundation.py:250-257` requires archive receipts, indices 2 and 4, to
have exactly the eight base fields. It forbids `execution_attestation` on those
roles. Line 267 nevertheless requires that field's value to equal the computed
receipt hash for every role. The producer correctly omits it on archive
receipts and adds it only to generation and inventory receipts.

The genuine current-schema control performs two actual deterministic tiny
Make generations in separate roots, two real pinned Git archives, and two
actual analyzer runs over a one-file Git source. All seventeen candidate inputs
are independently authenticated. The complete, unchanged validation helper
rejects before any verifier replay:

```text
ValueError('reproduction receipt execution attestation is invalid')
```

Adding the supposedly required archive field instead produces:

```text
ValueError('reproduction command receipt is incomplete')
```

Thus this is not an obsolete-schema negative or a missing fixture dependency.
No archive dictionary can satisfy both checks. The new four-function focused
suite never submits a complete current-schema reproduction to the verifier.
Its entry-point test mocks authentication, tree lookup, both generations, and
both archive/inventory pairs.

The smallest correction must make each role's producer and exact verifier
schema agree, with an actual tiny positive and malformed-role negative through
the complete helper. That correction alone does not close the findings below.

Evidence: `$E/receipt-current.{py,json,log}`, `$E/real-current-positive.json`.

**2. P1 — receipt hashes and root prefixes do not prove execution lineage.**

Because finding 1 blocks every complete receipt, the remaining receipt probes
use an explicitly isolated diagnostic seam: temporarily return `None` from
`validate_foundation._receipt_attestation` only for receipts without the field
(the two archive roles). All other checks, candidate/source authentication,
actual command executions, generation replays, archive reconstruction, and
inventory reconstruction remain unchanged. The candidate files remain exact.
These are diagnostic boundary results, not claims of unmodified acceptance.

With this single archive-check bypass and a 1200-second aggregate budget, the
genuine current-schema positive accepts after two actual verifier replays.
That establishes a usable positive for the adjacent checks:

| Submitted history | Diagnostic result | Verifier generation launches |
|---|---|---:|
| Genuine authenticated tiny generations | Accept | 2 |
| Different historical Makefiles copy retained outputs | **Accept** | 2 |
| Historical roots `/nonexistent-one` and `/nonexistent-two` | Refuse prefix | 0 |
| Historical roots `/private/tmp/cardalog-r7a16-reproduce-never-one` and `…-never-two` | **Accept** | 2 |
| Inventory root `/private/tmp/cardalog-r7a16-archive-never-existed`, with coherent argv and ID | **Accept** | 2 |
| Coherent inventory `/.` or parent-component spelling | **Accept** | 2 |
| Equal or aliased generation/inventory roots | Refuse | 0 |
| Supplied verifier Makefile differs from pinned candidate | Refuse provenance | 0 |

The copy-history control really executes separate Makefiles that copy old
fixture outputs. The selected candidate instead generates those bytes. Their
empty logs coincide. The submitted historical tool hashes claim the generator;
those bytes did not execute in the historical copy roots. Independently
replaying the generator cannot establish that history.

The new `execution_attestation` is SHA-256 of the submitted dictionary itself,
with no independently observed execution identity. A submitter can coherently
change the claimed cwd or input root and recompute it. Adding a caller-chosen
basename to `input_root_id` has the same limitation. The verifier still supplies
`expected_root=receipt['input_root']` and reconstructs inventory in another root.
It compares replay argv, exit, timeout, and stream hashes, but never establishes
the claimed historical command/root/input/output relationship. Its own replay
receipt is not retained as the authoritative execution record.

Use verifier-owned execution evidence, or authenticate execution when it occurs.
Bind actual command, source authority, tool inputs, input extraction, owned root,
streams, outputs, and result together. Do not require deleted temporary roots to
remain on disk, and do not present caller-computed hashes or directory prefixes
as execution authentication.

Preflight has improved: both generation commands, authority arguments, tool
hashes, and output maps now refuse before the first replay. The second archive
command and inventory argv vector also refuse before launch. However, changing
only the second inventory receipt's `input_paths` to `['wrong.ml']` still runs
both generations before refusal; preflight compares that list with itself.
A wrong second input-root digest also incurs both launches. Compare all
structural path vectors with authenticated scope before launching either
replay, then perform required content reconstruction under the same deadline.

Evidence: `$E/receipt-current.{py,json,log}` (45 observations) and
`$E/receipt-aliases.{py,json}`. The unmodified counterpart of every receipt
mutation stops at finding 1; it does not demonstrate a repaired trust boundary.

**3. P1 — a normal verifier budget rejects a valid generation receipt.**

The diagnostic genuine positive above also runs with a 120-second caller
budget, matching `make verify` and the validation phase. It rejects after the
first successful tiny replay with:

```text
ValueError('generation receipt is not the verifier-owned execution')
```

Preflight requires the historical generation `timeout_seconds` to equal 900
(`validate_foundation.py:344`). `_trusted_generation_replay` instead passes the
remaining aggregate budget into `_run`, which records that smaller number.
Line 360 compares the two numbers for exact equality. With fewer than 900
seconds remaining, no successful replay can satisfy this comparison.

A command's declared maximum and its remaining caller budget are distinct
facts. Record and enforce both without requiring their numerical equality.
Keep the 120-second positive; increasing the caller budget would hide this
regression. No held budget was changed.

Evidence: `$E/receipt-current.json`, case
`diagnostic-positive-caller-120-second-deadline` (one replay, 1.726 seconds),
paired with the successful diagnostic positive (two replays, 3.454 seconds).

**4. P2 — the deadline still omits work and is not passed by the caller.**

Authentication still uses unbounded Git calls before the first deadline-aware
materialization read. With a Git shim that sleeps 0.03 seconds and then execs
real Git, a 0.05-second replay deadline permits 35 actual Git calls and returns
only after 2.464 seconds. It launches no generation. This is the same real-input
control used for R7a24; fewer late calls do not establish deadline coverage.

Actual children of `test_foundation.run_phase` and `reproduce_foundation._run`
receive no `CARDALOG_DEADLINE_MONOTONIC` when the caller supplies only its normal
budget/deadline. The phase starts its local clock after spawning and does not
export it. The reproduction runner likewise does not transport its deadline.
The Make recipes do not create one common absolute deadline. The verifier
creates a new 120-second deadline only after its earlier validation work;
reproduction creates its deadline after initial authentication.

An already-expired `_run` deadline still launches a real child, which writes
its marker before timeout cleanup. An audit hook records the actual Popen;
the result arrives after 0.224 seconds. `_run` only applies the deadline after
Popen. Process-table scans, post-command observation, and several waits remain
outside the bound. A valid direct inherited-pipe replay with a 0.8-second total
input accepts after 1.550 seconds, including cleanup. A ready-child local replay
timeout returns after 1.042 seconds.

Pass one finite caller-owned deadline before authentication and launch, through
Git reads, materialization, execution, output reads, and cleanup. Reserve time
for bounded cleanup and keep cancellation coverage active until no owned work
remains. Do not stretch an expired deadline with a fresh per-phase allowance.

Evidence: `$E/replay-input-controls.{py,json}`, `$E/deadline-windows.py`,
`$E/deadline-windows/results.json`, `$E/runtime-pipes-adjacent/replay-runtime.json`,
`$E/runtime-timeout-ready/replay-runtime.json`, and Make/phase source.

**5. P1 — direct cancellation after command exit still leaks a ready child.**

The previously failing enclosing phase is repaired in the tested scope. Actual
ready detached TERM-ignoring children are cleaned on success, nonzero exit,
local timeout, SIGINT, SIGTERM, outer `timeout`, inherited pipes, and large
streams, both under `run_phase` and under the reproduction runner. All sixteen
nested cases have no forbidden marker, no surviving observed child, and no
cleanup warning. The unrelated sentinel remains alive and exits 0. Direct
replay cancellation during command execution also remains correct.

The previously identified post-command gap is now demonstrated.
`reproduce_foundation.py:267-269` restores the previous signal handlers before
its descendant observation and final cleanup at lines 270-279. A Python trace
schedules a real signal at existing line 270. It does not change the function,
insert a delay, replace cleanup, or fabricate a child. The command has completed;
its detached TERM-ignoring child has completed a readiness handshake.

| Schedule | Caller exit | Forbidden child marker at 0.8 seconds |
|---|---:|---|
| Direct success | 0 | Absent |
| Direct SIGTERM at line 270 | -15 | **Present** |
| Direct SIGINT at line 270 | -2 | **Present** |
| Same success under phase | 0 | Absent |
| Same SIGTERM under phase | 241 (inner -15) | Absent |
| Same SIGINT under phase | 254 (inner -2) | Absent |

Every probe child self-exits after writing or is cleaned; none remains at final
observation. The unrelated sentinel survives. The repaired outer phase protects
this composition, but the direct helper still violates its cancellation
contract. Keep its handlers installed through final observation and cleanup.

The original direct 0.3-second timeout/pipes probes did not reach a ready child
because authentication consumed their budget. They are inconclusive for child
cleanup. Separate 0.8-second direct timeout/pipes probes reach ready children
and clean them. Original committed helper budgets and marker assertions were
preserved: the early-exit helper passes ten repeats at 0.5 seconds with no
0.7-second marker or warning, and all nine success nesting combinations preserve
the caller. One million bytes on each stream retain the exact expected hashes;
attack-runner stream probes retain their original two-second budget.

Evidence: `$E/runtime-nested-controls.py`, `$E/runtime-nested/results.json`,
`$E/replay-runtime-corrected.py`, `$E/runtime-corrected/replay-runtime.json`,
`$E/deadline-windows.py`, `$E/deadline-windows/results.json`,
`$E/early-exit-repeats.json`, `$E/nested-success.json`, `$E/pipe-controls.json`.

**6. P1 — the 41 frozen grammar negatives close, but other admitted forms remain unchecked.**

All eight R7a24 malformed forms and all 33 prior frozen negatives refuse on
both complete certificate paths and in tiny Dune 3.18.2 oracles. Legal metadata,
one env with two profiles, empty/quoted flags, include chains, and the existing
valid action neighbors retain their results. The nested empty action now
produces a `ValueError` instead of `IndexError`.

The admitted grammar is still an allowlist with incompletely checked payloads.
Each form below passes the actual producer sidecar, independent reconstruction,
and `compare_dune_certificate`, while Dune refuses:

| Governing form | Dune refusal |
|---|---|
| `(documentation)` | Not enough arguments |
| `(documentation (bogus))` | Atom or quoted string expected |
| Two `documentation` fields | Field present too many times |
| Top-level `(tags (bogus))` | Unknown field `tags` |
| `(package)` | Missing `name` |
| `(package (name smoke) (bogus yes))` | Unknown field `bogus` |
| Top-level `(depends (ocaml (bogus "5")))` | Unknown field `depends` |
| `(rule (alias okay) (mode nonsense) (action (echo yes)))` | Unknown mode constructor |
| `(cram (bogus yes))` | Unknown field `bogus` |
| `(menhir (bogus yes))` without extension declaration | Extension not enabled |
| `(coq (bogus yes))` | Unknown constructor `coq` |

Metadata rows follow `(lang dune 3.0)` in `dune-project`; other rows are in
`src/dune`. The Menhir row still yields a false certificate after adding the
accepted `(using menhir 2.1)`: Dune then reports missing `modules`.

Correct documentation, a package with `(allow_empty)`, package-scoped `depends`,
package-scoped `(tags (ordinary library))`, `(cram)`, and standard rule mode pass
all three paths and Dune. Earlier scratch labels beginning `legal-` are only
probe names: top-level tags, an unattached package without `allow_empty`, and
package tags without their list wrapper actually fail Dune. Those observations
are retained and are not counted as legal positives. No candidate test was
changed to make them pass.

Validate every admitted constructor's complete bounded grammar, context,
singleton behavior, argument types, and extension prerequisites, or explicitly
refuse it. Unused metadata and unsupported generator families need not be
admitted. Patching only each reported token leaves the same general defect.
This is not a request for a general Dune interpreter.

Retained subset refusals remain distinct: Dune accepts `(progn)`, plural authors,
nested ordered sets, and repeated empty includes that this bounded certificate
subset refuses. The physical byte-executable neighbor likewise remains outside
the certificate subset. None is counted as a false certificate.

Evidence: `$E/config-adjacent*` (54 cases), `$E/config-r7a23*` (29),
`$E/config-r7a24*` (17), `$E/config-more*` (5), `$E/grammar-current*` (15),
`$E/config-r7a25*` (15 new cases, seven neighbors, and one corrected tags
positive). Each Dune oracle uses `dune describe rules --root <tiny-root>
--no-config --cache=disabled -j 1` with a ten-second subprocess limit.
No Dune build ran.

**7. Repaired entry, authority, and immutable context behavior is preserved.**

The real candidate entry authenticates the exact commit and tree and reaches
the first `_clean_generation` seam. A forbidden-launch sentinel stops there;
no production work occurs. An invalid candidate commit refuses before that
seam. This closes the missing import witness with actual provenance.

An actual child receives the explicitly selected source authority and a fresh
ownership token even when `extra_env` attempts to replace the ownership fields.
The real authority-sensitive tiny replay accepts with the default module global;
setting the global to the source authority also accepts. Inherited ownership
and nested caller preservation hold in the runtime controls.

Forward/reverse env and subdir include chains, mixed local/include chains, and
ASCII/multibyte source-order cases retain equal producer/checker contexts and
Dune acceptance. Fourteen independent comparison mutations refuse, covering
missing, duplicate, reordered, moved, or mislocated effects and includes,
source identity, spans, include chains, occurrence IDs, and resolved paths.
Every observed effect span lies within the pinned UTF-8 source bytes. The
multibyte local-before-include control retains local offset 203 and include
position/span start 224.

Evidence: `$E/entry-seam.{py,json}`, `$E/authority-replay.{py,json}`,
`$E/replay-input-controls.json`, `$E/context-mutations.{py,json}`,
`$E/context-extra-controls.{py,json}`, `$E/final-controls.{py,json}`.

**8. Held tests, physical bytes, and artifacts remain separate.**

All five held files are byte-identical to the base: `r7a6_red_tests.py`,
`r7a9_red_tests.py`, `r7a14_red_tests.py`, `test_harness_budgets.py`, and
`r7a22_red_tests.py`. No held target or held function was run or modified in
this review, and no proposal is approved. Their existing approval dependencies
are unchanged. The real current-schema controls above are independent of them.
R7a20/R7a21 receipt negatives still stop at `reproduction lineage`; R7a23 still
mocks replay `_run`; R7a25's inventory root test supplies its own expected root.
Their green status cannot close the complete-boundary findings.

Read-only authentication reconfirms all 171 physical rows and source bytes,
all eight support blobs/hashes/byte lengths, and all seventeen candidate inputs
on both authentication paths. Annotated tag and tree pins refuse. Production
governing contexts agree; the inherited certificate comparison still refuses
with `dune_files` mismatch.

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The inherited seal, receipt, and reproduction still name
`0a563830bec7424b2c38e3207390fe57ed263147`; seven of eighteen sealed hashes
are stale against current inputs. These artifacts remain historical. Open
reconstructed obligations include two copied units, four generated-target
contexts, two copy-byte obligations, two installed-client contexts, and shared
C–F. No seal refresh, production reproduction, or qualification ran.

Evidence: `$E/held-integrity.json`, `$E/read-only-audit.{py,json}`,
`$E/final-controls.json`.

**9. Exact checks, limits, and integrity.**

All following commands exited 0 in the scratch repository, serially. Each
Make child retained its recipe timeout and had an additional 260-second limit:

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
make --no-print-directory -j1 r7a25-focused
python3 -B test_r7a4_instrumentation.py
python3 -B tdd_red_tests.py
```

Driver commands used `timeout --kill-after=5s <seconds> python3 -B $E/<driver>`.
All drivers below exited 0. Driver success means observations were recorded;
it does not convert invalid acceptances into passing requirements.

| Driver | Bound, seconds |
|---|---:|
| `focused-driver.py` | 1000 |
| `receipt-current.py` | 180 |
| `serial-driver.py` | 1300 |
| `extra-driver.py` | 600 |
| `config-r7a25-neighbors.py`, `config-r7a25-neighbors-comparison.py` | 60 each |
| `config-r7a25-tags.py`, `config-r7a25-tags-comparison.py` | 30 each |

The serial driver records every child command, bound, status, and elapsed time
in `$E/serial-controls.json`; its child bounds range from 20 to 160 seconds.
The extra driver records the same in `$E/extra-controls.json`, with bounds of
20 to 120 seconds. Full output remains in each driver's log. The first inline
review-summary aggregation had a Python bracket typo; it did not execute any
check or change a candidate byte. Corrected aggregation completed and wrote
`$E/summary.json`.

`make --no-print-directory -n -j1 check` exited 0 as a dry run. The order remains
`analyze -> evidence -> reproduce -> test -> mutate -> verify`; focused, budget,
and instrumentation checks are still absent from that normal target. Make
transport probes intercepted Python execution and generated no product output.
`git diff --check 46f3b7b HEAD` exited 0. Toolchain: Python 3.12.10,
OCaml 5.3.0, Dune 3.18.2.

No Dune build, production generation/regeneration/reproduction, full mutation
or attack gate, corpus gate, integration, frontend/Lean build, push, or
deployment ran. Tiny receipt fixtures use actual deterministic fixture Makefiles
and the retained analyzer on one source file. The only compilation is the
explicitly permitted serial focused OCaml controls.

The final SHA-256 comparison covers all 287 candidate files: no changed, added,
or missing file. Candidate HEAD and clean status remain exact. Controller
preflight and report preparation are on
`integration/four-language-completion-20260908` at
`e5fe9345bab910a7aa09c78caa8595ba484c9d39`. The existing migration-ledger edit
and untracked corpus goal/plan retain their original bytes. The ledger SHA-256
remains `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`.

Evidence: `$E/preflight.json`, `$E/final-integrity.json`, `$E/focused.json`,
`$E/serial-controls.json`, `$E/extra-controls.json`, `$E/summary.json`.

**10. Frozen next package: R7a26, tool-only, before any heavy lease.**

Preserve this immutable candidate, all historical artifacts, and all held files
and proposals. Freeze paired red controls before the next implementation.

1. Make generation, archive, and inventory receipt schemas internally
   consistent. First run the real tiny current-schema positive through the
   unchanged complete helper, plus a malformed-role negative. Require success
   under the normal 120-second caller budget. Do not solve this by raising it.
2. Replace self-attested historical execution claims with verifier-owned causal
   evidence. Preserve the real positive, historical output-copy counterexample,
   prefixed invented generation/inventory roots, equal/aliased roots, and
   second-receipt preflight controls. Record actual command/root/tool/input/log/
   output relationships, and validate both receipts before the first launch.
3. Carry one caller deadline through all work, refuse expired inputs before
   Popen, and retain cancellation coverage until final cleanup completes.
   Preserve the exact post-command SIGINT/SIGTERM schedule, ready-child direct
   and nested matrices, original helper budgets, stream hashes, and sentinels.
4. Complete or explicitly narrow every admitted governing grammar constructor.
   Keep all 41 earlier negatives and the newly frozen metadata, package, mode,
   cram, Menhir, and coq failures, with actual Dune oracles and legal neighbors.
   Preserve immutable include identity, multiplicity, source order, and UTF-8.
5. Run all non-held focused controls serially and obtain a fresh immutable Astra
   review. Held approvals and production qualification remain separate. Do not
   change the locked languages, accepted shared checker, artifacts, or ledger
   to manufacture green evidence.

The first useful check is the genuine six-receipt positive and malformed-role
negative, with a zero-launch assertion for invalid input. The existing R7a25
focused gate passing is insufficient to authorize integration or production.
