# Paste-ready `/goal` prompt — Blaster wave-10 proof-carrying symbolic CEK

Copy everything inside the fence into the controller session as the `/goal`
objective. This goal follows the symbolic-CEK route exhaustively, but it is
fail-fast: the first deliverable is a bounded proof-carrying named-root pilot,
not a pre-claimed bank-09 Universal Lift result.

---

```text
/goal Implement Blaster wave-10: upgrade CABOL's existing symbolic/partial CEK preprocessor into a bounded, proof-carrying, hash-consed named-residual emitter; use it to attempt the exact bank-09 3-input/2-output observation-congruence theorem, then assess generalization toward Universal Lift. Use gpt-5.6-luna as the implementation workhorse through middle-manager subagents in isolated worktrees, with gpt-5.6-sol xhigh for architecture and cleared-context reviews. Continue autonomously through bounded implementation, review, integration, and evidence. Formal honesty only: productClosed stays 24/24 and rebuildable residual UL stays 6/7 unless live kernel-checked artifacts genuinely justify a change.

MISSION

CABOL already has an opt-in symbolic/partial CEK implementation in
scripts/blaster_prep_cek.patch. It symbolically splits unknown conditionals,
executes both branches, rejoins them with ite, residualizes unsupported Data
and list operations, and uses an explicit worklist/trampoline. It currently
returns one monolithic Lean Expr and #prep_uplc emits only monolithic .prop and
.exec definitions. There are no named PROCEDURE/selector cutpoints, no
symbolic-state memo table, no normalized path-condition representation, no
proof object for the meta transformation, and no theorem relating .prop to
.exec.

This wave must determine whether the existing symbolic CEK can be made useful
for formal bank-09 closure by emitting named, shared residual nodes plus a
kernel-checked equality from the exact generated product .prop to the named
root. An external symbolic executor, SMT path report, JSON trace, digest, or
internally consistent model is diagnostic evidence only and can never replace
that equality.

The wave has two deliberately separate proof horizons:

H1 — immediate product-proof horizon (the required pilot)

- Preserve an independently generated/imported exact product .prop as the
  formal anchor; the modified emitter must not regenerate both sides.
- Emit a named residual root and named branch/selector nodes derived from the
  same actual expression.
- Have the Lean kernel check actualProduct.prop ctx = namedRoot ctx.
- Prove the exact scoped bank-09 observation-congruence theorem through that
  equality and the named nodes.
- Do not claim that this proves .prop equivalent to on-chain .exec.

H2 — execution-semantics horizon (research/generalization after H1)

- Reify a supported symbolic-CEK fragment and prove concretization sound with
  respect to runSteps/cekExecuteProgram.
- This is required for a future strong .prop/.exec semantic bridge, but it is
  not allowed to block or be silently assumed by H1.
- Attempt H2 implementation only after H1 passes all gates. If H1 fails, write
  the exact H2 design and missing obligations, but do not build a second
  unconnected evaluator.

READ FIRST — CURRENT AUTHORITY

Read these files fully before planning, dispatching, or editing:

- AGENTS.md / CLAUDE.md and every applicable repository instruction
- lode/HANDOFF-BLASTER-CODEX-2026-08-08.md
- lode/BLASTER_NEXT.md
- lode/BLASTER_STATUS.json
- lode/BLASTER_CORPUS_WRITEUP.md
- lode/GAPS.md
- lode/GOAL-PROMPT-WAVE9.md
- lode/critical-review/cek-substrate-2026-08-08/README.md
- lode/critical-review/bank09-freeleaf-2026-08-08/README.md
- lode/critical-review/bank09-ul-2026-08-08/README.md
- lode/critical-review/bank09-congruence-certificate-2026-08-08/README.md
- test/blaster_bank09_deep_pin/README.md
- test/blaster_bank09_deep_pin/PinnedConversion.lean
- test/blaster_bank09_deep_pin/PreparedComposed.lean
- test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean
- test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean
- test/blaster_bank09_deep_pin/UniversalLift.lean
- test/blaster_evidence/bank-09-freeleaf-wave7-trampoline.json
- test/blaster_evidence/bank-09-wave8-cutpoint-probes.json
- scripts/blaster_prep_cek.patch
- scripts/test_blaster_prep_cek_patch.sh
- scripts/run_blaster_manifest.sh
- scripts/probe_blaster_bank09_congruence.sh
- scripts/cabol_cek_step_lemmas.lean.fragment
- scripts/cabol_cek_runsteps_succ.lean.fragment
- scripts/cabol_residual_eq_lemmas.lean.fragment
- the pinned generated dependency sources actually used by the pilot:
  PlutusCore/UPLC/{PreProcess,CekMachine,CekValue}.lean and
  Blaster/Optimize/*

Read relevant history, at minimum:

- 784669d79 — initial opt-in specialized CEK prep patch
- 5cb90c553 — explicit action/worklist/join-frame trampoline
- 6254fe9e7 — wave-7 CEK architecture lock merge
- 96074392 — wave-9 deferred evidence merge

Ask one gpt-5.6-sol xhigh read-only architecture subagent to audit the exact
starting interfaces and another fresh/cleared-context sol xhigh subagent to
review the final integration. Sol reviews do not implement. Luna implements.

BASELINE AND CLAIM BOUNDARY

- Controller repository: /Users/angerman/Projects/zw3rk/cabol
- Controller branch: audit/2026-06-17-findings
- Record BASE=$(git rev-parse HEAD) at goal start; do not hard-code a stale hash.
- The controller may advance from unrelated language-family work while lanes
  run. Never merge by assuming HEAD stayed fixed; inspect ancestry and overlap.
- Existing untracked SCRATCH, .scratch, .glm-wo, residual_sc, generated logs,
  and frontend work belong to other work. Never clean, delete, reset, stage, or
  overwrite them.
- productClosed is already 24/24. That counter is not the objective.
- Rebuildable residual Universal Lift is 6/7. bank-09 remains
  universalLiftRebuild=trusted-digest-only.
- bank-09 free leaf remains hard-deferred-by-proof.
- The exact 3x2 observation-congruence theorem remains neither Valid nor
  Falsified. The existing proof-clean observation base and non-vacuity witness
  pass; the semantic proof does not.
- A generated Theorems/full-hypothesis build has already timed out under hard
  caps. It is not a fallback.
- Wave-9's external DAG/certificate route failed because it was not connected
  to actual product semantics. Do not reproduce that failure with a symbolic
  CEK label.

The current generated PreProcess interface creates .prop and .exec separately.
There is no theorem that .prop equals, simulates, or preserves .exec. The H1
target is explicitly a theorem about the actual generated .prop. H1 success
does not establish an on-chain execution-semantics theorem.

EXTERNAL / FRIEND SYMBOLIC CEK POLICY

The friend's CEK has an unknown proof boundary until its source, version, API,
and output format are inspected. If it becomes available, first determine
whether it emits replayable proof/certificate objects and whether an
independently checked semantics connects those objects to the pinned CABOL
CEK. Until that is demonstrated, treat it like Hachi Medus or another
Rosette/SMT symbolic executor:

- It may be used read-only to discover likely paths, branch predicates,
  counterexamples, or state-sharing opportunities.
- Record exact version/source/license and distinguish observed facts from
  inference if it becomes available.
- Differential tests against the pinned CABOL CEK are useful diagnostics.
- Never import its acceptance result, solver proof, serialized DAG, path
  digest, or generated model as a trusted Lean theorem.
- Never use it as an invented evaluator on both sides of the target.
- It changes no proof claim unless its output is replayed by a kernel-checked
  checker whose soundness is connected to the actual product expression.

Current upstream Plutus verified-compilation traces/certifier hints are also
design references only. Their own current documentation states that semantic
equivalence between original and optimized UPLC is not yet guaranteed. Do not
cite an Agda transformation certificate as a CEK execution-soundness theorem.

EXACT H1 TARGET

The exported scoped target remains exactly:

  theorem bank09_product_success_congruence_3x2
      (balBefore balAfter withdrawn : Integer)
      (hObs : bank09ObsEq
        (bank09Representative3x2Ctx balBefore balAfter withdrawn)
        (bank09_pin_of
          (bank09Representative3x2Ctx balBefore balAfter withdrawn))) :
      (isSuccessful
          (applied_bank_09_twin_bank_double_satisfaction_defect.prop
            (bank09Representative3x2Ctx balBefore balAfter withdrawn)) <->
       isSuccessful
          (applied_bank_09_twin_bank_double_satisfaction_defect.prop
            (bank09_pin_of
              (bank09Representative3x2Ctx
                balBefore balAfter withdrawn))))

The observation boundary is exactly seven Integer fields plus two
Option Integer fields:

- bankInputs : Integer
- bankOutputs : Integer
- accountInputs : Integer
- accountOutputs : Integer
- accountInputTokens : Integer
- accountOutputTokens : Integer
- accountInputBalance : Option Integer
- accountOutputBalance : Option Integer
- attackerPayments : Integer

Preserve and build bank09_obs_eq_3x2_witness as the non-vacuity control.
The representative arrangement remains inputs [bank, bank, account] and
outputs [bank-and-attacker-payment, account]. No Isolation-A, field removal,
or arrangement weakening is allowed.

If a compact procedure predicate is used, it must carry the redeemer's expected
balances explicitly because bank09ProgramObs does not contain them:

  bank09ProcedureAccept
    (expectedBefore expectedAfter : Integer)
    (obs : bank09ProgramObs) : Prop

It must encode all ten source rejection gates and compare:

- obs.accountInputBalance = some expectedBefore
- obs.accountOutputBalance = some expectedAfter

An unused matched balance binder, presence-only check, sentinel encoding, or
Integer/Option Integer conflation is a semantic failure.

This target is not an arbitrary-ScriptContext theorem, free-leaf Halt, full
Universal Lift, .prop/.exec equivalence, or product-close result. A scoped H1
Valid leaves product 24/24 and UL 6/7.

IMPLEMENTATION WORKHORSE LAW

Every implementation lane is owned by a middle-manager subagent. The manager:

1. writes a bounded WORK ORDER;
2. dispatches gpt-5.6-luna through the local model fleet;
3. waits under an outer timeout;
4. reads Luna output and metadata;
5. inspects every changed path and commit;
6. runs independent lane tests and negative controls;
7. corrects or rejects the implementation;
8. reports only reviewed commits to the controller.

Preferred Luna dispatch:

  PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
  KICKBACKS_TMUX=1 \
  timeout 1800 \
    /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-copilot.sh \
      --model gpt-5.6-luna --mode impl --effort high \
      --cwd <isolated-worktree> --prompt-file <work-order>

Fallback only if preferred dispatch/auth fails:

  PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
  KICKBACKS_TMUX=1 \
  timeout 1800 \
    /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
      --model gpt-5.6-luna --mode impl --effort high \
      --cwd <isolated-worktree> --prompt-file <work-order>

Record dispatcher, model, mode, effort, command, start/end time, exit code,
response/meta/stderr paths, starting base, changed paths, commits, tests, and
residual dirty paths. A Luna exit 0 is not a PASS. If Luna exceeds a stage's
aggregate cap across retries, stop it; do not convert many short retries into
an unbounded run. The controller must not silently implement the lane itself.

Freeze these aggregate budgets before the first dispatch; lowering a budget is
allowed, raising one requires a later user-authorized goal:

- at most two Luna dispatch attempts per implementation lane and at most 3,600
  seconds cumulative dispatcher wall time per lane;
- Stage 1 named-root core: at most six heavyweight prep/Lake/Lean commands and
  900 seconds cumulative heavyweight wall time;
- Stage 2 direct bank-09 pilot: at most eight heavyweight commands and 1,500
  seconds cumulative heavyweight wall time;
- optional memoization rescue: at most six heavyweight commands and 1,200
  seconds cumulative heavyweight wall time, followed by at most one Stage-2
  rerun with the same eight-command/1,500-second aggregate cap;
- all of H1: at most 28 heavyweight commands and 5,100 seconds cumulative
  heavyweight wall time, including failed and timed-out commands;
- H2 toy fragment: at most six heavyweight commands and 720 seconds cumulative
  heavyweight wall time.

A heavyweight command is any preparation, Lake, Lean, proof, or generated-code
command with a timeout of 60 seconds or more. Record attempted commands before
launch so crashes count. Never rerun an identical failed command without a
specific diagnosed change. The per-command ceilings below and these aggregate
ceilings both apply; the first reached stops the stage.

Before accepting any 2 GiB RSS claim, add or identify a tested wrapper that
starts the command in its own process group, samples the complete descendant
tree, terminates that exact process group when aggregate RSS crosses the
ceiling, and records the crossing. Test the wrapper on a harmless synthetic
parent-plus-child process. An outer `timeout`, shell PID sample, or
after-the-fact `/usr/bin/time` maximum is insufficient. If this enforcement
cannot be demonstrated, classify the resource-bounded pilot Deferred rather
than reporting that the RSS cap held.

Every manager returns:

  LANE / WORKTREE / BRANCH / BASE / LUNA DISPATCHER / LUNA EXIT /
  LUNA OUTPUT+META / REVIEW VERDICT / TIP / COMMITS / CHANGED PATHS /
  TESTS+CAPS+EXIT CODES / AXIOMS / RESOURCE COUNTS / FIRST FRONTIER /
  EVIDENCE / RESIDUAL DIRTY PATHS

WORKTREE SAFETY

Before creating any worktree:

- Record controller branch, HEAD, tracked status, untracked status, and active
  worktrees.
- Require tracked controller state clean or explicitly prove changed tracked
  paths do not overlap. Untracked state may remain and must be preserved.
- Require each proposed worktree path and branch absent. Do not reuse an
  unknown existing directory or branch.
- Create each worktree from the recorded BASE and verify exact HEAD, branch,
  and clean status before dispatch.

Preferred names, subject to absence checks:

- /Users/angerman/Projects/zw3rk/cabol-w10-symcek-core
  branch blaster/harden-w10-symbolic-cek-core
- /Users/angerman/Projects/zw3rk/cabol-w10-symcek-engine
  branch blaster/harden-w10-symbolic-cek-engine
- /Users/angerman/Projects/zw3rk/cabol-w10-bank09-named-root
  branch blaster/harden-w10-bank09-named-root
- /Users/angerman/Projects/zw3rk/cabol-w10-symcek-sound
  branch blaster/harden-w10-symbolic-cek-sound (H2 only, created after H1 PASS)

Do not create all four at once. Follow the stage gates below. Do not run two
implementers in the same cwd. Never push. Never add Co-authored-by,
Generated-by, Assisted-by, or analogous attribution trailers.

ARCHITECTURE CONTRACT — DEFINE BEFORE PARALLEL WORK

The controller and the initial sol xhigh reviewer must write down the exact
interface used by the H1 implementation lanes before Luna edits. The contract
must include:

1. Anchors

- `rawProp`: the body of the pre-existing/imported
  `CabolBlaster.Prepared` actual-product `.prop` declaration, or a separately
  generated baseline declaration produced by the unmodified prep path before
  any named-root patch is applied.
- `namedRoot`: the shared/named representation derived from that exact
  expression.
- `prop_eq_namedRoot`: a kernel-checked equality, not a Boolean check, hash,
  or supplied certificate assertion.

The named-root command must inspect the registered body of that independent
anchor; it may not redeclare, replace, shadow, or regenerate both the anchor
and named root through the same modified path. If a modified prep command must
emit another `.prop`, require a kernel-checked equality from the independently
generated/imported baseline constant to the modified result before using it.
Source identity, UPLC identity, text equality, and digests are necessary
diagnostics but not this bridge.

The meta emitter is untrusted. It may construct an Eq.refl proof term only when
the independently anchored left side and named right side are definitionally
equal. Lean's kernel must reject a mutated node, branch, selector, or root.
`isDefEq` success logged by the elaborator is not enough unless the emitted
declaration itself is checked.

2. Named node representation

- Every node has an exact Lean type and explicit formal parameters.
- Preserve Option Integer; no sentinels.
- Node kinds distinguish terminals, typed observations/selectors, primitive
  operations, comparisons, conditionals, and supported residual CEK helpers.
- A node definition's RHS is the actual derived expression, not a model atom.
- The root is built from named nodes or a structurally shared let/DAG form.
- Stable names aid debugging but are never trusted for correctness.
- Hash-consing may accelerate sharing, but every hash hit is followed by exact
  structural equality. Hash collisions must be harmless.

3. Symbolic CEK state key

For exact-state memoization, use a structurally checked key containing at
least:

  (control, continuation/stack, environment, remaining fuel,
   normalized path condition)

Do not mistake Blaster's expression rewrite cache or cross-branch syntax
sharing for CEK-state memoization. Document alpha/canonicalization rules for
bound variables, environments, stacks, path guards, and commutative guard
sets. A key may omit a component only with a proof that the omitted component
is irrelevant.

Keep three mechanisms distinct in code, counters, tests, and claims:

- exact-state memoization only for states with the same normalized path
  condition and all other key components;
- expression/continuation hash-consing, which may share structurally equal
  syntax across differently guarded branches without claiming that the CEK
  states merged; and
- semantic path merging, which is allowed only with an explicit checked rule
  that combines guarded results and restores the correct parent path
  condition.

States guarded by `p` and `not p` must not alias in the exact-state cache. A
shared join expression reached from those states counts as syntax sharing, not
as one cached symbolic CEK state.

4. Path conditions

- Use a typed structural representation.
- Canonicalize conjunction ordering, duplicates, true, false, and direct
  syntactic negation without an external solver.
- If SMT is used for pruning, every pruned path needs a replayable proof in the
  accepted kernel boundary; otherwise SMT pruning is diagnostic-only and may
  not affect the emitted proof root.
- Joins must retain both branch conditions and results exactly.
- No path is dropped because it looks infeasible to an untrusted heuristic.

5. Resource accounting

Count and log:

- unique symbolic CEK states;
- state-cache hits/misses and collision rechecks;
- branch splits and joins;
- unique named/DAG nodes;
- maximum worklist, continuation, environment, and path-condition sizes;
- fallback residual helpers by kind;
- wall time and peak RSS;
- final root expression size/depth before and after sharing.

These counts are diagnostics and ceiling enforcement, not formal evidence.

STAGED LANE PLAN

STAGE 0 — read-only architecture and baseline

Owner: controller + one gpt-5.6-sol xhigh read-only reviewer.

- Freeze the architecture contract above.
- Confirm exact pinned PlutusCoreBlaster/Lean-blaster revisions.
- Confirm current specialized CEK path and ordinary PreProcess path.
- Confirm the absence of a whole-transform soundness theorem.
- Generate or identify the independent baseline actual-product `.prop`
  declaration before applying named-root changes. Record its fully qualified
  name, module, declaration type, and body digest. Prove that the later pilot
  imports this declaration instead of regenerating or shadowing it.
- Run `#print axioms` on the baseline anchor and every relevant existing
  imported theorem. Enumerate the exact resulting axiom names in the Stage-0
  record and freeze that set as `BASELINE_AXIOMS`. H1/H2 may introduce no
  additional axiom. `sorryAx`, `blasterProven`, local/new axioms,
  `native_decide`, unsafe reflection, and native/external proof oracles are
  forbidden even if they appear elsewhere in the dependency tree.
