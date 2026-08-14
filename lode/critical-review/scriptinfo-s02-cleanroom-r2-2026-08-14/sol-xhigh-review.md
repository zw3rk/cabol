# Fresh S-02 ScriptInfo architecture review

Date: 2026-08-14  
Controller: `audit/2026-06-17-findings`  
Reviewed HEAD: `55fb05254d644e924cddf7f587b46c4d0452b346`  
Disposition: read-only; no files changed; no push

## 1. Verdict

S-02 is still a real fail-open ABI defect.

The shared residual ScriptContext builders validate the outer `ScriptContext` and `TxInfo`, but they do not inspect `ScriptContext` field 2. A Spending validator can therefore continue into business logic with Minting, unknown, malformed, or wrong-arity `ScriptInfo`.

The smallest clean repair is:

1. Close canonical Spending first.
2. Add Minting as a separate typed boundary.
3. Use one closed purpose gate per finalized fragment.
4. Preserve the current Spending API through a typed alias.
5. Add a separate canonical FC04 fixture. Do not relabel the teaching fixture as ledger-canonical.
6. Keep source-candidate acceptance separate from full four-language ABI/PluC acceptance.

Do not build an all-purpose ScriptInfo framework in this lane.

## 2. Verified live defect

The authoritative layout is defined in `src/common/plutus_v3.ml`:

```text
ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]

ScriptInfo:
  Minting  = Constr 0 [CurrencySymbol]
  Spending = Constr 1 [TxOutRef, Maybe Datum]
```

Current residual behavior:

- `decoded_context` contains the redeemer, outputs, validity range, and signatories, but no ScriptInfo.
- `with_decoded_context` checks outer tag 0 and arity 3.
- It extracts fields 0 and 1 only.
- Its comment at lines 1063–1064 incorrectly calls the redeemer the “second field” and explicitly says it is not decoded.
- Field 2 is neither extracted nor validated.
- `wrap_context` has the same omission.
- Direct redeemer dispatch has the same omission.

Relevant live locations:

- `src/backend/residual_sc_fragment.ml:39–48`
- `src/backend/residual_sc_fragment.ml:511–581`
- `src/backend/residual_sc_fragment.ml:948–1104`
- `src/backend/residual_sc_fragment.ml:1330–1339`

The ordinary CABOL V3 preamble already demonstrates the intended purpose checks:

- Spending tag 1, exact arity 2.
- Minting tag 0, exact arity 1.
- Minting `CurrencySymbol` decoded with `PUnBData`.
- All six purposes have exact tag/arity checks.

Reference: `src/cps/transform.ml:4684–4731` and `4814–4834`.

That preamble is a semantic reference, not proof that the residual path is correct.

## 3. Baseline result

Command:

```sh
timeout 1200 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
```

Result: exit 0, 24/24 tests, 0.40 seconds.

Current size baseline:

| Fixture | Pretty | Compact | Source map |
|---|---:|---:|---:|
| Composed M8 | 104,011 | 49,473 | 30,799 |
| Direct whole | 180,677 | 85,537 | 51,603 |
| Claim branch | 109,897 | 55,359 | 33,483 |
| Cancel branch | 21,007 | 15,845 | 10,049 |
| M3 count | 52,585 | 32,765 | 18,654 |
| M8 count | 63,279 | 37,129 | 21,402 |
| 3A | 38,054 | 26,316 | 16,072 |
| 3B paid | 47,497 | 30,801 | 18,296 |
| 3B count | 84,789 | 53,975 | 28,506 |

Green baseline tests do not detect wrong ScriptInfo. That is the missing S-02 test seam.

## 4. Prior candidates

Two prior designs are useful only as forensic evidence.

### Earlier repaired candidate

Tip `44e12c6a` received `PASS-SOURCE-CANDIDATE` from the second Sol review. It established that one closed named gate can fit the frozen Spending caps:

