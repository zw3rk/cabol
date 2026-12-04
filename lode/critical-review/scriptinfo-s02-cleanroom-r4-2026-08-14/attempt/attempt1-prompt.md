# WORK ORDER — S-02 clean-room R4 Spending finalizer guard

You are the sole implementation worker in this lane. Implement the requested
change yourself. Do not dispatch, spawn, delegate, supervise, poll, or wait for
another worker. Work only in this fresh isolated worktree:

`/Users/angerman/Projects/zw3rk/cabol-scriptinfo-s02-r4-cleanroom-20260814`

Recorded base: `d45f296f5328cbdcab3815997d1d9d4e93a5567a`.

Rejected S-02 R2/R3 worktrees, commits, diffs, and source are forensic only.
Do not open, copy, cherry-pick, repair, or mechanically reproduce them. Derive
the implementation from the clean base and this order.

Read `CLAUDE.md` and inspect the two allowed source files before editing. Use
TDD. Commit only after all source-candidate gates pass. No push or deployment.
Never add `Co-authored-by`, `Generated-by`, `Assisted-by`, or similar trailers.

## Attempt and scope boundary

This is the initial bounded R4 attempt. The outer manager owns the 1,800 second
wall timeout. Do not spend time redesigning the architecture. If a hard gate or
cap cannot pass within this order, stop and report the first exact frontier.

Write only:

- `src/backend/residual_sc_fragment.ml`
- `test/backend/test_residual_sc_fragment.ml`

Do not edit the `.mli`, kernel, frontend, examples, Makefile, Dune files,
receipts, status files, review dossiers, or any other path. Do not implement
Minting.

Hard diff envelope:

- `residual_sc_fragment.ml`: at most 300 additions and 40 deletions;
- focused test file: at most 600 additions and 40 deletions;
- no deleted, renamed, shadowed, or duplicated existing shared definitions;
- no bulk rewrite or generated patch.

Stop if the envelope is insufficient. Do not evade it.

## Goal

Close canonical Spending `ScriptInfo` at the opaque fragment finalizer with a
single additive private gate. Preserve:

- every public function and type;
- every existing business-operation body;
- canonical-context acceptance behavior;
- current `loc_map`, `use_locs`, `use_site_names`, and their exact order;
- current reject strings;
- `No_fields` behavior;
- ownership behavior;
- fixed size caps.

## Checkpoint A — RED before source changes

First change only the focused test fixtures so every positive context uses:

```text
ScriptContext field 2 =
  Constr 1 [
    Constr 0 [B tx_id; I output_index];
    Constr 0 []
  ]
```

This is Spending tag 1 with exact arity 2 and `Nothing` datum.

Add a helper that replaces only ScriptContext field 2. For every mutation,
assert that all other outer fields are structurally equal before and after.

For each live shipped route family:

1. composed standalone M8;
2. decoded-context dispatch;
3. direct dispatcher whole;

prove canonical Spending accepts, then add RED cases for:

- canonical Minting: `Constr 0 [B policy]`;
- tag 0 with two fields;
- unknown tag 6 with two fields;
- Spending arity 0;
- Spending arity 1;
- Spending arity 3;
- non-constructor ScriptInfo.

Retain controls showing `Nothing` and arbitrary unused payloads accept when the
business logic does not consume them.

Run and record:

```sh
timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
```

The new wrong-purpose cases must fail because the shipped routes still return
`Success Unit`. If they do not reach shipped entry points, stop.

## Private metadata and exact merge law

Add only private implementation state; do not change the public `.mli`:

```ocaml
type spending_guard = {
  context_var : string;
  site : site;
  reject : string;
}

type fragment = {
  (* existing fields unchanged *)
  spending_guard : spending_guard option;
}
```

Add exactly one merge operation used by every constructor before building a
result:

```ocaml
merge_spending_guards
  ~required_context
  ~local
  ~downstreams
```

The merge acceptance rule is exact:

1. Inspect every `Some guard` in `local :: downstreams`.
2. Every guard's `context_var` must equal `required_context` byte-for-byte.
3. A mismatch returns `A4G-E-GUARD-CONTEXT` during fragment construction,
   before finalization, even if the offending branch is unreachable.
