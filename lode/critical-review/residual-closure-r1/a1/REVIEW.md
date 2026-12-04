verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

# Lane A1 review — adabasic ABAS-E2101 ×3 (block-construct residuals)

Range reviewed: c28eeb4ee044e34706779015c5a73eda0e7ca6da..HEAD (4 commits:
373a8407e, 37dd86236, 380469e77, 4ecd37622) in worktree
`/Users/angerman/Projects/zw3rk/cabol-a1-res01`, branch `family/a1-res01`.
All checks below were run by me, in this worktree, during this review.

## Verdict rationale

All three rows ended `accepted` by faithful re-expression in sanctioned
spellings, with the checker and grammar untouched (no `src/` or `test/`
change in the diff — the WO marks these rows artifact-only). Every
parser-code citation in the provenance notes and report was verified
against the actual source; every route, sweep, and gate claim was
re-run and reproduced exactly. No forced flip: each rewrite preserves
the contract's acceptance relation (CU-028 by exact negation, CU-132
and CU-212 by spelling-only renames), and each renamed name is an
artifact-owned stand-in-schema spelling, disclosed in-artifact, in
LIMITATIONS, and under the lane-keyed `## R1 A1 provenance` headings.

## Findings

1. **minor** — A1-REPORT.md:15 cites
   `src/adabasic/syntax_parser.ml:584-973` as the span where "SELECT CASE
   with identifier labels, block IF, WITH, MATCH, and FOR all parse";
   `parse_with` begins at syntax_parser.ml:974 and `parse_match` at :1038,
   slightly outside the cited span (parse_if :661 and parse_for :754 are
   inside). Cosmetic citation imprecision in a summary sentence; the
   substantive claim is independently verified (route exit 0 on SELECT
   CASE artifacts; `parse_literal` identifier arm at
   src/adabasic/syntax_expression_parser.ml:373-374).
2. **minor (observation, no action required)** — after the CU-132
   schema-note edit, the header comment's field list has a slightly
   awkward dangling continuation ("…no policy change); / ' Ref, Token,"
   at CU-132…abas:121-122). Comment cosmetics only; no effect on the
   route or the disclosure's accuracy.

No blocking findings.

## Checks run (commands and outcomes)

1. **Diff scope vs ACL** — `git -C … diff --name-only c28eeb4ee..HEAD`:
   exactly 11 files — the 3 lane artifacts (CU-028/CU-132/CU-212 .abas),
   their LIMITATIONS.md and VERIFICATION.md, A1-REPORT.md,
   A1-dispositions.json. Nothing under `src/`, `test/`,
   `corpus-idiomatic/` ledgers, register files, or fixtures. The 516
   accepted rows and all sibling-lane units are untouched. Worktree
   `git status --porcelain` clean.
2. **Attribution law** — `git log --format='%B'` over the range: no
   `Co-authored-by:`/attribution trailers (grep exit 1); author is the
   configured identity only.
3. **Routes on rewritten artifacts (dimension B)** —
   `DUNE_CACHE=enabled direnv exec . dune exec adabasic -- parse <artifact>`
   in the worktree: CU-028 exit 0 (`validator 1: PriceBet (purpose:
   SPENDING, body items: 2)`), CU-132 exit 0 (`OptionSpend`), CU-212
   exit 0 (`TwoPartyEscrow`).
4. **Baseline refusals (dimension B, before-state)** — base blobs via
   `git show c28eeb4ee:<path>` run through the same route: CU-028 exit 1
   `150:13: [ABAS-E2101] IF requires ELSE before END IF`; CU-132 exit 1
   `160:56: [ABAS-E2101] expected an identifier`; CU-212 exit 1
   `112:14: [ABAS-E2101] CASE expects an integer, boolean, or string
   literal` — matching the WO table and the report verbatim.
5. **Semantic fidelity (dimension B)** — full `git diff -- examples/`
   read: CU-028 replaces `IF Ctx.ValidityStart > BetState.Deadline THEN
   REJECT "deadline passed" END IF` with `REQUIRE Ctx.ValidityStart <=
   BetState.Deadline` (.abas:153) — the exact negation (both spellings
   fail exactly when ValidityStart > Deadline; boundary instant
   accepted by both; same comparison evaluated, so the disclosed
   non-finite fail-closed class is unchanged; the dropped message text
   carried no policy). CU-132 changes one REQUIRE leg's field spelling
   `End` → `EndBy` (.abas:164) — identical comparison. CU-212 changes
   one CASE label `Accept` → `AcceptTrade` (.abas:116) — identical
   per-arm dispatch. No validation logic deleted anywhere.
