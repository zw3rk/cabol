# WORK ORDER — CardaLog C-P0a exact integer semantics, clean-room R2

**Status:** R3-REVIEW-REQUIRED; do not dispatch until a fresh Sol xhigh PASS  
**Lane:** `cardalog`  
**Worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-p0a-r2-20260813`  
**Branch:** `family/cardalog-p0a-r2-20260813`  
**Frozen base:** `cbbb562a8bdfb4d09e7775314dc3c6480ae8b3ea`  
**Implementer:** GLM through one Luna `glm-lane` middle-manager  
**No push or deployment.**

## Authority and claim

The active prerequisite goal explicitly authorizes arbitrary-precision
CardaLog language semantics and host folding. Controller commit `a50ff36d`
records approval for the reviewed exposed `Surface` semantic payload migration
from `int` to `Z.t`. This does not authorize a selector/version change,
stdout/stderr migration, second parser/AST, unchecked narrowing, a different
source grammar, or any other API break.

Implement only the exact legacy Surface integer route. This slice changes no
comment/mode selection, CLI I/O, publication, process execution, route label,
L-C3, example, receipt, S-02, or parity state. Final parity must remain exactly
0 `example` / 16 `test-only` / 0 `absent`.

## Read and verify before editing

Read fully the applicable `AGENTS.md`/`CLAUDE.md`, the active goal attachment,
the complete CardaLog prerequisite dossier, the whole-code remediation plan,
all four ACL files, focused tests, and accepted exact-integer CPS substrate.
In particular read the verbatim work-order review
`sol-xhigh-c-p0a-work-order-review.md` at controller commit `cbbb562a` and
`sol-xhigh-c-p0a-r2-work-order-review.md` at controller commit `912df583`.

Verify:

- HEAD/base/branch exactly match above and include `d6adeac5`, `a50ff36d`, and
  `cbbb562a`;
- ignored `dune-project` was provisioned only from
  `/Users/angerman/Projects/zw3rk/cabol/dune-project`; require `cmp -s` between
  that absolute source and `$PWD/dune-project`, record both absolute paths,
  require each to be exactly 590 bytes with SHA-256
  `9a6558f53bc4714e3427d6df4a6b0e80cb635bf3013df665463ae07a56344526`,
  require `.gitignore:18` to ignore `dune-project`, require `zarith`, and require
  the destination to be untracked; any source/destination difference is STOP;
- this work order is the only pre-existing `.glm-wo` file; freeze its SHA-256
  and bytes before GLM;
- no tracked or untracked product dirt exists.

Any mismatch is a pre-dispatch STOP.

## Exact GLM write ACL

GLM may edit only:

- `src/cardalog/surface.ml`
- `src/cardalog/relcore.ml`
- `test/cardalog/test_cardalog.ml`
- `test/cardalog/test_checked.ml`

No interface, Dune, controller, CPS, backend, CLI, example, evidence, or other
path may change. The manager never implements these frontend files.

Manager evidence and repair prompts live only under a unique
`/tmp/model-fleet-501/cardalog-p0a-r2-<timestamp>/`; they are outside the GLM
ACL and never staged. The attached work order is immutable after its digest is
frozen. The coordinator, not the lane, preserves final Sol reviews under
`lode/critical-review/`.

## Frozen exposed-interface delta

There are no `.mli` files, so the inferred module interfaces are public. Before
editing, capture normalized `ocamlc -i` output for both production modules.
After editing, the manager must diff it. The only permitted type/API changes
are:

- add `Relcore.TInteger of Z.t`; retain `TInt of int`;
- `Surface.Fact.args`, `Surface.Goal.args`, `Surface.Threshold.value`, and all
  legacy Surface policy threshold fields become `Z.t`;
- add `Surface.integer_literal_error = Integer_syntax | Integer_resource_limit`;
- add `Surface.parse_integer_literal : string ->
  (Z.t, integer_literal_error) result`;
- retain `Surface.parse_int_literal : string -> int option` as a checked
  compatibility wrapper;
- add `Relcore.term_integer : term -> Z.t option`;
- add `Relcore.sum_integer_column : fact_base -> pred -> col:int -> Z.t`;
- add `Relcore.amounts_of_column_integer : fact_base -> pred -> col:int -> Z.t list`;
- add exactly these Z-valued helper signatures:
  - `Relcore.residual_threshold_check_integer : Cps_builder.span -> reject_message:string -> threshold:Z.t -> string -> Cps_ast.term`;
  - `Relcore.residual_walk_sum_integer : Cps_builder.span -> reject_message:string -> threshold:Z.t -> string -> string -> int -> Cps_ast.term`;
  - `Relcore.residual_build_list_integer : Cps_builder.span -> Z.t list -> int -> (string -> Cps_ast.term) -> Cps_ast.term`;
  - `Relcore.residual_sum_threshold_body_integer : Cps_builder.span -> reject_message:string -> threshold:Z.t -> Z.t list -> Cps_ast.term`;
  - `Relcore.residual_build_list_tagged_integer : Cps_builder.span -> string -> Z.t list -> int -> (string -> Cps_ast.term) -> Cps_ast.term`;
  - `Relcore.residual_fold_one_integer : Cps_builder.span -> string -> Z.t list -> (string -> Cps_ast.term) -> Cps_ast.term`;
  - `Relcore.residual_forbid_null_check_integer : Cps_builder.span -> reject_message:string -> Z.t list -> Cps_ast.term`;
- add exactly these entry-point signatures, identical to the existing routes
  except for the semantic threshold:
  - `Relcore.compile_residual_sum_threshold_integer : ?config:Backend_config.t -> name:string -> fact_base -> pred:pred -> col:int -> threshold:Z.t -> unit -> Compile.compile_outcome`;
  - `Relcore.compile_residual_naf_stand_in_integer : ?config:Backend_config.t -> name:string -> fact_base -> allow_pred:pred -> allow_col:int -> threshold:Z.t -> forbid_pred:pred -> forbid_col:int -> unit -> Compile.compile_outcome`;
- retain `Surface.parse_int_args : line:int -> raw:string -> pred:string -> int list -> string list -> (int list, parse_error) result` as a checked legacy helper; `Surface.parse` must not use it;
- retain `Surface.goal_threshold_value : program -> int option` as a checked
  compatibility helper that returns `Some` only when the exact goal value fits
  OCaml `int`; the exact resolver must inspect `Goal.args` directly and never
  call this narrowing helper;
- existing int-returning/int-argument RelCore functions keep their names and
  inferred types as checked wrappers or unchanged non-Surface helpers.

No other existing signature may change. If implementation needs another
exposed helper, STOP and return the exact inferred-interface frontier; do not
invent it silently.

## Semantic and structural integer boundary

Semantic grammar is exactly `-?[0-9]+`, with at most 1,024 raw ASCII decimal
digits per token. Exclude the optional `-` from the count, but count leading
zeroes. Reject leading `+`, hex, a bare sign, embedded signs, whitespace inside
the token, and nondigits. Apply this independently to FACT, THRESHOLD, and goal
arguments. Reject 1,025 digits before `Z.of_string`. Computed values have no
1,024-digit cap.

`COLUMN` is structural, not semantic. Its accepted range is exactly
`0..max_int`. Parse it without `int_of_string` overflow: accept
`string_of_int max_int`; reject negative values; reject
`Z.succ (Z.of_int max_int)` as a located range error; reject non-decimal syntax
as syntax. `COLUMN 0` must compile.

Located means the existing stable
`cardalog surface line %d: %s: `%s`` format, using the actual 1-based line and
the existing trimmed `parse_error.raw` payload. Require exact full-message
tests for an indented malformed line and prove the stored payload is trimmed.
Changing to untrimmed source text is C-P0c and is excluded. Freeze these message
bodies and channels:

- FACT/goal syntax: `FACT <pred>: expected integer argument, found <quoted>`;
- FACT/goal cap: `FACT <pred>: integer argument exceeds 1024 decimal digits`;
- THRESHOLD syntax: `THRESHOLD: expected integer, found <quoted>`;
- THRESHOLD cap: `THRESHOLD: integer exceeds 1024 decimal digits`;
- COLUMN syntax: `COLUMN: expected integer, found <quoted>`;
- COLUMN negative: `COLUMN: index must be non-negative, found <digits>`;
- COLUMN overflow: `COLUMN: index exceeds max_int, found <quoted>`;
- checked legacy sum overflow:
  `CardaLog.RelCore.sum_int_column: exact sum <digits> does not fit OCaml int`.

`Surface.parse` returns the located `Error`. Existing `compile` and
`compile_with_context` continue to raise only controlled
`Invalid_argument (parse_error_message e)` for these parse failures. C-P0c's
filename/column diagnostic redesign is excluded.

## Exact RelCore semantics and non-narrowing

- `term_integer` maps both integer constructors to mathematical integers.
- `TInt n` and `TInteger (Z.of_int n)` are equal for relational equality,
  lookup, set deduplication, unification, and aggregation; unequal values stay
  unequal. Rendering is exact decimal text.
- `sum_integer_column` uses `Z.add` and keeps existing loud column/type errors.
- `sum_int_column` calls the exact path and converts only after `Z.fits_int`;
  overflow uses the frozen controlled message.
- Surface facts use `TInteger`. Every Surface-reachable host fold, plain
  residual, NAF, rule, goal-threshold, context-injection, and explain/witness
  path uses Z throughout.
- Exact residual helpers use `Cps_builder.integer` for all semantic constants,
  including semantic zero accumulators. Never synthesize decimal
  multiplication/addition.
- No Surface-reachable semantic value may pass through `int_of_string`,
  unchecked `Z.to_int`, `Int64`, float, OCaml machine arithmetic/comparison, or
  an old int residual helper.
- Unrelated bounded ScriptContext indexes and other structural machine integers
  remain int and are explicitly excluded from the semantic narrowing claim.

## TDD and route-complete matrix

Write/materialize red tests before product edits and record the exact red
command/failure. Tests must call shipped Surface/RelCore/CPS/backend/retained
entry points. They must not duplicate the parser/evaluator or derive expected
large integers from product code.

Required cases:

1. Parse exact positive/negative FACT, THRESHOLD, and goal literals above
   `max_int` and below `min_int`; pretty/explain text preserves every digit.
2. For all three semantic positions, accept positive/negative 1,024 digits and
   reject positive/negative 1,025 digits; prove sign exclusion and leading-zero
   counting; reject `-`, `+1`, hex, embedded signs, and nondigits with the
   frozen distinct syntax/cap diagnostics.
3. Accept two 1,024-digit operands whose exact sum has 1,025 digits. Host
   folding and rendering must preserve the computed result.
4. Prove exact host-fold accept and reject with distinguishable rows, positive
   overflow, negative underflow, and mixed signs. SET dedup must not collapse
   the distinguishable rows.
5. Prove separate large accept and reject vectors for each route: plain
   residual, NAF, RULE, goal-threshold, and `compile_with_context`.
6. For each residual vector, assert exact independent decimal literals occur in
   `Backend_artifacts.uplc_text`, and separately evaluate the corresponding
   `Backend_artifacts.uplc_program` with `Eval_reference`. Do not claim textual
   UPLC round-trip evaluation; no shipped parser exists.
7. Exercise `Surface.explain` and witness rendering on large values.
8. Exercise mixed source `TInteger` plus injected `TInt` through equality,
   deduplication, lookup, unification, aggregation, context injection, and
   retained evaluation.
9. Prove COLUMN `0`, `max_int`, negative, `max_int + 1`, and syntax behavior;
   include a successful `COLUMN 0` compile.
10. Prove checked `sum_int_column` success at both machine bounds and exact
    controlled overflow outside each bound.
11. Before GLM starts, verify and freeze these source authorities:
    - `examples/cardalog/payment_threshold.clog`: 624 bytes,
      `f0ba57f006e05178008236920a5082b0248fd677bbb9160aa2cf18ec3d814fa0`;
    - `examples/cardalog/payment_rule.clog`: 894 bytes,
      `56d68e9dddc46cdfc3ab1e72caaec5818869b8e3f31bb62351723d6b4ef3de4f`;
    - `examples/cardalog/payment_forbid.clog`: 921 bytes,
      `a49f2d2fbaec950d2154490bdf17836a023cb3075f8173a463c1fe637ce81672`;
    - `examples/cardalog/payment_bare.clog`: 927 bytes,
      `ecdcbc005a8c3498e74aa35b91218aa6f6578f039fec6bbc77109bf3f100f3f8`.
    Compile each exact repository-relative source path above, verbatim, before
    editing through the documented public route exactly as
    `dune exec -- cardalog compile SOURCE -o OUT`. Put outputs in a unique
    `before/` evidence directory, record each output's byte count and SHA-256 in
    a sorted manifest that records every exact repository-relative source path
    and exact output path, record the manifest's own byte count and SHA-256 in the
    immutable attempt receipt, then make the whole `before/` directory
    read-only. Post-edit outputs go only in a separate `after/` directory.
    Reverify source authorities and require `cmp -s` for every before/after
    output. Never recapture or overwrite the before oracle.
12. Concurrency: synchronized OCaml domains compile distinct positive,
    negative, and malformed large sources plus repeated same-source inputs.
    Compare successful artifacts/exceptions with serial baselines, then repeat
    the focused executable in a fresh process. No sleeps and no product/global
    mutable state. The test may use exactly two function-local `Atomic.t`
    values: a ready counter and release gate. Each worker calls `Atomic.incr`,
    spins with `Domain.cpu_relax` until release, and returns only through
    `Domain.join`.
13. No uncontrolled `Failure("int_of_string")`, overflow, or exception escapes
    parse, resolve, fold, residual compile, explain, or retained evaluation.

## Luna manager and GLM protocol

The Luna manager must read the complete `glm-lane` skill and references. It
must capture the initial status, work-order digest, ignored fixture receipt,
inferred interfaces, and four-source compatibility oracle before GLM edits.

Dispatch exactly one GLM at a time with the HOME skill script, synchronously:

```sh
PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
timeout -k 30 1800 \
  "$HOME/.grok/skills/glm-lane/scripts/glm-dispatch.sh" \
  --sync --lane cardalog-p0a-r2 --cwd "$PWD" \
  --wo "$PWD/.glm-wo/WO-C-P0A-EXACT-INTEGERS-R2.md" \
  --logdir <unique-manager-evidence-dir>/glm-attempt-1
