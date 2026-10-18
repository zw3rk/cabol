verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Author of fixes: muse. Narrow round 2 at
`1e9922429b190a25db742faf393218d637ba0511`, branch
`family/cost-exp/karda-decode-reuse`. The checkout began clean.

**Findings**

No blocking findings in the requested scope. Round-1 F1 is addressed: both
programs retain one explicit `Maybe tag == Nothing` rejection on the shared
wrapper, executed by all four projecting arms. The duplicate envelope is
removed, baseline verdicts/rejection kinds are preserved, and all four changed
cost rows improve in both CPU and memory. Cancel's CPU regression is gone.

The backend delta against `79ffbf847` is **comments only**, in the documentation
of `with_redeemer_field_in_context` in its `.ml` and `.mli`. Removing precisely
that documentation block from each revision makes the remaining files equal.
The PasCard helper body is unchanged. The previously reviewed checked backend
helpers are dependencies of this review, not reopened review scope.

**What I checked**

Reviewed exactly `git diff 79ffbf847 1e9922429 -- src test`: Karda's
`constr_dispatch.ml`, the new `test_fc05_datum_envelope.ml`, its registration in
`test/karda/dune`, and the two backend comments. `git diff --check` passed.
Used the supplied installed compilers to compile sample programs; ran no dune,
lake, build, commit, push, or product-code mutation.

1. **Retained predicate and selected fields.**
   `src/karda/constr_dispatch.ml:233` projects through the shared datum;
   `:263` preserves arm-local field binding, and `:286` places the arms inside
   the checked envelope/context composition. Parsed the freshly emitted UPLC
   for FC05 and FC06. Each has one shared Maybe pair, one shared datum pair,
   exactly one bare-variable comparison with `Nothing=1`, and one comparison
   with `Just=0` on the identical tag variable. The Nothing comparison's true
   branch is `(delay (error))`. There is no legacy `datum_shape_maybe_pair`.
   Runtime markers confirm the Nothing comparison executes once on Claim and
   Cancel in FC05 and Claim and Refund in FC06.

   The selected datum projections and order remain FC05 Claim `[0,2,3]`,
   Cancel `[1]`; FC06 Claim `[1,2]`, Refund `[0,3]`. The 16 independent
   datum-field kind mutations retain baseline outcomes. Every unread-field
   mutation still accepts its selected arm: FC05 Claim field 1; Cancel fields
   0/2/3; FC06 Claim fields 0/3; Refund fields 1/2. No new kind check on an
   unread field was found.

2. **Envelope order and no repeated validation.**
   Inspected the emitted conditional structure and ran 28 instrumented
   probe-copy executions with the fixed evaluator. Instrumentation wraps the
   original expressions in trace/force/delay markers; it changes no checks or
   operands. All `unConstrData` applications are marked, together with the
   purpose predicate, envelope bindings/checks, TxInfo bindings, and dispatch.
   All four accepting paths execute this sequence:

   ```text
   Spending purpose predicate
   -> shared Maybe decode, Just comparison, Nothing comparison, exact arity
   -> shared datum decode, constructor-tag comparison, exact arity
   -> context/TxInfo decode
   -> redeemer dispatch
   -> selected arm's field reads/business logic
   ```

   Each listed envelope binding/check executes exactly once. The separate
   `guard_spending_datum_constr` call and old guard bindings are absent.
   The 24 early-rejection probes cover wrong datum tag, integer datum,
   datum/TxInfo and datum/redeemer combinations, and wrong purpose with bad
   TxInfo, for every arm seed. None reaches a TxInfo decode or dispatch.
   Their verdicts/kinds match the corresponding uninstrumented baseline rows.
   Wrong datum tag rejects by explicit check; integer datum retains the
   baseline evaluator fault. Trace-copy budgets are not used as product costs.

3. **Full round-1 differential table rerun.**
   Compiled both candidate ports through the built public Karda CLI at the
   default level, then reran the original probe generator with only the
   candidate artifact directory changed. Result: **352 rows, 704 evaluations,
   zero verdict flips, zero rejection-kind differences, zero experiment
   errors**. This includes 144 probes pairing datum mutations with invalid
   TxInfo or redeemer values. All four controls accept. Baseline UPLC is the
   supplied run-1 baseline (`b8c0dec22`) artifact pair, whose hashes match the
   round-1 dossier.

4. **Fresh uninstrumented execution costs.**
   Fixed-pluc measurements reproduce all author figures:

   | Program / arm | Baseline CPU | Candidate CPU | Baseline memory | Candidate memory |
   |---|---:|---:|---:|---:|
   | FC05 Cancel | 21,493,536 | 19,758,882 | 61,303 | 58,123 |
   | FC05 Claim | 54,063,123 | 48,026,397 | 158,838 | 145,694 |
   | FC06 Claim | 25,270,668 | 20,925,585 | 69,105 | 60,015 |
   | FC06 Refund | 35,624,168 | 31,738,478 | 100,423 | 92,261 |

   Every changed cost row improves in both metrics. In addition, none of the
   **33 accepting rows** in the differential probe table increases CPU or
   memory. Rejecting rows are checked for verdict/kind; this evaluator emits
   no budgets for them, so no rejecting-path budget monotonicity is claimed.

