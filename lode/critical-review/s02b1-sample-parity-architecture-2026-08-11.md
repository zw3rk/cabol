# Architecture review: S-02B.1

Recommendation: discard both forensic implementations. Use a fused, closed ScriptContext-prefix gate with deferred private-name allocation. This is materially different, removes the binder-rewrite machinery, and should recover enough size by sharing the existing outer three-field scan as well as the ScriptInfo check.

## Verified findings

| Measure | Base | Final rejected candidate | Delta |
|---|---:|---:|---:|
| M8 pretty | 104,011 | 108,886 | +4,875 |
| M8 compact | 49,473 | 50,530 | +1,057 |
| M8 map | 30,799 | 31,679 | +880 |
| One decoded paid route, compact | 30,801 | 31,546 | +745 |
| Direct dispatch pretty | 180,677 | 188,873 | +8,196 |
| Direct dispatch compact | 85,537 | 87,033 | +1,496 |

The candidate must recover 531 compact bytes to satisfy strict `< 50,000`.

The direct pretty overhead is exactly:

- Base: `180677 - 109897 - 21007 = 49,773`
- Candidate: `188873 - 114826 - 22574 = 51,473`

It exceeds the restored 51,000 limit by 473 bytes.

The candidate gate has:

- 19 logical private names;
- two curried parameters: context-field tail and success continuation;
- eight validation primitives;
- a fresh result lambda at every call;
- a final whole-fragment alpha-compaction pass.

The observed one-route and M8 deltas suggest, as an inference, approximately 589 compact bytes for the shared gate and 156 bytes per call. This decomposition can shift because of optimizer thresholds, but it shows why name shortening alone cannot close the gap: private names are already compacted, while the remaining cost is structural.

## Correctness blockers in the rejected candidate

These are source-verified:

- `namespace_private_names` rewrites binders and references throughout peer trees before coalescing. It is a name-map rewrite, not a lexical binding-edge proof.
- `alpha_compact` rewrites binders again at `term`.
- `fresh` can silently change a pre-existing public generated name by increasing its index after collision. This violates the public-name stability boundary.
- `merge_private_names` silently deduplicates identities. It can hide a collision instead of rejecting it.
- Metadata validation checks that listed private names have binders, but not the converse or exact binding/reference correspondence.
- `apply_script_info_gate` failures are forced through `Result.get_ok`, which can escape the module’s total `Result` API.
- The only exact gate-call structural test is for `paid_fragment = 1`. There are no controls for M8 `= 3`, callback `= 1`, or direct composition `= 5`.
- There is no gate-removal or gate-mutation negative.
- The fused call receives the field-2 tail; the actual `PHeadList` occurs inside the gate. Thus a literal “call after field-2 value extraction” check is absent.
- The final source is 731 insertions and 91 deletions in the backend file. Much of that code manages names rather than the semantic guard.

## Ranked architectures

### 1. Fused closed context-prefix gate — recommended

Share both the outer exact-three ScriptContext scan and the ScriptInfo validator.

After each decoder checks outer `Constr` tag 0 and obtains `sc_fields`, it calls:

```ocaml
gate sc_fields (fun txinfo redeemer -> decoder_body)
```

The one closed gate:

1. traverses exactly three outer fields;
2. rejects excess fields with the final null check;
3. extracts TxInfo, redeemer, and ScriptInfo;
4. unConstrs ScriptInfo;
5. checks tag 1;
6. traverses exactly two ScriptInfo fields;
7. rejects excess fields;
8. invokes the decoder continuation with TxInfo and redeemer.

TxInfo tag 0/arity 16 validation stays in each decoder before business logic.

This moves the currently repeated outer-list scan and field extraction into the one shared binding. With three M8 calls and five direct-dispatch calls, sharing two or four redundant copies should recover materially more than the 531/473-byte deficits. This is a hypothesis that must be measured.

Name design:

- Restore base `fresh` behavior exactly.
- Do not create or rename private binders while fragments compose.
- Calls refer only to one reserved free gate placeholder.
- At final `term`, collect every public/bound name from the complete tree.
- Allocate the gate and its internal binders directly as the first unused short legal names.
- Substitute only the free placeholder references.
- Add the one outer gate binding.
- Never rewrite an existing binder or public reference.
- Use existing public TxInfo/redeemer names as the continuation parameters; do not add a dummy result binder.

Structural invariants:

```text
free_vars(gate.term) = {}
free_conts(gate.term) = {}
outer gate bindings = 1
gate calls = real decoder count
M8 calls = 3
callback calls = 1
direct claim/cancel calls = 5
all existing binder spellings and binding edges unchanged
only free gate-hole references are substituted
private names ∩ evidence/source-map names = {}
```

The gate owns exactly:

```text
outer: HeadList×3, TailList×3, NullList×1
ScriptInfo: UnConstrData×1, FstPair×1, SndPair×1,
            Eq×1, TailList×2, NullList×1
```

Counts can differ only if a smaller equivalent ordering is documented and mutation-tested.

### 2. Unary strict ScriptInfo guard

Use a closed unary helper returning unit on success and Error on failure:

```ocaml
TLet (checked, TApp (gate, [script_info]), body)
```

The caller extracts field 2 first. This removes the gate’s continuation parameter and success application. It is simpler and satisfies the literal ordering requirement.

Risk: it does not share the existing outer ScriptContext scan. Based on current measurements, it may not recover 531 bytes. Falsify it immediately if the first M8 measurement remains `>= 50,000` or direct overhead remains `> 51,000`.