- Run only cold-start/structural smokes that are already bounded.
- Measure the unmodified bank-09 product prep and record the existing root
  expression size/depth under at most 300 seconds; do not run Theorems.
- Confirm the exact 3x2 Base/witness build and the structural probe guard.
- Produce no formal claim and no status change.

STAGE 1A — proof-carrying named-root core (Luna lane)

Worktree: cabol-w10-symcek-core
Branch: blaster/harden-w10-symbolic-cek-core

Strict ownership:

- a new small Lean fragment/module for named residual declarations and checked
  equality generation;
- a narrow patch/injector script if required;
- a narrow bounded process-group/RSS wrapper and synthetic wrapper test if no
  accepted project wrapper already enforces the cap;
- unit/structural tests for this core;
- no bank-09 integration, docs, status, evidence, Makefile, compiler, or FE.

Every Stage-1A preparation, Lake, or Lean command has a 180-second wall-clock
and 1 GiB aggregate descendant-RSS ceiling in addition to the six-command/
900-second stage aggregate. Enforce RSS with the tested process-group wrapper;
an after-the-fact measurement is not a passing bound.

First implement a tiny synthetic UPLC/CEK fixture with:

- two symbolic typed observations;
- at least two branch splits;
- a shared continuation after rejoin;
- one Option Integer observation;
- success and error terminals.

