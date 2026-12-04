# REVISE — HEAD 77574b561 — Reviewer: gpt-6.1-sol

Focused round 5, lane 42. Reviewed `875d0f508..77574b561`. The original immediate-halt witness is fixed and N1 is closed. One blocking gap remains in the claimed deferred-closure guarantee.

**BLOCKING B1, residual — An inner `lambda` application is not necessarily a closure constructor.** `src/cps/transform_perform.ml:290`, interacting with `may_halt_in` at line 633 and the guard at lines 1125 and 1136.

The wildcard accepts arbitrary argument lists. Only the two-argument form with a variable binder constructs the intended lambda. Other forms use ordinary strict application of the identity marker (`src/uplc/codegen_textual.ml:264`, `:374`). Some execute a halt while evaluating the binding, yet pass the guard and public backend.

These definitions give concrete CPS witnesses; `loc` is any valid source location:

```ocaml
let u = TValue VUnit
let h = THalt (TValue (VInt 5))
let lam x b = TApp (TValue (VBuiltin "lambda"), [TVar x; b])
let witness args =
  TLet ("lv",
    TApp (TValue (VBuiltin "fix"),
      [lam "self" (TApp (TValue (VBuiltin "lambda"), args))]),
    TLetCont ("k", [],
      TApp (TLocated (loc, TVar "lv"), [u]),
      THalt (TValue (VInt 7))))
```

| Probe | `args` | CPS binding evaluation |
|---|---|---|
| `one-constant` | `[TValue (VInt 5)]` | Returns integer 5, not a closure |
| `one-call` | `[TApp (lam "arg" h, [u])]` | Executes `THalt 5` |
| `two-nonbinder` | `[lam "arg" h; u]` | Executes `THalt 5` |
| `three` | `[lam "arg" (lam "arg2" h); u; u]` | Executes `THalt 5` |

For the three halting witnesses, strict `fix` applies the self closure to its recursive thunk, evaluates the inner ordinary application, and invokes the halting closure. The following halt 7 must not execute. Actual output:

```text
one-call loop=true may_halt=false guard=PASS after-sweep=PASS shared=0 validator-errors=0
two-nonbinder loop=true may_halt=false guard=PASS after-sweep=PASS shared=0 validator-errors=0
three loop=true may_halt=false guard=PASS after-sweep=PASS shared=0 validator-errors=0
```

All three produce backend artifacts at **both O1 and O3**, with `pre_opt_ok=true post_opt_ok=true`. All six artifacts evaluate with the fixed pluc to:

```text
(program 1.1.0 (con integer 7))
({cpu: 208100 | mem: 1400})
```

This is an existing direct-CPS applied-lambda blind spot, not a demonstrated frontend miscompile or sweep-created binding. Crucially, `may_halt=false` means simply narrowing `loop_self_of` again will not reject these witnesses. Reject unsupported marker applications at the guard/validation boundary, or account for their actual evaluation. Preserve genuine constructor lambdas. Evidence: `r5g/shape_probe.ml`, `shape-guard.log`, and `shape-{one-call,two-nonbinder,three}-{O1,O3}.{uplc,eval}`.

**Exact classifier and evaluation argument.** Let `L(t)` mean zero or more enclosing `TLocated` nodes. `loop_self_of` recognizes exactly:

```text
L(TApp(TValue(VBuiltin "fix"), [
  L(TApp(TValue(VBuiltin "lambda"), [TVar self;
    L(TApp(TValue(VBuiltin "lambda"), args))]))
]))
```

`args` is unrestricted. The three builtin heads and outer self binder must be raw; wrappers at those positions are not recognized. A `TLet(x,e,b)` receives the loop classification only when `e` matches this schema and `b`, through locations and any number of `TLetCont` continuation bodies, reaches an application whose head, through locations, is `TVar x`. Continuation arguments/rests are not inspected by that tail classifier.

The inner application's complete partition is:

- **Zero arguments:** the marker itself lowers to an identity closure. Strict `fix` therefore returns that closure without executing a halt. Probe `zero`: classified, guard PASS.
- **Exactly two arguments `[p; body]`, with `strip_locations p = TVar name`:** codegen constructs a closure; evaluating it does not evaluate `body`. Strict `fix` returns this closure. This includes the genuine nested parameter lambdas. Probe `proper`: classified, guard PASS.
- **One argument:** ordinary strict identity application evaluates that argument. No closure/no-halt guarantee holds: `one-constant` and `one-call` above are classified and guard PASS.
- **Two arguments with a nonvariable first argument:** ordinary application evaluates and applies the first result to the second. No guarantee holds: `two-nonbinder` above is classified and guard PASS.
- **Three or more arguments:** ordinary successive application can execute a halting body. `three` above is classified and guard PASS. For any greater arity, add parameter lambdas to its first argument and corresponding unit arguments; the same reduction reaches `THalt 5`.

Locations do not change these evaluation rules. Authentic tree inspection confirms CABOL `perform_until_test.cabol`: **1 classified binding**; CardaLog FC03: **2 classified fix nodes, 1 classified binding**; Cps_builder genuine loop: **1 classified binding**. All three guards PASS.

**Original r4g probes rerun against HEAD.** `buildprobe.py` and `runprobe.py` exited 0. The copied probe changes only the obsolete immediate-halt positive's name/expected verdict to REFUSE. Every listed verdict is identical before and after sweeping, with `shared=0`:

| Probe | HEAD verdict |
|---|---|
| Old cell / immediate conditional halt | REFUSE |
| `genuine-wrapped-head-1`, `-2`, `-3` | PASS each |
| `nonfix-halt-1`, `-2`, `-3` | REFUSE each |
| `nonfix-conditional-halt-1`, `-2`, `-3` | REFUSE each |
| `wrong-var-1`, `-2`, `-3` | REFUSE each |
| `halting-arg-1`, `-2`, `-3` | REFUSE each |
| `nonclosure-fix-1`, `-2`, `-3` | REFUSE each |
| Wrapped fix/lambda/binder halting spine | REFUSE |
| Cps_builder genuine / non-fix | PASS / REFUSE |
| Original `fake-fix-dead-tail` | REFUSE |
| Original fake-fix backend O1 / O3 | REFUSE / REFUSE |
| Raw FC03 / CABOL frontend loop | PASS / PASS |

The original fake-fix's unguarded codegen file still evaluates to 7; it is not an accepted backend artifact. The original B1 witness is closed; the residual cases above prevent accepting the broader guarantee.

**N1 closed.** `test/cps/test_located_cps.ml:1093` now constructs `TApp(TLocated(..., TVar "lv"), [])`. Negative heads are wrapped too. Lines 1133 and 1145 test unwrapped and head-wrapped immediately-halting fake fixes. The positive uses a genuine deferred parameter lambda. No remaining NONBLOCKING finding.

**Requested regression evidence passed.** `checks.py tests`: FC03 **13/13**, located CPS **43/43**, PC-03 installed API **3/3**, exit 0. `checks.py survey`: **20 CABOL programs plus 3 CardaLog, 3 PasCard, 2 AdaBasic and 2 Karda**, each at O1/default, **60/60 byte-identical to frozen r10 `l42-6e73ac5fc`**, with equal fixed-pluc Flat sizes. `sample.json` and `survey.jsonl` record every source and hash. This is the requested sample, not a whole-corpus equivalence claim.

Commands, with T as supplied, W the worktree, and R=`T/codex/eq/contshare-probes/r5g`:

```sh
"$T/bin/heavy.sh" r5g-build-probe direnv exec "$W" timeout 240 python3 "$R/buildprobe.py"
"$T/bin/heavy.sh" r5g-guard direnv exec "$W" timeout 180 python3 "$R/runprobe.py"
"$T/bin/heavy.sh" r5g-tests direnv exec "$W" timeout 600 python3 "$R/checks.py" tests
"$T/bin/heavy.sh" r5g-survey direnv exec "$W" timeout 1200 python3 "$R/checks.py" survey
"$T/bin/heavy.sh" r5g-shape-frontends direnv exec "$W" timeout 300 python3 "$R/shape_probe.py"
```

All final commands exited 0. The shape probe copies HEAD's exact guard source solely to expose its private classifier; guard/backend calls use installed libraries. All five frozen HEAD executables match worktree build MD5s (`integrity.json`); both reviewed files match commit 77574b561. Only the specified fixed pluc was used. The repository remains clean and unchanged. No background processes remain.
