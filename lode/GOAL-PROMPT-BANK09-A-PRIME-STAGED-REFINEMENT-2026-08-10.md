Execute Blaster Wave-12 A-prime: first complete and independently qualify the
origin-bound B-T0 worklist-prefix emitter if it is not already accepted; then,
and only then, attempt a two-sided proof-producing staged refinement of the
exact imported bank-09 product `.prop`. Test the cheap observation and exact
root-state congruence shortcuts before generating any CEK chunk ladder. If
exact state equality does not kernel-check, continue through bounded,
fuel-consuming named cutpoints using the pinned CEK semantics. Do not implement
a full symbolic CEK in this goal. Use gpt-5.6-luna as the implementation
workhorse through one reviewing middle-manager per implementation lane. Formal
honesty dominates progress. Continue autonomously through bounded TDD,
independent review, evidence, integration, tests, and focused local commits.
Never push or deploy.

# Mission

The immediate semantic target remains the exact theorem:

```lean
theorem bank09_product_success_congruence_3x2
    (balBefore balAfter withdrawn : Integer)
    (hObs : bank09ObsEq
      (bank09Representative3x2Ctx balBefore balAfter withdrawn)
      (bank09_pin_of
        (bank09Representative3x2Ctx
          balBefore balAfter withdrawn))) :
    (isSuccessful
        (CabolBlaster.Prepared.
          applied_bank_09_twin_bank_double_satisfaction_defect.prop
            (bank09Representative3x2Ctx
              balBefore balAfter withdrawn)) <->
     isSuccessful
        (CabolBlaster.Prepared.
          applied_bank_09_twin_bank_double_satisfaction_defect.prop
            (bank09_pin_of
              (bank09Representative3x2Ctx
                balBefore balAfter withdrawn))))
```

This goal is a bounded architecture qualification and, only if the checked
cutpoints naturally finish within the frozen caps, an attempt at the exact
theorem. A pilot pass is not automatically the theorem, H1, Lane C, a free
leaf, Universal Lift 7/7, or `.prop = .exec`.

The intended architecture is **instance-wise partial-evaluation correctness by
translation validation**:

1. retain the untouched imported product on the theorem LHS;
2. derive named RHS factors from its checked body;
3. cross the first residual helper using existing kernel equations;
4. first attempt exact equality of the complete representative and pin
   `State.Return` configurations using checked observation equations;
5. if that shortcut fails, emit small named continuation cutpoints and kernel
   equations which consume positive CEK fuel or discharge a suspension; and
6. preserve symbolic guards as checked branches rather than inventing answers.

The generator, trace, JSON, hashes, structural diff, and dispatcher are
untrusted. The Lean kernel is the semantic trust boundary.

# Read first

Read fully before planning, dispatching, editing, or running Lean/Lake:

- all applicable global and repository `AGENTS.md` / `CLAUDE.md` instructions;
- `lode/FULL-COMPLETION-STATUS.md`;
- `lode/BLASTER_NEXT.md`;
- `lode/GAPS.md`;
- `lode/BLASTER_STATUS.json`;
- `lode/FABLE5-BANK09-CEK-HELP-2026-08-09.md`;
- `lode/FABLE5-BANK09-CEK-RESPONSE-2026-08-10.md`;
- `lode/WORK-ORDER-BANK09-BT1-RESIDUAL-PILOT-2026-08-10.md`;
- `lode/critical-review/bank09-cek-trace-2026-08-09/README.md`;
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/README.md` and every
  preserved Stage-0 provenance file it routes to;
- `lode/critical-review/bank09-symbolic-cek-retry-2026-08-09/README.md`;
- `lode/critical-review/bank09-congruence-certificate-2026-08-08/README.md`;
- `lode/critical-review/bank09-option-checker-2026-08-09/README.md`;
- `lode/critical-review/bank09-committed-root-2026-08-09/README.md`;
- `lode/critical-review/bank09-freeleaf-2026-08-08/README.md`;
- `lode/critical-review/bank09-ul-2026-08-08/README.md`;
- the existing B-T0 work order and all prior Luna dispatcher metadata,
  responses, stderr, worktree status, and commits;
- `test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean`;
- `test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean`;
- `test/blaster_bank09_deep_pin/PinnedConversion.lean`;
- `test/blaster_bank09_deep_pin/PreparedComposed.lean`;
- `test/blaster_bank09_deep_pin/DecisionDagCore.lean`;
- `scripts/blaster_prep_cek.patch`;
- `scripts/cabol_residual_eq_lemmas.lean.fragment`;
- every relevant `scripts/cabol_cek_*.lean.fragment`;
- `scripts/run_blaster_manifest.sh`, `scripts/run_lake_timeout.sh`, and their
  tests; and
- the pinned PlutusCore PreProcess, CekMachine, CekValue, Data, and conversion
  sources actually used by the preserved Stage-0 build.

Inspect relevant git history, current controller HEAD, all related worktrees,
tracked/untracked state, and active processes. Determine whether any B-T0
implementer is actually live before creating or reusing a lane. Preserve all
unrelated controller, language-family, frontend, Midnight, residual, generated,
log, and scratch work. Do not assume any hash in this prompt is the current
controller HEAD.

The existing T0 baseline work order is exactly:

```text
/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace/
  .glm-wo/WO-B-T0-BANK09-PREFIX-EMITTER.md
