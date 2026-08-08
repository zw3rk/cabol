# Cross-Language Example Contract Corpus

## 1. Purpose of the corpus

The family needs one semantic corpus that is more authoritative than syntax examples and less brittle than UPLC golden text. Its job is to answer four questions continuously:

1. Do all frontends agree on the Cardano meaning of the same policy?
2. Does each frontend preserve its distinctive mental model rather than becoming a token-level translation of another?
3. Do source schemas, datum/redeemer encodings, purpose checks, error classes, and cost bounds remain compatible across compiler releases?
4. Can a reviewer understand the intended rule without first trusting any compiler implementation?

The corpus is therefore both a test suite and a compact executable specification. Every canonical contract has:

- a language-neutral policy statement;
- a pinned datum, redeemer, parameter, and context schema;
- a reference predicate or reference transition system;
- positive, negative, malformed-data, and boundary scenarios;
- implementations in every language for which the example is natural;
- compiled execution checks at `-O0` through `-O3`;
- source-map and diagnostic expectations;
- a cost model and regression budget;
- a statement of which differences between implementations are intentional.

The corpus must not equate “same source shape” with “same semantics.” PasCard, AdaBasic, CardaLog, Karda, and CABOL should be allowed to express the same policy in visibly different ways. The common oracle is observable validator behaviour over a pinned ScriptContext model.

## 2. Repository location and layout

Proposed layout:

```text
examples/
  family/
    README.md
    schemas/
      common.schema.json
      credential.schema.json
      value.schema.json
      ...
    contexts/
      v3/
        spending/
        minting/
        certifying/
        rewarding/
        voting/
        proposing/
    contracts/
      C00-always/
      C01-vesting-refund/
      C02-threshold-treasury/
      C03-one-shot-mint/
      C04-two-party-escrow/
      C05-batch-payout/
      C06-state-machine-counter/
      C07-continuing-vault/
      C08-withdrawal-authorization/
      C09-certificate-authorization/
      C10-vote-authorization/
      C11-proposal-authorization/
      C12-multi-asset-conservation/
      C13-bounded-delegation/
    generated/
      script-context-data/
      expected-results/
      costs/
```

Each contract directory contains:

```text
SPEC.md                         human-readable normative policy
model.ml                        OCaml reference predicate or transition model
schema-lock.json                canonical ABI lock
vectors.json                    source-independent scenario vectors
cabol/                          CABOL implementation and expected artifacts
pascard/                        PasCard implementation and expected artifacts
adabasic/                       AdaBasic implementation and expected artifacts
cardalog/                       CardaLog implementation and expected artifacts
karda/                          Karda implementation and expected artifacts
expected/
  semantics.json                accept/reject/error oracle
  diagnostics.json              intentionally invalid-source oracle
  costs.json                    baselines and thresholds
  artifact-manifest.json        required artifact classes
```

A language directory may contain `NOT-APPLICABLE.md` rather than a contrived implementation. For example, a scalar always-accept fixture need not be presented as a flagship Karda example, although Karda still needs a backend smoke test that compiles an equivalent validator.

## 3. Normative comparison model

### 3.1 Observable outcomes

For a valid invocation, the normative observable outcome is one of:

```text
Accept
Reject(code, public_message_class)
MalformedInput(code)
ResourceBoundExceeded(code)
CompilerFailure                              only in negative compiler tests
```

UPLC traces are not the primary semantic oracle because trace text, optimization, and diagnostic lowering may legitimately differ. The harness records traces as supporting evidence, but compares stable error codes and accept/reject classes.

### 3.2 Semantic equivalence

Two implementations of a corpus contract are semantically equivalent when, for every vector in the pinned vector set and every generated context admitted by the model constraints, they:

- agree on acceptance versus rejection;
- agree on malformed-input versus ordinary policy rejection;
- do not accept an invocation outside their declared script purpose;
- preserve the pinned schema encoding;
- remain within the declared static bounds;
- produce no free variables, invalid UPLC, or optimizer-dependent outcome.

