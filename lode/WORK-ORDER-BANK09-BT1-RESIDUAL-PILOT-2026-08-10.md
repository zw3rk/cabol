Execute the bank-09 B-T1 proof-producing residual-refinement pilot. Use Luna
as the implementation workhorse through one reviewing middle-manager. Do not
start implementation until B-T0 has independently passed and its accepted,
origin-qualified worklist-prefix artifact records the exact
`cabolRunDataListOpResidual` suspension at fuel 9776. B-T0 is provenance and
fragment-inventory evidence, never a semantic proof premise. Formal honesty
dominates progress. Continue autonomously through bounded TDD, implementation,
independent review, evidence, integration, tests, and focused local commits.
Never push or deploy.

# Mission

Determine under fixed caps whether a proof-producing named partial evaluator
can cross the exact bank-09 residual-helper boundary on both the representative
and pin sides and reach a meaningful PROCEDURE observation/gate without a full
symbolic CEK.

The desired pilot result is not the final 3x2 congruence theorem. It is a
checked chain from the untouched imported product `.prop` through the exact
NullList helper into at least one real, named bank-09 continuation cutpoint on
both sides. A scoped pass may justify a separately bounded completion lane.

# Read first

Read fully before planning, dispatching, editing, or running Lean:

- all applicable global and repository `AGENTS.md` / `CLAUDE.md` instructions;
- `lode/FULL-COMPLETION-STATUS.md`;
- `lode/BLASTER_NEXT.md`;
- `lode/GAPS.md`;
- `lode/BLASTER_STATUS.json`;
- `lode/FABLE5-BANK09-CEK-HELP-2026-08-09.md`;
- `lode/FABLE5-BANK09-CEK-RESPONSE-2026-08-10.md`;
- `lode/critical-review/bank09-cek-trace-2026-08-09/README.md`;
- the accepted B-T0 dossier, raw artifact, receipt, validator, and complete
  independent review;
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/README.md` and every
  preserved Stage-0 provenance file it routes to;
- `lode/critical-review/bank09-symbolic-cek-retry-2026-08-09/README.md`;
- `lode/critical-review/bank09-congruence-certificate-2026-08-08/README.md`;
- `lode/critical-review/bank09-option-checker-2026-08-09/README.md`;
- `lode/critical-review/bank09-committed-root-2026-08-09/README.md`;
- `test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean`;
- `test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean`;
- `test/blaster_bank09_deep_pin/PinnedConversion.lean`;
- `test/blaster_bank09_deep_pin/PreparedComposed.lean`;
- `scripts/blaster_prep_cek.patch`;
- `scripts/cabol_residual_eq_lemmas.lean.fragment`;
- all `scripts/cabol_cek_*.lean.fragment` files relevant to the measured
  continuation;
- `scripts/run_blaster_manifest.sh` and `scripts/run_lake_timeout.sh`; and
- the pinned PlutusCore PreProcess, CekMachine, and CekValue sources actually
  used by the preserved product.

Inspect relevant git history, the accepted B-T0 commits, current controller
HEAD, worktrees, tracked/untracked state, and active processes. Do not assume a
hash or branch tip from this work order remains current.

# Prerequisite gate

Before creating an implementation lane, require all of the following:

- B-T0 is durably classified PASS-SCOPED after manager tests and cleared-context
  Sol review;
- its exact bank-09 replay terminates with `complete=false` and
  `stopKind=residual-helper`;
- the helper is exactly `cabolRunDataListOpResidual`;
- remaining fuel is exactly `9776`;
- operation is the exact structural natural literal `2`;
- stack and list are exact structural typed expressions rather than snippets;
- returned, checked, and installed product expressions compare exactly;
- the product body remains 4,456,457 bytes with SHA-256
  `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917`;
- the artifact does not label the suspension Halt/Error and makes no proof or
  H1 claim; and
- the accepted B-T0 commit is available for ancestry-checked integration.

If any prerequisite is absent, stop without Lean/Lake or implementation. Write
a concise decision memo naming the missing artifact and leave B-T1 blocked.
Do not repair B-T0 in the B-T1 lane, duplicate its active worktree, weaken its
acceptance gates, or implement B-T1 in the controller to bypass Luna quota.

# Claim boundary

At goal start freeze:

```bash
BASE=$(git rev-parse HEAD)
```

Record the current values rather than assuming the following have changed:

- `productClosed = 24/24`;
- residual Universal Lift `6/7`;
- bank-09 Universal Lift `trusted-digest-only`;
- bank-09 free leaf `hard-deferred-by-proof`;
- Wave-9/H1 `DEFERRED`, not falsified;
- Lane C not created;
- symbolic CEK not started; and
- `.prop`/`.exec` bridge absent.

This pilot may only become `PASS-SCOPED` or `DEFERRED`. It may not classify H1
unless it unexpectedly produces the complete exact theorem and every existing
H1 gate passes. A timeout, unsupported fragment, cap crossing, tactic failure,
or implementation error is DEFERRED, never falsification.

# Workhorse and review law

The controller coordinates; Luna implements. Spawn one middle-manager subagent
for the lane. The middle-manager must:

1. create a fresh isolated worktree from recorded `BASE` after confirming the
   chosen branch/worktree names do not exist;
2. integrate only the independently accepted B-T0 commits after ancestry and
   path-overlap checks;
3. freeze the module layout, allowed paths, command ledger, tests, and expected
   negative reasons in a bounded work order;
4. dispatch Luna;
5. wait under an outer timeout;
6. inspect Luna's full response, metadata, stderr, diff, commits, and residual
   dirt;
7. independently run every positive, negative, provenance, determinism, and
   axiom gate; and
8. reject or repair the result without increasing the frozen budgets.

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

Fallback only if that adapter is unavailable or quota-blocked:

```bash
timeout 1800 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
    --model gpt-5.6-luna --mode impl --effort high \
    --cwd <worktree> --prompt-file <work-order>