```

Read it as forensic input and a catalogue of requirements only. It hardcodes
stale base/worktree data and must be rewritten against current `BASE`; never
dispatch it unchanged.

# Verified facts and correction to the Fable draft

The immutable product anchor is:

```text
CabolBlaster.Prepared.
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
```

with type:

```lean
CardanoLedgerApi.V3.ScriptContext ->
  PlutusCore.UPLC.CekMachine.State
```

Preserved anchors:

- body tree size: 13,645;
- approximate depth: 146;
- body representation: 4,456,457 bytes;
- body SHA-256:
  `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917`;
- `Prepared.olean` SHA-256:
  `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005`;
- root helper: `cabolRunDataListOpResidual`;
- root remaining fuel: `9776`;
- root operation: natural literal `2`, the NullList operation;
- frozen axiom ceiling: `{propext, Classical.choice, Quot.sound}`; and
- pins: PlutusCore `0cc9b4604afc33eb3df9c1d44faeeadf63044869`,
  Blaster `402f6d22c1fc42e6e26255faac77e15b2450e4ab`,
  CardanoLedgerApi `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`,
  Lean `leanprover/lean4:v4.24.0`.

The pinned `runSteps` is terminal-absorbing, but **fuel zero on a nonterminal
state returns `State.Error`**:

```lean
def runSteps (sv) (s : State) (n : Nat) : State :=
  match n, s with
  | _, State.Halt v => s
  | _, State.Error => s
  | 0, _ => State.Error
  | Nat.succ n, _ => runSteps sv (step sv s) n
```

Therefore the following attractive equation is false and absolutely
prohibited:

```lean
-- FALSE for the pinned evaluator; do not state or use.
runSteps sv s (m + n) = runSteps sv (runSteps sv s m) n
```

For example, evaluating a constant from `State.Eval` for one step yields a
nonterminal `State.Return`, which `runSteps ... 0` converts to Error; two steps
can instead reach Halt.

Use one of these sound shapes:

```lean
-- Direct checked chunk, as used by the existing eight-step theorem.
runSteps sv s (remaining + consumed) = runSteps sv s' remaining
```

or define a small terminal-aware prefix function whose zero case preserves the
state:

```lean
def advance (sv) : State -> Nat -> State
  | s, 0 => s
  | State.Halt v, Nat.succ _ => State.Halt v
  | State.Error, Nat.succ _ => State.Error
  | s, Nat.succ k => advance sv (step sv s) k
```

and prove, rather than assume:

```lean
theorem runSteps_advance (sv) (s : State) (k n : Nat) :
    runSteps sv s (k + n) = runSteps sv (advance sv s k) n := by
  ...
```

The auxiliary `advance` is fuel algebra over the pinned concrete state, not a
symbolic CEK. It must be transparent, total, terminal-aware, independently
tested, and connected to `runSteps` by the theorem above. Prefer existing
successor and fixed-chunk equations when they suffice; do not add `advance`
ceremonially.

# Claim boundary

At goal start record:

```bash
BASE=$(git rev-parse HEAD)
```

Freeze the current durable values rather than silently changing them:

- `productClosed = 24/24`;
- residual Universal Lift `6/7`;
- bank-09 Universal Lift `trusted-digest-only`;
- bank-09 free leaf `hard-deferred-by-proof`;
- Wave-9/H1 `DEFERRED`, not falsified;
- B-R0 still requires a user-approved containment architecture before H1
  resource compliance;
- B-T0 is active/worker-blocked until accepted evidence exists;
- B-T1 is blocked on accepted B-T0 under the current programme order;
- B-C1 is not completed and still requires A/B/C interface acceptance and an
  exact product semantic connection;
- symbolic CEK is not started; and
- `.prop`/`.exec` bridge is absent.

Even a live exact 3x2 theorem does not by itself close B-C1 or H1. It may be
reported as a new `PROVED-SCOPED` theorem while H1 remains `DEFERRED` at the
unmet infrastructure/interface gates. A timeout, tactic failure, generated
source error, cap crossing, or unsupported fragment is `DEFERRED`, never
falsification.

Do not call a checked Halt/Error decision tree a “free leaf.” B-F1 means the
separate residual-Halt result under its complete existing gate. An if-tree
containing Error leaves does not change B-F1.

# Workhorse and independent-review law

Use one middle-manager subagent per sequential implementation lane:

- Manager T0 owns B-T0 implementation/qualification.
- Manager A′ owns the proof-producing staged-refinement pilot only after T0
  passes and is reviewed.

The controller coordinates and integrates; it must not silently become the
lane implementer. Each middle-manager must:

1. record controller `BASE` and inspect related branches/worktrees/processes;
2. create a fresh isolated worktree after confirming names do not exist;
3. write and freeze a bounded Luna work order, exact ACL, red tests, command
   ledger, and intended negative reasons;
4. dispatch Luna;
5. wait under an outer timeout;
6. inspect Luna's complete response, metadata, stderr, diff, commits, and dirt;
7. independently run all accepted positive and negative tests; and
8. reject or repair failures without expanding the frozen budget.

Use:

```bash
PATH="/etc/profiles/per-user/$USER/bin:$PATH"
KICKBACKS_TMUX=1
```

Preferred dispatcher:

```bash
timeout 1800 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-copilot.sh \
    --model gpt-5.6-luna --mode impl --effort high \
    --cwd <worktree> --prompt-file <work-order>
