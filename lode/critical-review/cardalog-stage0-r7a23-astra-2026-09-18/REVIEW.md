REJECT. R7a23 fixes the exact eighteen R7a22 governing-grammar witnesses,
extracts replay inputs from the selected Git commit, and restores direct replay
cleanup. It still accepts false execution provenance, leaks replay descendants
under nesting and cancellation, certifies malformed admitted Dune forms, and
duplicates or misorders legal included facts. The held test approvals are not
the sole blocker. Do not integrate or grant production regeneration a lease.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a23-luna`, branch
`family/cardalog-stage0-r7a23-luna`, HEAD
`7aa03f53621601c479ca132aef2f7b0546cb04fb`, base
`106abb40ef8d318b44df09986b126b6f9755077e`. Reviewed commits:

```text
2422194 test: characterize CardaLog R7a23 blockers
235b477 test: cover adjacent Dune grammar refusals
2ea0bcf fix: bind CardaLog replay and inventory inputs
7aa03f5 fix: reconstruct CardaLog Dune context exactly
```

Authority: applicable global/project agent instructions; the locked five-language
migration goal; Phase 8 language and evidence boundaries; Stage 0 work orders;
the shared OCaml host-evidence foundation design; and the complete
[R7a22 rejection](../cardalog-stage0-r7a22-astra-2026-09-18/REVIEW.md).
No applicable `CONTEXT.md` was found. Physical source authority remains
`e6827f7ef3aca40b685f08f7de10c36af280540e`. This review accepts no shared
C–F milestone, R7b/R7c, Stage 0 closure, or language-surface change.

Raw commands, drivers, authenticated tiny Git fixtures, logs and JSON observations
are retained in `/tmp/cardalog-r7a23-astra-review` (`$E`). The candidate was never
edited. Focused Make targets ran serially in `$E/focused-copy`, a separate local
Git repository with byte-identical candidate inputs. Tiny Dune oracles used
installed Dune 3.18.2, language 3.0, `describe rules`, `--no-config`,
`--cache=disabled`, `-j 1`, and ten-second subprocess limits. No Dune build ran.
The controller withheld the heavy lease throughout and explicitly directed
completion of the bounded cleanup/include probes and this report only.

**1. P1 — replay still endorses execution claims from a different supplied root.**

`validate_foundation.py:85` now extracts all seventeen provenance inputs from
`candidate_repo` and `candidate_commit`. The submitted Makefile no longer
becomes the replay executable. Explicit `CARDALOG_AUTH_REPO` also now overrides
an unrelated ambient source authority. Both improvements are effective.

However, `_trusted_generation_replay` ignores its `root` parameter.
`validate_candidate_provenance` still authenticates files relative to process
cwd, while the reproduction validator reads submitted outputs and uses the
analyzer from its separate `root`. No boundary check rejects inconsistent
supplied tool bytes before launch. Matching log hashes cannot prove which
implementation ran in the historical command root: silent copying and silent
generation both have the empty-stream digest.

The real helper accepts this bounded, unmocked counterexample:

1. Create an independently selected tiny Git candidate with the unchanged
   verifier/runner code, a one-file source scope, and a tiny authenticated
   Makefile that generates six deterministic fixture outputs. A separate Git
   source authority supplies `smoke.ml`. Only the probe's in-memory source pin
   changes; production constants and the frozen candidate remain unchanged.
2. A distinct supplied artifact root has those outputs but a different Makefile.
   Its recipe only copies retained outputs from the authenticated fixture root.
3. Execute that copy recipe in two real separate roots with the exact required
   generation argv and 900-second budgets. Keep the actual empty logs. Claim
   the independently selected candidate's tool hashes in their receipts.
4. Run two real Git archives and analyzer inventories on the tiny source, with
   actual logs and the new archive/root/path digest fields.
5. Validate from the authenticated candidate cwd, supplying the different
   artifact root. The validator runs the real selected Git generator twice;
   outputs and empty logs match. It ACCEPTS the copied-output receipts and the
   supplied-root Makefile mismatch.

The matching-root positive also accepts. This does not claim that the full
production verifier accepts the tiny report, or that replay executes substituted
Makefile bytes. It proves the still-required supplied-root refusal and historical
command/tool binding are absent at the reproduction API boundary. Either bind
and authenticate one supplied root before launch, or record the verifier-owned
executions as the trusted evidence rather than certifying invented historical
command fields. Preserve the new Git extraction.

The same fixture still ACCEPTS invented distinct generation cwd strings
`/nonexistent-one` and `/nonexistent-two`. Equal, `/.` alias and nested roots
refuse, but **only after both trusted generation launches**. Wrong archive
commands/cwd, inventory executable/path vector/cwd, inventory input hashes and
role budgets likewise incur both launches before rejection. Structural root
and command relationships must be validated before execution.

Evidence: `$E/receipt-boundaries.{py,json,log}`,
`$E/real-receipt-fixture.json`, the `receipt-*` fixture roots, and
`$E/final-controls.json`. The new committed replay test mocks `_run`, hardcodes
an external `/tmp/cardalog-stage0-r7a5-work` repository and the R7a22 base pin,
and expects a mismatched submitted root to continue. It proves blob selection
at that seam, not the required current-candidate end-to-end refusal.

**2. P1 — inventory content digests still do not bind command source roots.**

`reproduce_foundation.py` now records `input_kind`, `input_archive_sha256`,
`input_root_sha256`, and `input_paths`. The verifier independently reconstructs
archive content and the input-file digest. Wrong archive/root hashes and path
vectors refuse; actual reconstructed inventory content must still match. These
content checks are useful and must remain.

Nevertheless, `validate_foundation.py:279` constructs expected argv from the
receipt's own `argv[1]`. With the real current-schema fixture above, these
mutations both still ACCEPT through the complete reproduction helper, including
two trusted replays and independent archive/inventory reconstruction:

- replace the first inventory source root with
  `/this/source/root/never/existed`;
- replace the second inventory source root with the first inventory's root.

All new digest fields remain correct because they identify content, not the
root passed to the claimed process. `validate_inventory_receipt` does not inspect
argv. The new focused test mutates only the digest/path fields, so it misses
both original R7a22 witnesses. Do not require temporary historical roots to
remain on disk after reproduction; instead establish their exact extraction
and execution lineage, or retain the actual verifier-owned inventory execution
as the evidence. Two unattested root strings plus matching content do not prove
two independent executions.

Evidence: `$E/receipt-boundaries.json`, cases `wrong-inventory-root`,
`both-inventory-roots-same`, the matching-root positive and three new digest
negatives. Fake inventory content refuses independently.

**3. P1 — replay cleanup fails under inherited ownership and cancellation.**

Direct replay now uses `reproduce_foundation._run`. Real tiny authenticated
Makefiles prove that success, nonzero status and local timeout remove a ready,
detached, TERM-ignoring child. Inherited-pipe early exit preserves success and
removes its child. One million bytes on each output stream are drained and
hashed correctly. These correct R7a22's direct-runner regression.

The environment merge introduces a nested-path failure:

- replay constructs `env = {**os.environ, ...}` at
  `validate_foundation.py:108`;
- `_run` constructs a fresh ownership token and lineage, then applies
  `extra_env` **after** those fields at `reproduce_foundation.py:188`;
- under an enclosing owned runner, the copied ambient ownership fields overwrite
  the new fields. Cleanup searches for its fresh lineage, which the detached
  child did not receive.

A real replay with inherited ownership tokens accepts while its ready detached
child creates the forbidden marker. The same failure occurs when an actual
`test_foundation.run_phase` invokes a Python caller that runs replay: both
layers return success and the child creates the marker. The source-authority
transport control confirms the full ambient ownership fields are passed through.
Keep the caller lineage, but prevent callers from replacing this invocation's
fresh ownership identity.

Cancellation remains a separate defect. `_run` handles `TimeoutExpired` but
has no cleanup on `KeyboardInterrupt` or enclosing termination. A real child
readiness handshake precedes the direct signals. A real outer `timeout` control
also reproduces the Make-verifier failure mode:

| Replay control | Result | Forbidden child marker |
|---|---|---|
| Direct success | Accept | Absent |
| Direct nonzero | Refuse | Absent |
| Local aggregate deadline, 0.3 seconds | Refuse | Absent |
| Early exit with inherited pipes, 0.3-second command deadline | Accept | Absent |
| Ambient ownership token | Accept | **Present** |
| Actual enclosing phase runner, success | Exit 0 | **Present** |
| SIGTERM to owned verifier after readiness | Exit -15 | **Present** |
| SIGINT to owned verifier after readiness | Exit -2 | **Present** |
| `timeout --kill-after=1s 0.5 python3 -B caller.py` | Exit 124 | **Present** |
| 1,000,000 bytes on both streams | Accept; exact hashes | No child |

Fixture children wrote at 1.2 seconds and then exited by themselves. All were
gone after observation. The independent unrelated sentinel survived and exited
0; no unrelated process was signalled.

The new 1800-second replay deadline does not inherit the unchanged 120-second
`make verify` or verification-phase deadline. It starts before the replay loop,
but not all Git reads or post-command cleanup share that bound. No full-generation
duration was measured or inferred. The demonstrated enclosing-timeout leak
must be fixed; raising a held test budget is not an acceptable substitute.

The original helper controls remain green: ten runs at their original
0.5-second command budget forbid the 0.7-second marker and produce no cleanup
warning; all nine nested helper-success combinations preserve their callers;
the attack runner drains stdout, stderr and both streams at its original
two-second budget. This finding concerns replay's composition and cancellation.

Evidence: `$E/replay-runtime-corrected.py`,
`$E/replay-runtime-corrected.log`, `$E/runtime-corrected/replay-runtime.json`,
`$E/final-controls.json`, `$E/early-exit-repeats.json`,
`$E/nested-success.json`, `$E/pipe-controls.json`.
The first `$E/replay-runtime.py` prototype had a missing reviewer import and
multiline fixture-recipe quoting error. It established no cleanup result.
Its artifacts are preserved; corrected fixtures reran unchanged product code.

**4. P1 — the eighteen exact grammar cases are fixed, but admitted grammar is incomplete.**

Every row in R7a22's eighteen-row table now refuses through both the actual
producer sidecar and independent checker. Actual Dune also refuses each row.
The frozen case names are:

```text
duplicate-env; include-and-direct-env; transitive-duplicate-env;
duplicate-subdirs; project-env; project-library; root-lang;
root-project-name; project-duplicate-name; project-generate-opam-value;
project-source-arity; project-lang-indented; project-lang-leading-newline;
flags-unknown-special; src-malformed-action; src-extra-action;
src-duplicate-modules; src-duplicate-deps.
```

Valid neighbors pass: one env with both profiles; `(flags)` and `(flags ())`;
root `include_subdirs`; proper first-line lang; `(generate_opam_files)`;
a valid include chain; and quoted flag atoms. The four adjacent path disagreements
from R7a22 now agree on refusal: nested empty flag list, list-valued profile,
unequal executable/public-name counts, and nested foreign include directories.
Actual Dune accepts nested empty and nested `:standard` ordered sets, and repeated
empty includes. Their explicit unsupported-subset refusals are not grammar
proofs that those legal forms are invalid.

Fresh adjacent probes expose fifteen malformed inputs accepted by **both full
certificate paths and `compare_dune_certificate`**, while actual Dune refuses:

| File | Exact offending form | Dune refusal |
|---|---|---|
| dune-project | `(source rubbish)` | Unknown constructor |
| dune-project | `(source (github user/repo extra))` | Too many arguments |
| dune-project | `(source (github user/repo))` repeated twice | Field present too many times |
| dune-project | `(authors (somebody))` | Atom or quoted string expected |
| dune-project | `(using menhir)` | Not enough arguments |
| dune | `(package (name smoke))` | Unknown constructor |
| src/dune | `(rule (alias okay) (action (run)))` | Not enough arguments |
| src/dune | `(rule (alias okay) (action (echo (bad))))` | Unexpected list |
| src/dune | `(rule (alias okay) (action (progn (bogus))))` | Unknown nested constructor |
| src/dune | `(rule (alias okay) (action (chdir .)))` | Not enough arguments |
| src/dune | `(rule (alias okay) (action (setenv X Y)))` | Not enough arguments |
| src/dune | `(rule (alias okay) (action (redirect output (echo yes))))` | Unknown constructor |
| src/dune | `(rule (alias okay) (action (copy one)))` | Not enough arguments |
| src/dune | `(rule (alias okay) (action (system one two)))` | Too many arguments |
| src/dune | `(rule (alias okay) (action (write-file one)))` | Not enough arguments |

Each project starts with `(lang dune 3.0)`. These are independently authenticated
tiny fixtures, not production source edits. Legal source metadata and legal
`echo`, `run`, `progn`, `chdir`, and `setenv` neighbors pass all three paths.

The new per-file allowlists still admit `package` in a dune file. Project
`source` checks only that an argument exists; action validation checks only the
outer action name. This is why constructor allowlists are insufficient. Validate
arity, argument types, applicable singleton rules and nested actions for each
admitted constructor. Refuse unnecessary unsupported forms explicitly rather
than partially certifying them. Keep the producer and checker independently
implemented; equality is not the Dune oracle.

Code: `support_manifest.py:161`, `:245`, `:259`;
`dune_checker.py:887`, `:997`, `:1095`.
Evidence: `$E/config-adjacent.{py,json,log}` (54 cases),
`$E/config-comparison.{py,json,log}`, `$E/config-more.json`,
`$E/config-more-comparison.json`, `$E/config-r7a23.{py,json,log}` (29 cases),
`$E/config-r7a23-comparison.{py,json,log}`, and `$E/grammar-current.json`
(fifteen physical-stanza controls).

**5. P1 — legal include facts still depend on expansion order; UTF-8 ordering disagrees.**

The original forward chain (`dune -> src/dune -> test/dune`) now has one env or
subdir effect per context. Included facts have a source path, span and chain;
root subdir effects are present. The original include-before-local case now
retains source order. Mutating a correct certificate by deleting, duplicating,
reordering or moving an effect, changing its source/span/chain, or deleting or
moving an include occurrence refuses on comparison. These improvements are real.

However, `inherit` reads from `audit_by_path`, and the outer loop still replaces
those same rows' `effects` with expanded results. Later roots can re-expand
already-expanded rows. This legal reverse chain passes actual Dune:

```lisp
; dune
(include test/dune)
; src/dune
(include ../dune)
; test/dune
(env (dev (flags ())))
```

Both implementations produce **two** env effects for `src/dune`. One correctly
names `test/dune`, span `[5,21]`, chain `[src/dune,dune]`. The duplicate wrongly
names `dune`, retains `[5,21]`, and has chain `[src/dune]`. Root dune is only
20 bytes, so that duplicate's claimed source span is out of bounds. The complete
producer/checker comparison ACCEPTS. Replacing the env with `include_subdirs no`
likewise creates two effects. A reverse chain combining a local subdir effect
and included env is also accepted with duplicated facts.

The local facts are therefore not immutable. Derive all contexts from a separate
unchanged local-fact map; store expanded output elsewhere. Do not overwrite
source identity while walking already-expanded rows. Keep source coordinates
bound to the authenticated source file and include occurrence.

A separate legal UTF-8 control exposes a producer-only ordering error:

```python
('; ' + 'é' * 100 + '\n(include_subdirs no)\n(include test/dune)\n').encode()
```

With one env in `test/dune`, actual Dune accepts. The local effect starts at
byte 203 and the include starts at byte 224. The producer stores include
`position = 124` (characters) beside `source_span = [224,243]` (bytes), then
sorts it against byte offsets. It puts included env before the earlier local
subdir effect. The checker correctly stores position 224 and keeps source order.
Both audits return successfully, but full certificate comparison refuses with
`dune_context` mismatch. The ASCII neighbor passes. Use one coordinate system
for every ordering key; the record itself declares UTF-8 byte offsets.

Code: `support_manifest.py:334`, `:442`, `:474`;
`dune_checker.py:1245`, `:1277`.
Evidence: `$E/config-r7a23.json`, cases `reverse-env-chain`,
`reverse-subdir-chain`, `reverse-local-includes`,
`unicode-local-before-include`, and `ascii-local-before-include`;
`$E/config-r7a23-comparison.json`; `$E/context-mutations.{py,json,log}`.

**6. Held tests and unqualified artifacts remain separate dependencies.**

No held test was edited. The four existing proposals from R7a22 were evaluated
function by function in memory with scratch roots. Current files pass 11/20
functions; the unchanged proposals pass 21/21. They still require explicit
approval: `r7a6_red_tests.py`, `r7a9_red_tests.py`, `r7a14_red_tests.py`, and
`test_harness_budgets.py`. The proposed changes preserve assertions and the
120/300/60 phase budgets and 420-second Make budget. R7a14's proposed pinned
positive still uses checker reconstruction on both sides, so it is not
independent producer evidence. The tiny full-sidecar controls above are separate.

`make r7a22-focused` exits 2 solely because its held positive contains two env
stanzas. The current function correctly raises `Dune env stanza appears more
than once`. **This inherited test failure is not a product regression.**
The same one-env/two-profile correction proposed in R7a22 passes all four
functions when evaluated in memory. Its exact existing proposal remains:

```diff
-    data = b"(include_subdirs unqualified)\n(env (dev (flags)))\n(env (release (flags ())))\n"
+    data = b"(include_subdirs unqualified)\n(env (dev (flags)) (release (flags ())))\n"
```

Keep an explicit negative for the original repeated-env input. No approval of
this fixture change is implied by the review.

R7a20/R7a21 receipt negatives still stop at `reproduction lineage` because they
submit the obsolete schema. Their green status does not exercise named command
binding defects. R7a23's inventory test checks only new digest fields, and its
replay test mocks execution. Add current-schema paired controls at the complete
boundary; do not silently rewrite held expectations or count these limited
checks as proof of the missing properties.

Read-only production authentication reconfirmed 171 physical rows and their
exact pinned source bytes; all eight support-file blob IDs, byte lengths and
hashes; and all seventeen current candidate provenance files on both producer
and verifier paths. Both candidate authenticators reject annotated-tag and tree
object IDs. The production governing contexts agree under independent
reconstruction. The inherited sidecar still refuses with `dune_files` mismatch.
The retained inventory remains:

```text
171 physical rows; 124 OCaml hosts
36,198 applications; 42,402 patterns; 22,925 binders; 15,648 forms
315 module declarations; 2,903 signature declarations
path_sha256 = 1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
```

The inherited seal, receipt and reproduction still name
`0a563830bec7424b2c38e3207390fe57ed263147`; seven of eighteen sealed hashes
differ from current files. Retain them as historical artifacts. Outstanding
reconstructed obligations remain two copied units, four generated-target
contexts, two copy-byte obligations, two installed-client contexts, and shared
C–F. No new production seal, generation, reproduction or artifact qualification
was performed or authorized.

Evidence: `$E/held-tests.{py,json,log}`, `$E/held-test-repairs.diff`,
`$E/final-controls.{py,json,log}`, `$E/read-only-audit.{py,json,log}`.

**7. Exact checks, bounds and integrity.**

The focused driver was
`timeout --kill-after=5s 1000 python3 -B $E/focused-driver.py`.
Each command had its existing recipe timeout and a 260-second outer subprocess
limit. Results, from the isolated scratch repository:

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
| `make --no-print-directory -j1 r7a22-focused` | 2 |
| `make --no-print-directory -j1 r7a23-focused` | 0 |
| `python3 -B test_r7a4_instrumentation.py` | 0 |
| `python3 -B tdd_red_tests.py` | 0 |

R7a6/R7a9/R7a14 full targets and the harness budget file remain held; their
individual current/proposed functions were assessed only as described above.
The exact R7a22 failure is separately classified above.

All completed independent drivers below ran with
`timeout --kill-after=5s <bound> python3 -B $E/<driver>` and exited 0.
Exit 0 means observations completed; invalid acceptances in their JSON are
review failures, not passing requirements.

| Driver | Bound (seconds) |
|---|---:|
| `config-adjacent.py` | 160 |
| `config-comparison.py` | 160 |
| `config-r7a23.py` | 160 |
| `config-r7a23-comparison.py` | 160 |
| `config-more.py` | 80 |
| `config-more-comparison.py` | 80 |
| `grammar-current.py` | 120 |
| `receipt-boundaries.py` | 160 |
| `replay-runtime-corrected.py` | 140 |
| `context-mutations.py` | 40 |
| `read-only-audit.py` | 120 |
| `held-tests.py` | 100 |
| `final-controls.py` | 80 |
| `authority-recipes.py` | 60 |
| `early-exit-repeats.py` | 60 |
| `nested-success.py` | 90 |
| `pipe-controls.py` | 40 |

The last four serial-driver entries (early-exit, nesting, pipes, and
config-more comparison) also ran under a 290-second aggregate wrapper. The
initial invalid replay prototype ran under 140 seconds and is retained as
inconclusive, not counted above. One interactive context-print command used the
wrong JSON key; the retained observations were then read under the actual
`configuration_audit` key. No product change was made for either review-driver
setup issue.

Make transport probes intercepted Python launches and confirmed explicit source
and candidate authority. `make -n -j1 check` retains
`analyze -> evidence -> reproduce -> test -> mutate -> verify`; generation ends
at `analyze evidence`. The normal `check` target still omits the focused/budget/
instrumentation controls. `git diff --check 106abb4..7aa03f5` exits 0.

No Dune build, production generation or regeneration, production reproduction,
full mutation/attack gate, corpus gate, integration, frontend/Lean build, push
or deployment ran. Compiler work was confined to the existing focused standalone
OCaml controls and tiny fixtures in external scratch space. Git archive/analyzer
receipt probes used one tiny source file. Production identity reconstruction
was read-only. No heavy lease was granted.

Final SHA-256 comparison covers all 285 observed candidate files: none changed,
appeared or disappeared. Candidate HEAD and clean status are unchanged.
The controller preflight and report preparation were on
`integration/four-language-completion-20260908` at
`67ab966fc3929d9150714f5d085ab62e8fa82c32`. The existing migration-ledger edit
and untracked corpus goal/plan bytes are preserved. The ledger SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed with `git commit --only`; no protected file is
staged or changed. Evidence: `$E/preflight.json`, `$E/final-integrity.json`,
`$E/focused.json`, `$E/serial-controls.json`, `$E/authority-recipes.json`.

**8. Smallest next package: R7a24, tool-only, before any heavy lease.**

Preserve this rejected tip and every inherited artifact. Freeze paired tests
before fixes in a new task worktree. Keep the five held test proposals unchanged
pending explicit approval.

1. **Execution provenance:** establish one independently pinned root/blob tree;
   reject conflicting supplied tool bytes before any launch. Validate all root
   canonicalization/independence and command-role relationships first. Retain
   the real tiny positive and separate-root old-output-copy counterexample.
   Either causally bind the historical executions or make the actual
   verifier-owned commands, roots, inputs, logs and outputs the evidence. Do
   not endorse historical root claims solely from log/content equality.
2. **Archive-to-inventory lineage:** retain content reconstruction and bind each
   inventory's actual source root to its own authenticated extraction. Freeze
   nonexistent, identical and aliased inventory-root negatives through the full
   current-schema boundary. Digest-only helper tests cannot close this item.
3. **Replay lifetime:** pass only deliberate environment overrides or protect
   fresh ownership fields after the merge. Add cleanup for interrupt and
   enclosing timeout/termination, plus one explicit aggregate deadline that
   covers the caller contract. Test ready detached children under direct and
   nested success, nonzero, local timeout, SIGINT, SIGTERM, outer `timeout`,
   inherited pipes and large streams; keep the unrelated sentinel. Do not
   weaken original budgets or marker assertions.
4. **Admitted grammar:** freeze all eighteen old negatives and fifteen new rows
   in section 4 plus legal neighbors. Give each admitted metadata/stanza/action
   constructor complete arity/type/singleton/nesting checks, or reject it as
   unsupported. Keep producer and checker independent and compare with tiny
   Dune rule oracles. Do not expand this into a general Dune interpreter.
5. **Immutable context facts:** expand from a separate immutable local-fact map;
   preserve originating file/span/include occurrence and source order. Cover
   forward and reverse chains, mixed local/include effects and multibyte
   prefixes. Use UTF-8 byte positions throughout. Keep missing, moved,
   duplicated and mislocated fact refusals.
6. **Review and held dependencies:** add a focused target for these real paired
   boundaries, rerun every non-held focused target, then obtain fresh immutable
   Astra review. The five held approvals and stale production artifacts remain
   separate. Only a clear bounded review can precede a controller-scheduled
   production qualification request; no R7a24 gate is authorized by this report
   to alter the locked languages, accepted shared checker, or migration ledger.

The first next useful check is a tiny current-schema root/inventory receipt
control that proves refusal occurs before its launch counter changes. R7a23
is not ready for integration or artifact qualification.
