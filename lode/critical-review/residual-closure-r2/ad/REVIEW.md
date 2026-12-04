verdict: REVISE

reviewer: GLM-5.3 (residual-closure r2 lane review, fresh context)

Lane AD (adabasic initialized datum-module DIM, ABAS-E2279 gate closure),
worktree `/Users/angerman/Projects/zw3rk/cabol-ad-res01`, branch
`family/ad-res01`, diff `fc599bb93..HEAD` (4 commits, 8 files, +1459/−28).
Reviewed 2026-10-08 against COMMON-LAWS, WO-R2-AD, the lane report, and
the adabasic register. Every check below was executed by this reviewer in
the worktree this session; commands and output tails are quoted.

## Verdict in one paragraph

The capability is genuinely shipped and value-level-verified: the
sanctioned `DIM <name> AS <Type> = <Ctx>.Datum` form now checks, lowers
through the existing WITH-DATUM-owning substrate routes, and compiles all
the way to UPLC + reference-CEK semantics on concrete ScriptContexts
(8/8 lane tests re-run here; a CLI `compile` of the signer+fence policy
writes 67,115 bytes of UPLC + map with `ok`). Every hard gate passes:
failure-set exactly the 17 base signatures (0 NEW), sweep 154 HOLD /
0 REGRESS, fixture pins byte-identical, five protected route exits 0,
ACL clean, no trailers, corpus untouched. **REVISE, not ACCEPT, for one
report-honesty defect that must be fixed before merge (F1): the report
claims CU-133 "compiles end-to-end" — it does not.** CU-133's `check`
route exits 0, but every compile route (`compile`, `contract compile`,
and the lowering `contract check`) refuses it with the pre-existing
`ABAS-CTX-CORE` boundary. The shipped capability is real; the named
end-to-end evidence line is false and would enter the style-guide
register verbatim via Proposal 1's DO clause. One minor code finding
(F2) and three informational notes complete the record.

## Findings

**F1 (HIGH — outcome honesty; report + register text must be corrected;
fixable in a revise round).** The report claims CU-133 compiles
end-to-end; it only checks.