```

Fallback only when that adapter is unavailable or quota-blocked:

```bash
timeout 1800 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
    --model gpt-5.6-luna --mode impl --effort high \
    --cwd <worktree> --prompt-file <work-order>
```

At most two Luna attempts and 3,600 seconds dispatcher wall time per lane.
Quota or usage rejection consumes an attempt. Record the adapter, exact
model/mode/effort, command, timestamps, exit, response/meta/stderr paths, base,
tip, commits, changed paths, tests, and residual dirt. Dispatcher exit 0 is not
acceptance. If both attempts are quota/usage-blocked, stop the lane
`worker-blocked`; do not implement in the controller.

Use fresh Sol high/xhigh read-only reviewers for:

- the frozen T0 design and complete T0 diff;
- the A′ architecture after exact pinned-source inspection;
- the A′ complete diff, theorem chain, negatives, axioms, ledgers, and claims;
  and
- final controller integration.

Reviewers do not implement. Never run two implementers in one cwd. Never add
`Co-authored-by`, `Generated-by`, `Assisted-by`, or analogous attribution.

# Luna availability preflight

Before creating any new worktree, branch, work order, or dispatch attempt,
inspect the prior dispatcher metadata and current time. The durable prior logs
record:

- Copilot adapter: monthly quota exceeded; and
- Codex adapter: usage limit with reset at `2026-08-16 03:32`.

Before that reset instant, do not create the T0-R2 worktree or consume attempts
merely to reconfirm the known block. Stop the goal `worker-blocked` with a
concise status report. Do not create another dossier or receipt for this
already-known quota boundary. Evidence/status updates require a genuinely new
dispatch fact, implementation result, accepted artifact, or durable technical
frontier.

Earlier implementation may proceed only if the user explicitly authorizes a
different implementation worker, or if authoritative dispatcher state—not a
speculative probe—shows gpt-5.6-luna is available through an already approved
adapter. The controller must not substitute itself.

# Stage T0 — complete and qualify the honest prefix emitter

First determine whether B-T0 is already durably accepted at the current
controller HEAD. Prior Luna attempts which produced no patch/commit do not
count as implementation and do not falsify T0.

If B-T0 is already accepted, validate its commit ancestry, evidence, exact
artifact, tests, review, and status, then proceed to A0.

If it is not accepted, Manager T0 must create a fresh current-base worktree.
Do not reuse a stale worktree as implementation state; preserve its logs as
forensic evidence. Suggested fresh names, only if absent:

- worktree: `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r2`
- branch: `blaster/bank09-prefix-trace-r2-20260810`

Use the existing B-T0 work order as the detailed baseline. Freeze the smallest
ACL around:

- `Makefile`;
- `scripts/run_blaster_manifest.sh`;
- `scripts/test_blaster_manifest_runner.sh`;
- a narrowly named prefix overlay/emitter;
- a strict prefix-artifact validator;
- focused deterministic tests; and
- an exact bank-09 prefix replay runner.

Do not edit evidence/status in the Luna pass. Managers write accepted evidence
only after review.

T0 required semantics:

- instrument the actual specialized `.next`, `.branch`, `.join`, and `.done`
  worklist seam, not a post-hoc parse of the generated body;
- keep collection invocation-local and return the original `Expr` unchanged;
- distinguish exact `terminal/halt`, `terminal/semantic-error`, selected Error,
  `suspend/residual-helper`, fuel exhaustion, unsupported fallback, and
  supervision/emission failure;
- retain exact structural identities for all observed nodes and expressions;
- classify the exact bank-09 stop as `suspend/residual-helper`, never Halt/Error;
- verify returned, checked, and installed expressions structurally agree;
- preserve the exact body byte count and SHA-256;
- emit deterministic canonical bytes without timestamps, PIDs, absolute paths,
  temp paths, elapsed times, or encounter-order IDs;
- reject metavariables, loose variables, unresolved levels, unsupported forms,
  duplicate keys, unknown fields, dangling/cyclic/unreachable nodes, and
  noncanonical ordering;
- use hashes only as buckets and recheck exact structure on hits;
- use safe atomic output paths and reject absolute/parent/symlink/directory/
  collision escapes; and
- preserve default and old log-only trace modes unchanged.

T0 tests must cover synthetic branch/join traversal, every stop category,
exact residual-helper payload, expression equality, alpha/source-location
canonicalization, serial determinism, concurrent isolation, forced hash
collision, old/default behaviour, malformed graphs, path escapes, atomic
post-open failure, and cross-schema rejection.

T0 implementation tests may not run Lean/Lake/preparation. Use short outer
timeouts and at least:

```bash
timeout 120 make test-blaster-bank09-prefix-trace
timeout 120 make test-blaster-prep-cek-patch
timeout 120 make test-blaster-manifest-runner
git diff --check
```

After Luna implementation, manager review, and Sol acceptance, run the exact
bank-09 replay under the repository wall-time wrapper. T0 exact replay budget:

- at most two heavyweight preparation/Lake commands;
- 300 seconds per command;
- 600 seconds cumulative;
- build only the smallest Prepared target;
- never build Theorems, PreparedDeep, PropSpecDeep, full Obligations, or
  UniversalLift; and
- make no aggregate-RSS compliance claim because the Wave-10R wrapper is
  rejected.

T0 heavyweight accounting is literal. Every underlying preparation or Lake
invocation counts separately, including commands hidden inside `make`, a
runner, `sh -c`, or another script. Sequential commands count separately.
Malformed and pre-launch heavyweight requests consume a charge. Record each
charge atomically before launch. Do not bundle commands to evade the count or
rerun an unchanged failure.

T0 PASS-SCOPED requires exact origin/pins/type/body identity and an artifact
with:

- `complete=false`;
- `stopKind=residual-helper`;
- helper exactly `cabolRunDataListOpResidual`;
- remaining fuel exactly `9776`;
- operation exact structural natural `2`;
- exact typed stack and input-list ASTs;
- `newValidOrFalsifiedClaim=false`; and
- complete positive/negative tests plus independent Sol acceptance.

After the exact replay, the manager must independently validate the actual raw
artifact, receipt, canonical bytes, pins, body equality, stop classification,
and every exact negative. Obtain a fresh Sol-xhigh review of the replay and its
evidence. Pre-replay source review alone cannot qualify T0.

If T0 fails or remains worker-blocked, stop this goal at T0. Do not create the
A′ lane, run semantic Lean commands, weaken the ledger order, or claim H1.

# A′ lane creation and semantic command ledger

Only after T0 PASS-SCOPED and controller integration, re-read the moving
controller HEAD. Create a fresh proof worktree from that current reviewed base.
Suggested names, only if absent:

- worktree: `/Users/angerman/Projects/zw3rk/cabol-bank09-a-prime`
- branch: `blaster/bank09-a-prime-20260810`

Manager A′ must freeze the exact module layout, path ACL, one consolidated
build/test target where possible, mutation mechanisms, and pre-launch ledger
before dispatching Luna.

The A0-A4 semantic ledger has an overall ceiling of 18 heavyweight charges and
2,900 seconds cumulative elapsed time. Final clean verification has a separate
V allowance of four heavyweight charges and 900 seconds. Thus the complete A′
lane ceiling is 22 heavyweight charges and 3,800 seconds. A heavyweight charge
is every Lean, Lake, preparation, proof, or generated-code invocation,
including invocations hidden inside `sh -c`, `make`, a runner, or another
script. Sequential commands count separately. Malformed and pre-launch
heavyweight requests consume a charge. Record each charge atomically before
launch. Never bundle commands to evade the count or rerun an unchanged
failure. Both stage and overall ceilings apply; the first one reached stops
the semantic lane.

The V allowance is reserved and cannot be borrowed by A0-A4. Every underlying
Lean/Lake/preparation command inside final Make targets or manager reruns
consumes a V charge separately. Lightweight static/JSON/digest scans do not
consume V, but disguised generated-code or proof execution does. If V reaches
four charges or 900 seconds, stop verification and report remaining checks
skipped; do not increase the cap.

Every command must use `scripts/run_lake_timeout.sh` or an equivalently durable
project runner. Do not use the rejected resource wrapper or claim aggregate
descendant RSS compliance.

# Stage A0 — observation equations and premise role

Before importing the heavy product, prove at symbolic `balBefore`, `balAfter`,
and `withdrawn`:

- exact values of all nine representative observations;
- exact values of all nine pin observations;
- the first eight representative/pin component equalities, if true;
- on both contexts,
  `accountInputBalance = some balBefore` and
  `accountOutputBalance = some balAfter`;
- whether `attackerPayments` is definitionally equal for all parameters; and
- whether full `bank09ObsEq` is equivalent to attacker-payment equality.

Required decomposition shape when true:

```lean
theorem bank09_rep_pin_obs_iff_attacker
    (b0 b1 w : Integer) :
    bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w) <->
      (bank09ProgramObs.ofContext
          (bank09Rep b0 b1 w)).attackerPayments =
      (bank09ProgramObs.ofContext
          (bank09Pin b0 b1 w)).attackerPayments := by
  ...