They are not required to:

- compile to byte-identical UPLC;
- consume identical CPU or memory;
- use identical trace strings;
- expose identical source-level helper functions;
- have identical source size;
- express the policy in the same order.

### 3.3 Three oracles

Every nontrivial fixture should use three independent checks:

1. **Reference model:** direct OCaml model over decoded, nominal host values.
2. **Frontend interpreter:** evaluation of the typed domain IR before CPS, where practical.
3. **Compiled validator:** UPLC execution through `pluc` or another pinned evaluator.

Agreement between only the frontend interpreter and its own lowering is insufficient; the reference model should be implemented independently and kept deliberately simple.

### 3.4 Schema identity classes

Schema comparison uses three categories:

- **Identical:** constructor tags, field ordering, nesting, and primitive representation must match exactly across languages.
- **Compatible:** the policy meaning is shared, but a language-specific convenience wrapper is erased before the ABI boundary.
- **Independent:** examples share a policy family but deliberately expose different public schemas; they are compared semantically only after an explicit adapter.

Canonical family examples should prefer `Identical`. `Independent` requires a written rationale in the fixture specification.

## 4. Shared scenario dimensions

Every contract vector is tagged along common dimensions so coverage can be measured rather than inferred:

| Dimension | Representative values |
|---|---|
| Script purpose | spending, minting, certifying, rewarding, voting, proposing |
| Data validity | valid, wrong constructor, wrong arity, wrong primitive, oversized collection |
| Time relation | before, exactly at lower bound, inside, exactly at upper bound, after, unbounded |
| Signatures | missing, one valid, duplicate, threshold met, unrelated extra signer |
| Value relation | exact, deficient, surplus, unexpected asset, zero, negative mint quantity |
| Inputs | seed present, seed absent, duplicate-like reference attempt, unrelated inputs |
| Outputs | exact continuation, no continuation, multiple continuations, wrong address, wrong datum |
| Bounds | empty, one, maximum, maximum plus one |
| Optimization | O0, O1, O2, O3 |
| Encoding | canonical, semantically plausible but noncanonical, malformed |

Vector generation should use these tags to enforce pairwise or higher-order coverage, rather than relying only on hand-picked examples.

## 5. C00 — backend sanity: always accept and always reject

### 5.1 Purpose

Pin the extracted CPS-to-UPLC backend before any language semantics are involved. This fixture detects:

- incorrect entry wrapping;
- forgotten deterministic counter resets;
- structural validation omissions;
- source-map span corruption;
- optimizer changes that alter terminal behaviour;
- CLI/LSP/backend orchestration drift.

### 5.2 Contracts

```text
AlwaysAccept(ctx) = Accept
AlwaysReject(ctx) = Reject("C00_REJECT")
```

There should be one direct CPS construction plus the smallest legal implementation in each frontend.

### 5.3 Required vectors

- one valid ScriptContext for every supported purpose;
- malformed ScriptContext constructor;
- ScriptContext with missing fields;
- repeated compilation in one process, in varying order, to prove deterministic names and text;
- compile through CLI, library, batch, and LSP preview paths and compare artifact hashes.

### 5.4 Acceptance criteria

- identical semantic outcome at O0–O3;
- deterministic output per configuration;
- no frontend reaches into `Codegen_textual` directly once `cabol.backend` is stable;
- malformed context produces a stable malformed-input class, not an arbitrary builtin failure.

## 6. C01 — vesting with beneficiary claim and owner refund

### 6.1 Normative policy

A UTxO locks value for a beneficiary until a deadline. There are two actions:

- `Claim`: allowed only when the transaction validity interval starts at or after the deadline and the beneficiary signs;
- `Refund`: allowed only when the transaction validity interval ends at or before the deadline according to the chosen boundary convention, and the explicit refunder signs.

The design must not use a fictional `CurrentTime`. It validates the transaction’s interval.

### 6.2 Pinned schema

