REJECT. R7a15 is not accepted for integration as CardaLog foundation evidence.

The sealed physical census is intact and the read-only validator passes. The
candidate fixes several exact R7a14 witnesses. It still accepts Dune source
that installed Dune rejects, emits incorrect byte spans for a valid Unicode
comment, and misses copy-target conflicts. Its checker repeats the producer's
faulty semantic rules. Support-closure audit, regression coverage, complete
reproduction and timeout cleanup also remain incomplete. None of these findings
requires changing the locked language surface or the 171-row denominator.

Reviewed candidate: `/tmp/cabol-cardalog-stage0-r7a15`, branch
`family/cardalog-stage0-r7a15`, immutable seal
`4fbd934185afa0851c2d652f8ff3f6a07a9f5f7d`, from base
`37d8a1d748dc17f00cab93b4a67bd857a9c39d9f`. The complete reviewed chain is:

```text
7067bba943d38e27bbb7977c4b3959157a38e0b5  semantic red controls
5cb5b3f2dc420e81cb12b8bad20165800d78a107  source boundaries
6db7a8d006b99dcd7abd132f78627b43d3494832  certificate identities
acd61e83e6edb971d6d76d67a03f5fbbac196498  mode forms/copy collisions
3ffb9d0eff13ca0626e90f95b642bac74981de06  reproduction lineage
48080cea4203738b54dacea410d8aa46a0138d6b  seal lineage
946808bf63f5a5d7a1e0402ec9cad588bed290f8  opt-in timing instrumentation
9fee2d4844289bba1ade6258fa9f3e5af9d30f3e  budget red controls
0a563830bec7424b2c38e3207390fe57ed263147  phase budgets
4fbd934185afa0851c2d652f8ff3f6a07a9f5f7d  regenerated evidence seal
```

Source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e` in the
controller repository. This review follows the supplied global/project agent
rules, locked five-language goal and Stage 0 work order, shared OCaml
host-evidence foundation design, accepted R7a13 contextual-template correction,
and full R7a14 rejection. No applicable `CONTEXT.md` was found. This decision
cannot accept shared C–F, R7b/R7c, or Stage 0.

Candidate references below are relative to its worktree. Raw source controls,
actual producer certificates, checker reconstruction, command vectors, complete
stdout/stderr, copied measurement logs and hash audits are retained in
`/tmp/cardalog-r7a15-astra-review` (`$E`). These controls use the actual producer
script in isolated scratch roots and `compare_dune_certificate`, not synthetic
expected dictionaries. Installed-Dune observations use Dune 3.18.2, language
3.0, `--no-config --cache=disabled -j 1`, and individual 10-second bounds.

**1. P1 — Action and dependency grammar still accepts invalid contexts.**

Each source below produces a certificate, independently reconstructs according
to the candidate checker, and passes its real certificate comparison. Installed
Dune rejects each with exit 1:

| Source fragment in a test named `smoke` | Dune diagnostic |
|---|---|
| `(action (setenv (echo %{test}) Y (echo done)))` | Unexpected list |
| `(action (setenv X (echo %{test}) (echo done)))` | Unexpected list |
| `(action (progn literal (echo %{test})))` | Unknown constructor literal |
| `(action (echo %{test}) (echo done))` | Too many arguments for action |
| `(deps (garbage input.txt))` with `(action (echo %{test}))` | Unexpected list |

`dune_parse.py:216–277` uses the same walker for scalar arguments and nested
actions. It permits a literal where an action is required and recursively
accepts an action where `setenv` requires an atom. `_collect_templates` explicitly
walks every child of a multi-child `action` instead of rejecting its arity.
Literal dependency forms receive no grammar validation. The checker repeats
these rules at `dune_checker.py:228–277`. The action tree is still not retained
as the accepted design required; only template paths and the stanza hash are.

The exact R7a14 unknown-constructor, extra-`setenv`-argument and nested-`run`
controls now refuse, as do duplicate `name`, `action` and `deps`. Valid
`setenv INPUT %{dep:input.txt} (echo %{test})` passes and actual Dune prints
`smoke.exe`. Those fixes do not establish complete admission of the supported
shapes. Validate the complete bounded action/dependency grammar, with distinct
scalar and action positions, or refuse unsupported forms before emitting facts.

Evidence: `$E/{setenv-name-action,setenv-value-action,progn-literal,action-extra,deps-unknown}/result.json`.

**2. P1 — Compound modes are still interpreted as a list of mode names.**

The corrected `(modes (byte exe))` control binds `.bc`, matching actual Dune.
Simple `byte` and `native` also match `.bc` and `.exe`; quoted `"byte"` refuses.
However, all three malformed forms below are accepted by both producer and
checker and by the actual certificate comparison:

```lisp
(modes (native byte))
(modes (byte))
(modes (byte exe bogus))
```

Installed Dune rejects each. `dune_parse.py:325–339` and
`dune_checker.py:311–323` flatten the compound form and inspect only its first
member. They never establish the arity or meaning of the remaining members.
For example, `(byte exe)` is a structured mode form; accepting it does not
justify accepting every list beginning with `byte`. Implement the supported
constructors exactly or refuse all unqualified compounds. Keep the `.bc` versus
`.exe` mutation pair and add these complete-form controls.

Evidence: `$E/{nested-byte,byte,native,quoted-mode,invalid-native-byte,invalid-mode-singleton,invalid-mode-length}/result.json`.

**3. P1 — Valid UTF-8 comments still corrupt the claimed byte coordinate system.**

This valid source is accepted by Dune, which prints `smoke.exe`:

```lisp
(test (name smoke) ;é
 (modules smoke) (action (echo %{test})))
