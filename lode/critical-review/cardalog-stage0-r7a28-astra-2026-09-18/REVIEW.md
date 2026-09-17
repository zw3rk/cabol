REJECT. R7a28 repairs the standalone command timeout and signal cases, accepts
genuine underscore roots, and checks both extraction digests before generation.
It still accepts copied execution history and replacement tools. Cleanup loses
observed ownership, a post-Popen exception leaks the command, deadline transport
is incomplete, and invalid package configurations receive certificates. The
retained 1.8-second ready-child controls also regress. Do not integrate or grant
a production qualification lease. Held approvals remain separate dependencies.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a28-luna`, branch
`family/cardalog-stage0-r7a28-luna`, HEAD
`02ba1af27bffe8670e7db3f23d999b0af2646c75`, base
`9ee3030ee82c356bd2b231d9c634d38fc9256bc5`. Reviewed commits:

```text
a3c6654a62920fbe72e070f2cc64a383eac6b968 test(cardalog): add Stage 0 R7a28 red controls
55bba945ebed2185a5598f532ad64dda3a2ca84e fix(cardalog): close Stage 0 R7a28 tool boundary
ef213c0f0b639a8d5c1f91937acd2cbc1de9ef43 fix(cardalog): fail closed on phase cleanup uncertainty
39fa007d78795a15122f3d472f8419bc76241db7 fix(cardalog): reject invalid reproduction deadlines at entry
02ba1af27bffe8670e7db3f23d999b0af2646c75 fix(cardalog): reap after post-command observation errors
```

Authority: global/project rules, the locked five-language migration goal,
Phase 8 HTML authority, and the complete
[R7a27 report, including frozen section 9](../cardalog-stage0-r7a27-astra-2026-09-18/REVIEW.md).
The Phase 8 file's last change is
`8199b90a8c91db55db1ec699ae3b24d4b3d3b50f`.
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This is a tool-only review. It
accepts no language change, shared C–F milestone, R7b/R7c, Stage 0 closure,
artifact refresh, or production qualification.

Evidence is retained at `/tmp/cardalog-r7a28-astra-review` (`$E`). Focused gates
and attacks used reviewer-owned copies or tiny separately pinned Git fixtures.
The candidate and existing tests were not edited. The red copy is detached at
`a3c6654`; the focused copy started detached at the exact candidate HEAD.
Historical evidence, including the prior review's failed observations, remains
preserved.

**1. P1 — the causal contract still accepts false history and replacement tools.**

Complete current-schema controls use real Make executions, real Git archives,
real archive extraction and the real analyzer on a tiny source fixture. They
authenticate all seventeen candidate inputs. Each helper call retains its
original 120-second caller budget.

| Complete-helper control | Result | Verifier Make launches |
|---|---|---:|
| Genuine absolute root | Accept | 2 |
| Normal `Path('.')`, with module root and candidate repository separate | Accept | 2 |
| Genuine underscore generation roots, then deletion of those historical roots | Accept both times | 2 each |
| Genuine underscore extraction roots | Accept | 2 |
| Actual historical Makefiles copy retained outputs while claiming pinned generator hashes | **Accept** | 2 |
| Coherent invented eight-character generation roots | **Accept** | 2 |
| Coherent invented eight-character inventory root | **Accept** | 2 |
| Coherent inventory dot/parent path spelling | **Accept** | 2 |
| Replacement `make` executable copies outputs and retained streams | **Accept** | 2 |
| Replacement analyzer with a correct non-null opening | Refuse before generation | 0 |
| Null opening and replacement analyzer that copies retained inventory | **Accept** | 2 |
| Second inventory receipt uses the legacy pathless root ID | **Accept** | 2 |

The replacement tools really execute. Their retained markers record the copies;
the subprocess audit records both replacement Make launches. The pinned generator
marker records zero in that Make attack precisely because that generator did not
run. No authentication function was disabled. The null-opening fixture first
passes with its genuine analyzer, then passes with the replacement. Its pinned
generator produces the same null opening in both verifier generations.

The implementation's complete fact flow is:

| Fact | Current source of the fact | Remaining gap |
|---|---|---|
| Generation command and root | `_run` executes the fixed argv in a newly materialized root | Submitted historical roots are checked by spelling and self-hash; their hashes are explicitly skipped when comparing executions |
| Generation tool inputs | Git materializes pinned source files; tool hashes are read again from Git | The actual `make` executable is not authenticated; these hashes do not prove that the Makefile ran |
| Generation output and streams | Fresh scratch output files and `_run` stream hashes | Equal outputs/streams do not authenticate the submitted historical execution; the actual copy history passes |
| Archive command, input and output | Current Git archive command, explicit authority/PIN, captured archive bytes | Tool identity is the hash of the executable currently selected by `PATH`, not a separately authorized executable identity |
| Inventory command, input and output | Current analyzer command, fresh extraction, recomputed input manifest digest, captured output | A JSON null disables the analyzer opening check; replacement bytes can be matched by caller-supplied tool hashes |
| Inventory historical root | Prefix/suffix check and public root-ID calculation | Both invented roots and legacy pathless IDs pass; `historical_root=True` deliberately skips the argv extraction-root argument |
| Acceptance in `main` | Helper return at `validate_foundation.py:638`; consumption at `:692–695` | `main` checks only that six records were returned; it does not consume their individual command/tool/input/root/stream/output facts |

`_causal_evidence` still labels submitted records `verifier-owned` during
preflight (`validate_foundation.py:478`). The returned evidence now comes from
fresh executions, which is useful, but does not establish the historical claims
that the complete helper accepts. `_normalized_generation_roots` adds only
`sha256(cwd)` (`:203`); `_accept_root_identity` retains a pathless compatibility
identity (`:66`). `_same_execution` cannot distinguish a copy that produces the
same streams (`:158`). The analyzer check remains conditional on a non-null
caller opening (`:562–568`). No custom cryptography was introduced or used in
review, and none is proposed as a shortcut.

Evidence: `$E/receipt-current.json`, `$E/receipt-causal-adjacent.json`,
`$E/receipt-r7a28-extra.json`, `$E/receipt-alias-final.json`,
`$E/null-opening/receipt-current.json`, `$E/genuine-underscore/receipt-current.json`,
and the replacement-tool marker files. These are complete-helper findings on
tiny fixtures, not a claim that the full production verifier was qualified or
that all its later checks were bypassed.

**2. P1 — cleanup still leaks a command or an already observed descendant.**

The new exception handler covers `communicate`, but an exception at the first
existing line after real Popen (`reproduce_foundation.py:330`) still reaches only
the outer handler-restoration `finally`. A trace raises there after the real
command has written its PID/readiness. The helper returns in 0.016 seconds with
the command alive; the command later writes its forbidden marker. The new test
instead replaces `communicate`, a later and now protected seam. The phase
runner's equivalent immediate post-spawn exception is repaired.

Both cleanup implementations add a fresh 0.2-second scan after the caller
deadline (`reproduce_foundation.py:178`, `test_foundation.py:172`). The direct
runner also accumulates `descendants` at `:381` but does not pass them to
`_terminate_owned`, although that function now has a `known` argument.

| Real scanner control, 1.8-second caller budget | Result | Child at return | Forbidden marker |
|---|---|---|---|
| Ordinary scanner | Success in 0.381s | Gone | Absent |
| External `ps` shim waits 2s, then execs real `ps` | Failure in **2.015s** | **Alive** | **Written** |
| Ordinary scanner after recorded child observation | Success in 0.361s | Gone | Absent |
| Same observed child; real scanner becomes delayed immediately before cleanup | Failure in **2.011s** | **Alive** | **Written** |

The last pair records the exact descendant PID in the runner's local observed
set before changing only the external scanner's delay. It does not replace
process discovery results or cleanup. Thus this is not merely inability to
discover an unknown child: cleanup discards ownership it already had. Scanner
failure now returns failure rather than success, but failure is not cleanup.

The original 1.8-second ready-child controls also regress, reproduced at the
red-only implementation and repeated at HEAD without changing their source or
budgets:

| Control | R7a27 implementation | R7a28 implementation |
|---|---|---|
| Completed command with inherited pipes | Success, 1.593s, no marker | **Failure, 1.890s, marker written** |
| Running command with detached child | Timeout refusal, 1.064s, no marker | Refusal, **1.906s, marker written** |

Both children reach readiness. They write after 1.2 seconds if left running.
That marker delay is earlier than the whole caller deadline, so the marker
alone is not evidence of a post-deadline write. It is a failure of the frozen
cleanup control, and the inherited-pipe positive also loses its required
success. Reducing a fixed reserve did not provide prompt observation of command
completion while inherited pipes remain open.

The direct standalone 0.65-second command with a 0.1-second command timeout now
refuses and leaves no marker. Direct and phase SIGINT/SIGTERM controls now kill
the command, preserve failure and restore caller handlers. Real exit 7 stays
nonzero. Real spawn failure restores handlers. The exact post-command signal
window at the new line 376 remains repaired for all six direct/nested cases.

Evidence: `$E/root-process-controls/results.json`,
`$E/observed-phase-root-process-controls/results.json`,
`$E/scanner-descendant-deadline/results.json`,
`$E/scanner-observed-ownership/results.json`, `$E/deadline-windows/results.json`,
and `$E/{base,repeat}-runtime-{pipes,timeout}-ready/replay-runtime.json`.

**3. P1 — one finite deadline still does not govern all entries and work.**

`test_foundation.main` passes the environment's string directly to
`_finite_deadline` (`:351`). Its numeric check calls `math.isfinite` on that
string. A valid inherited finite deadline therefore raises `ValueError` before
launch. The corresponding no-inherited-deadline entry succeeds with a tiny
safe phase. This test exercises the real `main` with only its phase command
replaced; it does not run the production phase suite.

Other verified boundaries:

- `reproduce_foundation.main` now rejects NaN, infinity and expired values with
  zero Popen calls. Direct `_run` and verifier authentication retain those
  zero-launch refusals. Explicit one-second direct and phase positives run and
  transport their deadline; the direct positive takes 0.779 seconds.
- `artifact_evidence.authenticate_candidate` accepts NaN and infinity and runs
  all three Git commands for a one-file authentication. `candidate_tree` accepts
  them and launches Git once. Both correctly refuse an expired finite value.
  `_timeout` still lacks finite validation; artifact `main` does not inherit
  the caller deadline for its authentication calls.
- `run_phase` accepts a NaN/infinite *timeout* far enough to launch the command
  and scanners. NaN produces 124 after eight Popen calls; infinity produces an
  `OverflowError` after three. Validate every supplied budget before Popen.
- Normal Make recipe-entry probes still observe no absolute caller deadline.
  `check` still invokes separately bounded recipes in the order
  `analyze -> evidence -> reproduce -> test -> mutate -> verify`. A new default
  in `test_foundation.main` cannot govern the preceding and following recipes.
- The direct `_run` path without an explicit or inherited deadline still has
  independent cleanup/drain allowances. Ten original 0.5-second early-exit
  calls leave no marker, but take 1.246–1.329 seconds. These are not aggregate
  deadline positives. Real `ps` delayed by 0.1 seconds makes the 1.2-second
  control fail after 1.412 seconds.
- Archive extraction, hashing, comparison, log writes and terminal acceptance
  remain outside complete deadline enforcement. A controlled pause at the real
  final helper return lets its ten-second deadline expire; it still accepts at
  10.102 seconds. This trace control isolates the missing final check; it is
  not presented as a natural ten-second workload measurement.
- `validate_foundation.main` initializes a finite deadline earlier, but its
  later compiler-version, Git-tree/blob and independent-inventory subprocesses
  still have no timeout. The same deadline must govern those paths too.

Evidence: `$E/entry-invalid-deadlines.json`, `$E/entry-r7a28-extra.json`,
`$E/authority-recipes.json`, `$E/deadline-adjacent/results.json`,
`$E/early-exit-repeats.json`, and `$E/final-acceptance-deadline.json`.

**4. P1 — package attachment is still not Dune package ownership.**

The three present-empty package fields and the ordinary unattached package
from R7a27 now refuse through the actual producer, independent reconstruction
and certificate comparison. Absent metadata and legal `allow_empty` neighbors
still pass. Those repairs are real.

The new attachment scan instead computes one Boolean from any nested
`package` field in the three governing Dune files, then applies it to every
package (`support_manifest.py:542–555`, `dune_checker.py:1345–1361`). It does not
bind the field's value to the declared package or establish whether that stanza
actually attaches to the package. It misses implicit attachment by public name.

All acceptance/refusal observations below include the real producer sidecar,
independent reconstruction and certificate comparison. Dune's oracle is 3.18.2:

| Configuration | Certificate | Actual Dune |
|---|---|---|
| One package and `(library (name smoke) (package smoke) (modules))` | Accept | Accept |
| Same library; second package `other` has no stanza | **Accept** | Refuse: `other` has no attached stanza |
| Library says `(package other)` but only `smoke` is declared | **Accept** | Refuse: package `other` is undefined |
| `(rule (package smoke) (alias okay) (action (echo ok)))`, language 3.0 | **Accept** | Refuse: package on this rule requires language 3.8 |
| Same rule under language 3.8 with nonempty package requirement | **Accept** | Refuse: package still has no attached stanza |
| `(library (name smoke) (public_name smoke) (modules))` | **Refuse** | Accept |

The added thirteen package controls contain seven invalid certificate
acceptances and one legal public-library refusal. This is not a request to
admit every legal Dune form. It requires the admitted package grammar to be
sound, and its attachment claim to match the actual stanza/package relation.

The new unit test passes a `support_bytes` key that neither production path
supplies. Both implementations now special-case that test key (`:380` and
`:1086`). That branch does not establish real package ownership. Replace it
with tests through the actual authenticated producer/checker paths.

The retained 56-case source matrix has 43 producer/checker refusals and 13
certificate agreements. The prior governing matrices contain 140 cases; the
additional retained grammar matrix has 15. Prior metadata, rule-mode,
ocamllex, cram, unsupported-constructor, quoting and include controls preserve
their results. Menhir/coq and nonempty cram remain outside the admitted subset.
Legal forms outside that subset are not relabelled malformed.

Every Dune oracle uses only `dune describe rules --root <tiny-root>
--no-config --cache=disabled -j 1`, with a ten-second subprocess limit. No Dune
build ran. Evidence: `$E/config-r7a28-{attachment,package-identity}{,-comparison}.json`,
the retained `config-*-comparison.json`, `$E/controls-summary.json`, and
`$E/grammar-current.json`.

**5. The red history does not prove the frozen correction boundary.**

Each of the eight new functions ran separately at the red-only commit and HEAD
with a twenty-second subprocess limit. Seven fail at the red commit; all eight
pass at HEAD. The scanner-failure test already passes at the red commit: its
mock raises `RuntimeError`, which the old code already propagates. It never
tests the old scanner's conversion of an actual scanner timeout into an empty
listing.

The reviewer also separated loop cases and observed later assertions without
fail-fast termination. All six empty-field/module combinations and both
unattached-package module cases are red at the base and refuse at HEAD. Both
leader assertions and both synthetic-communicate cleanup assertions are red
at the base; the synthetic exception-message assertion is already green.
The four string deadline cases raise `TypeError` at the base and `ValueError`
at HEAD. They test error type, not a complete finite/inherited entry contract.

The positive-root test changed after the red commit: a nine-character suffix
became an eight-character suffix, and self-hash fields were added. The reviewer
also ran the exact HEAD root tests against the red implementation. The genuine
eight-character underscore case is red there and green at HEAD. The normal
alphanumeric positive was already green. This preserves the distinction between
the committed red fixture and the later corrected fixture.

The invented-root negative lacks `cwd_sha256`, so HEAD refuses the missing
field; the same invented roots with computable hashes pass. The post-spawn test
raises inside `communicate`, leaving the earlier exception gap untested. No
committed new test exercises the complete genuine/copy-history pair, replacement
tools, all second receipts, complete roots, real scanner delay, main deadline
transport, or actual package attachment. A green R7a28 focused target therefore
does not establish frozen section 9.

Evidence: `$E/red-history.json`, `$E/red-assertions-{base,head}.json`,
`$E/red-leaves-{red-copy,focused-copy}.json`,
`$E/red-alignment-and-r7a21.json`, and the immutable commit diffs. The assertion
observer records diagnostic continuation after an assertion; the unmodified
function runs and separate leaf observations determine actual pass/fail.

**6. Complete preflight repairs and other preserved behavior.**

Both expected extraction digests now derive from freshly authenticated archive
inputs before either generation. The wrong second digest refuses with zero
generation launches in 3.676 seconds. It still performs archive/inventory work,
which is recorded rather than hidden. Malformed roles, unsupported receipt
fields, wrong generation command/authority/tool/output map, wrong archive
command, wrong inventory path vector/input paths/archive digest, bad root ID,
and invalid input kind all refuse with zero generation launches.

Thirty additional independent mutations cover role, cwd/hash, exit, timeout,
tool identity, both stream digests and both log paths on each second receipt.
The coherent second generation cwd still accepts. Its fabricated coherent
stdout/stderr refuse only after two generation launches. All other tested
mutations refuse with zero generation launches. Valid-suffix symlink aliases
and equal roots refuse before generation. Coherent archive/inventory invented
stderr refuses before generation. The implementation checks missing or malformed
analyzer openings; the tested null-opening exception is the blocker above.

All sixteen retained nested ready-child cases reach the child and remove it
without a marker. The nine successful nesting combinations preserve their
caller. Direct/nested million-byte streams retain exact hashes. The attack
runner's pipe controls retain their original two-second budgets. Every
unrelated sentinel survives. These controls do not erase the separately
reproduced 1.8-second regressions.

Forward/reverse env and subdir include chains, local/include source order,
quoted/empty flags, include occurrence identity and UTF-8 byte spans retain
producer/checker agreement. All fourteen context mutations refuse, including
movement, multiplicity, order, source, span, chain and resolved-path changes.
The multibyte local-before-include fixture retains offset 203 and include start
224. Evidence: `$E/runtime-*`, `$E/nested-success.json`, `$E/pipe-controls.json`,
`$E/context-*.json`, and the complete receipt controls.

**7. Immutable inputs, historical artifacts and held dependencies.**

Read-only authentication confirms all seventeen candidate inputs and 171
physical source rows. The eight support blobs retain matching Git object,
SHA-256 and byte-length identities. Retained counts remain 124 OCaml hosts,
36,198 applications, 42,402 patterns, 22,925 binders, 15,648 forms, 315 module
declarations and 2,903 signature declarations. The scope path hash remains
`1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.

