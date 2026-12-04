# Testing, Verification, and Costing Strategy

## 1. Assurance objective

The compiler family must provide evidence for four distinct propositions:

1. **Frontend correctness:** each source program has the static and dynamic meaning documented by its language.
2. **Lowering correctness:** the domain IR and generated CPS preserve that meaning.
3. **Backend correctness:** CPS optimization, UPLC generation, UPLC optimization, printing, and invocation preserve behaviour and structural validity.
4. **Operational viability:** admitted programs remain within declared on-chain resource bounds and produce reproducible, auditable artifacts.

No single test technique establishes all four. Golden files, property testing, differential execution, formal proofs, and cost benchmarks each answer different questions.

## 2. Assurance layers

```text
L0  Build, package, dependency, and deterministic-state checks
L1  Lexer/parser/formatter and syntax recovery
L2  Name resolution, typing, modes/shapes/bounds, invalid-source diagnostics
L3  Domain-IR interpreter and algebraic laws
L4  Domain-IR → CPS lowering obligations
L5  CPS validation and optimization differential
L6  UPLC generation/validation/optimization differential
L7  ScriptContext ABI decode/encode and compiled execution
L8  Cross-language semantic corpus
L9  Cost, source-map, artifact, reproducibility, and security regression
L10 Optional machine-checked proof evidence
```

A release report should say which layers ran. “Tests passed” without capability classification is inadequate, especially where `pluc`, Lean, or private dependencies are unavailable.

## 3. Test taxonomy and ownership

| Test class | Primary owner | Independent reviewer |
|---|---|---|
| Parser/typing/diagnostics | frontend team | tooling or another frontend |
| Domain interpreter | frontend team | corpus team |
| Shared semantic laws | kernel team | corpus/assurance |
| CPS/backend direct | backend team | CABOL compatibility |
| Reference contract model | corpus team | language/kernel experts |
| Compiled differential | assurance/corpus | backend + frontend |
| Cost benchmark | assurance | language owner |
| Source-map/artifact | tooling/backend | assurance |
| Formal proof generator | verification team | backend/semantic owner |
| CABOL regressions | CABOL compatibility | backend/platform |

The person who wrote a lowering should not be the only person who wrote its semantic oracle.

## 4. L0 — build and deterministic compilation

### 4.1 Clean-build matrix

At minimum:

- Nix development shell and flake build;
- ordinary Dune build in the supported OCaml environment;
- clean checkout with no generated artifacts;
- incremental rebuild;
- parallel Dune build;
- package-selective build for each frontend and backend library.

### 4.2 Determinism tests

For a fixed source, compiler/config/toolchain manifest, repeated builds must produce identical deterministic artifacts. Test:

- same program compiled repeatedly in one process;
- programs compiled in different orders;
- batch versus individual compile;
- CLI versus LSP preview versus library call;
- parallel compilation where supported;
- source paths relocated under a reproducibility mode;
- pretty versus compact output only where explicitly expected to differ.

Compare:

```text
UPLC text/flat bytes
source map after path normalization
blueprint/schema lock
manifest
language-specific audit artifacts
diagnostic JSON ordering
```

Cost observations may include environment metadata and need not be byte-identical, but their input UPLC hash must match.

### 4.3 Global-state sentinel

Add a test-only mode that randomizes compilation order and injects sentinel counter values before invoking the public backend. The result must not depend on ambient global counters. Long term, remove mutable global name state in favour of a per-compilation supply.

## 5. L1 — parser and formatter

### 5.1 Positive syntax tests

- smallest legal module/validator;
- all declarations and precedence classes;
- comments and Unicode policy;
- boundary numeric/bytes/string literals;
- nested control/rules/array expressions;
- source recovery after local error;
- multiple files/modules and imports.

### 5.2 Negative syntax tests

Diagnostics should pin:

- stable code;
- primary span;
- expected-token category, not an unstable full parser state dump;
- recovery point;
- help message where a likely safe correction exists.

### 5.3 Formatter properties

For admitted source:

```text
parse(format(parse(source))) = parse(source)
format(format(source)) = format(source)
```

The equality is AST/semantic equality, excluding non-semantic trivia. Each language should maintain ugly-input fixtures and comment-placement tests.

