verdict: ACCEPT

# Review dossier — lane CL (cardalog locked-module compile, CLOG-LOCKED-ROUTE), stage R2

reviewer: GLM-5.3 (residual-closure r2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-cl-res01`, branch `family/cl-res01`,
range fc599bb93..HEAD = one commit a01f67f63, one file
(`lode/language-family/residual-closure-2026-10-05/lanes/CL-REPORT.md`, +528).
Claimed outcome: recorded-with-design. Reviewed against WO-R2-CL.md, COMMON-LAWS.md,
goal §0.2/§0.9, and the four review dimensions (law compliance, outcome honesty,
implementation correctness, test quality + report honesty).

## Verdict rationale

The recorded-with-design claim is TRUE and the design record is complete and
honest. I verified every load-bearing code citation in the report against the
worktree (all accurate), independently reproduced the route/fixture/suite/sweep
gates, and confirmed the report's evidence artifacts (full-suite logs, A/B
flake-proof logs) exist with pre-commit timestamps and say what the report says.
Nothing is patched around: the diff is exactly one markdown file. The findings
below are minor (a controller-owned numbering collision the lane could not have
avoided, two count nits, one quote-annotation nit) — none touches the substance
of the gate, and none warrants a revise round.

## Numbered findings (severity)

1. **[low] Register proposal id CLG-24 collides with the current register tail —
   controller must apply as CLG-25 (or fold into CLG-21, which the amendment
   form already permits).** The report's §10 proposes id CLG-24 on the correct
   observation (its finding 3) that CLG-23 was double-booked at its branch
   point — verified in the lane tree:
   `sections/cardalog.md:1051` and `:1096` both read `### CLG-23`. The
   controller has since fixed exactly what this report flagged: commit
   `bc4de9f39` ("caught by lane CL's R2 report") renumbered the L2B row to
   `### CLG-24` at `:1096` (controller tree), making CLG-24 the current tail
   and CL's claimed id a collision. The lane numbered correctly against the
   register it could see (CLG-24 was free at fc599bb93); this is precisely the
   same-stage race COMMON-LAWS anticipates ("the controller owns final
   numbers"). Flag for merge time, not a lane defect.

2. **[low] A/B flake counts for the lane's own tree are understated in §6.**
   The report says the worktree exe "failed 5- and 2-victim in the same
   windows (`/tmp/cl-ab-mine-{1,2}.log`)". The logs (which exist, timestamped
   2026-10-08 01:57–01:58, before the lane commit) show mine-1 = 6
   route-exceeded victims (Failures: 6) and mine-2 = 9 route-exceeded (Failures:
   10); the controller-side counts (ctrl-1 = 4, ctrl-2 = 1) are exact. The
   understatement does not affect the conclusion — both trees run byte-identical
   test binaries at the same HEAD (the lane's only diff is a markdown report),
   and the controller checkout flaking 4- and 1-victim proves the class is
   host-level, not lane-caused; if anything the true counts strengthen it.

3. **[low] Sizing figure in §4.2 does not reproduce under its stated glob.**
   The report claims "244-843 lines per contract shape (5,463 lines across
   `fc0{1,3,5}_{live,fixture,cancel,claim,dispatch}_{cps,plan}.ml`)". I measured
   `wc -l` on exactly that glob (12 files, `.ml`): **5,283** lines, min 231
   (`fc03_live_cps.ml`), max 843 (`fc03_live_plan.ml` — the max matches).
   Including `.mli` gives 6,065; neither yields 5,463. The substance (a
   multi-thousand-line per-shape port surface the design replaces) stands.

4. **[info] §3.1's `schema_state` quote carries an inline annotation comment
   `(* (constructor, position) — no tag *)` that is not in the source** — the
   actual line (`src/cardalog/locked_surface.ml:846`) is
   `datum_fields : (string * int, ltyp * Syntax.span) Hashtbl.t;` with no
   comment. The annotation itself is accurate (I verified no tag exists
   anywhere in the checker state or directives), but the block is formatted as
   a verbatim quote.

5. **[info] §6's run-1 enumeration omits the GENERATED-PROPERTY-FAILED line
   that appears once in `/tmp/cl-fulltest-run1.log`** (grep count 1). The line
   is fully disclosed for run 2 (property=generated-model-invalid-renderers
   seed=51888 — verified verbatim in the log), and it is a recorded R1-close
   backlog flake (commit fc599bb93 message), not a new signature.

6. **[info] Self-sealing verdict is semantic, not mechanical — and the report
   says so itself (§3.3, §9.1).** The WO's arm-2 condition reads mechanically
   ("L pins the path, T authenticates the frozen argv, S demands it"); this
   lock has no hash-pinned argv chain and the report states that plainly
   before arguing the design-self-sealing reading. I verified both legs of the
   capacity judgment in code: (a) the datum-tag leg — `schema_state`
   (`locked_surface.ml:846-849`) keys datum fields by (constructor, position)
   to type+span with no tag, no directive carries a tag
   (`locked_surface.ml:220-248`), while the substrate's
   `guard_spending_datum_constr` is tag-exact
   (`src/backend/residual_sc_fragment.mli:297-308`); (b) the relation leg —
   exactly 22 imported relations pinned as signatures only
   (`locked_surface.ml:758-795`), `Cardano_relations` disclaims
   decode/lower/execute (`src/cardalog/cardano_relations.mli:43-45`), and the
   on-chain semantics live only in per-shape recognizers
   (`src/cardalog/family_ports.ml:3795-3851`) and compile-time-constant
   predicates (`src/backend/residual_sc_pred.mli`, `compile_vesting_claim` at
   :48). Retirement inside this ACL would have required inventing the tag or
   the 22-relation on-chain semantics — the accept-by-bypass class the WO
   forbids. The recorded-with-design posture is the honest terminal.

## Checks run (all this session, in the worktree at HEAD)

1. **Diff shape**: `git diff --name-only fc599bb93..HEAD` → exactly
   `lode/.../lanes/CL-REPORT.md` (1 commit, 1 file, +528). No code, test,
   fixture, register, or ledger file touched. WO ACL satisfied (report is a
   named ACL path); no ACL amendment exists or is needed for CL.
2. **Commit hygiene**: full commit message read — plain
   `residual-closure(r2): lane CL — CLOG-LOCKED-ROUTE closes recorded-with-design`,
   no attribution trailers. `git status -sb` shows no upstream; `git remote
   get-url origin` → "No such remote 'origin'" — no push possible.
3. **Serialized build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
   exit 0.
4. **Fixture pins**: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → e04afa5e…/3a8ae2ce…/964b9604…/ad279f33…/a806be07… — all five identical to
   the report §7 and to the stage-0 pin record (byte-compared).
5. **Five locked-fixture route exits** (each run directly, true exit codes):
   cabol parse exit=0; pascard parse exit=0; adabasic parse exit=0; karda
   check exit=0; cardalog check exit=0 — no exit changed (required for a
   report-only recorded-with-design lane). The cardalog check manifest records
   `"lowering":"accepted-pending-route (A6): check accepts; compile does not
   lower locked modules yet"` — the A6 posture the suite pins.
6. **Lock baseline reproduced**: `dune exec cardalog -- compile
   test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `CLOG-LOCKED-ROUTE: …family_vesting_claim.clog:1:1-1:1: locked-surface
   module program …` — matches the report's §2 tail verbatim, including the
   `accepted-pending-route, A6` trailer.
7. **Register-proposal DO example through the real routes**: I materialized
   the §10 DO example verbatim and ran it: `cardalog check` → exit 0 with the
   A6 manifest posture; `cardalog compile` → exit 1 with CLOG-LOCKED-ROUTE at
   1:1-1:1. The proposal's posture claim is real, not rhetorical.
8. **Scoped suite**: `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/cardalog` → exit 0 (green).
9. **Route sweep**: `python3 scripts/test/family/route_sweep.py --langs
   cardalog` → `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0` — matches
   report §8 exactly; zero REGRESS.
10. **Failure-set gate**: not rerun by me — correctly scoped out for this lane
    (report-only diff; suite inputs bit-identical to base). Instead I audited
    the report's evidence artifacts: `/tmp/cl-fulltest-run{1,2}.log` (287 KB /
    294 KB, 2026-10-08 01:32/01:50, pre-commit) — run 1 has exactly one
    distinct driver victim (`driver-d2:32`) plus reg-c07 mentions; run 2 has 13
    distinct driver victims, reg-c07 absent, GENERATED-PROPERTY-FAILED present
    with the reported seed; 9/9 spot-checked base signature suites reproduce
    in both runs with identical counts; `grep -vc '^#' base-test-failures.txt`
    = 17 signatures as claimed. A/B logs `/tmp/cl-ab-{ctrl,mine}-{1,2}.log`
    exist and show the controller checkout (same HEAD fc599bb93) failing 4-
    and 1-victim route-timeout in the same windows the lane tree flaked —
    the flake class is host-level (see finding 2 for the count nit).
11. **Citation audit** (read the cited code, all in the worktree):
    `cardalog_main.ml:560` (cmd_compile_native),
    `cardalog_tooling.ml:1832/1437-1439/1344-1345/1302-1319/1858-1865/1245-1258/1456-1466`,
    `locked_surface.ml:846-849/921-935/957-990/220-248/758-795/1941-1977/1340-1346ff`,
    `residual_sc_fragment.mli:297-308/575-601/120-146/7-25`,
    `cardano_relations.mli:43-45/239-243`, `family_ports.ml:3795-3851`,
    `residual_sc_pred.mli` (:48 compile_vesting_claim),
    `sc_fixture.mli:31-56`, `cps_ast.ml:32-96` (PChooseData :55, PHeadList/
    PTailList :64-65), `test/cardalog/test_locked_route.ml:163-169/171-188`
    (seven off-check commands, exit 1 + CLOG-LOCKED-ROUTE + :1:1-1:1),
    `sections/cardalog.md:371` (CLG-15 A6 schema row), the CLG-11 amendment
    (register :275-295, single-produce laxity routed to lowering — the lane's
    §4.2 commitment matches it), controller commit `08c6b1907` (exists, is
    the CLG-11 amendment), the R10 record
    (`locked-surface-migration-2026-09-14/INTEGER-RS-PAID-…-R10-2026-09-30.md`)
    and the GAP-ANALYSIS-2026-10-02.md:205 lesson text. Every citation
    checked was accurate.

## Dimension summary

- **A. Law compliance — PASS.** One file, inside ACL; pins byte-identical
  (ran); five route exits 0 and compile exit 1, none changed (ran); no
  trailers; no remote; ledgers untouched.
- **B. Outcome honesty — PASS.** recorded-with-design is true: the design
  record is complete (root cause quoted and verified; R10 analysis honest
  about being semantic, with both unpinned legs verified in code; joint
  L+T+S redesign present with datum products, 22-relation semantics table,
  lowering stratum, sanctioned flip conditions), and nothing is patched
  around (the diff is exactly the report).
- **C. Implementation correctness — N/A (zero code diff, verified); the
  report's code claims were verified instead and are accurate.**
- **D. Test quality + report honesty — PASS.** Scoped cardalog suite green
  (ran); sweep matches (ran); DO example behaves exactly as the proposal
  claims through the real routes (ran); admitted limitations are true and
  scoped; REGISTER PROPOSAL present with DO/DON'T — apply as CLG-25 per
  finding 1.

## Reviewer identity

reviewer: GLM-5.3 (residual-closure r2 lane review, fresh context)