Required result:

  synthetic.prop x = syntheticNamedRoot x

checked by the kernel, plus a small success-equivalence theorem through the
named nodes. Generate/register the synthetic `.prop` baseline before applying
the named-root emitter, then have the emitter inspect that declaration body.
The original/synthetic raw expression and named root must not be aliases of an
invented evaluator or two outputs silently mutated by one modified path.

Mandatory negatives:

- reverse one branch edge;
- swap two same-typed selectors;
- change `some x` to `none`;
- delete a dependency;
- mutate a node while retaining its name/hash metadata;
- duplicate/reorder nodes harmlessly and verify canonical output is stable;
- force a synthetic structural-key collision and verify exact equality rejects
  or safely separates it.

PASS only if positives build, every semantic negative fails for the intended
reason, output is deterministic, and #print axioms introduces nothing beyond
the frozen `BASELINE_AXIOMS` set.

OPTIONAL STAGE 2R SPECIFICATION — memoized symbolic CEK rescue (Luna lane;
read this design now, but do not implement it before the direct G2.1 pilot
measures a duplication frontier)

Worktree: cabol-w10-symcek-engine
Branch: blaster/harden-w10-symbolic-cek-engine

Strict ownership:

- scripts/blaster_prep_cek.patch;
- scripts/test_blaster_prep_cek_patch.sh;
- narrowly necessary manifest runner flag/wiring tests;
- no bank-09 proof module, docs, status, evidence, Makefile, compiler, or FE.