```

At most two Luna dispatch attempts and at most 3,600 seconds total dispatcher
wall time. A quota rejection consumes an attempt. Record dispatcher, exact
model/mode/effort, command, timestamps, exit status, response/meta/stderr
paths, base, tip, commits, changed paths, tests, and dirt. Exit 0 is not
acceptance.

Use fresh Sol high/xhigh read-only reviewers for the frozen architecture and
final complete diff. Reviewers do not implement. Never run two implementers in
one cwd. Never add `Co-authored-by`, `Generated-by`, `Assisted-by`, or analogous
trailers.

# Suggested isolated lane

Choose fresh names after checking they do not exist, for example:

- worktree: `/Users/angerman/Projects/zw3rk/cabol-bank09-residual-pilot`
- branch: `blaster/bank09-residual-pilot-20260810`

Before Luna dispatch, the manager must choose and freeze the smallest path ACL.
Prefer a new focused test/fixture directory plus narrowly named runner/emitter
scripts and one Make target. Do not grant broad write access to `src/`, other
Blaster lanes, language-family frontend paths, existing evidence, or status
files. Managers alone write accepted dossiers/status after review.

# Stage P0 — proof-clean observation seam

Use TDD. Before importing the heavy product, prove the apparent specialization
facts for arbitrary `balBefore`, `balAfter`, and `withdrawn`:

- the first eight `bank09ProgramObs` fields of the representative and pin are
  equal;
- exact component equations show `accountInputBalance = some balBefore` and
  `accountOutputBalance = some balAfter` on both representative and pin;
- `bank09ObsEq representative pin` is equivalent to equality of only
  `attackerPayments`; and
- the existing closed witness at `(0,0,1)` still builds.

Required theorem shape:

```lean
theorem bank09_rep_pin_obs_iff_attacker
    (balBefore balAfter withdrawn : Integer) :
    bank09ObsEq
        (bank09Representative3x2Ctx balBefore balAfter withdrawn)
        (bank09_pin_of
          (bank09Representative3x2Ctx balBefore balAfter withdrawn)) ↔
      (bank09ProgramObs.ofContext
          (bank09Representative3x2Ctx
            balBefore balAfter withdrawn)).attackerPayments =
      (bank09ProgramObs.ofContext
          (bank09_pin_of
            (bank09Representative3x2Ctx
              balBefore balAfter withdrawn))).attackerPayments := by
  ...