### 5.4 Syntax fuzzing

Use grammar-aware generation plus mutation. The parser must:

- terminate;
- avoid uncaught exceptions;
- cap diagnostic cascades;
- retain valid surrounding declarations where recovery promises it;
- never proceed to backend code with a syntactically invalid tree marked as valid.

## 6. L2 — static semantics

### 6.1 Shared static checks

- nominal type separation;
- purpose-specific context availability;
- exhaustive decode/match policy;
- explicit partial operations;
- schema lock compatibility;
- collection bound proof/guard;
- no unsupported recursion/search;
- stable public entry type;
- no fallthrough or unbound terminal result;
- no implicit `Value` scalar comparison.

### 6.2 PasCard properties

- lexical scoping and declaration-before-use policy;
- purity of functions;
- bounded procedure effects;
- variant exhaustiveness;
- subrange checking;
- bounded loop source and maximum trip count;
- no recursive call graph;
- assignment type invariance.

### 6.3 AdaBasic properties

- all variables explicitly `DIM`-declared;
- no type-changing assignment;
- no implicit string/numeric or integer/ledger-unit conversion;
- structured control only;
- bounded `FOR EACH`/`FOR` limits;
- total validator termination;
- `ACCEPT`/`REJECT` reachability and unreachable-code diagnostics.

### 6.4 CardaLog properties

- predicate arity/type consistency;
- supported call modes;
- range restriction/safety;
- variables bound before negation or aggregate use;
- stratification;
- declared determinism versus inferred proof multiplicity;
- recursion admitted only under finite closure rules;
- no term generation that expands the domain;
- bag/set conversions explicit.

### 6.5 Karda properties

- rank/shape constraints;
- named-axis/key compatibility;
- scalar broadcast rules;
- duplicate-key policy;
- partial lookup handling;
- group/join bound derivation;
- sparse `Value` key alignment;
- reduction identity and empty-axis policy;
- fusion legality independent of source order/effects.

### 6.6 Diagnostic snapshots

Prefer structured JSON snapshots with selective stable fields over full prose goldens. Prose can improve without invalidating every test, while codes, spans, labels, and semantic categories remain locked.

## 7. L3 — domain-IR interpreters

Each new frontend should have a small, obviously correct interpreter for its typed/domain IR subset before optimization:

- PasCore evaluator;
- BasicCore evaluator;
- RelCore finite relation evaluator;
- ArrayCore evaluator.

CABOL may continue to rely on existing corpus and compiled execution initially, though a common reference model remains useful.

### 7.1 Interpreter constraints

- no reuse of CPS lowering implementation;
- explicit step/resource limit in tests;
- same kernel types but independently composed operations;
- deterministic evaluation;
- trace/evidence structure suitable for mismatch debugging;
- ability to evaluate generated inputs without UPLC encoding.

### 7.2 Algebraic property suites

#### Shared `Value`

Subject to normalization and integer-domain assumptions:

```text
normalize(normalize(v)) = normalize(v)
v + zero = v
v + w = w + v
(v + w) + x = v + (w + x)
quantity_of(v + w, a) = quantity_of(v,a) + quantity_of(w,a)
v covers w iff every asset quantity in v is >= corresponding quantity in w
policy_slice(v,p) contains no key outside p
```

Do not assert properties such as nonnegative subtraction for arbitrary signed mint values unless preconditions state them.

#### Intervals

- boundary truth tables for finite/infinite lower and upper bounds;
- monotonicity of `starts_at_or_after` and `ends_before` under narrowed intervals;
- no fictitious point-time extraction;
- disjointness of C01 claim/refund under the selected boundary convention.

#### CardaLog

- rule order invariance;
- set duplicate elimination;
- bag multiplicity preservation;
- seminaive/optimized evaluation agrees with naive reference;
- stratified negation agrees with stratum-by-stratum model;
- witness validation agrees with derivation relation under stated conditions.

#### Karda

- named-key alignment commutes with input row order;
- grouping equals explicit partition-and-fold;
- fused map/filter/reduce equals unfused interpretation;
- sparse/dense equivalent representations agree after normalization;
- joins respect declared multiplicity;
- audit-normal form agrees with ArrayCore.

