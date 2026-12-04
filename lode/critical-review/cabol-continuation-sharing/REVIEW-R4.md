# REVISE — HEAD 6e73ac5fc — Reviewer: gpt-6.1-sol

Focused round 4, lane 42. Reviewed 639e786b7, 4bf057deb and 6e73ac5fc; excluded merge 9b675f861. One blocking finding remains.

**BLOCKING B1 — The newly accepted located-head case can erase a halt.** `src/cps/transform_perform.ml:294`, interacting with `loop_self_of` at line 280 and the exemption at lines 1110–1115.

`loop_self_of` recognizes `fix (lambda self. anything)` without establishing that evaluating the fix application produces a closure. Consequently, this concrete CPS shape now passes:

```ocaml
TLet ("lv",
  TApp (TValue (VBuiltin "fix"),
    [TApp (TValue (VBuiltin "lambda"),
      [TVar "self"; THalt (TValue (VInt 5))])]),
  TLetCont ("k", [],
    TApp (TLocated (loc, TVar "lv"), [TValue VUnit]),
    THalt (TValue (VInt 7))))
```

The probe constructs the located binding, application and continuation with the real `Cabol_backend.Cps_builder`, using the same raw fix/lambda construction pattern as FC03. Strict fix evaluation executes `THalt 5` at binding time; this is not a deferred loop kernel. Nevertheless, the guard exempts the binding and permits the following halt to return 7. The continuation need not be invoked for the exemption to apply.

Reproduce using T from the request, W as the worktree, and R=`T/codex/eq/contshare-probes/r4g`:

```sh
"$T/bin/heavy.sh" r4g-build-probe direnv exec "$W" timeout 240 python3 "$R/buildprobe.py"
"$T/bin/heavy.sh" r4g-guard direnv exec "$W" timeout 180 python3 "$R/runprobe.py"
```

Relevant output:

```text
fake-fix-dead-tail HEAD=PASS r9=REFUSE after-sweep=PASS shared=0 semantic-same=true expected=REFUSE
fake-fix-may-halt=true unwrapped-r9=PASS
fake-fix-validator-errors=0
fake-fix-backend O1 ARTIFACT pre_opt_ok=true post_opt_ok=true
fake-fix-backend O3 ARTIFACT pre_opt_ok=true post_opt_ok=true
```

Both backend artifacts evaluate with the fixed pluc to `(program 1.1.0 (con integer 7))`, exit 0. Evidence: `probe.ml`, `guard.log`, `fake-fix-backend-{O1,O3}.uplc` and their `.eval` files in R. The probe runner is observational; its exit 0 does not mean its `UNEXPECTED` cases passed.

Provenance matters: the unwrapped analogue already passed r9. Round 10 newly admits the previously refused located form; it does not introduce the underlying permissive fix classifier. This is a direct-CPS/backend counterexample, not a demonstrated CABOL source-level miscompile or a sweep-created binding. It blocks the requested guarantee that every halt-erasing shape remains refused. Before granting the exemption, establish that the fix application returns a deferred closure, or reject unsupported fix shapes. Add this negative control while preserving genuine FC03 acceptance.

**NONBLOCKING N1 — The new regression cell does not exercise the changed head match.** `test/cps/test_located_cps.ml:1058`, also lines 1066 and 1076.

The cell constructs `TLocated (loc, TApp (TVar "lv", []))`; the application is wrapped, but its head is not. The old implementation already strips that outer wrapper. Independently running its positive shape against the r9 guard prints `shipped-cell-positive HEAD=PASS r9=PASS`. Use `TApp (TLocated (loc, TVar "lv"), ...)` or `Cps_builder.app sp (Cps_builder.var sp "lv") ...`, and wrap the negative-control heads too. Give the positive fixture an actual deferred parameter lambda; its current self-lambda body is immediately halting.

**Other guard probes:** genuine loop closures with one, two and three head-location wrappers pass HEAD and fail r9 as intended. Non-fix halting bindings, conditional halting bindings, different-variable heads, halting application arguments and a wrapped fix/lambda/binder spine remain refused before and after sweeping. The authentic CABOL `perform_until_test.cabol` frontend tree passes both guards. See `guard.log`.

**Requested verification passed:**

- `checks.py tests`, through heavy.sh/direnv with a 600-second bound: FC03 **13/13**, located CPS **43/43**, PC-03 installed API **3/3**; exit 0. OUnit ran sequentially with output/cache files disabled.
- `checks.py fc03-stats`, bound 180 seconds: FC03 **13/13**; **28** share counters, all **0**. The directly inspected raw FC03 tree is refused by r9, accepted by HEAD, and structurally unchanged by sweeping. This confirms the occurring FC03 failure predates the sweep's transformation.
- `checks.py survey`, bound 1200 seconds: **20 CABOL programs × O1/default = 40/40 byte-identical UPLC comparisons** against frozen r9. The sample includes eight loop/PERFORM fixtures. Against frozen MAIN c211ab6e1: CardaLog **3**, PasCard **3**, AdaBasic **2**, Karda **2** programs at both levels, **20/20 byte-identical**, equal fixed-pluc flat sizes, all HEAD sweep counters zero. Thus no larger sampled artifact. Exact sources, hashes and sizes are in `sample.json` and `survey.jsonl`. This is a spot-check, not a rerun of the full survey.
- `ocamlobjinfo` on installed HEAD versus frozen MAIN d15e64766 confirms Pascard `e436293ecdd957e73cdfe70bc7f48939` → `0733d996a7a39592aa9eaa488601bfe3`; Lower remains `77f7a63cb2e899029c2c8a7863181972`; Surface_bridge remains `24c801bb1e880035ed297c678475e207`. The three public `.mli` files are unchanged from that MAIN. The dependency change includes additive `Cabol_uplc__Flat_encode` and `Uplc_ast.node_count`; the imported UPLC CRCs move accordingly. The re-pin is justified. Evidence: `cmi-summary.txt` and `*-*.objinfo`.

All five frozen HEAD executables match the worktree-built executable MD5s (`exe-checks.json`). Only the specified pluc was used for flat encoding and evaluation. The repository remains clean and unchanged; all probe files are under R. No background processes remain.
