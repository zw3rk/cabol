# /goal — qualify the shared four-language contract portfolio

Continue the CABOL four-language programme from the current durable controller
state. Close the correctness, route, artifact, receipt, runtime, and public
driver prerequisites identified by the 2026-08-13 whole-code audit. Make the
existing shared contract portfolio ready for a later, separate 16-cell public
promotion goal. Use existing family ports where sound. Do not replace them
with ceremonial duplicates. Continue autonomously through bounded
implementation, independent review, integration, evidence, tests, and focused
local commits. Never push or deploy.

## Mission and exact starting claim

The repository already has a real shared family corpus under
`examples/family/contracts/`:

- FC00 always-accept has a port in all four languages, with documented teaching
  and route limitations.
- FC01 vesting has claim, refund, and combined source material in all four.
  Claim and refund are separate residual programs, not one redeemer-dispatched
  artifact; the deadline remains a teaching constant.
- FC02 has only a signer-only approximation in all four. The original message
  equality policy is still `NOT-APPLICABLE`.
- FC03 2-of-3 multisig has a real residual program in all four, with shared
  positive and negative observations.
- FC04 NFT mint and FC06 HTLC have no four-language implementation; their
  entries are `NOT-APPLICABLE` and remain outside this goal.
- FC05 vault Claim/Cancel has real residual programs in all four.
- FC07 gift has source ports in all four but is outside the required completion
  matrix.

This is semantic source/test coverage, not final public example parity. The
authoritative required matrix is four languages × {FC01, FC03, FC05,
native-showcase}. Its current state is exactly:

- 0/16 `example`;
- 16/16 `test-only`;
- 0/16 `absent`.

The goal is equal semantic cases, typed vectors, public-route evidence, and
acceptance strength. Do not require identical syntax, identical UPLC, identical
cost, identical source layout, or an artificial common language subset. Each
native showcase must remain native to its language.

The programme target is 16/16 qualified public `example` cells. That is not the
acceptance claim for this bounded goal. This goal ends when S-02, all four
languages' P0/P1 public routes, CardaLog L-C3, Karda K2, the typed receipt, and
the recursive public driver are independently accepted, or precisely Deferred
at their first exact frontiers. On PASS, write a new paste-ready follow-on goal
for atomic promotion of the sixteen cells. Do not promote cells in this goal.
Never infer readiness from source presence, compilation alone, a digest alone,
test-only generated source, or prose.

## Read first

Read fully before planning, editing, dispatching, or running heavy commands:

- global and repository `AGENTS.md` / `CLAUDE.md`, plus applicable `CONTEXT.md`;
- `lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md`;
- every review under
  `lode/critical-review/four-language-whole-code-audit-2026-08-13/`;
- `lode/language-family/SAMPLE-CONTRACT-PARITY.md`;
- `test/family/language_sample_parity.json` and its checker/generator;
- `examples/family/PORTFOLIO.md`, `DEFECTS.md`, and every FC00–FC07
  `SPEC.md`, `STATUS.md`, source port, and `NOT-APPLICABLE.md`;
- all four example READMEs and public example Make targets;
- `lode/language-family/LANGUAGE-READINESS.md` and
  `lode/FULL-COMPLETION-STATUS.md`;
- prior sample-parity goals and the M-V3 through M-V8 deferred evidence;
- current S-02 `ScriptInfo`, S-03 receipt, S-04 example-driver, CardaLog L-C3,
  and Karda K2 evidence;
- the `glm-lane` skill and its middle-manager protocol;
- relevant git history and every live source/test path named by the audit.

Treat old summaries as leads. Verify them against current tracked source and
current commands.

## Repository and process boundary

At start record:

```sh
BASE=$(git rev-parse HEAD)
git status --short
git worktree list --porcelain
ps -axo pid,ppid,pgid,state,etime,command
```

Work on the existing controller branch `audit/2026-06-17-findings`. The
controller may advance from unrelated work. Before every integration, recheck
base ancestry, current HEAD, path overlap, and tracked/untracked dirt. Preserve
all unrelated `.glm-wo`, `.scratch`, `SCRATCH`, generated evidence, frontend,
Blaster, and worktree state. Never clean, reset, overwrite, or stage unrelated
files. Do not touch Blaster.

No default language-version or CLI migration is authorized. No language may be
renamed or rescoped silently. This goal does authorize fail-closed rejection of
programs already demonstrated invalid by the P0 audit, including PasCard type
violations and AdaBasic checker/evaluator disagreements. Any broader breaking
surface change still needs a recorded decision.

## Agent and implementation law

