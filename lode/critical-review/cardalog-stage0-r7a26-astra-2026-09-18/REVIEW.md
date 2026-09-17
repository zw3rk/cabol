REJECT. R7a26 makes the receipt roles consistent and the real six-receipt
positive passes within 120 seconds. It also closes the tested direct
post-command cancellation gap. The normal verifier calling convention now
fails when recording logs. Historical execution claims remain unauthenticated,
second-receipt preflight remains incomplete, and admitted Dune forms still
receive false certificates. Aggregate deadlines and signal-handler restoration
also remain incomplete. Do not integrate or grant a production qualification
lease. The five held test approvals remain separate dependencies.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a26-luna`, branch
`family/cardalog-stage0-r7a26-luna`, HEAD
`af4227961ae6520f30d281e85f3c4f483fe0f395`, base
`677fdd23ddaad01169f47a5966d9ac7d0046bd28`. Base ancestry and clean status were
verified. The exact range contains:

```text
ad3246f Harden CardaLog receipt verification and deadlines
af42279 Close CardaLog Stage 0 Dune grammar boundary
```

Authority: applicable global/project instructions, the locked five-language
migration goal, Phase 8 HTML authority, Stage 0 work orders, and
[R7a25's rejection and frozen R7a26 scope](../cardalog-stage0-r7a25-astra-2026-09-18/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review accepts no shared C–F
milestone, R7b/R7c, Stage 0 closure, language change, or artifact qualification.

Evidence is retained in `/tmp/cardalog-r7a26-astra-review` (`$E`): executable
drivers, tiny Git fixtures, logs, and JSON observations. Candidate files were
not edited. Focused targets ran serially in `$E/focused-copy`, a separate local
Git repository made from identical candidate files. Dune oracles only describe
tiny fixtures. No production generation or reproduction ran.

**1. P1 — the normal relative-root verifier call fails after generation one.**

The genuine complete helper succeeds with an absolute fixture root. Changing
only its root argument to `Path('.')`, while working in that same root, fails:

```text
ValueError: 'out/verifier-reproduction-logs/verifier-generation-1.stdout'
is not in the subpath of '/private/tmp/cardalog-r7a26-astra-review/receipt-fixture'

