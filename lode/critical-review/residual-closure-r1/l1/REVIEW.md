verdict: ACCEPT

# L1 lane review — cardalog CLOG-LC2-E-PARSE ×14 (residual-closure R1)

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

Range reviewed: `c28eeb4ee044e34706779015c5a73eda0e7ca6da..805bb02f8` (one
commit, `805bb02f8`). The diff is exactly two files, both ACL-listed:
`lode/language-family/residual-closure-2026-10-05/lanes/L1-REPORT.md` (+299)
and `.../lanes/L1-dispositions.json` (+100) — `git diff --stat` shows nothing
else: no artifact, no `src/`, no `test/`, no register, no ledger, no fixture.
All 14 rows are `recorded-gap` with `provenance: "no artifact change — correct
posture"` (the COMMON-LAWS-sanctioned string). The pivotal review question was
whether the all-recorded-gap posture (defying the WO's "arithmetic rows →
flip to accepted" guidance) is a proven correct refusal or a dodge. It is
proven: every load-bearing claim reproduces under my own execution.

## Findings

1. **(minor) Report §4 evidence blocks are condensed, not verbatim tails.**
   The baseline-run block abbreviates rows with "…" and the control block
   compresses 11 masked rows onto one line. Cosmetic only: I reproduced every
   exit code, line:column and count by execution (below); nothing is
   misstated. Evidence: L1-REPORT.md:129-163.
2. **(minor) The full-suite failure-set claim is not independently re-run by
   this review.** The report's 17-signature mapping vs
   `base-test-failures.txt` and the byte-identical property failure at
   `/tmp/res-stage0-fulltest.log:4910` (L1-REPORT.md:172-196) were accepted on
   the report's word plus one structural fact I verified myself: the lane's
   diff touches only `lode/` markdown/JSON, so the compiler and test state at
   HEAD are bit-identical to the campaign base — the claim describes the base
   state, not a lane change. The lane's own language scope IS green by my own
   forced rerun (below). Non-blocking.
3. **(minor) Dispositions' citation range
   `src/cardalog/locked_surface.ml:482-485,527-547` packs two anchors** —
   `is_comparison_operator` (>=, >, <= only) at locked_surface.ml:482-486 and
   the Variable|Integer operand restriction at ~locked_surface.ml:527-547.
   Both anchors verified real and correctly characterized. Non-blocking.

No blocking findings.

## Checks run (all in the worktree, this review)

1. **Diff scope / protection law** — `git -C … diff --stat
   c28eeb4ee..HEAD`: only the two lane files. The 14 artifacts, the 516
   accepted rows, the five locked fixtures, registers and ledgers are
   byte-identical to base by construction. Commit message read in full:
   plain, no attribution trailers; branch `family/l1-res01` has no upstream
   (never pushed); `git status` clean.
2. **Code-citation verification (read)** — `src/cardalog/syntax.ml:403`:
   bare `<` lexes to "invalid character `<`: expected the `<=` comparison
   operator"; `syntax.ml:459`: catch-all `invalid character %C` (this is what
   refuses `+`). `src/cardalog/locked_surface.ml:482-486`
   (`is_comparison_operator` = `>= | > | `<=`, no `<`), `:511-516` (count/sum
   aggregate refusal), `:517-522` (mul/div/mod "pending-route typed-route
   form; CLG-15"), `:527-547` (comparison operands restricted to
   `Variable | Integer_literal`), `:672` (`tx_validity_strict_after` present;
   grep confirms NO `tx_validity_strict_before` anywhere).
   `test/cardalog/test_comparison_goal.ml:96-101`: pins `2 < Count` refused
   with the exact message and position. All as the notes cite.
3. **Register grounding (read)** — `sections/cardalog.md:918-926` (CLG-21
   DON'T block): "expression arithmetic (`a + b`), `<` … each is still a
   located refusal on this route (pending-route, CLG-15), most notably the
   CLG-16 `< t` strict-upper mirror, which 11 corpus rows (Marlowe family,
   CU-204) currently cannot spell through the route … routing `<` is a queued
   controller decision, not a lane omission." CLG-11/15/16/17/19(.3)/20/22
   all present; CLG-20 carries the strict-upper fence relation; the
   REGISTER PROPOSAL's "continues the tail (CLG-22) as CLG-23" is correct
   (CLG-22 at sections/cardalog.md:965). The 11 strict-`<` recorded-gap rows
   are the register's own mandated posture, not a lane omission.
4. **14 baseline routes (run)** — `DUNE_CACHE=enabled direnv exec . dune exec
   cardalog -- check <artifact>` per row: ALL exit 1 with located
   `CLOG-LC2-E-PARSE` diagnostics at exactly the WO's positions — CU-018
   184:35 (`+`), CU-023 217:22 (`+`), CU-039 178:21 (`+`), CU-169 247:10,
   CU-170 443:10, CU-171 437:10, CU-172 318:10, CU-174 509:10, CU-175 474:10,
   CU-176 470:10, CU-181 503:10, CU-182 349:10, CU-183 337:10, CU-204 114:10
   (all `<`). Terminal-state precondition (refusal + located diagnostic)
   holds for every row.
5. **Occurrence counts and fence operands (run)** — python count of bare `<`
   in comment-stripped code: 2,7,4,2,7,5,4,14,2,2,1 — every count matches the
   disposition notes; fence lists verified by grep (e.g. CU-181: IssueFence,
   FaceFence, Settles ×3, BarIssueFence/BarFaceFence/BarSettles ×3 each = 14;
   CU-183: LoanTimeout, RepayTimeout; CU-204: Deadline; CU-169:
   1929587625000, 1961123625000).
6. **Sole-blocker controls (run, /tmp copies only)** — masking bare `<` →
   `<=` (perl `s/<(?!=)/<=/g`): all 11 exit 0 — the strict `<` is each row's
   only blocker, exactly as claimed. Arithmetic controls: CU-023 with
   `From > EndReveal + Delta.` → `From > EndReveal.` exits 0; CU-039 with
   `From > WaitTime + LockTime.` → `From > LockTime.` exits 0 (both prove
   `A + B` is the sole blocker AND that reaching 0 requires dropping a
   load-bearing operand — the CLG-16 fail-open class, correctly refused as a
   rewrite); CU-018 with both `+` comparisons deleted STILL exits 1 at
   179:5-179:5 "aggregate `count` is not accepted on the locked module
   surface" — the claimed L2a co-classing reproduces exactly.
7. **Arithmetic-row premise falsification (read + run)** — the WO's
   "decompose into helper facts, flip to accepted" premise fails on operand
   provenance, verified in the artifacts: CU-023 `EndReveal`/`Delta` are
   destructured per-datum from `just(lottery_datum(...))` (CU-023.clog:209-217);
   CU-039 `WaitTime` comes from the clauseless deployment relation
   `vault_wait_time/1` (declared `integer, out`, semidet at
   CU-039.clog:118-120 — the CLG-19.3 disclosed-placeholder convention) and
   `LockTime` from `just(vault_datum(LockTime))` (:170-178); CU-018
   `EscrowAmount`/`InitializationAmount` from `just(config(...))` (:172-185),
   legs riding `count`/`sum` (:179-183). With no arithmetic on the route
   (`+` lexer-refused; mul/div/mod pending-route; comparisons take
   Variable|Integer only — all verified in check 2), a variable-operand sum
   has no route-legal spelling and no constant helper fact exists to
   precompute; the notes name the exact blocking class, the register rows
   (CLG-15/16/17/21, CLG-19.3) and the unblocking stage (queued controller
   arithmetic/`<`-routing decision; L2a aggregates for CU-018). This is the
   WO catch-all clause's "root-cause individually, same terminal-state law"
   satisfied, and the goal's honesty law ("a plainly-recorded correct
   posture is acceptable work") governs. Not a dodge: the lane proved by
   control that a flip WAS reachable by weakening (exit 0 on operand-dropped
   copies) and declined it, recording why.
8. **Fixture pin check (run)** — `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   all five digests match the report and
   `residual-closure-2026-10-05/fixture-pins-stage0.txt` byte-exactly
   (e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…).
9. **Locked-fixture routes (run)** — `cabol parse` exit 0, `pascard parse`
   exit 0, `adabasic parse` exit 0, `karda check` exit 0, `cardalog check`
   exit 0 — matches the campaign QR-wave record.
10. **Route sweep (run)** — `python3 scripts/test/family/route_sweep.py
    --langs cardalog`: "sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0 /
    cardalog HOLD 154 IMPROVE 0 REGRESS 0" — 0 REGRESS (the law); 0 IMPROVE
    is the honest consequence of zero flips, and the report states this
    explicitly rather than hiding it (L1-REPORT.md §6.4).
11. **Language-scoped tests (run)** — `DUNE_CACHE=enabled direnv exec . dune
    runtest -j 1 test/cardalog --force`: real OUnit execution (tail "Ran: 10
    tests in: 2.62 seconds. OK"), exit 0. No test files changed by the lane
    (no test diff at all), so nothing was weakened.
12. **Dispositions ↔ report ↔ diff consistency (read)** — 14 JSON objects,
    unit_ids exactly the WO's 14 rows, all `recorded-gap`, all with the
    sanctioned provenance string; no row claimed accepted; no touched row
    omitted (none touched). The ledger's current note for these rows is
    indeed the bare "(honest residual per lane census)" (verified for CU-204
    cardalog in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`) — the
    exact non-terminal state the sharpened notes replace.

## Dimension verdicts

- **A. Law compliance: PASS** — diff confined to the two ACL-listed lane
  files; fixtures byte-frozen and route-green; no trailers; no push; 516
  rows untouched.
- **B. Terminal-state correctness: PASS** — every recorded-gap row verified
  refusing with a located diagnostic; every note names the construct, the
  register law it enforces, and the unblocking stage; occurrence counts and
  fence operands verified per row; the arithmetic-rows deviation from WO
  guidance is a proven falsification with controls, not a dodge.
- **C. Implementation correctness: N/A** — no surface shipped (no source
  diff); nothing to review beyond the verified refusals above.
- **D. Test quality + honesty: PASS** — no new surface → no value-level
  tests due (WO: "artifact-only rows need neither"); cardalog scope green by
  forced rerun; sweep 0 REGRESS; report and dispositions complete and
  honest, including the headline premise-falsification finding, the CU-018
  co-classing disclosure, and the zero-IMPROVE sweep expectation. REGISTER
  PROPOSAL present and correctly numbered.

## Note for the controller

The lane's headline finding (WO arithmetic-row premise falsified; all 14
rows terminal at recorded-gap) is verified sound. The scripted ledger flip
from `L1-dispositions.json` replaces the rows' bare "(honest residual per
lane census)" notes with the sharpened text — that is the correct terminal
state for all 14. The queued decisions the notes name (the `<`-routing and
arithmetic-routing decisions for the locked route; L2a's aggregate landing)
are the real unblockers.
