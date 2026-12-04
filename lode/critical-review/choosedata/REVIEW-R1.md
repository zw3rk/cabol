verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 1 of family/o3-choosedata-kind-test (93fe731d1..764387f18; author muse, one round; 764387f18 is a controller fix restoring four stale candidate siblings). Probes: scratchpad/takeover/codex/eq/choosedata-probes/r1/ (evaluators/counter.ml, semantics/r2_composed_{pair,list}.old.uplc).

Controller note (2026-10-25): the type-mismatch erasure itself predates the lane. At 93fe731d1, full O3 already turns `[(lam unused (con integer 9)) [equalsInteger <7-arg chooseData over (con integer 0), six constant bodies> (con integer 0)]]` and `[(lam unused (con integer 9)) [equalsInteger (con bytestring #) (con integer 0)]]` from a Type mismatch failure into (con integer 9): Builtin_domain.may_fail models only out-of-domain failures and assumes well-typed builtin arguments. The lane-specific defect is that R1 ignores the sixth lambda body, which changes the totality of a term base O3 keeps (probe: scratchpad/takeover/choosedata/ctl/tot/).

**REVISE.**

**BLOCKING — [optimize.ml:1606](/Users/angerman/Projects/zw3rk/cabol-choosedata/src/uplc/optimize.ml:1606): R1 ignores the sixth lambda body, causing a fault-to-success change through full O3.**

Concrete input:

```lisp
(program 1.1.0
 [(lam unused (con integer 9))
  [(builtin equalsInteger)
   [(force (builtin chooseData)) (con integer 0)
    (lam a (con integer 0)) (lam b (con integer 1))
    (lam c (con integer 2)) (lam d (con integer 3))
    (lam e (con integer 4)) (lam f (error))]
   (con integer 0)]])
```

R1 drops `(lam f (error))`. Later dead-binding cleanup erases the failing computation because the existing totality analysis treats `chooseData` as total.

Fixed-pluc results:

| Candidate | Result |
|---|---|
| Original | rc=6, `Type mismatch: Expected data constant` |
| Base O3 | Same failure |
| Current O3, pass disabled | Same failure |
| Current O3, pass enabled | **rc=0, `(con integer 9)`** |

The reference evaluator independently confirms Failure → Success(9); the validator accepts every version. Reproducer: `$TMPDIR/evaluators/counter.exe`, run through `direnv exec` with and without `CABOL_DEBUG_UPLC_DISABLE=choosedata`; evaluate its generated `counter-*.uplc` files using the fixed pluc. Require all **six** integer-constant bodies, as specified, and add this full-O3 regression.

**NONBLOCKING — [optimize.ml:5278](/Users/angerman/Projects/zw3rk/cabol-choosedata/src/uplc/optimize.ml:5278): whole O3 is not idempotent for newly typed pair/list consumers.** Concrete probes are `$TMPDIR/semantics/r2_composed_{pair,list}.old.uplc`. Running O3 twice preserves values but further reduces CPU/memory:

- Pair: `595683/2634 → 547683/2334`.
- List: `430475/2232 → 382475/1932`.

The base optimizer is idempotent on these inputs. The individual `choosedata` pass was idempotent.

Other checks passed: regression **22/22**; b05 **5/5**, PasCard **22/22**, Karda **26/26**; evaluator agreement across five kinds; attribution `d_cpu=0 d_mem=0` on three programs; 72 changed sourcemap candidates reproduce disabled==base UPLC bytes; 75 maps validate. Protected O1 fixtures equal base bytes. Repository remains clean.

Four `tiny`/`test_goto_def` map goldens contain unrelated path-only changes. Retained logs do not establish that every re-pinned suite ran after the final re-pin; the three requested suites now pass at HEAD.