ValueError('trusted generation replay failed to execute')
```

`validate_foundation.main` uses exactly this relative-root convention at line
508 and passes it into the helper at line 554. The new replay log directory at
lines 199–200 remains relative. `reproduce_foundation._run` writes its logs,
then calls `stdout_path.relative_to(ROOT)` at line 311, where `ROOT` is absolute.
The first real Make generation has already completed when this fails. No
authentication, command, output, or schema check was bypassed in this control.

The independently supplied-root replay controls also regress at this logging
step. Actual children still receive the selected authority, but a matching
`AUTHORITY` global does not repair the log-root failure. Use a consistent,
explicit log base and canonical paths. Preserve the normal relative-root call
and a separately located absolute-root positive through the complete helper.

Evidence: `$E/receipt-causal-adjacent.{py,json}`, including the full cause chain;
`$E/authority-replay.{py,json}`; `$E/runtime-corrected/replay-runtime.json`.
This is a tiny entry-convention reproduction, not a production replay.

**2. P1 — new causal records do not authenticate the accepted history.**

The initial control uses two actual deterministic tiny Make generations in
separate roots, two real pinned Git archives, and two actual analyzer runs over
one pinned OCaml source. All seventeen candidate inputs are authenticated.
The unchanged complete helper accepts in 7.317 seconds with the normal
120-second caller deadline and returns six verifier records. A malformed second
archive role and an unsupported archive field refuse before any generation
replay. This closes the R7a25 contradictory schema and timeout-equality defects.

The adjacent complete-helper results are:

| Submitted evidence | Result | Generation replays |
|---|---|---:|
| Genuine current-schema positive | Accept | 2 |
| Actual historical Makefiles copy retained outputs | **Accept** | 2 |
| Unprefixed invented generation roots | Refuse | 0 |
| Prefixed nonexistent generation roots | **Accept** | 2 |
| Prefixed nonexistent inventory root | **Accept** | 2 |
| Coherent inventory `/.` or parent-component spelling | **Accept** | 2 |
| Equal, parent-path, dot-path, or symlink-aliased roots | Refuse | 0 |
| Wrong second inventory `input_paths` | Refuse | 0 |
| Wrong second inventory root digest | Refuse, **after work** | 2 |
| Coherently fabricated archive stderr | **Accept** | 2 |
| Coherently fabricated inventory stderr | **Accept** | 2 |

The copy-history Makefiles really execute copies. Their submitted tool hashes
claim the independently pinned generator, whose bytes did not execute in those
historical roots. Prefixed invented roots require no creation. None of these
controls uses the R7a25 diagnostic attestation bypass: that bypass is gone.

`validate_inventory_receipt` still receives the submitted root and root digest
as their own expected values during preflight (lines 351–354). A fresh replay
cannot authenticate those historical paths. The real reconstructed digest is
compared only at lines 486–490, after both generation replays and inventory
work. The second command, authority, tool-hash, output-map, archive-command,
argv-path-vector, and archive-digest mutations do refuse before generation.

The new verifier-owned archive/inventory commands are actual executions, but
their returned records do not validate the historical stderr claims. Their
`_causal_evidence` calls supply no tool identity. Replacing the fixture's
`build/analyzer` with an executable that copies the retained inventory also
passes this complete helper; its invocation marker proves that the replacement
executes. This is a helper-boundary finding, not a claim that the full production
verifier's later binary/hash checks were exercised or bypassed.

The helper returns fresh records at line 506; `main` discards that return value.
Do not describe accepted caller history as authenticated by a fresh execution
in another root. Make verifier-owned command, tool, input, root, stream, and
output relationships the authoritative evidence consumed by the caller. Freeze
their meaning and every preflight obligation before implementation. Historical
roots need not remain on disk; directory prefixes are not execution authority.

Evidence: `$E/receipt-current.{py,json,log}` (24 observations),
`$E/real-current-positive.json`, `$E/receipt-aliases.{py,json}`,
`$E/receipt-causal-adjacent.{py,json}`, and `$E/copy-analyzer-launched`.

**3. P1 — a frozen grammar failure remains, with further false certificates.**

All 41 earlier frozen negatives from the preceding packages retain refusal.
R7a26 refuses the newly reported empty/list documentation, unknown package
fields, top-level tags/depends, unknown rule mode, nonempty cram, Menhir, and
coq forms. Menhir remains refused even with its extension enabled. However,
the R7a25 repeated-documentation witness still passes the real producer sidecar,
independent reconstruction, and `compare_dune_certificate`; Dune refuses it.

The same three certificate paths accept these additional malformed forms:

| Form | Dune 3.18.2 refusal with `(lang dune 3.0)` |
|---|---|
| Two `documentation` fields | Field present too many times |
| Package `(synopsis)` | Not enough arguments |
| Package `(description)` | Not enough arguments |
| Package `(tags)` | Not enough arguments |
| Two packages with the same name, both `(allow_empty)` | Package already defined |
| Rule `(mode per-directory)` | Unknown constructor |
| Rule `(mode promote-until-clean)` | Deleted in language version 3.0 |
| `(ocamllex (bogus))` | Missing `modules` |

`documentation` is absent from the singleton sets in `support_manifest.py:344`
and `dune_checker.py:1058`. The package checks at producer lines 239–250 and
checker lines 1116–1126 treat empty values as absent fields. The new rule-mode
allowlists explicitly admit both invalid modes without their language context.
The retained unattached-package probe also still gets a certificate although
Dune refuses it; its old `legal-package` label is not a legal oracle.

Correct documentation, a package with `allow_empty`, package-scoped depends,
properly list-wrapped tags, standard/promote rules, and empty cram retain their
legal results. Legal empty ocamllex, empty `data_only_dirs`, and repeated cram
are recorded as positives. A package name containing a space is accepted by
this Dune description oracle but refused by the bounded certificate subset;
it is not counted as an invalid acceptance. Other previously retained subset
refusals remain separate from false certificates.

There are 155 tiny Dune description cases across the retained and new drivers.
Every oracle uses `dune describe rules --root <tiny-root> --no-config
--cache=disabled -j 1` with a ten-second subprocess limit. No Dune build ran.
Finish each admitted constructor's bounded grammar, multiplicity, field
presence, context and version checks, or explicitly refuse that constructor.
Patching only the named malformed values does not close this boundary.

Evidence: `$E/config-adjacent*`, `$E/config-r7a23*`, `$E/config-r7a24*`,
`$E/config-more*`, `$E/grammar-current*`, `$E/config-r7a25*`, and
`$E/config-r7a26-extra*`. Each comparison driver executes both certificate
construction paths, not only `_configuration_audit`.

**4. P2 — one finite deadline still does not cover the operation.**

An already-expired explicit `_run` deadline now refuses before Popen: an audit
hook sees zero launches and the child marker is absent. Authentication is now
bounded in the tested replay path. The retained 0.05-second delayed-Git control
returns after 0.054 seconds, with no generation; its shim body is stopped before
writing its counter. The first driver assumed that counter must exist and
exited 1 while collecting results. The corrected driver preserves the exact
budget and records zero shim-body calls. The old multi-second overrun is gone.

Other deadline controls remain failing:

| Control | Observed result |
|---|---|
| Explicit 1.2-second deadline, ordinary process scanner | Accept in 0.760 seconds |
| Same deadline, real `ps` delayed 0.1 seconds per invocation | **Accept in 2.580 seconds**, 15 scans |
| Inherited already-expired deadline, no explicit `_run` argument | **Child launches and accepts** |
| Infinite deadline | **Child launches and accepts** |
| NaN deadline | **Child launches**, then timeout failure |
| Direct valid one-second caller budget | Refuse immediately before launch |
| Direct two-second caller budget | Accept; child receives the exact absolute deadline |

The delayed scanner still execs real `ps`; it does not replace process discovery
or cleanup. The scanner subprocesses lack deadlines. `run_phase` similarly
does post-command scans and sleeps outside its bound. Its ready-child local
timeout returns after 1.116 seconds for a 0.8-second budget. Its 0.05-second
reserve is only checked before launch, rather than reserved during waiting.
Several final reads, extraction, drains, and waits are also unbounded.

The reproduction helper reserves a fixed whole second and refuses every
explicit remaining budget at or below that value. This prevents the retained
0.8-second direct probes from reaching a child, so those results cannot prove
cleanup. Separate 1.8-second ready-child controls clean both timeout and
inherited-pipe children; the pipe positive accepts in 1.599 seconds. These are
additional diagnostics, not changes to a held or original test budget.

The actual phase exports a deadline now. The Make transport controls still
observe no `CARDALOG_DEADLINE_MONOTONIC` at normal recipe entry. Each normal
phase can start a new allowance; the verifier creates its default only after
earlier input processing. Require one finite caller deadline before all work,
transport it through every child, and bound cleanup within it. Preserve the
normal 120-second complete positive and useful small-budget positives.

Evidence: `$E/replay-input-controls-corrected.{py,json}`,
`$E/deadline-windows/results.json`, `$E/deadline-adjacent/results.json`,
`$E/authority-recipes.{py,json}`, and the retained/local runtime JSON files.

**5. P2 — timeout and spawn failure leave signal handlers installed.**

Moving restoration after the post-command work repairs the original signal
window, but `_run` now has two consecutive try blocks. The restoring `finally`
at lines 317–319 covers only the second. A real command timeout raises at line
273; a nonexistent executable raises at line 248. Both leave the helper's
SIGINT and SIGTERM handlers installed in the caller. Actual success and nonzero
command exit restore both handlers. These controls use real subprocesses and
compare handler identities before and after; no cleanup function is mocked.

One outer restoration scope must cover launch, execution, interruption,
observation and cleanup, including every exception path. Keep the repaired
post-command behavior while restoring the caller on failure.

Evidence: `$E/deadline-adjacent.py` and
`$E/deadline-adjacent/results.json`, cases `handler-restoration-*`.

**6. Preserved behavior and limits of the runtime evidence.**

The real entry authenticates candidate commit/tree and reaches the first
`_clean_generation` seam. A forbidden-launch sentinel stops there. An invalid
commit refuses before that seam. Actual children retain explicit source
authority and fresh ownership fields even when extra environment values try to
replace those fields.

The exact post-command schedule from R7a25 now passes. A Python trace sends
SIGINT or SIGTERM at the existing descendant-observation line, now line 280.
The command has exited and its detached TERM-ignoring child has acknowledged
readiness. Direct success and both direct signals leave no forbidden marker
or live child. The enclosing-phase counterparts also clean the child. The
unrelated sentinel survives. No function, cleanup implementation, or delay was
substituted in these six controls.

The original relocation-sensitive runtime probes are preserved with their
log-path failures. Additional fixture-local probes use identical candidate
modules in the tiny fixture and canonical absolute roots to isolate logging
from cleanup. Their successful commands return successfully, while actual
nonzero exit, timeout, SIGINT/SIGTERM and outer timeout retain failure status.
All sixteen nested ready-child cases have no forbidden marker, no surviving
observed child, and no cleanup warning. The larger direct timeout/pipe controls
also reach ready children and clean them. Subsecond direct probes that never
reach a child are explicitly inconclusive for descendant cleanup.

All nine success nesting combinations preserve the caller. The original
0.5-second early-exit helper passes ten repeats without its 0.7-second marker
or a warning; its total calls take about 1.24 seconds, so this is not proof of
an aggregate 0.5-second deadline. One million bytes on each stream retain the
exact expected hashes in direct and nested local replay. Attack-runner stream
controls retain their original two-second budgets and exact lengths. All
unrelated sentinels survive and exit 0.

Evidence: `$E/entry-seam.{py,json}`, `$E/runtime-*`,
`$E/deadline-windows.py`, `$E/early-exit-repeats.json`,
`$E/nested-success.json`, and `$E/pipe-controls.json`.

**7. Immutable context, physical bytes and held dependencies.**

Forward/reverse env and subdir include chains, mixed local/include chains,
ASCII/multibyte source order, and legal empty/quoted flag cases retain equal
producer/checker contexts and their Dune results. All fourteen independent
context mutations refuse, including source identity, multiplicity, movement,
order, spans, include chains, occurrence IDs, and resolved paths. UTF-8 spans
remain within pinned source bytes; the multibyte local-before-include case
retains local offset 203 and include position/span start 224.

Read-only authentication reconfirms all 171 physical rows and source bytes,
eight support blobs/hashes/byte lengths, and seventeen candidate inputs on
both authentication paths. Annotated tag and tree pins refuse. Production
governing contexts agree; the inherited certificate comparison still refuses
with `dune_files` mismatch.

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The inherited seal, receipt and reproduction still name
`0a563830bec7424b2c38e3207390fe57ed263147`. Seven of eighteen sealed hashes are
stale against current inputs. Open reconstructed obligations still include two
copied units, four generated-target contexts, two copy-byte obligations, two
installed-client contexts, and shared C–F. No artifact refresh or qualification
ran. Historical artifacts retain that status.

The five held files are byte-identical to the base: `r7a6_red_tests.py`,
`r7a9_red_tests.py`, `r7a14_red_tests.py`, `test_harness_budgets.py`, and
`r7a22_red_tests.py`. No held target/function ran, and no proposal is approved.
R7a20/R7a21 receipt negatives still stop at `reproduction lineage`; their green
status does not validate the current complete boundary. R7a26's named
six-receipt test only runs six generic print commands and checks roles/logs.
It never submits a complete reproduction to the verifier. Its timed signal
test also does not establish the exact post-communicate boundary.

Evidence: `$E/context-mutations.json`, `$E/context-extra-controls.json`,
`$E/held-integrity.json`, `$E/read-only-audit.json`, `$E/final-controls.json`.

**8. Exact checks and preservation.**

All commands below exited 0, serially in the scratch copy. Each Make command
retained its recipe timeout and had an additional 260-second limit:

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
make --no-print-directory -j1 r7a26-focused
python3 -B test_r7a4_instrumentation.py
python3 -B tdd_red_tests.py
```

