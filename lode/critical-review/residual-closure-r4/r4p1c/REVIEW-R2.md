verdict: ACCEPT
reviewer: GLM-5.3 (residual-closure r4 R4P1C round-2 focused re-review, fresh context)
date: 2026-10-13
scope: fix round for the round-1 REVISE at
`lode/critical-review/residual-closure-r4/r4p1c/REVIEW.md` (commit
`b8efd738c`). Reviewed the two fix commits on top of that dossier —
`8fba337a2` (code+tests: per-parse table reset, F1; write-guard
extension, F2) and `944afdbf3` (report fix-round corrections) — at lane
HEAD `944afdbf3`, worktree `/Users/angerman/Projects/zw3rk/cabol-r4p1c-res01`,
branch `family/r4p1c-res01`. I am neither the author nor the round-1
reviewer; every checkable claim below was re-derived with my own runs
in this session (post-fix at HEAD, pre-fix at a throwaway worktree of
`b8efd738c` with only the new test files applied).

## Verdict summary

Both round-1 blockers are genuinely fixed, and I proved it the strong
way: I reproduced BOTH original defects on the pre-fix binary with the
exact probe sources, then showed both absent on the fix HEAD binary
through the same real `cabol batch` route in one process. The write
guard now covers all three reachable parameter-write forms and, by my
enumeration of the full statement ADT, every identifier-writing form is
either refused or walked into; reads unchanged. The regression tests
are genuine (exactly the 5 new tests fail on pre-fix sources, all 252+63
pass at HEAD). The report's fix-round section is honest: it names the
two false round-1 claims with their mechanisms, keeps the round-1 text
as history, and the drafted CBL-41 law is now true as written. The
full-suite failure-set gate shows all 17 base signatures and 0 NEW
persistent (the one extra signature is the recorded moving-identity
reg-c07 flake, A/B-identical pre/post fix). Remaining items are the
controller-at-merge actions round-1 already ruled acceptable
(batch refuse-or-audit one-liners, WO ACL text repair, R4P1L report
heading) — none block this lane. ACCEPT.

## Finding-by-finding verification

### F1 (HIGH, cross-parse table leak) — FIXED, verified by A/B

- **Reset placement argument verified against the grammar.**
  `src/parser/parser.mly:625-627`: `program:` has exactly ONE
  production, `id_div = identification_division env_div =
  environment_division data_div = option(data_division) … EOF`. The
  reset (`r4p1c_reset_params ()`, a `Hashtbl.reset`) runs inside the
  `identification_division` reduction (parser.mly ~line 695). The only
  store is the `data_division` reduction (line 894, `Hashtbl.replace`);
  the only consume is the `program` rule (line 661,
  `Hashtbl.find_opt`). Since the single production begins with
  `identification_division`, its reduction provably precedes both the
  same parse's store and the consume; a parse that dies before the
  `identification_division` reduction can neither store nor consume, so
  no ordering exists in which a stale entry reaches a consume. `program`
  is the sole `%start`, and every `Parser.program` call site
  (`Parse.parse_string`, `parse_preprocessed`, `parse_file_raw`) runs
  under `with_parse_lock`/`parse_mutex` (`src/parser/parse.ml:40-44,
  85-90, 131-176, 215-222`), so the mutex claim holds.
- **Post-fix, defect absent (my runs, real CLI, one process).**
  Scratch sources in `/tmp/r4p1c-r2`: `sp_bare_params.cabol`
  (SCRIPT-PARAMETERS the only data-division content), `sp_bare_plain.cabol`
  (bare `DATA DIVISION.`, CARDANO-UPLC-V3), `sp_bare_midnight.cabol`
  (bare `DATA DIVISION.`, MIDNIGHT-ZKIR-V1).
  - `cabol compile sp_bare_plain.cabol` alone → exit 0,
    `(program 1.1.0\n(lam ctx_0`.
  - `cabol batch --verbose 'batchA/*.cabol'` [params then plain] →
    2/2 succeeded; `_build/batch/02_plain.uplc` vs the alone-compile:
    `cmp` clean, BYTE-IDENTICAL; `grep -c FEE_THRESHOLD` = 0; head is
    `(lam ctx_0` — no phantom binder.
  - `cabol batch --verbose 'batchB/*.cabol'` [params then Midnight] →
    the Midnight program parses CLEAN — no PARSE-045 anywhere — and
    fails only later at `[MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED]`.
    Order-independence control: batching the SAME Midnight program
    alone (`batchC`) fails with the identical backend error (the
    official ZKIR proof-runner gate chain is unavailable in this
    environment), and `cabol parse sp_bare_midnight.cabol` alone is
    exit 0. The failure is environmental and order-independent; the
    parse-stage contamination is gone.
