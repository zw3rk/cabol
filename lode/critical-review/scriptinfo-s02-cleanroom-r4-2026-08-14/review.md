## R4 recommendation

Use a Spending-only additive finalizer guard. Do not reuse R3’s callback ABI or edit existing operation bodies.

Observed repository state:

- Start HEAD: `06bbcba9e17bcce3d5363bebfedddea2255b8707`
- Final HEAD: `53ccc7239e3c59a576ec8dc43f17d5310c403459`
- Branch: `audit/2026-06-17-findings`
- The intervening commit only added an R1-A1 receipt. No S-02 file changed.
- The six reviewed S-02 files are byte-identical to R3 base `649e8f23`.
- Tracked state is clean. Existing untracked material was not touched.
- No files were edited. No heavy commands or workers were run.

Current verified baseline remains:

- Composed M8: 104,011 pretty / 49,473 compact / 30,799 map
- Direct whole: 180,677 / 85,537 / 51,603
- Direct branches: 109,897 pretty + 21,007 pretty
- Direct pretty overhead: 49,773
- Focused suite: 24/24, but malformed ScriptInfo still reaches business logic

### Exact R4 topology

Keep the public API and `.mli` unchanged. Add only private implementation state:

```ocaml
type spending_guard = {
  context_var : string;
  site : site;
  reject : string;
}

type fragment = {
  ...
  spending_guard : spending_guard option;
}
```

`unit_success` has no guard. Every public Spending entry point records its own guard:

- standalone signer, validity, paid-value, and signer-count: their current site, context variable, and reject text;
- `with_decoded_context`: `decoder_use_site`;
- direct dispatcher: `projection_site`;
- in-context fragments remain unfinalized and do not emit a guard.

`term` remains the only public finalizer. For an unowned guarded fragment it emits:

```text
let gate = λ script_info .
  unConstrData script_info
  require tag = 1
  require exactly two fields by two TailList operations and final NullList
  return Unit
in
  unConstrData context
  sndPair
  tail
  tail
  head                    -- exact ScriptContext field 2
  let checked = gate script_info in
  ORIGINAL BODY, BYTE-FOR-BYTE AS AN AST SUBTREE
```

The existing body still checks ScriptContext tag/arity and TxInfo tag/arity. The new prefix only extracts and validates field 2. It dominates the original body, so no business logic runs first.

Required finalized topology:

| Final route | Gate bindings | Reachable calls |
|---|---:|---:|
| composed standalone M8 | 1 | 1 |
| decoded-context route | 1 | 1 |
| direct dispatcher whole | 1 | 1 |
| any standalone branch finalized alone | 1 | 1 |

This is materially different from R3’s `3/1/5` five-slot callback design. It has no callback ABI, no shared projection slots, no placeholder, no operation migration, and no deleted definitions.

Allocate every wrapper name from one private record after a full census of:

- the original term;
- `context_var`;
- variables and continuations;
- lambda parameters;
- generated names;
- evidence and stable site names.

Use short deterministic candidates, but never fixed unchecked names. Private guard names must not enter `generated_names`, `loc_map`, `use_locs`, or `use_site_names`.

The compact baseline has only 527 bytes of headroom. Therefore size is the first implementation checkpoint. The design is plausible because the emitted check is purpose-only and the optimizer can inline its single call, but this remains a hypothesis.

## Minting decision

Minting must be a separate later stage.

It requires a public typed context API, `.mli` changes, kernel fixture additions, exact policy-byte extraction, and a new measured cap. It also does not unblock CardaLog L-C3 or Karda K2; accepted canonical Spending does.

Do not add phantom purpose types, `minting_context`, `current_policy_id_equals`, or FC04 helpers in R4. After Spending passes independent review, characterize a minimal Minting term, freeze a tighter cap, and issue a new work order.

## R3 gate classification

Essential:

- canonical Spending tag 1 and exact arity 2;
- Minting, wrong tag, unknown tag, arity 0/1/3, and non-constructor negatives;
- field-2-only runtime mutations on composed, decoded, and direct routes;
- one closed, reachable, dominating gate;
- no free private variables or continuations;
- unique private names across all namespaces and public evidence;
- real AST mutations for tag, arity, final null, field index, call bypass, reachability, call arity, and capture;
- exact fixed caps;
- retained outer/TxInfo malformed controls;
- exact existing evidence sequences and absence of private gate names;
- strict `Success Unit` classification.

R3-specific and overbroad for R4:

- five-slot Spending and four-slot Minting callback records;
- pairwise callback-slot swaps;
- moving outputs, validity, and signatories into a shared callback;
- migrating or deleting the six existing operation implementations;
- `No_purpose | Spending | Minting` composition in the Spending checkpoint;
- `3/1/5` call topology;
- canonical FC04 fixture work;
- Minting field-index and `PUnBData` mutations;
- source-map retirement inventories when R4 retires no operations;
- placeholder capture tests when R4 uses no placeholder;
- repeated count-only source-map probes. Keep the existing exact ordered inventories instead.

## Paste-ready Luna work order

```markdown
# WORK ORDER — S-02 clean-room R4 Spending finalizer guard

Work in a fresh isolated worktree from the manager-recorded controller HEAD on
audit/2026-06-17-findings.

Rejected S-02 commits, R2/R3 worktrees, diffs, and source are forensic only.
Do not copy, cherry-pick, repair, or mechanically reproduce them.

## Attempt budget

- One initial Luna-high implementation attempt, outer timeout 1,800 seconds.
- One manager-authored repair attempt, outer timeout 1,800 seconds.
- No third attempt.
- The repair is allowed only for a diagnosed local defect in this wrapper or
  its tests. It may not broaden the architecture.
- An unchanged failure must not be rerun.

## ACL

Write only:

- src/backend/residual_sc_fragment.ml
- test/backend/test_residual_sc_fragment.ml

Do not edit the `.mli`, kernel, frontend, examples, Makefile, Dune, receipts,
status files, or review dossiers.

Hard diff envelope before manager review:

- residual_sc_fragment.ml: at most 300 additions and 40 deletions;
- focused test: at most 600 additions and 40 deletions;
- no deleted, renamed, shadowed, or duplicated existing shared definitions;
- no bulk rewrite or generated patch.

Stop if the envelope is insufficient. Do not evade it.

## Goal

Close canonical Spending ScriptInfo at the opaque fragment finalizer.

Preserve:

- every public function and type;
- every existing business-operation body;
- current acceptance behavior for canonical contexts;
- current `loc_map`, `use_locs`, `use_site_names`, and their order;
- current reject strings;
- No_fields behavior;
- ownership behavior;
- fixed size caps.

Do not implement Minting.

## TDD checkpoint A — RED before source

First change only the focused local test fixtures so all positive contexts use:

ScriptContext field 2 =
  Constr 1 [
    Constr 0 [B tx_id; I output_index];
    Constr 0 []
  ]

This is Spending tag 1, exact arity 2, with `Nothing`.

Add a helper that replaces only ScriptContext field 2. Assert the other outer
fields are equal before and after every mutation.

For each of these live route families:

1. composed standalone M8;
2. decoded-context dispatch;
3. direct dispatcher whole;

prove canonical Spending accepts, then add RED cases:

- canonical Minting: Constr 0 [B policy];
- tag 0 with two fields;
- unknown tag 6 with two fields;
- Spending arity 0;
- Spending arity 1;
- Spending arity 3;
- non-constructor ScriptInfo.

Also retain controls showing `Nothing` and arbitrary unused payloads accept
when business logic does not consume them.

Run and record:

timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential

The new wrong-purpose cases must fail because they still return Success Unit.
If they do not reach shipped entry points, stop.

## Implementation

Add private `spending_guard` metadata to `fragment`.

Do not change the public `.mli`.

- `unit_success`: no guard.
- standalone Spending builders: record their current context variable, site,
  and reject string.
- `with_decoded_context`: record decoder_use_site/context/reject on the closed
  result.
- direct dispatcher: record projection_site/context/reject.
- in-context owned fragments do not emit a gate.
- an outer final route replaces downstream guard metadata; it does not embed
  downstream gates.

`term` must remain the only public finalizer. For one unowned guarded fragment:

1. census every variable, continuation, lambda parameter, generated name,
   evidence name, stable name, and context_var;
2. allocate one record of distinct private names;
3. bind exactly one closed unary gate;
4. extract ScriptContext field 2 with:
   PUnConstrData, PSndPair, PTailList, PTailList, PHeadList;
5. call the gate exactly once;
6. run the original fragment body only after the strict call succeeds.

The gate validates only:

- PUnConstrData ScriptInfo;
- tag exactly `P.ScriptInfo.spending_tag` (= 1);
- exactly two fields using two PTailList operations and one final PNullList.

Do not decode or validate TxOutRef or Maybe Datum payloads.
Do not add PUnListData.
Do not revalidate TxInfo in the new gate.
Do not edit wrap_context, existing operation cores, or existing decoder bodies.
Do not add a callback ABI, generic purpose enum, placeholder, or public test API.

The gate value must be closed. The binding must dominate its only call.
The original body must be an unchanged AST subtree after the strict gate call.

## TDD checkpoint B — structure and mutations

Inspect the real finalized CPS tree structurally. No substring mutations.

For composed, decoded, direct, and individually finalized standalone routes,
require exactly one gate binding and one reachable call.

Require:

- gate has no free variable or continuation;
- no private name duplicates any other variable, continuation, parameter,
  context_var, `a0`, `a1`, evidence name, generated name, or stable name;
- private names are absent from every source-map evidence collection;
- existing ordered evidence collections remain exact;
- independently rebuilt terms are identical.

Apply isolated mutations to the real finalized tree and prove each is
discriminating:

1. tag literal 1 -> 0;
2. two ScriptInfo tails -> one;
3. two ScriptInfo tails -> three;
4. remove/bypass final PNullList;
5. extract ScriptContext field 1 instead of field 2;
6. bypass the gate call;
7. move the original body before the call;
8. duplicate the gate binding;
9. make the sole gate unreachable;
10. change call arity;
11. rename one private binder to ctx;
12. rename one private binder to a0;
13. rename one private binder to an evidence or continuation name.

For semantic mutations, include a witness where the mutant accepts malformed
ScriptInfo or rejects canonical Spending while the production term has the
opposite result. Assert every mutant differs from the original tree.

Do not replace existing structural assertions wholesale. Adjust only exact
primitive-count deltas caused by this one private wrapper and explain each
change.

## TDD checkpoint C — caps, before cleanup or refactor

Run the focused suite immediately after the first compiling implementation.

Hard caps:

- composed M8 compact: strict `< 50,000`;
- composed M8 pretty: `<= 120,000`;
- direct pretty overhead over separately finalized branches: `<= 51,000`;
- no cap increase or rounding.

Also print map size and exact gate topology.

If any cap fails, stop. A repair may only change wrapper-local CPS plumbing
when the manager supplies a measured, specific repair order. Do not rewrite
existing operations to recover size.

Do not perform cleanup, rename old definitions, or remove “legacy” code.

## Source-candidate commands

Run serially:

timeout 300 nix develop -c \
  dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential

timeout 300 nix develop -c dune exec test/test_v3_preamble.exe

timeout 1200 nix develop -c dune build @install

timeout 1200 nix develop -c make test-backend

timeout 1200 nix develop -c make test-kernel

timeout 600 nix develop -c make test-validity-arity-pluc

git diff --check
git diff --name-only <BASE>..HEAD
git diff --numstat <BASE>..HEAD
git status --short
git log -1 --format='%H%n%B'

Also scan for attribution trailers and surviving build/compiler processes.

`test-validity-arity-pluc` is retained S-01 evidence. It is not full S-02
PluC acceptance.

## Mandatory stop conditions

Stop without a commit if:

- any wrong-purpose RED does not exercise a shipped route;
- any business body can run before the gate;
- the original body or public API is rewritten;
- there are zero or multiple bindings/calls in a finalized route;
- the gate is free, shadowed, unreachable, or wrong-arity;
- a tag/arity/non-constructor case accepts;
- a mutation is non-discriminating;
- private names collide or enter source maps;
- existing evidence order changes;
- canonical behavior changes;
- any fixed cap fails;
- source diff exceeds the envelope;
- an existing shared definition is deleted, renamed, shadowed, or duplicated;
- any command times out or fails;
- Minting work starts.

A timeout or cap failure is Deferred, not semantic success.

## Manager-only downstream gate after a source commit

The manager independently reviews the full diff and reruns the focused gates.
Only then run, serially:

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

Any stale frontend fixture is a separate downstream migration. Do not edit it
inside this controller lane.

Fresh cleared-context Sol xhigh review is required after all source and manager
gates.

## Claim boundary

A reviewed PASS-R4-SPENDING-SOURCE proves only:

- the focused shared residual Spending routes reject malformed and
  wrong-purpose ScriptInfo;
- one closed private gate dominates each finalized term;
- structural mutations, name closure, source-map preservation, and caps pass.

It does not prove:

- Minting or FC04;
- full FC04 authority/cardinality/quantity policy;
- all frontend retained artifacts use canonical contexts;
- malformed-ScriptInfo behavior under real PluC in every language;
- C32 parity;
- receipt/publication coherence;
- L3/L4 or any counter increase.

No push, deployment, cap change, or attribution trailer.
```

