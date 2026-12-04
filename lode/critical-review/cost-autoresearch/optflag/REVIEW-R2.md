verdict: REVISE
# Independent second review of the language-family optimization flags
reviewer: gpt-6.1-sol (codex CLI; second round); author: Claude Sonnet 5.5

## scope

Reviewed exactly `git diff e05cc64d0..HEAD` on `family/cost-optflag`, HEAD
`bad0f7f0ff2c6f40c94d0fce8f6689a7fbd7491b`: 158 files, six commits
`7ce067424`, `58d525d4f`, `5a87b4456`, `173baae8a`, `852d0f532`,
`bad0f7f0f`. Started with the backend, then PasCard, AdaBasic, Karda and
CardaLog. Read the round-1 dossier and the affected implementations,
interfaces, tests and USAGE. A read-only delegated agent, inheriting the
same gpt-6.1-sol session without a model override, checked the API pins and
author logs. The primary reviewer ran the probes and assessed the findings.

Used the supplied built executables and installed bytecode modules. No dune,
lake, build, installed-client compilation, commit or push. This dossier is
the only worktree change. The inherited source-map observations remain as
recorded in round 1; they are not reopened here.

Reproduction variables:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-cost-optflag
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/optflag-r2-probes
B=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
A=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/optflag/r2
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
```

Current compilers are `$R/_build/install/default/bin/{cabol,pascard,adabasic,karda,cardalog}`.
`$P/binaries.json` records their paths and SHA-256 hashes and those of the
base binaries. `$P/reviewed.diff` retains the exact reviewed diff.

## F1

**The ambient optimization-request defect is closed.** The two keys and
all four state-access/scope functions are removed from Backend_config.
`Compile.compile_from_cps ?requested_optimization` passes the argument into
the locked body. At `src/backend/compile.ml:372`, a present argument selects
both CPS and UPLC optimization and replaces BE-OPT-FORCE; absence preserves
the config and original map-less residual raise. The artifact stamps that
call's effective level. No new shared request or applied mark exists.

Searched the whole diff and `src`/`test` tree for DLS, request keys/accessors,
refs and mutable request/applied holders, and traced the remaining level
holders. CardaLog still has three **pre-existing** private DLS contexts at
`cardalog_public_private.ml:15`, `:70`, `:84`. They carry its old checked
program/output/default-config context. The new `requested_optimization`
argument is not stored in them and overrides their config level explicitly
at the backend. Karda's inherited DLS holds refusal mode, not a level;
CABOL's parser refs are local to argument parsing. These are not retained
instances of the removed request scope.

Replayed the round-1 condition-variable schedule against the actual installed
backend, adapted to its explicit API (not a replacement implementation):

```sh
python3 "$P/modules.py"
```

The driver uses `ocamlfind query` only to locate existing `.cma` files and
loads them into `ocaml`, with Unix/threads and the installed stub directory.
`thread-command.json` records the full argv/environment. Exit 0:

```text
default=O3 bytes=11500
main_O0_while_worker_O3=O0 bytes=26207
main_after_call_before_worker_exit=O3 bytes=11500
worker_O3=O3 bytes=11500
after_both_threads=O3 bytes=11500
child_domain_O2=O2 bytes=12233
after_child_domain=O3 bytes=11500
PASS
```

The built `test_requested_optimization.exe`, run from scratch with
`OUNIT_RUNNER=sequential`, also exits 0: 5/5 pass (`backend-test.log`).

**Its five tests are not five discriminating regressions against round 1.**
Literally, round-1 code lacks their new `_with` entry point. Under an
adaptation to the old scoped API, “levels differ” and “successive compiles”
would pass. “exception” throws `Failure "boom"` *after a successful compile*,
not inside a failing compiler; the old scope already restored on exceptions.
“nested” performs three sequential calls, not overlapping scopes, and would
pass too. The thread test's barrier precedes each compile/request scope;
it does not force two installed requests to overlap. It can detect an
interleaving, but does not guarantee failure of round 1. This is a test-quality
INFO, not evidence that the explicit backend fix is unsafe. The independent
probe and removal of ambient state support closure. Forwarding omissions
remain separately in F4/F5 below.

## routes

```sh
python3 "$P/probe.py" routes
```

Independently compiled one authentic source through every route in the
supplied table at default, O0/O1/O2/O3 and `--no-optimize`, then missing and
invalid levels: 128 invocations. Each success below wrote a fresh UPLC file.
`routes.json` records full argv, status, streams and full SHA-256 hashes;
these prefixes identify the emitted bytes:

| Route | O0 | O1 | O2 | O3 |
|---|---|---|---|---|
| PasCard legacy `-o` | b04d5ab726dc | 497e9ed8045c | c8390c4a7210 | a810010b5008 |
| PasCard `--source-map` | b04d5ab726dc | 497e9ed8045c | c8390c4a7210 | a810010b5008 |
| PasCard public `--source` | b04d5ab726dc | 497e9ed8045c | c8390c4a7210 | a810010b5008 |
| AdaBasic legacy `-o` | 5c32d6cf27e0 | 5c32d6cf27e0 | fae63c95fb16 | ee6473a9b57c |
| AdaBasic `--source-map` | 5c32d6cf27e0 | 5c32d6cf27e0 | fae63c95fb16 | ee6473a9b57c |
| AdaBasic `program compile` | 5c32d6cf27e0 | 5c32d6cf27e0 | fae63c95fb16 | ee6473a9b57c |
| AdaBasic public `--source` | 5c32d6cf27e0 | 5c32d6cf27e0 | fae63c95fb16 | ee6473a9b57c |
| AdaBasic `contract compile` | df6f10c82f64 | bd14b8a5ff11 | c60f941f3afe | 139f5c83225f |
| AdaBasic `compile-contract` | df6f10c82f64 | bd14b8a5ff11 | c60f941f3afe | 139f5c83225f |
| Karda legacy `-o` | 8a1bcba9e4da | 9fba8823d70a | 7a30864ece75 | bd4055f6c4aa |
| Karda `--map-output` | 8a1bcba9e4da | 9fba8823d70a | 7a30864ece75 | bd4055f6c4aa |
| Karda public `--source` | 53b85807d123 | d9b1601b9c98 | 9b575f931d81 | 007d694524dd |
| CardaLog legacy `-o` | 737a853c004d | c9d4092ae37e | 540286ad931f | 7b503f150cfa |
| CardaLog `--source-map` | 737a853c004d | c9d4092ae37e | 540286ad931f | 7b503f150cfa |
| CardaLog `--flagship fc01` | 737a853c004d | c9d4092ae37e | 540286ad931f | 7b503f150cfa |
| CardaLog public `--source` | 99a6737b70e8 | 99a6737b70e8 | ec44ed698358 | ce497082870c |

Every `--no-optimize` output equals O0. Defaults equal O1 for these selected
sources except CardaLog's public source, whose unchanged policy is O0.
Sources are the locked fixtures except the CardaLog public FC01 port and
AdaBasic's FC05 Claim source for the contract aliases. The latter include
valid beneficiary/deadline/minimum deployment arguments, not incomplete
parser probes.

AdaBasic's locked O0/O1 equality is legitimate. Loading the built canonical
module and invoking it directly returns effective O0/O1/O2/O3 respectively;
O0 and O1 yield equal text. O1's limited CPS substitutions do not alter this
fixture; stronger passes at O2/O3 do. See `api-seams.log`. CardaLog's public
O0/O1 equality also occurs with explicit forwarding through the typed family
fragment path; O2/O3 differ. Equality alone is not an ignored option.

PasCard/AdaBasic/Karda warnings compare the requested argument with the
returned artifact's `effective_optimization`; no ambient applied mark is
read. AdaBasic narrowing exposes a genuine missed path: all requested levels
still compile at O1 and warn for O0/O2/O3/no-opt (F4). Thus the listed-source
route table passes, but “every compile route passes it” is false.

CardaLog's converted CLI artifact record indeed has no effective-level field,
and its CLI has no warning check. I found no ignored level on the successful
CardaLog CLI sources exercised here. This record shape explains the absent
mechanism; it would not excuse silent ignoring. Its new library line-policy
siblings do ignore requests, proven separately in F5.

## F2

**The round-1 filename/option-value regressions are closed.**

```sh
python3 "$P/flags.py"
```

Replayed `--source -O`, `-o -O`, `-o --no-optimize`, flags before/between/after
other arguments, and a token after `--`, using the base and new compilers in
the same scratch working directory, clearing outputs between calls.
`flags.json` records statuses, streams and file SHA-256 hashes.

All four public profiles accept the source file named `-O` exactly as the
base does, and write byte-identical artifacts. PasCard/AdaBasic/CardaLog
preserve both flag-like output names, status 0 and output bytes. Karda retains
its base rejection, status 1 with the same diagnostic. All four retain their
base rejection of the tested `--` command, including exact streams; the
extractor leaves the following `-O` intact rather than treating it as a
missing optimization value. This does not claim the underlying CLIs gained
an end-of-options grammar.

O2 before the source, between source and `-o`, and after the output produces
the same bytes in each language. Six additional command lines per compiler
were used: a route-inappropriate/retired value-option spelling followed by
`-O`, repeated `-O 3 -O 0`, public trailing `-O`, glued `-O3`, and
`--no-optimize` with `-O 2` in both orders. Repetition selects O0; both mixed
orders select O2. Glued `-O3` retains the base unknown-option rejection.
Trailing public `-O` exits 2. Inappropriate/retired options are base rejections,
not previously accepted file-value commands; the new pre-parser can instead
report the trailing missing `-O` (status 2). No base-success regression was
found. All actual supported value-taking options were cross-checked against
the route lists; there was no omitted supported value option in this audit.

## F3

**Closed.** Missing level exits **2**, invalid level exits **1**, on all 16
compile entry-point/route cases above, including public profiles, AdaBasic
`program compile`, `contract compile` and `compile-contract`. No artifacts
are written by those failing probes. Independently ran CABOL to compare the
message bodies (`cabol-errors.json`):

```text
option '-O' needs an argument.
Invalid optimization level: 9 (valid: 0-3)
Invalid optimization level: xyz (valid: 0-3)
```

The four tools retain these bodies with their command prefix. The four CLI
test sources now assert exact 1/2 statuses for legacy and public profiles;
USAGE:69–74 documents the same statuses. They do not separately cover all
AdaBasic aliases, which the independent route probes exercise.

Ran the four existing built `test_optflag_cli.exe` executables directly from
`$P/tests/<language>`, sequentially, with `TMPDIR` there and the three
`<LANG>_OPTFLAG_{CLI,SRC,PUBLIC_SRC}` variables set to the installed executable
and relevant sources. Each exits 0: **8/8**, total **32/32** (`tests.json` and
per-language `run.log`).

## byte identity

```sh
python3 "$P/probe.py" identity
```

Attempted all **66 manifest sources** with both base and current compilers,
without any optimization flag. Used the manifest's compile arguments,
parameter sidecars and owning public profile where required, and removed
previous artifacts before each compile. Independently hashed actual UPLC.
All 66 worktree source files also equal the snapshot's source bytes.

| Language | Sources | Base/current emitted artifacts | UPLC differences |
|---|---:|---:|---:|
| CABOL | 9 | 9 | 0 |
| PasCard | 13 | 13 | 0 |
| AdaBasic | 14 | 14 | 0 |
| Karda | 14 | 14 | 0 |
| CardaLog | 16 | 14 | 0 |
| Total | 66 | 64 | 0 |

The other two are the unchanged CardaLog FC04 and FC06 port rejections:
both compilers exit 1 and emit no UPLC. They are compared rejections, not
byte-identity successes. All five locked fixture SHA-256 hashes match the
base; full hashes, argv and statuses are in `identity.json`.

## the public API

The changed language and backend residual `.mli` files preserve all old
declarations. The 156 added sibling declarations match their base signatures
plus the request argument: 145 optional arguments, 11 required labelled
arguments carrying a level **option**. The latter occur on fully labelled
functions and avoid an unerasable optional argument; their old wrappers pass
`None`. It is inaccurate to call every sibling literally optional.

The old wrappers use the same implementation with the request absent. Static
inspection found no changed old signature/default behavior. Against installed
modules, representative backend, PasCard, AdaBasic, Karda and CardaLog old
entries equal their sibling with no request (`api-seams.log`, including full
compile outcomes). The 66 default comparisons support that conclusion on
public CLI paths; this is not execution of every public value.

The missing AdaBasic `Residual_sc_surface.try_compile_with` facade and old
calls inside new `_with` implementations prevent complete propagation
(F4/F5). These are behavioral defects in the new API. The additive API design
itself is acceptable: preserving old first-class function types is a valid
compatibility reason. The extra surface is large and would benefit from a
systematic forwarding regression, but an optional argument on every existing
value plus re-pinning would change those types. That alternative is a design
preference, **INFO**, not a required rewrite.

## pins

No weakened old-API assertion found.

- PasCard's changed self CRC is `a6d34455cfbd744e336fe53ec8b31166`, confirmed
  with `ocamlobjinfo` on the installed CMI. Its unchanged Surface_bridge CRC
  remains `24c801bb1e880035ed297c678475e207`. The new signatures explain the
  interface/dependency digest movement.
- Seven AdaBasic interface MD5 pins and fifteen Karda interface MD5 pins
  match both the source and installed interface files. The three AdaBasic
  inferred-interface goldens and three Karda golden `.mli` files gain only
  additive sibling declarations; their old declarations remain pinned.
- CardaLog H11/H12 remove `_with` blocks before hashing and reject one whose
  base name is absent. Every old value/type remains in the compared digest.
  There was no round-1 public value ending `_with`, so this does not newly
  hide a non-additive change to the old surface. **INFO:** the new sibling
  type itself is not checked against “base plus request”; any such addition
  with an existing base passes that filter. Other runtime coverage matters,
  as F5 demonstrates.
- Karda's `allowed_additive_vals` gains eleven Surface siblings. The unchanged
  test already checked Surface's name inventory rather than its MD5/type
  text, and its old compiled-client type assertions remain. The new allowlist
  permits the named additions without removing a prior old-type assertion.
  AdaBasic's complete inferred-golden comparisons remain complete.

Author-log judgement: `$A/test6-cardalog.log:448–459` records C8 tooling CLI:38
failing in `confirm_spawned_session` with `sid_errno=3`, `No such process`.
`test7-cardalog.log:443–445` records all 70 CLI tests passing on the rerun.
This supports a transient contained-runner/process-lifecycle failure; it
**does not establish load as the cause** or a universal absence of that race.
The failed runner file is unchanged in this diff, and this is not a new
optflag finding.

`$A/test6-adabasic.log:95–97` records 34/34 installed API tests passing;
the existing OUnit log records bytecode case `:0` passing. No supplied r2 log
contains the reported missing `dllcabol_common_stubs.so` diagnostic (earlier
failures concern stale digest pins). A hand invocation without Dune's dynamic
library path is consistent with an environment artefact; my module probes
load successfully with the installed stub path. I cannot verify the exact
reported hand-run failure from those logs. Broader author logs retain other
map/size/provenance failures; I do not claim a clean full suite.

## level sweep

```sh
python3 "$P/probe.py" sweep
```

The driver creates level wrappers around the current installed compilers,
then runs the snapshot `measure.py --bindir ...` and
`guard.py matrix --bindir ...` on all five locked cases, for default and
O0/O1/O2/O3. It invokes `guard.py compare` for **each** level against its own
fresh default matrix. No author artifacts/matrices are reused.

Every measure/matrix/compare command exits 0. Independently reproduced fees
for the accepting `vesting_claim` context, rounded to the nearest lovelace:

| Language | O0 | O1 | O2 | O3 |
|---|---:|---:|---:|---:|
| CABOL | 42,042 | 40,805 | 30,144 | 28,180 |
| PasCard | 106,827 | 106,304 | 87,880 | 83,048 |
| AdaBasic | 56,277 | 56,277 | 41,111 | 37,075 |
| Karda | 52,295 | 51,181 | 34,227 | 31,157 |
| CardaLog | 69,357 | 68,071 | 59,784 | 55,664 |

All 20 fees match the author's table. Raw CPU, memory, witness bytes and
unrounded fees are in `measure-{default,0,1,2,3}.json`. The evaluator reports
`pluc version 0.2.0`; protocol-parameter SHA-256 is
`66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