- **Pre-fix, defect PRESENT (same probes, `b8efd738c` binary).**
  - `batch [params then plain]` → `_build/batch/02_plain.uplc` head
    `(program 1.1.0\n(lam FEE_THRESHOLD_0\n  (lam ctx_1`; `cmp` differs:
    `plain_alone.uplc _build/batch/02_plain.uplc differ: char 21, line 2`
    — exactly round-1's phantom-binder signature.
  - `batch [params then Midnight]` → `error: [PARSE-045]
    prefixB/01_params.cabol:8:3` raised while compiling
    `02_mt.cabol` — the cross-file coordinates into the OTHER file's
    SCRIPT-PARAMETERS entry, exactly round-1's spurious refusal.
- **In-process regression tests are genuine.** Pre-fix worktree
  (`b8efd738c` + only `test/test_call_cps.ml`/`test/test_features.ml`
  from `8fba337a2`): `test_call_cps.exe` → `Ran: 252 tests … FAILED:
  … Failures: 2`, and the two failures are exactly
  `:250 SP per-parse isolation: params program does not contaminate a
  later param-free compile` and `:251 … later Midnight parse`. At HEAD:
  252 OK. The tests ride the CLI's own parse→CPS→compile path twice in
  one process (`sp_compile`), i.e. the real contamination route.

### F2 (MEDIUM, write-guard holes) — FIXED, verified by probes + AST enumeration

- **Guard coverage.** `refuse_script_param_writes`
  (`src/cps/transform.ml:6224-6310` at HEAD) now refuses
  `InspectStmt { tallying }` (TALLYING counter), `InspectReplacingStmt
  { target }`, and `CallStmt { returning }` (option). Field shapes
  verified against the ADT (`src/common/ast.ml:231-240, 319-323`:
  `tallying`/`target` are plain identifiers, `returning` an
  `identifier option`). I enumerated the FULL statement ADT
  (IfStmt/EvaluateStmt/EvaluateMatchingStmt/PerformStmt/MoveStmt/
  MoveDisclosureStmt/AddStmt/SubtractStmt/ComputeStmt/InspectStmt/
  InspectReplacingStmt/ValidateStmt/AssertStmt/RejectStmt/
  RejectTransactionStmt/GobackStmt/AcceptStmt/DisplayStmt/StringStmt/
  UnstringStmt/SetStmt/SearchStmt/CallStmt/ExitCircuitStmt/
  ExitPerformStmt/ContinueStmt): every identifier-WRITING form is
  refused (the pre-existing destinations plus the three new ones);
  control forms recurse; the still-exempt forms
  (Validate/Assert/Reject/RejectTransaction/Goback/Display/Continue/
  Accept/ExitCircuit/ExitPerform) carry only read references
  (`validate_type`/`assert_type` are reads; Goback/Display take
  operands). The match is compiler-checked exhaustive, so the coverage
  argument is structural, not enumerative trust.
- **Nothing else changed behaviorally.** For param-free programs the
  guard short-circuits at `ctx.script_params = []` (unchanged); the
  parser diff touches only comments, one function definition and one
  action body — no grammar productions or precedence — so conflict
  counts are structurally unchanged (and the menhir build warnings are
  literally identical pre/post: `16 states … 26 shift/reduce
  conflicts`). Test files are pure additions (numstat 117/0 and 63/0).
- **My probes (real CLI, HEAD).**
  - `INSPECT FEE-THRESHOLD REPLACING ALL "X" BY "Y".` → exit 1, no
    artifact, `w_inspect_replacing.cabol:13:4: Script parameter
    FEE-THRESHOLD is a compile-time constant (SUB-PARAM-1: …)`.
  - `INSPECT TX-INFO TALLYING FEE-THRESHOLD FOR REDEEMER.` → exit 1,
    no artifact, same message at `:14:4` (statement start, column 4).
  - `CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING
    FEE-THRESHOLD.` → exit 1, no artifact, same message at `:11:4`.
  - Read-only control: the same CALL with `RETURNING MATCH-FLAG`
    (declared WORKING-STORAGE) → exit 0, artifact written, `lam
    FEE_THRESHOLD_0` leading binder (parameter read passes through).
  - MOVE regression: `MOVE OTHER-VAL TO FEE-THRESHOLD` → still exit 1,
    located SUB-PARAM-1 (the rewrite broke nothing).
  - Pre-fix binary: all three write forms exit 0 WITH artifacts
    (18550/18563/23410 bytes) — the round-1 defect, reproduced.
  - Pre-fix suite check: `test_features.exe` on the pre-fix worktree →
    `Ran: 63 tests … Failures: 3`, exactly `:60 SP INSPECT REPLACING
    into a parameter is a located refusal`, `:61 SP INSPECT TALLYING
    counter parameter is a located refusal`, `:62 SP CALL RETURNING
    into a parameter is a located refusal`. At HEAD: 63 OK.

