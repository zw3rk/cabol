REJECT. R7a27 repairs the normal relative-root replay and restores caller signal
handlers on the tested failure paths. It still accepts false execution history,
fails complete preflight, and certifies four frozen invalid Dune cases. It also
introduces command-timeout and cancellation regressions and rejects genuine
Python temporary roots. Do not integrate or grant a production qualification
lease. Held test approvals remain separate dependencies.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a27-retry-luna`, branch
`family/cardalog-stage0-r7a27-retry-luna`, HEAD
`9ee3030ee82c356bd2b231d9c634d38fc9256bc5`, base
`af4227961ae6520f30d281e85f3c4f483fe0f395`. The reviewed range is:

```text
3bb25d2454e5ce05e92fd1b08e058f4fff50b18c test(cardalog): add Stage 0 R7a27 boundary controls
6afdba468a3800d8c189311216282c873dd269fd fix(cardalog): enforce bounded Stage 0 evidence replay
1abd6a41af8c76644b84ac41fb0cc7fee476bdcf fix(cardalog): reject nonfinite aggregate deadlines
9ee3030ee82c356bd2b231d9c634d38fc9256bc5 fix(cardalog): narrow authenticated reproduction roots
```

Authority: global/project instructions, the locked five-language migration
goal, Phase 8 HTML authority, and the complete
[R7a26 rejection and frozen R7a27 section 9](../cardalog-stage0-r7a26-astra-2026-09-18/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This is a tool-only review; it
accepts no language change, shared C–F milestone, R7b/R7c, Stage 0 closure,
artifact refresh, or production qualification.

Evidence is retained at `/tmp/cardalog-r7a27-astra-review` (`$E`). Attacks and
focused gates ran in reviewer-owned copies or tiny separately pinned Git
fixtures. Candidate files and existing tests were not edited. The final
read-only artifact audit used the immutable candidate itself. All 289
candidate file hashes match preflight, with no added or missing files.

**1. P1 — timeout and cancellation stop terminating the owned command.**

Both `_terminate_owned` implementations now return immediately when no
*descendant of the command* is found (`reproduce_foundation.py:165`,
`test_foundation.py:164`). The command itself is still owned and may still be
running. The early return skips its process group and PID.

A real Python command writes its PID/readiness, sleeps 0.65 seconds, then writes
a forbidden marker. With `_run(..., timeout=0.1)` it now writes that marker and
returns **success in 1.233 seconds**. The timeout handler lets the command run
during its extra drain allowance. Once it exits zero, lines 324–328 classify
that zero exit as an inherited-pipe timeout, without proving that the command
had already exited at the original timeout. The identical source-level control
against the red-only commit, whose implementation is the R7a26 base, returns a
timeout failure and leaves no marker.

| Ready standalone command | R7a26 implementation | R7a27 implementation |
|---|---|---|
| Ordinary success | Success, no live command | Preserved |
| Actual exit 7 | Failure | Preserved |
| 0.65-second command, 0.1-second limit | Timeout; no delayed marker | **Success; delayed marker** |
| SIGINT during execution | Command killed; no marker | **Command alive at return; marker later** |
| SIGTERM during execution | Command killed; no marker | **Command alive at return; marker later** |
| Exception just after real Popen | Command survives | **Still survives** |

The direct cancellation controls install ordinary caller handlers that raise
`KeyboardInterrupt`, send actual signals only after readiness, and compare the
restored handler identities. They do not replace cleanup or process discovery.
The exception control raises at the first existing source line after Popen via
a Python trace. That exception gap is inherited, not newly introduced; the
new outer `finally` restores handlers but still does not guarantee cleanup.

The phase runner preserves its real return codes 0, 7 and 124. Its SIGINT and
SIGTERM controls now wait for the command's natural completion, allowing the
same forbidden marker before returning. The base kills it without the marker.
The phase runner's post-spawn exception also still leaves the command running.
The corrected observer records liveness inside the worker at function return;
waiting on the outer worker's inherited stdout alone can hide that leak.

All new direct handler-restoration controls pass, including real timeout,
spawn failure and these exceptions. That repair does not establish process
termination. Test children have short finite lifetimes; no unrelated process
was signalled.

Evidence: `$E/root-process-controls/results.json`,
`$E/base-root-process-controls/results.json`,
`$E/base-phase-root-process-controls/results.json`,
`$E/corrected-phase-root-process-controls/results.json`, and
`$E/observed-phase-root-process-controls/results.json`. The first phase
collector labelled every non-exception return `accepted`; its stderr and the
corrected collectors preserve the actual nonzero codes. No product test was
changed for that reporting correction.

**2. P1 — root-name matching rejects genuine executions and accepts invented ones.**

The first independently constructed current-schema six-receipt positive used
actual Make generations, actual pinned Git archives and actual analyzer runs.
It refused before replay because a real `tempfile.mkdtemp` returned:

```text
/private/tmp/cardalog-r7a27-astra-review/cardalog-r7a16-reproduce-wy_3c_rv
```

Python temporary suffixes can contain `_`. The new `[a-z0-9]{8}` checks at
`validate_foundation.py:65` and `:191` reject these genuine roots. The same
restriction is applied to archive extraction roots.

The retained failed positive was not relabelled as a negative. A second
fixture selects actual naturally produced alphanumeric temporary roots,
recording skipped underscore samples separately. It then executes each command
normally. Its complete helper accepts in 4.655 seconds with the normal
120-second caller deadline and returns six records. The absolute-root and
`Path('.')`-from-normal-cwd complete positives both accept, in 4.755 and 4.759
seconds. The verifier root and authenticated candidate repository are separate.
Thus the R7a26 relative-log-path defect is repaired on this complete boundary.
Independent explicit-authority replay positives also now return successfully.

Changing only submitted generation roots to nonexistent paths ending in
`cardalog-r7a16-reproduce-00000000` and `...-11111111` still **accepts**.
Changing an inventory root and argv consistently to nonexistent
`cardalog-r7a16-archive-00000000`, with the publicly computable new root ID,
also **accepts**. Each launches both genuine verifier generations. Longer
invented suffixes refuse; restricting their spelling provides no execution
provenance.

Equal generation/extraction roots and generation dot aliases refuse before
replay. Additional symlink aliases with valid eight-character suffixes also
refuse before replay. Coherent inventory `/.` and parent-component spellings
still accept. The name-based policy is neither proof of execution nor an exact
canonical-path contract. Deleted historical roots must not be required to
remain on disk as a substitute for causal evidence.

Evidence: `$E/receipt-current.json`, `$E/real-current-positive.json`,
`$E/receipt-valid/receipt-current.json`,
`$E/receipt-valid/receipt-causal-adjacent.json`, and
`$E/receipt-valid/receipt-alias-final.json`.

**3. P1 — accepted history and the second extraction digest remain unauthenticated.**

On the genuine alphanumeric-root complete fixture:

| Submitted evidence | Result | Generation replays |
|---|---|---:|
| Actual historical Makefiles copy retained outputs while claiming pinned generator hashes | **Accept** | 2 |
| Eight-character invented generation roots | **Accept** | 2 |
| Eight-character invented inventory root | **Accept** | 2 |
| Replaced verifier analyzer copies the retained inventory | **Accept** | 2 |
| Wrong second inventory root digest | Refuse **after work** | 2 |
| Wrong second generation command/authority/tool hash/output map | Refuse | 0 |
| Wrong second archive command | Refuse | 0 |
| Wrong second inventory argv vector/input paths/archive digest | Refuse | 0 |
| Malformed second archive role or unsupported archive field | Refuse | 0 |
| Coherent invented archive/inventory stderr | Refuse | 0 |

All candidate input checks run normally. The historical copy Makefiles really
execute copies; their claimed pinned Makefile bytes did not execute in those
roots. The substituted analyzer really executes, and its marker confirms it
copies retained output. These are complete-helper findings on tiny fixtures,
not claims that a full production verifier's later binary checks were bypassed.

`_causal_evidence` labels submitted commands and roots `verifier-owned` at
line 391 after checking only their caller-supplied log/hash relationship. The
fresh execution records still do not authenticate the claimed historical
executions. The archive/inventory records still omit tool identity. The added
analyzer check at lines 471–481 is optional: a missing or malformed opening
sets the expected hash to `None`. `main` still discards the complete helper's
returned evidence at line 644. Requiring empty archive/inventory stderr closes
the tested fabricated-stderr controls but does not close these causal gaps.

The extraction digest is still supplied as its own expected value during
preflight at line 420. The real authenticated extraction digest is compared
only after both generation replays and archive/inventory work. The invalid
second digest takes 5.343 seconds and launches both generations. This is the
same explicitly frozen preflight failure, not a new requirement.

Evidence: `$E/receipt-valid/receipt-current.json`,
`$E/receipt-valid/receipt-causal-adjacent.json`, and
`$E/receipt-valid/copy-analyzer-launched`.

**4. P1 — scanner deadlines can turn failure to observe into successful cleanup.**

An ordinary scanner cleans a ready detached child within a 1.8-second caller
budget and returns success in 0.348 seconds. An external `ps` shim that waits
two seconds and then execs the real `ps`, with the same helper and child,
produces **success in 1.809 seconds with the child still alive**. The child then
writes its forbidden marker. No scanner result or cleanup function was mocked.

`_ps` treats a timed-out scan as an empty process listing. Once the deadline is
spent, repeated scans can discover nothing, and `_terminate_owned` returns
success for that absence of evidence. A bounded scan must not silently certify
that all owned processes are gone. Retain ownership observations and terminate
the command itself on every failure path within the same deadline.

Other deadline findings remain:

- Direct `_run` rejects expired, NaN and infinite explicit deadlines before
  Popen and honors an expired inherited deadline. This is repaired.
- Actual `reproduce_foundation.main` with NaN or infinity still launches 36 Git
  subprocesses and reaches the first generation seam. A forbidden-generation
  sentinel stops it there; no production generation runs. An expired finite
  deadline refuses with zero launches. Validation must precede authentication
  and other work, including the entry's artifact-authentication path.
- A valid explicit one-second `_run` budget still refuses before launch because
  of the fixed whole-second cleanup reserve. A two-second positive passes and
  transports the exact caller deadline. Original subsecond replay probes that
  never reach a child cannot establish cleanup.
- Normal Make recipe-entry probes still see no inherited absolute deadline.
  `test_foundation.main` can still start each phase with a new allowance. The
  verifier initializes its default after input processing, and archive
  extraction, file hashing/comparison, log writes and final acceptance retain
  work outside deadline enforcement.
- Delaying real `ps` by 0.1 seconds now reduces the retained 1.2-second case
  from the old multi-second overrun to 1.208 seconds. It returns success after
  its scans consume the deadline; that timing improvement is not proof of
  descendant cleanup, as the ready-child control above demonstrates.

Evidence: `$E/scanner-descendant-deadline/results.json`,
`$E/deadline-adjacent/results.json`, `$E/deadline-windows/results.json`,
`$E/entry-invalid-deadlines.json`, and `$E/authority-recipes.json`.

**5. P1 — four frozen invalid Dune configurations still receive certificates.**

The real producer sidecar, independent reconstruction and certificate
comparison all accept these forms; Dune 3.18.2 with `(lang dune 3.0)` refuses:

| Form | Dune result |
|---|---|
| Package `(synopsis)` | Not enough arguments |
| Package `(description)` | Not enough arguments |
| Package `(tags)` | Not enough arguments |
| Unattached `(package (name ...))` without `allow_empty` | Package has no attached stanzas |

The empty-field checks are unchanged: `if values`/`if tags` treats a present
empty field as absent (`support_manifest.py:257,263`,
`dune_checker.py:1155,1158`). The new `package_attached` check means merely
that *any* other support input has nonzero bytes (`support_manifest.py:536`,
`dune_checker.py:1340`). Unrelated env/include configuration or a support JSON
file is not a stanza attached to that package. The `_configuration_audit` unit
fixture has no such flag, so its new unattached-package refusal does not test
the actual producer or verifier path.

Repeated documentation, duplicate package names, per-directory mode,
promote-until-clean under Dune 3.0, and `(ocamllex (bogus))` now refuse. Retained
metadata, action, quoting, unsupported-constructor and include controls preserve
their earlier refusals. Menhir/coq and nonempty cram remain explicitly outside
the admitted subset. Legal documentation, `allow_empty` packages, list-wrapped
package tags, package depends, standard/promote rules, empty cram, empty
ocamllex and data-only-dir governing forms retain their tested results.

The retained source matrix has 56 cases, with 43 producer/checker refusals and
13 certificate agreements; no invalid Dune acceptance occurs in that matrix.
Legal Dune forms outside the bounded subset are not counted as malformed.
The governing matrices add 140 cases, including the four failures above. Every
Dune oracle uses only `dune describe rules --root <tiny-root> --no-config
--cache=disabled -j 1` with a ten-second subprocess limit. No Dune build ran.

Evidence: `$E/controls-summary.json`, `$E/config-*-comparison.json`,
`$E/config-r7a26-extra.json`, and `$E/grammar-current.json`.

**6. R7a27 does not provide genuine red-before-fix evidence for every assertion.**

The first commit contains the new tests; the next three change implementation.
The reviewer ran each of the five new test functions separately at that
red-only commit and at HEAD, each under a 20-second subprocess limit:

| Function group | Red-only commit | HEAD |
|---|---:|---:|
| Relative/separate log roots | **Pass** | Pass |
| Invalid/inherited deadlines | Fail on first NaN case | Pass |
| Handler restoration | Fail on first spawn-error case | Pass |
| Receipt role/root identity | Missing new `_inventory_root_id` attribute | Pass |
| Dune neighbors | Fail on first repeated-documentation negative | Pass |

The root test changes `reproduce_foundation.ROOT` to `Path('.')`; it does not
reproduce `main`'s real module-root/relative-caller combination. The role test
only calls `_validate_receipt_roles`, so its patched replay counter cannot
exercise the complete helper. Its role refusal already passes at the base;
the later missing-attribute error is not a causal-evidence refusal. The deadline
child command also omits `import pathlib`, so absence of its marker alone is
not evidence of zero Popen. Fail-fast groups do not demonstrate all subsequent
assertions were red. There are no new test changes accompanying the last two
fix commits. The complete positives, copy history, invented-root controls,
second-digest preflight, scanner failure, and process-leader lifetime bugs are
not covered by the committed R7a27 test file.

Evidence: `$E/red-history.json`, immutable commit diffs, and the independent
full-boundary controls above. Earlier R7a20/R7a21 receipt tests still stop at
old-schema lineage checks; their green status does not qualify this boundary.

**7. Preserved behavior and held dependencies.**

The exact direct/nested post-command SIGINT/SIGTERM trace at
`reproduce_foundation.py:333` remains repaired: all six success/signal cases
reach a ready detached child, leave no marker/live child, preserve failure
status where required, and preserve the unrelated sentinel. Sixteen nested
ready-child controls also retain cleanup. The additional 1.8-second timeout
and inherited-pipe controls reach children and clean them; the pipe positive
returns successfully. Ten original 0.5-second early-exit controls leave no
0.7-second marker, but total calls remain about 1.24–1.28 seconds, so they are
not aggregate-deadline positives. All nine successful nesting combinations
preserve their caller. Direct/nested million-byte streams retain exact hashes;
the attack-runner pipe controls retain their original two-second budgets.

Forward/reverse env and subdir include chains, local/include source order,
quoted/empty flags, include occurrence identity and UTF-8 byte spans preserve
producer/checker agreement. All fourteen context mutations refuse, including
movement, multiplicity, order, source, span, chain and resolved-path changes.
The multibyte local-before-include case retains offset 203 and include start 224.

Read-only authentication reconfirms 171 physical source rows, 124 OCaml hosts,
eight support blobs with matching Git identity/hash/byte length, and the
seventeen candidate inputs. Retained counts are 36,198 applications, 42,402
patterns, 22,925 binders, 15,648 forms, 315 module declarations and 2,903
signature declarations. The scope path hash remains
`1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.