```text
Datum VestingDatum {
  beneficiary : Credential
  refunder    : Credential
  deadline    : PosixTime
}

Redeemer VestingAction =
  | Claim
  | Refund
```

Version 1 must decide and lock whether refund is permitted when the validity upper bound equals the deadline. The recommended partition is:

```text
Claim  requires lower_bound >= deadline
Refund requires upper_bound <  deadline
```

This avoids an overlap at the boundary. An alternative `<=` policy is possible but must be an explicit ADR and fixture update.

### 6.3 Reference predicate

```text
vesting(datum, action, tx) =
  match action with
  | Claim ->
      interval_starts_at_or_after(tx.valid_range, datum.deadline)
      && signed_by(tx, datum.beneficiary)
  | Refund ->
      interval_ends_before(tx.valid_range, datum.deadline)
      && signed_by(tx, datum.refunder)
```

### 6.4 Core vectors

| ID | Action | Interval | Signer | Expected |
|---|---|---|---|---|
| C01-P01 | Claim | lower = deadline | beneficiary | accept |
| C01-P02 | Claim | lower > deadline | beneficiary + extras | accept |
| C01-N01 | Claim | lower < deadline | beneficiary | reject: too early |
| C01-N02 | Claim | lower unbounded | beneficiary | reject: no safe lower bound |
| C01-N03 | Claim | lower >= deadline | nobody | reject: missing beneficiary |
| C01-P03 | Refund | upper < deadline | refunder | accept |
| C01-N04 | Refund | upper = deadline | refunder | reject under recommended partition |
| C01-N05 | Refund | upper > deadline | refunder | reject: refund window closed |
| C01-N06 | Refund | upper unbounded | refunder | reject: no safe upper bound |
| C01-N07 | Refund | upper < deadline | beneficiary only | reject: missing refunder |
| C01-M01 | any | malformed interval Data | any | malformed input |
| C01-M02 | invalid constructor | valid | any | malformed redeemer |

### 6.5 Language emphasis

- **CABOL:** record-oriented business procedure and explicit paragraphs for claim/refund.
- **AdaBasic:** approachable `SELECT CASE` and `REQUIRE` statements.
- **PasCard:** nominal interval API and variant matching.
- **CardaLog:** derive `authorized(Action)` from interval and signature facts.
- **Karda:** valid as a smoke fixture, but not a showcase; the policy is scalar and relational rather than array-heavy.

### 6.6 Review traps

- checking containment of the deadline instead of the claimed partition;
- accepting a missing bound as “infinite in the convenient direction” without an explicit semantic rule;
- deriving the refunder from an input owner implicitly rather than pinning it in the datum or parameters;
- allowing constructor decode failures to collapse into ordinary authorization failure;
- referring to wall-clock time in documentation or diagnostics.

## 7. C02 — threshold treasury

### 7.1 Normative policy

A treasury UTxO may be spent when at least `threshold` distinct authorized credentials sign the transaction. Duplicate signers in the transaction representation or duplicate keys in the datum must not inflate the count.

### 7.2 Pinned schema

```text
Datum TreasuryDatum {
  members   : BoundedSet<Credential, 32>
  threshold : Positive<Int>
}

Redeemer TreasuryAction = Spend
```

Static/data invariants:

```text
1 <= threshold <= |members|
|members| <= 32
members are canonical and unique
```

### 7.3 Reference predicate

```text
valid_members(d) =
  unique(d.members)
  && 1 <= d.threshold
  && d.threshold <= length(d.members)

signed_member_count(d, tx) =
  cardinality(set(d.members) ∩ set(tx.signatories))

treasury(d, tx) =
  valid_members(d)
  && signed_member_count(d, tx) >= d.threshold
```

### 7.4 Core vectors

- 1-of-1 exact signer;
- 2-of-3 with two authorized signers;
- 2-of-3 with one authorized and many unrelated signers;
- 2-of-3 with the same credential duplicated in malformed datum encoding;
- threshold zero;
- threshold greater than member count;
- empty members;
- maximum 32 members, threshold 32;
- 33 members rejected at decode or bound guard;
- reordered members with canonical-set schema policy;
- signer list containing duplicates if the ledger/context representation permits a constructed test value.

