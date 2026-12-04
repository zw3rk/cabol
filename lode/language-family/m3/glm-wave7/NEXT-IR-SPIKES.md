# Next IR spikes (post Var/Let + surface)

**Date:** 2026-08-06
**Baseline:** C01 steps 1–5 shipped — Accept/Reject/If/Seq/Require/
RequireLovelaceLeq/RequireValueLeq host-fold, opaque `Var`/`Let`
param binding, line-oriented `Parse.of_string`/`of_file` surface.

The three spikes below are the smallest IR extensions that unblock
real on-chain logic without yet committing to full ScriptContext
decode. Each is independently shippable and independently testable.

## Spike 1 — Host Spending fields

**What.** Expose read-only access to the `Spending` script-purpose
fields that are already attached at the host layer (step 1 stamped
the purpose; this makes the body *use* it). Concretely: lower a
`Spending_field` expr (e.g. `tx_out_ref` of the input being spent)
to the corresponding pre-lowered prim / host value, *without* a
general TSelect/field-projection pass. Field set is closed:
`tx_out_ref` (and later `value`/`datum`) only.

**Scope guard.** No full Data decode, no `No_fields` relaxation —
just the one (then two) named fields the body already needs for a
real lock contract.

**Test.** `test_spending_tx_out_ref_read` — a `.pascard` whose body
references the spent input's `tx_out_ref`, asserting the lowered
program carries the field read and the purpose stays `Spending`.

## Spike 2 — Redeemer tag enum

**What.** Treat the redeemer as a tagged enum on the IR so the body
can branch on constructor tag before (or instead of) decoding the
payload. Add a `Redeemer_tag` expr that host-folds to the Constr
integer tag, plus an `EVALUATE MATCHING WHEN CONSTR N` lowering that
binds zero fields for the tag-only case. This reuses the existing
Constr-match machinery but restricts it to tag dispatch.

**Scope guard.** No payload decode on the non-matched branches;
tag dispatch only. Keeps us off full Data destructuring until the
generic CALL family is wired end-to-end.

**Test.** `test_redeemer_tag_dispatch` — redeemer as Constr with two
tags, body `EVALUATE MATCHING` selects Accept on tag 0 and Reject on
tag 1; assert compiled UPLC branch shape.

## Spike 3 — Multi-stmt blocks

**What.** Generalize the line-oriented surface so a single
contract body is a sequence of more than one statement
(`Require` → `If` → `Accept`), desugaring to the existing `Seq`
node rather than a new block node. The IR already has `Seq`; the
work is entirely in the surface parser and the host→CPS lowering of
a statement list.

**Scope guard.** No new scope/nesting semantics — flat `Seq` of the
existing statement forms. This is the enabler for any non-trivial
multi-condition contract.

**Test.** `test_multi_stmt_seq_body` — a `.pascard` with three
statements; assert the lowered CPS is `Seq(Require, Seq(If, Accept))`
and execution order is preserved.
