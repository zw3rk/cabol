# Senior Engineering Review Guide

## 1. Review mandate

The reviewer is asked to determine whether this programme is architecturally sound enough to support parallel implementation without turning CABOL into five coupled, inconsistently specified compilers.

The requested outcome is not a stylistic reaction to the language ideas. It is an evidence-backed decision on:

- the viability of the shared CPS→UPLC platform;
- the correctness and completeness of the shared Cardano semantic boundary;
- whether each proposed language has a defensible computational model and product audience;
- the safety of the parallel work plan;
- the sufficiency of testing, resource, ABI, release, and audit controls;
- which prototypes must precede implementation commitment;
- which languages should advance, narrow, merge, or stop.

The reviewer should challenge both over-sharing and under-sharing. A family can fail by forcing every language through one inappropriate IR, or by duplicating the ledger/backend semantics in four teams.

## 2. Expected review outputs

Please produce:

1. **Executive recommendation** — proceed, proceed with conditions, narrow scope, or stop.
2. **Blocking findings** — issues that must be resolved before parallel implementation.
3. **High-priority nonblocking findings** — important changes that can be staged.
4. **Architecture verdict** — backend extraction, shared kernel, IR boundaries, artifacts, branch strategy.
5. **Per-language verdict** — advance, prototype only, narrow/off-chain, merge with another language, or stop.
6. **Prototype requirements** — precise spikes, inputs, expected evidence, and decision affected.
7. **Risk register corrections** — missing risks or misclassified severity.
8. **Test/evidence gaps** — claims not adequately grounded.
9. **Sequencing corrections** — unsafe dependencies or opportunities for better parallelism.
10. **Suggested ADR decisions** — accept/reject/modify/defer the initial ADRs.
11. **Implementation readiness checklist** — what teams need before work begins.
12. **Open questions for domain experts** — especially Cardano ledger, formal methods, compiler optimization, and product UX.

Use the template in section 18 or an equivalent structure.

## 3. Source hierarchy and evidence handling

Review statements have different authority:

1. **Live repository code and executable tests** — authoritative for current implementation behaviour.
2. **Attached CABOL engineer handoff** — a detailed snapshot, but branch state and corpus counts must be rechecked.
3. **This dossier’s “Established” decisions** — prior design direction to preserve unless evidence overturns it.
4. **This dossier’s “Proposed” designs** — concrete review targets, not implemented facts.
5. **Open questions** — intentionally unresolved.

Do not infer current repository behaviour solely from proposed package names or APIs. Conversely, do not reject a proposed clean architecture merely because the current repository has debt; assess migration risk and value.

## 4. Recommended review method

### Phase A — document review

Read:

1. context/provenance;
2. family overview;
3. CABOL baseline;
4. shared architecture and semantics;
5. each language plan;
6. corpus, implementation, assurance, tooling/security;
7. ADR/open questions.

Record contradictions before resolving them.

### Phase B — repository verification

On the selected CABOL checkout:

```text
git status
git branch/worktree/topology checks
make build
make test
make compile-examples
optimization differential/correctness targets
available pluc integration and cost targets
source-map tests
Blaster status only if relevant capability exists
```

Inspect at minimum:

```text
src/cabol.ml compile_command and other callers
src/cps/cps_ast.mli
src/cps optimizer/validator
src/uplc/uplc_ast.mli
src/uplc/codegen_textual.ml
UPLC optimizer/structural validator/printer
src/common/plutus_v3.ml
source-map modules
Dune package boundaries
LSP compile helper
branch-specific living docs under lode/
```

### Phase C — interface prototype review

Review or commission spikes S1–S6 from the implementation plan. The architecture should not be approved only on diagrams.

### Phase D — semantic review

Walk C01–C06 manually:

- derive intended predicate from prose;
- inspect schema lock;
- test boundary/malformed cases;
- compare language formulations;
- trace domain IR/CPS/UPLC path;
- inspect costs and source maps.

### Phase E — implementation/governance review