## 8. L4 — lowering obligations

Every domain-IR constructor needs a lowering specification, not only code. A table should state:

```text
source/domain construct
preconditions established by static analysis
CPS shape generated
possible rejection/malformed paths
source span attribution
resource complexity
semantic test/property
```

Examples:

- PasCore `Require(e, code)` lowers to evaluate `e`, continue on true, `TError`/reject on false.
- CardaLog indexed join lowers to a bounded lookup/fold whose duplicate policy matches relation semantics.
- Karda group-reduce lowers to a bounded accumulator keyed by canonical structural keys, not source-order-dependent mutation.

### 8.1 Translation validation hooks

Where practical, emit a debug witness describing domain-IR node to CPS symbol/span mappings. Tests can check:

- all user-visible rejection nodes map to a source span;
- no CPS free variable;
- no unsupported `TSelect` from new frontends;
- bounds appearing in static analysis are carried to runtime guards/lowering metadata.

## 9. L5 — CPS validation and optimizer testing

### 9.1 Structural invariants

- all term variables and continuations bound;
- continuation arity correct;
- terminal paths explicit;
- primitive arity/type discipline expected by codegen;
- encoding metadata complete;
- no frontend-generated `TSelect` in version 1 unless a language-neutral field contract is approved;
- deterministic generated names.

### 9.2 Optimization differential

For each CPS fixture and generated well-formed program:

```text
eval(CPS O0, input) = eval(CPS O1, input)
                    = eval(CPS O2, input)
                    = eval(CPS O3, input)
```

If no in-tree CPS evaluator exists, compare generated UPLC execution while retaining enough fixtures to isolate the CPS stage. A small CPS interpreter would materially improve diagnosis and is recommended for the shared admitted subset.

### 9.3 Optimizer fuzzing

Generate bounded CPS terms from typed templates, not arbitrary malformed trees. Include:

- dead lets;
- nested conditionals;
- repeated primitive expressions;
- force/delay patterns after UPLC conversion;
- constants near arithmetic bounds;
- list folds at empty/max sizes;
- branches with errors to ensure strictness is preserved.

A discovered mismatch becomes a minimized permanent fixture and blocks the optimization level involved.

## 10. L6 — UPLC validation and optimizer testing

### 10.1 Mandatory gates

Every public compile path performs structural validation:

1. immediately after code generation;
2. after UPLC optimization;
3. before artifact publication.

Free variables or invalid term shapes are compiler defects, never user diagnostics.

### 10.2 Semantic execution

Use a pinned evaluator capability, currently expected to be `pluc` where available. Abstract the evaluator so CI can report:

```text
Unavailable(reason)
Available(version, cost_model)
Execution(result, budget, traces)
```

Do not silently skip semantic validation when `--validate` or a release gate requests it.

### 10.3 UPLC optimization differential

Execute O0–O3 on the same encoded inputs and compare normalized outcomes. Include expected-error fixtures so optimization cannot remove or reorder policy checks in a way that changes public error classes unless the language specification declares error order non-normative.

The family should decide which parts of rejection ordering are observable. Recommended policy:

- accept versus reject/malformed is normative;
- stable explicit `require` code is normative when multiple failed requirements are not simultaneously reachable under the same evaluation order;
- incidental builtin trace ordering is not normative;
- source map attribution must remain useful after optimization.

## 11. L7 — ABI and ScriptContext tests

### 11.1 Decoder round trips

For every public datum/redeemer/parameter schema:

```text
decode(encode(x)) = x
encode(decode(canonical_data)) = canonical_data
```

Noncanonical-but-decodable inputs require an explicit policy: reject, accept and normalize, or preserve. The default for locked public ABI should be canonical encoding with explicit compatibility rules.

### 11.2 Malformed Data matrix

Generate:

- wrong constructor index;
- wrong field count;
- wrong primitive Data kind;
- nested wrong constructor;
- oversized list/map;
- duplicate map key representation where constructible;
- integer outside source-level subrange;
- invalid bytes length for hashes/IDs;
- invalid enum tag;
- missing inline datum or wrong datum form.

Expected result is `MalformedInput`, not a policy `Reject`, unless a public language deliberately models decode failure as false—which is not recommended.