The immutable old certificate still refuses with `dune_files` mismatch. Old
seal/receipt/reproduction identify
`0a563830bec7424b2c38e3207390fe57ed263147`; seven of eighteen sealed hashes remain
stale. Open obligations retain two copied units, four generated-target
contexts, two copy-byte obligations, two installed-client contexts and shared
C–F. No mutable focused-copy artifact is counted as immutable qualification.

The following held files remain byte-identical to the base. Their held tests
were not run or changed, and their proposed corrections are not accepted here:

- R7a6 authority-wrapped command expectation;
- R7a9 illegal two-modules fixture;
- R7a14 exact-byte/legal-echo/library-dependency/eight-support-input corrections;
- `test_harness_budgets.py` Popen/poll/cleanup seam and authority Make recipe;
- R7a22 two-env positive fixture and old-form negative.

Evidence: `$E/immutable-read-only-audit.json`,
`$E/immutable-candidate-authentication.json`, and `$E/final-integrity.json`.

**8. Exact checks, limits and preservation.**

The following twenty-two focused commands ran serially in `$E/focused-copy`,
each with its recipe timeout and a 260-second outer subprocess limit:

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
make --no-print-directory -j1 r7a28-focused
python3 -B test_r7a4_instrumentation.py
python3 -B tdd_red_tests.py
```

Twenty-one initially exit zero. R7a21 initially exits 2 at its unchanged
0.5-second phase positive: cleanup returns failure. Three isolated repetitions
of that exact function subsequently pass, and a full `r7a21-focused` retry
passes under the original recipe budget. The initial failure is retained in
`focused.json`; its cause was not established, and it is not represented as a
deterministically reproduced failure or silently removed from the results.

Top-level serial drivers, all exit zero:

```text
timeout --kill-after=5s 1100 python3 -B $E/focused-driver.py
timeout --kill-after=5s 1800 python3 -B $E/r7a28-review-driver.py
timeout --kill-after=5s 700 python3 -B $E/r7a28-additional-driver.py
timeout --kill-after=5s 100 python3 -B $E/ready-base-comparison-driver.py
```

`review-controls.json`, `r7a28-additional.json` and
`ready-base-comparison-driver.json` retain the exact 37, eight and four child
commands, bounds, exit codes and times. Every child exits zero; an observation
driver's zero means it saved results, not that an invalid acceptance passed
review. Additional exact controls, also exit zero:

```text
timeout --kill-after=5s 35 python3 -B $E/red-assertions.py $E/red-copy $E/red-assertions-base.json
timeout --kill-after=5s 35 python3 -B $E/red-assertions.py $E/focused-copy $E/red-assertions-head.json
timeout --kill-after=5s 80 python3 -B $E/red-alignment-and-r7a21.py
timeout --kill-after=5s 60 python3 -B $E/receipt-r7a28-aliases.py
timeout --kill-after=5s 80 python3 -B $E/config-r7a28-package-identity.py
timeout --kill-after=5s 60 python3 -B $E/config-r7a28-package-identity-comparison.py
timeout --kill-after=5s 210 make --no-print-directory -j1 -C $E/focused-copy r7a21-focused
timeout --kill-after=5s 20 python3 -B $E/red-leaves.py $E/red-copy
timeout --kill-after=5s 20 python3 -B $E/red-leaves.py $E/focused-copy
```

`make --no-print-directory -n -j1 check` exits zero as a dry run.
`git diff --check 9ee3030..HEAD` exits zero. Tools: Python 3.12.10, OCaml 5.3.0,
Dune 3.18.2. Only tiny focused OCaml compilation ran. No heavyweight Dune/Lean
build, full mutation/attack gate, corpus gate, integration, production
generation/reproduction, push or deployment ran.

Base ancestry, branch and fixed HEAD are verified. All 290 candidate file
hashes match preflight, with no added or missing files and no new Git dirt.
The tracked baseline cache/object/build/out files remain unchanged. `source/`,
`scope.json`, the held files and historical artifacts are unchanged across the
candidate range. Controller pre-review HEAD was
`81aa0fe8cbf87522458b73e2193a220bd88bcde9` on
`integration/four-language-completion-20260908`; controller HEAD before this
report commit is `b515bb811ec74c544150d86678754558e05dff26`. The pre-existing migration
ledger edit and untracked corpus goal/plan retain their preflight bytes. The
ledger SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`.