```

Do not assume only `attackerPayments` is load-bearing. If the decomposition
does not close, preserve exact component results, retain full `hObs`, classify
only that shortcut DEFERRED, and continue. If all nine components are
definitionally equal, record that `hObs` is not load-bearing for this family;
do not fake a delete-`hObs` negative. A later generalized-context theorem would
be needed to demonstrate premise dependence.

If `hObs` is not definitionally true, test the closed countercontrol
`b0=0`, `b1=0`, `w=1001` at the observation level. Do not claim product
divergence until the product bridge itself proves it.

A0 budget:

- at most two heavyweight commands;
- 120 seconds each;
- 200 seconds cumulative.

# Stage A1 — exact imported-root factoring

Inspect the exact imported declaration using `getConstInfoDefn` and prove its
owning module with `findModuleOf?`. Reject a shadow/current-module source,
regeneration, unsafe declaration, wrong type or FQN, wrong levels, changed
source/olean/body anchors, metavariables, or loose bound variables.

Derive only RHS factors from the imported `DefinitionVal.value`:

```lean
Bank09Root.stack  : ScriptContext -> Stack
Bank09Root.inputs : ScriptContext -> List Data
```

and kernel-check:

```lean
theorem bank09_product_root (ctx : ScriptContext) :
    CabolBlaster.Prepared.
        applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx =
      cabolRunDataListOpResidual 9776
        (Bank09Root.stack ctx) 2 (Bank09Root.inputs ctx) := by
  rfl