- M8 pretty: 97,915
- M8 compact: 46,541
- M8 map: 29,647
- Direct pretty overhead: 43,016

It was not integrated because downstream fixtures still used stale ScriptInfo, and complete FE/ABI/PluC gates were not accepted.

Its source must not be copied into a clean-room retry.

### Latest fresh dirty candidate

The fresh candidate passed 27/27 focused tests and had attractive measurements:

- M8: 53,033 / 30,287 / 20,685
- Direct whole: 77,049 / 47,143 / 30,822
- Direct overhead: 20,740

It is not accepted because:

- it is dirty and uncommitted;
- it lacks the full requested mutation suite;
- it has no install/backend/full-stack acceptance;
- some generated `_sc_*` and `_txinfo_*` evidence names no longer correspond to emitted work;
- one callback parameter is named as `sc_fields` but receives the redeemer;
- its structural tests count names but do not isolate mutations;
- it has no Minting boundary;
- it has no independent complete-diff review.

Do not repair or copy it. Use its measurements only as evidence that the size hypothesis remains plausible.

## 5. Recommended clean-room design

### 5.1 Typed contexts

Keep existing source compatibility while making purpose mixing unrepresentable:

```ocaml
type spending
type minting

type 'purpose purpose_context

type decoded_context = spending purpose_context
type minting_context = minting purpose_context
```

The implementation can define hidden witnesses:

```ocaml
type spending = Spending_witness
type minting = Minting_witness
```

Existing Spending callers continue using `decoded_context`.

### 5.2 Exact public APIs

Retain the current Spending entry point:

```ocaml
val with_decoded_context :
  scope:scope ->
  context_var:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  reject:string ->
  body:(decoded_context -> (fragment, error) result) ->
  (fragment, error) result
```

Add Minting separately:

```ocaml
val with_decoded_minting_context :
  scope:scope ->
  context_var:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  reject:string ->
  body:(minting_context -> (fragment, error) result) ->
  (fragment, error) result
```

Add the smallest testable current-policy operation:

```ocaml
val current_policy_id_equals :
  context:minting_context ->
  expected:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result
```

This proves that the gate extracts the current policy bytes from ScriptInfo field 0. A later FC04 mint-map operation can consume the same private field without exposing raw CPS variable names.

Do not add a generic runtime `purpose` argument. It would allow accidental purpose mixing and enlarge every existing call site.

### 5.3 Purpose semantics

Spending gate:

```text
ScriptContext tag = 0
ScriptContext arity = 3
TxInfo tag = 0
TxInfo arity = 16
ScriptInfo is Constr
ScriptInfo tag = 1
ScriptInfo arity = 2
only then enter business logic
```

The residual Spending boundary should not require `Just datum` unless the business operation consumes it. `Nothing` is valid ledger data. S-02 is a purpose boundary, not a richer datum decoder.

Minting gate:

```text
ScriptContext tag = 0
ScriptContext arity = 3
TxInfo tag = 0
TxInfo arity = 16
ScriptInfo is Constr
ScriptInfo tag = 0
ScriptInfo arity = 1
field 0 decodes with PUnBData
only then enter business logic
```

Current-policy comparison must use exact bytes. No string conversion, hex normalization, sentinel, hash, or host lookup is allowed.

### 5.4 One closed gate

Internally extend `fragment` with a purpose requirement:

```ocaml
type purpose_requirement =
  | No_purpose
  | Spending_required
  | Minting_required
```

Composition rules:

- `No_purpose + p = p`
- `Spending_required + Spending_required = Spending_required`
- `Minting_required + Minting_required = Minting_required`
- Spending mixed with Minting is `A4G-E-PURPOSE-MIX`

The finalizer must emit exactly one closed purpose-gate definition. Every route invokes that definition before business logic.

For the established Spending fixtures, retain the reviewed topology:

- composed M8: 3 gate calls;
- decoded-context route: 1 gate call;
- direct dispatcher: 5 gate calls.