Driver commands use `timeout --kill-after=5s <seconds> python3 -B $E/<driver>`:

| Driver | Bound, seconds | Exit |
|---|---:|---:|
| `receipt-current.py` | 180 | 0 |
| `focused-driver.py` | 1000 | 0 |
| `serial-driver.py` | 1300 | 0 |
| `extra-driver.py` | 800 | 0 |
| `replay-pipes-ready-local.py` | 30 | 0 |

`serial-controls.json` records all 32 child commands, bounds, statuses and
elapsed times. The original Git-counter collection error is its single exit-1
child; the corrected control exits 0. `extra-controls.json` records eight
additional child commands, all exit 0. Driver success means observations were
recorded; invalid acceptances above remain failures of the requirements.

`make --no-print-directory -n -j1 check` exits 0 as a dry run. Its executable
order remains `analyze -> evidence -> reproduce -> test -> mutate -> verify`;
focused/budget/instrumentation checks remain outside that normal target. Make
transport probes intercept Python and generate no production artifacts.
`git diff --check 677fdd23ddaad01169f47a5966d9ac7d0046bd28 HEAD` exits 0.
Toolchain: Python 3.12.10, OCaml 5.3.0, Dune 3.18.2.

No Dune build, production generation/regeneration/reproduction, full mutation
or attack gate, corpus gate, integration, frontend/Lean build, push, or
deployment ran. Only the permitted tiny focused OCaml compilation ran. Full
qualification remains blocked; running it cannot replace these focused fixes.