```

The emitter may not construct both proof sides, recreate the product, accept a
logged `isDefEq`, use `addDeclWithoutChecking`, or call a local alias the
source. Emit safe, checked, transparent, exactly typed definitions in
dependency order. If hashing is used, exact normalized structural equality
must be rechecked on every hit; otherwise record a source scan proving no
hash-identity acceptance path exists.

Required negatives hold the imported LHS and target fixed:

- mutate the root helper, fuel, op, stack, or inputs;
- shadow or replace the source;
- force same-hash/different-expression collision when hashing exists; and
- introduce a metavariable, loose variable, or unresolved level.

A1 budget:

- at most four heavyweight commands;
- 180 seconds each;
- 600 seconds cumulative;
- at most one diagnosed source revision after failure;
- no unchanged retry or cap increase.

# Stage A2 — independent two-sided NullList refinement

Prove exact nonempty input-spine equations separately for the representative
and pin. Then use only `bank09_product_root`, the spine theorem, and the durable
generic `cabolRunDataListOpResidual_null_cons` theorem to prove:

```lean
theorem bank09_rep_root_continue (b0 b1 w : Integer) :
    product.prop (bank09Rep b0 b1 w) =
      cabolContinueValue 9776
        (Bank09Root.stack (bank09Rep b0 b1 w))
        (CekValue.VCon (Const.Bool false)) := by
  ...

theorem bank09_pin_root_continue (b0 b1 w : Integer) :
    product.prop (bank09Pin b0 b1 w) =
      cabolContinueValue 9776
        (Bank09Root.stack (bank09Pin b0 b1 w))
        (CekValue.VCon (Const.Bool false)) := by
  ...
```

Actual evidence/theorem statements must retain the full origin-qualified
product FQN.

Required mutations:

- replacing either spine with `[]` must not retain the false theorem and must
  select the true NullList equation where checked;
- changing op `2`, remaining fuel, or a reachable stack/input term breaks the
  fixed equality; and
- categories not implemented or reached are reported untested, never passed.

If either side cannot cross the helper independently, stop DEFERRED before the
shortcut or chunk pilot.

A2 budget:

- at most four heavyweight commands;
- 180 seconds each;
- 600 seconds cumulative;
- no unchanged retry or cap increase.

# Stage A3 — exact whole-state equality shortcut

This is the highest-value Fable5 experiment. Define exact checked starting
states after the helper reduction:

```lean
def Bank09Start.rep (b0 b1 w : Integer) : State :=
  State.Return
    (Bank09Root.stack (bank09Rep b0 b1 w))
    (CekValue.VCon (Const.Bool false))