### 11.3 Purpose fixtures

Maintain pinned raw Data fixtures for all six supported Plutus V3 purposes. Tests compare:

- shared decoder result;
- purpose-typed view availability;
- synthetic current fields such as current policy ID or spending output reference;
- re-encoding where supported;
- rejection on purpose mismatch.

Raw indices live in one shared package and are tested against the pinned ledger/tooling definitions.

### 11.4 Schema evolution tests

Given old lock `A` and new lock `B`, classify:

- identical;
- backward-decodable but encoding-changed;
- additive under an explicitly versioned wrapper;
- breaking.

The compiler must not call a constructor reorder “patch-compatible.”

## 12. L8 — cross-language differential execution

Use the corpus in document 11. For each generated typed context:

```text
reference model
→ each frontend domain interpreter
→ each compiled frontend at O0..O3
```

Store a mismatch bundle containing:

- normalized typed input;
- raw encoded Data;
- source and language version;
- domain IR and CPS debug dumps;
- UPLC hash/text;
- evaluator version/cost model;
- all outcomes/traces;
- minimized reproduction.

### 12.1 Independence rule

A mismatch is not fixed by changing the reference model to match the majority without a semantic review. Reference models are versioned specifications. Changes require an ADR or fixture-spec correction.

### 12.2 Metamorphic properties

Examples:

- permuting unrelated transaction outputs does not change aggregate-payment policies;
- adding unrelated signatures does not invalidate threshold policies;
- adding unrelated assets outside current minting policy does not change C03 when the specification permits them;
- splitting a payment into multiple outputs preserves `value_paid_to` result;
- reordering set members or relation facts preserves set semantics;
- reordering Karda table rows preserves group/keyed result;
- narrowing a claim interval while retaining lower bound after deadline preserves C01 acceptance;
- adding an extra continuing output changes an exactly-one continuation policy from accept to reject.

Metamorphic testing provides coverage when exact expected results are easy to derive from a known accepted case.

## 13. L9 — source-map assurance

### 13.1 Coverage goals

For every explicit user policy rejection, map the generated failure to:

- source file;
- primary expression/statement/rule span;
- language-level stable requirement code;
- optional generated-symbol path.

Compiler-generated malformed-input guards should map either to the public boundary declaration or a synthetic kernel span with a clear diagnostic class—not to an unrelated source token.

### 13.2 Source-map tests

- nested `if`/`case`/`SELECT CASE`;
- CardaLog rule with multiple clauses and aggregate;
- Karda fused group/reduction;
- helper function in another module;
- schema decoder failure;
- O0–O3 comparison;
- pretty versus compact UPLC;
- same generated term shared by optimization/CSE;
- source file rename/path normalization.

### 13.3 Audit preview tests

Editor-side source↔UPLC and source↔audit-normal navigation should be tested with a protocol fixture, not only screenshots.

## 14. Cost model

### 14.1 What is measured

The relevant performance metric is on-chain budget, not compiler wall-clock. Record at least:

```text
CPU units
memory units
serialized script size
input Data size
selected optimization level
protocol/cost-model identifier
```

Compiler time and peak host memory remain engineering metrics but are separate.

### 14.2 Static complexity declaration

Each language construct has a documented complexity in declared bounds:

| Construct | Expected form |
|---|---|
| scalar arithmetic/comparison | O(1), subject to integer/bytes cost model |
| list fold | O(n), `n <= declared bound` |
| set membership | O(n) initially or indexed representation if explicit |
| nested fold | O(n·m), both bounds visible |
| CardaLog join | algorithm-dependent; declared relation bounds and keys |
| transitive witness validation | O(path length), bounded |
| Karda group | O(n²) naive or bounded indexed implementation; implementation stated |
| Karda join | O(n·m) or indexed; multiplicity and bounds stated |
| sparse `Value` alignment | O(a+b) or actual implementation; asset bounds stated |

Do not hide a quadratic implementation behind array/relational syntax.

### 14.3 Cost fixture dimensions

Each canonical contract defines size parameters. Generate points at:

```text
0 or minimum
1
small representative
half maximum
maximum
maximum + 1 (expected bound rejection)
```