Use Luna for grunt work and Sol xhigh for difficult reasoning, with the
repository FE ownership law intact.

### Luna work

Spawn gpt-5.6-luna subagents for bounded repository inventory, red-test
scaffolding, work-order preparation, controller-owned substrate/harness
implementation, evidence collation, deterministic regeneration, and manager
verification. A Luna implementer works in a fresh isolated worktree and may
write only its frozen ACL.

For frontend paths under `src/{pascard,adabasic,cardalog,karda}`,
`test/{...}`, and `examples/{...}`, a Luna subagent is the middle-manager, not
the direct implementer. It must load the authoritative
`<controller-root>/.grok/skills/glm-lane/SKILL.md`, create the matching isolated
FE worktree, write a bounded WORK ORDER, dispatch GLM via `glm-dispatch.sh`,
wait, inspect the complete response/log/diff/commits, run the lane tests
independently, and reject or issue a repair work order. Controller DIY frontend
implementation is forbidden.

Use actual gpt-5.6-luna through the configured dispatcher when a collaboration
slot does not expose Luna directly:

```sh
PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
KICKBACKS_TMUX=1 \
timeout 2400 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-luna --mode impl --effort high \
  --cwd <isolated-worktree> --prompt-file <work-order>
```

Cap one initial and two materially different repair dispatches per lane. A
dispatcher exit 0 is not acceptance. Never run two implementers in one cwd.

### Sol xhigh work

Use fresh, cleared-context gpt-5.6-sol xhigh subagents, read-only, for:

1. the initial dependency and evidence architecture;
2. the S-02 trust boundary and fixed-size implementation;
3. each frontend semantic correction;
4. the receipt/publication and example-driver trust boundaries;
5. each language’s accepted P0/P1 public-route prerequisites;
6. the final integrated prerequisite claim and follow-on promotion architecture.

Preserve every Sol review verbatim under the applicable
`lode/critical-review/` dossier with SHA-256 and byte count before acting on it.
Sol reviews do not implement.

## Command and resource rules

- TDD: reproduce every confirmed defect with a negative and positive control
  before or with its fix.
- Put a wall timeout on every build, test, PluC, or external-tool command.
- Default suite timeout: 1,200 seconds. Public PluC command: 600 seconds.
- Use project timeout/process wrappers. Never use an unbounded `lake`, compiler,
  or PluC process.
- Keep live output with `tee` or line-buffered logs; never use tail as the only
  output sink.
- External processes must use argv execution, output caps, status-dominant
  classification, and verified descendant cleanup.
- Do not raise the S-02 compact `< 50,000` or pretty `<= 120,000` caps.
- Do not weaken a test to accept incorrect behavior. Rationalize a ceremonial
  gate only after a Sol review proves that a smaller gate preserves the same
  safety property.
- No `Co-authored-by`, `Generated-by`, `Assisted-by`, or similar trailers.
- Never push or force-push.

## Stage 0 — freeze the live matrix and architecture

Create a controller-owned evidence/work-order lane from `BASE`. Recompute,
rather than copy, the source census and current 4×4 matrix.

Verify:

- which FC ports are real source files and which are `NOT-APPLICABLE`;
- each source’s public CLI selector, parser/checker/IR/backend route, and
  current Make discovery path;
- PasCard’s top-level canonical FC01/03/05 sources;
- AdaBasic’s nested `examples/adabasic/identity/` omission;
- CardaLog and Karda’s supplemental family sources outside their top-level
  example targets;
- every native-showcase candidate;
- exact shared runtime vectors and current evidence gaps;
- all confirmed P0 defects from the whole-code audit.

Have a fresh Sol xhigh reviewer freeze:

- the dependency graph;
- the minimal clean-room typed receipt;
- the recursive manifest/driver boundary;
- provisional public route candidates and route invariants for each cell;
- cell promotion rules and stop conditions.

Do not freeze final route/version profiles before P0/P1 repairs. Freeze the
closed registry only after every selected public route has correct labels,
transactional publication, and stable source/map provenance.

Commit only the verified red inventory/work orders. The expected Stage-0
completeness gate remains RED at 0/16. Do not turn the expected red baseline
into a failure of the goal.

## Stage 1 — close release-correctness prerequisites

Run the independent P0 frontend lanes in parallel where safe. Run the shared
S-02 lane separately in a controller-owned isolated worktree.

### S-02 shared canonical Spending `ScriptInfo`

Add fail-closed checks for constructor tag, arity, and Spending purpose after
field-2 extraction and before business logic across every shared decoder path.

Required red/green matrix:

- non-constructor `ScriptInfo` rejects;
- wrong constructor tag rejects;
- arities 0, 1, and 3 reject;
- canonical Spending tag 1/arity 2 preserves current positive and negative
  outcomes;
- all retained FC01/FC03/FC05 artifacts in all four languages are covered;
- private names, decode-once structure, determinism, strict size caps, and real
  PluC validity pass.

Do not reuse rejected prototype code. Integrate only after Sol xhigh PASS.

### PasCard P0

- reject Boolean := Integer and other v1 assignment type violations;
- reject assignment to `ctx` and immutable validator inputs;
- characterize and enforce uninitialized/local-flow behavior;
- make `make check-pascard` fixture-aware and green without excluding genuine
  public examples;
- retain default-v1 artifact compatibility for valid programs.

### AdaBasic P0

- make repeated `DIM` assignment checker/evaluator behavior agree; reject it
  until real SSA assignment is implemented;
- reject duplicate enum `CASE` labels;
- reject missing enum cases without a deliberate default;
- prove a trailing `ACCEPT` cannot become an accidental missing-case default.

### CardaLog P0

- use arbitrary-precision integers for language semantics and host folding;
- prevent comments from selecting compilation mode;
- return located controlled diagnostics for oversized integers and file I/O;
- preserve output sentinels and publish no partial artifact on failure.

### Karda P0

- keep artifact stdout as pure UPLC and send status to stderr;
- make `Reference` evaluate forward references accepted by checking;
- replace silent malformed-row dropping with a fail-closed result parser;
- return controlled file diagnostics;
- replace shell-command construction in the public PluC helper with bounded
  argv execution.

### Per-language P1 artifact and process integrity

These lanes are prerequisites for real receipts. A receipt cannot make unsafe
compiler publication trustworthy.

PasCard:

- publish UPLC, source map, and blueprint transactionally or not at all;
- preserve existing destinations on every failure;
- bind maps to actual source/output names and reject empty source provenance;
- report version 2 on v2 artifacts;
- replace public unbounded PluC calls with bounded argv execution.

AdaBasic:

- add one exclusive lock for the whole destination bundle;
- test two distinguishable concurrent producers targeting the same bundle;
- publish a SHA-256 generation manifest last;
- make legacy map failure roll back UPLC and preserve old destinations;
- replace release-significant MD5 identity with SHA-256.

CardaLog and Karda:

- make every public output path transactional;
- correct route/version/map labels;
- make missing, unreadable, unwritable, malformed, and external-process
  failures controlled, status-dominant, and partial-output-free;
- bind all external commands through bounded argv execution.

Each lane must have focused red/green tests, its full FE suite and examples,
ACL/diff/trailer checks, manager review, and fresh Sol xhigh semantic review.
Integrate only independently accepted commits. A failed lane does not block
independent lanes, but it blocks promotion of its affected cells.

### After S-02 — CardaLog L-C3 and Karda K2

CardaLog L-C3 must use a strict evaluator classifier: only `Success Unit` is
acceptance, only actual validator `Failure` is rejection, and `Unsupported` or
non-Unit success is an evidence error. Require reference/retained agreement for
every witness and separate mutation sensitivity for the reference evaluator
and retained UPLC.

Karda K2 must expose bounded public retained-artifact `eval --fixture` and
`cost --fixture` without widening the public exhaustive command variant or
changing legacy one-argument, `--fixture` filename, plan, audit, default, or
diagnostic behavior. Bound JSON/Data depth and node count, validate canonical
ScriptInfo before compilation/execution, make process status dominate output,
preserve no-fixture artifact bytes, and test cleanup, concurrency, integer and
cost bounds, captured Data input, artifact identity, and fingerprint.

Both lanes wait for accepted S-02. L-C3 gates only the CardaLog native-showcase
cell; it is not a CardaLog FC01/FC03/FC05 runtime adapter. K2 remains a
prerequisite for the Karda common-contract cells that use its retained-runtime
route.

## Stage 2 — artifact and public-driver prerequisites

Build fresh clean-room replacements informed by, but not copied from, rejected
M-V3 through M-V8 attempts. Do not implement one monolithic schema candidate.
Use small reviewed vertical slices with separate attempt budgets and commits.

### Typed artifact receipt

Keep provisional cell-route plans separate from the closed accepted
prerequisite-profile registry. R1 must be accepted with a literally empty
production registry. Cell profiles are enrolled only by the later promotion
goal in the same atomic change that promotes accepted cells.

Implement and qualify these receipt slices:

1. closed route registry plus strict typed raw-byte receipt parser;
2. artifact-group origin, exact bytes, lengths, and digest binding;
3. typed runtime input and strict outcome binding;
4. cost, raw Flat, validated Flat, and double-CBOR state binding;
5. serial, parallel, and clean-rebuild identity.