Assess ownership, merge gates, versioning, license, evaluator access, maintenance staffing, and release claims.

## 5. Architecture review questions

### 5.1 Shared boundary

- Is CPS the right stable handoff for scalar and domain-specific frontends?
- Is direct lowering from each domain IR to existing CPS sufficiently expressive without semantic distortion?
- Does CPS lack constructs that will cause each frontend to reinvent large encodings?
- Should a smaller language-neutral typed core exist between domain IRs and CPS, or would that recreate false sharing?
- Are `Cps_builder` and kernel operations enough to prevent backend cloning?
- Is “no `TSelect` for new frontends” sustainable and enforceable?
- Which current CPS/UPLC modules need curated `.mli`s, and which must remain private?
- Can the backend service be extracted without changing CABOL observable output?
- Are pre/post optimizer validation and deterministic state uniformly applied today?
- Is an in-tree CPS or UPLC evaluator warranted to reduce dependency on private `pluc`?

### 5.2 State and determinism

- Are all global counters identified?
- Can compilation be made reentrant and parallel-safe?
- Does source-map generation depend on mutable global span/name state?
- Are hash maps/sets printed or traversed deterministically?
- Can batch/LSP compile order change outputs?

### 5.3 Package boundaries

- Is splitting `cabol.common` necessary now, or can compatibility façades suffice?
- Would proposed package granularity make Dune dependency cycles likely?
- Does the kernel import any CABOL surface AST accidentally?
- Can frontend packages depend only on public platform modules?
- Is forbidden-dependency lint practical?

### 5.4 Artifact service

- Does backend input contain enough metadata for source maps, blueprints, manifests, purposes, and schemas?
- Are deploy and debug artifact formats separated appropriately?
- What parts of existing CIP-57/CIP-171/source-map code are truly language-neutral?
- How should stable error codes survive optimization?

## 6. Cardano semantic-kernel review questions

### 6.1 Purpose model

- Are six purpose-typed views faithful to the exact pinned Plutus V3 representation?
- Which current CABOL synthetic names or suffix conventions should be retired versus adapted?
- Does each frontend receive only valid current-purpose fields?
- How are purpose mismatch and malformed ScriptInfo distinguished?
- Are certifying/rewarding/voting/proposing fixtures precise enough, or should those claims be deferred?

### 6.2 Time

- Are open/closed and infinite interval bounds fully specified?
- Is the recommended C01 claim/refund partition correct for the intended policy?
- Are helper names resistant to “current time” misconceptions?
- Can all languages express interval containment and boundary checks without raw constructor knowledge?

### 6.3 Value

- Is the sparse map/vector representation canonical?
- Are zero quantities retained or removed, and does encoding depend on that choice?
- How are signed mint values separated from nonnegative output values?
- Is `covers` defined asset-wise over aligned keys?
- Are policy slicing and unrelated-policy behaviour explicit?
- Do Karda and scalar languages share exactly the same algebra?

### 6.4 Credentials and addresses

- Are payment and stake credentials distinct in every helper?
- What does `value_paid_to` aggregate, exactly?
- How are script credentials treated?
- Are datum/address matching and continuing-script identity precise?

### 6.5 Bounds

- Which ledger collections have protocol-implied versus compiler-profile bounds?
- Is rejecting a valid ledger transaction because it exceeds a language bound acceptable and clearly disclosed?
- Are bound-plus-one cases always tested?
- Can bounds be parameterized without making costs unpredictable or schemas unstable?

### 6.6 ABI

- Can independent frontend declarations resolve to identical schema locks?
- How are constructor tags frozen?
- How will off-chain encoders consume schema definitions?
- Does the proposed compatibility taxonomy cover realistic migrations?
- Should the shared kernel define canonical Data decoders or generated per-schema decoders?

## 7. CABOL compatibility review questions