The immutable candidate's old certificate still refuses with `dune_files`
mismatch. Its old seal/receipt/reproduction still identify
`0a563830bec7424b2c38e3207390fe57ed263147`; seven of eighteen sealed hashes
remain stale. Open obligations retain two copied units, four generated-target
contexts, two copy-byte obligations, two installed-client contexts and shared
C–F. A preliminary audit of the focused scratch copy saw its locally rewritten
Dune sidecar agree; that is not immutable candidate qualification. The separate
`immutable-read-only-audit.json` records the authoritative result above.

All five held files are byte-identical to the base. Their targets/functions
were not run or changed, and their proposed repairs are not accepted here:

- R7a6 authority-wrapped command expectation;
- R7a9 illegal two-modules fixture;
- R7a14 exact-byte/legal-echo/library-dependency/eight-support-input corrections;
- `test_harness_budgets.py` Popen/poll/cleanup seam and authority Make recipe;
- R7a22 two-env positive fixture and old-form negative.

Evidence: `$E/runtime-*`, `$E/deadline-windows/results.json`,
`$E/early-exit-repeats.json`, `$E/nested-success.json`, `$E/pipe-controls.json`,
`$E/context-*.json`, `$E/immutable-read-only-audit.json`, and
`$E/final-integrity.json`.