```

If this equivalence does not close under a small diagnosed proof, classify P0
DEFERRED, preserve the individual component results, retain full `hObs`, and
continue to P1. The decomposition is a proof-context optimization, not a
prerequisite for the imported-root proof. Do not force it or use it as a
premise.

P0 budget:

- at most two heavyweight commands;
- 120 seconds per command;
- 200 seconds cumulative.

# Global heavyweight ledger

The P0-P3 ledger has an overall ceiling of 16 heavyweight charges and 2,600
seconds cumulative elapsed time. A heavyweight charge is every Lean, Lake,
preparation, proof, or generated-code invocation, whether direct or hidden in
`sh -c`, `make`, a runner, or another script. Sequential invocations count
separately. A malformed or pre-launch heavyweight request also consumes one
charge. Record every charge atomically before launch. Never bundle commands to
evade the count or rerun an unchanged failed command. Both the stage ceiling
and global ceiling apply; the first one reached stops the experiment.

# Stage P1 — exact imported root factoring

Import, inspect, and retain the untouched origin-qualified declaration:

```lean
CabolBlaster.Prepared.
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
```

Require its exact type, safe status, owning module, preserved source/olean/body
provenance, pins, levels, and absence of metavariables or loose bound variables.
Reject a current-module declaration, shadow, regeneration, local alias used as
the source, or any changed anchor.

Derive from its `DefinitionVal.value` only:

```lean
Bank09Root.stack  : ScriptContext -> Stack
Bank09Root.inputs : ScriptContext -> List Data
```

and a fresh checked theorem:

```lean
theorem bank09_product_root (ctx : ScriptContext) :
    CabolBlaster.Prepared.
        applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx =
      cabolRunDataListOpResidual 9776
        (Bank09Root.stack ctx) 2 (Bank09Root.inputs ctx) := by
  rfl
```

The emitter may derive only the RHS factors. It may not generate both sides,
recreate the product declaration, or merely log `isDefEq`. Emit checked,
transparent, exactly typed definitions in dependency order. Hashes may be
lookup buckets only; recheck exact normalized structural equality on every
hit. Reject collisions safely.

P1 budget:

- at most four heavyweight commands including malformed requests;
- 180 seconds per command;
- 600 seconds cumulative;
- no unchanged retry after failure;
- no cap increase.

# Stage P2 — independent two-sided helper refinement

Prove exact nonempty input-spine equations independently for:

- `bank09Representative3x2Ctx balBefore balAfter withdrawn`; and
- `bank09_pin_of` that representative.

Then use only the exact imported root theorem and the existing generic
`cabolRunDataListOpResidual_null_cons` theorem to prove separate equations:

```lean
theorem bank09_rep_root_continue ... :
  product.prop representative =
    cabolContinueValue 9776 (Bank09Root.stack representative)
      (CekValue.VCon (Const.Bool false)) := by
  ...

theorem bank09_pin_root_continue ... :
  product.prop pin =
    cabolContinueValue 9776 (Bank09Root.stack pin)
      (CekValue.VCon (Const.Bool false)) := by
  ...