def Bank09Start.pin (b0 b1 w : Integer) : State :=
  State.Return
    (Bank09Root.stack (bank09Pin b0 b1 w))
    (CekValue.VCon (Const.Bool false))
```

An untrusted structural diff may inventory every differing exact position and
classify it as definitionally equal, observation-derived, raw-context-derived,
or unknown. The diff is diagnostic only. “Same head,” “same hash,” or “all
differences look observation-related” is not acceptance.

Attempt the exact kernel theorem:

```lean
theorem bank09_start_state_eq
    (b0 b1 w : Integer)
    (hObs : bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w)) :
    Bank09Start.rep b0 b1 w = Bank09Start.pin b0 b1 w := by
  ...
```

Use only checked component equations derived from full `hObs`, definitional
equalities, and ordinary safe Lean proof. The known stack may retain the full
encoded `ScriptContext`; representative and pin have genuinely different raw
output structures. Failure is therefore plausible and inconclusive.

Write the A3 red control first: hold the imported product LHS and exact equality
target fixed, mutate one complete reachable stack/state position, and require
kernel rejection. Equality of constructor, head name, pretty text, or hash is
never whole-state equality evidence.

If exact state equality passes, derive—not assume—run congruence:

```lean
have hRun := congrArg
  (fun s => runSteps default s 9776)
  (bank09_start_state_eq b0 b1 w hObs)
```

Compose `hRun` with both A2 product-root equations. Prefer an exact product
state equality theorem if it checks cheaply, then derive the target
`isSuccessful` iff. Run all relevant mutations and axiom gates. If the exact
theorem passes within the remaining budget, skip A4 entirely.

If exact state equality fails after one diagnosed proof revision, record the
full structural frontier and continue to A4. Do not call the shortcut or A′
architecture falsified.

A3 budget:

- at most two heavyweight commands;
- 180 seconds each;
- 300 seconds cumulative;
- no unchanged retry or cap increase.

# Stage A4 — bounded proof-producing continuation ladder

Run A4 only if A3 does not close the exact theorem. Reuse the pinned concrete
CEK and existing checked `runSteps` successor, terminal, frame, eight-step
IfThenElse, data/list, pair, integer, force, and `ifBound` equations.

First choose and prove the fuel-composition seam:

- prefer direct equations of the form
  `runSteps s (remaining + consumed) = runSteps s' remaining`; or
- introduce the small terminal-aware `advance` helper only when it materially
  reduces repeated proof work, and prove `runSteps_advance` under the frozen
  axiom ceiling.

Never use the false nested-`runSteps` add equation. Failure of that false shape
is expected and says nothing about the architecture.

If `advance` is introduced, add one focused qualification target which checks:

- zero prefix fuel preserves every state;
- positive prefix fuel absorbs `State.Halt` and `State.Error`;
- nonterminal `runSteps ... 0` remains `State.Error` exactly as pinned;
- `runSteps_advance` holds for the supported general state/fuel theorem; and
- a positive-fuel constant-evaluation example proves the nested-`runSteps_add`
  candidate produces Error on its RHS while the direct two-step run reaches
  Halt.

The negative is a regression guard for the semantic distinction, not an
expected compile-failure grep. This qualification consumes the ordinary A4
and global heavyweight ledgers.

The untrusted synthesizer may print candidate:

- transparent, exactly typed named states;
- gate conditions copied from the blocked residual;
- fixed-fuel transition equations;
- checked Boolean branches; and
- `isSuccessful` equivalences when whole-state equality is stronger than
  necessary.

Every accepted checkpoint must:

- be transitively tied to the exact imported product chain;
- record exact source and destination states and remaining fuel;
- consume positive proven CEK fuel or discharge a recorded suspension;
- use a named checked semantic equation;
- preserve branch polarity and Halt/Error distinctions;
- kernel-check independently of generator claims; and
- record expression size/depth without requiring it to decrease.

Start with a candidate chunk no larger than 200 steps. If a chunk exceeds its
per-command cap, halve only after diagnosing the simp/equation frontier. Do not
run more than the frozen command budget and do not treat 25-step timeout as
architecture falsification. A timeout or even repeated small-chunk elaboration
failure is a bounded no-go for that proof surface: `DEFERRED`.

A4 caps:

- at most 1,024 proven fuel decrement on any root-to-leaf path per side;
- shared prefixes charged once per side; each symbolic successor path has its
  own 1,024 ceiling;
