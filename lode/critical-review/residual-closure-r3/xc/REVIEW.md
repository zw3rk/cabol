verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

Lane XC (cabol, R3 wave 2: certifying / voting / proposing). Worktree
`/Users/angerman/Projects/zw3rk/cabol-xc-res01`, branch `family/xc-res01`,
diff range `320b75b988e8349b6680b49322d3a8aaf03a2ee8..HEAD` (2 commits:
8dc0e8044 tests, 77c89c396 report). Reviewed 2026-10-12.

# Verdict summary

The claimed outcome — **all three purposes closed as SHIPPED,
evidence-only, zero compiler change** — is TRUE and I reproduced every
load-bearing leg of it independently, including with probe sources and
fixture values of my own (different indices, opposite tag polarities,
different legs from the lane's). The diff is exactly two files:
`test/test_call_cps.ml` (+608/−0) and `lanes/XC-REPORT.md` (+440/−0).
The boundary semantics (preamble S-02A arms, per-purpose identity gate,
generic data-constr value legs, FAM-2 own-identity rejects) all pre-exist
at the base commit — verified in code and by live probes — so
"evidence-only" is the honest and correct SHIP form for this lane, exactly
as MC-REPORT §8.3 predicted ("their remaining boundary work is the value
legs … not the identity gate"), and the wave-2 evidence fills the gap the
register previously had.

# Findings (numbered, with severity)

1. **[LOW — report prose precision] §1's wrong-purpose count says 22;
   the correct count is 25.** XC-REPORT.md:57-58 says "all 22
   wrong-purpose spellings of the five cert/vote/prop names" and
   XC-REPORT.md:435 says "22-combo wrong-purpose probes (at base)",
   while §4 (:181-183) and the commit message correctly say 25
   (5 names × 5 non-owning purposes; the tests pin 2×5 + 1×5 + 2×5 = 25,
   test/test_call_cps.ml:12522-12577 at HEAD). The pinned coverage is
   the superset and is green, so nothing is hidden — the prose count is
   simply wrong arithmetic in two places. Not merge-blocking.

2. **[NEGLIGIBLE — citation drift] parser arm line range off by a few
   lines.** XC-REPORT.md:36-37 cites parser.mly:466-469 for the
   CERTIFYING/VOTING/PROPOSING arms; the actual arms are
   src/parser/parser.mly:469,471,472 (466-469 covers
   SPENDING/MINTING/CERTIFYING/REWARDING; the Spending default at :436
   is cited correctly). Cosmetic.

3. **[INFORMATIONAL, pre-existing at base — not a lane item] bare
   `cabol cps` on a wrong-purpose program exits 2 with an uncaught
   `Transform_error` exception** (fail-closed, no output artifact) while
   `cabol compile` prints the exact located diagnostic and exits 1
   (verified with my own probes, below). CLI route UX inconsistency that
   predates this lane; the WO's located-diagnostics law is satisfied on
   the compile route. Noting for the controller; no action required for
   this merge.

4. **[VERIFIED-SUBSTANTIVE, not a defect] the §4 test tail embeds a
   worker annotation inside the code block** — "OK (24 new XC, 215
   before)" (XC-REPORT.md:197-201). The raw OUnit output is
   "Ran: 239 tests … OK"; 215+24=239 checks out and my own runs agree
   (239 tests, OK, twice). Disclosed gloss, not fabricated output.

No law violations found: no ACL breach, no pinned-test weakening (the
diff is purely additive — 0 deleted lines anywhere), no fixture or
golden writes, no corpus-ledger/register edits, no attribution trailers,
no push, no hidden limitations (the report's honest-boundary §2 matches
exactly what the tests do and do not pin).

# Dimension A — law compliance (PASS)

- `git diff --numstat 320b75b..HEAD`: only
  `lode/…/lanes/XC-REPORT.md` (440/0) and `test/test_call_cps.ml`
  (608/0). Both are WO-ACL paths (WO-R3-XC.md:43-44). `src/parser/`,
  `src/cps/` untouched — matching the report's "zero compiler change"
  claim (XC-REPORT.md:105-106).
- No pinned-test updates at all → no capability flips required; nothing
  deleted or weakened (0 deletions in numstat).
- Fixture pins byte-identical, verified by shasum this session:
  `e04afa5e…` cabol, `3a8ae2ce…` pascard, `964b9604…` abas,
  `ad279f33…` karda, `a806be07…` clog — identical to XC-REPORT.md:267-271;
  `git diff 320b75b..HEAD -- test/family/locked_fc01/` = 0 lines.
- Five locked-fixture routes all exit 0 at the lane head (run this
  session): cabol parse / pascard parse / adabasic parse / karda check /
  cardalog check on `test/family/locked_fc01/family_vesting_claim.*`.
- Commits: plain messages, no trailers of any kind (full %B read);
  `family/xc-res01` has no upstream configured (not pushed); parent of
  8dc0e8044 = 320b75b988… (branch point claim true, XC-REPORT.md:3-5).
- Corpus ledgers / style-guide register files untouched (numstat);
  no dispositions file, sanctioned by the WO ("no coverage rows owned —
  dispositions N/A", WO-R3-XC.md:47-49).

# Dimension B — outcome honesty (PASS; shipped claim TRUE)

The boundary exists with value-level semantics per purpose, and the
wrong-purpose / malformed behavior is fail-closed — all reproduced with
my own sources and fixtures, compiled against the worktree's own
libraries (`/tmp/xc-review/probe.ml`, parse → Transform →
Cabol_backend.Compile → Eval_reference CEK — the same harness shape as
the lane's xr_eval, test_call_cps.ml:10699-10751):

- accept legs on MY OWN values (not the lane's fixtures): certifying
  index-1 + deregistration-tag-1 → accept; voting DRep-voter (tag 1 —
  opposite polarity from the lane's committee test) → accept; proposing
  index-3 + deposit exactly 42 → accept. PASS ×3.
- policy-reject legs differing in one leg each: cert index 2 / cert tag
  0; vote committee tag 0; prop deposit 41. PASS ×4.
- wrong-purpose runtime fail-closed per purpose on MY OWN ScriptInfo
  shapes: cert program vs MINTING (Constr 0), REWARDING (Constr 2),
  PROPOSING (Constr 5); vote program vs SPENDING (Constr 1); prop
  program vs REWARDING, CERTIFYING — all reject ("error term" at the
  S-02A tag gate, before any policy leg). PASS ×6.
- malformed ScriptInfo fail-closed per purpose on MY OWN shapes: cert
  arity-3 / arity-0 / bytestring index ("tailList: empty list",
  "unIData: expected I Data"); vote arity-2 / arity-0; prop arity-1 /
  bytestring index. PASS ×7.
- DON'T-hazard claim of XC-REPORT.md §1/:86-93 verified live:
  `data-constr-field-bytes` straight on CURRENT-CERTIFICATE field 0
  (a Credential Constr) rejects with "unBData: expected B Data" — the
  machine-fault the register row warns about. PASS ×1.

Compile-gate probes (CLI, my own sources, /tmp/xc-review/cli/):
`cabol compile` on CURRENT-VOTER under MINTING, CURRENT-PROPOSAL under
REWARDING, CURRENT-CERT-INDEX under PROPOSING, and `own-script-hash`
under CERTIFYING (FAM-2) — all four exit 1, write no artifact, and print
the exact located diagnostic naming the owning purpose at 12:8, e.g.
"CURRENT-VOTER requires SCRIPT-PURPOSE. VOTING. (the voter exists only
in Voting ScriptInfo); MINTING ScriptInfo carries no voter" — identical
to the pinned strings in test/test_call_cps.ml:12522-12577.

FAM-2 verified in code and live: `ic_require_own_identity_purpose`
(src/cps/transform.ml:3160-3175) rejects the I-C own-identity forms
under Certifying/Voting/Proposing ("ScriptInfo carries no own
credential"); the I-C wrong-purpose pins exist at
test/test_call_cps.ml:10046-10061 and ran green in the 239.

Wave-1 minting regression (no regression of the banked lanes):
- `dune exec test/test_call_cps.exe`: **"Ran: 239 tests in: 0.85
  seconds. OK"** — includes the 17 wave-1 mcm registrations plus the
  mc/XR/I-C tests.
- Sweep: `python3 scripts/test/family/route_sweep.py --langs cabol` →
  **"sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0"**, exit 0; my own
  per-row comparison of current_exit against sweep-r3w1-final.jsonl:
  **0 mismatches** over all 154 cabol rows.

Failure-set gate (REQUIRED): full serialized suite
`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` at the lane
head, exit 1 overall (base failures present, as at base). Extracted
failing-signature set = **exactly the 17 recorded base signatures**
(a4g-fc05-residual:12; adabasic-installed-api:{0,1,8}; constant
provenance:{6,7}; CPS producer seams:{0,1,10,11,12,13};
flagship-envelope:5; lsp_compile_helper:5; pascard-pc03-installed-api:0;
test_blaster_theorem_keywords:2; threshold-v2:15) **plus
reg-c07-lexer-columns:15** — the documented collision-sensitive
shared-temp-file intermittent (test/reg_C07_lexer_columns.ml:616-619,
633: fixed `$TMPDIR/reg-c07-fix3.cabol` reused across FIX3 tests;
untouched by this lane). Notably my run's failing member is :15 while
the worker's lane-head run showed :16 and their base-scratch also :15 —
the varying member is direct corroboration of the documented
intermittence. One-rerun discrimination per the gate law: standalone
`dune exec test/reg_C07_lexer_columns.exe` → **"Ran: 17 tests in: 0.14
seconds. OK"**, exit 0. **0 NEW persistent signatures.** (My full run
executed under host load 23→67 with five Thursday-vintage stuck
test_driver_d2.exe processes and four sibling lane-reviewer suites
running; no driver-d2/d3 route-timeout signatures appeared in my run —
the worker's contended-run-2 story is credible under exactly these
conditions, and their quiet run 1 matches my result set.)

# Dimension C — implementation correctness (PASS)

- No compiler code changed, so correctness review = (a) the evidence
  tests are correct and (b) the tested semantics genuinely live in the
  substrate at base. Both verified:
  - Preamble arms at HEAD = base (src/cps/transform.ml:5490-5516
    Certifying tag/arity/index-roundtrip gates; :5530-5542 Voting;
    :5543-5569 Proposing; ScriptContext/TxInfo gates :5572-5599) —
    landed pre-campaign (commit bd5981404 "fix(cps): guard V3 purpose
    and outer shapes", per `git log -S`).
  - The identity gate `require_scriptinfo_name_purpose`
    (src/cps/transform_expr.ml:260-287, called first in
    transform_identifier :288-289) covers all five cert/vote/prop names
    (:264-268) — landed by the wave-1 MC lane, merged before dispatch.
  - The value legs ride the generic data-constr family
    (src/cps/transform.ml:4208-4211 dispatch; the lane's DO/DON'T
    two-level credential walk is the honest shape — my probes confirm
    both the sanctioned walk and the DON'T fault).
- The 24 new tests are correct OCaml, all registered in the suite
  (24 `let test_xc_` = 24 `"test_xc_…"` registrations), pure in-memory
  (no golden/fixture writes), and `xr_expect_reject` explicitly refuses
  to count an evaluator `Unsupported` as a rejection
  (test_call_cps.ml:10744-10751) — no faked gates.
- Wire shapes follow the CU-166 banner's law (only load-bearing indices
  pinned): CU-166 LIMITATIONS.md:14 ("Certificate tags 4..7 … not
  asserted … only the source-hardcoded 0..3 … are load-bearing") and
  :42 (Delegatee/DRep indices from the repo's own drivers) — exactly as
  cited by the report.
- No worker-disclosed incidents in this lane's report (§5 contention is
  environmental; its conditions reproduced during my review).

# Dimension D — test quality + report honesty (PASS)

- Value-level, not structural smoke: every accept/reject case runs the
  full pipeline into the reference CEK on concrete hand-built V3
  fixtures; each reject fixture differs from its accept fixture in
  exactly one leg (verified by reading each fixture in the diff, and by
  my own single-leg-differing probes).
- Located diagnostics pinned at full strength:
  `vc_expect_located_error` asserts exact message + exact line + exact
  0-based column + filename (test/test_call_cps.ml:7890-7910); the
  S-02A TError strings are pinned at CPS level via `vc_contains_terror`
  (walks the CPS term) with the disclosed I-C/T-C convention that the
  backend lowers TError to bare UPLC error — the CEK-level fail-closed
  behavior is separately asserted by the runtime reject tests.
- Over-gate guard: the three own-purpose policies compile through the
  full backend (`vc_expect_compiles`), and my own policy sources pass
  parse/cps/compile (18394-byte UPLC written for my cert policy).
- Dead-code leg: the wrong-purpose MOVE results are never read — the
  spelling is the refusal, DCE-irrelevant (test comments and
  XC-REPORT.md:61-62, :181-183).
- REGISTER PROPOSAL: CBL-40 present and correctly numbered. Controller
  HEAD register (`sections/cabol.md`, main repo d7605a38f): CBL-39
  (line 1407) is the tail row; `grep -c "CBL-40"` = 0 → CBL-40 is free;
  no same-stage sibling writes cabol's register this wave. The proposal
  follows the MC/CBL-39 idiom (boundary statement → gates → identity
  names → FAM-2 → gate reference → DO oracle → DON'T), and its DON'T
  list carries the verified two-level credential walk and the
  load-bearing-index law.
- Report claims match the diff everywhere except findings 1-2 (prose
  count 22 vs pinned 25; a 3-line citation drift) — no substantive
  dishonesty; admitted limitations (§2's no-dedicated-CALL-probes,
  txInfo-side views deferred to R4, unpinned tags 4-7) are true and
  scoped.

# Checks run (commands + result tails)

1. `git log --oneline 320b75b..HEAD` → 2 commits; `git diff --numstat`
   → 2 files, 0 deletions; `git rev-parse 8dc0e8044^` → 320b75b…;
   `git log --format=%B` → no trailers; `git branch -vv` /
   `rev-parse --abbrev-ref @{upstream}` → no upstream.
2. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
3. `DUNE_CACHE=enabled direnv exec . dune exec -j 1
   test/test_call_cps.exe` → "Ran: 239 tests in: 0.85 seconds. OK"
   (report claimed 239 OK).
4. Reviewer CEK probe (own sources/fixtures, compiled against
   `_build/default/src` archives incl. zarith/yojson/digestif/eqaf):
   21/21 PASS (3 accepts on own values, 4 policy rejects, 6
   wrong-purpose runtime rejects, 7 malformed-ScriptInfo rejects, 1
   DON'T-hazard fault) — full per-line output in this review session's
   transcript.
5. CLI gate probes ×4 (`cabol compile` on wrong-purpose / FAM-2
   sources) → all exit 1, no artifact, exact located messages at 12:8.
6. Route checks on own cert policy: parse 0 / check 0 ("Check passed
   (source).") / cps 0 / compile 0 (18 KB UPLC).
7. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` →
   five hashes identical to the report's pins; locked-dir diff = 0.
8. Five locked routes (cabol/pascard/adabasic parse; karda/cardalog
   check) → all exit 0.
9. `python3 scripts/test/family/route_sweep.py --langs cabol --out …`
   → "sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0", exit 0; per-row
   current_exit comparison vs sweep-r3w1-final.jsonl → 0 mismatches.
10. Full gate: `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`
    → overall exit 1; failing-signature set = the 17 base signatures +
    reg-c07-lexer-columns:15; discrimination rerun
    `dune exec test/reg_C07_lexer_columns.exe` → "Ran: 17 tests in:
    0.14 seconds. OK". 0 NEW persistent signatures.

Checks I could not run: none material. (dune utop in this environment
rejects even Stdlib when piped — worked around by compiling the probe
directly against the worktree's built archives; noted for other
reviewers.)

# Recommendation

Merge. The two LOW/NEGLIGIBLE prose findings (1-2) can be fixed by the
controller in the report file at merge time or left as-is; they do not
affect the gate results, the register proposal, or any law.
