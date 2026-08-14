# S-02 ScriptInfo clean-room R3 architecture review

Date: 2026-08-14

Reviewer role: fresh cleared-context, read-only architecture audit before any R3 implementation dispatch

Controller branch: `audit/2026-06-17-findings`

Reviewed controller HEAD: `649e8f239bbc072837d3886236826c332afe7d64`

Disposition: `PASS-WORK-ORDER-ARCHITECTURE`; no source candidate is accepted by this review

## 1. Verdict

A materially different bounded R3 exists. It is justified for one more clean-room attempt.

R3 must keep the useful size idea from R2 attempt 2—a single closed gate function shared by all calls—but it must replace the rejected ten-string callback convention with a private typed gate ABI. The gate producer and every call site must use the same record-to-order function. Raw positional callback lists are forbidden. This makes callback arity, slot names, and order one construction, not three handwritten conventions.

The required ABIs are exactly:

```text
Spending:
  txinfo_data
  txinfo_fields
  redeemer_data
  spending_out_ref
  spending_maybe_datum

Minting:
  txinfo_data
  txinfo_fields
  redeemer_data
  current_policy_bytes
```

Existing business operations must project outputs, validity, and signatories from `txinfo_fields` inside their callback. Those values are not extra gate slots.

This is materially different from both rejected R2 candidates:

- R2 attempt 1 copied the full context/TxInfo/ScriptInfo decoder into each route. It reached focused Minting semantics but crossed the fixed Spending size caps.
- R2 attempt 2 shared one gate, but it invented ten callback slots and supplied them through unrelated string lists. It duplicated binder/continuation names, confused Data and List Data, sent values to the wrong slots, removed `tails` before all callers were migrated, and never compiled at the preserved endpoint.

R3 retains only the independently measured architectural fact that one shared gate can fit. It must not copy, cherry-pick, repair, or mechanically edit either rejected source tree.

## 2. Verified current defect and baseline

The live controller still fails open.

`src/backend/residual_sc_fragment.ml` currently validates:

- ScriptContext constructor tag 0 and exact arity 3;
- TxInfo constructor tag 0 and exact arity 16.

It does not validate ScriptContext field 2 in any of these shipped routes:

- `wrap_context`;
- `with_decoded_context`;
- `dispatch_redeemer_int`.

The current `decoded_context` exposes redeemer, outputs, validity range, and signatories, but no purpose witness. `with_decoded_context` extracts only ScriptContext fields 0 and 1. `wrap_context` extracts only field 0. The direct dispatcher traverses fields 0 and 1 and never observes field 2.

The focused live command was rerun at reviewed HEAD:

```sh
timeout 1200 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
```

It passed 24/24. The existing positive fixture itself uses `Constr 0 []` as ScriptInfo, so the green suite is direct evidence that a non-canonical Minting-shaped value reaches Spending business logic.

Live size baseline:

| Route | Pretty | Compact | Map |
|---|---:|---:|---:|
| composed M8 | 104,011 | 49,473 | 30,799 |
| direct whole | 180,677 | 85,537 | 51,603 |
| decoded 3A | 38,054 | 26,316 | 16,072 |
| decoded 3B paid | 47,497 | 30,801 | 18,296 |
| decoded 3B count | 84,789 | 53,975 | 28,506 |

The fixed Spending limits remain:

- composed M8 pretty `<= 120000`;
- composed M8 compact strict `< 50000`;
- direct-dispatch pretty overhead `<= 51000` over the separately compiled branches;
- gate call topology exactly composed/decoded/direct `3/1/5`;
- one reachable gate binding in every purpose-bearing finalized term.

## 3. Forensic findings from R2 attempt 1

Reviewed worktree:

`/Users/angerman/Projects/zw3rk/cabol-scriptinfo-s02-r2-cleanroom-20260814`

Base/tip: `62afc303bcd59ecc82c1c33d93becb28b9b26471`; no commit; six modified ACL files plus untracked logs.

Attempt 1 changed 859 lines added and 40 removed. It added phantom contexts, separate Minting APIs, canonical fixture helpers, and real wrong-purpose tests. It then duplicated ScriptInfo decoding into `wrap_context`, `with_decoded_context`, the direct dispatcher, and Minting. The final observed composed sizes were over the fixed caps; earlier output recorded `132305/58539/36166`, and the worker later reported `125223/51457/32748`, still over both pretty and compact limits. The 1,800-second Luna command ended 124.

