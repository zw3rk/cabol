# Lane 42 round 1 review: continuation sharing at loop exits

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user
decision. Worktree /Users/angerman/Projects/zw3rk/cabol-contshare, HEAD 753dd7a98,
diff 79544b4e3..HEAD. Exes: L41 287c5346..., HEADL 5b432914... (== the worktree
_build/default/src/cabol.exe), R13 for the matrix. pluc: the fixed
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. Probe dir:
.../codex/eq/contshare-probes/r1 (gen.py, gen2.py, run.sh, survey.sh, corpus.sh,
chain.sh; outputs under out/, survey/, corpus/, checks/).

## Verdict: REVISE

One BLOCKING defect: the sweep's alpha-equality test is not an equivalence, so
`replace_occurrences` rewrites a loop that is NOT a copy of the pattern into a
jump to the shared continuation; the loop then reads a parameter (the outer WS
item) where it read its own bound counter. Silent wrong value relative to L41
at -O 1 and at default. Everything else checked (effect order, prefix gate,
corpus values, 0 growth on 40 random programs, protected files, suites) is
clean.

## BLOCKING

### B1. `alpha_equal_terms` is one-directional: a free name in the pattern matches a bound name in the candidate

src/cps/transform_perform.ml:751-760 (`alpha_equal_terms`):

```ocaml
| TVar x, TVar y -> (
    match List.assoc_opt x pairs with
    | Some y' -> y' = y
    | None -> x = y)
```

`pairs` maps pattern binders to candidate binders. When `x` is free in the
pattern (`None`), the test accepts any `y` spelled like `x`, without checking
that `y` is also free in the candidate, i.e. not in the range of `pairs`. The
hash (`scan_subtrees`) distinguishes the two (free name vs de Bruijn depth), but
`replace_occurrences` (transform_perform.ml:898) is driven by `alpha_equal_terms`
alone over the whole body, so any such false positive is rewritten into
`TContApp (shared_k, free-vars-of-pattern)` by `share_after_at_top`
(transform_perform.ml:943). The `Some y' -> y' = y` branch has the symmetric gap
(it does not check that `y'` is the innermost binder of that name in the
candidate), so a candidate with nested same-named accumulator lambdas can also
match a pattern with distinct names.

The realistic trigger is loop lambdas: PERFORM VARYING binds the counter and
the accumulators by their WS spelling (`counter_var = lookup_var ctx varying`,
`mk_var acc`, transform_perform.ml ~1625/1716), so a loop over `I` and a loop
over `J` whose body reads WS `I` differ only in exactly this way.

Input (a80.cabol / a500.cabol from gen.py; FLAG is the datum field, WS `I`
VALUE 7, body = N x `ADD I TO N`):

```
EVALUATE FLAG
  WHEN 1     PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3  <N x ADD I TO N>  END-PERFORM
  WHEN 2     PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3  <same body>       END-PERFORM
  WHEN OTHER PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3  <same body>       END-PERFORM
END-EVALUATE.
GOBACK RETURNING N.
```

Expected for FLAG=3: I runs 1,2,3, N = 80*(1+2+3) = 480 (a80) / 3000 (a500).

Evidence (`./run.sh 1,2,3 a80.cabol a500.cabol`, out/probeA.log):

```
a80  L41   [O1]      flat=2575 sweeps=0 | flag=1: 1680 | flag=2: 1680 | flag=3: 480
a80  HEADL [O1]      flat=1351 sweeps=1 | flag=1: 1680 | flag=2: 1680 | flag=3: 1680   <-- WRONG
a80  L41   [default] flat=992  sweeps=0 | flag=3: 480
a80  HEADL [default] flat=992  sweeps=0 | flag=3: 480      (group 518 nodes < O3 floor 2400)
a500 L41   [default] flat=2633 | flag=1: 10500 | flag=2: 10500 | flag=3: 3000
a500 HEADL [default] flat=2233 sweeps=1 | flag=1: 10500 | flag=2: 10500 | flag=3: 10500 <-- WRONG
```

(cont-stats: `sweep occ=4 nodes=518 ... delta=-1026` at O1; `occ=4 nodes=3038`
at default. a500 at O1 is "Term nesting too deep" on both compilers,
pre-existing.)

Mechanism, from `cabol cps a80.cabol -O 1` (out/a80-HEADL-O1.cps): the shared
body is the J loop with `I` as a value parameter, and the WHEN OTHER loop over
`I` has been replaced by a jump to it:

