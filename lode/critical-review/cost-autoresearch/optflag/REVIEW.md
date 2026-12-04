verdict: REVISE
# Independent review of the language-family optimization flags
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## scope

Reviewed branch `family/cost-optflag`, HEAD `9664effc2`, against
`1d59af588`. Ran `git log --oneline 1d59af588..HEAD` and
`git diff 1d59af588..HEAD`, and read the affected backend, four command
dispatchers, CABOL argument parser, optimization-level implementation,
source-map writer/validator path, tests, USAGE, and the campaign PLAN.
The seven commits are:

```text
9664effc2 pascard: re-pin the Pascard interface digest after the backend gained the optimization request
343ae5709 usage: -O LEVEL and --no-optimize on the four language compilers
7e59e7687 cardalog: -O LEVEL and --no-optimize on compile
0c2f2fb98 karda: -O LEVEL and --no-optimize on compile
0e25d5f07 adabasic: -O LEVEL and --no-optimize on compile
0bd9ad99d pascard: -O LEVEL and --no-optimize on compile
2c16bed19 backend: scoped explicit optimization request and shared -O/--no-optimize flag parsing
```

Used the supplied built executables and base binaries. No dune, lake,
build, source-client compilation, commit, push, or worktree code edit was
performed. This dossier is the only worktree addition. All probes and
their outputs are under the requested scratch directory.

The following variables make the commands below reproducible:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-cost-optflag
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/optflag-probes
B=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
```

`$P/binaries.json` records SHA-256 hashes and exact paths of all ten
binaries. CABOL's current executable is `$R/_build/default/src/cabol.exe`;
the other four are `$R/_build/default/src/<language>/<language>_main.exe`.

## findings with severity and exact required changes

### F1 — high, required: same-domain threads corrupt the request and can leak it

Locations: `src/backend/backend_config.ml:56`, `:64`, `:69`–`:76`;
`src/backend/compile.ml:372`–`:383`, `:576`–`:582`;
`src/backend/compile.mli:37`.

**Ruling: must change.** Domain-local storage separates domains, but does
not separate OCaml systhreads running on one domain. The public backend
already promises thread/domain safety. The compiler-state lock surrounds
the compile body, not the lifetime of the request scope. It therefore
does not protect a thread's requested level from another thread's scope.

I loaded the actual built `Backend_config.cmo` and optimization-level
module into the OCaml interpreter, without rebuilding or replacing their
implementations. `$P/scope.ml` synchronizes two threads with a condition
variable, so this is deterministic, not a timing-dependent stress test:

```sh
cd "$R"
ocaml -I +threads unix.cma threads.cma \
  -I _build/default/src/common/.cabol_common.objs/byte \
  -I _build/default/src/backend/.cabol_backend.objs/byte \
  _build/default/src/common/.cabol_common.objs/byte/cabol_common__Optimization_level.cmo \
  _build/default/src/backend/.cabol_backend.objs/byte/cabol_backend__Backend_config.cmo \
  "$P/scope.ml"
```

Exit 0; exact probe stdout:

```text
initial=None
outer=O0
nested=O3
after_nested=O0
after_exception=O0
outer_applied_after_unused_nested=false
child_domain_initial=None
child_domain_scoped=O2
parent_after_domain=O0
after_normal_return=None
after_outer_exception=None
main_O0_while_worker_O3=O3
main_after_scope_before_worker_exit=None
leaked_after_both_threads_exit=O0
```

The interpreter also emitted its deprecated automatic Unix include-path
alert; it did not prevent execution. In the last three lines, the main
thread's O0 scope observes O3. The main thread then restores None, and
the worker restores the O0 value it saved on entry. A later unscoped
`compile_from_cps` on that domain will read this stale O0 at line 372,
override its own config, and suppress its normal BE-OPT-FORCE policy.

Sequential success, exceptions from the callback, and nested level
restoration work. Separate domains start at None and remain isolated.
However, `applied_key` is never restored even for sequential nesting:
an outer scope marked applied becomes false after an unused inner scope.
It can incorrectly produce the outer CLI's "was not applied" warning.

The comments document routing convenience, not a strong reason to add
ambient mutable state to the library. There is no documented thread
restriction. This is insufficient under the repository's global-state
rule, especially with an existing thread-safety contract.

**Required change:** remove both DLS keys. Add an optional explicit
requested-level argument to `Compile.compile_from_cps`, absent by
default, and pass it through the compile routes used by the four CLIs.
Use this argument for both CPS and UPLC optimization and to bypass
BE-OPT-FORCE only when explicitly present. Track whether a route consumed
the option in a call-local result if the warning is retained. Add
regressions for successive compiles, exception/nested use, and overlapping
same-domain threads. Existing callers that omit the argument must keep
their existing config and force-raise behavior.

### F2 — high, required: stripping ignores the command grammar and consumes filenames

Location: `src/backend/backend_config.ml:82`–`:100`, applied before each
language's own argument parser. PasCard already has a flag-position rule
at `src/pascard/pascard_main.ml:581`–`:597`; the new stripper defeats it.

An exact `-O` or `--no-optimize` token can be a value of another option.
The stripper treats it as an optimization option anyway. This violates
the no-option/no-change contract for previously accepted commands.

Reproducer after `python3 "$P/flags_maps.py" flags`:

```sh
cd "$P/flags/pascard"
"$B/pascard" compile --family-diagnostic --source -O \
  --out public.uplc --compact-out public.compact --map public.map \
  --fingerprint public.fp --blueprint public.bp