Useful evidence only:

- exact bytes comparison and `PUnBData` can work for the Minting policy field;
- the additive bytes/`Z.t` fixture shape is viable;
- direct decoder duplication is not viable under the fixed Spending caps.

The source is rejected and must not be reused.

## 4. Forensic findings from R2 attempt 2

Reviewed worktree:

`/Users/angerman/Projects/zw3rk/cabol-scriptinfo-s02-r2-cleanroom-attempt2-20260814`

Base/tip: `62afc303bcd59ecc82c1c33d93becb28b9b26471`; no commit; two modified files.

Attempt 2 changed 384 lines added and 166 removed. It proved only the size hypothesis. One intermediate run printed:

```text
A4g-S1 composed M8 sizes: 44712/25468/18900
```

That result is not semantic acceptance. At different preserved points the same candidate failed with:

- `unConstrData: expected Constr Data`;
- `unListData: expected Data (DataList _)`;
- wrong callback values and slot order;
- duplicated names such as a continuation and its bound result sharing one identifier;
- direct callers left on the deleted `tails` helper;
- final compile error at `residual_sc_fragment.ml:2472`: unbound value `tails`.

Its gate declares ten callback parameters. The producer originally emitted repeated `txinfo_fields` values and later sent outputs/validity/signatories while call sites continued to supply unrelated internal continuation and pair names. The callback contract therefore existed only as list length 10. It was neither typed nor structurally tied to the business variables.

The 1,800-second Luna command ended 124. The final manager build exited 1. The source is rejected and must not be reused.

## 5. R3 gate ABI

R3 should add private OCaml records, not public runtime types:

```ocaml
type spending_gate_slots = {
  txinfo_data : string;
  txinfo_fields : string;
  redeemer_data : string;
  spending_out_ref : string;
  spending_maybe_datum : string;
}

type minting_gate_slots = {
  txinfo_data : string;
  txinfo_fields : string;
  redeemer_data : string;
  current_policy_bytes : string;
}
```

There must be exactly one private allocator for each record and exactly one private conversion from that record to the lambda parameter/application order. The gate producer constructs the record from the values it decoded and applies the callback through that conversion. A gate call allocates one record, uses its fields to build the callback body, and constructs the callback lambda through the same conversion.

No route may write `[a; b; c; ...]` for gate callback arguments or parameters. No route may pass continuation names, pair names, shape-tail names, raw ScriptInfo, or decoded TxInfo projections that are not in the approved record.

The call helper should have a host-level shape equivalent to:

```ocaml
val call_spending_gate :
  builder -> site -> reject:string ->
  body:(spending_gate_slots -> C.term) ->
  (C.term, error) result
```

The callback body is built from the same allocated record that becomes the lambda parameter list. This removes manual slot assignment at operation call sites.

The Minting helper has the analogous `minting_gate_slots` callback.

## 6. Exact emitted gate semantics

The Spending gate is a private CPS lambda with three external parameters:

```text
context, on_failure, on_success
```

It must:

1. `PUnConstrData context`;
2. require ScriptContext tag 0;
3. require exactly three fields with three tails and a final `PNullList`;
4. extract field 0 as TxInfo, field 1 as redeemer, field 2 as ScriptInfo;
5. `PUnConstrData txinfo`;
6. require TxInfo tag 0;
7. require exactly sixteen fields with sixteen tails and a final `PNullList`;
8. `PUnConstrData script_info`;
9. require ScriptInfo tag 1;
10. require exactly two fields with two tails and a final `PNullList`;
11. extract out-ref and maybe-datum without decoding them;
12. invoke `on_success` with the exact five-slot record only after all checks pass;
13. invoke the call-local failure thunk on every shape failure.

`Nothing` and arbitrary payloads in the two Spending fields remain valid when the business callback does not consume them.

The Minting gate has the same outer and TxInfo checks, then requires ScriptInfo tag 0 and exact arity one, extracts field 0, applies `PUnBData`, and invokes its exact four-slot callback. A different well-formed policy passes the boundary and is rejected only by `current_policy_id_equals`.

`PUnConstrData`, `PUnBData`, `PHeadList`, `PTailList`, and `PNullList` are used with their actual Data/List/Pair domains. No `PUnListData` belongs in the gate. Existing operations may retain `PUnListData` where they decode a DataList field after receiving `txinfo_fields`.