Use a private free placeholder only if the CPS representation makes it necessary. If used:

- reject the exact reserved marker as a public context, site, evidence, generated, or continuation name;
- include every variable, continuation name, parameter, binder, and evidence name in the final census;
- substitute free occurrences only;
- require the placeholder to be absent after finalization;
- require exactly one gate binding;
- reject zero, duplicate, or unreachable gates.

Hashes and string counts are supplementary. AST structure and closure checks are authoritative.

### 5.5 Callback contract

Use exact callback positions and names:

For Spending:

```text
txinfo_data
txinfo_fields
redeemer_data
spending_out_ref
spending_maybe_datum
```

For Minting:

```text
txinfo_data
txinfo_fields
redeemer_data
current_policy_bytes
```

Never label the redeemer as `sc_fields`. Add a structural callback-slot mutation so this mismatch cannot recur.

### 5.6 Source-map policy

Do not preserve obsolete generated decoder names as if they were emitted operations.

For each old evidence identity choose exactly one state:

- still emitted and mapped;
- retained provenance only;
- retired.

Freeze the complete transition set. Same-count replacement is not sufficient. Private gate names must not appear as semantic source operations.

## 6. Canonical FC04 fixture

The current fixture module is explicitly teaching-oriented:

- `data_teaching_txin` is not canonical `TxInInfo`.
- `data_txinfo_stub` puts `DataList []` in `TxInfo.mint`.
- canonical V3 mint is nested `Map CurrencySymbol (Map TokenName Integer)`.

Do not change or relabel those helpers. Add a separate canonical fixture API:

```ocaml
type mint_entry = bytes * (bytes * Z.t) list

type canonical_txin = {
  tx_id : bytes;
  index : Z.t;
  resolved : Cabol_uplc.Uplc_ast.data;
}

val data_v3_value :
  mint_entry list -> Cabol_uplc.Uplc_ast.data

val data_v3_tx_out_ref :
  tx_id:bytes ->
  index:Z.t ->
  Cabol_uplc.Uplc_ast.data

val data_v3_tx_in_info :
  out_ref:Cabol_uplc.Uplc_ast.data ->
  resolved:Cabol_uplc.Uplc_ast.data ->
  Cabol_uplc.Uplc_ast.data

val canonical_minting_context :
  current_policy:bytes ->
  inputs:canonical_txin list ->
  mint:mint_entry list ->
  redeemer:Cabol_uplc.Uplc_ast.data ->
  Cabol_uplc.Uplc_ast.data
```

Required representation:

```text
TxOutRef  = Constr 0 [B transaction_id, I output_index]
TxInInfo  = Constr 0 [TxOutRef, TxOut]
Value     = Map [
              B policy ->
              Map [B token_name -> I quantity]
            ]
ScriptInfo = Constr 0 [B current_policy]
```

Use `bytes` and `Z.t`; do not narrow ledger values to OCaml `string` and `int`.

This fixture establishes canonical input structure. It does not by itself prove FC04’s authority-input and mint-cardinality policy.

## 7. TDD vectors

### Spending: every supported route

Positive:

- canonical tag 1, arity 2;
- existing FC01, FC03, and FC05 business positives;
- valid `Nothing` and arbitrary payload controls when those fields are unused.

Purpose negatives:

- canonical Minting `Constr 0 [B policy]`;
- tag 0 with two fields, isolating tag rejection;
- unknown tag 6 with two fields;
- Spending arity 0, 1, and 3;
- non-constructor ScriptInfo.

Outer negatives:

- ScriptContext wrong tag;
- non-constructor ScriptContext;
- arity 2 and 4;
- TxInfo wrong tag;
- non-constructor TxInfo;
- TxInfo arity 15 and 17.

Each wrong-purpose vector must mutate only ScriptInfo. Preserve TxInfo, redeemer, outer constructor, and business data byte-for-byte.

### Minting

Positive:

- tag 0, arity 1, `B policy`;
- exact policy equality;
- bytes containing zeros;
- unrelated TxInfo fields unchanged.

Negatives:

- tag 1, arity 2;
- tag 6;
- arity 0 and 2;
- non-constructor ScriptInfo;
- field 0 not `B`;
- valid different policy: the boundary passes, but `current_policy_id_equals` rejects.

Do not invent a policy-ID length rule unless C32 freezes one.

### Runtime classification

Only actual `Success Unit` is acceptance.

- actual `Failure` is rejection;
- `Unsupported` is evidence failure;
- non-unit success is evidence failure;
- tool timeout or crash is Deferred, not semantic rejection.

## 8. Structural and mutation controls

Required fixed-tail checks:

| Object | Heads/tails | Final null |
|---|---:|---:|
| ScriptContext | 3 | required |
| TxInfo | 16 | required |
| Spending ScriptInfo | 2 | required |
| Minting ScriptInfo | 1 | required |

Required mutations:

1. Spending tag literal 1 → 0.
2. Minting tag literal 0 → 1.
3. Gate witness and emitted tag disagree.
4. Spending tail count 2 → 1.
5. Spending tail count 2 → 3.
6. Minting tail count 1 → 0.
7. Minting tail count 1 → 2.
8. Remove final `PNullList`.
9. Extract ScriptContext field 1 instead of field 2.
10. Swap TxInfo, redeemer, and ScriptInfo callback slots.
11. Invoke business callback before the purpose gate.
12. Remove one expected gate call.
13. Duplicate the gate binding.
14. Emit a gate that is never reached.
15. Minting current-policy field index 0 → wrong index.
16. Remove `PUnBData`.
17. Capture the reserved placeholder.
18. Collide a private name with `a0`, `a1`, a public evidence name, or a continuation.
19. Compose two peers with identical allocation histories.
20. Replace one source-map operation with another while preserving the count.

Mutations must operate on real finalized CPS trees or explicitly parameterized test-only constructors. Substring replacement, count-only checking, and self-comparison do not qualify.

## 9. Caps

Spending caps remain frozen:

- composed M8 compact: strict `< 50,000`;
- composed M8 pretty: `<= 120,000`;
- direct-dispatch pretty overhead: `<= 51,000`;
- established gate topology: 3 / 1 / 5;
- no cap increase.

No accepted Minting characterization exists. Therefore a tuned Minting cap cannot be stated honestly yet.

Use this two-step rule:

1. Characterization abort envelope:
   - compact `< 50,000`;
   - pretty `<= 120,000`;
   - direct overhead `<= 51,000`.
2. Before Minting source acceptance, a fresh reviewer freezes a tighter cap from the clean minimal fixture and records it in the work order.

Passing the abort envelope is not Minting acceptance. If no tighter cap is frozen, stop after measurement.

## 10. ACL and command matrix

### Controller source ACL

Spending:

```text
src/backend/residual_sc_fragment.ml
test/backend/test_residual_sc_fragment.ml
```

Minting/API/fixture:

```text
src/backend/residual_sc_fragment.ml
src/backend/residual_sc_fragment.mli
src/kernel/sc_fixture.ml
src/kernel/sc_fixture.mli
test/backend/test_residual_sc_fragment.ml
test/kernel/test_kernel.ml
```

No frontend files belong in this lane.

### Source-candidate commands

```sh
timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential

timeout 300 nix develop -c \
  dune exec test/test_v3_preamble.exe

timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c make test-kernel
timeout 600 nix develop -c make test-validity-arity-pluc
git diff --check
```

`test-validity-arity-pluc` is useful retained S-01 evidence. It is not sufficient S-02 PluC acceptance because it does not cover malformed ScriptInfo.

### Full ABI acceptance commands

After reviewed FE fixture migrations:

```sh
timeout 1200 nix develop -c make test-pascard
timeout 1200 nix develop -c make test-adabasic
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make test-cardalog

timeout 600 nix develop -c make examples-pascard
timeout 600 nix develop -c make examples-adabasic
timeout 600 nix develop -c make examples-karda
timeout 600 nix develop -c make examples-cardalog

timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
```

Add real retained-artifact PluC controls for canonical and malformed ScriptInfo in every affected language route.

## 11. Stop conditions

Stop the lane if:

- a red wrong-purpose test does not reach a shipped residual entry point;
- any route still reaches business logic before purpose validation;
- field 2 is not structurally extracted;
- any tag/arity/non-constructor mutation remains accepted;
- a fixed-tail or final-null mutation remains green;
- the final term contains a free placeholder;
- the final tree has zero or multiple gate bindings;
- gate calls differ from the frozen topology without reviewed justification;
- a private/public/continuation collision is accepted;
- source-map transitions are incomplete or same-count-only;
- a Spending cap is crossed;
- Minting reaches implementation acceptance without a frozen tuned cap;
- the canonical fixture changes or relabels existing teaching helpers;
- an API break forces frontend edits inside the controller lane;
- a command times out;
- GLM/Luna exits zero but tests, diff review, or commit inspection fail.

A timeout or implementation failure is Deferred. It is not semantic falsification.

## 12. Trust and claim boundary

A `PASS-SOURCE-CANDIDATE` establishes only:

- controller source compiles;
- canonical purpose checks exist on all focused residual routes;
- focused semantic and structural mutations pass;
- fixed size caps pass;
- the diff and source-map transitions pass independent review.

It does not establish:

- four-language fixtures are canonical;
- exact checked-in language sources use the repaired path;
- retained UPLC rejects malformed ScriptInfo under real PluC;
- FC04 implements its full one-shot NFT policy;
- C32 vector parity;
- typed receipt/public artifact coherence;
- L3 or L4 coverage.

Full `PASS-ABI/PLUC` requires the four frontend fixture migrations, exact retained artifacts, strict runtime classification, full family gates, and real malformed-ScriptInfo PluC vectors.

Dependencies:

- C32: not needed for S-02 source construction; required to freeze final FC04 vector IDs and L3 claims.
- Receipt R1-A: not needed for S-02 source or L3; needed for public L4 artifact authority.
- Karda: its no-SQL and K2 work can proceed independently; Karda cannot claim affected L3 cells until both its route and S-02 pass.
- CardaLog L-C3: remains downstream of accepted canonical Spending.
- FC04: Minting boundary is necessary but not sufficient. Authority-input membership, own-policy asset cardinality, and quantity checks remain separate work.

## 13. Paste-ready Luna work order