Final SHA-256 comparison covers all 288 candidate files: no changed, added or
missing file. HEAD and clean status remain exact. The controller remains on
`integration/four-language-completion-20260908`; preflight HEAD was `d0594c5`,
and report preparation follows the separate controller review commit `b9da64c`.
The existing migration-ledger edit and untracked corpus goal/plan retain their
original bytes. Ledger SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`.

Evidence: `$E/preflight.json`, `$E/final-integrity.json`, `$E/focused.json`,
`$E/serial-controls.json`, `$E/extra-controls.json`, `$E/summary.json`.

**9. Frozen next package: R7a27, tool-only, before any heavy lease.**

Preserve this immutable candidate, historical artifacts, and all held files
and proposals. Freeze paired red controls before implementation.

1. Preserve the real six-receipt absolute-root positive under 120 seconds.
   Add the same complete positive with `Path('.')` from its normal cwd, matching
   `main`, and a separate-root invocation. Repair log-path ownership without
   weakening source/tool/log authentication. Keep malformed-role zero-replay
   controls through the complete helper, not only the role-checking function.
2. Make verifier-owned causal command/root/tool/input/log/output evidence
   authoritative and consumed. Preserve actual copy-history, invented/prefixed
   roots, equal/aliased roots, fabricated stderr, replacement-analyzer copy, and
   all second-receipt controls. Compare both receipts with authenticated inputs
   before either generation launches. Do not use self-comparison or prefixes
   as execution proof, or require deleted historical roots to exist.
3. Carry one finite deadline from caller entry through authentication, reads,
   materialization, execution, process scans, drains and cleanup. Refuse expired,
   NaN and infinite inputs before Popen. Honor inherited deadlines. Preserve
   small-budget positives, the normal 120-second positive, exact original
   helper budgets, ready-child matrices, stream hashes and unrelated sentinels.
4. Restore caller handlers on every exit, including real timeout, spawn error
   and cancellation. Preserve exact direct/nested post-command SIGINT/SIGTERM
   scheduling and final child cleanup. One restoration scope must cover all
   phases; do not reopen the repaired post-command window.
5. Close or explicitly narrow the complete admitted governing grammar. Keep
   all 41 earlier negatives, all R7a25 metadata/package/mode/cram/Menhir/coq
   cases, repeated documentation, the new empty/duplicate package, mode-version
   and ocamllex witnesses, and actual Dune legal neighbors. Preserve include
   identity, multiplicity, context, source order and UTF-8 offsets.
6. Run all non-held focused controls serially and obtain a fresh independent
   immutable Astra review. Held approvals, shared C–F and production
   qualification stay separate. Do not alter locked language fixtures, the
   accepted shared checker, artifacts or ledger to make the package pass.

The first useful gate is the complete relative-root/absolute-root positive pair
plus malformed-role zero-replay refusal. A passing `r7a26-focused` target alone
does not authorize integration or production.