- Is the selected integration branch correct, given stale `master` and divergent active lines?
- What uncommitted/local-only work or absent remotes threaten reproducibility?
- Which existing tests are reliable release gates versus moving R&D status?
- Can CLI, batch, run, watch, and LSP paths be unified without breaking hidden behaviour?
- Is the warning-only CABOL type checker acceptable as a preserved legacy property, and how should family documentation avoid implying otherwise?
- Does moving V3 preamble/context logic out of CABOL transform risk source compatibility or costs?
- Which source-map assumptions depend on CABOL AST and fresh variable location tables?
- How should existing `TSelect`/Church-encoded paths coexist with the no-`TSelect` frontend contract?
- Does the Blaster generator depend on exact CABOL AST shapes that refactoring could break?
- Should platform extraction occur on the Cardano/Blaster line and later be ported to Midnight, or on a new reconciled branch?
- What is the smallest safe CABOL migration sequence?

## 8. PasCard review questions

### Product and motivation

- Does PasCard solve a real audit/readability need beyond Aiken or a disciplined Plinth subset?
- Are Pascal users actually a meaningful audience, or is Pascal primarily a design vocabulary?
- Is the slogan “contracts that look like specifications, behave like programs, and audit like financial controls” reflected in concrete tooling?

### Semantics

- Is mutation restricted enough to preserve clear validation semantics?
- Should procedures exist in version 1, or only pure functions plus validator body?
- Are records/variants/subranges/bounded collections sufficient?
- Is exception-free explicit partiality usable?
- Are loop forms auditable and statically bounded?
- Is recursion entirely absent or admitted only for structural compile-time-known forms?
- Are public variants exhaustively matched?

### Compiler

- Is PasCore distinct enough from BasicCore to justify separate IRs?
- Could PasCard be the first frontend and reference implementation for platform APIs?
- Do method-like Cardano helpers hide cost/partiality?
- Does the formatter produce a stable audit document?

### Decision test

Compare C01, C02, C03, and C06 against equivalent Aiken/Plinth and CABOL implementations. Advance only if review and error explanation materially improve for the target audience without unacceptable cost.

## 9. AdaBasic review questions

### Product and motivation

- Does BASIC familiarity actually lower the barrier to correct eUTxO reasoning?
- Is the language positioned for education, business analysts, generated policy, or production engineers?
- Would an educational syntax create false confidence in production safety?

### Semantics

- Are all historical BASIC hazards explicitly absent?
- Is `DIM` useful or ceremony without dynamic typing?
- Are `TYPE`, `ENUM`, `SELECT CASE`, `REQUIRE`, `ACCEPT`, and `REJECT` a coherent minimal core?
- Are loops visible and bounded?
- Should functions/subroutines be permitted in version 1?
- Does line-number nostalgia have any place? Recommended answer is no; reviewer should confirm.

### Tooling

- Is the `explain` output sufficiently differentiated from PasCard?
- Can diagnostics teach Cardano concepts without substituting misleading metaphors?
- Are examples readable to a non-developer after a short introduction?

### Decision test

Ask representative target users to modify C01/C02 safely under tests. Compare error recovery and comprehension with PasCard and Aiken. If the audience still needs equivalent compiler expertise, narrow AdaBasic to teaching/generation.

## 10. CardaLog review questions

### Product and semantics

- Are authorization, policy composition, and witness checking genuinely more natural as relations?
- Is the language Datalog-like enough to be finite and predictable while retaining useful Prolog familiarity?
- Are relation semantics set by default, with bags explicit?
- Are modes and determinism declarations necessary, usable, and checkable?
- Is stratified negation sufficient?
- Which aggregates are admitted, and over what bounds?
- Is recursion required on chain, or should version 1 support only explicit witness validation/nonrecursive rules?
- Does bounded closure have a cost model reviewers can understand?
- Can duplicate derivations affect authorization or only explanation?

### Architecture

- Does RelCore lower cleanly to bounded folds/indexes rather than a generic unification engine?
- Is a small finite-domain interpreter independent enough to be an oracle?
- What join planning is safe before sophisticated optimization?
- How are relation facts extracted from context without materializing unbounded tables?

### Witness/proof terminology