```
letcont shared_k_662(I, N) =
let loop_169 = (builtin:fix (builtin:lambda self_170 (builtin:lambda J (builtin:lambda N ...
...
jump shared_k_662(7, 0)     (WHEN 1)
jump shared_k_662(7, 0)     (WHEN 2)
jump shared_k_662(7, 0)     (WHEN OTHER: was fix (lambda self (lambda I (lambda N ...))))
```

UPLC text (out/a80-HEADL-O1.uplc): `k_shared_k_8_3497` applied three times to
`(con integer 7)`.

Fix: make the pairing bijective and positional. For `TVar x, TVar y`, find the
index of the first pair whose fst is `x` and the index of the first pair whose
snd is `y`; equal iff both are absent and `x = y`, or both present and equal.
Apply the same rule to continuation names in `TContApp`/`TPrimApp` and to
`pairs_c`. Add a value cell for this shape (two J loops reading `I` plus one
`I` loop under one EVALUATE, long body) at -O 1 and default to reg_CBL42; it
fails on HEAD today and would have caught the defect. The existing nine value
cells all sit below both floors (the sweep never fires in a value cell; see N1).

## NONBLOCKING

### N1. reg_CBL42: no value cell exercises a share

test/reg_CBL42_continuation_sharing.ml: the nine `check_equal` cells are
value-level (real pluc, L41 vs HEAD, both levels; 10/10 OK with
CABOL_CBL42_L41 set), but every one is below the O1 floor (300) and the O3 floor
(2400), so `sweeps=0` on all of them and they only prove "no sharing happened ->
identical". The one cell where the sweep fires (`c42_sweep_fires`,
600-ADD tail) is compile-only and does not evaluate. The suite therefore
cannot detect a sharing defect. Add value cells on sweep-firing shapes at both
levels (the big tail at default; an ~80-statement variant at -O 1), including
the B1 shape.

### N2. CBL62 matrix `ibytes` lifts

test/reg_CBL62_operand_matrix.ml: `ibytes = true -> false` on the 10 SEARCH
cells with a lane-42 note; `ipin_o1`, `ipin_dflt`, `izero`, `ibase` unchanged;
the failure message now prints head/base sizes (strengthened). This is a pin
lift of byte identity vs R13 that the order allowed for value-identical
shrinks; not a weakened semantic assertion. Note the O1 shares behind these
lifts are produced by the same sweep as B1; re-verify after the fix.

## Checks

1. Soundness probes (item 1): B1 above. Shadowed/versioned WS names are safe
   by construction (each site passes `TVar v` resolved at its own position);
   the defect is only in the matcher. A second probe for the `Some y'` gap
   (gen3.py, nested loops with inner accumulator M vs N, outer {M,N}) did not
   trigger a false match at -O 1 (CPS dump: 2 jumps, the WHEN OTHER loop kept),
   so that branch is reported from the code only, not from evidence.
2. Effects / order (item 2): gen2.py probe B (b80 at -O 1, b500 at default,
   sweep fires on both): two J loops whose bodies end in `COMPUTE Q = N / Z`
   with Z from the datum, WHEN OTHER runs no loop.
   `./run.sh 1+0,1+2,3+0 b80.cabol b500.cabol` (out/probeB.log): L41 and HEADL
   identical on every cell: flag=1,Z=0 -> "Evaluation error: Division by zero";
   flag=1,Z=2 -> 2520 / 15750; flag=3,Z=0 -> 5 (shared body not run eagerly;
   division count unchanged). The hoisted binding is a `TLetCont` (lazy in CPS)
   and `Apply (Lambda (kvar, body'), cont_lambda)` in UPLC (argument is a lambda
   value), so no effect moves. `outer_cont_refs` blocks bodies with free
   continuation names; `free_cps_vars` turns free value names into parameters.
3. Codegen emit-once (item 3): the only producer of the prefix is
   `fresh_cont "shared"` = `fresh_var "shared_k"` -> `shared_k_<n>`
   (transform_utils.ml:191, transform_perform.ml:954); no other `fresh_cont`
   prefix in src/ starts with `shared`; user identifiers never become `TLetCont`
   binders (probe cprefix.cabol with WS `SHARED-K-1/2` and paragraph
   `SHARED-K-3`: `cabol cps` shows only `SHARED-K-1`, no `shared_k_` in UPLC,
   values 22 == L41 at both levels). The UPLC binder is `fresh_cps_name ("k_" ^ k)`
   (unique), call sites use `Var kvar`, so de Bruijn conversion by pluc is
   capture-free; identical values on every shared program checked here. Source
   map: occurrences keep their outer `TLocated`; the shared body carries sample1's
   locations (inherent to sharing); `scripts/test_example_sourcemaps.sh` result
   below.