### 7.5 Language emphasis

- **CABOL:** an institutional authorization checklist.
- **AdaBasic:** a bounded loop and explicit counter; compiler must prove/insert the 32-element bound.
- **PasCard:** `BoundedSet` and a pure fold over members.
- **CardaLog:** aggregate `count distinct Member` over `member(Member), signed(Member)`.
- **Karda:** vectorized membership mask and `+/` reduction.

This is a key semantic equivalence fixture because the computational style differs substantially while the oracle is compact.

### 7.6 Cost dimensions

Measure CPU and memory over:

```text
member_count ∈ {1, 2, 4, 8, 16, 32}
signer_count ∈ {0, 1, 4, 16, 32}
threshold ∈ {1, floor(n/2), n}
```

The cost report should separate decode cost, membership cost, and aggregation cost where the tooling can attribute them. Karda and CardaLog optimizations must not silently alter duplicate semantics.

## 8. C03 — exact one-shot minting policy

### 8.1 Normative policy

A policy may mint exactly one token with a pinned token name when:

- a specific seed output reference is consumed;
- the issuer credential signs;
- the mint field under the current policy ID contains exactly the expected asset and quantity;
- no other asset name under the policy is minted or burned.

### 8.2 Parameters and redeemer

```text
Parameters OneShotParams {
  seed       : TxOutRef
  issuer     : Credential
  token_name : TokenName
}

Redeemer MintAction = Mint
```

No datum is used.

### 8.3 Reference predicate

```text
one_shot(p, ctx) =
  purpose(ctx) = Minting(current_policy)
  && input_refs(ctx.tx) contains p.seed
  && signed_by(ctx.tx, p.issuer)
  && policy_slice(ctx.tx.mint, current_policy)
       = singleton_map(p.token_name, 1)
```

The equality is exact, not “at least one expected token.”

### 8.4 Core vectors

- exact mint, seed consumed, issuer signed;
- seed absent;
- seed only in reference inputs, not consumed;
- issuer absent;
- quantity 0, 2, or -1;
- expected token plus another token name under current policy;
- expected token plus mint under another policy: explicitly decide whether unrelated policies are permitted; recommended answer is yes because the policy controls only its own policy ID;
- wrong script purpose;
- current policy extraction malformed;
- seed consumed twice cannot occur in a valid ledger transaction, but malformed/reference-model tests should ensure the language does not depend on multiplicity.

### 8.5 Language emphasis

This is a strong `Value`-semantics fixture and must be implemented in all languages. Karda should express the policy slice as a keyed sparse vector equality. CardaLog should avoid pretending `Value` is an unordered list without multiplicity semantics.

## 9. C04 — two-party escrow with arbiter

### 9.1 Normative policy

An escrow locks a payment and admits three actions:

- `Release`: seller receives the locked value; buyer signs.
- `Refund`: buyer receives the locked value after the refund deadline; seller signs, or a separate policy may allow buyer-only timeout refund.
- `Resolve(winner)`: arbiter signs and the winner receives the locked value.

The first corpus version should use the clearest policy, not the most commercially flexible one:

```text
Release requires buyer signature and payment to seller.
Refund requires seller signature and payment to buyer.
Resolve(Buyer|Seller) requires arbiter signature and payment to selected party.
```

A later timed variant can test interval logic separately.

### 9.2 Schema

```text
Datum EscrowDatum {
  buyer   : Credential
  seller  : Credential
  arbiter : Credential
  locked  : Value
}

Redeemer EscrowAction =
  | Release
  | Refund
  | Resolve(EscrowParty)

EscrowParty = Buyer | Seller
```

### 9.3 Payment predicate

The fixture must define whether “receives” means:

- one output exactly equal to `locked`;
- aggregate value paid to any address controlled by the credential covers `locked`;
- aggregate value covers `locked` after excluding change or continuing-script outputs.