**8. Exact checks, scope and immutable state.**

All 21 focused commands exited zero, serially in `$E/focused-copy`. Each Make
command retained its recipe timeout plus a 260-second outer subprocess limit:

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
make --no-print-directory -j1 r7a27-focused
python3 -B test_r7a4_instrumentation.py
python3 -B tdd_red_tests.py
```

Top-level observation drivers, all exit zero:

```text
timeout --kill-after=5s 1100 python3 -B $E/focused-driver.py
timeout --kill-after=5s 1800 python3 -B $E/review-driver.py
timeout --kill-after=5s 700 python3 -B $E/additional-driver.py
timeout --kill-after=5s 180 python3 -B $E/final-probe-driver.py
timeout --kill-after=5s 45 python3 -B $E/observed-phase-root-process-controls.py
```

`focused.json`, `review-controls.json`, `additional-controls.json` and
`final-probe-controls.json` retain the exact child commands/driver names,
bounds, exits and times. The latter three contain 34, eight and four bounded
child drivers; all exited zero. Driver success means observations were saved,
not that an invalid acceptance passed review. The code and JSON retain every
probe, including the first genuine-root failure and both reporting corrections.

`make --no-print-directory -n -j1 check` exits zero as a dry run. Its actual
order remains `analyze -> evidence -> reproduce -> test -> mutate -> verify`;
focused/budget/instrumentation checks remain outside that normal target.
`git diff --check af42279..9ee3030` exits zero. Tools: Python 3.12.10, OCaml
5.3.0 and Dune 3.18.2. Only tiny focused OCaml compilation ran. No heavyweight
Dune/Lean build, full mutation/attack gate, corpus gate, integration, production
generation/reproduction, push or deployment ran.

Base ancestry, branch, HEAD and empty normal/ignored Git status were verified.
The 26 cache/object/build/out files noted at first inspection are **tracked,
byte-identical R7a26 baseline files**, not new candidate dirt. There is no
new/untracked/modified contamination. The reviewer did not delete them.
`source/`, `scope.json`, held files and all historical artifacts are unchanged
across the candidate range. Final SHA-256 comparison covers all 289 files.

Controller pre-report HEAD is `3fd3aa5a20dd9ee7a9233804e61b1ea3c607db70` on
`integration/four-language-completion-20260908`. The existing migration-ledger
edit and untracked corpus goal/plan retain their preflight bytes. The ledger
hash remains `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`.

**9. Frozen next correction: R7a28, tool-only, before any heavy lease.**

Preserve this candidate and all prior evidence. Freeze independent paired
controls before implementation. This package must close the whole boundary,
not just the examples that happen to fail its first assertion.

1. Freeze the causal contract first: which current verifier-owned execution
   supplies each command, tool, input, root, stream and output fact, and how
   `main` consumes it. Caller historical claims must not acquire execution
   authority through a prefix, predictable hash, log self-comparison or an
   optional analyzer opening. Preserve actual copy-history and replacement-copy
   controls. Do not require deleted historical directories or introduce custom
   cryptography. Obtain a bounded Astra design check if the evidence model
   cannot express these obligations directly.
2. Commit complete absolute-root, normal `Path('.')`, separate-root and genuine
   underscore-root positives, all with the original 120-second helper budget.
   Pair them with malformed-role, invented valid-suffix root, copy-history,
   alias, fabricated-stream, replacement-tool and every second-receipt
   negative. Derive both expected extraction digests from authenticated inputs
   before either generation runs. Assert zero generation launches explicitly.
3. Make one finite caller deadline govern entry authentication, materialization,
   both generations, archive/inventory work, comparisons, stream drains and
   cleanup. Reject NaN/infinity/expiry before Popen at every entry. Transport
   the deadline through normal Make/phase calls. Keep useful one-second and
   original subsecond positives. Scan failure/expiry must fail closed and must
   not discard already observed ownership.
4. Terminate and reap the command as well as its descendants on timeout,
   cancellation and every exception. Preserve nonzero failure and prove the
   original command was already complete before calling a timeout an inherited-
   pipe success. Keep the repaired outer handler restoration and exact
   post-command signal window. Freeze the new 0.1/0.65-second leader controls,
   both signal cases, real spawn failure, post-spawn exceptions and the real-
   scanner-delay child control; preserve all existing ready-child, nested,
   stream and unrelated-sentinel cases without enlarging their budgets.
5. Complete or explicitly narrow admitted Dune grammar through the actual
   producer and independent checker. Distinguish absent from present-empty
   package fields and actual package attachment from arbitrary support bytes.
   Keep all prior metadata/mode/ocamllex/cram/unsupported/quoted/include controls,
   their legal neighbors, context mutations and UTF-8/source-order assertions.
6. Run all non-held focused gates serially in disposable copies, then request
   a fresh independent immutable Astra review. Keep held repairs, shared C–F,
   artifact refresh and production qualification separate. Do not change
   locked language fixtures, the accepted shared checker, ledger or historical
   artifacts to obtain green results. No heavy lease follows from focused
   target success alone.

The first useful correction gate is the owned-command timeout/cancellation
pair plus a complete genuine-root/invented-root pair. Both currently fail
independently of the held approvals.