## 7. Gate binding, calls, capture, and closure

The final term may use one private free gate reference during fragment construction because the public `fragment` type is opaque. If it does, R3 must make the boundary explicit:

- derive one deterministic private gate name per scope and purpose;
- reject that exact name as `context_var`;
- reject it from stable site names, evidence names, generated names, callback parameters, `TVar`, `TLet`, lambda binders, `TLetCont` names and parameters, `TContApp`, and primitive continuation names unless the occurrence is an authorized gate call;
- reserve it in every allocator before any local name is chosen;
- require every authorized use to be `TApp (TVar gate_name, [context; failure_lambda; success_lambda])`;
- bind it once with `TLet` at the outermost finalized term;
- require the binding to dominate every call;
- require no free gate reference after finalization;
- require the gate value to be the approved three-parameter lambda shape;
- reject zero bindings, duplicate bindings, unreachable bindings, direct uses, wrong arity, or a gate call after business logic.

Use structural AST traversal. String counts, pretty text, hashes, and source-map counts are supplementary only.

Purpose composition remains:

```text
No_purpose + p = p
Spending + Spending = Spending
Minting + Minting = Minting
Spending + Minting = A4G-E-PURPOSE-MIX
```

The public interface keeps `decoded_context` as the Spending alias and adds an abstract `minting_context`. No generic runtime purpose argument is allowed.

## 8. Business-route migration

Migrate all shipped Spending routes before declaring the shared gate complete:

- standalone signer;
- standalone validity;
- standalone paid-value;
- standalone bounded authorized signer count;
- `with_decoded_context`;
- direct redeemer dispatcher.

For standalone routes, the gate supplies `txinfo_fields`; the route projects only the field it needs with the existing bounded tail/head logic. Do not delete `tails` until `rg` proves no caller remains. Prefer retaining the known helper.

For `with_decoded_context`, project outputs, validity, and signatories once from the validated `txinfo_fields`, then construct the existing owned Spending context. The user callback cannot run before the gate.

For direct redeemer dispatch, decode `redeemer_data` supplied by the gate. Do not traverse ScriptContext fields again. The branch fragments retain their own gate calls, which yields the frozen direct topology.

The exact finalized topology must be checked structurally:

- composed M8: one gate binding, three reachable calls;
- decoded context: one gate binding, one reachable call;
- direct dispatcher whole: one gate binding, five reachable calls.

## 9. Names and source maps

Gate internals and callback ABI binders are private implementation names. They are not semantic source operations and must not appear in `generated_names`, `loc_map`, `use_locs`, or `use_site_names`.

Before changing expected evidence, inventory every current outer context/TxInfo decoder role. For each role classify exactly:

- still emitted and mapped;
- retained provenance only;
- retired because the decoder moved into the private shared gate.

Tests must compare the exact ordered source-map identities. A same-count replacement is not sufficient. Existing business-operation sites and order remain stable. The final gate site may be retained as stable provenance, but it must not pretend that each private tail/tag check is a source operation.

## 10. Spending TDD and mutations

Before implementation, update test fixtures to canonical Spending and capture RED results from all three shipped route families. Wrong-purpose mutations must replace only ScriptContext field 2.

Required positive controls:

- canonical Spending tag 1/arity 2;
- existing FC01/FC03/FC05 business positives;
- `Nothing` and arbitrary unused payload controls.

Required semantic negatives on composed, decoded, and direct routes:

- canonical Minting tag 0/arity 1;
- tag 0/arity 2;
- unknown tag 6/arity 2;
- Spending arity 0, 1, and 3;
- non-constructor ScriptInfo;
- outer ScriptContext wrong tag, non-constructor, arity 2 and 4;
- TxInfo wrong tag, non-constructor, arity 15 and 17.

Required structural/runtime mutations:

- Spending tag 1 to 0;
- exact ScriptInfo tails 2 to 1 and 3;
- remove final ScriptInfo `PNullList`;
- extract ScriptContext field 1 instead of 2;
- swap each pair of the five callback slots;
- invoke success before purpose validation;
- delete one call in each topology;
- duplicate the gate binding;
- make the sole gate binding unreachable;
- wrong gate call arity;
- collide the private gate name with `ctx`, `a0`, `a1`, evidence, generated, lambda, and continuation names;
- compose peers created with identical allocation histories;
- same-count source-map replacement.