Each matrix contains five measured cases and 118 evaluated rows per case:
590 per level, **2,950 evaluations** across default plus four levels. No
error/excluded rows. All four comparisons exit 0 with `[]` / `no flips`:
no accept/reject or rejection-kind changes. Evidence: `guard-*.json`,
`compare-*.json` and their logs. This qualifies the locked sweep, not the
missed narrowing/library paths.

## findings

### F4 — medium, required: AdaBasic drops the request on narrowing and library fallback paths

Locations: `src/adabasic/adabasic_canonical_cli.ml:1938`,
`src/adabasic/residual_sc_surface.ml:24`,
`src/adabasic/residual_sc_legs.ml:1250`, `:1271`,
`src/adabasic/surface.ml:2496`, `:2515`, `:2536`–`:2539`.

The canonical CLI's new request-bearing function still calls old
`RSS.try_compile` for a narrowing source. The facade has no request-bearing
sibling, although its underlying narrowing compiler does. Consequently a
supported source reaches the backend **without** the argument and compiles
at O1 regardless of flags. The CLI's warning is honest but does not implement
the requested compile level or USAGE's “honoured exactly” contract.

`$P/narrowing.abas` is the work-order example from
`test/adabasic/test_a4l_narrowing.ml`, using live datum fields. Reproducer:

```sh
"$R/_build/install/default/bin/adabasic" compile "$P/narrowing.abas" \
  -o "$P/narrowing-example.uplc" -O 3
```

Exit 0, with `adabasic compile: warning: -O O3 was not applied: this route
compiled at O1`. Legacy, `--source-map`, `program compile` and public profiles
all emit SHA-256
`4fd5608197a408f7a58dd0f2f2aeb9ad1a04e8644839ad3b968589720e8a265a`
at default/O0/O1/O2/O3/no-opt (`narrowing.json`).

The installed new library entries also drop the argument: direct canonical
narrowing calls report effective O1 for all four requests; Surface narrowing
calls report O3 for all four. `Residual_sc_surface.compile_legs_with` returns
O3 for every request on `[Always_accept]` and `[Signer "ben"]`. These are
actual returned artifact levels, not an inference from equal text.

**Required change:** add a request-bearing `Residual_sc_surface.try_compile_with`
facade, retaining the old value as the absent-request wrapper. Forward the
argument to every selected residual sibling and use it from canonical
narrowing and Surface's narrowing/legacy branches. Forward it through both
remaining backend calls in `Residual_sc_legs.compile_legs_with`, and through
Surface's legacy Cardano-policy/BasicIR fallbacks (`compile_cardano_policy`
and `compile_program` currently lose it). Add value-level regressions that
assert returned effective O0/O1/O2/O3 for these new library entries and a CLI
narrowing regression for the four affected entry points; retain default
bytes and require no “was not applied” warning after the fix.

