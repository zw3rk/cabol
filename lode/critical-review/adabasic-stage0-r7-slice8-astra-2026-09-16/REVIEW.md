# AdaBasic Stage 0 R7 slice 8 Astra review

**REJECT — slice 8 fixes the reported examples, but nearby valid syntax still causes false resolution, fabricated values, and incorrect checker decisions.** No edits or broad gates were run.

Passing corrections:

- Actual compiler-libs sibling-let and simple function-parameter fixtures select the correct declaration IDs.
- Earlier nested-let, simple recursion, and exact multiline UTF-8 span controls remain correct.
- Ordinary quoted strings preserve `(* literal *)`.
- Constant-body shadowing and exact `if false` produce unsupported obligations without derived values.
- The old forged `[0,1)` chain is rejected.
- Actual two-host `build_inventory()` reports per-host counts 2 and 1, total 3; timer-on/off inventories are identical.
- Full checker product controls accept a DAG and reject duplicate IDs and cycles without exceptions.
- Eleven fixture-local tests passed in 0.057 seconds.

## 1. The callee guard rejects valid pinned calls

`checker.py:157` assumes an application’s source starts with its callee name. A real compiler-libs application from pinned `test/adabasic/test_gen7_purposes.ml` has callee `&&` and expression:

```ocaml
index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
```

Full `check()` returns `call source callee`. Verify the callee using its AST node and location; infix syntax must remain valid.

## 2. A declaration identifier is accepted as an application

Changing the coherent forged graph’s claimed application to real bytes 1448–1461 of the pinned host makes it pass. The bytes contain only the declaration identifier `accept_source`. The graph still has an invented application node, declaration ID, consumer, and sixteen invented builder occurrences:

```text
declaration_identifier_disguised_as_application: []
```

Exact bytes and a matching prefix do not establish an application. The public checker probe completed in 5.692 seconds under a 35-second bound.

## 3. Evaluation still fabricates values for unsupported syntax

Bounded counterexamples:

| Input | Incorrect result |
|---|---|
| Builder component `{|(* literal *)|}` | Literal contents become spaces |
| Helper `if (false) then Str.global_replace … else src` | Emits the replacement result |
| Builder `if false then String.concat … else "UNRELATED"` | Emits the unreachable contract |
| Builder call only inside `{|make ~title:"PHANTOM" ~kind:"ACCEPT"|}` | Emits a fabricated builder result |
| `String.concat` only inside a comment | Emits a `String.concat-assembly` program |

Builder extraction searches for text instead of evaluating a resolved body. Local builder shadowing also still selects the outer builder. `report.generate()` discards `extract()["obligations"]`, so unresolved obligations do not survive into the report.

## 4. Case patterns and simultaneous bindings resolve incorrectly

`inventory.py:165` treats patterns beneath a function as parameters of the whole function. In sibling `match` and `function` cases, a binding from one case leaks into the other. Pattern traversal also creates multiple symbol records for the same binding.

For nonrecursive simultaneous bindings:

```ocaml
let f x = x
let f x = 99 and g = f 0
```

The RHS call selects the new `f` instead of the preceding top-level declaration. Visibility must follow the complete binding group.

## Smallest next work order

1. Replace source-prefix callee checks with independently reconstructed AST application/callee locations. Add the real infix positive and declaration-identifier forgery negative.
2. Define the complete supported evaluator AST forms and evaluate only them. Preserve quoted/raw literal bytes, ignore comment/string calls, honor lexical shadowing, and carry unresolved obligations into the report.
3. Give case patterns, parameters, and binding groups explicit scope roles and unique declaration identities. Add sibling-case and simultaneous-binding controls.
4. Retain passing timer aggregation and product controls. No more timing optimization is justified.

Keep these gaps open: **small source parser versus full AST evaluation; independent declaration/invocation/consumer proof; Dune/interface/open ownership; legacy checker replay; reads-denied coverage; mutation matrix and exception policy; producer source/signature proof.**
