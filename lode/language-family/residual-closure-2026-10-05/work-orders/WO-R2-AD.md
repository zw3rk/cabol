# WORK ORDER — Lane AD: adabasic initialized `DIM` compile gate (ABAS-E2279, datum modules)

RESIDUAL-CLOSURE 2026-10-05, stage R2. Worktree
`/Users/angerman/Projects/zw3rk/cabol-ad-res01`, branch `family/ad-res01`;
branch point = the R1-exit HEAD (fork AFTER the R1 merge drain). Common
laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

The adabasic parse route accepts the locked ABA-27 skeleton including
`DIM` declarations (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`), but
compile is gated on datum modules: initialized DIM needs the datum-module
declaration the lowering resolves against (ABAS-E2279). Close the gate:

1. **Ship the initialized-DIM lowering** — resolve `DIM … AS <Module>` =
   <expr> against the mined datum-module set (the D-S library mines 135
   modules; karda's K3 lane in R1 may have extended the set — check the
   R1-exit HEAD state first) and lower the initialized binding through the
   substrate with fail-closed refusals for undeclared modules/fields; or
2. **Record the boundary** — if initialized DIM needs a representation
   change (e.g. the module set lacks the shapes the corpus rows use),
   record exactly that with the design question; terminal per goal §0.2.

## Method constraints

1. Root-cause first: quote the ABAS-E2279 refusing path (file:line).
2. Value-level tests: compile a minimal contract with an initialized DIM;
   assert lowered field reads on concrete datum shapes; located
   diagnostics for undeclared modules and fields.
3. Coordinate with R1 outcomes: K3 (karda datum-module provisioning) and
   A1 (adabasic artifact re-expression) landed before this lane forks —
   read their lane reports and the R1-exit registers; reuse the module set
   state, do not re-provision what K3 already added.
4. Additive-only; fixtures keep bytes AND route behavior (parse exit 0
   baseline).
5. Sweep: adabasic rows hold-or-improve.

## ACL

`src/adabasic/`, `test/adabasic/`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/AD-REPORT.md`.

## Definition of done

Report per COMMON-LAWS (root cause with file:line, semantics table, test
evidence, fixture pin check, sweep, uncertainties, REGISTER PROPOSAL
updating the ABA-27 DIM note).