**9. Frozen next correction: R7a29, tool-only, before any heavy lease.**

Preserve R7a28, the red commit, all prior partials and this review evidence.
Obtain a bounded Astra design decision on the execution-evidence model before
another implementation pass. State which currently trusted execution supplies
each command, executable, source input, extraction, root, stream and output
fact, and how acceptance consumes it. Do not give retrospective execution
authority to caller hashes or reproducible output. Preserve the real copy
controls, avoid historical-directory existence requirements, and introduce no
custom cryptography. A list-length check is not consumption of the contract.

Freeze complete paired tests before the correction:

1. Genuine absolute, normal relative, separate and actual underscore roots;
   deleted historical directories; coherent invented roots; canonical and
   symlink aliases; real copy history; replacement Make and analyzer copies;
   missing/malformed/null openings; legacy pathless IDs; all second receipts.
   Keep the 120-second helper budget. Preserve authenticated extraction-digest
   preflight and explicit zero-generation assertions.
2. One finite absolute deadline from every normal entry through Make, phase
   calls, authentication, materialization, both generations, archive/inventory,
   comparison, streams, acceptance and cleanup. Parse valid environment strings;
   reject every nonfinite/expired budget before Popen. Keep useful one-second
   and original subsecond positives. Do not restart a cleanup deadline.