This lane is not a prerequisite for the direct named-root experiment. Dispatch
it only if G2.1 shows, with structural state/node counts, that the independently
anchored named-root path fails specifically because exact repeated symbolic
states or repeated branch syntax exhausts a fixed ceiling. If G2.1 exposes no
such duplication, or the failure is simply a monolithic opaque expression,
classify H1 Deferred and do not use this rescue.

Add an opt-in experimental mode; do not change product defaults. The mode must:

- retain the existing worklist/trampoline semantics;
- memoize structurally checked symbolic CEK states;
- hash-cons exact branch/join/node expressions;
- record normalized structural path conditions;
- expose a callback/data boundary that the Stage-2 named-root integration can
  use to emit named nodes;
- fail closed on unsupported states or ceilings;
- leave the existing PREP_CEK mode behavior and tests unchanged.

Do not merely add a generic Expr cache. Show separately that:

- two executions with an identical normalized path condition and identical
  full state key reach one checked cached state;
- `p` and `not p` states remain distinct exact-cache entries; and
- structurally equal continuation/join syntax across those guarded branches
  can be hash-consed without claiming a semantic state merge.

Required resource ceilings for every pilot run:

- at most 4,096 unique symbolic CEK states;
- at most 512 materialized branch/DAG nodes;
- at most 128 typed observation/leaf bindings;
- at most 2 GiB peak RSS;
- at most 300 seconds wall clock per preparation command;
- no unbounded Lean/Lake process and no cap increase in this wave.