4. After the context check, `Some local` wins.
5. If `local = None`, the first `Some` downstream guard in stable argument
   order wins.
6. If all inputs are `None`, the result is `None`.

Different `site` and `reject` values are allowed after context equality. They
are diagnostic provenance, not distinct predicates. A chosen local guard
attributes the final check to the public route being built. When no local guard
exists, stable downstream order preserves provenance. Assert priority through
the emitted gate span and reject term.

Apply the merge rule exactly:

- `unit_success` supplies no local guard;
- each unary standalone Spending builder supplies its own guard and merges its
  downstream guard against its `context_var`;
- an in-context unary builder supplies no local guard and transparently carries
  its downstream guard after checking against `context.context_var`;
- `with_decoded_context` supplies its decoder guard and merges the callback
  guard against its `context_var`;
- standalone dispatch supplies its projection guard and merges both branch
  guards in first-branch, second-branch order;
- in-context dispatch supplies no local guard and merges both branches in that
  order against `context.context_var`.

Thus an outer guard coalesces downstream metadata only after a checked merge;
it never silently drops it. One predicate over one exact context variable
discharges all successfully coalesced requirements. Two context variables are
not representable by the required one-binding/one-call topology and must reject.

Add focused construction tests for:

- same-context/different-provenance composition;
- foreign unary downstream;
- foreign decoded callback;
- foreign first dispatcher branch;
- foreign second dispatcher branch.

Same-context cases retain one binding and one call. Every foreign-context case
returns exactly `A4G-E-GUARD-CONTEXT` before finalization.

## Guard producers

- `unit_success`: no guard.
- Standalone signer, validity, paid-value, and signer-count builders: record
  their current site, context variable, and reject string.
- `with_decoded_context`: record `decoder_use_site`, context, and reject on the
  closed result.
- Direct dispatcher: record `projection_site`, context, and reject.
- In-context fragments remain unfinalized and do not emit a gate.

Do not edit existing operation bodies to insert validation. Do not use a
callback ABI, generic purpose enum, placeholder, or public test API.

## Finalizer implementation

`term` remains the only public finalizer. For one unowned guarded fragment:

1. census every variable, continuation, lambda parameter, generated name,
   evidence name, stable name, and `context_var` in the original term;
2. allocate one record of distinct private wrapper names;
3. bind exactly one closed unary gate;
4. extract ScriptContext field 2 with exactly:
   `PUnConstrData`, `PSndPair`, `PTailList`, `PTailList`, `PHeadList`;
5. call the gate exactly once;
6. run the original fragment body only after the strict call succeeds.

The private gate validates only:

- `PUnConstrData ScriptInfo`;
- tag equals `P.ScriptInfo.spending_tag` (= 1);
- exact arity two through two `PTailList` operations and one final
  `PNullList`.

Do not decode or validate `TxOutRef` or `Maybe Datum` payloads. Do not add
`PUnListData`. Do not revalidate TxInfo in the new gate. Do not edit
`wrap_context`, existing operation cores, or existing decoder bodies.

The gate value is closed. Its binding dominates its only call. Preserve the
original body byte-for-byte as an AST subtree after the strict gate call.

Required finalized topology:

| route | gate bindings | reachable calls |
|---|---:|---:|
| composed standalone M8 | 1 | 1 |
| decoded-context route | 1 | 1 |
| direct dispatcher whole | 1 | 1 |
| any standalone branch finalized alone | 1 | 1 |

## Name allocation and evidence

Allocate every wrapper name from one private record after a full census of the
original term, context variable, all variables and continuations, lambda
parameters, generated names, evidence names, and stable site names.

Use short deterministic candidates but never fixed unchecked names. No private
guard name may enter `generated_names`, `loc_map`, `use_locs`, or
`use_site_names`.

Require:

- no private name duplicates any variable, continuation, parameter,
  `context_var`, `a0`, `a1`, evidence name, generated name, or stable name;
- existing ordered evidence collections remain exact;
- independent rebuilds produce identical terms.

## Checkpoint B — real-tree structure and discriminating mutations

Inspect the real finalized CPS tree structurally. Do not use substring
mutations or string-count-only authority.

For composed, decoded, direct, and individually finalized standalone routes,
require exactly one gate binding and one reachable call. Require no free gate
variable or continuation and strict dominance of the original body.