Recommended version 1 meaning:

```text
value_paid_to(tx.outputs, credential) covers locked
```

This exercises aggregation and multi-asset coverage while not constraining wallet output shape.

### 9.4 Core vectors

- each action with exact payment and correct signature;
- correct signer, deficient lovelace;
- correct signer, deficient native asset;
- split payment across two outputs;
- surplus payment;
- payment to an address with same stake credential but wrong payment credential;
- arbiter resolves to buyer/seller;
- invalid party constructor;
- unrelated signatures only;
- datum with overlapping roles, such as buyer = seller; decide whether allowed. Recommended: legal unless the application schema forbids it, because validator semantics remain well-defined.

### 9.5 Language emphasis

- PasCard and AdaBasic show variants/`SELECT CASE` clearly.
- CardaLog shows authorization and beneficiary derivation as separate relations.
- Karda shows `value_paid_to` as group-by credential plus sparse `Value` coverage.
- CABOL shows the business control flow and payment obligations.

## 10. C05 — batch payout obligations

### 10.1 Normative policy

A datum or parameter table contains up to 64 obligations `(recipient, asset, amount)`. The transaction must pay each recipient at least the aggregate value owed after grouping duplicate recipient/asset rows.

### 10.2 Schema

```text
PayoutRow {
  recipient : Credential
  asset     : AssetId
  amount    : Positive<Int>
}

PayoutPlan = BoundedList<PayoutRow, 64>
Redeemer = ExecutePayout
```

Duplicate rows are legal and aggregate additively. Row order is irrelevant. Zero and negative amounts are invalid at the schema boundary.

### 10.3 Reference predicate

```text
due[r, a]  = sum(row.amount | row.recipient = r, row.asset = a)
paid[r, a] = sum(output.value[a] | payment_credential(output.address) = r)
accept iff ∀ r,a in due: paid[r,a] >= due[r,a]
```

This is Karda’s canonical showcase and a crucial test that sparse `Value` alignment is explicit.

### 10.4 Core vectors

- one obligation, exact payment;
- duplicate obligations aggregate;
- one recipient, multiple assets;
- multiple recipients, same asset;
- payment split across outputs;
- surplus ignored;
- one missing asset component;
- recipient absent from output table;
- empty plan: decide policy. Recommended: reject as invalid business input rather than vacuously accept;
- 64 rows at bound;
- 65 rows rejected before aggregation;
- outputs at configured context-view bound and bound plus one;
- asset-key hash collision is not a semantic concern but implementation must use structural key equality, not an unsafe truncated hash.

### 10.5 Language coverage

- **Karda:** normative showcase implementation.
- **CardaLog:** natural relation + aggregate implementation.
- **PasCard:** bounded nested aggregation/fold implementation; useful as a cost comparison.
- **AdaBasic:** optional advanced fixture; include only after bounded collection APIs are intelligible.
- **CABOL:** business-report/table style makes this reasonably natural and useful for comparison.

### 10.6 Audit-normal oracle

The Karda compiler must emit an audit-normal expansion equivalent to:

```text
for each distinct recipient in plan:
  due_value := sum singleton(asset, amount) over rows for recipient
  paid_value := sum output.value over outputs whose payment credential is recipient
  require paid_value covers due_value
```

The normal form is compared to the reference model, not executed as a second source language.

## 11. C06 — bounded state-machine counter

### 11.1 Normative policy

A script state contains a counter and owner. The owner may increment by one until a maximum. The transaction must create exactly one continuing output at the same script with the updated datum and preserve at least the locked value.

```text
Datum CounterState {
  owner : Credential
  count : NonNegative<Int>
  max   : NonNegative<Int>
}

Redeemer CounterAction = Increment
```

Rules:

```text
owner signs
count < max
exactly one continuing output
next.owner = owner
next.max = max
next.count = count + 1
next.value covers current_input.value
```

### 11.2 Why it matters

This fixture pins:

- current input discovery for a spending script;
- continuing-output identification;
- datum decoding from outputs;
- exact cardinality checks;
- state transition versus simple authorization;
- preservation of multi-asset value.

### 11.3 Core vectors

- correct transition;
- count at max;
- count jumps by two;
- owner or max changes;
- no continuing output;
- two continuing outputs;
- correct datum at wrong script address;
- continuing output value deficient in one asset;
- inline datum absent or hash-only datum under a policy that requires inline datum;
- malformed next datum;
- unrelated outputs do not affect exact continuing-output count.

### 11.4 Language emphasis

PasCard should make the state transition particularly audit-friendly. CardaLog can derive `next_state` and prove uniqueness. Karda can express output filtering and cardinality but should not obscure scalar state checks. AdaBasic demonstrates that an approachable syntax can still encode exact UTxO continuation semantics.

## 12. C07 — continuing vault with partial withdrawal

### 12.1 Normative policy

A vault permits an authorized signer to withdraw at most a bounded amount while recreating the vault with the same policy parameters and a correctly reduced accounting balance.

This fixture is intentionally harder than C06 because transaction value conservation and datum accounting can disagree if one is checked incompletely.

### 12.2 Suggested schema

```text
Datum VaultState {
  owners             : BoundedSet<Credential, 16>
  threshold          : Positive<Int>
  accounted_balance  : Value
  max_withdrawal     : Value
  nonce              : NonNegative<Int>
}

Redeemer VaultAction {
  requested : Value
}
```

Rules:

- threshold authorization as in C02;
- `requested` is nonnegative and covered by `max_withdrawal`;
- current input value covers `accounted_balance`;
- exactly one continuing output;
- next datum increments nonce and subtracts requested from accounted balance;
- continuing output value covers next accounted balance;
- payment to non-script outputs covers requested under an explicit beneficiary rule.

### 12.3 Status

This should be a second-wave fixture after C02, C05, and C06 are reliable. It is valuable for exposing under-specified `Value` subtraction, nonnegativity, and continuation rules.

## 13. C08 — reward withdrawal authorization

### 13.1 Purpose

Exercise the `REWARDING`/withdrawal purpose rather than letting the family claim six-purpose support based only on type declarations.

### 13.2 Normative policy

A withdrawal is authorized when:

- the script purpose identifies the expected reward credential;
- an operator credential signs;
- the amount withdrawn for the script credential is no greater than a configured cap;
- an optional destination-control rule is met.

Suggested parameters:

```text
RewardParams {
  operator : Credential
  cap      : Lovelace
}
```

The reference model must use the exact Plutus V3 withdrawal map semantics and current purpose encoding, not a copied spending-context approximation.

## 14. C09 — certificate authorization

### 14.1 Purpose

Exercise `CERTIFYING` and the exact certificate/purpose representation.

### 14.2 Normative policy

A governance or staking certificate action is allowed only for a pinned credential and with authorization from a configured operator. The first fixture should select one certificate form actually represented in the shared kernel, then reject all others explicitly.

The fixture specification must be updated from the live ledger/API schema during implementation; this dossier intentionally does not invent constructor indices beyond what the CABOL `plutus_v3` tables and pinned dependencies establish.

## 15. C10 — voting authorization

### 15.1 Purpose

Exercise Plutus V3 `VOTING` context decoding, not merely generic signatures.

### 15.2 Normative policy

A voter script allows a vote only when:

- the current voter identity matches a parameter;
- a governance operator signs;
- the vote is one of the allowed choices for the configured action class;
- an optional validity interval constraint holds.

The exact schema should be derived from the pinned Cardano ledger representation before frontend syntax is frozen.

## 16. C11 — proposal authorization

### 16.1 Purpose

Exercise Plutus V3 `PROPOSING` context decoding and proposal-procedure inspection.

### 16.2 Normative policy

A proposal is allowed when its deposit, return credential, and governance action satisfy configured constraints and a proposer credential signs.

As with C09 and C10, the fixture starts as a kernel/backend spike. Frontends should not independently reverse-engineer raw constructor positions.