Enforce ceilings in the implementation. Peak RSS must be measured and the
manager must terminate the exact process group if the RSS ceiling is crossed.
Do not rely only on an after-the-fact `/usr/bin/time` report.

Mandatory engine negatives:

- same hash/different state payload does not alias;
- different fuel does not alias;
- different continuation/environment does not alias;
- path condition polarity changes the key;
- alpha-equivalent state canonicalizes consistently;
- branch reversal changes the named root;
- ceiling crossing returns an explicit bounded Deferred diagnostic;
- unsupported fallback cannot silently become success/error or disappear.

STAGE 1 REVIEW AND INTEGRATION GATE

The controller reviews Stage 1A independently. A fresh sol xhigh reviewer must
examine its diff without relying on Luna's explanations and answer:

- Does the named equality bind the actual expression, or only two invented
  representations?
- Can a metadata/hash collision manufacture equality?
- Does any proof depend on sorry, local axiom, native code, unsafe reflection,
  external solver acceptance, or generated full hypotheses?
- Do the negatives actually mutate semantics rather than cardinality only?
- Did aggregate retry time/RSS remain within caps?

Only the reviewed Stage-1 PASS commit may be integrated into a fresh Stage-2
worktree. The optional Stage-2R engine does not gate this direct pilot. Do not
create Stage 2 on a partial/failing Stage 1A lane. Review conflicts rather than
auto-resolving. Preserve semantic commit boundaries.

