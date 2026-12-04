# /goal — promote the common four-language contract portfolio

Continue the CABOL four-language programme from the current durable controller
state. Promote the existing FC01, FC03, and FC05 semantic ports in PasCard,
AdaBasic, CardaLog, and Karda to equally strong public examples. Promote one
true-to-form native showcase per language under the same evidence bar. Reuse
sound human sources and accepted public routes. Do not create ceremonial copies
or an artificial common syntax. Continue autonomously through bounded
implementation, independent review, integration, durable evidence, tests, and
focused local commits. Never push or deploy.

## Mission and exact claim boundary

The repository already has a genuine shared semantic corpus under
`examples/family/contracts/`:

- FC01 vesting has claim/refund source material in all four languages. Its
  claim and refund paths are currently separate residual artifacts, and its
  deadline is a teaching constant.
- FC03 has a real 2-of-3 multisig source port in all four languages.
- FC05 has Claim/Cancel recovery-vault source material in all four languages.
- FC00 and FC07 also have four ports but are not required matrix columns.
- FC02 is only a signer approximation. FC04 and FC06 have no four-language
  implementation. Do not promote or relabel those boundaries here.

At the audit boundary, the required four-language × {FC01, FC03, FC05,
native-showcase} matrix is exactly 0/16 `example`, 16/16 `test-only`, and 0/16
`absent`. The shared ports prove source and test coverage, not public sample
parity.

The selected matrix sources are not yet fully semantically normalized. The
current PasCard FC01 candidate adds `ValuePaidToAtLeast(ben, 40)`, which is not
part of the FC01 signer-and-time specification. FC05 family ports are separate
Claim and Cancel artifacts and therefore do not directly execute an unknown
action. Existing public/native routes also use different action encodings,
including Claim/Cancel 0/1 and Karda 1/2. This goal must resolve those facts
explicitly before evidence promotion. Do not treat a stronger policy, a
selector rejection, and a runtime action rejection as interchangeable.

This goal targets 16/16 qualified public `example` cells. For FC01, FC03, and
FC05, parity means the same typed semantic vector IDs, expected outcomes,
runtime-input contract, and evidence strength in all four languages. It does
not mean identical syntax, UPLC bytes, costs, source layout, or compiler
internals. The native-showcase column deliberately contains four different
examples that demonstrate each language in its own form.

Do not claim general language completeness, ISO Pascal/BASIC completeness,
general Datalog, general K/q/SQL, six-purpose completeness, release readiness,
or equivalence of generated UPLC across languages. Exact flagship
specializations remain bounded optimizations and must be named as such.

## Mandatory prerequisite gate

This is the follow-on promotion goal. Before planning or editing, prove that
the preceding prerequisite programme was accepted from live repository
evidence. Require all of these:

1. canonical Spending `ScriptInfo` S-02 accepted under unchanged size caps;
2. PasCard, AdaBasic, CardaLog, and Karda P0/P1 route and artifact repairs
   independently accepted;
3. CardaLog L-C3 accepted for the CardaLog native-showcase cell, and Karda K2
   accepted for the Karda retained-runtime cells that depend on it; CardaLog
   FC01/FC03/FC05 use separately reviewed retained-runtime adapters built in
   this promotion goal and do not borrow L-C3 evidence;
4. typed receipt R1–R5 APIs accepted against the closed prerequisite-profile
   registry; cell-specific profiles are added atomically during promotion;
5. recursive public driver D1–D3 accepted, including bounded execution and
   cleanup at its honest containment boundary;
6. prerequisite integrated gates and cleared-context Sol xhigh review passed;
7. the tracked controller worktree is clean, apart from explicitly preserved
   unrelated untracked files.

If any prerequisite is absent, stale, only planned, manager-rejected, or
Deferred, do not reimplement it inside this goal and do not promote dependent
cells. Continue independent work only where the dependency graph permits it.
End `DEFERRED-PREREQUISITE` with the first exact missing acceptance fact and a
paste-ready narrow follow-up work order. Never weaken a prerequisite to make a
cell green.

## Read first

Read fully before planning, dispatching, editing, or running heavy commands:

- global and repository `AGENTS.md` / `CLAUDE.md` and applicable `CONTEXT.md`;
- `lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md`;
- the accepted prerequisite goal, status, receipts, driver manifests, work
  orders, and every Sol review produced by it;