6. **Parser-citation verification (dimension C)** — block-IF
   ELSE-mandatory: src/adabasic/syntax_parser.ml:709-712 ("IF requires
   ELSE before END IF"). Field-position identifier: src/adabasic/
   syntax_for_parser.ml:36 ("expected an identifier", ABAS-E2101).
   CASE label literal parsing: src/adabasic/syntax_expression_parser.ml
   :364-386, with the Identifier arm → `Enum_constructor_literal` at
   :373-374 (so `Refund`/`Settle`/`Recover`/`AcceptTrade` stand; a
   Keyword token falls to the :383-385 refusal). Keywords
   case-insensitive: src/adabasic/syntax.ml:162-163
   (`String.uppercase_ascii`) with `End`→END at :175 and `Accept`→ACCEPT
   at :189. `<=` in-grammar: syntax.ml:78,296 (Operator Less_equal) and
   syntax_expression_parser.ml:52,64 (comparison family) — also
   exercised for real by the CU-028 route exit 0.
7. **Sanction grounding** — ABA-27 flat-skeleton row
   (sections/adabasic.md:767), ABA-12 `SELECT CASE … END SELECT`
   DO-example with identifier labels and CASE ELSE
   (sections/adabasic.md:187-201), ABA-18 case-insensitivity clause
   (:263-266). Corpus precedents verified on disk: CU-204-vesting.abas:71
   `REQUIRE Ctx.ValidityStart < VestingState.Deadline` (REQUIRE-position
   comparison) and CU-017 compound labels (`CASE RecipientDeposit` etc.,
   CU-017…abas:38,49,58; coverage.jsonl row 7: state accepted,
   parse_exit 0). The class card's "CASE arms are not in the grammar"
   (residuals-report.html, ABAS-E2101 card) is therefore stale at this
   baseline, exactly as the report's uncertainty (1) records; the
   worker's refusal to flatten CU-212's four-arm dispatch into a
   REQUIRE conjunction (reject-all: Refund's strict fence contradicts
   Recover's unconditional accept) is correct and disclosed.
8. **Fixture pins (dimension A)** — `shasum -a 256` on the five
   `test/family/locked_fc01/family_vesting_claim.*` at HEAD vs
   `git show c28eeb4ee:<same>`: byte-identical, all five
   (abas pin 964b9604a33cb4fe…f649d9 as reported). Routes at HEAD:
   cabol parse 0, pascard parse 0, adabasic parse 0, karda check 0,
   cardalog check 0.
9. **Route sweep** — `python3 scripts/test/family/route_sweep.py --langs
   adabasic --out /tmp/rev-a1-sweep-adabasic.jsonl`: exit 0, 154 rows,
   HOLD 151, IMPROVE 3, REGRESS 0; the 3 IMPROVE are exactly
   CU-028/CU-132/CU-212 (current_exit 0). Matches the report.
10. **Language-scoped tests (dimension D)** — `DUNE_CACHE=enabled
    direnv exec . dune test -j 1 test/adabasic`: exit 1 with failing
    signatures adabasic-installed-api:{0,1,8} and a4g-fc05-residual:12 —
    all four in base-test-failures.txt (recorded INHERITED base
    failures), none new.
11. **Full serialized gate (report claim re-verified)** —
    `DUNE_CACHE=enabled direnv exec . dune test -j 1` (background,
    /tmp/rev-a1-fulltest.log): 17 distinct failing signatures found,
    all 17 in base-test-failures.txt, 0 NEW, 0 base signature missing —
    exactly the report's "17 found, 17 base reproduced, 0 NEW".
12. **Report + dispositions (dimensions B/D)** — both deliverables
    present and committed; dispositions file has 3 rows, one per WO
    row, disposition accepted, sharpened notes naming the exact
    blocking form with code citations, provenance fields matching the
    actual diffs; report per-class verdicts, semantics table, fixture
    check, sweep, test evidence, uncertainties, and two REGISTER
    PROPOSALS (ABA-11 route note, ABA-29 keyword-collision rule) as
    COMMON-LAWS requires. No hidden limitation found: every difference
    between base and HEAD is disclosed in the report/dispositions.

## Notes for the controller (non-blocking)

- The report's uncertainty (2) (ABA-11 says ELSE optional, the route
  requires ELSE on the block form) is a genuine register divergence;
  the ABA-11 route-note proposal is the right vehicle — controller to
  adjudicate numbering per the proposal protocol.
- The stale class-card wording ("block and branch constructs are not
  in the grammar") is recorded in the report so the R4 census does not
  re-inherit it; worth carrying into the census input.