- Is “transactions as proofs” likely to be mistaken for formal proof?
- Are derivation explanations and proof-carrying redeemer witnesses clearly separated?
- Does on-chain witness validation recheck every required relation/edge?

### Decision test

Implement C02 and C13. Compare naive, indexed, and witness-validation costs. If useful recursion/planning cannot be admitted safely on chain, explicitly split CardaLog into off-chain planner plus verifier subset.

## 11. Karda review questions

### Product and semantics

- Are reconciliation, payout, reserve, and conservation policies common enough to justify a separate language?
- Is canonical ASCII source sufficiently readable, or does K/APL terseness undermine auditability?
- Are named axes/keys mandatory where alignment affects money?
- Is the array/table type system implementable without becoming a research project larger than the compiler family?
- Are tables and arrays one coherent model or two adjacent DSLs?
- How are missing values represented?
- Are duplicate keys rejected, aggregated, or typed?
- Which reductions/scans/joins are admitted in version 1?
- Can group/join bounds be inferred or must users annotate them?

### Optimization and audit

- Does ArrayCore preserve enough high-level structure for fusion and audit-normal expansion?
- Can fusion alter failure order/partial lookup semantics?
- Is audit-normal form small enough for C05 at maximum bounds?
- Are sparse `Value` operations shared with the kernel rather than reimplemented?

### Decision test

Implement C05 and C12. Compare source clarity, audit-normal output, costs, and implementation complexity with PasCard/CardaLog. If only a small set of combinators is compelling, consider Karda as an embedded obligation/data-analysis layer instead of a full independent frontend.

## 12. Cross-language portfolio questions

- Are five languages—including CABOL—too many products for the available maintenance team?
- Does each language have a unique natural showcase and target persona?
- Could PasCard and AdaBasic share more implementation without merging semantics/UX?
- Could CardaLog and Karda be domain sublanguages callable from PasCard/CABOL rather than deployable entry languages?
- Is one common schema/module system feasible across surface syntaxes?
- How will documentation prevent users from choosing based only on nostalgic syntax?
- Is there a decision framework that recommends an existing ecosystem language when it is the better choice?
- What is the minimum staffing needed to maintain parser/type checker/LSP/docs/tests for each advancing frontend?
- Which language should be implemented first to validate the platform with lowest semantic risk?

## 13. Testing and verification review questions

- Are three independent oracles realistic for every fixture?
- Is the reference model genuinely independent from kernel defects?
- Should kernel semantics have a second implementation for critical operations such as `Value` and intervals?
- Are O0–O3 differential checks sufficient without an in-tree evaluator?
- How should evaluator unavailability affect CI/release?
- Are malformed-data fuzz cases comprehensive?
- Does source-map testing cover optimizer CSE/hoisting accurately?
- Are cost thresholds tied to pinned protocol cost models?
- Are maximum-bound adversarial cases viable in CI?
- Which properties merit formal proof first?
- Can the existing Blaster path be modularized, or should a separate generic proof effort start?
- What exactly does `product-closed` evidence imply for users?

## 14. Security and release review questions

- Is the TCB accurately stated?
- Is schema lock enforcement strong enough to prevent off-chain drift?
- Are compiler profiles safe and nonsemantic?
- Is there any raw escape hatch that invalidates audit claims?
- Are deterministic builds achievable with current source-map and pretty-print code?
- Is release signing/attestation feasible for the organization?
- Are dependency licenses and private tool access compatible with distribution goals?
- Does the incident plan cover deployed script hashes and migration?
- Are language-specific security hazards reflected in diagnostics and tests?
- Does editor tooling avoid source exfiltration and automatic code execution?

## 15. Parallel implementation review questions

- Is W1/W2 staffed with enough seniority to avoid four teams designing shared semantics by pull request?
- Can frontend teams productively prototype before interfaces freeze without creating throwaway systems?
- Are the M0–M3 gates strict enough?
- Is the integration cadence realistic with current branch divergence?
- Are worktree/build-lock conflicts understood?
- Which tasks can truly run independently?
- Are ownership and approval rules too heavy or too weak?
- Should one frontend serve as platform pilot before all four lower to CPS?
- What is the likely maintenance burden of separate LSP binaries and docs?
- Are stop/narrow criteria actionable rather than rhetorical?