STAGE 2 — actual bank-09 named-root pilot (Luna integration lane)

Worktree: cabol-w10-bank09-named-root
Branch: blaster/harden-w10-bank09-named-root

Create it from recorded BASE only after Stage 1 PASS, then merge only the
accepted Stage-1A tip with an explicit merge commit. Verify exact ancestry and
clean state before Luna dispatch. Do not merge or require Stage 2R before the
direct G2.1 measurement.

Strict initial ownership:

- necessary proof-carrying PreProcess/CEK patch integration;
- a new test/blaster_bank09_deep_pin named-root/proof module;
- one or two narrowly named bounded runner/structural scripts;
- no status/docs/evidence/Makefile until the exact semantic gate passes.

Bounded order — do not reorder or skip:

G2.0 Baseline

- Verify the bank-09 CABOL fixture and generated UPLC/Prepared source identity.
- Import and inspect the exact independently generated Stage-0 actual-product
  `.prop` declaration. Fail if the integration lane shadows, replaces, or
  regenerates it through modified prep code.
- Build only the proof-clean Base and bank09_obs_eq_3x2_witness under 120s.
- Run the existing structural congruence-probe guard.

G2.1 Named-root preparation

- Run the opt-in proof-carrying symbolic CEK prep under 300s, 2 GiB RSS,
  4,096-state, 512-node, and 128-binding ceilings.
- Inspect the already registered independent actual-product `.prop` body and
  emit named root/nodes without redeclaring that anchor.
- Emit a kernel-checkable `actual_product_prop_eq_named_root` declaration whose
  LHS is the fully qualified imported/baseline product constant. If any
  modified prep result is involved, first kernel-check its equality to that
  independent baseline.
- Do not run generated Theorems, PreparedDeep, TheoremsDeep, or full
  UniversalLift.
- If a ceiling is crossed, record the first frontier and determine whether
  exact repeated symbolic states or repeated branch syntax caused it. Only a
  demonstrated duplication frontier may open Stage 2R. If no such frontier is
  present, stop H1 as Deferred. If only a monolithic opaque root is emitted
  with no measurable reusable symbolic structure, stop H1 as Deferred. Do not
  raise a cap.

G2.1R Optional measured rescue and one rerun

- Only after the direct G2.1 failure satisfies the Stage-2R entry condition,
  dispatch and review Stage 2R under its frozen aggregate budget.
- A fresh sol xhigh reviewer must verify all state-key components, the
  separation of exact-state caching from cross-branch syntax sharing, path
  polarity controls, collision rechecks, and process-group RSS enforcement.
- If Stage 2R passes, integrate it into a fresh Stage-2 rerun worktree anchored
  to the same independent baseline declaration. Permit exactly one rerun of
  G2.0/G2.1 under the separate rerun aggregate budget.
- If the rescue or rerun fails, classify H1 Deferred at the earliest direct or
  rescued frontier, whichever is more informative. Do not attempt another
  cache, solver, cap increase, or engine.

G2.2 Equality and dependency audit

- Build only the generated named-root equality/audit module under 300s.
- Require a live olean and #print axioms.
- Compute transitive dependencies from the named root and prove/check that the
  raw bank-09 decision uses all nine typed observations before arrangement
  specialization.
- Then specialize with kernel-proved component equations. Every eliminated
  dependency must carry a checked equality; do not hide it with a concrete
  nine-field table or ceremonial declaration.
- Confirm the final representative/pin asymmetry is exactly the intended
  attackerPayments path while shared observations rewrite through hObs.

G2.3 Exact semantic theorem

- Build the exact bank09_product_success_congruence_3x2 theorem under 300s.
- The proof must rewrite actual .prop through the named-root equality.
- hObs must be genuinely consumed; deleting it must make the theorem fail.
- Preserve and build bank09_obs_eq_3x2_witness.
- Print axioms for every exported theorem.

G2.4 Controls

Against the actual bank-09 generated named graph, independently test:

- swap accountInputBalance and accountOutputBalance selectors while preserving
  their Option Integer type;
- reverse one success/error branch edge;
- remove attackerPayments from the root dependency;
- change attackerPayments threshold or terminal meaning;
- mutate a non-root node while keeping metadata/root name/hash text;
- if and only if Stage 2R was integrated, change one
  fuel/continuation/environment component in a memoized state;
- alpha-rename and reorder independent definitions without semantic change;
- reproduce a no-premise representative/pin asymmetry if kernel-provable
  (e.g. withdrawn above the payment threshold); do not invent it if the exact
  proposition does not close.

Every semantic mutation must either break the generated equality or the final
proof. Harmless alpha/node-order changes should remain deterministic.

H1 GO / NO-GO

H1 PASS requires all of:

- the independently generated/imported baseline actual `.prop` is the LHS
  anchor and was not shadowed, regenerated by the modified emitter, or replaced
  by an invented model;
- named root/nodes are nontrivial and structurally shared;
- `actual_product_prop_eq_named_root` kernel-checks live;
- the exact scoped 3x2 congruence theorem builds live;
- hObs is genuinely used;
- non-vacuity witness builds;
- all semantic negatives applicable to the mechanisms actually landed reject,
  and harmless determinism controls pass; Stage-2R-specific controls are
  required exactly when Stage 2R was integrated;
- state/DAG/binding/RSS/wall ceilings hold;
- axiom audit contains exactly a subset of frozen `BASELINE_AXIOMS` and adds
  no axiom;
- no generated Theorems/full hypotheses/Isolation-A/proof escape.

H1 DEFERRED if any required equality/theorem times out, exceeds a ceiling,
requires full monolithic unfolding/blaster, or cannot expose genuine selector
cutpoints. Record the first exact unreduced state/node/expression frontier.
The single Stage-2R rescue is allowed only at its measured duplication entry
gate. Otherwise do not pivot in the same goal to more time, more fuel, full
Theorems, external SMT acceptance, a synthetic certificate, another cache, or
another unconnected evaluator.

H1 FALSIFIED only if a kernel-checked counterexample proves the exact scoped
theorem false. A timeout, failed tactic, or external solver model is not enough.

STAGE 3 — H2 execution-soundness research, only after H1 PASS

Create cabol-w10-symcek-sound only after the controller and cleared-context sol
xhigh reviewer both accept H1. Do not make UL 7/7 depend on an unstarted H2
claim.

H2 must reify, rather than reason directly about meta-level Lean Expr:

- typed symbolic values/expressions;
- symbolic CEK control, environment, continuation, fuel, and path condition;
- concretization under a typed valuation;
- supported builtin/residual-helper semantics;
- symbolic step/worklist/join semantics;
- a checker or total function suitable for induction.

Target theorem shape:

  theorem symbolicCek_sound
      (fuel : Nat) (s : SymState) (rho : Valuation)
      (hRho : Satisfies rho s.pathCondition) :
      concretizeResult rho (runSymbolic fuel s) =
        runSteps fuel (concretizeState rho s)

The exact relation may use success/error refinement or a result type if total
equality is inappropriate, but it must state fuel, errors, unsupported cases,
and branch joins explicitly. No theorem may quantify over a symbolic evaluator
and then define concrete semantics by calling the same evaluator.

First H2 falsifier is a tiny fragment only:

- variable/constant/lambda/apply/force;
- IfThenElse with two symbolic Integer comparisons;
- one Option/Data projection;
- one shared continuation join;
- at most 64 states and 32 DAG nodes;
- 180s build cap and 1 GiB RSS.

Prove one-step correspondence, then bounded-run correspondence by induction on
fuel. Add wrong-branch, wrong-fuel, wrong-environment, and wrong-builtin
negative controls. If this tiny fragment cannot be proved without axioms or an
invented concrete semantics, stop H2 and document the architecture boundary.

Only after the toy theorem passes may H2 inventory the exact bank-09 CEK
construct/builtin fragment. Do not claim bank-09 .prop/.exec equivalence until
every actually reachable construct is covered and the initial-state/input
conversion bridge is proved.

UNIVERSAL LIFT GENERALIZATION — AFTER H1, SEPARATE CLAIM GATE

H1 scoped Valid does not make UL 7/7. After H1 PASS:

1. Have sol xhigh inventory what the existing UniversalLift theorem quantifies
   over and which arrangements/context shapes are not covered by the 3x2
   theorem.
2. Produce a finite arrangement/dependency decomposition only if formally
   justified by the existing bounded helpers and hypotheses.
3. Require a named-root equality and observation-congruence proof for every
   admitted arrangement class, or prove one genuinely arbitrary-context
   theorem. Do not extrapolate from one representative.
4. Rebuild a fresh bank-09 UniversalLift package through the durable bounded
   runner. Require a live olean and receipt.
5. Only then may UL move from 6/7 to 7/7.

If the arrangement space is not finitely covered, the arbitrary theorem still
needs monolithic unfolding, or the live UL package times out, keep UL 6/7 and
record the exact boundary. A scoped H1 PASS is still useful research progress
but not a counter change.

ABSOLUTE PROHIBITIONS

- No direct or transitive import of generated CabolBlaster.Theorems,
  TheoremsDeep, PreparedDeep, PropSpecDeep, or full generated Obligations.
- No generated full/source hypotheses premise.
- No Isolation-A, PROCEDURE-field removal, empty residual, pure-ACCEPT close,
  model-leaf theater, or arrangement weakening.
- No sorry, admit, new axiom, blasterProven, unsafe proof escape,
  native_decide/native oracle, opaque assumed equivalence, or trusted external
  evaluator result.
- No invented evaluator/model on both sides of the target.
- No root/node/hash equality as semantic soundness. Hashes are evidence
  integrity metadata only; structural payloads are rechecked.
