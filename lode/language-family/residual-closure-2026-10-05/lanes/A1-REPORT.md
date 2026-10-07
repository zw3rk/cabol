# Lane A1 report — adabasic ABAS-E2101 ×3 (block-construct residuals)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-a1-res01`, branch `family/a1-res01`,
baseline `c28eeb4ee` (the R0 stage-0 baseline). Worker: GLM-5.3-Flash
implementation lane per the campaign's provider directives. All commands
below were executed in this worktree during this lane.

## Summary

All three rows are **accepted**. The W3 class card's diagnosis ("block and
branch constructs (CASE arms, IF/END IF) are not in the grammar") is stale
relative to the live grammar at this baseline: `SELECT CASE` with
identifier labels, block `IF`, `WITH`, `MATCH`, and `FOR` all parse
(`src/adabasic/syntax_parser.ml:584-973`). The three rows' actual ABAS-E2101
blockers were three distinct, artifact-side forms:

1. **CU-028** — an ELSE-less block IF. The parser's block IF *requires*
   ELSE (`IF requires ELSE before END IF`, `src/adabasic/syntax_parser.ml:709-712`).
   Flattened the guard to its exact negation as a flat REQUIRE (the
   class-card route: guards are flat REQUIRE lines, ABA-27 skeleton).
2. **CU-132** — a datum field named `End`. Keywords are case-insensitive
   (ABA-18; `keyword End` in `src/adabasic/syntax.ml`), so the field access
   `ContractDatum.End` left no identifier at the field position
   (`expected an identifier`, `src/adabasic/syntax_for_parser.ml:36`).
   Renamed the artifact-owned stand-in schema field to `EndBy`.
3. **CU-212** — a CASE arm label named `Accept`. `Accept` lexes as the
   ACCEPT keyword, so `parse_literal` saw a keyword token, not an
   identifier label (`CASE expects an integer, boolean, or string literal`,
   `src/adabasic/syntax_expression_parser.ml:364-386`). Renamed the label to
   `AcceptTrade` (CU-017 compound-label house form).