- at most 32 named checkpoints;
- at most 16 symbolic branch nodes;
- at most 128 terminal leaves if a complete tree is reached;
- at most 4 MiB total generated Lean source;
- at most six heavyweight commands;
- 240 seconds each;
- 1,200 seconds cumulative;
- no cap increase or unchanged retry.

A4 PASS-SCOPED requires:

- the original `cabolRunDataListOpResidual` occurrence is eliminated on both
  sides;
- positive checked fuel decrease on both sides;
- at least one named real bank-09 observation/rejection-gate boundary on both
  sides;
- representative and pin use the same derived semantic machinery rather than
  two hand-authored answers;
- deterministic output under alpha-renaming and independent definition order;
- a real mutation of every reached semantic category breaks checking;
- absent mutation categories are recorded untested;
- all declarations are safe and kernel checked; and
- authoritative axiom sets remain within the frozen allowlist.

Stop A4 DEFERRED at the first exact frontier if:

- a reachable helper/builtin lacks a checked equation;
- no stable gate boundary appears within 1,024 steps;
- branch, leaf, checkpoint, source, command, or time caps are reached;
- branch growth is superlinear before meaningful gates; or
- a checkpoint fails after one diagnosed revision.

Do not silently enlarge the lane or implement a symbolic CEK.

# Optional completion inside remaining A4/global budget

There is no independent completion budget. Any summary, terminal tree,
decision-DAG bridge, or exact-theorem command consumes both the remaining A4
allowance and the global A0-A4 allowance.

If A4 naturally exposes all ten rejection gates within those caps, it may
derive a product-originated summary:

```lean
def Bank09Summary.accept
    (expectedBefore expectedAfter : Integer)
    (obs : bank09ProgramObs) : Prop := ...
```

It must preserve both `Option Integer` observations, the redeemer expected
balances, and all ten gates. It may not be hand-authored from the source truth
table and placed on both sides. Required bridge shapes are:

```lean
theorem bank09_rep_continue_success_iff ... :
    isSuccessful representativeContinuation <->
      Bank09Summary.accept b0 b1
        (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)) := by
  ...

theorem bank09_pin_continue_success_iff ... :
    isSuccessful pinContinuation <->
      Bank09Summary.accept b0 b1
        (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)) := by
  ...
```

Then consume full `hObs` explicitly:

```lean
theorem bank09_summary_congr ...
    (hObs : bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w)) :
    Bank09Summary.accept b0 b1 (bank09ProgramObs.ofContext (bank09Rep b0 b1 w))
      <->
    Bank09Summary.accept b0 b1 (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)) := by
  unfold bank09ObsEq at hObs
  rw [hObs]
```

The exact theorem may close only by composing the two origin-qualified product
bridges with this checked congruence. If `hObs` is load-bearing, require a
kernel countercontrol to unconditional congruence; test `(0,0,1001)` first but
do not force that expected result. If `hObs` is definitionally true for the
family, report the premise as non-load-bearing and do not fake the negative.

A checked Halt/Error if-tree is a **decision tree**, not a B-F1 free-leaf
result. The Wave-11A/B generic checker/extractor and synthetic commitment stay
unchanged. A product DAG remains absent until a separately checked certificate
is materialized and proved equivalent to this product-derived tree/summary.

# Symbolic CEK decision gate

Do not implement a symbolic CEK in this goal. A follow-on is justified only if
measured A4 evidence identifies one of these as the first blocker:

- guarded branch growth beyond the fixed node/leaf caps;
- repeated symbolic CEK states that safe exact named factoring cannot share;
  or
- a reachable helper family whose individual refinement equations are
  demonstrably non-compositional.

The following do not justify Candidate C:

- the false `runSteps_add` theorem;
- ordinary elaboration cost or a 25-step timeout;
- invalid generated Lean;
- missing provenance or axiom evidence;
- one unsupported helper/builtin;
- B-T0 or B-R0 infrastructure defects; or
- UniversalLift/free-leaf closure.

If the entry condition is met, stop with a paste-ready follow-on based on pure
typed `SymTree` semantics and `symStep_sound` / fuel-inductive `symRun_sound`.
Do not begin path pruning, memoization, hash-consing, or worklists in this goal.

# Trust and absolute prohibitions

Require:

- the imported `.prop` remains independently generated, immutable, and
  origin-qualified on both theorem sides;
- every emitted definition/theorem is safely kernel checked;
- `Lean.collectAxioms` is authoritative for every exported declaration;
- exact normalized structural recheck follows every hash lookup;
- all semantic mutations hold the imported anchor and theorem target fixed;
- every Lean/Lake/preparation command has a hard wall-clock timeout; and
- product defaults remain unchanged.

Never use:

- Isolation-A or arrangement weakening;
- generated full/source hypotheses;
- generated Theorems, TheoremsDeep, PreparedDeep, PropSpecDeep, full generated
  Obligations, or UniversalLift;
- `sorry`, `admit`, new axioms, unsafe proof escape, `native_decide`, native
  oracle, new `blasterProven` acceptance, or `addDeclWithoutChecking`;
- a hand-authored evaluator/predicate on both sides;
- JSON, hashes, trace output, SMT, external CEK output, or models as proof;
- the rejected Wave-10R wrapper for resource-compliance claims;
- unbounded Lean/Lake, tail-only progress, cap evasion, or cap increases;
- unrelated controller, frontend, language-family, Midnight, scratch, log, or
  generated-file changes;
- cleanup/reset/deletion of unrelated state; or
- push, deploy, force-push, or attribution trailers.

# Evidence, commits, and controller integration

Make focused, semantically meaningful commits after independently reviewed
PASS gates. Do not land rejected implementation as product code. Preserve raw
failure evidence only when needed to establish a durable boundary.

For every stage record:

- controller/lane base, tip, ancestry, commits, and path overlap;
- dispatcher/model/mode/effort, exact commands, timestamps, exits, and raw
  response/meta/stderr paths;
- atomic heavyweight ledger, limits, exits, and elapsed times;
- product source/module/type/safety/pins and source/olean/body hashes;
- definitions/theorems and authoritative axiom sets;
- structural diff classifications, exact-state equality outcome, fuel,
  checkpoint, branch, leaf, expression-size/depth, and source-byte counts;
- mutation outcome and intended rejection reason;
- accepted/rejected paths and residual dirt; and
- first exact frontier.

After a T0 pass or durable T0 no-go, update/create only the concise relevant
B-T0 dossier and machine receipt. After an A′ pass or durable semantic
frontier, create one concise new dossier under:

```text
lode/critical-review/bank09-a-prime-2026-08-10/
```

Add machine-readable evidence only for a new accepted artifact/theorem or
durable Deferred boundary. Update `lode/FULL-COMPLETION-STATUS.md`,
`lode/BLASTER_NEXT.md`, and `lode/GAPS.md` only with the final independently
reviewed boundary. Regenerate the status registry only if registry inputs
changed; discard timestamp-only churn.

Before each controller integration, re-read moving HEAD, ancestry, tracked and
untracked state, and path overlap. Integrate only reviewed focused commits.
Preserve all unrelated work. Obtain a fresh cleared-context Sol-xhigh review of
the complete integrated diff before the final commit.

Run the smallest applicable checks under hard caps, reporting exact commands,
limits, exits, and skips:

```bash
timeout 120 make test-blaster-bank09-prefix-trace
timeout 120 make test-blaster-prep-cek-patch
timeout 120 make test-blaster-manifest-runner
timeout 300 make test-blaster-bank09-a-prime
timeout 300 make test-blaster-bank09-congruence-probe
timeout 120 make test-blaster-status
timeout 300 make test-blaster-product-integrity-structural
timeout 120 make test-blaster-axiom-allowlist
git diff --check
```

Also validate every evidence JSON/digest and scan commits/diffs for prohibited
proof mechanisms, forbidden imports, unsafe declarations, attribution trailers,
and unexpected paths. Leave tracked controller state clean after the final
focused commit and preserve unrelated untracked files.

# Final classification and report

Lead with the earliest meaningful outcome and report separately:

- T0 prefix emitter: PASS-SCOPED / FAIL / worker-blocked;
- A0 observation equations: PASS / DEFERRED-SHORTCUT;
- A1 imported-root factoring: PASS / DEFERRED;
- A2 two-sided helper refinement: PASS / DEFERRED;
- A3 exact whole-state shortcut: PASS / NOT-APPLICABLE / DEFERRED-SHORTCUT;
- A4 continuation ladder: PASS-SCOPED / DEFERRED / skipped-after-A3;
- exact 3x2 theorem: PROVED-SCOPED / unchanged DEFERRED;
- H1: unchanged DEFERRED unless every pre-existing H1 gate, including B-R0
  containment/resource acceptance, actually passed;
- B-C1: incomplete unless A/B/C interface and exact product-DAG connection
  passed separately;
- symbolic CEK: not-started / follow-on-justified;
- `.prop`/`.exec` bridge: absent;
- `productClosed`, Universal Lift, bank-09 UL, and free-leaf boundaries;
- focused commits, tests, evidence hashes, first frontier, and residual dirt;
  and
- no-push/no-deployment confirmation.

Formal honesty dominates apparent progress. Do not turn a pilot, trace,
decision tree, timeout, model, digest, structural similarity, or tactic failure
into a stronger claim than the kernel artifacts establish.