The receipt must bind typed fields for:

- language, language version, public route, purpose, and cell;
- exact source path, source bytes, and SHA-256;
- pretty UPLC, compact UPLC, real source map, and exact byte digests;
- exact typed runtime input and strict runtime outcome;
- cost state and numeric units when measured;
- raw Flat, validated Flat, and double-CBOR as distinct states;
- compiler/tool versions, selector, and clean-rebuild identity.

Reject nominal-slot swaps, wrong version labels, path-dependent rendering,
missing exact strings, forged digest/length pairs, free-form evidence fields,
and mixed-generation bundles. Publish a coherent bundle atomically or leave all
pre-existing destinations unchanged.

Do not expose a generic “digest arbitrary dictionary” API. Runtime vectors must
refer to an actual validated artifact-group object, not caller-supplied digest
text. Preserve integers as integers; reject float-normalized schema values such
as `2.0` where `2` is required.

R1 is the strict parser, sealed complete-profile model, empty registry, and
identity/digest authority. Stack one narrow reviewed typed API on R1 that
exposes opaque profile IDs, complete argv templates, typed slots, source
suffixes, case capabilities, output/path/publication/exit views, and checked
argv instantiation. It must not expose constructors, registry injection,
generic digest authority, or filesystem/process behavior.

After accepted R1 and that narrow API, receipt slices R2–R4 may proceed in
parallel with D1/D2 where their dependencies permit. R5 is a pure comparison
over accepted R2–R4 facts; it creates no new authority. Do not require R2–R5
before starting D1.

### Recursive public example driver

Define D1 as the generic full-argv-template route engine. It consumes only
opaque accepted profile IDs and the narrow typed R1 API. D1 must not parse raw
R1 receipts, invent route profiles, or duplicate receipt types. Implement the
driver in three reviewed slices:

1. D1: typed full-command-template plan construction and binding;
2. D2: checked recursive manifest, discovery, omission/unexpected-file
   handling, path behavior, private artifacts, bounded process supervision,
   signals, timeouts, descendant tracking, and cleanup;
3. D3: integration only after D2 and R2–R5 have all passed.

Use a checked NUL-delimited manifest or an equivalently reviewed typed input.
It must support recursive positive, negative, and invalid-source cases; private
unique artifact directories; exact relative/absolute path behavior; bounded
process supervision; fail-closed discovery; and cleanup that never signals the
parent test process. Eliminate shared `/tmp/_cabol_example.uplc` state and
unchecked top-level globs.

Test same-target races, setup/open/write/rename/receipt failures, signals,
ordinary child/grandchild cleanup, stale snapshots, symlinks, malformed
manifests, and clean rebuilds. Do not revive the rejected Wave-10R claim that a
wrapper can always contain a descendant that escapes before first observation;
classify that boundary explicitly instead. Require Sol xhigh PASS for both
trust boundaries before Stage 3.

## Stage 3 — freeze the evidence-ready promotion plan

Do not implement or promote the sixteen cells in this goal. After all accepted
prerequisites, have one Luna inventory lane and a fresh Sol xhigh architecture
review derive four isolated FE promotion work orders and one integration work
order. Prefer the existing family and canonical sources. Plan only the smallest
human-facing additions needed to expose the normal public route. Do not plan to
satisfy parity with generated strings inside tests.

For every language, qualify:

### FC01 vesting

- mature claim accepts;
- early claim rejects;
- wrong claimant or witness rejects.

### FC03 multisig 2-of-3

- two authorized signers accept;
- one authorized signer rejects;
- one duplicated signer does not count twice;
- input beyond the reviewed signer bound fails closed.

### FC05 recovery vault

- valid Claim accepts;
- invalid Claim rejects;
- valid Cancel accepts;
- invalid Cancel rejects;
- unknown action rejects.

### Native showcase

- one language-native positive input accepts;
- one language-native negative input rejects;
- one located invalid source fails before artifact publication.

Recommended native surfaces:

- PasCard: Wirth case/pattern or bounded collection;
- AdaBasic: structured control, map, or residual loop;
- CardaLog: rule/NAF or bounded authorization;
- Karda: schema/table/typed array fold.

Every cell must use an actual human source file and actual public CLI. It must
record its parser/checker/typed-IR/backend route, exact source and artifact
identity, real map, positive and negative vectors, strict outcomes, cost or
honest `Uncosted`, Flat states, located invalid diagnostic, clean rebuild, and
serial/parallel/same-destination determinism.