```markdown
# WORK ORDER — S-02 canonical ScriptInfo clean-room

Fresh isolated worktree from the manager-recorded controller HEAD. Controller
substrate only. Luna implements; manager reviews. Rejected S-02 source and dirty
worktrees are forensic-only: do not copy, cherry-pick, or repair them.

ACL:
- src/backend/residual_sc_fragment.ml
- src/backend/residual_sc_fragment.mli
- src/kernel/sc_fixture.ml
- src/kernel/sc_fixture.mli
- test/backend/test_residual_sc_fragment.ml
- test/kernel/test_kernel.ml

No frontend files, C32 edits, receipts, CardaSQL, optimizer work, push, cap
increase, attribution trailers, or teaching-fixture relabelling.

## Goal

Close the residual ScriptInfo fail-open boundary with one closed purpose gate
per finalized fragment. Preserve existing Spending callers through a typed
alias. Add a separate typed Minting context and exact current-policy bytes
extraction. Add an additive canonical FC04 fixture. This lane may reach
PASS-SOURCE-CANDIDATE only; full ABI/PluC acceptance is a later integration
gate.

## TDD first

Before implementation, add shipped-entry-point RED controls for all three
Spending routes:

- canonical Spending tag 1 / arity 2 accepts;
- canonical Minting tag 0 / arity 1 rejects;
- tag 0 / arity 2 and unknown tag 6 reject;
- Spending arity 0/1/3 rejects;
- non-constructor ScriptInfo rejects;
- wrong-purpose vectors mutate field 2 only;
- existing FC01/03/05 positives remain green.

Add structural RED mutations for field-2 extraction, tag literal, exact tail
count, final null, callback ordering, gate removal/duplication, callback-slot
swap, private capture, and same-count source-map replacement.

Record the RED command and exact failures.

## Architecture

Use hidden phantom types:

type spending
type minting
type 'p purpose_context
type decoded_context = spending purpose_context
type minting_context = minting purpose_context

Keep with_decoded_context as Spending. Add:

val with_decoded_minting_context :
  scope:scope ->
  context_var:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  reject:string ->
  body:(minting_context -> (fragment, error) result) ->
  (fragment, error) result

val current_policy_id_equals :
  context:minting_context ->
  expected:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

Spending validates ScriptContext 0/3, TxInfo 0/16, ScriptInfo 1/2 before
business logic. Do not overvalidate unused Spending payloads.

Minting validates ScriptContext 0/3, TxInfo 0/16, ScriptInfo 0/1 and decodes
field 0 with PUnBData before business logic. Compare exact bytes only.

Internally track No_purpose | Spending_required | Minting_required. Reject
mixed purpose composition. Emit exactly one closed gate binding. Preserve the
reviewed Spending call topology 3/1/5. If a private free placeholder is needed,
reject its exact public spelling, census all variables/continuations/parameters/
evidence, substitute free occurrences only, and prove it absent after
finalization.

Callbacks have exact slots:
- Spending: txinfo, txinfo_fields, redeemer, out_ref, maybe_datum
- Minting: txinfo, txinfo_fields, redeemer, current_policy_bytes

Do not retain obsolete generated decoder operations as mapped evidence.
Classify every old identity as emitted, retained-only, or retired.

## Canonical fixture

Do not change data_teaching_txin, data_txinfo_stub, or to_script_context_data.

Add bytes/Z.t-based helpers for canonical TxOutRef, TxInInfo, nested Map Value,
and a canonical Minting ScriptContext. TxInfo.mint field 4 must be:

Map CurrencySymbol (Map TokenName Integer)

Add kernel structural tests for exact constructors, field counts, nested maps,
large Z.t quantities, zero-containing bytes, and deterministic encoding.

## Minting tests

- canonical tag 0/arity 1/B policy accepts;
- equal policy accepts;
- different policy passes boundary but fails equality;
- Spending tag 1 rejects;
- unknown tag rejects;
- arity 0/2 rejects;
- non-constructor rejects;
- non-B policy rejects;
- bytes compare exactly.

Add isolated AST mutations for wrong field index and removed PUnBData.

## Caps

Spending:
- M8 compact strict < 50,000
- M8 pretty <= 120,000
- direct pretty overhead <= 51,000
- exact gate calls 3/1/5

Minting initially has only an abort envelope of the same absolute limits.
Measure a minimal fixture and STOP for manager/reviewer cap freeze before
claiming Minting source acceptance. Do not infer or raise a cap.

## Required commands

timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
timeout 300 nix develop -c dune exec test/test_v3_preamble.exe
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c make test-kernel
timeout 600 nix develop -c make test-validity-arity-pluc
git diff --check

Also run ACL, tracked-dirt, process, and attribution scans.

## Acceptance

PASS-SOURCE-CANDIDATE requires all focused semantic and structural mutations,
fixed Spending caps, canonical fixture tests, complete source-map transition
audit, clean reviewed commits, and fresh independent Sol review.

It does not change L3/L4 counters and does not claim full FC04 semantics or
four-language ABI/PluC acceptance.

Report base, tip, commits, exact commands/exits, sizes, topology counts,
mutation results, source-map transitions, changed paths, residual dirt, first
frontier, and no-push confirmation.
```