```

Capture dispatcher shell exit and GLM exit separately; require metadata `EXIT`
and `END_TIP` to agree with the observed result. On outer timeout, record the
GLM exit as unavailable. Identify every new `zcode.cjs` process by the exact
`--cwd "$PWD"` argument, send TERM, wait a bounded grace period, then KILL if
needed. Require an empty exact-cwd process scan before retry. Cleanup failure is
a STOP. Inspect the complete response, `BASE..HEAD` diff, commits, all dirt,
inferred-interface delta, and every remaining narrowing operation. Run gates
independently. A dispatcher exit zero is not acceptance.

If review fails, write a materially different repair prompt only in the
manager evidence directory and dispatch it with both the immutable
`--wo "$PWD/.glm-wo/WO-C-P0A-EXACT-INTEGERS-R2.md"` and the evidence-file
`--prompt <repair-prompt>`; do not mutate the attached work order. Cap one
initial and two repair attempts. Luna never edits the four frontend ACL paths.

## Bounded acceptance gates

Run sequentially under Nix; no concurrent Dune commands:

```sh
timeout 300 nix develop -c dune exec test/cardalog/test_cardalog.exe -- -runner sequential
timeout 300 nix develop -c dune exec test/cardalog/test_checked.exe -- -runner sequential
timeout 1200 nix develop -c make test-cardalog
timeout 1200 nix develop -c make test-cardalog
timeout 1200 nix develop -c make examples-cardalog
timeout 1200 nix develop -c make test-frontends
timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
timeout 1200 nix develop -c make test-validity-arity-pluc
timeout 1200 nix develop -c make test-language-sample-parity-audit
timeout 1200 nix develop -c make check-language-sample-parity-generated
git diff --check cbbb562a8bdfb4d09e7775314dc3c6480ae8b3ea..HEAD
```

Run the focused executables again from a fresh process. Verify the four-source
oracle byte identity, exact inferred-interface allowlist, complete ACL including
untracked files, source/map/parity byte identity, no prohibited attribution,
and parity 0/16/0. Freeze `RED` and `NON_NARROWING` results in the handoff.

After manager PASS, the coordinator obtains and archives a fresh cleared-
context Sol xhigh review of the full diff, exactness, compatibility, cap,
diagnostics, every route, oracle, concurrency, non-narrowing, and claims.

## Stop and handoff

Stop `DEFERRED` if a required change leaves the ACL; any semantic value narrows;
an unreviewed exposed helper is required; structural indexes become Z; a small
oracle changes; a regression remains; or three GLM attempts are exhausted.

```text
VERDICT: PASS|FAIL|DEFERRED
LANE: cardalog-p0a-exact-integers-r2
BASE: cbbb562a8bdfb4d09e7775314dc3c6480ae8b3ea
TIP: <full changed sha or unchanged>
GLM: <attempt commands, exits, log/meta paths>
RED: <exact pre-fix command and failure>
TESTS: <exact bounded commands and exits>
COMMITS: <oneline list or none>
CHANGED: <paths>
STATUS: <full porcelain including untracked>
INTERFACE: <exact allowed delta or failure>
NON_NARROWING: <named call-graph classification and scans>
ORACLE: <four source/output byte counts and SHA-256 before/after>
RESIDUALS: <bullets or none>
CLAIM: exact legacy Surface integers only; no parity promotion
PUSH: none
```