## Addendum — guard propagation and conflicts

The three-field `spending_guard option` needs one explicit merge operation.
Every constructor must call it before it builds a result:

```ocaml
merge_spending_guards
  ~required_context
  ~local
  ~downstreams
```

The operation first inspects every `Some guard` in `local :: downstreams`.
Its acceptance rule is exact:

- every guard’s `context_var` must equal `required_context` byte-for-byte;
- a mismatch returns `A4G-E-GUARD-CONTEXT` during fragment construction;
- after that check, `Some local` wins;
- if `local = None`, the first `Some` downstream guard in stable argument
  order wins;
- if all inputs are `None`, the result is `None`.

Different `site` or `reject` values are allowed after the context variables
match. They are diagnostic provenance, not distinct validation predicates.
The chosen local guard deliberately attributes the one final check to the
public route being built. If there is no local check, stable downstream order
preserves existing provenance. Tests must assert this priority through the
gate span and reject term.

Apply the rule as follows:

- `unit_success` supplies no local guard;
- a unary standalone Spending builder supplies its own guard and merges the
  downstream guard against its `context_var`;
- an in-context unary builder supplies no local guard and transparently
  carries its downstream guard, after checking it against
  `context.context_var`;
- `with_decoded_context` supplies its decoder guard and merges the callback
  guard against its `context_var`;
- standalone dispatch supplies its projection guard and merges both branch
  guards in first-branch, second-branch order;
- in-context dispatch supplies no local guard and merges both branch guards
  in that same order against `context.context_var`.

Thus “replaces downstream guard metadata” in the work order means
“coalesces it after a successful checked merge.” It never means “drops it.”
One exact Spending predicate on one exact variable discharges all coalesced
requirements. A foreign-context downstream or peer is rejected even if its
branch appears unreachable. This rejection is necessary because the required
one-binding/one-call topology cannot validate two free context variables.

Add focused construction tests for same-context/different-provenance
composition, a foreign unary downstream, a foreign decoded callback, and
either foreign dispatcher branch. The same-context cases must retain one
binding and one call. Every foreign-context case must return
`A4G-E-GUARD-CONTEXT` before finalization.