## 17. C12 — multi-asset conservation and fee exclusion

### 17.1 Normative policy

For a selected set of assets, aggregate input value plus mint must cover aggregate output value, with the appropriate treatment of fee and ADA. This is not intended to revalidate ledger conservation. It is a language/`Value` algebra fixture that pins:

- policy/token key alignment;
- ADA versus native-asset treatment;
- signed mint quantities;
- sparse zero elimination;
- exact versus coverage comparison.

### 17.2 Variants

- exact conservation over native assets only;
- coverage of a reserve basket;
- no mint/burn of protected assets;
- fee-aware ADA relation, only if the reference model is precise.

Karda is the primary expression; PasCard and CardaLog provide independent formulations.

## 18. C13 — bounded delegation chain

### 18.1 Normative policy

An owner may authorize a delegate, who may authorize another delegate, up to a compile-time or datum-declared maximum depth. The transaction signer is authorized if a valid chain from owner to signer exists, all edges are within their validity intervals, and there is no repeated node in the supplied witness.

### 18.2 Why it matters

This is CardaLog’s showcase for bounded relational closure and proof-carrying redeemers. It also tests whether the language distinguishes:

- recomputing a search on chain;
- validating a supplied path witness;
- trusting a witness without checking each edge.

### 18.3 Recommended first version

Use a proof-carrying redeemer:

```text
DelegationWitness = BoundedList<Credential, 8>
```

The validator checks the path locally against a bounded relation in the datum. CardaLog may derive the path off chain, but the on-chain predicate must validate it independently.

### 18.4 Core vectors

- direct delegation;
- multi-hop path at maximum depth;
- path too long;
- missing edge;
- repeated node/cycle;
- expired edge;
- signer not equal to path endpoint;
- valid alternative path exists but supplied witness invalid: reject, unless the policy explicitly falls back to search;
- malformed relation or witness.

## 19. Invalid-source corpus

Runtime vectors alone do not test the languages’ safety promises. Every frontend must maintain invalid programs with stable diagnostic codes.

### 19.1 Shared invalid classes

- use `CurrentTime` or an equivalent fictional point-time API;
- compare `Value` with scalar `<` or `>`;
- iterate an unbounded context collection without a declared/inserted guard;
- assume a datum constructor without exhaustive decode handling;
- access spending-only context fields in a minting validator;
- accept a bag where a set is required without deduplication;
- use a partial lookup without handling absence;
- define recursion outside an admitted bounded form;
- rely on source declaration order where semantics are order-independent;
- construct a schema whose constructor tags conflict with a lock.

### 19.2 Language-specific invalid classes

**PasCard**

- recursive procedure;
- non-exhaustive `case` over a public variant;
- implicit integer-to-lovelace conversion;
- mutation across a pure function boundary;
- loop over unbounded list.

**AdaBasic**

- `GOTO`;
- undeclared variable/implicit `DIM`;
- implicit string/number conversion;
- `FOR EACH` over unbounded collection;
- fallthrough from validator without `ACCEPT`/`REJECT` or equivalent total result.

**CardaLog**

- unbound variable in negation;
- recursive aggregate through same stratum;
- predicate called in unsupported mode;
- declared `det` predicate with duplicate proofs;
- term-generating recursion.

**Karda**

- positional arithmetic on differently keyed axes;
- duplicate key in a uniquely keyed table without aggregation policy;
- implicit scalar broadcast that changes rank unexpectedly;
- partial lookup used as total;
- scan or join whose bound cannot be established.

## 20. Context generator design

### 20.1 Typed generator first

Generate a typed host-side `Script_context_model.t`, then encode it through the same pinned ABI encoder used by fixtures. Do not generate arbitrary raw `Data` for ordinary semantic properties; malformed-data fuzzing is a separate layer.

### 20.2 Valid ledger-like constraints

The generator should normally enforce basic ledger plausibility:

- unique input references;
- canonical map keys;
- nonnegative output values;
- well-formed addresses;
- purpose consistent with ScriptInfo;
- datum/redeemer encodings matching schema.