### 3. One validated-context capability

Decode and validate once with `with_decoded_context`, then use only `_in_context` predicates. This should be smallest and is architecturally clean.

It changes M8 from three real decoders/calls to one. Therefore it conflicts with the currently frozen exact-call expectation. Use it only after an explicit architecture decision if architecture 1 fails.

## Paste-ready Luna work order

```markdown
# WORK ORDER — S-02B.1 fresh fused context-prefix gate

Base: 204b14f5db67f9f075e0f4434b79fdc6c2c6539f
Fresh isolated worktree. Do not copy or repair r3/r4 code. They are forensic
only. Do not commit or push. Preserve strict M8 compact <50000, M8 pretty
<=120000, and direct pretty overhead <=51000. Never rename a pre-existing
binder or weaken a test.

ACL initially:
- src/backend/residual_sc_fragment.ml
- test/backend/test_residual_sc_fragment.ml

Open fixture ACL paths only after focused source acceptance and only for stale
ScriptInfo migration.

## Design

Implement one closed, first-class CPS context-prefix gate per final fragment.
After a decoder has unConstrData'd ScriptContext, checked outer tag 0, and
obtained sc_fields, call:

  gate sc_fields (lambda txinfo. lambda redeemer. decoder_body)

The shared gate must:
1. traverse sc_fields exactly three cells;
2. final-null-check the outer list;
3. extract txinfo, redeemer, and ScriptInfo;
4. unConstrData ScriptInfo;
5. require tag 1;
6. traverse its fields exactly two cells;
7. final-null-check those fields;
8. invoke the supplied continuation only after all checks pass.

Short outer lists, non-Constr ScriptInfo, and short ScriptInfo lists may fail
through the real UPLC primitive. Wrong tag and excess arity must reach Error.
TxInfo tag 0/arity 16 remains checked by each decoder before business logic.

Do not retain the rejected separate ScriptInfo gate plus per-call dummy result.
Do not add alpha_compact, namespace_private_names, hash naming, global string
replacement, binder rewriting, Result.get_ok, or silent metadata deduplication.

## Names and composition

Restore base public fresh-name behavior exactly. A collision remains an error;
never increment a public index to hide one.

During fragment construction, gate calls use one reserved internal FREE gate
placeholder. Peer composition may normalize only those free placeholder
references with Optimize.substitution_is_safe + Optimize.substitute. It must
not rewrite any binder.

At final term construction:
- census the complete final term's public and bound names;
- allocate the gate name and internal private binders directly as deterministic
  short legal names absent from that census;
- build the closed gate once;
- substitute only free gate placeholders;
- wrap the body in exactly one outer TLet gate binding.

There is no alpha-renaming phase. Assert that all pre-existing binder spellings
and lexical binding edges are identical before and after finalization. Private
gate names must never enter evidence, generated_names, loc_map, use_locs, or
use_site_names.

## TDD

First preserve the fail-open red: canonical outer SC tag0/arity3 and TxInfo
tag0/arity16 with wrong ScriptInfo tag0/arity2 returns Success(unit) at BASE.

Add table-driven runtime tests for wrap_context, with_decoded_context, and
direct dispatcher:
- Spending tag1/arity2 => unit Success
- wrong tag, arity 0/1/3, non-Constr => actual Failure
- Unsupported and non-unit Success are test failures

Add structural tests over final CPS, not printer substrings:
- one closed outer gate binding;
- free_vars/free_conts of the gate are empty;
- exact calls: M8=3, callback=1, direct claim/cancel=5;
- every call is dominated by outer tag checking and dominates TxInfo decoding
  and business primitives;
- outer three-field traversal and ScriptInfo traversal exist only in the gate;
- no duplicate/unused gate;
- no existing binder is renamed;
- no private evidence leakage;
- deterministic CPS/pretty/compact/map bytes.

Negatives:
- remove one gate call => structural gate and malformed runtime fail;
- mutate Spending tag 1 to 0 => canonical positive fails;
- mutate ScriptInfo tail count 2 to 1 or 3 => matching arity control fails;
- move continuation before ScriptInfo acceptance => ordering control fails;
- collide context/public names with a0/a1 => allocation skips them without
  changing either public name;
- two peers with identical construction histories => no binder rewrite,
  capture, shadow, or nondeterminism.

Freeze exact BASE public generated/source-map name lists and require equality
after the change. New private names are absent from those lists.

## Bounded measurement gate

Before broad tests, run only:

1. timeout 1200 dune exec
   test/backend/test_residual_sc_fragment.exe -- -runner sequential
2. timeout 1200 dune build @install
3. git diff --check

Record:
- BASE and candidate M8 pretty/compact/map;
- one-decoder route sizes;
- direct whole and branch sizes;
- direct overhead arithmetic;
- primitive, gate-binding, gate-call, binder, and free-reference counts.

PASS requires:
- focused suite fully green;
- M8 compact <50000;
- M8 pretty <=120000;
- direct pretty overhead <=51000;
- exact call controls green;
- no binder rewrite/public-name change.

If any size cap fails, stop and report the exact frontier. Do not shorten public
names, add alpha-compaction, raise a threshold, or try another inline guard.

Only after focused PASS migrate stale allowed fixtures and run the full frozen
backend/four-FE/examples/family/PluC matrix, all bounded. Fresh Sol xhigh PASS
is mandatory before commit or integration.
```

No files were edited and no heavyweight command was run.