For multi-dimensional algorithms, sample combinations that expose worst-case behaviour, not only equal sizes.

### 14.4 Baseline policy

A cost baseline entry contains:

```json
{
  "fixture": "C05",
  "language": "karda",
  "language_version": "0.x",
  "backend_version": "...",
  "compiler_commit": "...",
  "optimization": 2,
  "evaluator": "pluc ...",
  "cost_model": "...",
  "sizes": {"rows": 64, "outputs": 64, "assets": 16},
  "uplc_hash": "...",
  "cpu": "...",
  "memory": "...",
  "script_bytes": 0,
  "thresholds": {
    "absolute_cpu": "...",
    "absolute_memory": "...",
    "relative_regression_percent": 5
  }
}
```

Thresholds are reviewed per fixture. A universal 5% rule is too simplistic: very small scripts fluctuate proportionally, while a large-bound quadratic regression may require a strict gate.

### 14.5 Cost monotonicity and cliffs

Check expected monotonicity as input sizes grow. Sudden cliffs can reveal:

- missed fusion;
- representation switch;
- duplicated decode;
- optimizer threshold behaviour;
- non-tail-recursive helper expansion;
- repeated map/key normalization.

Monotonicity is not absolute for all optimizations, so flag deviations for review rather than assuming every decrease/increase is a defect.

### 14.6 Cost explain output

Each compiler should eventually emit a language-level cost explanation:

```text
bounds inferred/declared
major loops/joins/reductions
estimated asymptotic form
actual evaluated fixture budget when available
source spans responsible for dominant generated regions where attribution exists
```

Avoid claiming precise static budget prediction before it is validated against the evaluator.

## 15. Property and fuzz testing

### 15.1 Typed generation

Prefer typed AST/domain-IR generators to arbitrary source strings for semantic properties. Then pretty-print generated programs to test parser/formatter round trips.

### 15.2 Cross-stage generation

Generate:

- kernel values and contexts;
- valid schemas and values;
- small PasCore/BasicCore programs;
- safe nonrecursive RelCore programs;
- bounded ArrayCore pipelines;
- well-formed CPS templates;
- malformed `Data` separately.

### 15.3 Resource caps

All fuzz tests have deterministic seeds, step/time caps, and persisted reproducers. A timeout is classified separately from semantic rejection.

### 15.4 Coverage feedback

Collect coverage over:

- parser productions;
- diagnostic codes;
- typed/domain-IR constructors;
- CPS primops;
- UPLC builtins;
- context purpose/decode paths;
- optimizer rewrites;
- source-map node kinds.

Coverage is a gap signal, not proof of correctness.

## 16. Formal verification strategy

### 16.1 Current boundary

The existing Blaster path is reported as CABOL-AST-aware and generates Lean projects proving properties of compiled UPLC. It is not a generic facility that new frontends receive automatically. Its current fixture/product-closed status is a moving research snapshot and must be re-measured before claims.

### 16.2 Near-term policy

- Keep CABOL’s existing Blaster work operational and isolated.
- Do not make new frontend preview releases depend on a speculative generic proof layer.
- Reuse compiled-UPLC proof infrastructure only where the interface is demonstrably language-neutral.
- Clearly distinguish source-level property, generated obligation, compiled-UPlC theorem, and tested example.

### 16.3 Proposed generic obligation IR

Research a small language-neutral structure:

```text
Property {
  name
  quantified inputs and schemas
  preconditions
  expected validator relation
  source provenance
  target compiled program hash
}
```

Candidate obligations:

- all accepted C01 claims have beneficiary signature and safe interval;
- C03 never accepts mint quantity other than exactly one expected token;
- C06 accepted transition has exactly one correct continuation;
- malformed public input never reaches an unchecked builtin path.

The obligation IR must not become a second untyped programming language. It should target a limited set of reusable predicates and compiled semantics.

### 16.4 Proof trust report

Every proof artifact declares:

```text
what is proved
about which exact compiled hash
which axioms/models/evaluator are trusted
whether the theorem is source-derived or manually supplied
whether generation is product-closed or requires hand residual proof
which source version/schema lock it corresponds to
```

A generated Lean project that builds is not automatically a proof of the intended source policy.

### 16.5 Translation validation research