- Claimed: AD-REPORT.md:19-21 ("now compiles end-to-end (`adabasic check`
  exit 0, route-verified in this worktree)"), AD-REPORT.md:164-166
  ("**1 compiles clean end-to-end (exit 0)**: CU-133 … `dune exec
  adabasic -- check …` → exit 0, `ok:`"), and REGISTER PROPOSAL 1's DO
  clause at AD-REPORT.md:287 ("DO (the locked skeleton; CU-133 compiles
  end-to-end)").
- Reality (my runs): plain `check` exits 0 (`ok:` — confirmed), but
  `adabasic_main.exe compile …/CU-133-….abas` refuses
  `61:1: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator body must
  be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER`; `contract compile
  --validator Solution` and the lowering `contract check --validator
  Solution` refuse identically. `check_source` is parse+`Basic_check.check`
  only — `adabasic_canonical_cli.ml:1178-1181` — no lowering.
- Cause: the rewritten body is a single `With_as`; the context residual
  requires a doubly-nested `With_as`/`Match_as` shape
  (`src/adabasic/basic_context_residual.ml:79-102`, the `parse_nest`
  fallthrough at :100-101 emitting exactly the observed message). CU-133's
  decoded body is REJECT-only; no residual route owns it. This boundary is
  PRE-EXISTING and AD-independent: the in-source `WITH DATUM AS` spelling
  of the same un-owned shape refuses identically at this HEAD
  (`/tmp/ad-probe-with.abas` → same CTX-CORE error; the pass is a no-op
  for programs without `Dim_init`, `basic_datum_module.ml:401-411,522-524`),
  and a DIM policy with residual-owned legs (signer+fence) DOES compile
  through the real CLI (`/tmp/ad-probe-fence.abas` → `uplc_text length:
  67115 mode=residual … ok` + `.uplc.map`).
- Why REVISE and not ACCEPT: the merge would apply a register DO clause
  that is factually wrong, and the corpus-evidence section mislabels the
  one artifact it names as end-to-end proof. Why not REJECT: the gate
  closure itself carries genuine value-level semantics (COMMON-LAWS
  "no structural smoke" satisfied — concrete accept/reject CEK cases,
  fence boundary ticks, wrong-tag/swapped-field refusals, module-form ↔
  WITH-form equivalence); no test was weakened; nothing was patched
  around; the false sentence is correctable in the report without
  touching code.
- Required fix: relabel CU-133 as "checks clean (`check` exit 0); its
  compile still refuses at the pre-existing context-residual boundary
  (ABAS-CTX-CORE — no residual route owns its REJECT-only decoded body;
  the WITH-spelling twin refuses identically)". Fix AD-REPORT.md:19-21,
  :164-166 and Proposal 1's DO (AD-REPORT.md:287). Proposal 2's DO
  ("route-verified `check` exit 0", AD-REPORT.md:322-323) is accurate and
  can stand. The boundary itself (un-owned decoded bodies refuse at
  compile, same as the pre-lane WITH spelling) should join the
  uncertainties list as an admitted, scoped limitation.

**F2 (LOW — over-refusal with a false message; code-or-text fix).** Two
validators DIMming the SAME spelling to the SAME mined shape are refused
`ABAS-E2213` with a message asserting "two validators declare this
datum-module DIM with **different** mined shapes":
`/tmp/ad-probe-two-dims.abas` (V1 `DIM ClaimDatum AS VestingDatum`,
V2 `DIM OtherDatum AS VestingDatum`, identical legs) →
`12:21: error: [ABAS-E2213] duplicate or case-folded type name
"VestingDatum" (two validators declare this datum-module DIM with
different mined shapes; one spelling carries one shape)`. Cause: the
same-shape fast path compares `existing = declaration` structurally
(`src/adabasic/basic_datum_module.ml:492`), but synthesized fields carry
`span = declared.span` (`basic_datum_module.ml:120-122`), which differs
per validator — identical shapes are never structurally equal. The
lane's own proposed law says only a *different-shape* second DIM refuses
(AD-REPORT.md:330-332, ABA-30 DON'T). Fail-closed, so not a correctness
hole; no corpus artifact hits it (my 91-artifact tally contains no
E2213). Fix either the comparison (compare field spellings/types, not
spans) or the proposal text (any second validator DIM-declaring the
spelling refuses). No test covers this corner today.

**F3 (INFO — dead code).** `src/adabasic/basic_datum_module.ml:465`
(`| Some _declaration -> Ok None`) is unreachable: the arm above
(:412-464) binds `Some ({node = Dim_init _; …})`, and `first_dim_init`
(:401-406) only ever returns `Dim_init` declarations.

**F4 (INFO — pathological shadowing corner, note for the register).**
`rewrite_scope` rewrites `ClaimDatum.f` → `f` across the whole remaining
body (`basic_datum_module.ml:256-382`) without tracking lexical
rebinding (declaration items pass through unrewritten at :374). A
program that declares a local shadowing the DIM name after the DIM and
then reads `ClaimDatum.Field` would have been a checker error on the
shadowed name; after the rewrite it reads the datum field. Additive-law
compliant (the program uses the new form; it was rejected at base
regardless), fail-closed everywhere else — worth one line in ABA-30's
DON'T ("never rebind the DIM name").

**F5 (INFO — disclosed lazy USES validation).** An unmined `USES` module
is reported (E2285) only when the DIM's type fails to resolve
(`basic_datum_module.ml:151-200`); a program whose type resolves through
another USES line silently carries the garbage import. This is disclosed
in the report's semantics table ("and the type unresolved",
AD-REPORT.md:97) — recorded, not hidden; no action required for this
lane.

## Dimension A — law compliance (all pass)

- **ACL**: the diff touches only `src/adabasic/{basic_check.ml,
  basic_datum_module.ml,dune}`, `test/adabasic/{dune,
  test_ad_datum_module_dim.ml,test_qr_route_landing.ml}`, and the two
  COMMON-LAWS return-contract deliverables (`lanes/AD-REPORT.md`,
  `lanes/AD-dispositions.json` = `[]`, the WO names no corpus rows).
  No CO-style amendment was needed for AD: `test_qr_route_landing.ml`
  is inside `test/adabasic/` (WO ACL, WO-R2-AD.md:38-41).
- **Fixture pins**: `shasum -a 256 test/family/locked_fc01/
  family_vesting_claim.{cabol,pascard,abas,karda,clog}` — all five
  byte-identical to the report's pins (AD-REPORT.md:207-211), e.g.
  `964b9604…f649d9  family_vesting_claim.abas`.
- **Five protected route exits**: cabol parse 0, pascard parse 0,
  adabasic parse 0, karda check 0, cardalog check 0 (ran all five).
  The adabasic CHECK exit on the locked fixture is also still 1 — the
  pin flip moves the diagnostic (now `[ABAS-E2218] unknown
  ScriptContext field "Signers"` at 10:43, verified by direct route run),
  never the refusal itself. No exit changed anywhere.
- **No attribution trailers**: `git log --format='%B' fc599bb93..HEAD |
  grep -in "co-authored|generated-by|assisted-by"` → no matches; plain
  author identity only. **No push**: `git status -sb` shows
  `## family/ad-res01` with no upstream.
- **Corpus ledgers untouched**: diff --stat lists exactly the 8 files
  above; no `coverage.jsonl`/`STATUS.md`/`migration-ledger.json`/register
  files; no corpus artifact modified.

## Dimension B — outcome honesty

Claimed outcome: **shipped**. Verdict: the gate closure is REAL —
shipped stands on the evidence — but one named evidence line is false
(F1).

- **Value-level semantics (ran myself)**:
  `./_build/default/test/adabasic/test_ad_datum_module_dim.exe` →
  `Ran: 8 tests in: 0.15 seconds. OK`. The 8 cases assert real CEK
  semantics on concrete ScriptContext Data: signer leg accepts
  owner-signed / rejects other-signed / empty-signers; fence leg accepts
  deadline−1 and AT the deadline (non-strict `<=`), rejects deadline+1,
  rejects PosInf (fail-closed), a later datum deadline moves the
  boundary; wrong Constr tag rejects; positionally swapped fields reject
  (positional, never name-guided); module-form ↔ WITH-form equivalence
  on every concrete case plus the strict-`<` boundary tick in both
  spellings; check-positive synthesized record + WITH body shape; exact
  code+line+column for E2285 (3:6), E2286 (3:6), E2287 (7:21), E2288
  (7:21, message names `wallets`), E2289 (7:21), E2201 (5:21), E2218
  (8:44), and the sharpened E2279 for five unlowered shapes.
- **Initialized-DIM program through check/compile (the ask's named
  check)**: `adabasic_main.exe check` on CU-133 → exit 0 `ok:` ✓;
  `compile`/`contract compile` on CU-133 → exit 1 CTX-CORE ✗ (F1); the
  minimal sanctioned policy with residual-owned legs compiles through
  the real CLI → `uplc_text length: 67115 mode=residual stamp=
  [RESIDUAL-SC] ok` with `.uplc.map` ✓. Located refusals E2285–E2289/
  E2218: covered by the test exe above, exact positions asserted and
  green.
- **Failure-set gate (required, ran)**:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` (log
  `/tmp/ad-review-fulltest.log`, full-test-exit 1) → union of failing
  OUnit cases across all suite logs is EXACTLY the 17 base signatures:
  `constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`,
  `adabasic-installed-api:{0,1,8}` (the recorded stale
  syntax_ast.mli-digest pins; the lane did not touch syntax_ast.mli),
  `threshold-v2:15`, `flagship-envelope:5`, `a4g-fc05-residual:12`,
  `test_blaster_theorem_keywords:2`, `lsp_compile_helper:5`,
  `pascard-pc03-installed-api:0`. NEW: none. Missing: none. No flakes
  observed (no rerun needed; the load-sensitive driver-d2/d3 timeout
  class did not appear; reg-c07 did not appear).
- **Sweep (ran)**: `python3 scripts/test/family/route_sweep.py --langs
  adabasic --out /tmp/ad-review-sweep.jsonl` → `sweep: 154 rows HOLD 154
  IMPROVE 0 REGRESS 0`, exit 0. Matches the report.
- **Corpus evidence (ran, exact reproduction)**: every `.abas` artifact
  matching an initialized DIM through the check route → 91 rows; 1×exit-0
  (CU-133); refusal tally 28×E2288, 20×E2204, 19×E2287, 16×E2218,
  6×E2286, 1×E2279 — identical to AD-REPORT.md:167-175. (The tally is
  check-level, as the section header says; the "compiles" wording on the
  CU-133 line is F1.)
- **Root-cause quotes (verified at base)**:
  `git show fc599bb93:src/adabasic/basic_type_check.ml` —
  `resolve_type_from_registry` at :87 resolving against `registry.types`
  only (`unknown type %S` at :101-103 equivalent); base
  `basic_check.ml:782-794` — the unconditional `Dim_init` gate
  (`error_at declaration.span dim_initializer_lowering "DIM with an
  initializer has no checked lowering yet …"`). Both quotes accurate.
- **R1 coordination facts (verified)**:
  `grep -c "module_name = " src/family_datums/family_datums_data.ml` →
  135; mined facts used by the tests all check out — VestingDatumV1
  `VestingDatum` ctag 0 fields `beneficiary:T_pub_key_hash,
  deadline:T_posix_time` (family_datums_data.ml:1102-1104);
  FactoryDatumV1 `constructors = []` (:556-558); CrowdfundDatumV1
  `wallets:T_list (T_pair (T_pub_key_hash, T_int))` (:474);
  CfdOracleStateV1 `…awaiting_counterparty_margin` ctag 1 (:448-451);
  MathBountyDatumV1 `MathBountyDatum` ctag 0 single `mTarget:T_int`
  (:724-726).

## Dimension C — implementation correctness

Read in full: `basic_datum_module.ml` (529 lines), the
`basic_check.ml`/`dune` diffs, both test files.

- Fail-closed on malformed data: wrong tag / wrong arity / wrong field
  type reject at CEK level (tests 3); unmined/shape-unrecorded/undeclared
  modules and off-surface field types and nonzero tags all refuse with
  located codes (E2285–E2289); unknown fields refuse E2218 at the field;
  every unlowered initialized-DIM shape keeps a located E2279 (five
  shapes pinned, including datum-DIM-not-first and no-CONTEXT-line —
  both verified green in the 8-case run). The gate classification in
  `expand_validator` covers the FIRST initialized DIM wherever it sits
  (`first_dim_init` + physical-equality first-item test,
  basic_datum_module.ml:401-406, 426-429) — a module-resolvable DIM in
  a non-sanctioned position refuses E2279 rather than silently falling
  back to the old E2201; I verified the no-CONTEXT and DIM-after-a-leg
  cases run green with exact positions.
- No silent acceptances found beyond F4's pathological shadowing corner
  (INFO). Nested `Dim_init`s inside the rewritten scope are not
  rewritten (declarations pass through, :374) and hit the E2279 gate in
  `check_item` — fail-closed.
- Diagnostic positions stay source-true: rewrites preserve spans
  (`{ statement with node = … }`), synthesized spans point at the DIM's
  type position or the USES spelling as documented.
- Additive-only: `expand` is a no-op for programs without `Dim_init`;
  the only behavior flips are the mission-ordered ones (sanctioned form
  now checks/lowers; sharper located refusals for module-set defects).
  Parse/format routes untouched (pass lives inside `Basic_check.check`,
  basic_check.ml:1937-1944).
- The QR route-landing flips are capability flips, not deletions: the
  fixture pin now asserts the located Ctx.Signers refusal at 10:43
  positively AND asserts the old E2201/E2279 refusals are gone
  (test_qr_route_landing.ml:150-168); the gated-DIM case flips to Ok
  with NEW located negatives for E2287 (line 6) and E2285 (line 3); the
  unlowered-shape E2279 pin is unchanged. QR suite: `Ran: 11 tests in:
  0.22 seconds. OK`.

## Dimension D — test quality + report honesty

- Tests are value-level and green (ran both suites; tails above); no
  golden hand-edits (no goldens involved; live compile+eval outcomes).
- Report-vs-reality: gates, tally, pins, sweep, module-set facts,
  root-cause quotes, uncertainty 5 (bare `ClaimDatum` → E2204 at the
  name — reproduced via `/tmp/ad-probe-bare.abas`) all match. The single
  material mismatch is F1 ("compiles end-to-end" for CU-133).
- REGISTER PROPOSAL: present and correctly numbered — adabasic register
  tail is ABA-29 (`sections/adabasic.md:932`); Proposal 2 drafts ABA-30,
  next number, no collision with the sibling tails (KRD-26/CBL-38/
  CLG-24 are other languages). Proposal 1 amends ABA-27's DIM note; the
  target sentences exist verbatim (`sections/adabasic.md:804-807` and
  the DON'T at :829-834). Proposal 1's DO must lose the false "CU-133
  compiles end-to-end" clause (F1); ABA-30's DON'T "different module's
  shape" wording needs the F2 alignment.

## Checks run (commands → tails)

1. `git log --oneline fc599bb93..HEAD` → 4 lane commits (19f416551,
   7f78df1a0, bbc47376d, a2c7f74a0).
2. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
3. `./_build/default/test/adabasic/test_ad_datum_module_dim.exe` →
   `Ran: 8 tests in: 0.15 seconds. OK`.
4. `./_build/default/test/adabasic/test_qr_route_landing.exe` →
   `Ran: 11 tests in: 0.22 seconds. OK`.
5. Locked fixture routes: `parse` → exit 0 (validator summary printed);
   `check` → exit 1 with `10:43: error: [ABAS-E2218] … unknown
   ScriptContext field "Signers"`.
6. CU-133: `check` → `ok:` exit 0; `compile` / `contract compile` /
   `contract check` → exit 1 `61:1: error: [ABAS-LOWER] [ABAS-CTX-CORE]
   CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH
   REDEEMER` (F1).
7. Probe `/tmp/ad-probe-fence.abas` (DIM + signer + fence legs) via CLI
   `compile` → `uplc_text length: 67115 mode=residual stamp=[RESIDUAL-SC]
   ok` (+ `.uplc.map`) — positive compile-route evidence.
8. Probes `/tmp/ad-probe-min.abas` (DIM, signer-only) and
   `/tmp/ad-probe-with.abas` (pre-existing WITH DATUM spelling,
   signer-only) → both exit 1 CTX-CORE — the boundary is pre-existing
   and AD-independent.
9. Corpus tally (all 91 initialized-DIM `.abas` artifacts through
   `check`) → 1×exit-0 (CU-133); 28 E2288 / 20 E2204 / 19 E2287 /
   16 E2218 / 6 E2286 / 1 E2279 — exact match with the report.
10. `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1 with
    exactly the 17 base failing signatures; 0 NEW, 0 missing.
11. `python3 scripts/test/family/route_sweep.py --langs adabasic` →
    `154 rows HOLD 154 IMPROVE 0 REGRESS 0`, exit 0.
12. `shasum -a 256` on the five locked fixtures → identical to the
    report's pins; five protected route exits all 0.
13. Probe `/tmp/ad-probe-two-dims.abas` → E2213 with the false
    "different mined shapes" message on identical shapes (F2);
    `/tmp/ad-probe-bare.abas` → E2204 at the bare DIM name (uncertainty
    5 reproduced).

## Required for the next round

1. F1: correct AD-REPORT.md:19-21, :164-166 and REGISTER PROPOSAL 1's
   DO clause; record the compile-route CTX-CORE boundary (un-owned
   decoded bodies, pre-existing for the WITH spelling) as an admitted,
   scoped limitation. No code change required.
2. F2: either fix `merge_injections`' same-shape comparison (compare
   field spellings/types rather than span-carrying records) with a test,
   or amend ABA-30's DON'T to state that any second validator
   DIM-declaring the spelling refuses.