### F3 (report corrections) — VERIFIED HONEST

`R4P1C-REPORT.md` now carries a dated "R1 fix round (2026-10-13 …)"
section at the top that: names §2.1's "Zero behavior change … proven by
the gates in §7" as FALSE with the full structural-key mechanism
(shared all-empty record → one physical Hashtbl key → consumed
find-only, never cleared; per-process gates cannot see same-process
contamination; remove-after-consume alone would not close the
mid-parse-failure leak); names §3's "writes to NAME | none — refused"
row and the CBL-41 draft's "never write it" as NOT true at round-1 HEAD
with the three compounding spellings and the TLet rebind mechanism
(including the honest correction that the TALLYING counter IS reachable
via `FOR <identifier>` — round-1's probe had a string literal in the
FOR slot); corrects the 4-vs-5 commit count; and re-verifies §2.3. The
round-1 text is kept verbatim below as history. I independently
confirmed the §2.3 re-verification: my batch run's params artifact
head is `(lam FEE_THRESHOLD_0` with ZERO BE-PARAM-AUDIT warnings — the
disclosed batch-verb limitation stands, controller one-liners still
wanted at merge. The drafted CBL-41 register law ("procedures read it
… and never write it") is TRUE at this HEAD per my guard enumeration
and probes above.

## Gates I ran (commands + tails)

1. **Build**: `direnv exec . dune build -j 1` at HEAD → exit 0
   (menhir warnings unchanged from pre-fix).
2. **Lane suites** at HEAD: `dune exec -j 1 test/test_call_cps.exe` →
   `Ran: 252 tests in: 0.69 seconds. OK` (exit 0);
   `dune exec -j 1 test/test_features.exe` → `Ran: 63 tests in: 0.14
   seconds. OK` (exit 0). Matches the +2/+3 claims.
3. **Full-suite failure-set gate**: `direnv exec . dune test -j 1
   --force` (single serialized run, 405 suite summaries) → normalized
   signatures = 18 = ALL 17 recorded base signatures present (`comm`
   missing-set EMPTY) + `reg-c07-lexer-columns:15`. Flake
   discrimination: 6 direct reruns of the suite show the identity
   MOVING (`:16`, `:16`, clean, `:16`, clean, `:16`) — the recorded
   moving-identity flake class; the same flake is A/B-identical on the
   pre-fix worktree (`:15`, `:16`, clean, clean, `:16`, clean). No
   driver-d2 signature appeared in my run at all. **0 NEW persistent.
   GATE PASSES.**
4. **Pins/routes**: `shasum -a 256` over the five
   `test/family/locked_fc01/family_vesting_claim.*` → all five hashes
   identical to the report §4 record; `cabol parse` on the locked
   cabol fixture exit 0. (The other four frontend executables were not
   rebuilt this session — the full-suite gate held the dune lock
   through the window and round-1 already verified all five routes at
   both ends; the lane's fix commits touch no frontend outside
   `src/parser` + `src/cps`, both cabol-only.)
5. **Pre-fix A/B** (throwaway worktree at `b8efd738c`, only the two
   test files from `8fba337a2` applied — the stash-A/B equivalence):
   build exit 0; `test_call_cps` 252 ran / 2 failures (exactly the two
   new SP-isolation tests); `test_features` 63 ran / 3 failures
   (exactly the three new located-refusal tests); the CLI probes above
   show both F1 defects and all three F2 holes on the pre-fix binary.
   Worktree removed afterwards; no orphaned processes remain
   (`ps -axo pid,etime,command | grep -E '[t]est_driver|[r]eg_C07|
   [d]une test'` empty).

## Residual notes (non-blocking)

- **NIT (comment precision, no behavior)**: the comment at the
  `data_division` store site (parser.mly ~line 886) says "[Parse]
  resets the table under [parse_mutex] at every parse entry" — the
  reset actually lives in the `identification_division` grammar action,
  not at Parse-module entry. Behaviorally equivalent (no consume can
  precede the reset, as argued above) and the two adjacent comments
  state the real hook correctly; fix opportunistically if the file is
  touched again. Not worth a round.
- **Controller-at-merge items carried from round-1 (unchanged,
  previously ruled acceptable)**: apply the proposed batch
  refuse-or-audit one-liners (finding 3); repair the WO-R4P1C ACL text
  (finding 4); correct R4P1L's report §1 heading (finding 4). The
  `>=`-on-raw-Data finding 5 remains a disclosed pre-existing class
  with the register text pinning the sanctioned consumption path.

## Conclusion

The two round-1 blockers are fixed with sound mechanisms, regression
coverage that provably fails pre-fix, gates green at the claimed
counts, and an honest fix-round report that names its own round-1
falsehoods. The lane deliverable plus fix round is ACCEPT-worthy; the
remaining actions belong to the controller at merge, as already
recorded.