For domain-specific optimizations, consider generated equivalence obligations:

- Karda fused versus audit-normal ArrayCore;
- CardaLog optimized join plan versus naive finite relation semantics;
- domain IR before/after simplification;
- CPS before/after aggressive optimizer.

Property testing may precede formal proofs, but the architecture should retain the unoptimized form and mapping needed for future validation.

## 17. Security regression fixtures

Maintain fixed contracts containing known defect patterns strictly as compiler/verifier research fixtures, such as:

- missing signature branch;
- incorrect interval boundary;
- checking one asset but not all;
- accepting one of multiple continuing outputs;
- duplicate signer inflation;
- unchecked datum constructor;
- wrong policy slice;
- witness accepted without edge validation;
- key misalignment in sparse vectors;
- order-sensitive relational rule implementation.

Tests assert that the safe version rejects the defect vectors and, where useful, that a deliberately defective version is caught by a named property. These are not exploit tools or production targets.

## 18. CI capability matrix

### Core lane — required for every merge

- build and unit tests;
- parser/formatter/static semantics;
- domain interpreters;
- kernel properties;
- CPS/UPLC structural checks that do not require private tooling;
- deterministic artifacts where possible;
- CABOL compatibility subset;
- forbidden-dependency lint.

### Evaluator lane — required for compiler release

- pluc or pinned evaluator parse/eval;
- O0–O3 differential;
- canonical corpus vectors;
- cost baselines;
- malformed Data execution.

### Formal lane — informative/required by feature claim

- CABOL Blaster suite and status generation;
- generic proof spikes when present;
- Lean dependency integrity.

### Midnight lane — separate

- current Midnight/ZKIR tests on its authoritative branch/worktree;
- must not be reported as frontend-family Cardano success.

### Long/property lane

- high-volume QCheck/generative tests;
- optimizer fuzzing;
- context/model differential;
- reproducibility across environments.

CI output should state `PASS`, `FAIL`, or `NOT RUN/UNAVAILABLE` per capability.

## 19. Release gates

A compiler-family release is blocked by:

- CABOL regression without approved compatibility note;
- structural validation failure;
- any O0–O3 semantic mismatch on release corpus;
- unresolved schema-lock drift;
- deterministic artifact mismatch under supported reproducible configuration;
- accepted program exceeding its published absolute maximum-bound budget;
- unclassified malformed-input crash;
- source-map failure for required audit fixtures;
- critical/high security issue in compiler trust boundary;
- license/provenance ambiguity in shipped dependencies;
- claim of a script purpose without executable purpose fixture.

Warnings requiring explicit release sign-off:

- moderate cost regression;
- diagnostic prose churn;
- changed non-normative trace order;
- new unsupported optimizer case with fallback to lower level;
- formal lane status reduction when formal proof is not a release claim.

## 20. Test data and provenance

Every generated regression stores:

- generator version and seed;
- typed input plus raw Data;
- schema lock;
- compiler/tool versions;
- originating property;
- minimization history where useful;
- expected result and reason;
- license/provenance if derived from an external public example.

Never copy production contract data or secrets into the corpus.

## 21. Assurance deliverables to the senior reviewer

The review package should include:

1. baseline and current test matrices;
2. C00–C06 semantic differential summary;
3. optimization differential report;
4. kernel law/property report;
5. malformed input report;
6. cost curves at declared bounds;
7. source-map coverage examples;
8. schema evolution demonstration;
9. deterministic artifact hashes;
10. formal evidence scope/trust statement;
11. known gaps and skipped capabilities;
12. one minimized historical defect from each major stage to demonstrate the harness catches real errors.

## 22. Definition of assurance readiness

The family is assurance-ready for a developer preview when:

- tests are organized by explicit capability layers;
- every advancing frontend has an independent domain interpreter or equivalent semantic oracle;
- the cross-language reference corpus runs end to end;
- backend and optimizer differentials pass at O0–O3;
- all public ABI schemas are locked and fuzzed;
- bounds and maximum-size cost results are published;
- source maps survive representative optimized constructs;
- CABOL remains green;
- the limits of Blaster/generic formal verification are stated precisely;
- failures are reproducible from self-contained bundles.