Vector cardinality is exact. No combined negative or vector lending counts:

- FC01 has exactly 3 required runtime vectors;
- FC03 has exactly 4 required runtime vectors;
- FC05 has exactly 5 required runtime vectors;
- native-showcase has exactly 2 required runtime vectors;
- every cell also owns a located invalid source.

Do not claim general language completeness. Exact canonical specializations
may remain checked optimizations, but route evidence must show the source passed
through the language’s accepted public parser/checker/domain-IR boundary. A
library-only lowerer or source-name/literal match is not enough for a public
cell unless the whole-code audit’s corresponding bounded specialization claim
is stated explicitly in the receipt.

The output of this stage is a paste-ready follow-on `/goal` file. It must define
one isolated Luna middle-manager/GLM implementation loop per language, exact
ACLs, vector IDs, receipts, public commands, dependencies, bounded tests,
per-cell atomic promotion, manager review, Sol review, integration order, and
the final 16/16 gate. Preserve the current matrix states in this goal.

## Stage 4 — integrated prerequisite acceptance

From a clean checkout, run bounded:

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
```

Run `timeout 1200 make test-language-sample-parity` as an honesty probe. It is
expected to remain RED until the follow-on promotion goal. Record its exact
`example`/`test-only`/`absent` counts. A RED completeness result is not a failure
of this prerequisites goal if the audit/schema tests pass and no cell was
promoted.

Also run receipt/publication/driver self-tests, shell and Python syntax checks,
artifact integrity, a second clean-build identity comparison, `git diff
--check`, ACL scans, prohibited-attribution scans, and the smallest current
release/status gates. Record every skipped check with its reason.

Obtain one fresh cleared-context Sol xhigh review of the integrated tree,
accepted route registry, receipt and driver trust boundaries, S-02, P0/P1,
L-C3, K2, the evidence-ready matrix, follow-on work orders, claim language, and
remaining non-goals.

## Evidence, status, and commits

Make focused commits after each independently accepted gate. Preserve rejected
raw evidence only when it proves a durable boundary; never land rejected
implementation as product code.

For every lane record:

- controller/lane base, tip, ancestry, branch, and worktree;
- manager, actual implementer model, dispatcher, effort, commands, timestamps,
  exits, logs, and attempts;
- ACL, changed paths, commits, and residual dirt;
- exact bounded commands, exits, elapsed time, and resource limits;
- red and green cases;
- source/artifact/map/receipt hashes and byte counts;
- runtime inputs/outcomes, cost/Flat states, and determinism results;
- Sol review path, SHA-256, byte count, and verdict;
- first exact frontier for every Deferred item.

Update the registry only for verified route, prerequisite, or evidence facts;
do not change cell state in this goal. Regenerate
`lode/language-family/SAMPLE-CONTRACT-PARITY.md` from
`test/family/language_sample_parity.json`; never hand-edit the generated view.
Update `examples/family/PORTFOLIO.md`, `DEFECTS.md`, language READMEs,
`LANGUAGE-READINESS.md`, the whole-code remediation plan, and
`FULL-COMPLETION-STATUS.md` only from accepted evidence.

## Classification and final report

Use one final classification:

- `PREREQUISITES-PASS`: S-02, four P0/P1 routes, L-C3, K2, typed receipt,
  recursive driver, closed route registry, evidence-ready matrix, all bounded
  gates, and final Sol review pass; no cell was promoted; a paste-ready 16-cell
  follow-on goal exists.
- `DEFERRED`: any prerequisite remains unaccepted, timed out, lacks a
  trustworthy public route, or fails evidence integrity. Report the first exact
  frontier per affected cell and retain all unaffected accepted work.

There is no useful `FALSIFIED` classification for a programme-completion goal.
A semantic counterexample is a confirmed bug and keeps the affected
prerequisite/cell Deferred until repaired.

Lead the final report with:

- shared S-02: PASS / DEFERRED;
- PasCard, AdaBasic, CardaLog, Karda P0: PASS / DEFERRED each;
- typed receipt and recursive driver: PASS / DEFERRED;
- parity count: `example` / `test-only` / `absent` out of 16, normally unchanged;
- per-language P0/P1, route, and future FC01/FC03/FC05/native readiness;
- exact commits and test commands;
- paste-ready follow-on goal path, or exact reason it was not written;
- remaining FC02/FC04/FC06 and general-language non-goals;
- tracked-tree cleanliness and preserved unrelated dirt;
- explicit no-push confirmation.

Formal honesty dominates apparent progress. Never call shared source presence
public parity, never call a privileged specialization a complete language, and
never lower an acceptance gate merely to turn the matrix green.
