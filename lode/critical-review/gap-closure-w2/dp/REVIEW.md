# D-P lane review — pascard output-datum / continuation reads (gap-closure w2)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Range reviewed: `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` on
`family/dp-gap01` (worktree `/Users/angerman/Projects/zw3rk/cabol-dp-gap01`),
commits `200dfe279`, `1927c71d3`, `be7cca150` (16 files, +2419/−13).

## Verdict

**REVISE** — the implementation itself is ACCEPT-grade on all four review
dimensions (no code findings; every check below passed), but the mandatory
report carries one false factual claim about the verification environment
(finding 1) and one small base-evidence inaccuracy (finding 2). Both are
confined to `lanes/DP-REPORT.md`, inside the lane ACL; the fix is a
report-text correction, not a code change. Under COMMON-LAWS' honesty clause
("an admitted limitation is a revise round; a hidden one is a REJECT") a
false claim in the report is at least a revise round. The controller may
alternatively apply the erratum itself at merge; no re-review of code is
needed — this review already ran the verification the report skipped
(§checks, corpus spot-check).

## Findings

1. **[blocking, report-only]** DP-REPORT.md §3.4 (lines 191–195) claims the
   CU corpus "is not present in this lane's worktree snapshot at dispatch —
   `ls` returns no matches", and on that premise skips the CU-corpus
   spot-parse that R-P performed. The claim is false:
   `git ls-tree -r ac04a625e -- examples/corpus-idiomatic | wc -l` → 1232
   tracked files at the lane's own base, `ls
   examples/corpus-idiomatic/cardano-2026-08-29/ | wc -l` → 154 units (154
   `.pascard` files) on disk in the worktree, and `git status --short
   examples/` is clean — the corpus has been present and tracked the whole
   lane. The verification gap this created is closed independently by this
   review (8-unit corpus spot-check below: base ≡ HEAD everywhere, so no
   code defect hides here), but the campaign record must not carry a false
   environmental claim. Fix: rewrite §3.4's parenthetical to the true state
   (corpus present; spot set chosen as 10 FC artifacts + locked fixture; CU
   corpus covered by this review's check or re-run by the lane).
2. **[minor, report-only]** DP-REPORT.md §3.3 (line 163) records the
   threshold-v2 base failure set as ":15 and additionally :17, :18". My
   base rerun shows four failing cases — :15, :16, :17, :18 (`Ran: 19 …
   Failures: 4`; :16 is "v2 CLI matrix", plausibly environment-sensitive).
   The material claim (pre-existing; this tree fails :15 only, a strict
   subset) is verified and unaffected; the recorded base set is incomplete.
3. **[observation, controller-owned]** CU-207-gimbalabs-helios-faucet's
   VERIFICATION.md baseline (exit 1, `PASC-E2306`) is stale relative to the
   lane's base: `pascard parse` exits 0 ("name: GimbalabsHeliosFaucet") at
   ac04a625e AND at HEAD — the divergence predates the lane (the artifact
   header names `lane: w1-cu-207-pascard`, 2026-09-22). Not a lane defect;
   the campaign's corpus baseline record for this unit needs a
   controller-side refresh.
4. **[observation — merge precondition]** The PC-03 installed-CMI pin case
   (`test/pascard/test_pc03_installed_api.ml:194`) passes at base and fails
   on this tree: the lane's `pascore.mli`/`surface_ast.mli` operand growth
   moves the wrapped-unit interface CRCs. This is real, lane-caused, and
   honestly reported (DP-REPORT.md §3.3 table line 164 + §6.6) with the
   verified precedent — `e09c16cdf` ("deliberate PC-03 re-pin for the
   merged pascard interfaces (R-P directive)") is in this lane's base
   (`git merge-base --is-ancestor` → IN-BASE). The lane correctly did not
   touch the pin; the controller must re-pin at merge exactly as for R-P.
   Do not merge without that re-pin.

No implementation findings: the lowering, routing, fail-closed posture, and
diagnostics were verified correct (details below), and no existing test was
weakened — the only existing-test change
(`test/pascard/test_scalar_pkh_const.ml:364-371,1120-1131`) adds two
exhaustiveness match arms whose bodies repeat the prior `assert_failure`
text verbatim.

## Checks run (all by this reviewer, in the lane worktree unless noted)

1. **ACL / diff surface** — `git diff --name-only base..HEAD`:
   only `src/pascard/*`, `test/pascard/*`,
   `lanes/DP-REPORT.md`. Ledger/corpus/locked-fixture/work-order paths: 0
   files changed. Worktree WO-D-P.md byte-identical to the integration
   branch's copy (`diff` → WO IDENTICAL), so there are no mid-lane
   amendments to reconcile; the report's "No ACL amendment" (§6.2) is
   consistent with the diff.
2. **Serialized build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1`
   → BUILD_EXIT=0.
3. **Lane suite** — `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec .
   dune exec -j 1 test/pascard/test_output_datum_reads.exe` → exit 0:
   `.............................  Ran: 29 tests in 0.44 seconds.  OK`.
   Extended suite `test_scalar_pkh_const.exe` → exit 0: `Ran: 34 tests …
   OK`. The 29 cases are value-level (concrete ScriptContext Data,
   accept/reject on the escrow-ladder continuation, primitive-name
   assertions, exact line:col diagnostic pins) — WO done-clauses (a) (b) (c)
   all met.
4. **Pascard scope** — `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/pascard/` → exit 1 with exactly three failing cases:
   `flagship-envelope:5` (FC01 pretty ceiling exceeded 245323 > 30000),
   `threshold-v2:15`, `pascard-pc03-installed-api:0`. Base comparison at a
   clean detached worktree of ac04a625e (`/tmp/dp-base`, shared dune cache):
   `flagship-envelope` exit 1 (same assertion) and `threshold-v2` exit 1
   (:15,:16,:17,:18) → pre-existing; `pc03` exit 0 after `dune build
   @install` (3/3 OK) → lane-caused, per finding 4.
5. **Fixture pin check** — `shasum -a 256` of the five locked fixtures:
   `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
   .cabol`, `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196
   .pascard`, `964b9604a33cb4fe92b314b6f7ad171d4ae6b4cf52d00fab57f8e8f281f649d9
   .abas`, `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
   .karda`, `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5
   .clog` — identical to the report's recorded pins. Route exits:
   `exit=1` for cabol parse / pascard parse / adabasic parse / karda check /
   cardalog check — the recorded pre-lock rejection baseline, unchanged.
6. **Corpus spot-check (the one the report skipped)** — 8 pascard units from
   `examples/corpus-idiomatic/cardano-2026-08-29/`, run through the LANE's
   `dune exec pascard -- parse` and through the BASE worktree's binary:
   CU-001, CU-013, CU-017, CU-035, CU-048 exit 0 parsed-clean (names match
   baselines); CU-012 exit 1 `[PASC-P5-E010] unknown v2 requirement
   "Datum"` at 123:13 (matches baseline exactly); CU-201 exit 1
   `[PASC-E2001]` at 36:39 (matches); CU-207 exit 0 (baseline says exit 1 —
   pre-existing drift, finding 3). **base ≡ HEAD on all eight** — the lane
   changes no corpus artifact's route behavior.
7. **Additive-only (code reading)** — the D-P scan in
   `canonical_v2.ml:1920/1982` runs ahead of the VP scan and diverts only
   programs carrying `Output_datum_*` reads (a form that did not parse
   before); `No_output_datum_reads` falls through to the untouched
   pre-existing chain. The bridge branch (`surface_bridge.ml:171-343`)
   fires only on middle-component "tx" + "outputdatum"; all other
   `Ctx.Tx.…` shapes keep the pre-existing "only Datum.<field> references
   are supported here" error. Variant additions to `bytes_operand` /
   `int_operand` (`pascore.ml:234-268`) are pure constructors; every
   exhaustive-match site gained refusing arms, never accepting ones.
8. **Semantics vs constants** — `output_datum.ml`'s walk indices against
   `src/common/plutus_v3.ml`: TxInfo outputs=2 / valid_range=7 /
   signatories=8 (lines 23/28/29), TxOut Constr 0 datum=2 (143-148),
   OutputDatum inline tag=2 value idx=0 (154-159), Interval/Bound/Extended
   (115-132) — all correct. `validity_starts` (`output_datum.ml:421-500`)
   matches the backend's `validity_starts_core`
   (`src/backend/residual_sc_fragment.ml:4662-4681`) operand-for-operand:
   `PLt/PLte [deadline; eff]`, closure tag 1 = closed → eff = t, open →
   t+1, non-finite rejects. The per-output arity-pinning law
   (`output_arities`, `output_datum.ml:240-278`) mirrors R-P's
   `arm_max_redeemer_index` law (`canonical_v2.ml:1590-1602`). NoDatum /
   hash-only outputs hit the named missing-datum reject inside the read
   (`with_output_inline_datum`, `output_datum.ml:307-340`) — WO constraint
   3's fail-closed demand is met.
9. **Probe** — a top-level `case` in a read-carrying flat program is
   refused by the pre-existing `PASC-P5-E012` statement-shape gate before
   the route's own placement walk (CLI check, exit 1), so the route's
   defense-in-depth placement message is unreachable via the surface.
10. **Git laws** — the three lane commits carry no attribution trailers
    (`git log --format=full`); `family/dp-gap01` has no upstream ref
    (`for-each-ref` → empty upstream), never pushed; no tags.
11. **Report fact-checks** — `src/family_datums/` absent (D-S dependency
    true); register on the integration branch already ends at PAS-22 (two
    rows), so the proposed PAS-23 id is correct; the report is present,
    complete (all seven sections), and honest on the PC-03 movement and
    the composition limitations — the sole integrity defects are findings
    1 and 2.

Not run by this review: the full-repo serialized suite (the controller runs
it at merge per the dispatch; the report's §3.5 full-repo claims for
test/backend and test/ suites were not independently re-verified here), and
the golden-uplc / compile-examples gates (report §3.6 records byte-identical
base comparisons; not re-run).