```

Both production paths record `[55,62]` for `%{test}`. Slicing the source bytes
at those offsets yields `{test})`; the real token starts at byte 54. Their
certificate comparison accepts the false span. This is a source-derived
witness, not a changed JSON span.

The comment erasers replace each UTF-8 byte with an ASCII space, increasing the
number of decoded characters in a non-ASCII comment. The parser measures
characters in that erased text, but `_absolute_template_coordinates` converts
those offsets using the original text (`dune_parse.py:61–87,140–151`;
`dune_checker.py:59–102,159–169`). Both implementations make the same mistake.
Keep byte offsets through lexing or retain a mapping from the exact parsed text
to source bytes. The checker must independently prove the direct slice.

The original UTF-8 string control now passes. All 46 sealed pinned template
spans directly slice to the correct tokens. Two equal-shape test stanzas now
produce distinct absolute spans, stanza IDs and obligation IDs. These are real
fixes, but they do not cover Unicode comments.

Evidence: `$E/unicode-comment/result.json`, `$E/unicode-string/result.json`,
`$E/two-obligations/result.json`, `$E/audit.json`.

The checker no longer imports producer semantic helpers: only `PIN` remains
imported from `support_manifest`. That improves the module boundary. It does
not satisfy semantic independence by itself. The lexer, span conversion,
action walker and mode reconstruction repeat the same algorithms and accept
the same counterexamples above. Their agreement is not an independent oracle.

**4. P2 — Copy conflict detection covers only another copy record.**

Two identical `copy_files#` rules now refuse in both paths, matching Dune.
Two other conflicts still produce accepted certificates:

- A `copy_files# ../family/family_frozen_data.ml` rule when
  `test/cardalog/family_frozen_data.ml` already exists as physical source.
- The same copy rule alongside an ordinary rule with
  `(target family_frozen_data.ml)`.

Installed `dune rules` rejects both with `Multiple rules generated for
_build/default/test/cardalog/family_frozen_data.ml`, naming the competing
source file or rule. The control uses the actual pinned copy-source bytes.
`dune_ownership.py:172–174` and the checker compare only previously emitted copy
units. They do not construct the complete destination-target producer set.
Reject collisions with source files and other admitted producers; unsupported
producer forms must block the affected claim.

The sealed copy records now carry the correct three owning test stanzas for
each of the two modules, with source Dune path/hash and selection/private facts.
The six ownership edges are an improvement over R7a14. `compilation_group` still
names the destination directory, and origin `stanza_id` remains null; the exact
recipe is recoverable through its Dune hash and absolute span. These records do
not establish generated-byte or export claims. Their generated-byte obligations
remain appropriate.

Evidence: `$E/{duplicate-copy,physical-copy-conflict,rule-copy-conflict}/result.json`.

**5. P2 — Required support blobs are authenticated, but ancestor closure is not audited.**

All six listed support records now come from actual pinned Git tree/blob reads.
I independently checked every blob ID, SHA-256 and byte length. Denying the
required `family_frozen_data.ml` blob causes both producer and checker to fail.
The language is read from pinned `dune-project`, and the installed executable
reports 3.18.2. R7a14's constant-success authentication defect is fixed for
these inputs.

The claimed `configuration_closure` and `configuration_audit` still consist
only of fixed paths `dune` and `dune-project`
(`support_manifest.py:11–18,97–101`; `dune_checker.py:541–548,590–594`). The
pinned tree also contains `src/dune` and `test/dune`. The former explicitly
contains `(include_subdirs no)`. Neither path is read by the checker or enrolled
as support, nor is there an audit proving which ancestor fields affect the
selected directories and which do not. Recorded Git command tracing confirms
this omission. Hashing the root `env` file is not the required ancestor audit.