- `lode/language-family/SAMPLE-CONTRACT-PARITY.md`;
- `test/family/language_sample_parity.json`, its checker, generator, wrapper,
  self-tests, and Make targets;
- `examples/family/PORTFOLIO.md`, `DEFECTS.md`, `EXPOSE.md`, and every FC00–FC07
  `SPEC.md`, `STATUS.md`, source, CABOL reference, and `NOT-APPLICABLE.md`;
- all four example READMEs, public CLI help/version output, recursive example
  manifests, and example Make targets;
- all source/tests named by the 16 current matrix cells;
- `lode/language-family/LANGUAGE-READINESS.md`,
  `lode/FULL-COMPLETION-STATUS.md`, and current public-route registry;
- the four-language whole-code and sample-parity critical-review dossiers;
- rejected M-V3 through M-V8 evidence as negative lessons only;
- the authoritative repository `.grok/skills/glm-lane/SKILL.md` and its
  complete middle-manager protocol;
- relevant git history and current live processes/worktrees.

Treat summaries as leads. Verify every route, file, command, digest, and claim
against the current tracked tree.

## Repository and safety boundary

At goal start record:

```sh
BASE=$(git rev-parse HEAD)
git rev-parse --abbrev-ref HEAD
git status --short --branch
git worktree list --porcelain
ps -axo pid,ppid,pgid,state,etime,command
```

Work on `audit/2026-06-17-findings`. The controller can advance from unrelated
work. Before every integration, recheck ancestry, current HEAD, path overlap,
tracked/untracked dirt, and active processes. Preserve all unrelated `.glm-wo`,
`.scratch`, `SCRATCH`, Blaster, Midnight, generated evidence, frontend, and
worktree state. Never clean, reset, overwrite, stage, or delete unrelated
material. Do not touch Blaster or Midnight.

No default language-version or CLI migration is authorized. No cap increase,
test weakening, evidence-field deletion, generated-source substitution,
digest-only acceptance, self-reference comparison, or library-only substitute
is authorized. Breaking changes beyond already accepted prerequisite decisions
need explicit user approval. Never add `Co-authored-by`, `Generated-by`,
`Assisted-by`, or similar trailers.

## Delegation law

Use Luna as the implementation workhorse for bounded inventory, work-order
drafting, red-test scaffolding, controller-owned harness/receipt/driver glue,
mechanical evidence collation, deterministic regeneration, and manager
verification. Use fresh Sol xhigh subagents for difficult architecture,
semantic equivalence, trust boundaries, and final reviews.

Frontend ownership remains hard law. For paths below
`src/{pascard,adabasic,cardalog,karda}`, `test/{...}`, and `examples/{...}`:

1. spawn one Luna middle-manager per language in a fresh isolated worktree;
2. the manager reads `glm-lane`, freezes a bounded WORK ORDER and ACL;
3. the manager dispatches GLM as the frontend implementer;
4. the manager waits under an outer timeout, inspects complete output, logs,
   metadata, commits, and diff, and runs all lane gates independently;
5. the manager rejects or issues a materially different repair order; it never
   silently becomes the frontend implementer;
6. only independently reviewed commits are eligible for integration.

The language manager's ACL also owns that language's paths below
`examples/family/contracts/*/<language>/`. The controller must not edit those
ports. Freeze and dispatch one logical cell per implementation WORK ORDER. A
manager may coordinate several sequential cell orders in one worktree, but one
broad four-cell GLM implementation prompt is forbidden.

Use Luna directly only for controller-owned substrate/harness paths. If a
collaboration slot cannot select Luna, use the configured model dispatcher with
`PATH="/etc/profiles/per-user/$USER/bin:$PATH"`, `KICKBACKS_TMUX=1`, a fresh
worktree, and a hard outer timeout. Cap each lane at one initial and two
materially different repair dispatches. A dispatcher exit 0 is not acceptance.
Never run two implementers in one cwd.

Use cleared-context Sol xhigh, read-only, for:

- the initial live 16-cell architecture and route freeze;
- each language’s semantic/vector and true-to-form review;
- receipt/public-driver binding for the first promoted quartet;
- every accepted contract quartet and native-showcase quartet;
- the final integrated matrix, claims, and evidence.