"$R/_build/default/src/pascard/pascard_main.exe" compile \
  --family-diagnostic --source -O \
  --out public.uplc --compact-out public.compact --map public.map \
  --fingerprint public.fp --blueprint public.bp
```

`-O` is a copy of the locked source, created only in the scratch directory.
Base: exit 0, empty stdout/stderr. New: exit 2, empty stdout and exactly:

```text
pascard compile: Invalid optimization level: --out (valid: 0-3)
```

AdaBasic and Karda give the same base-success/new-error result, with their
own tool prefixes. CardaLog also reproduces with
`examples/family/contracts/FC01-vesting/cardalog/port.clog` copied to
`$P/flags/cardalog-public/-O`: base exits 0 with empty streams; new exits 2
with `cardalog compile: Invalid optimization level: --out (valid: 0-3)`.
Those results are in `$P/cardalog-filename.json`.

There is also a legacy output-path regression:

```sh
cd "$P/flags/pascard"
"$B/pascard" compile "$R/test/family/locked_fc01/family_vesting_claim.pascard" -o --no-optimize
"$R/_build/default/src/pascard/pascard_main.exe" compile "$R/test/family/locked_fc01/family_vesting_claim.pascard" -o --no-optimize
```

Base writes the requested file and exits 0. New exits 1 with exactly
`pascard compile: -o requires an argument`. AdaBasic and CardaLog reproduce
this too. With output filename `-O`, their new diagnostic instead is
`<language> compile: option '-O' needs an argument`. Karda's legacy parser
already refuses these output names, so that particular case is not a new
Karda acceptance regression.

**Required change:** recognize optimization options only at flag
positions in each command's grammar. Parse them in the existing parsers,
or make the shared extractor consume each route's value-taking options
and their values intact before considering `-O`/`--no-optimize`. Preserve
existing handling of positional files and `--`; do not introduce a
catch-all token scan. Add CLI regressions for `--source -O`, `-o -O`,
`-o --no-optimize`, and optimization flags before/after other options.

### F3 — medium, required: error exit statuses do not match CABOL

Locations: `src/backend/backend_config.ml:92`, `:106`–`:110`;
`src/pascard/pascard_main.ml:763`, `src/adabasic/adabasic_main.ml:1091`,
`src/karda/karda_main.ml:1345`, `src/cardalog/cardalog_main.ml:924`;
the four `test_optflag_cli.ml` files at lines 87–96.

Commands used the locked source and `compile SOURCE -o OUTPUT`, with
`-O`, `-O xyz`, `-O 4`, or `-O 9` appended. Public-profile cases used all
five output flags and `--source`. `$P/flags.json` contains the full streams.

| Input | CABOL exit | Four new legacy routes | Four new public profiles |
|---|---:|---:|---:|
| Missing `-O` value | 2 | 1 | 2 |
| Invalid value `9` (legacy also tested with `xyz` and `4`) | 1 | 1 | 2 |

CABOL's missing-value diagnostic starts with the exact line:

```text
/Users/angerman/Projects/zw3rk/cabol-cost-optflag/_build/default/src/cabol.exe: option '-O' needs an argument.
```

It then prints usage. The new PasCard legacy diagnostic is exactly
`pascard compile: option '-O' needs an argument`, exit 1. Invalid numeric
and nonnumeric values preserve CABOL's diagnostic body, for example
`Invalid optimization level: xyz (valid: 0-3)`, but use the language/command
prefix. Public invalid levels exit 2; USAGE documents that difference.
Documentation does not satisfy the requested CABOL exit-code parity.

**Required change:** distinguish missing-value errors from invalid-level
errors. Return 2 for a missing level and 1 for an invalid level on every
new compile entry point, including public profiles and AdaBasic aliases.
Retain CABOL's diagnostic bodies with the appropriate tool prefix and
update USAGE's public-profile exit-code statement. Assert these exact
statuses in the tests instead of merely asserting nonzero.

### Inherited observations — not additional required changes for this CLI patch

The Karda locked fixture's source map has impossible original positions,
and PasCard's fixture map has only a program-header anchor. Both reproduce
with the supplied base compiler. Details below prevent the map check from
being reported as an unqualified pass. They do not establish a regression
introduced by these commits and do not expand this patch's required fixes.

## your runs

### Default equivalence and explicit O1

```sh
python3 "$P/probe.py" eq
```

The independently chosen sample includes every source under
`examples/family`, the locked fixture in each language, and 40 corpus units
per language spread evenly across the sorted CU range in
`examples/corpus-idiomatic/cardano-2026-08-29`. Each source was attempted
with base/default, new/default, and new/explicit O1: 798 compiler calls.
The script compares actual bytes, not reconstructed UPLC or author rows:
exit status, stdout, stderr, and every emitted file in the per-case output
directory. It clears the output directory between invocations. Full
source lists, statuses, stream digests, artifact digests and diagnostics
are in `$P/equivalence.json`.

| Language | Sources attempted | Base successes | Base/new default differences | Successful UPLC default/O1 differences |
|---|---:|---:|---:|---:|
| CABOL | 49 | 43 | 0 | 0 |
| PasCard | 53 | 44 | 0 | 0 |
| AdaBasic | 54 | 22 | 0 | 0 |
| Karda | 54 | 43 | 0 | 2 |
| CardaLog | 56 | 25 | 0 | 0 |

Rejected sources count as compared compile attempts, not successfully
emitted artifacts. The ordinary-path default sample passes. The broader
no-option guarantee fails on the option-value filenames in F2.

"Default equals -O 1" is true for the four locked routes and other O1
routes in this sample, not every route. Independently recompiled Karda's
two exceptions at default, O1 and O3; `$P/default-levels.json` records:

| Karda source | Default bytes | O1 bytes | O3 bytes | Default policy |
|---|---:|---:|---:|---|
| FC00-always-accept/karda/port.karda | 6,479 | 18,200 | 6,479 | Config sets O3 (`src/karda/surface.ml:1566`) |
| FC07-gift-simple/karda/port.karda | 24,424 | 70,739 | 24,424 | Residual without map forces O3 |

Default and explicit O3 bytes match in both rows. For FC07, default stderr
contains this exact diagnostic, absent with explicit O1/O3:

```text
info: [BE-OPT-FORCE] residual artifact without source map forces optimization O3 (requested O1): constant residuals fold only at O3+, and O3 rewrites bindings a source map refers to — mapped routes are exempt
```

The explicit O1 override correctly disables the raise. CardaLog's rejected
FC04 port also changes its optimizer-statistics stderr under explicit O1
(`CPS O3 optimizations: 5 substitutions, 0 constants folded, 0 field accesses, 0 array accesses`
becomes `CPS optimizations: 5 substitutions`); its exit 1 and absent output
are unchanged. Thus three sample rows differ across all streams under O1,
but only the two Karda rows differ in successfully emitted UPLC.

### Semantics matrices

```sh
python3 "$P/probe.py" wrappers
python3 "$P/probe.py" guards
```

The wrappers execute the current built binary with either no additional
arguments or appended `-O 0`, `-O 2`, `-O 3`. The driver invokes the supplied
`guard.py matrix --bindir ... --case ... --out ... --work ...`, followed by
`guard.py compare` against the independently generated default matrix.
It does not reuse the author's matrices.

Coverage: all four changed-language locked fixtures, and FC00, FC02 and
FC03 ports in each language. Every matrix has 16 measured cases and 1,640
evaluated rows: 118 per locked fixture, 92 per FC00, 103 per FC02, 97 per
FC03. This includes six purposes, declared positive/negative contexts,
13 malformed vesting shapes for each fixture, and the guard's bounded
field mutations. No case or evaluator row is excluded or an experiment
error. All four matrix commands exit 0.

All three compare commands exit 0 with exact stdout `[]` and stderr
`no flips`. There are no observed accept/reject flips or rejection-kind
changes, over 6,560 evaluated rows across the four levels.

The harness resolves sources relative to its snapshot. I compared the
actual source bytes with this worktree: all 16 are identical, recorded in
`$P/harness-source-equality.json`. Logs are `$P/guard-<level>.log` and
`$P/compare-<level>.log`; matrices and comparison JSON are alongside them.

### Source maps at O2 and O3

```sh
python3 "$P/flags_maps.py" maps
```

Compiled each locked fixture at both levels. PasCard, AdaBasic and Karda
use the public profile with `--map`; CardaLog uses its owning legacy route
with `--source-map` (its public profile rejects this fixture with
`CLOG-RESIDUAL-SC`, exit 2). Independently decoded every Base64-VLQ mapping
segment and checked generated line/column bounds, source/name indices,
and original coordinates against the actual fixture text.

| Language | O2 located segments | O3 located segments | Generated-bound errors | O3 original-coordinate result |
|---|---:|---:|---:|---|
| PasCard | 1,886 | 1,672 | 0 | All are 1:1, the program header |
| AdaBasic | 919 | 756 | 0 | All within source; validator/policy anchors |
| Karda | 740 | 613 | 0 | 426 segments point outside the 16-line source |
| CardaLog | 1,394 | 1,213 | 0 | All within source; context/clause anchors |

Karda O2 has 508 out-of-source original coordinates. The first O3 mapping
is zero-based generated `(0,0)`, source index 0, original `(98,2)`, named
`PROGRAM`: source line 99, column 3, while the file has only 16 lines.
Original positions reach zero-based line 102. The same base-compiler
public-profile compile produces first segment `[0,0,98,2,0]`.
`$P/base-karda-map.json` records its exact argv and result.

PasCard has one distinct original coordinate, `(0,0)`, for every segment,
including `ctx` and policy operations; the base map does too
(`$P/base-pascard-map.json`). It is bounded but is not precise name-to-source
provenance. I cannot affirm plausible specific source positions for every
named mapping in either of these two maps.

The backend does generate maps from the final optimized UPLC and optimized
CPS (`src/backend/compile.ml:209`–`:243`, `:512`–`:524`). Its generated-text
validation is real. However, `Source_map_v3_reader.validate_generated_text`
(`src/backend/source_map_v3_reader.ml:491`) validates generated coordinates;
it does not compare original coordinates with source-file contents.
Regeneration/validation therefore does not prove the stronger source-origin
claim. Evidence: `$P/maps.json`, `$P/map-decoded-<language>-<level>.json`, and
the actual emitted files under `$P/maps/`.

### Flag behavior and added tests

```sh
python3 "$P/flags_maps.py" flags
```

Independently verified direct O0/O3 outputs against repeated and combined
flags; `$P/precedence.json` reports `precedence_matches: true` for all five
languages. Last `-O` wins. An explicit `-O` wins over `--no-optimize` in
either order, matching CABOL. `-O O2` is accepted. Missing, nonnumeric,
negative and out-of-range levels fail; status mismatches are F3.

O2 before the source, between the source and `-o`, and after output flags
produces identical UPLC in each language. Before the `compile` command,
CABOL accepts it and the four languages reject it as an unknown command;
their documented grammar is compile-scoped. A basename starting with
`-O` is handled normally through `./-Original.<suffix>`; bare
`-Original.<suffix>` is rejected as an option by both the pre-existing
grammars and CABOL. Exact flag tokens used as values are the F2 regression.

`check`, `eval`, `cost`, and `plan` do not receive the new request wrapper.
With `-O 9`, base/new statuses and streams match for these commands except
PasCard/AdaBasic unknown-`plan` usage text, which now advertises the new
compile flags. `$P/noncompile-comparison.json` contains these comparisons.
AdaBasic `program compile` successfully changes fixture output under O3.
The contract aliases reject malformed/incomplete invocations normally and
recognize invalid optimization levels; deployment-policy arguments were
not completed for an end-to-end contract-alias compile.

Ran the four existing built test executables directly, in separate scratch
working directories, with `OUNIT_RUNNER=sequential`, `TMPDIR` pointing
there, and `<LANG>_OPTFLAG_CLI`/`<LANG>_OPTFLAG_SRC` set to the current
binary and locked fixture. Example exact invocation pattern:

```sh
cd "$P/tests/pascard"
OUNIT_RUNNER=sequential TMPDIR="$P/tests/pascard" \
PASCARD_OPTFLAG_CLI="$R/_build/default/src/pascard/pascard_main.exe" \
PASCARD_OPTFLAG_SRC="$R/test/family/locked_fc01/family_vesting_claim.pascard" \
"$R/_build/default/test/pascard/test_optflag_cli.exe"
```

PasCard, AdaBasic, Karda and CardaLog each exit 0 with four tests and `OK`:
16/16 pass. Full output is in `$P/tests.json` and `$P/tests/<language>/run.log`.

All four source tests pin the fixture's default by comparing with explicit
O1, not by a digest literal (lines 71–74). O0/O3 inequality and shorter O3
output discriminate against simply ignoring the option. O0/no-opt equality
and one precedence order are covered. They are useful fixture-route tests,
but do not prove historical byte preservation, non-O1 defaults, every
compile route, argument-value preservation, or scope isolation. Their
invalid-level assertions only require nonzero, so they miss F3. The tests'
default claim must remain limited to the route they actually exercise.

### Re-pinned PasCard interface

Read metadata with `ocamlobjinfo` on the three installed CMIs; no installed
API test was run because it compiles source clients. `$P/interfaces.log`
contains the complete output. The relevant exact rows are:

```text
c76688d4c581688a59826eff68d8c891 Cabol_pascard__Pascard
2af03c752154ae8e7e97bf30f1e8134e Cabol_backend__Backend_config
77f7a63cb2e899029c2c8a7863181972 Cabol_pascard__Lower
24c801bb1e880035ed297c678475e207 Cabol_pascard__Surface_bridge
```

The new pin matches the actual installed Pascard self CRC. Its CMI directly
imports Backend_config, used in public optional config arguments
(`src/pascard/pascard.mli:717`, `:736`), whose interface gained the request
and parsing functions. The Pascard, Lower and Surface_bridge public
interface sources have no diff in this range, and the latter two CRCs still
match their unchanged pins. This supports the stated dependency/interface
cause, not a changed Pascard public signature. I did not reconstruct the
old CMI or independently regenerate its old self CRC.

### Three measurement rows

```sh
python3 "$P/probe.py" measures
```

The driver runs the read-only `measure.py` with `--bindir` pointing to the
reviewer's level wrappers and `--case locked-fc01-<language>`. All three
commands exit 0. On the accepting `vesting_claim` context:

| Language/level | CPU | Memory | Witness bytes | Author row comparison |
|---|---:|---:|---:|---|
| PasCard O3 | 45,880,042 | 160,339 | 1,602 | Exact match |
| Karda O2 | 25,062,300 | 77,650 | 635 | Exact match |
| CardaLog O0 | 41,208,743 | 153,870 | 1,307 | Exact match |

All accept. The two rejecting contexts per fixture also retain their
verdicts; CPU/memory are null for those rejected evaluations. Compared raw
metrics against the author's `optflag/cost-3.json`, `cost-2.json` and
`cost-0.json`, without importing their compiled artifacts. Outputs are
`$P/measurement-comparison.json`, `measure-<language>-<level>.json` and logs.
The actual evaluator reports `pluc version 0.2.0`; the protocol-parameter
SHA-256 is `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

## what you did not check

- No rebuild, full Dune suites, Lake/Blaster proofs, deployment, installed
  source-client compilation, or live-chain qualification, as instructed.
- No LSP or batch-driver execution. The scope reproducer exercises the
  actual built backend configuration module; the later-compile consequence
  follows from the actual `compile_from_cps` read/override code. I did not
  launch full frontend compiles concurrently inside one OCaml process.
- No exhaustive corpus equivalence, successful compilation of every sampled
  source, or universal semantic proof. Rejected corpus units retain their
  original rejection in the default comparison. The guard covers its listed
  contexts and bounded mutations, not all possible Data values.
- No complete valid-policy invocation of AdaBasic's contract aliases.
- No correctness proof of every original map location or old-CMI rebuild.
  Generated map bounds were checked exhaustively for the eight emitted
  fixture maps; the inherited source-origin limitations are stated above.