A separate adversarial mode deliberately relaxes one constraint at a time to test decoder and policy robustness.

### 20.3 Shrinking

Shrinking must preserve the tagged property under investigation where possible. Examples:

- shrink member sets while retaining `threshold <= count` for authorization tests;
- shrink `Value` by removing unrelated assets before changing the deficient asset;
- shrink intervals toward the exact deadline boundary;
- shrink delegation paths while retaining the first invalid edge.

The shrunk case should be serializable as a permanent regression vector.

## 21. Differential harness

Proposed command:

```text
cabol-family test-equivalence \
  --contract C02-threshold-treasury \
  --languages cabol,pascard,adabasic,cardalog,karda \
  --optimization all \
  --vectors hand,generative \
  --seed 0x...
```

Output should include:

```text
reference-model result
frontend-interpreter result per language
compiled result per language and optimization level
schema-lock hash
UPLC hash
CPU/memory budget
trace/error-code summary
reproduction command and serialized failing vector
```

A mismatch must be classified as one of:

- schema/decoder mismatch;
- frontend semantics mismatch;
- lowering mismatch;
- backend/optimizer mismatch;
- reference-model defect;
- intentionally divergent policy version.

The harness must never resolve disagreement by majority vote.

## 22. Cost baselines in the corpus

Each fixture declares cost dimensions and stores observations by:

```text
compiler commit
language version
backend version
optimization level
pluc/evaluator version
protocol/cost-model identifier
input-size vector
```

A baseline is not a permanent performance promise. It is a reviewed reference with thresholds such as:

```text
absolute maximum for declared language bounds
percentage regression from last accepted baseline
monotonicity expectations as input size grows
cross-language comparison for investigation, not automatic failure
```

A frontend may be more expensive because it preserves stronger runtime checks. Such a difference is acceptable only when documented and bounded.

## 23. Artifact checks per fixture

Every release-grade fixture verifies:

- parser and formatter round-trip;
- stable diagnostic JSON for invalid sources;
- typed/domain-IR snapshot in a versioned debug format;
- CPS structural validity;
- UPLC structural validity before and after optimization;
- optional semantic validation when the evaluator capability is available;
- source map coverage for every user-relevant rejection path;
- CIP-57 blueprint/schema consistency;
- CIP-171-compatible manifest/source hash consistency;
- deterministic artifact bytes on repeated clean builds;
- declared compiler, language, target, ABI, and optimizer versions.

## 24. Corpus rollout order

### Wave 0 — backend and ABI

- C00 always accept/reject
- minimal spending context decode
- minimal minting context decode
- malformed ScriptContext cases

### Wave 1 — frontend vertical slices

- C01 vesting/refund
- C02 threshold treasury
- C03 one-shot mint

These cover variants, intervals, signatures, bounded collections, purposes, sparse `Value`, and exact policy slices.

### Wave 2 — transaction structure and aggregation

- C04 escrow
- C05 batch payout
- C06 state-machine counter

### Wave 3 — advanced semantics

- C07 partial-withdrawal vault
- C12 multi-asset conservation
- C13 bounded delegation

### Wave 4 — remaining Plutus V3 purposes

- C08 rewarding
- C09 certifying
- C10 voting
- C11 proposing

Purpose fixtures may begin earlier as backend spikes, but no language should claim full V3-purpose support until these are executable and documented.

## 25. Completion criteria

The cross-language corpus is considered operational when:

1. C00–C03 run through the library backend at O0–O3.
2. At least two independently implemented frontends agree with the reference model on generated vectors.
3. Schema locks are shared rather than hand-copied per language.
4. Every failure is reproducible from a serialized vector and compiler manifest.
5. CABOL’s implementation remains in the same harness, preventing the “new family” from becoming a separate untested backend fork.
6. The corpus can add a new language adapter without changing the reference models.
7. The corpus documentation makes intentional semantic differences explicit rather than hiding them behind adapters.