5. **Other-language byte identity.**
   Compiled all **51 non-gap, non-Karda manifest programs** twice at the
   default optimization level, using current installed compilers and the
   supplied clean `79ffbf847` installed compilers. All 102 compiles succeeded;
   every UPLC pair is byte-identical: CABOL 10, AdaBasic 12, PasCard 14,
   CardaLog 15. The manifest's recorded gaps remain excluded.

   Source search finds the only other-language
   `with_redeemer_field_in_context` caller in
   `src/pascard/family_fc_residual.ml:244`, inside the FC06 lowering reached by
   `fc06-pascard-port`, which is included. AdaBasic and CardaLog have no
   callers of that helper. A same-session gpt-6.1-sol child performed this
   isolated artifact check; I inspected its command records and independently
   reread and byte-compared all 51 output pairs.

6. **The added test is discriminating.**
   Ran the already-built `test_fc05_datum_envelope.exe` sequentially: **2 tests
   passed**. Its PATH entry is a probe-local wrapper that execs the required
   evaluator by its full store path; temp files and OUnit logs stay in probes.

   Also interpreted the exact `contains`, `encode_token`, `bare_var_equals`,
   and `test_shared_nothing_prefix` implementations from the new source, with
   only `port_uplc` replaced by a file reader. No compiler/library rebuild was
   involved. The unchanged assertion passes on the fresh candidate and fails
   on both the saved round-1 UPLC and an equivalent candidate mutation that
   changes only the shared comparison's integer literal from `Nothing=1` to
   `2`. Both failures are the intended assertion:
   `f1/envelope keeps one Nothing test on the shared tag: found 0`.
   `763323774` is the round-1 review commit above `20668fed0`; their `src test`
   diff is empty. The saved artifact is the round-1 behavior reviewed there.
   The automated test covers FC05; FC06 is covered by the fresh review probes
   and emitted-code/runtime checks above.

Evidence and reproduction:

`ROOT=/Users/angerman/Projects/zw3rk/cabol-costexp-karda`.
`T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`.
`P=$T/codex/eq/costexp-karda-r2-probes`.

```sh
python3 -B "$P/compile_candidate.py"
python3 -B "$P/probe.py"
python3 -B "$P/static_audit.py"
python3 -B "$P/order_audit.py"
python3 -B "$P/mutation_probe.py"
python3 -B "$P/other-languages/compare.py"
git diff --check 79ffbf847 1e9922429 -- src test
# Built test, run with P as cwd:
cd "$P"
PATH="$P/bin:$PATH" TMPDIR="$P/test-tmp" \
  "$ROOT/_build/default/test/karda/test_fc05_datum_envelope.exe" -runner sequential
```

All final commands above exited 0. The interpreted negative assertions exit 2
as expected, recorded by the successful mutation-probe driver. The exploratory
trace harness was corrected to remove its own trace lines before applying the
strict production classifier and to compare negative kinds with baseline
rather than assuming every malformed datum rejects by explicit check.

Only evaluator used:
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, invoked by full
path, including through the built-test wrapper. No alternate evaluator or
cost tracer was used. Probe evaluations have a 20-second subprocess bound;
compiles have a 180-second bound; the built test has a 120-second outer bound.

`compile.json` records candidate compiler argv, diagnostics and artifact
hashes. `results.json`/`results.tsv` retain all arguments, raw evaluator output,
return codes, verdicts, kinds and costs. `static-audit.json` records the
backend comment-only equality, emitted predicates/binders and binary hashes.
`order-audit.json`, `order_audit.py` and `*.marked.uplc` retain the runtime
instrumentation, exact argv and raw marker output. `built-test.json` and
`mutation-test.json` preserve the test runs. `other-languages/comparison.json`
and `caller-coverage.json` preserve the byte-comparison commands and caller
coverage. All new probes are under P.

| Artifact | Baseline SHA256 | Fresh candidate SHA256 |
|---|---|---|
| fc05-karda-port.uplc | `6b0f488fce2e3f5e934a932fa1141fba92e51b73eee141cf5d6e8515445552d2` | `971540a63c359ba2f55a86e66e85c9b573890a24fad096ab1a5df479dada5703` |
| fc06-karda-port.uplc | `8d94cc0a2969850de46034d19775908f4b0278e4c0e46d089797e54d84a87d03` | `e3e61d9cce1da2f1b9c395b55e36b425e3569468a7cb329168021cc76d4f8fb1` |

Limits: this is the requested narrow review using supplied builds, not a
rebuild, full-suite qualification, or universal equivalence proof. Writes are
limited to this dossier and new probe files; no commit was made.
