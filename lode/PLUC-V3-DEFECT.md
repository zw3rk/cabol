# pluc V3 Defect: `case` Does Not Reduce Non-Lambda Branch Applications

**pluc version**: 0.2.0
**Affects**: UPLC 1.1.0 programs using `case`/`constr` with non-lambda branches
**Discovered**: 2026-02-23, during CABOL–Aiken equivalence testing
**Status**: RESOLVED upstream — pluc master now correctly re-enters the CEK
machine after `case` applies a branch to constructor fields.

## Summary

When `case` selects a non-lambda branch and applies it to constructor
fields, pluc constructs an unevaluated application tree instead of
reducing it through the CEK machine. This causes downstream failures
when the result is consumed by `force` or further application.

## Minimal Reproducer

```uplc
-- FAILS: "Type mismatch: Cannot force polymorphic builtin that already has arguments"
(program 1.1.0
  (force
    (case
      (constr 0
        (con bool True)
        (delay (con unit ()))
        (delay (error)))
      (force (builtin ifThenElse)))))
```

**Expected**: Evaluates to `(con unit ())`
**Actual**: `Type mismatch: Cannot force polymorphic builtin that already has arguments`

## Root Cause Analysis

The V3 `case` construct should:
1. Evaluate scrutinee to `(constr tag v0 v1 ... vn)`
2. Select `branch[tag]`
3. Apply `branch` to `v0, v1, ..., vn` via left-fold: `[[[branch v0] v1] ... vn]`
4. **Reduce** the resulting application through the CEK machine

pluc performs steps 1-3 but **skips step 4**. It returns a syntactic
application tree without evaluating it.

### Evidence: `addInteger` Demonstrator

```uplc
-- Via case: returns UNEVALUATED application tree
(program 1.1.0
  (case (constr 0 (con integer 3) (con integer 7))
    (builtin addInteger)))
-- Result: [[(builtin addInteger) (con integer 3)] (con integer 7)]
-- Costs:  {cpu: 80100 | mem: 600}   ← no evaluation cost

-- Direct application: properly evaluated
(program 1.1.0
  [[(builtin addInteger) (con integer 3)] (con integer 7)])
-- Result: (con integer 10)
-- Costs:  {cpu: 181308 | mem: 602}  ← includes evaluation cost
```

The case version returns the raw `[[(builtin addInteger) 3] 7]` without
reducing it. The direct version correctly evaluates to `10`.

### Why Lambda Branches Work

When the branch is a lambda, e.g. `(lam a (lam b (lam c ...)))`, pluc
beta-reduces each application:
```
[(lam a body) v0] → body[a := v0]
```
This triggers normal CEK evaluation. The result is always a fully
reduced value.

When the branch is a **builtin** (like `(force (builtin ifThenElse))`
or `(builtin addInteger)`), the case construct creates a partial
application value but does not re-enter the CEK machine to complete
evaluation. The application tree is returned as-is.

### Downstream Failure Mode

For Aiken's compiled UPLC, the pattern is:
```
(force (case (constr 0 cond then-delay else-delay)
             (force (builtin ifThenElse))))
```

1. `case` returns `[[[ifThenElse cond] then-delay] else-delay]` — unevaluated
2. `force` attempts to force this unevaluated application tree
3. pluc sees a partially-applied `ifThenElse` and errors:
   "Cannot force polymorphic builtin that already has arguments"

If step 1 correctly evaluated, ifThenElse would return one of the
delayed values, and `force` would unwrap it normally.

## Scope of Impact

All Aiken-compiled V3 UPLC is affected. Aiken's standard code
generation pattern packs forced polymorphic builtins into `constr` and
applies them as `case` branches:

```uplc
(case (constr 0 (force (builtin tailList)) (force (builtin headList)) ...)
  (lam tl (lam hd ...)))            -- ← this form WORKS (lambda branch)

(case (constr 0 cond then else)
  (force (builtin ifThenElse)))      -- ← this form FAILS (builtin branch)
```

The first form works because the branch is a lambda (beta-reduction).
The second fails because the branch is a builtin (no CEK re-entry).

## Workaround

Use `aiken uplc eval` for evaluating Aiken-compiled UPLC instead of
pluc. CABOL-compiled UPLC (V1-style, no case/constr) works fine with
pluc.

## Suggested Fix

In pluc's CEK machine, after `case` applies a branch to constructor
fields via multi-application, the result must be pushed back onto the
evaluation stack rather than returned directly. Specifically:

```
eval_case(constr(tag, [v0, v1, ..., vn]), branches):
  branch = branches[tag]
  result = foldl apply branch [v0, v1, ..., vn]
  return EVALUATE(result)    -- ← must re-enter CEK, not just return
```

The fix should ensure the fold's result goes through the same
evaluation path as any other application term.