## 16. Required prototype evidence

Before approving broad implementation, the reviewer should require at least:

### P1 — backend service

- direct CPS C00;
- CLI/batch/LSP same normalized artifact;
- deterministic repeated/order-random compilation;
- CABOL corpus delta report.

### P2 — shared ABI

- one shared schema declared in PasCard and AdaBasic;
- identical lock/encoding/blueprint;
- malformed-data matrix;
- off-chain encoder demonstration.

### P3 — CardaLog

- C02 threshold relation;
- finite interpreter versus compiled execution;
- duplicate/set and aggregate tests;
- measured maximum bound.

### P4 — Karda

- C05 payout subset;
- explicit keyed alignment;
- ArrayCore versus audit-normal versus compiled execution;
- cost curve and source mapping.

### P5 — purpose views

- one raw fixture for each of six V3 purposes;
- centralized decode;
- clear unsupported fields/cases.

### P6 — source maps

- optimized PasCard nested requirement;
- CardaLog aggregate rule;
- Karda fused group/reduction;
- editor/source map demonstration.

Without this evidence, approve only exploratory work, not a parallel product programme.

## 17. Suggested scoring rubric

Score 0–4 with comments; do not reduce the decision to an average.

| Area | 0 | 2 | 4 |
|---|---|---|---|
| Backend reuse | infeasible/duplicated | plausible with significant debt | stable narrow service demonstrated |
| Cardano semantics | duplicated/ambiguous | mostly specified, gaps | centralized, pinned, executable |
| CABOL compatibility | high unknown regression | testable migration | demonstrated no-regression path |
| Language differentiation | cosmetic | some natural examples | clear audience and unique wins |
| Static safety | major unsafe ambiguity | bounded subset partly specified | precise admitted subset and diagnostics |
| Cost predictability | hidden/unbounded | bounds with gaps | maximum-bound evidence and explainability |
| Verification/testing | examples only | layered plan/prototypes | independent differential evidence |
| Tooling/audit UX | internal tooling | CLI/basic maps | coherent artifacts/LSP/explain |
| Security/versioning | ad hoc | policies drafted | executable gates and provenance |
| Maintainability | unsustainable | conditional staffing | credible ownership and stop criteria |

Any score 0 in backend reuse, Cardano semantics, CABOL compatibility, or cost predictability is blocking regardless of total.

## 18. Review report template

```markdown
# Cardano Language Family — Senior Engineering Review

## 1. Executive recommendation
Proceed / Proceed with conditions / Narrow / Stop

## 2. Scope and evidence reviewed
- repository commit/worktree
- commands/tests run
- documents inspected
- unavailable capabilities

## 3. Blocking findings
### B-01 — Title
Severity:
Affected workstreams/languages:
Evidence:
Why it blocks:
Required resolution:
Acceptance test:

## 4. High-priority findings
### H-01 — Title
...

## 5. Architecture verdict
### Backend extraction
### Shared kernel/ABI
### Domain IRs
### Artifacts/tooling
### Branch/integration plan

## 6. Per-language verdicts
### CABOL
Verdict:
Conditions:
### PasCard
...

## 7. Prototype results and required next spikes
| Spike | Result | Decision impact | Next action |

## 8. Testing, verification, and costing verdict

## 9. Security, compatibility, and release verdict

## 10. ADR recommendations
| ADR | Accept/modify/reject/defer | Rationale |

## 11. Revised sequencing and ownership

## 12. Open questions requiring specialist input

## 13. Implementation readiness checklist

## 14. Final go/no-go conditions
```

## 19. Definition of a useful review

A useful review does not merely say that the ideas are interesting or that implementation is possible. It identifies the smallest architecture that can safely test the family thesis, specifies which evidence is missing, and prevents teams from committing to language breadth before the shared semantic and backend contracts are proven.