```

Here `product.prop` is only a readable abbreviation for the exact imported
FQN; the actual theorem statements and evidence must retain origin.

Write red mutation controls first:

- replacing either nonempty spine with `[]` must not retain the false-result
  theorem and should select the `Bool true` helper equation;
- mutating a reachable stack term while the imported LHS and theorem target
  remain fixed must break equality;
- changing op `2` to another op must break the exact theorem;
- if the implementation uses hashing, same-hash/different-expression lookup
  must be rejected structurally; otherwise record a source scan showing that
  no hash-identity acceptance path exists;
- current-module/shadowed source must be rejected; and
- if decorative metadata exists, duplicates may not affect accepted
  definitions; otherwise record that the category is absent rather than
  claiming it passed.

If either exact side cannot cross the helper independently, stop DEFERRED. Do
not begin the continuation pilot.

P2 budget:

- at most four heavyweight commands including malformed requests;
- 180 seconds per command;
- 600 seconds cumulative;
- no cap increase and no unchanged retry.

# Stage P3 — proof-producing continuation pilot

Reuse the concrete pinned CEK semantics and existing checked `runSteps`, frame,
eight-step `IfThenElse`, data/list, pair, integer, force, and `ifBound` lemmas.
Do not create `SymValue`, `SymEnv`, `SymFrame`, `SymStack`, `SymState`, path
conditions, memoization, or a new evaluator.

The untrusted generator may emit:

- transparent, exactly typed named CEK-state cutpoints;
- small kernel equality theorems between consecutive cutpoints;
- checked symbolic Boolean branches when a guard cannot be concretized; and
- `isSuccessful` equivalences where exact whole-state equality is stronger
  than the target needs.

Every checkpoint must:

- be transitively reachable from the exact imported side;
- record exact input/output state heads and remaining fuel;
- strictly reduce CEK fuel or discharge a named residual-helper suspension;
- use a named existing or newly proved safe semantic equation;
- preserve branch polarity and exact Halt/Error distinctions; and
- kernel-check independently of generator assertions.

Pilot caps:

- at most 1,024 proven CEK fuel decrement on any root-to-leaf path, separately
  for each side;
- a shared prefix is charged once per side; after a symbolic branch, each
  successor path has its own 1,024 ceiling;
- at most 32 named checkpoints;
- at most 16 symbolic branch nodes;
- at most 4 MiB total generated Lean source;
- at most six heavyweight commands including malformed requests;
- 240 seconds per command;
- 1,200 seconds cumulative heavyweight elapsed time;
- no cap increase and no unchanged retry.

Instrument and record expression size/depth, fuel, helper/builtin head,
checkpoint count, branch count, source bytes, wall time, and first unsupported
construct. Do not claim aggregate descendant RSS compliance.

P3 PASS-SCOPED requires all of:

- both exact imported sides remain the roots of the proof chain;
- the original `cabolRunDataListOpResidual` occurrence is eliminated;
- there is positive kernel-checked CEK fuel decrease on both sides;
- at least one meaningful bank-09 observation or rejection-gate boundary is
  reached on both sides;
- expression size and depth are recorded for every accepted cutpoint, without
  requiring them to decrease;
- representative and pin use the same derived semantic cutpoint shape rather
  than two hand-authored answers;
- at least one real mutation of each semantic category actually reached by the
  pilot breaks checking: branch polarity when a branch exists, comparison
  threshold when a comparison exists, Halt/Error when both terminals exist,
  observation removal when a live observation exists, and reachable checkpoint
  mutation always;
- categories absent from the reached fragment are recorded as untested, never
  passed;
- alpha-renaming and independent-definition reordering remain deterministic;
- a clean deterministic rerun reproduces accepted source/artifact content;
- every declaration is safe and checked; and
- authoritative axiom sets stay within
  `{propext, Classical.choice, Quot.sound}`.

Stop P3 DEFERRED at the first exact frontier if:

- a reachable helper/builtin lacks a checked semantic equation;
- 1,024 steps pass without a stable gate/observation boundary;
- branches, checkpoints, generated source, commands, or time hit a cap;
- branch growth is superlinear before useful gates;
- a checkpoint fails after one diagnosed source change; or
- completing the pilot requires a new symbolic CEK, path pruning, external
  solver, trusted trace, or invented source predicate.

Do not silently open a full-summary lane. Record measurements and stop.

# Optional P4 — observation summary, only if already reached within caps

Do not make this a condition for pilot PASS. If P3 naturally exposes all ten
gates without expanding any cap, it may derive:

P4 has no independent budget. Every P4 generation, Lean, Lake, proof, and
exact-theorem invocation is charged against both the remaining P3 allowance of
six commands / 1,200 seconds and the global allowance of 16 commands / 2,600
seconds. If either allowance is exhausted, skip P4 and report it unattempted.

```lean
def Bank09Summary.accept
    (expectedBefore expectedAfter : Integer)
    (obs : bank09ProgramObs) : Prop := ...
```

and checked representative/pin `isSuccessful ↔ Bank09Summary.accept`
theorems. The summary must be derived from the product proof chain, preserve
both `Option Integer` fields, retain expected-before/after explicitly, and
encode all ten rejection gates. It may not be written from the desired source
truth table and then placed on both sides.

If the summary bridge completes, use full `hObs` explicitly:

```lean
theorem bank09_summary_congr ... (hObs : bank09ObsEq rep pin) :
    Bank09Summary.accept b0 b1 (bank09ProgramObs.ofContext rep) ↔
    Bank09Summary.accept b0 b1 (bank09ProgramObs.ofContext pin) := by
  unfold bank09ObsEq at hObs
  rw [hObs]