### F5 — medium, required: new CardaLog line-policy API silently ignores the request

Locations: `src/cardalog/surface.ml:1776`, `:1787`, `:1859`;
`src/cardalog/residual_sc_surface.ml:2001`.

`Surface.compile_cardano_policy_with` has an explicit argument but calls the
old backend functions in its minting, redeemer and scalar signer/validity/paid
branches. `Residual_sc_surface.compile_legs_with` likewise calls the old
scalar builder. They therefore receive BE-OPT-FORCE O3 rather than the
requested lower level. The existing CardaLog CLI probes passed, but these
new installed-library values promise behavior they do not provide.

Reproduce by loading the supplied built modules, without building:

```sh
python3 "$P/api-modules.py"
```

`api-command.json` records full argv/environment; exit 0. `api-seams.log`
shows, for **each** O0/O1/O2/O3 request:

```text
Surface.compile_with "tx_signed_by(ben).\n"       -> effective O3, 2958 bytes
Surface.compile_with message + signer              -> effective O3, 12643 bytes
Residual_sc_surface.compile_legs_with [Signer ben]  -> effective O3, 2958 bytes
Surface.compile_cardano_policy_with [Clog_mints_one] -> effective O3, 11233 bytes
```

The interpreter probe calls the actual installed functions. Raw line
sources are rejected by the current CLI's checked route; their CLI failures
in `cardalog-seams.json` are **not** claimed as successful CLI regressions.
The library compiles above succeed and carry the wrong effective level.