Apply these isolated mutations to the real finalized tree and prove each is
discriminating:

1. tag literal 1 -> 0;
2. two ScriptInfo tails -> one;
3. two ScriptInfo tails -> three;
4. remove or bypass final `PNullList`;
5. extract ScriptContext field 1 instead of field 2;
6. bypass the gate call;
7. move the original body before the call;
8. duplicate the gate binding;
9. make the sole gate unreachable;
10. change call arity;
11. rename one private binder to `ctx`;
12. rename one private binder to `a0`;
13. rename one private binder to an evidence name;
14. rename one private binder to a continuation name.

For semantic mutations, include a witness where the mutant accepts malformed
ScriptInfo or rejects canonical Spending while the production term does the
opposite. Assert every mutant differs structurally from the original tree.

Do not replace existing structural assertions wholesale. Adjust only exact
primitive-count deltas caused by this private wrapper and explain each change.

Retain outer ScriptContext and TxInfo malformed controls. Actual acceptance is
only `Success Unit`; `Failure` is rejection; `Unsupported`, non-unit success,
tool crash, and timeout are evidence failure/Deferred.

## Checkpoint C — fixed caps before cleanup

Run the focused suite immediately after the first compiling implementation.

Hard caps:

- composed M8 compact: strict `< 50,000`;
- composed M8 pretty: `<= 120,000`;
- direct pretty overhead over separately finalized branches: `<= 51,000`;
- no cap increase or rounding.

Print composed pretty/compact/map sizes, direct whole and branch sizes, direct
overhead, and exact topology. The compact baseline has only 527 bytes of
headroom. If any cap fails, stop. Do not rewrite existing operations to recover
size. Do not clean up, rename old definitions, or remove legacy code.

## Required source-candidate commands

Run serially and record exact exits:

```sh
timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential

timeout 300 nix develop -c dune exec test/test_v3_preamble.exe

timeout 1200 nix develop -c dune build @install

timeout 1200 nix develop -c make test-backend

timeout 1200 nix develop -c make test-kernel

timeout 600 nix develop -c make test-validity-arity-pluc

git diff --check
git diff --name-only d45f296f5328cbdcab3815997d1d9d4e93a5567a..HEAD
git diff --numstat d45f296f5328cbdcab3815997d1d9d4e93a5567a..HEAD
git status --short
git log -1 --format='%H%n%B'
```

Also scan for attribution trailers and surviving build/compiler processes.
`test-validity-arity-pluc` is retained S-01 evidence, not full S-02 PluC
acceptance.

## Mandatory stop conditions

Stop without a commit if:

- any wrong-purpose RED does not exercise a shipped route;
- any business body can run before the gate;
- the original body or public API is rewritten;
- there are zero or multiple bindings/calls in any finalized route;
- the gate is free, shadowed, unreachable, or wrong-arity;
- any tag/arity/non-constructor case accepts;
- any mutation is non-discriminating;
- private names collide or enter source maps;
- existing evidence order changes;
- canonical behavior changes;
- any fixed cap fails;
- source diff exceeds the envelope;
- an existing shared definition is deleted, renamed, shadowed, or duplicated;
- any command times out or fails;
- Minting work starts.

A timeout or cap failure is Deferred, not semantic success or falsification.

## Commit and report

Commit only the two ACL files after every source-candidate command passes. Use
a concise semantic commit subject and no attribution trailer. Report:

- base and tip;
- commit hash and message;
- exact commands, exits, and elapsed time;
- RED evidence;
- semantic and construction vectors;
- structural mutation outcomes;
- sizes and topology counts;
- original-body subtree evidence;
- name closure and source-map evidence;
- changed paths and numstat;
- residual dirt and surviving process scan;
- first exact Deferred frontier, if any;
- no-push confirmation.

## Claim boundary

A passing source commit proves only that focused shared residual Spending routes
reject malformed and wrong-purpose ScriptInfo, one closed private gate dominates
each finalized term, and structural mutations, name closure, source-map
preservation, and fixed caps pass.

It does not prove Minting or FC04, full FC04 policy, canonical frontend retained
artifacts, real-PluC malformed-ScriptInfo behavior in every language, C32 parity,
receipt/publication coherence, L3/L4, or any counter increase.