- No unchecked JSON/SMT/Rosette/external CEK trace as a formal result.
- No hand-rolled cryptography. Use system SHA-256 only for evidence integrity.
- No unbounded lake/lean, no cap increase, no hidden progress through `tail`,
  and no aggregate retry evasion.
- No default product behavior change until opt-in pilot and compatibility gates
  pass; even then, require explicit controller review.
- No push without user permission. No force-push. No attribution trailers.
- Never wipe unrelated controller/worktree dirt.

TDD, AXIOMS, AND TRUST AUDIT

- Red/green controls accompany every node/state/proof feature.
- Never change an existing expected test to accept broken semantics.
- Add a dedicated axiom-audit module for every exported equality, named-root
  theorem, congruence theorem, and H2 theorem.
- The audit runner builds live, parses #print axioms output, permits only the
  exact Stage-0 `BASELINE_AXIOMS` set, rejects every newly introduced axiom,
  rejects sorryAx/local axioms, and rejects missing theorem names. Preserve the
  enumerated baseline set in the durable evidence rather than referring to an
  undefined project allowlist.
- Audit imports transitively for prohibited generated modules.
- Scan accepted sources for sorry/admit/axiom/unsafe/native_decide/
  blasterProven/source_hypotheses and absolute paths.
- Inspect full diffs and run git diff --check before every accepted commit.
- Keep files small and split generated fragments/checkers coherently.

EVIDENCE AND FINAL INTEGRATION

Only after a semantic result or definitive bounded no-go:

- Write one concise dossier under
  lode/critical-review/bank09-symbolic-cek-2026-08-08/.
- Preserve exact raw bounded logs used for the verdict and record SHA-256,
  byte counts, commands, caps, exit codes, elapsed time, peak RSS, state/node
  counts, and olean paths/digests.
- Add a machine-readable receipt only if it adds a new live artifact or durable
  Deferred boundary. It must say exactly what was and was not proved.
- Add Makefile targets only for durable accepted runners/checks and document
  them with `##`; do not add placeholder targets for skipped work.
- Regenerate status only if the registry inputs change. Expect product 24/24.
- Keep UL 6/7 unless the separate generalization gate fully passes.

Before controller merge, run a fresh cleared-context sol xhigh review of:

- every accepted commit and complete diff;
- actual .prop anchor and definitional equality;
- memo/state/path-condition key correctness;
- dependency and negative-control quality;
- axiom/import trust boundary;
- resource accounting and cap compliance;
- claim wording and counters.

Merge only reviewed PASS commits. Prefer small semantic merge commits. Recheck
the live controller ancestry and unrelated concurrent changes first. After
merge run the smallest relevant tests plus:

- make test-blaster-bank09-congruence-probe
- new symbolic-CEK patch/core/negative tests
- new named-root equality and axiom gates (only if landed)
- make test-blaster-status
- make test-blaster-integrity when evidence/status changes

Use the durable hard-timeout wrappers for every Lake/Lean target. Report exact
commands and outcomes. If a check is skipped, say why and name the smallest
next useful check.

FINAL VERDICT LANGUAGE

Use exactly one H1 classification:

- VALID-SCOPED — exact 3x2 theorem live with proof-carrying named root;
- FALSIFIED-SCOPED — exact theorem disproved by kernel-checked counterexample;
- DEFERRED — bounded route did not close, with exact first frontier.

Separately report:

- symbolic CEK engine status: toy-only / bank09-named-root / sound-fragment;
- .prop/.exec bridge status: absent / toy-fragment / bank09-complete;
- productClosed: 24/24 unless independently changed by another authorized goal;
- Universal Lift: 6/7 unless the separate full gate genuinely passes;
- free leaf: hard-deferred-by-proof unless a separate live proof changes it.

Do not say “symbolic CEK solved bank-09” unless the exact scope and bridge are
stated immediately. Formal honesty dominates apparent progress.
```

---

## Short form

```text
/goal Blaster wave-10 proof-carrying symbolic CEK: inspect an independently generated/imported exact bank-09 `.prop`, emit hash-consed named residual nodes, and kernel-check equality from that untouched anchor to the named root. Use Luna via middle-manager subagents in isolated worktrees; sol xhigh for architecture/final review. First attempt the direct named-root route and exact 3x2 observation-congruence theorem under 4096-state/512-node/128-binding/2GiB/300s caps and strong semantic mutations. Add structurally checked CEK-state memoization only as one optional rescue after a measured duplication frontier; otherwise stop Deferred. Only after scoped PASS, attempt a tiny reified symbolicCek_sound theorem and separately assess arbitrary-context/UL coverage. No Theorems/full hypotheses, Isolation-A, sorry/axioms/native oracle, trusted hashes, external CEK/SMT proof, unbounded Lake, push, or attribution trailers. Keep product 24/24 and UL 6/7 unless live artifacts genuinely change them. See lode/GOAL-PROMPT-WAVE10-SYMBOLIC-CEK.md.
```