Mutations must operate on the real finalized CPS tree or an explicitly parameterized production constructor. Substring replacement and self-comparison are invalid.

## 11. Minting stage

Minting starts only after the manager independently confirms that every Spending semantic, structural, topology, name, map, and cap gate passes.

Add:

```ocaml
type spending
type minting
type 'p purpose_context
type decoded_context = spending purpose_context
type minting_context = minting purpose_context
```

Retain `with_decoded_context` as Spending. Add only:

```ocaml
val with_decoded_minting_context :
  scope:scope -> context_var:string -> decoder_use_site:site ->
  stable_projection_site:site option -> reject:string ->
  body:(minting_context -> (fragment, error) result) ->
  (fragment, error) result

val current_policy_id_equals :
  context:minting_context -> expected:bytes -> site:site -> reject:string ->
  success:fragment -> (fragment, error) result
```

Add canonical fixture helpers without changing or relabelling the teaching helpers. Use `bytes`, `Z.t`, canonical TxOutRef, TxInInfo, nested `Map CurrencySymbol (Map TokenName Integer)`, and Minting ScriptInfo `Constr 0 [B current_policy]`.

Minting semantic controls:

- exact policy including embedded zero bytes accepts;
- different well-formed policy passes the boundary and fails equality;
- Spending, unknown tag, arity 0/2, non-constructor, and non-byte policy reject;
- wrong policy field index and removed `PUnBData` reject;
- mixed Spending/Minting composition returns `A4G-E-PURPOSE-MIX`.

Minting first runs under the abort envelope:

- pretty `<= 120000`;
- compact `< 50000`;
- direct overhead `<= 51000` where applicable.

The first Luna pass must stop after printing the minimal Minting boundary, policy-equality, and map sizes. It must not claim Minting accepted. The manager/reviewer then freezes tighter numerical caps from those measurements before the second pass can make Minting acceptance claims.

## 12. Bounded execution and acceptance

Use the fresh worktree:

`/Users/angerman/Projects/zw3rk/cabol-scriptinfo-s02-r3-cleanroom-20260814`

Branch:

`language/scriptinfo-s02-r3-cleanroom-20260814`

Base:

`649e8f239bbc072837d3886236826c332afe7d64`

Six-file source ACL only:

- `src/backend/residual_sc_fragment.ml`
- `src/backend/residual_sc_fragment.mli`
- `src/kernel/sc_fixture.ml`
- `src/kernel/sc_fixture.mli`
- `test/backend/test_residual_sc_fragment.ml`
- `test/kernel/test_kernel.ml`

At most two Luna high dispatches, each at most 1,800 seconds. Attempt 1 implements and closes Spending first, then may characterize Minting. Attempt 2 is only a bounded repair/completion order based on manager evidence and frozen Minting caps. An unchanged failure must not be rerun.

Required source-candidate gates:

```sh
timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
timeout 300 nix develop -c dune exec test/test_v3_preamble.exe
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c make test-kernel
timeout 600 nix develop -c make test-validity-arity-pluc
git diff --check
```

Also require ACL, tracked-dirt, attribution, closure, exact source-map transition, and process scans.

Stop immediately on any compile failure, semantic regression, incorrect Data/List/Pair primitive, free variable/continuation, missing route, wrong callback slot, gate call before validation, topology difference, name collision, source-map theatre, Spending cap crossing, timeout, or Minting acceptance before its cap is frozen.

## 13. Claim boundary

A reviewed R3 commit can at most be `PASS-SOURCE-CANDIDATE`.

It proves the controller residual builder rejects malformed and wrong-purpose ScriptInfo on focused live routes, the typed Minting boundary extracts exact current-policy bytes, the canonical fixture exists, and the fixed source/cap/topology/name gates pass.

It does not prove:

- full FC04 one-shot NFT semantics;
- four frontend sources use the route;
- retained malformed-ScriptInfo PluC behavior in all languages;
- C32 semantic parity;
- L3 or L4 for any cell;
- receipt or public artifact coherence.

Full ABI/PluC acceptance remains downstream. No counter changes from this architecture review or from an unreviewed implementation candidate.

No push. No deployment. No attribution trailers.