Preserve every external/Sol review verbatim under a dated
`lode/critical-review/` dossier before acting on it. Record SHA-256 and byte
count. Sol reviews do not implement.

## Command and resource rules

- Use TDD: add exact RED cases and positive controls before or with each fix.
- Put a wall timeout on every build, test, compiler, PluC, and external command.
- Default suite cap: 1,200 seconds. Individual public PluC run: 600 seconds.
- Use project timeout/process wrappers and live `tee`/line-buffered logs.
- Never use `tail` as the only output sink for a long command.
- External tools use bounded argv execution, output caps, status-dominant
  classification, and the accepted supervision boundary.
- Strict runtime success is `Success Unit`. Actual validator `Failure` is
  rejection. `Unsupported`, non-Unit success, parse ambiguity, timeout, signal,
  or missing output is an evidence error, never accept/reject evidence.
- Preserve exact integers as integers. Do not accept float-normalized values.
- `Uncosted` and `Unavailable` are typed facts, not successful measurements.
- Do not rerun an unchanged failed command without a diagnosed source change.
- Never push or deploy.

## Stage 0 — live inventory and frozen promotion architecture

Create a controller-owned evidence lane from `BASE`. Recompute the complete
matrix; do not copy old counts. One Luna inventory manager must enumerate every
human source, public selector, version, parser/checker/domain-IR/backend route,
fixture, vector, invalid source, artifact group, map, receipt, cost/Flat state,
and discovery path. The controller independently verifies the inventory.

Have a fresh Sol xhigh reviewer freeze:

- the exact selected public route and proposed prerequisite-profile extension
  for each cell; it becomes authoritative only in the same atomic commit that
  promotes the accepted cell/quartet;
- the common semantic specification for FC01, FC03, and FC05, including a
  source-to-spec conformance table for every selected source;
- the FC05 artifact/dispatch decision and the exact meaning of
  `unknown-action-reject`;
- symbolic vector types plus each language route's explicit checked ABI
  adapter, including action-tag mappings;
- common constants and ABI: beneficiary `ben`, custodian `cust`, deadline
  `1000`, minimum payment `40`, signers `a1`/`a2`/`a3`, signer-input maximum
  `8`, Claim tag `0`, Cancel tag `1`, Unknown tag `2`, purpose `Spending`;
- the four native-showcase choices and why each is true to form;
- typed runtime vector encodings and strict outcomes;
- artifact-group/receipt ownership and driver manifest rows;
- invalid-source expectations and located diagnostic codes/spans;
- quartet-atomic promotion rules, mutation controls, and stop conditions.

Prefer existing candidate sources when they pass the source-to-spec gate:

- PasCard's sound family FC01 Claim source, existing FC03/FC05 candidates, and
  a Wirth/case/bounded-collection native sample;
- AdaBasic identity FC01/FC03/FC05 sources and a structured BASIC
  control/map/bounded-loop native sample;
- CardaLog family FC sources and a bounded relation/NAF/authorization native
  sample;
- Karda family FC sources and a schema/table/typed-array native sample.

Do not preselect `examples/pascard/canonical_claim_v2.pascard` as FC01 unless
the common FC01 policy is deliberately changed for all four languages under an
approved, reviewed specification change. The default choice is the existing
signer-plus-time FC01 specification. If no true-to-form public source implements
that policy through an accepted route, create the smallest human source through
the language lane; do not weaken the common policy or hide the payment leg.

No source can qualify merely because its filename, literal bytes, or selector
matches a privileged flagship. Record the accepted bounded specialization when
one remains part of the route. Stage 0 must leave the matrix at 0/16 and commit
only verified inventory, red tests, manifests, and work orders.

Add a source-origin gate: the exact checked-in source bytes named by each cell
receipt must be the bytes passed to its parser, checker, or finite planner.
Embedded canonical strings, reconstructed sources, source-name dispatch, and
byte-exact admission of a different source cannot qualify. This gate is
mandatory for CardaLog and Karda, whose stronger live tests currently exercise
embedded inputs that are not automatically the named family files.

## Stage 1 — common specification and vector authority

