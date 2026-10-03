# Lane review — M-L (cardalog integer mul/div/mod) — gap-closure W2

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ml-gap01`, branch
`family/ml-gap01`, diff range `ac04a625e..HEAD` (4 commits:
`aa261eb68` implementation, `ca65a7d8c` tests, `3dae2c9f4` OX-H11 digest
re-pin, `7e44f0d6e` lane report). Reviewed against
`work-orders/COMMON-LAWS.md` + `work-orders/WO-M-L.md`.

## Verdict: ACCEPT

No blocking findings, no law violations, no hidden limitations. Five minor
findings below (comment/report-accuracy residues; none change behavior, none
weaken a test). The controller may apply them as a trivial comment-only
follow-up or carry them into the merge note; they do not warrant a revise
round.

## Dimension A — law compliance (all checks run by this reviewer)

- **ACL**: `git diff --name-only ac04a625e..HEAD` contains ONLY
  `src/cardalog/*` (17 files), `test/cardalog/*` (5 files), and
  `lode/language-family/gap-closure-2026-10-03/lanes/ML-REPORT.md` — exactly
  WO-ACL ∪ the report path. No out-of-ACL path, no ACL amendments needed (the
  report correctly carries none), no ledger/corpus/`locked_fc01`/`flake.nix`
  file in the diff.
- **Fixture pins** (run myself, `shasum -a 256` at HEAD):
  `e04afa5e…e3c` (.cabol), `3a8ae2ce…96` (.pascard), `964b9604…9d` (.abas),
  `ad279f33…53` (.karda), `a806be07…f5` (.clog) — byte-identical to the
  report's before/after records (ML-REPORT.md §4); the diff range touches no
  `locked_fc01` file, so identity to base holds by construction.
- **Route rejections** (run myself, all exit 1, diagnostics byte-match
  HARNESS.md:69–74): cabol `10:36 … Unknown keyword '0'`; pascard `2:5
  [PASC-E2001]`; adabasic `2:1 [ABAS-E2101]`; karda `line 1, column 1:
  unexpected character`; cardalog `CLOG-LC2-E-PARSE …clog:1:33-1:33: invalid
  character '['`. See finding 3 for the report's inaccurate aside about the
  command form.
- **Commits**: 4 plain commit messages, no attribution trailers
  (`git log --format=full` inspected). **No push**: branch has no upstream;
  `git branch -r --contains HEAD` is empty.

## Dimension B — additive-only (verified, not assumed)

- The only grammar change is a new arm in `parse_goal`
  (src/cardalog/syntax.ml:774–776) firing on `Ident("mul"|"div"|"mod")` +
  `Left_paren` in goal position; everything else keeps its parse. Corpus
  grep: `mul(`/`div(`/`mod(` appear in **zero** `.clog` corpus artifacts
  outside `%` comments (only CU-023/CU-024/CU-131/CU-164/CU-210 comment
  mentions, several of which name this exact gap — e.g. CU-131 "whose mod
  arithmetic has no spelling"). The locked fixtures contain no such tokens.
  Pre-existing uses in `src/cardalog`, `test/cardalog`, `examples/family`,
  `test/family`: none (grep re-run by reviewer; only the lane's own new
  comment lines and unrelated Python `chmod(` hits).
- **Corpus spot-check** (5 cardalog units, `cardalog check` re-run in the
  worktree): CU-013 → exit 1 `CLOG-LC2-E-PARSE …:94:59 invalid character '['`;
  CU-027 → `:149:59`; CU-029 → `:42:59`; CU-131 → `:143:29`; CU-164 →
  `:101:11` — each byte-matching its unit's recorded VERIFICATION.md baseline.
  Route behavior unchanged.
- Reserved-name reservation (`CLOG-E2915`, src/cardalog/checked.ml:162–172)
  mirrors the accepted count/sum precedent (`CLOG-E2012`); it can only flip a
  program that declares its own `mul`/`div`/`mod` predicate, and none exists
  anywhere in the corpus, fixtures, tests, or examples. No positional
  renumbering anywhere in the diff; `string_of_goal` adds a branch, existing
  renderings unchanged (round-trip covered by the new suite).

## Dimension C — implementation correctness

- **Sign semantics verified empirically**, not from the comments: compiled
  Zarith probe (`Z.div`/`Z.rem` over all four sign quadrants) →
  `Z.div(-7,2)=-3` (truncation, NOT floor), `Z.rem(-7,2)=-1`,
  `Z.div(7,-2)=-3`, `Z.rem(7,-2)=1`, and `a = b·q + r` holds in every
  quadrant — exactly the report's §2 tables and the test-pinned values.
  Runtime lowering `Z.mul/Z.div/Z.rem` at src/cardalog/reference_runtime.ml:564–568.
- **Fail-closed div/mod-by-zero, both halves**: literal-zero divisor refused
  at check time (`CLOG-E2913`/`E2914`, checked.ml:824–841, re-checked
  defensively in planner.ml:633–649); runtime zero divisor (fact-bound)
  errors the whole execution `CLOG-E2918` located at the divisor span
  (reference_runtime.ml:551–564) — never a default, never a silent clause
  failure. Both paths test-pinned.
- **Located diagnostics are exact**: I recomputed the pinned columns by hand —
  `div(10, 0, Q)` on `quotient(Q) :- …` → 4:24 ✓; `mod(10, 0, R)` on
  `remainder(R) :- …` → 4:25 ✓; `not div` → 4:16 ✓; unbound `Q` in `mul(P, Q,
  X)` → 6:32 ✓; non-fresh second `P` → 4:37 ✓. Checked by OUnit equality, not
  construction.
- **No silent fallbacks found**: `check_arithmetic` (checked.ml:785–876)
  enforces ground-before operands (E2911), fresh Integer variable result
  (E2912), no negation (E2910); the planner (planner.ml:602–701) and executor
  (reference_runtime.ml:506–576) deep-validate evidence agreement (E2917/
  E2919) before evaluating; the aggregate partition executes arithmetic with
  the same law (reference_aggregate.ml:687–732).
- **Test diffs are extensions only**: `git diff` on test files shows the new
  523-line suite, a mechanical `arithmetic = None` field init in
  test_checked.ml:248, a destructuring adjustment for the new `run_rules`
  triple in test_reference_executor.ml:1084,1124, and the OX-H11 digest
  re-pins — no assertion weakened or removed.

## Dimension D — test quality (run by this reviewer, serialized, shared cache)

- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/cardalog` →
  **exit 0**, zero FAILED/Error lines in the full log.
- `dune exec test/cardalog/test_arithmetic.exe` →
  `......................` / `Ran: 22 tests in: 0.13 seconds.` / `OK`.
- `dune exec test/cardalog/test_ox_h11_installed_client.exe` → `Ran: 2 tests
  in: 3.15 seconds.` / `OK` (the nine re-pinned digests verify against the
  actually-built interfaces through the test's own pipeline — a wrong re-pin
  would fail this).
- The 22 cases are value-level: concrete derived rows through the real
  `Syntax.parse → Checked → Planner → Reference_executor` pipeline (500×3=
  1500 consumed by `>=`, the ≥2000 reject path, both sign tables as concrete
  relations, sum→mul composition = 24, chained mul/div read-back 41), the
  div-zero law both halves, and located diagnostics — not structural smoke.
- The controller's separate full serialized suite was NOT run here (per the
  review charter); the report's five pre-existing out-of-ACL full-tree
  failures at base were spot-supported (`test/backend`/`test/pascard` contain
  zero `cabol.cardalog` references — grep) but not re-demonstrated at base by
  this reviewer.

## Numbered findings (all minor)

1. **UPLC builtin mislabel in code comments** — src/cardalog/syntax.mli:82,
   src/cardalog/checked.ml:804, src/cardalog/reference_runtime.ml:513,
   test/cardalog/test_arithmetic.ml:7,205 call the truncating pair "UPLC
   `divideInteger`". The repo's own UPLC reference contradicts this:
   src/backend/eval_reference.ml:221–223 documents (and :639 vs :643
   implements) `divideInteger` as floor (`Z.fdiv`) and `quotientInteger` as
   truncating (`Z.div`). The implemented `Z.div`/`Z.rem` semantics are the
   `quotientInteger`/`remainderInteger` pair — which the report's §2 table
   and the register proposal state correctly (even flagging the WO's own
   mislabel). Comment-only residue; a future residual-lowering author reading
   the comments could pick the floor builtin and diverge from the test-pinned
   sign tables. Fix: four comment lines.
2. **False "byte-identical" claim on the planner explain comment** —
   src/cardalog/planner.ml:762–763 says "every pre-M-L explain output stays
   byte-identical", but the limitation line is appended unconditionally
   (planner.ml:798–801, "Deferred" when no arithmetic is scheduled), and
   reference_executor.explain likewise adds its arithmetic line to every
   output (reference_executor.ml:789). Pre-M-L programs' explain text gains a
   "…mul/div/mod evaluation scheduling: Deferred" line. No test or golden pins
   explain bytes (suite green) and the aggregate/comparison lanes set the same
   precedent, so behavior is acceptable — the comment and the report §3
   sentence ("gains its certify line only when arithmetic is scheduled")
   overstate.
3. **Inaccurate operational claim in the report §4** — the report asserts the
   verbatim COMMON-LAWS form "`dune exec cabol -- parse …` … `dune` itself
   fails with 'Program … not found'". False: I ran the verbatim form and it
   invokes the binary and prints the real `[CABOL-SYNTAX-ERROR] … 10:36 …
   Unknown keyword '0'`, exit 1 (likely the author's shell-quoting artifact,
   which I reproduced and then eliminated). The recorded digests, exits, and
   diagnostics are nonetheless correct (verified against HARNESS.md).
4. **Imprecise additive-only phrasing in report §6.1** — "arity-2 or non-goal
   `mul` uses still parse as ordinary atoms": a goal-position arity-2
   `mul(2, 3)` no longer parses as an atom; it is now a located parse error
   naming the form (by design, test-pinned at test_arithmetic.ml:455–462).
   Non-goal uses are unaffected in parse and rejected at check (E2915). The
   operative evidence (zero pre-existing uses of the names) is true —
   re-verified by this reviewer.
5. **Register-proposal DON'T nits (controller paste-time tidy)** —
   `bad(Qty, F) :- mul(P, Qty, F).  % P unbound` leaves `Qty` unbound too
   (both are E2911); `ratio(X) :- ?- div(X, 2, Y).` embeds query syntax
   inside a clause body — the real E2916 shape is a top-level
   `?- div(X, 2, Y).` (as tested). Worth fixing when applying; not blocking.

## Report honesty judgement

The report is present and complete (all seven contract sections). It is
unusually honest: it corrects the work order's own `divideInteger` mislabel,
discloses the accepted-pending-route boundary, narrows (does not retire) the
gap-class claim, demonstrates the pre-existing full-tree failures at the
pristine base, flags the two defensive codes as not source-triggerable, and
discloses the temporary digest-probe scaffold. The three inaccuracies found
(findings 2–4) are overstatements in justification prose, not hidden
limitations — every material claim I could check against the tree, the
corpus, HARNESS.md, or execution came back true.