Authenticate and inspect the actual ancestor configuration chain, distinguishing
governing configuration from unrelated ancestor test stanzas. Do not turn those
unrelated stanzas into CardaLog owners or change the physical denominator.

Verified omitted inputs at the authority pin:

| Path | SHA-256 | Bytes |
|---|---|---:|
| `src/dune` | `65249153d5af5bd9e7fea4d5a6c1cbb9decd559108dcda2ef59d9033d165b062` | 1,292 |
| `test/dune` | `aaa18c45460dea0cec31e6a00898bb740dfae75053dc6a8bf4b2e88f39b880a3` | 10,116 |

Evidence: `$E/audit.json` and `$E/pre-report-state.json`.

**6. P2 — The phase budgets are measured, but timeout cleanup is incomplete.**

The timing instrumentation is default-off and was committed before the budget
fix. Its unit controls pass. The successful measured attack log records:

| Phase | Seconds |
|---|---:|
| Report read and JSON decode | 1.305 |
| Construct five mutants | 31.871 |
| Serialize five mutants | 57.499 |
| Five validator subprocesses | 137.988 |
| Cleanup/bookkeeping | 0.012 |
| Total attack gate | 228.698 |

The earlier validator log records 41.86 seconds; the TDD probe log records
0.19 seconds. These support separate budgets of 120/300/60 seconds and more
than the old 180-second outer test budget. The new outer budget is finite at
420 seconds. The initial full-check timeout and separate 300.15-second failed
attack run remain failures/inconclusive timing observations. No host-load or
warm-state evidence makes these runs a controlled speed comparison. No speedup
is claimed or needed: the change gives measured work enough time.

The semantic attacks retain their 45-second individual bounds and reject a
successful or timed-out mutant. The budget unit tests confirm status 124 and a
phase diagnostic on timeout, and preserve a nonzero child status. However,
`test_foundation.py:26` uses `subprocess.run(..., timeout=...)`, which kills only
the direct child. A tiny control passed through the real `run_phase` timed out
a parent at 0.2 seconds; its child subsequently wrote a marker at 0.8 seconds.
All probe processes had their own finite lifetimes. The harness returned 124
while its descendant kept running. Attack/validator subprocess trees can follow
this path if the enclosing phase expires. Bound and reap the complete owned
process group; test child cleanup with actual processes, alongside the existing
nonzero and diagnostic controls. Do not signal unrelated processes.

The controller-supplied post-budget log shows successful validation, both sets
of five semantic refusals, TDD and reproduction. It does not contain the claimed
332-second aggregate timing or a machine exit receipt. I did not repeat that
full gate. The current read-only validator independently passes in 21.608
seconds; this timing is not compared as an optimization result.

Measurement provenance retained in `$E/measurement-logs.json` includes:

| Original `/tmp/` log basename | SHA-256 |
|---|---|
| `cardalog-stage0-r7a15-r7a4-instrumented.log` | `f20e9bc9d3849ff29f3d54e81c6252c8152284235ed3efa515fdba0bb704bc7b` |
| `cardalog-stage0-r7a15-post-budget-check.log` | `150753a24b0c1a4739536a43f6843c69c9a4123dcb4f5d2aaea0faf50cf58efc` |
| `cardalog-stage0-r7a15-post-seal-validator.log` | `ae8aa9a5953c1667ba91e6b10626dc0493e5d8a3bdd8be84a3967c4d0ece148d` |

The receipt does not bind these measurements or their commands/hashes. This
report preserves the observed measurements and provenance. The new timing and
budget tests are not invoked by `make check`; I ran them separately.

**7. P2 — Current lineage is repaired; complete clean reproduction and regression gates are not.**

All 18 seal hashes and all seven receipt artifact hashes match. Seal, receipt
and reproduction now bind tool commit
`0a563830bec7424b2c38e3207390fe57ed263147`, immediately preceding the evidence-only
seal. The Dune certificate hash is
`857311b2710423755fd4ab0517f267bba22e4d16ad5375675ca92d679a2bd389`; the seal hash is
`80ce66553d8cd3fd36b2cfbf7827df68e1507b7487bce38d8d217f9ec5e67f7a`.
No stale R7a13 implementation is presented as the current green commit.

`reproduce_foundation.py:3–10` still reproduces only the pinned Git archive and
analyzer inventory. It does not regenerate the Dune certificate, foundation or
seal twice in clean outputs. `semantic_report_sha256` hashes the existing
report, and `commands` is a static list. Matching the two recorded archives and
inventories does not meet R7a14's required complete clean double reproduction.
The immutable validator also does not validate the receipt/reproduction
lineage fields. Keep archive/inventory reproduction as its precise established
claim; add the complete clean generation/check comparison before acceptance.