**Required change:** replace the three old backend calls inside
`Surface.compile_cardano_policy_with` and the scalar call inside
`Residual_sc_surface.compile_legs_with` with their request-bearing siblings,
forwarding `?requested_optimization`. Forward the request on the latter's
old accept-all fallback as well. Add direct library regressions for minting,
redeemer and scalar legs that assert actual effective levels at O0–O3 and
preserve the old/default outcome. No public-API redesign is required.

The API duplication and backend test discrimination notes above are INFO;
F4 and F5 are the complete required change list for this round.

## what you did not check

- No rebuild, Dune/Lake/full campaign gates, installed-client compilation,
  deployment, live-chain qualification or exhaustive corpus run.
- No execution of every exported value or every source/lowering combination.
  The independent type/pin audit is static; representative absent-request
  siblings and the reported forwarding defects were executed using built modules.
- No semantic matrix for the missed AdaBasic narrowing or library-only
  CardaLog paths. The guard sweep covers its listed contexts, six purposes,
  malformed shapes and bounded mutations, not all possible Data values.
- No new source-map investigation; round-1 inherited limitations stand.
- No proof of the author's claimed load causality, or reproduction of its
  unevidenced hand-run missing-DLL failure. Author suite logs are observations,
  not an independently rerun integrated full suite.
