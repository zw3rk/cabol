# QR-cabol lane review — gap-closure 2026-10-03 (route landing)

reviewer: GLM-5.3 (gap-closure qr lane review, fresh context)
verdict: **ACCEPT** (4 findings, all minor/informational; none blocking)
worktree: `cabol-qr-cabol-gap01`, branch `family/qr-cabol-gap01`
range reviewed: `b85d086497d7e8ffbf37ca317742a0293412c81f..HEAD` (7 commits, first lane
commit's parent = the declared base `b85d08649`)

The lane's mission (WO-QR-cabol, success criterion CHANGED by controller ruling):
make the base `parse` route accept the locked FC01 surface per-form-additively, with
fixture bytes pinned, FC00–FC07 outcomes unchanged, non-locked rejections still
rejecting located, and the sweep showing IMPROVE (not REGRESS). Every load-bearing
claim in the author's report was re-verified independently; the two claims I could
not fully verify are listed as such below.

## Findings

1. **[minor — report accuracy]** Residual-class misattribution in report §3. The
   report claims the 24 still-rejecting corpus rows break down as "3 × MOVE
   9223372036854775807 (2^63−1 literal)". Independent recount: only CU-130 contains
   that literal; CU-160 rejects on a late nested-IF/`END CONTRACT` structure
   (`CU-160…cabol:305:10` syntax error) and CU-230 on nested `FUNCTION` composition
   (`CU-230…cabol:320:28`) — neither contains the literal (grep over all `.cabol`
   artifacts returns only CU-130). The headline numbers (24 residual, 130 clean,
   zero regressions) are correct and were re-derived; only two rows' error-class
   labels are wrong. Not a hidden limitation — the rows are disclosed as residual
   with "none LOCK-pinned spellings", which I confirmed at both error sites
   (`examples/corpus-idiomatic/cardano-2026-08-29/CU-160-…/CU-160-….cabol:296-305`,
   `CU-230-…/CU-230-….cabol:315-321`).
2. **[minor — grammar hygiene]** `src/parser/parser.mly:1828-1857`: the lane's
   reorder of `blaster_integer_comparison` left duplicate productions (`IS
   LESS_THAN { LessThan }` twice at 1829-1830, `IS GREATER_THAN { GreaterThan }`
   twice at 1833-1834) and a copy of the `or_equal_to` design comment misplaced
   inside that rule (1840-1846, duplicating the one at 1851-1857 that actually
   precedes `or_equal_to:`). No semantic effect (identical RHS and actions; menhir
   merges identical items), but it is dead weight and the stray comment suggests
   the OR-tail word form was once intended for the theorem-context rule too — it
   was only added to `comparison_op` (2683, 2690), so `IS GREATER THAN OR EQUAL
   TO` inside blaster theorem comparisons still rejects. The report does not claim
   otherwise.
3. **[minor — liveness, disclosed in code]** `src/parser/parser.mly:148-160`
   (`qr_source_levels : (data_description, int) Hashtbl.t`): entries are added per
   integer-spelled data entry and never removed; across many parses in one process
   (LSP) the table grows, holding unreachable AST records. The code comment
   discloses exactly this ("stale keys are unreachable garbage, not state
   leaks"); writes are guarded by `Parse.parse_mutex` (`src/parser/parse.ml:40`),
   so there is no concurrency issue. Benign for the CLI route.
4. **[informational — not verified by me]** FC00–FC07 outcomes at the **base**
   commit were not re-run by this review (the base worktree I built for canaries
   was used for corpus/probe comparisons and removed before I thought to run the
   eight). Verified at HEAD: exit 0 ×8. The report's "×8 before and after" claim
   is consistent with all other additive evidence but was not independently
   reproduced at base. Likewise `make test-golden-uplc` / `make compile-examples`
   were not run by this review (report §3/§7 discloses not-run with rationale).

No blocking findings. Specifically checked for and **not found**: silent fallbacks
on malformed data (every new spelling either maps to a pinned carrier, is
spell-checked with `expect_keyword` → PARSE-001, or fails closed at CPS); weakened
existing tests (no existing test file is touched — the diff adds
`test/test_qr_route_landing.ml` and one additive `test/dune` stanza only);
blanket mode flags (none — every acceptance is a spelling-gated production or the
two-character `*>` lexer digraph); attribution trailers; pushed state.

## Checks run (all by this review, in the lane worktree unless noted)

**A. Law compliance**

- `git diff --name-only b85d08649..HEAD` and the per-commit union via
  `git log --name-only`: exactly `src/parser/{lexer.mll,parser.mly}`,
  `src/cps/{transform.ml,transform_validate.ml,transform_validate.mli}`,
  `test/test_qr_route_landing.ml`, `test/dune`, and the report — all inside
  WO-ACL ∪ amendment `dwfq-2d399863-1`. No ledger, corpus, `test/family/`, or
  `flake.nix` path touched.
- Amendment verified controller-side: `git -C <worktree> show
  integration/corpus-idiomatic-translation-20260917:lode/…/work-orders/WO-QR-cabol.md`
  contains the amendment text (src/parser + minimal src/cps/src/validation +
  root-level test files + report). The worktree's own WO copy predates it (no QR
  WOs in the worktree dir), as the review instructions note. The report's §0
  citation of `work-orders/gen-w2.py:45-47` matches the file verbatim
  ("there is no src/cabol/ — the cabol surface lives in src/cps (+ src/parser for
  new spellings) with root-level test files"). `src/validation/` untouched.
- Fixture pins: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (cabol),
  `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` — byte-identical to the
  integration-branch blobs (`git show integration/…:<path> | shasum`), and the
  cabol digest equals the style-guide pin quoted in report §4.
- Route exits (CHANGED criterion — run myself):
  `dune exec cabol -- parse …claim.cabol` → **exit 0** (designed flip);
  pascard/adabasic parse → exit 1; karda/cardalog check → exit 1, each with its
  located diagnostic (e.g. `…claim.pascard:2:5: error: [PASC-E2001] …`).
- Trailers: `git log b85d08649..HEAD --format="%h %B" | grep -i
  "co-authored\|generated-by\|assisted-by"` → no matches. Push: `git branch -vv`
  shows no upstream for `family/qr-cabol-gap01`.

**B. CHANGED success criterion (per-form, additive)**

- Per-form gating: read the full parser/lexer diff — every acceptance is a new
  production gated on the exact spelling (`record_tag_clause`, `tag_and_optional_clause`
  with `expect_keyword "TAG"/"OPTIONAL"`, `OCCURS id` with `expect_keyword
  "DYNAMIC"`, typed-usage map entries, `data_entry_name: TIME_RANGE|TX_INPUT`,
  `PROCEDURE DIVISION USING`, the OMITTED condition productions with
  `expect_keyword "OMITTED"`, the qualified VALIDATE forms with
  `qr_expect_subject` checking TX-INFO/SCRIPT-CONTEXT, the `or_equal_to` option)
  or the `"*>"` digraph lexed before bare `'*'`. No mode flag/env var/global
  switch anywhere in the diff.
- Additivity, empirically at base: built the base commit `b85d08649` in a
  detached temp worktree (`git worktree add --detach /tmp/qr-base-check
  b85d08649`) and ran probes via `dune exec cabol -- parse`:
  `*>` inline tail, `02/03/04` integer levels (m1), `OCCURS FAST` (m2), `IS NOT
  GONE` (m3), `IS GREATER THAN OR EQUAL TO` (c2) — **all exit 1 at base**,
  exit 0 (or located rejection where designed) at HEAD; old form `X IS EQUAL TO
  Y` (c1) exit 0 at base and HEAD. `>` is a real token (`lexer.mll:238
  GREATER_THAN`), but the token pair MULTIPLY+GREATER_THAN was never parseable
  (no operand can start with `>`), so the `*>` digraph only converts rejections
  into comments — confirmed by the base canary.
- FC00–FC07 at HEAD: `dune exec cabol -- parse
  examples/family/contracts/FC0*/cabol/ref.cabol` → exit 0 ×8 (FC00
  FAMILY-ALWAYS-ACCEPT … FC07 GIFT-SIMPLE).
- Corpus: all 154 `.cabol` rows' VERIFICATION.md record exit 1
  (`parse-rejected-route-prelock`; script-scanned) — there are no
  currently-clean cabol rows, so the invariant reduces to "flips only toward
  IMPROVE", which holds: independent recount with
  `_build/install/default/bin/cabol parse` over all 154 rows → **130 exit 0 /
  24 exit 1**, matching the report; WO gate `python3
  scripts/test/family/route_sweep.py --langs cabol` → exit 0,
  `sweep: 154 rows HOLD 24 IMPROVE 130 REGRESS 0`. Base canaries for four of the
  24 residuals (CU-011, CU-130, CU-160, CU-230) → exit 1 at base too.
- Malformed spot-checks (three, through the real route): m1 mixed level family →
  `[PARSE-041] …m1.cabol:11:19`; m2 `OCCURS FAST` → `[PARSE-001] …:9:32`; m3
  `IS NOT GONE` → `[PARSE-001] …:11:36`; plus `X IS SOMETHING` → `[PARSE-001]`
  at the word. All coded, file:line:col located.

**C. Implementation correctness**

- Full diff read. Lowerings match the report's semantics table:
  - `validate-time-at-or-after` (`src/cps/transform.ml:4053-4057` registry;
    `src/cps/transform_validate.ml:630-725` fence): LowerBound arm, tag-gated on
    Finite (`P.Interval.Extended.finite_tag`), closure-boolean-aware effective
    endpoint (`bound_effective_endpoint … dir:1`), comparison `PLte [bound_ref;
    eff]` = bound ≤ effective start (inclusive, CBL-27), NegInf/PosInf →
    `TError "Transaction not valid yet"` (fail-closed), non-integer bound
    operands refused at compile time with a located message, CALL arity enforced
    in the registry (`exactly one USING bound … no RETURNING`).
  - OMITTED → `CondIdentifier ("OMITTED", x)` / `CondNot …`
    (`parser.mly:2640-2671`): fails closed at CPS — `UndefinedCondition` exists
    and is raised on unknown condition names (`src/cps/transform_expr.ml:2154,
    2166, 2217`); test-pinned via `Cabol_cps.Transform_error.Error`.
  - Level desugar guard `qr_check_level_shape` (`parser.mly:255-303`): parent
    equality between source-integer and mapped-ADT orderings; fires as PARSE-041
    on mixed families (probe m1 at the offending entry, 10 corpus rows) and
    preserves nesting otherwise (test `integer levels nest faithfully`).
  - `*>` digraph only (`lexer.mll:158-168`); bare `*` after tokens stays
    MULTIPLY (test `bare star still multiplies` + base canary).
- Grammar conflicts: the re-audited header's counts are real —
  `_build/default/src/parser/parser.conflicts` contains exactly 10 shift/reduce
  conflict states and 8 reduce/reduce conflict states, matching the header
  ("10 s/r states … 8 r/r states").
- No silent fallbacks, no swallowed errors, no weakened existing tests (no
  existing test file touched; `git diff b85d08649..HEAD -- test/` shows only the
  new file and the additive stanza).

**D. Test quality and runs**

- `test/test_qr_route_landing.ml` (798 lines, 24 cases) is value-level: AST
  carrier assertions (`Blockchain PKH`, `Blockchain Timestamp`, `Data`,
  `OctetVector`, `Comp5`, `occurs = None`, faithful 02/03/04 nesting, OMITTED
  desugar shape, at-or-after CALL desugar with qualified bound), the inclusive
  fence through parse→CPS→UPLC codegen, the OMITTED compile-time fail-closed
  assertion, the locked fixture via `Parse.parse_and_validate_file` with
  identity assertions, and 8 located-diagnostic cases asserting code+line+col.
  Goldens: the WO does not require new goldens for this lane (no existing
  lowering changed; report discloses the not-run with rationale — finding 4).
- Commands run (serialized, `DUNE_CACHE=enabled direnv exec .`):
  - `dune build -j 1` → exit 0.
  - `dune build -j 1 test/test_qr_route_landing.exe && dune exec -j 1
    test/test_qr_route_landing.exe` → `Ran: 24 tests in: 0.12 seconds. OK`
    (also re-run from the stanza build dir
    `_build/default/test/` to exercise the fixture upward-walker: OK).
  - Adjacent substrate suites beyond the new file (parser/condition/CPS
    scope): `test_features` 26 OK, `test_negative` 68 OK, `test_error_ranges`
    3 OK, `test_validation` 21 OK, `test_pic_parsing` exit 0, `test_call_cps`
    178 OK — all exit 0.
  - `dune exec -j 1 test/reg_C07_lexer_columns.exe` standalone → 1 failure
    (`FIX3: preprocessed PARSE-038 points at OCCURS — expected: 9 but got: 1`);
    **reproduced identically at the base commit** in the detached base worktree
    (same failure, 1/17) — pre-existing and order/cache-dependent exactly as
    report §6.5 discloses; absent from `base-test-failures.txt` (13 recorded
    signatures on an earlier tree), matching the report's accounting.
  - The full-repo `dune test -j 1` was NOT run by this review (controller's
    merge gate, per review instructions).

## Report honesty

`QRcabol-REPORT.md` is present, complete (all seven COMMON-LAWS sections), and
every limitation it admits was found true in the diff and tests (OMITTED
compile-fail-closed, dropped TAG/OPTIONAL carriers, OCCURS DYNAMIC → no fixed
bound, PARSE-041 guard rejecting ~13% of artifacts, the 24-row residual with
pre-existing classes, the C07 order-dependence, the not-run golden targets).
The one inaccuracy found is the two-row class misattribution (finding 1); no
hidden limitation was found. The commit list's final entry hash (`2bfccf675`)
differs from the actual report commit (`be52f44cf`) because the report was
amended after being written — the file set is unchanged; trivial.

## Verdict

**ACCEPT.** The route lands the locked surface per-form-additively with the
fixture bytes pinned, the designed flip verified end-to-end (fixture exit 0,
sweep IMPROVE 130 / REGRESS 0, FC×8 green, corpus and base canaries clean), the
fail-closed postures are real and test-pinned, and the report is honest. The
four findings above are minor accuracy/hygiene items the controller may note
for the register or a later hygiene pass; none blocks merge.