Regression targets are not all green:

- `make -j1 r7a15-focused r7a14-focused r7a13-focused r7a12-focused` exits 2
  after R7a15 passes: `r7a14_red_tests.py:36` fails its exact template-record
  assertion. R7a13/R7a12 pass when invoked separately.
- R7a8 and R7a9 scripts exit 1 because `write-file` is newly refused in their
  valid controls. R7a6/R7a7/R7a10/R7a11 pass.

These failures were absent from the claimed full-check path because that target
does not run these focused gates. The R7a14 failure includes an expected wire
shape that predates the new coordinate fields. Repair it while preserving its
semantic assertions. For R7a8/R7a9, preserve their lexical/ownership controls;
either retain the supported behavior or document and test a justified bounded
refusal without turning a broken implementation into the expected result.

**8. Verified preservation, boundaries, commands and decision.**

Direct independent Git selection and byte comparison reproduce 171 physical
rows and the unchanged path hash
`1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.
The actual validator independently rebuilds the host inventory and reports:

| Physical rows | Hosts | Applications | Patterns | Binders | Forms | Modules | Declarations |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 171 | 124 | 36,198 | 42,402 | 22,925 | 15,648 | 315 | 2,903 |

The sidecar retains 25 test and 21 dependency occurrences, two copied modules,
four generated-executable context obligations, two copy-byte obligations, two
installed-client obligations and the shared C–F blocker. Dependency edges still
carry `ownership: false`; qualification remains partial. No export, compiled
artifact, installed-client or shared-C–F acceptance follows from these facts.

The exact production validator Dune block accepts the unchanged certificate
and rejects a v2 downgrade, removed obligations, duplicated obligations, an
unknown obligation ID and an unknown top-level field. The old unquoted
backslash/template case now explicitly refuses, while quoted percent escapes
remain literal and actual Dune prints their text. These R7a14 fixes are
verified and should be preserved.

Exact review commands and outcomes (Python bytecode writes disabled):

| Command | Bound | Outcome |
|---|---:|---|
| `python3 -B $E/controls.py` | `timeout --kill-after=5s 180` | Exit 0; 28 isolated source controls, with per-control actual results retained |
| `python3 -B $E/audit.py` | `timeout --kill-after=5s 120` | Exit 0; physical/support/seal audit and six actual validator-boundary controls |
| `make -j1 r7a15-focused r7a14-focused r7a13-focused r7a12-focused` | Python subprocess 60s | Exit 2 at R7a14, after R7a15 PASS |
| `python3 -B r7a{13,12,11,10,9,8,7,6}_red_tests.py`, each separately | 60s each | R7a8/R7a9 exit 1; others exit 0 |
| `python3 -B test_harness_budgets.py` | 20s | Exit 0 |
| `python3 -B test_r7a4_instrumentation.py` | 20s | Exit 0 |
| `python3 -B validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol` | 120s | Exit 0, 21.608s, exact counts above |
| `git diff --check 37d8a1d..4fbd934` | 10s | Exit 0 |
| Actual `run_phase` with bounded parent/child processes | 0.2s phase; children ≤3s | Status 124 and diagnostic; child survived |

The focused-driver logs are `$E/focused.json`, `$E/legacy-focused.json` and
`$E/validator.json`; timeout evidence is `$E/timeout-cleanup.json` with its exact
small source files. Dune builds were only alias actions that echo values; no
repository/frontend/corpus, Lean, Blaster or full 332-second campaign gate was
run. No coherent full-artifact downgrade mutation or full clean double
regeneration was run; the actual Dune boundary witnesses are sufficient for
this rejection. The smallest next useful checks are paired source controls for
findings 1–5, actual timeout-tree cleanup, then all focused gates and complete
sealed reproduction under controller scheduling.

The older OCaml-focused scripts unexpectedly rewrote four tracked `.cmi/.cmo`
intermediates while compiling fixture executables into scratch. The before/after
hash audit caught this. Their probe versions were preserved under
`$E/incidental-ocaml-products`; only those four files were restored from sealed
Git bytes after checking those bytes against the recorded pre-review hashes.
All 277 candidate files now match their original hashes, candidate HEAD is
unchanged, and its worktree is clean. No candidate source or evidence was edited.

Controller branch is `integration/four-language-completion-20260908`; before
report writing its HEAD was `1d864afa43378d46c13449476f6a33a8b27d87f6`. The
pre-existing protected ledger modification remains at SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Only this
report is committed. No ledger staging, integration or push occurred.

No candidate commit is approved for cherry-pick as an accepted package.
Preserve the complete chain above as the reviewed rejected R7a15 candidate and
continue correction in its owning isolated worktree. There is no safe accepted
cherry-pick order to issue for this seal.