Create one controller-owned typed *semantic* vector registry. It is data
authority, not a second evaluator. Each vector contains an exact stable ID,
typed symbolic policy input, expected strict outcome, size/depth bounds,
purpose, and provenance. Each language manifest must reference the same vector
objects for the three common contracts. A route may use a different concrete
ScriptContext/redeemer encoding only through an explicit checked ABI adapter
whose identity and output bytes are bound in the receipt. Do not call distinct
concrete bytes “the same exact input.”

Before any public sample work, add a semantic-normalization qualification:

- mechanically extract or declare each selected source's policy components;
- compare them against the frozen common specification;
- run mutation-sensitive reference cases for every component;
- reject extra gates, missing gates, host-precomputed observations, ceremonial
  unused inputs, and selector-only evidence presented as runtime evidence;
- bind the exact source-to-spec decision and ABI adapter in the proposed cell
  profile; do not mutate the prerequisite-profile registry early.

A source that is strictly stronger or weaker than the common policy is not a
parity candidate, even if all currently chosen vectors happen to pass.

### FC01 vesting — exact three vectors per language

1. `mature-claim-accept`: beneficiary signed and validity lower bound is at or
   after the deadline; accept.
2. `early-claim-reject`: beneficiary signed but validity is early; reject.
3. `wrong-claim-reject`: wrong beneficiary/witness; reject.

Do not combine the two negatives. The FC01 cell is Claim only and has exactly
these three vectors. Refund remains supporting portfolio evidence outside this
cell. Do not imply that the teaching deadline is production configuration.

The FC01 source-to-spec gate must specifically prove that no payment threshold
or other FC05 leg remains in the selected source. Add a mature, correctly
signed, zero-payout noninterference control that must accept. Signer and time
mutations must change the outcome; payment changes must not.

### FC03 multisig — exact four vectors per language

1. `two-of-three-accept`;
2. `one-of-three-reject`;
3. `duplicate-signer-reject` — one signer repeated cannot count twice;
4. `over-bound-input-reject` — input beyond the reviewed bound fails closed.

No combined negative or vector lending counts. The source and runtime route
must preserve signer identity and duplicate semantics; host-precomputed counts
cannot replace the on-chain policy.

### FC05 recovery vault — exact five vectors per language

1. `claim-accept`;
2. `claim-reject`;
3. `cancel-accept`;
4. `cancel-reject`;
5. `unknown-action-reject`.

FC05 requires one public retained dispatching artifact per language, or a
reviewed public dispatcher at the same validator semantic boundary, consuming
the typed action. `unknown-action-reject` must execute against that boundary
and produce actual validator rejection. Separate Claim/Cancel artifacts,
public selector rejection, or a test-only reference-model action rejection do
not satisfy this cell. If a language cannot provide the dispatching boundary
without an unapproved compatibility change, keep its cell and the whole FC05
quartet `test-only` and report `DEFERRED-PROMOTION`.

The common runtime ABI is Claim=0, Cancel=1, Unknown=2. A compatibility-facing
route may retain a different external mapping only if a reviewed public adapter
at the same semantic boundary converts the common typed action before
execution. Test that adapter bijectively over declared actions, reject unknown
values fail-closed, and bind its mapping and output bytes in the receipt. The
current implicit Karda 1/2 mapping is not parity evidence.

### Native showcases — exact two runtime vectors plus invalid source

Each language gets `native-positive` and `native-negative`, plus one separate
located invalid source. The four native policies need not match. They must
exercise a normal public route and a feature characteristic of that language,
not a generic always-accept or filename-selected template.

The common registry must reject duplicate IDs, missing required vectors,
extra/lent vectors, category swaps, malformed typed input, purpose mismatch,
noncanonical ScriptInfo, wrong integer domains, and inconsistent expected
outcomes. Add mutation tests that alter each semantic input component and prove
that the same retained artifact's outcome changes where expected.

Verify and use the accepted prerequisite typed
profile-ID/full-command-template API. The checker must already validate the
entire argv template, exact slot roles, profile identity, and operation binding;
it must not infer authority from one fixed token index. Keep all existing
counterexamples RED and add slot-shift, inserted-flag, output-slot, and profile
swap controls. If the accepted prerequisite API still has fixed-position
assumptions or lacks these controls, return `DEFERRED-PREREQUISITE`; do not
repair or replace D1 inside this promotion goal.

## Stage 2 — four isolated public sample lanes