3. Cleanup ownership begins immediately after successful Popen and covers every
   exception, signal and timeout. Retain every observed descendant, including
   observations made before a scanner failure. Terminate and reap the command.
   Observe command completion independently of inherited-pipe EOF; preserve
   nonzero status and the original 1.8-second pipe positive without extending
   budgets. Keep the repaired 0.1/0.65 leader, handler-restoration and exact
   post-command signal controls, all ready-child/nested/stream controls and
   unrelated sentinels.
4. Derive package ownership per declared package from actual supported stanzas
   and Dune-language rules. Remove the synthetic `support_bytes` branch. Cover
   missing/empty fields, named and public-name attachments, unbound package
   names, an unattached second package, and rules that do not attach. Preserve
   prior legal neighbors, unsupported forms, include contexts, mutations,
   source order and UTF-8 coordinates. Explicitly review any narrowing.
5. Run every non-held focused gate serially in disposable copies, verify each
   new negative independently at the red implementation, and obtain a fresh
   immutable Astra review. Keep held corrections, shared C–F, artifact refresh
   and production qualification separate. Do not change locked source fixtures,
   the accepted shared checker, migration ledger or historical artifacts to
   obtain green results.

The first useful correction checks are the real copy-history/replacement-tool
pair and the immediate post-Popen/observed-child scanner pair. They fail
independently of every held approval.