```

Only then may the manager attempt the exact 3x2 theorem inside the remaining
frozen budget. Its absence is not a pilot failure.

Replace the weak “deleting `hObs` breaks the tactic” control with a real
kernel-checked countercontrol after the bridge exists. Test the hypothesis
`balBefore=0`, `balAfter=0`, `withdrawn=1001`, where static inspection predicts
the representative's 1,000-lovelace continuation and the pin's dedicated
payout differ. If the product bridge does not prove that divergence, report
the result honestly and do not invent a counterexample.

# Symbolic CEK decision gate

Do not implement a symbolic CEK in this goal. Recommend a separate follow-on
only if P3 measurements show that the first blocker is one of:

- guarded branch expansion beyond the fixed node cap;
- repeated symbolic CEK states that safe named factoring cannot share; or
- a reachable helper family whose individual refinement proofs are
  demonstrably non-compositional.

Ordinary elaboration cost, missing source provenance, invalid emitted Lean,
an unsupported single helper, B-T0 defects, or UniversalLift/free-leaf closure
do not justify symbolic CEK.

If justified, end with a paste-ready follow-on architecture beginning with a
pure `SymTree` semantics and theorems `symStep_sound` and fuel-inductive
`symRun_sound`. Do not start path pruning, worklists, memoization, or
hash-consing before that kernel.

# Trust and prohibitions

Absolute requirements:

- imported product `.prop` remains independently generated, immutable, and
  origin-qualified;
- every emitted definition and theorem is checked by Lean's kernel;
- `Lean.collectAxioms` is authoritative for every exported result;
- hashes, JSON, trace records, canonical bytes, and external model output are
  evidence only;
- exact structural equality is rechecked after every hash lookup;
- mutations hold the imported anchor and theorem target fixed;
- product behaviour and defaults remain unchanged; and
- all Lean/Lake/preparation commands use the repository timeout wrapper.

Never use:

- Isolation-A or arrangement weakening;
- generated full/source hypotheses;
- generated `Theorems`, `TheoremsDeep`, `PreparedDeep`, `PropSpecDeep`, full
  generated `Obligations`, or UniversalLift;
- `sorry`, `admit`, new axioms, unsafe declarations, `native_decide`, native
  oracles, new `blasterProven` acceptance, or `addDeclWithoutChecking`;
- an evaluator or predicate invented on both sides of the target;
- a trace, JSON file, commitment, digest, SMT result, or external CEK result as
  a proof;
- the rejected Wave-10R wrapper for a resource-compliance claim;
- unbounded Lean/Lake, hidden tail-only progress, cap evasion, or silent cap
  increases;
- edits to language-family frontend work or unrelated Midnight lanes;
- cleanup/reset/deletion of unrelated tracked or untracked files; or
- push, deploy, force-push, or attribution trailers.

# Evidence, review, and integration

After a scoped pass or durable bounded frontier, write one concise dossier in a
new bank-09 residual-pilot directory under `lode/critical-review/`. Add a
machine-readable receipt only for a new accepted artifact or durable Deferred
boundary. Managers, not Luna, update evidence and status.

Record:

- controller and lane base/tip/ancestry;
- accepted B-T0 commit and artifact digests;
- dispatcher/model/mode/effort, exact command, timestamps, exits, and raw
  output paths;
- every heavyweight pre-launch ledger entry, cap, exit, and elapsed time;
- exact imported FQN/module/type/safety/pins and source/olean/body hashes;
- every emitted definition/theorem, expression size/depth, fuel, checkpoint,
  branch, and helper/builtin count;
- every mutation outcome and intended rejection reason;
- authoritative per-declaration axiom sets;
- accepted/rejected paths and residual dirt; and
- the first exact frontier.

Obtain a fresh cleared-context Sol-xhigh review of the full diff, source anchor,
two-sided equality chain, negative controls, deterministic outputs, axioms,
command ledger, classifications, and counters. Repair only within the frozen
scope and budgets.

Before controller integration, re-read controller HEAD and status. Recheck
ancestry and path overlap; preserve all unrelated work. Integrate only reviewed
focused commits. Run the smallest relevant accepted checks under hard caps,
including:

```bash
timeout 120 make test-blaster-bank09-prefix-trace
timeout 300 make test-blaster-bank09-residual-pilot
timeout 300 make test-blaster-bank09-congruence-probe
timeout 120 make test-blaster-status
timeout 300 make test-blaster-product-integrity-structural
timeout 120 make test-blaster-axiom-allowlist
git diff --check
```

Also validate evidence JSON/digests and scan all commits/diffs for prohibited
proof escapes, forbidden imports, unsafe declarations, attribution trailers,
and unexpected path overlap. Report every exact command, cap, exit, and skipped
check with reason. Leave tracked controller state clean after the final focused
commit; preserve unrelated untracked files.

# Final report

Lead with the earliest meaningful outcome and report separately:

- B-T0 prerequisite: PASS / missing;
- P0 observation seam: PASS / DEFERRED;
- P1 imported-root factoring: PASS / DEFERRED;
- P2 two-sided helper refinement: PASS / DEFERRED;
- P3 continuation pilot: PASS-SCOPED / DEFERRED;
- exact 3x2 theorem: unchanged DEFERRED unless its complete gate passed;
- H1: unchanged DEFERRED unless a complete Valid/Falsified gate passed;
- symbolic CEK: not started / follow-on justified;
- `.prop`/`.exec` bridge: absent;
- productClosed, Universal Lift, bank-09 UL, and free-leaf boundaries;
- commits, tests, evidence, first frontier, and residual dirt; and
- no-push/no-deployment confirmation.

Formal honesty dominates apparent progress. Do not turn a pilot, timeout,
trace, model, digest, or tactic failure into a theorem claim.