Run one isolated language lane per worktree. Within it, issue one bounded GLM
WORK ORDER per logical cell. Each cell must have a separable commit and report.
The lane cannot alter the shared semantic vector definitions.

For every cell require all of the following as one candidate bundle:

1. a human-readable source file discovered by the recursive public example
   manifest;
2. actual public check, compile, eval, and cost-or-typed-Uncosted commands;
3. route evidence through the accepted parser, checker, domain IR, shared
   semantics, and backend boundary;
4. every exact runtime vector for that category against the same retained
   artifact bytes;
5. a route-owned located invalid source that fails before publication;
6. coherent pretty UPLC, compact UPLC, real source map,
   fingerprint, Flat state, double-CBOR state, and typed receipt facts;
7. source, artifact, map, command, version, purpose, selector, input, outcome,
   and toolchain binding through the accepted R1–R5 receipt API;
8. serial, parallel, same-destination, relative-path, absolute-path, and clean
   rebuild identity under the accepted driver;
9. no partial or mixed-generation output on any failure;
10. focused FE tests, full FE suite, full examples target, shared family gates,
    ACL/diff/trailer scans, Luna manager review, and fresh Sol xhigh review.

The invalid source is not a runtime negative. A compile-only run is not runtime
evidence. A library API result is not a public CLI result. A test-generated
source string is not a human sample. A digest without exact bytes and typed
origin is not a receipt. A pretty/compact/map artifact from different builds is
not a bundle.

### PasCard lane

Keep valid default-v1 compatibility and explicit v2 routing. Verify exact
language-version metadata. Exercise the accepted type/immutability boundary.
Do not let the canonical v2 selector bypass its located parser or typed core.
Maps and blueprints must name the real source/output. Public PluC must remain
bounded. Native showcase should demonstrate Pascal/Wirth form, such as typed
case/pattern or bounded collection logic.

### AdaBasic lane

Make recursive discovery include selected human identity sources without
turning invalid/fixture files into public examples. Require checker/evaluator
agreement and accepted structured control semantics. Publish one coherent
locked generation manifest last. Native showcase should demonstrate structured
BASIC control, maps, or a bounded loop through BasicCore.

### CardaLog lane

Use arbitrary-precision source semantics, parsed mode selection, strict L-C3
reference/retained agreement, and controlled diagnostics. Comments cannot
select mode. Native showcase must exercise finite relational form—such as
bounded authorization, NAF, or a checked rule—not only a legacy numeric
threshold template. Preserve bounded specialization claims explicitly.

### Karda lane

Keep stdout artifact bytes pure and status on stderr. Use accepted forward
reference and malformed-row semantics. Public retained-artifact eval/cost must
come through K2 with bounded typed fixture parsing and correct residual labels.
Native showcase must exercise schema/table/typed-array form, not a host-folded
constant disguised as an array program.

## Stage 3 — independent semantic and mutation review

Before promotion, compare each common-contract quartet at the semantic level.
For every vector, run all four public routes and build a table of strict
outcomes. The table must be identical by vector ID and expected result. Do not
compare UPLC bytes or costs for equality.

Required mutations include:

- FC01: beneficiary, signature, validity lower bound, and deadline boundary;
- FC03: signer identity, order, duplicate multiplicity, threshold, and bound;
- FC05: action tag, claimant/custodian identity, time, paid value, and unknown
  action at the public dispatching validator boundary;
- native: one feature-specific semantic mutation and one invalid syntax/type
  mutation per language;
- receipt: swap language, route, version, purpose, source, artifact, map,
  runtime input, expected outcome, cost, and Flat-state identities;
- driver: omit/add files, stale manifest, symlink/path escape, concurrent
  destination, timeout, signal, and descendant cleanup within the accepted
  supervision boundary.

A fresh Sol xhigh reviewer must inspect the complete quartet diff, actual
source form, routes, typed vectors, runtime logs, retained bytes, receipts,
mutation results, determinism, and claims. A source-equivalent but
language-inappropriate port is a review failure, not a reason to weaken the
true-to-form bar.

## Stage 4 — quartet-atomic promotion

Do not expose asymmetric final parity by promoting isolated cells in the
authoritative registry. Stage accepted lane artifacts privately, then promote
in four atomic quartets:

1. all four FC01 cells together;
2. all four FC03 cells together;
3. all four FC05 cells together;
4. all four native-showcase cells together.

A quartet changes from `test-only` to `example` only when all four members pass
the complete category gate in the same integration state. If one member is
Deferred, keep all four cells in that quartet `test-only`, preserve accepted
private evidence, and record the exact language/frontier. Never borrow evidence
from another language or category.

Update `test/family/language_sample_parity.json` only from accepted receipts.
Regenerate `lode/language-family/SAMPLE-CONTRACT-PARITY.md`; never hand-edit the
generated report. Update family specs/status/READMEs, language READMEs,
`LANGUAGE-READINESS.md`, the whole-code remediation audit, and full-completion
status only with reviewed facts. Do not rewrite historical milestone records.

## Stage 5 — integrated verification

From a clean checkout, run at least these bounded gates:

```sh
timeout 1200 make test-backend
timeout 1200 make test-pascard
timeout 1200 make check-pascard
timeout 1200 make examples-pascard
timeout 1200 make test-adabasic
timeout 1200 make examples-adabasic
timeout 1200 make test-cardalog
timeout 1200 make examples-cardalog
timeout 1200 make test-karda
timeout 1200 make examples-karda
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
timeout 1200 make test-validity-arity-pluc
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-language-sample-parity
```

Also run the accepted receipt R1–R5 and driver D1–D3 suites, route-registry
checks, exact-vector cardinality checks, JSON/Python/shell syntax checks,
artifact integrity, source-map validation, a second clean-build comparison,
serial/parallel/same-destination tests, `git diff --check`, ACL scans,
prohibited-proof/evidence scans, and attribution-trailer scans. Record exact
commands, caps, exits, elapsed time, and every skipped check with its reason.

The final parity checker must exit 0 and report exactly 16/16 `example`, 0/16
`test-only`, and 0/16 `absent`. A manually edited report, stale JSON, or checker
weakening is a failure.

Obtain one final cleared-context Sol xhigh review of the integrated source,
routes, common semantic equality, native true-to-form choices, exact vectors,
invalid diagnostics, retained artifacts, receipts, execution, determinism,
matrix generator/checker, status claims, non-goals, and complete diff.

## Evidence and commits

Make focused, semantically meaningful commits after each independently accepted
gate. Do not land rejected implementation as product code. Preserve failed raw
evidence only when it proves a durable boundary.

For every lane and quartet record:

- controller/lane base, tip, branch, worktree, ancestry, and integration base;
- manager, actual model/dispatcher/mode/effort, attempts, timestamps, exits,
  complete logs, and residual dirt;
- WORK ORDER, ACL, changed paths, commits, and review verdicts;
- exact bounded commands, exits, elapsed time, and resource caps;
- source/artifact/map/receipt paths, byte counts, and SHA-256;
- public argv, exact typed inputs, strict outcomes, diagnostics, cost and Flat
  states, tool versions, and clean-build identity;
- positive, negative, invalid, mutation, concurrency, and cleanup results;
- Sol review path, SHA-256, byte count, and verdict;
- the first exact frontier for every Deferred item.

Leave the tracked controller tree clean after final commits. Preserve unrelated
untracked files. Never push.

## Classification and final report

Use one final classification:

- `PARITY-VALID`: all prerequisites were accepted; all four quartets passed;
  the generated matrix is exactly 16 `example`, 0 `test-only`, 0 `absent`;
  every integrated gate and final Sol review passed.
- `DEFERRED-PREREQUISITE`: a required accepted prerequisite was missing or
  invalid before promotion.
- `DEFERRED-PROMOTION`: one or more cells or quartets failed a bounded semantic,
  route, artifact, receipt, execution, invalid-source, mutation, determinism,
  manager, or Sol gate, including a selected source that disagrees with the
  frozen semantic specification. Report the first exact frontier. A timeout,
  unsupported result, broken harness, or nonconforming implementation does not
  falsify the programme.

Lead with the earliest meaningful outcome. Report prerequisite gate, each
language lane, each quartet, final 4×4 counts, common semantic agreement,
native true-to-form verdicts, receipts/driver status, exact commits/tests,
remaining bounded-specialization and language-completeness non-goals, tracked
tree state, and explicit no-push/no-deploy confirmation. Formal honesty
dominates apparent progress.
