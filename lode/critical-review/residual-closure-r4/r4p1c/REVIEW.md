verdict: REVISE
reviewer: GLM-5.3 (residual-closure r4 P1 lane review, fresh context)
date: 2026-10-12
scope: lane R4-P1/cabol (SCRIPT-PARAMETERS spelling, CBL-41), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p1c-res01`, branch
`family/r4p1c-res01`, diff range `0412c7034673b1c1d9fa3e3fd0172cb743471b91..HEAD`
(`b4198dccd` spelling+CLI, `d87c37ff5` tests, `0261b3e5c` report,
`67352d85a` message tightening, `7025f719c` report HEAD record), against
`WO-R4P1C.md`, `COMMON-LAWS.md`, the committed SUB-PARAM-1 law
(STYLE-GUIDE.md:2129-2172) and the R4-P0 seam. The author was a
GLM-5.3-Flash worker; I had no access to its reasoning and re-derived
every checkable claim by running the real routes, suites and gates in
this session.

## Verdict summary

The claimed outcome — `shipped` — is TRUE at its core: the
SCRIPT-PARAMETERS spelling exists end-to-end with genuine applied-instance
value semantics, and I re-proved every SUB-PARAM-1 element the WO names
through the real CLI and the reference evaluator. The lane is also
unusually honest (four disclosed deviations, all verified accurate).
REVISE, not ACCEPT, because I found two real, fixable correctness
defects that the gates cannot see and the report's blanket safety claim
falsifies: (1) the parse-global carrier table leaks one program's
parameters into a different program compiled in the same process —
demonstrated twice through the public `cabol batch` route, once as a
silent artifact change of a param-free program and once as a spurious
located refusal of an unrelated Midnight program; (2) the "procedures
may never write a parameter" guard misses INSPECT REPLACING and CALL
… RETURNING, both of which compile and rebind the parameter binder. Both
are small localized fixes (per-parse table reset; extend the guard by
two/three statement forms) plus tests. Neither undermines the deliverable
itself; neither is concealment — the mechanisms are documented in plain
sight in the code comments with reasoning that is simply unsound.

## Findings (numbered, severity, evidence)

1. **HIGH — parse-global side table leaks parameters across programs in
   one process (additive-only violation on the batch route).**
   `src/parser/parser.mly:164-166` keys `r4p1c_params_by_division` by the
   `data_division` RECORD value; OCaml's polymorphic Hashtbl compares
   keys STRUCTURALLY, and the program rule consumes with
   `Hashtbl.find_opt` only — there is no `Hashtbl.remove` anywhere
   (`src/parser/parser.mly:634`; the store is
   `src/parser/parser.mly:862`). A SCRIPT-PARAMETERS program whose data
   division is otherwise empty stores the entry under
   `{working_storage=[]; ledger_storage=[]; witness_storage=[];
   linkage_records=[]}` (`src/common/ast.ml:497-503`); any LATER program
   in the SAME process with a bare `DATA DIVISION.` (all sections
   optional in the grammar) produces a structurally equal key and
   silently inherits the earlier program's parameters. Demonstrated
   through the public `cabol batch` route this session:
   - *Silent artifact change*: an ACCEPT-only plain program
     (`DATA DIVISION.` + procedure, no sections) compiled alone emits
     `(program 1.1.0\n(lam ctx_0 …`; the identical source compiled in a
     two-file batch AFTER a params-only program emits
     `(program 1.1.0\n(lam FEE_THRESHOLD_0\n  (lam ctx_1 …` —
     `cmp` differs — a phantom leading binder it never declared, with no
     warning, because batch builds its own config without
     `script_params` (`src/batch_compile.ml:26-70`), so the curried
     non-deployable form is emitted silently.
   - *Spurious refusal*: a plain MIDNIGHT-target program (bare
     `DATA DIVISION.`) parses and compiles alone; in a batch after the
     params program it is REFUSED with
     `error: [PARSE-045] mt/z9494.cabol:8:3: SCRIPT-PARAMETERS requires
     COMPILER-TARGET. CARDANO-UPLC-V3 …` — the diagnostic points into
     the OTHER file's source.
   The code comment's safety argument (`src/parser/parser.mly:161-162`:
   "a failed parse can never leak its section into a later program (the
   key dies with the failed AST)") is unsound: structural keys are
   values, not identities, and Hashtbl entries do not die with the AST.
   This falsifies the report's §2.1 blanket claim "Zero behavior change
   for any program without the section, proven by the gates in §7" —
   the gates are per-process and cannot see same-process contamination;
   my own per-process A/B compiles DO pass byte-identical (check 6
   below). COMMON-LAWS Additive-only (l.59-66: "Existing programs keep
   parsing/checking/compiling to the same result") is violated whenever
   a bare-`DATA DIVISION.` program follows a params-only program in one
   process. The same-process exposure is real today via `cabol batch`
   and any multi-parse host (tests, watch). Fix direction: reset the
   table per parse (a remove-after-consume alone still leaks after a
   mid-parse failure — the comment's own scenario), or key by a fresh
   per-parse identity. Add a regression test: batch a params-only
   program before a bare-`DATA DIVISION.` program and assert the second
   artifact is byte-identical to its alone-compile.

2. **MEDIUM — the SUB-PARAM-1 write guard misses INSPECT REPLACING and
   CALL … RETURNING; the drafted register law would be false as
   written.** `refuse_script_param_writes`
   (`src/cps/transform.ml:6223`) covers MOVE/ADD/SUBTRACT/COMPUTE/
   STRING/UNSTRING/SET/PERFORM VARYING/VARYING-MAP/SEARCH VARYING
   targets, but its catch-all exempts `InspectStmt _ |
   InspectReplacingStmt _ … | CallStmt _`
   (`src/cps/transform.ml:6288-6291`). Both forms compile to exit-0
   artifacts this session: `INSPECT FEE-THRESHOLD REPLACING ALL "X" BY
   "Y".` and `CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING
   FEE-THRESHOLD.` (real CLI, `Wrote …`, exit 0). Both lower to a `TLet`
   that rebinds the parameter's binder — `src/cps/transform_validate.ml:1944`
   (`TLet (target_var, …)` "rebind [target_var] … so the mutation
   propagates") and `src/cps/transform.ml:4249` (`TLet (result, …)` for
   CALL RETURNING) — i.e. a procedure CAN write a compile-time constant
   through these spellings, contradicting the lane's own law
   (`src/common/ast.ml:763-766` "procedures may read it as raw Plutus
   Data … but never write it"; report §3 semantics-table row "writes to
   NAME | none — refused"; the CBL-41 draft: "procedures read it … and
   never write it"). INSPECT TALLYING with the parameter as tally
   counter is not reachable (syntax error — verified). Fix: add
   InspectReplacingStmt target, InspectStmt tallying counter, and
   CallStmt returning to the guard, with located-refusal tests.

3. **LOW — batch verb: parameterized programs silently compile to the
   curried non-deployable form, no audit warning.** Disclosed accurately
   by the report (§2.3, with proposed one-liners for the controller):
   `compile_cardano_file` (`src/batch_compile.ml:26-70`) builds its own
   `Backend_config` without `script_params`, so `check_declared_binders`
   passes trivially and there is no BE-PARAM-AUDIT warning on the batch
   path (I verified the batch output shows none). The compile verb — the
   mission's target — is correct (unconditional warning verified,
   `src/cabol.ml:396-404`). Acceptable as a disclosed, scoped limitation
   if the controller applies the proposed fix at merge; it compounds
   with finding 1 (silent contamination on the same route).

4. **LOW — controller-side WO/commit-message mismatch on the CLI-trio
   ACL (not a lane honesty defect).** The report §2.2 cites "the
   dispatch extended the ACL to the CLI surface the mission wires … per
   commit 0412c7034". The fork commit's MESSAGE claims "R4P1C ACL
   extended to the CLI surface … (src/cabal.ml, src/cli_args.ml,
   src/cli_support.ml)" but its actual WO diff only fixes the
   SUB-PARM→SUB-PARAM-1 typo; the WO ACL text at the fork AND at
   controller HEAD `affc708fe` still reads
   `src/parser/, src/cps/, src/test_move_parse.ml, test/…, your report`
   (verified: `git show 0412c7034 -- …/WO-R4P1C.md`;
   `git grep cli_args affc708fe -- …/work-orders/` → no hits). The
   review dispatch sanctions the CLI trio explicitly, and the WO mission
   text itself mandates the wiring ("the CLI flag exposure is THIS
   wave's to wire per the P0 realignment"), so I rule the excursion
   accepted on mission-scope grounds — but the controller should repair
   the WO text at merge so the sanction is where workers read it.

5. **LOW — `>=` directly on a raw-Data parameter compiles without
   refusal.** `IF FEE-THRESHOLD IS GREATER THAN OR EQUAL TO 100` compiles
   to exit 0 (verified). The report §7 discloses this as the generic
   data-bound path with no auto-unwrap, and I verified the identical
   behavior exists at BASE for a LINKAGE USAGE DATA name
   (`IF REDEEMER >= 100` compiles at `0412c7034`) — pre-existing class,
   not a new hazard; the register text pins the data-constr family as
   the sanctioned consumption. Acceptable as scoped; a located refusal
   steering to the data-constr family would be better.

6. **INFO — report claims verified true (sample).** The pre-existing
   CALL-arg undeclared-identifier gap (§2.4) reproduced at the BASE
   commit (`[BE-CPS-WF] Free variable in CPS (compiler bug):
   TOTALLY-UNDECLARED`); the batch one-liner is exactly
   `params_sidecar = None` (`src/batch_compile.ml:348`); the AST-carrier
   exhaustion argument checks out against the code (LINKAGE's
   single-01-as-ctx contract, WS TLet default-init semantics, Midnight's
   ledger/witness ownership). Minor: report l.5-7 says "4 lane commits"
   while the branch carries 5 (`7025f719c` on top, the report-HEAD
   record itself).

## Disclosed ACL excursion rulings (each against WO mission + COMMON-LAWS)

- **R4P1C `src/common/ast.ml{i}` carrier (`program.script_parameters`)**
  — **ACCEPT.** The mission mandates a new preamble section carried to
  the compiler; `program` is the only honest carrier and the in-ACL
  alternatives are documented exhausted with code-grounded reasons
  (report §2.1; I verified the LINKAGE/WS/ledger claims against
  `src/cps/transform_context.ml`, `linkage_role.ml`, midnight usage).
  The change is one purely-additive record field; `parser.mly` builds
  the only full `program` literal in the tree (verified in the diff);
  `[]` for every program without the section. COMMON-LAWS Additive-only
  holds per-process (check 6). Note: finding 1 lives in the SIDE TABLE
  inside `parser.mly` (an in-ACL file), not in this excursion — the
  excursion itself is sound.
- **R4P1C `src/batch_compile.ml` one-liner** — **ACCEPT.** Mechanically
  forced by the `compile_options` field addition the mission's CLI
  wiring requires; semantics-preserving; disclosed (report §2.2). The
  underlying batch gap is finding 3.
- **R4P1C CLI trio `src/cabol.ml`, `src/cli_args.ml{i}`** — **ACCEPT.**
  The diffs are strictly the seam/flag/audit/target-guard wiring the WO
  mission names ("the frontend's compile invocation accepts the sidecar
  flag, threads Backend_config.script_params"): `--params` flag
  (`src/cli_args.ml:202-204`), compile-verb gating
  (`src/cli_args.ml:351-355`), sidecar read + `Apply_params.parse_and_bind`
  + fail-closed exits (`src/cabol.ml:306-337`), unconditional
  BE-PARAM-AUDIT warning (`src/cabol.ml:396-404`), BE-PARAM-TARGET
  Midnight guard (`src/cabol.ml:447-459`). Nothing beyond mission scope;
  `src/cli_support.ml` (in the sanctioned list) was not needed and not
  touched. Sanction recorded in the dispatch; the WO-text defect is
  finding 4.
- **R4P1P `examples/pascard/ox_e10_parse_api_client.ml` one-line pin**
  — **ACCEPT.** Grounds verified: the in-ACL gate test
  `test/pascard/test_ox_e10_installed_client.ml:23` compiles this client
  against the installed facade, and the client's type annotation pins
  `Pascard.compile_source`'s signature; the R4P1P mission extended that
  signature (`?params_sidecar:string * string`, an optional — additive —
  argument). The re-pin keeps the pinned surface exactly with the new
  parameter added (assertion strength preserved); disclosed at
  R4P1P-REPORT §6.1 with its commit (`cda9ef181`). This is the
  sanctioned additive-convention pin species.
- **R4P1L root `Makefile` + `test/golden/params/cardalog_min_total_25.{uplc,sidecar.json}`**
  — **ACCEPT the excursion class; the report's §1 blanket claim is
  inaccurate and must be corrected at merge.** The Makefile change adds
  exactly the COMMON-LAWS-mandated mechanical golden
  regeneration/check targets ("Regenerate goldens mechanically (Makefile
  targets), never hand-edit" — Value-level section), mirroring the
  existing R4-P0 `test-r4p0-params-golden` pattern; the committed
  goldens are the determinism evidence the mission demands
  ("same sidecar = byte-identical applied artifact"), in the established
  `test/golden/params/` location, disclosed in the report body
  (R4P1L-REPORT l.204-206, l.233-234, l.493-494). DISCREPANCY ruled
  explicitly as asked: report line 28's §1 heading claims "all inside
  the ACL: src/cardalog/, test/cardalog/, report" — FALSE as a blanket
  statement (the diff also touches the root Makefile and
  `test/golden/params/`), while line ~324 enumerates the Makefile and
  the body discloses the goldens; the heading overclaims and should be
  fixed. I did not re-run R4P1L's golden targets (that lane's own
  reviewer's scope); the ruling here is on the excursion class and the
  report discrepancy.

## Checks I ran (commands + output tails)

1. **Lane scoped suites** (this worktree, DUNE_CACHE=enabled):
   - `dune exec -j 1 test/test_call_cps.exe` → `Ran: 250 tests in: 0.79
     seconds. OK` (report claims 250 — matches; +12 SP tests).
   - `dune exec -j 1 test/test_features.exe` → `Ran: 60 tests in: 0.16
     seconds. OK` (report claims 60 — matches; +17 SP tests).
   The value-level tests are real: sidecar 42 ACCEPTS / 43 REJECTS on
   the same source through the reference CEK; determinism (same sidecar
   → byte-identical uplc_text, equal fingerprint+digest; different
   value → different both); applied instance keeps only the ctx binder;
   swapped sidecar → BE-PARAM-NAME located in the sidecar file; audit
   form → Params_audit + curried binder + BE-PARAM-AUDIT; param-free →
   no params stamp; exact code/line/column on 14 malformation cases.
2. **Real-CLI SUB-PARAM-1 verification** (built binaries, this session):
   - `cabol compile fee_lock.cabol -o fee42.uplc --params fee42.json`
     → exit 0; artifact contains `(con data (i 42))`; head is
     `(program 1.1.0\n(lam ctx_1`; second run with same sidecar →
     byte-identical (`cmp` clean); fee 43 → different artifact
     containing `(i 43)` (hash-after-apply distinguishes instances).
   - No sidecar → `warning: [BE-PARAM-AUDIT] declared-unvalued script
     parameters [FEE-THRESHOLD]: the emitted curried audit form is NOT
     deployable …` + curried `lam FEE_THRESHOLD_0` kept; exit 0.
   - Wrong name → `wrong.json:1:28: error: [BE-PARAM-NAME] …`, exit 1;
     count mismatch → `BE-PARAM-ARITY`, exit 1; bad hex →
     `BE-PARAM-DATA`, exit 1; missing file → `BE-PARAM-SIDECAR`, exit 1;
     swapped two-param order → `BE-PARAM-NAME … out of order: expected
     FEE-THRESHOLD (declaration order), found OWNER-PKH`, exit 1;
     sidecar entries on a param-free program → `BE-PARAM-ARITY …
     declares 0`, exit 1 (fail-closed both directions).
   - Parse refusals located: `PARSE-043 …:8:3` (VALUE), `PARSE-001
     …:7:0 Expected SCRIPT-PARAMETERS, got SCRIPT-PARAMTER`,
     `PARSE-045 …:8:3` (Midnight), MOVE into param →
     `move_param.cabol:34:4: Script parameter FEE-THRESHOLD is a
     compile-time constant (SUB-PARAM-1: …)`, exit 1.
   - `cabol run … --params …` → `Error: --params is only valid with the
     compile command`, exit 1 (verb gating).
3. **Write-guard hole probes** (finding 2): `CALL "data-equals" USING
   FEE-THRESHOLD 42 RETURNING FEE-THRESHOLD.` → exit 0, artifact
   written; `INSPECT FEE-THRESHOLD REPLACING ALL "X" BY "Y".` → exit 0,
   artifact written; `INSPECT … TALLYING FEE-THRESHOLD …` → syntax
   error (not reachable).
4. **Cross-parse leak probes** (finding 1, via `cabol batch`):
   params-only program + bare-`DATA DIVISION.` program in one batch,
   params program first (order confirmed via `--verbose`): plain
   artifact head becomes `(lam FEE_THRESHOLD_0 (lam ctx_1` and `cmp`
   against its alone-compile DIFFERS; separate run with a plain Midnight
   program → `error: [PARSE-045] mt/z9494.cabol:8:3 …` (other file's
   location), batch reports `1/2 succeeded`.
5. **Fixture pins + routes**: `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → all five hashes identical to the report's §4 record;
   `cabol/pascard/adabasic parse` + `karda/cardalog check` → all exit 0.
6. **Additive-only A/B** (base `0412c7034` built in a throwaway worktree
   vs lane HEAD, same programs): `b_plain.cabol`,
   `test/contracts/always_accept.cabol`, `amm_demo.cabol`,
   `amm_stage2.cabol` → all byte-identical (`cmp` clean); locked-fixture
   compile refusal → exit 1 at both, stderr byte-identical.
7. **Full-suite failure-set gate** (`DUNE_CACHE=enabled direnv exec .
   dune test -j 1`, full run): 18 unique failing signatures = the 17
   base signatures ALL present (`comm` against
   `base-test-failures.txt`: missing set empty) + `driver-d2:2`
   (`route-timeout: r000: route exceeded 1.000 seconds`). Flake
   discrimination reruns: `dune test -j 1 test/family_driver --force` →
   d2:2 GONE, d2:33 (`timed out waiting for …/child.pid`) appears; again
   → d2:12. Moving identities = the recorded load-sensitive flake class.
   A/B at BASE (`dune build test/family_driver/test_driver_d2.exe` +
   run, `/tmp/r4p1c-review/base`): base flakes too, identities :49/:47.
   **0 NEW persistent signatures. GATE PASSES.**
8. **Route sweep**: `python3 scripts/test/family/route_sweep.py --langs
   cabol` → `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0` — matches
   the report; no REGRESS.
9. **Orphaned processes**: at review time, 9 `test_driver_d2.exe`
   processes were live — all cwd `/private/tmp/r4p1c-review/base`, i.e.
   MY OWN A/B run's children (the known d2 child-drain class), not the
   lane's; I terminated them (my processes only). Final check: `ps -axo
   pid,etime,command | grep -E '[t]est_driver'` → no matches; no
   processes from the lane's scratch runs remain.
10. **Law-compliance spot checks**: diff touches only WO-ACL paths +
    the sanctioned excursions + the report (numstat verified; test files
    pure additions 499/0 and 238/0 — no pinned test modified anywhere,
    so no capability-flip questions arise); no `Co-authored-by`/trailers
    in any of the 5 commit messages; lane branch has no upstream
    (never pushed); corpus ledgers/migration-ledger/locked-fc01/style
    registers untouched by the diff; PARSE-043/044/045/046 are genuinely
    new codes (zero hits at the fork); REGISTER PROPOSAL CBL-41 present,
    verbatim-ready with DO/DON'T, correctly numbered against the
    `sections/cabol.md` tail (CBL-40) and free at both the fork and
    controller HEAD `affc708fe` (verified `git grep`; PAS-26/ABA-35/
    KRD-29/CLG-28 also free at controller HEAD).

## Required fixes for the next round (REVISE → re-review)

1. Reset `r4p1c_params_by_division` per parse (or equivalent per-parse
   isolation) so a later program in the same process can never inherit
   an earlier program's parameters; add the batch regression test from
   finding 1 (params-only program before a bare-`DATA DIVISION.`
   program; assert byte-identity with the alone-compile, and no
   cross-file PARSE-045/044).
2. Extend `refuse_script_param_writes` to INSPECT REPLACING targets,
   INSPECT TALLYING counters, and CALL … RETURNING targets, with
   located-refusal tests (finding 2).
3. (Controller, at merge) apply the report's proposed batch
   refuse-or-audit one-liners; repair the WO-R4P1C ACL text
   (finding 4); correct R4P1L's report §1 "all inside the ACL" heading.

The SUB-PARAM-1 core, the CLI seam, the diagnostics quality, the test
quality and the register proposal all stand; with findings 1-2 fixed
this lane is ACCEPT-worthy.