4. Corpus (item 4): see "Corpus sample" and "Survey" below.
5. Tests (item 5): CBL42 10/10 OK (13.5 s, L41 provided). Golden, matrix (R13),
   table (R13), test_o3_optimizer_differential default, example sourcemaps:
   below. No assertion weakened in `git diff 79544b4e3..HEAD -- test/` other
   than the N2 byte-identity lifts; the two goldens (vaa_consumer,
   vaa_consumer_secp256k1) and the compliance_registry example are shrinks.
6. Protected files: `git diff 79544b4e3..HEAD -- 'src/midnight*' test/golden/midnight
   'examples/midnight*' '*.compact' test/family/locked_fc01
   test/golden/sourcemaps/evaluate_range_test | wc -c` = 0.

### Survey (40 random tracked .cabol, seed 4242, L41 vs HEADL, -O 1 and default, flat bytes)

grown 0, shrunk 4, same 66, 10 program-levels fail identically on both
compilers (rc 1 both: family-expose seed refusals). Shrinks: djed_pool O1
8403->4418, CU-146 O1 3511->2374, CU-175 default 13123->11321, CU-010 O1
7225->4188. (survey/survey.log, survey/sample40.txt)

### Corpus sample (CU-044, CU-132, compliance_registry, vaa_consumer, CU-213, CU-225, CU-181; both levels; three contexts)

All 14 program-levels: L41 and HEADL outcome identical on all three contexts
(standard datum `Constr 0 [I 0]`, datum `Constr 1 []`, redeemer `Constr 1 [I 1]`
with a 3-field datum); flat bytes HEADL <= L41 everywhere (corpus/corpus.log):

| program | level | L41 flat | HEADL flat | outcome (identical) |
|---|---|---|---|---|
| CU-044 | O1 | 113872 | 113872 | error term |
| CU-044 | default | 51232 | 10773 | error term |
| CU-132 | O1 | 707221 | 707221 | error term |
| CU-132 | default | 45179 | 9453 | error term |
| compliance_registry | O1 | 15665 | 2586 | headList: empty list |
| compliance_registry | default | 1714 | 1394 | headList: empty list |
| vaa_consumer | O1 | 43833 | 3830 | tailList: empty list |
| vaa_consumer | default | 23018 | 5015 | tailList: empty list |
| CU-213 | O1 | 17684 | 17684 | headList: empty list |
| CU-213 | default | 5455 | 4347 | headList: empty list |
| CU-225 | O1 | 22826 | 11410 | headList / error term (per context) |
| CU-225 | default | 10054 | 5828 | headList / error term (per context) |
| CU-181 | O1 | 47034 | 47034 | headList: empty list |
| CU-181 | default | 21741 | 14096 | headList: empty list |

Limit: with generic contexts these programs reject at their first checks, so
this is failure-kind identity, not an accept-path value; no author datums were
present under contshare/r1 or r2 (only .uplc/.flat artifacts). Accept-path
value identity is established by probes B (sweep fires, identical values) and
the matrix/table pins, and contradicted by probe A (B1).

### Suite results (HEAD-built exes, serialized)

All run through `direnv exec` on the worktree's own exes (cabol.exe md5 ==
HEADL), no dune build, one at a time (chain.sh, logs under checks/):

- reg_CBL42_continuation_sharing (CABOL_CBL42_L41 = L41): Ran 10, OK (13.5 s).
- scripts/check_golden_uplc.sh (make test-golden-uplc body): Failed 0,
  Skipped 18 (sourceless), rest PASS; no tracked file written.
- reg_CBL62_operand_matrix with CABOL_MATRIX_BASE=R13: Ran 3244, OK, 0 skips
  (254 s).
- reg_CBL62_table_field with CABOL_MATRIX_BASE=R13: Ran 70, OK.
- test_o3_optimizer_differential (default): seeds=200 divergences=0, Ran 4, OK.
- scripts/test_example_sourcemaps.sh: PASS (83 tracked UPLC/map pairs).
- No mutation tests (would need worktree edits). `git status --short` on the
  worktree unchanged by this review; no background processes left.

## Summary for the author

Fix `alpha_equal_terms` so the binder pairing is a bijection (both directions,
innermost-binder positions for value names, continuation names and
continuation parameters), add value cells where the sweep actually fires at
both levels (including the EVALUATE three-loop shape of B1), then rerun the
survey, the value checks and the N2 matrix cells. Byte results (0 growth on 40
random programs, shrinks only), effect order, the `shared_k_` gate, source maps
and the suites are otherwise in order.