No compiler surface changed (`src/adabasic/`, `test/adabasic/` untouched —
the WO's ACL marks these rows artifact-only). No new surface form, no new
refusal: the value-level-test and located-diagnostic-test laws have no
subject here. The five locked fixtures and the other 151 adabasic corpus
rows are untouched.

## Per-row verdicts

| unit | route at baseline (re-confirmed live) | change | route after | disposition |
|---|---|---|---|---|
| CU-028-cardano-foundation-template-price-bet-sc | exit 1 — `…abas:150:13: [ABAS-E2101] IF requires ELSE before END IF` | `IF Ctx.ValidityStart > BetState.Deadline THEN REJECT "deadline passed" END IF` → `REQUIRE Ctx.ValidityStart <= BetState.Deadline` | exit 0 | accepted |
| CU-132-cardano-options-catalyst-milestone | exit 1 — `…abas:160:56: [ABAS-E2101] expected an identifier` | `ContractDatum.End` → `ContractDatum.EndBy` (schema note updated) | exit 0 | accepted |
| CU-212-pebble-two-party-escrow | exit 1 — `…abas:112:14: [ABAS-E2101] CASE expects an integer, boolean, or string literal` | `CASE Accept` → `CASE AcceptTrade` (schema note updated) | exit 0 | accepted |

Commands (before state, worktree baseline c28eeb4ee):

```
dune exec adabasic -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-028-…/CU-028….abas
→ exit 1, :150:13: [ABAS-E2101] IF requires ELSE before END IF
dune exec adabasic -- parse …/CU-132….abas → exit 1, :160:56: [ABAS-E2101] expected an identifier
dune exec adabasic -- parse …/CU-212….abas → exit 1, :112:14: [ABAS-E2101] CASE expects an integer, boolean, or string literal
```

(after state, same command): all three `exit 0`, e.g. CU-028 tail:
`contract: FamilyPriceBet / target: PlutusV3 / validators: 1 / validator 1:
PriceBet (purpose: SPENDING, body items: 2)`.

## Semantics table (spelling-level changes; no new surface)

| row | old form | new form | acceptance relation |
|---|---|---|---|
| CU-028 | ELSE-less IF-guard REJECT | flat `REQUIRE Ctx.ValidityStart <= BetState.Deadline` | identical: both reject exactly when the condition is true, incl. the fail-closed non-finite-bound class (the same expression is evaluated in REQUIRE position; LD-A3 rejects evaluating an infinite validity start in both). The dropped `REJECT "deadline passed"` message text carried no policy — only the failure diagnostic's text differs. |
| CU-132 | `…>= ContractDatum.End` | `…>= ContractDatum.EndBy` | identical comparison; spelling-only rename of a stand-in schema field the artifact itself uplifted to PascalCase (source field `end`). |
| CU-212 | `CASE Accept` | `CASE AcceptTrade` | identical per-arm dispatch; spelling-only rename of the artifact-invented redeemer label (schema-note mapping `accept → AcceptTrade`). The class card's flat-REQUIRE conjunction was correctly NOT taken: Refund's strict fence vs Recover's unconditional accept are contradictory as a conjunction (reject-all); keeping the in-grammar SELECT CASE preserves the exact per-arm semantics. |

Sanction groundings: `<=` in REQUIRE position is in-grammar
(`syntax.ml` `Less_equal`; corpus precedent CU-204-vesting
`REQUIRE Ctx.ValidityStart < VestingState.Deadline:71`, sweep-HOLD);
identifier CASE labels are the ABA-12/R-A sanctioned arm shape
(`parse_literal` → `Enum_constructor_literal`); compound PascalCase labels
are CU-017 house form (`RecipientDeposit/CancelTrade/CompleteTrade`).

## Test evidence

- No new surface, no new refusal → no new tests required (COMMON-LAWS
  value-level-test law has no subject; WO ACL: "artifact-only rows need
  neither" src nor test).
- Full serialized gate:
  `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0;
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` (log
  `/tmp/a1-fulltest.log`) → failure signatures extracted and compared to
  `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`:
  **17 found, 17 base reproduced, 0 NEW** (the recorded 17: a4g-fc05-residual:12;
  adabasic-installed-api:{0,1,8}; constant provenance:{6,7}; CPS producer
  seams:{0,1,10,11,12,13}; flagship-envelope:5; lsp_compile_helper:5;
  pascard-pc03-installed-api:0; test_blaster_theorem_keywords:2; threshold-v2:15).
- Route sweep: `python3 scripts/test/family/route_sweep.py --langs adabasic
  --out /tmp/a1-sweep-adabasic.jsonl` → exit 0, **154 rows: HOLD 151,
  IMPROVE 3, REGRESS 0**; the 3 IMPROVE rows are exactly CU-028/CU-132/CU-212
  (recorded `parse-rejected-route-prelock` → `current_exit 0`). No other
  row's route result moved.

## Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— byte-identical before and after this lane (abas pin `964b9604a33cb4fe…`
matches the register's §Evidence-tiers pin). Route exits before and after:
cabol parse 0, pascard parse 0, adabasic parse 0, karda check 0, cardalog
check 0 (all five, both runs).

## Commits

- `373a8407e` CU-028 flatten (+ VERIFICATION `## R1 A1 provenance`,
  LIMITATIONS uncertainty (1) superseded in place)
- `37dd86236` CU-132 End→EndBy (+ provenance + LIMITATIONS line)
- `380469e77` CU-212 Accept→AcceptTrade (+ provenance + LIMITATIONS bullet)
- (this commit) report + dispositions

Dispositions: `lanes/A1-dispositions.json` (3 × accepted). Controller flips
the `corpus-idiomatic/` ledgers scripted from that file.

## Uncertainties / findings

1. **The class card's grammar claim is stale.** "Block and branch
   constructs (CASE arms, IF/END IF) are not in the grammar" described the
   close-HEAD surface imprecisely: at this baseline SELECT CASE with
   identifier labels, block IF (ELSE-mandatory), WITH, MATCH and FOR parse.
   The residual blockers were the ELSE-mandatory block IF and two
   case-insensitive keyword collisions. Recorded here so the R4 census does
   not re-inherit the stale wording.
2. **ABA-11 vs route divergence.** ABA-11 records "ELSE optional, END IF
   mandatory" (LD-A4 authority), but the live parser requires ELSE on the
   block form; only the single-line `IF c THEN stmt` + `END IF` shape
   parses without ELSE (`syntax_parser.ml:669-700`). The register proposal
   below pins the artifact-side consequence rather than leaving the
   corridor between LD-A4 and the route unrecorded.
3. **Parse-route scope.** The flip condition is `adabasic parse` exit 0
   (HARNESS.md). Parse-level output (`body items: 2` = DIM + SELECT) does
   not exercise checking/lowering; the checked-route gates (ABAS-E2201
   stand-in module resolution, ABAS-E2279 initialized-DIM) stand per
   ABA-27 and are not discharged by this lane.
4. **Provenance headings are lane-keyed** (`## R1 A1 provenance`) in the
   three shared units' VERIFICATION.md, so sibling-lane serial merges stay
   mechanical; the historical per-language route blocks in VERIFICATION.md
   are left untouched as records, each superseded by the keyed section.

## REGISTER PROPOSAL

(You propose, controller applies. Numbering assumes same-stage siblings may
race; controller owns final numbers.)

**Proposal 1 — amend ABA-11 (ELSE-less guard-reject legs spell the flat
negation at this base).** Append after ABA-11's DON'T list:

> **Route note (2026-10-07, residual-closure R1 lane A1).** On the current
> route the block IF's ELSE is mandatory: an ELSE-less block
> `IF c THEN … END IF` is refused with located `ABAS-E2101` ("IF requires
> ELSE before END IF"; `src/adabasic/syntax_parser.ml:709-712`). A leg
> whose meaning is "reject when c" therefore spells its exact negation as
> a flat REQUIRE line (ABA-27 skeleton) — one comparison operator flip,
> not a block. DO (CU-028 `.abas`, the Win deadline leg; CU-204's
> `REQUIRE Ctx.ValidityStart < …` is the REQUIRE-position precedent):
>
> ```basic
> REQUIRE Ctx.ValidityStart <= BetState.Deadline
> ```
>
> DON'T: keep the ELSE-less IF-guard spelling from the pre-route corpus
> generations (`IF Ctx.ValidityStart > BetState.Deadline THEN REJECT "…"
> END IF` — route-refused); weaken the leg by dropping it (a dropped fence
> is a silent acceptance); or flip the operator the wrong way (`<` is one
> tick strict on the boundary instant where the pinned reduction is
> inclusive).

**Proposal 2 — new rule ABA-29 (keyword-collision-free names for datum
fields, CASE labels, and locals).**

> **ABA-29 — Names never collide with a keyword: keywords are
> case-insensitive, so `End`, `Accept`, `Type`, `In`, `Case`, `List`, …
> cannot appear as a datum field after a dot, a CASE arm label, or a local
> name.** The lexer classifies a keyword spelling in any case as the
> keyword (ABA-18's case-insensitivity law; `keyword End`/`keyword Accept`
> in `src/adabasic/syntax.ml`), so `ContractDatum.End` leaves the field
> position without an identifier (`ABAS-E2101` "expected an identifier")
> and `CASE Accept` leaves the label position without an identifier
> literal (`ABAS-E2101` "CASE expects an integer, boolean, or string
> literal"). Disambiguate with a distinguishing word, keeping ABA-17's
> shapes: compound PascalCase labels are the house form (CU-017
> `RecipientDeposit/CancelTrade/CompleteTrade`). DO (CU-132, CU-212,
> residual-closure R1 lane A1):
>
> ```basic
> REQUIRE Ctx.ValidityStart >= ContractDatum.EndBy
>         CASE AcceptTrade
> ```
>
> DON'T: a bare keyword-colliding field or label (`ContractDatum.End`,
> `CASE Accept` — both route-refused); a rename that changes which datum
> field or redeemer arm a leg reads (renames are spelling-only and must be
> disclosed in the artifact's schema note, VERIFICATION provenance, and
> LIMITATIONS); or re-spelling the *source's* name in place of the
> stand-in schema's (the datum module is a stand-in until schema products
> resolve — keep the mapping note accurate).

---
