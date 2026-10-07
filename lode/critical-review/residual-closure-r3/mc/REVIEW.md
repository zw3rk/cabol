verdict: ACCEPT

# Lane MC review — cabol minting purpose boundary (R3 wave 1)

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-mc-res01`, branch
`family/mc-res01`, range `b23ed93149f14182d88a97927e39a15eeb683f2f..HEAD`
(3 commits: 0e64e62fd gate, 38ec76604 tests, 9d7a855bc report). Diff is
purely additive: `src/cps/transform_expr.ml` +72, `test/test_call_cps.ml`
+554, `test/test_features.ml` +127, `MC-REPORT.md` +435 — all inside the
WO ACL (`src/cps/`, the three named test files, the report). No parser
change, no register/ledger/corpus-lodge touch, no test modified or
deleted, no attribution trailers, no remote configured (no push
possible).

Every material claim in the report was re-executed by this review,
including base-vs-head A/B probes on my own program shapes via a
scratch worktree at the base commit (removed after review). The claimed
outcome "shipped" is TRUE: the minting boundary exists with value-level
semantics, the one purpose-law gap (mislabeled wrong-purpose identity
refusals) is closed by a located per-purpose compile gate, and FAM-2
identity is context-derived. The findings below are
documentation-level; none weakens a pin, accepts an unsanctioned shape,
or misrepresents a gate.

## Findings

1. **MEDIUM (disclosure gap, controller-fixable at register-apply
   time).** The gate refuses the *spelling*, not the unresolved
   reference: it runs at the entry of `transform_identifier`
   (src/cps/transform_expr.ml:296) before any name resolution, so a
   **user-declared variable** named one of the eight ScriptInfo
   spellings under a non-owning purpose — which compiled at base — now
   rejects. Verified live on my own shape
   (`77 CURRENT-VOTER PIC X(5) VALUE "hello".` + `MOVE CURRENT-VOTER TO
   WS-B.` under `SCRIPT-PURPOSE. SPENDING.`): BASE exit 0 "Wrote
   …shadow.uplc"; HEAD exit 1 located `16:8: CURRENT-VOTER requires
   SCRIPT-PURPOSE. VOTING. …`. The report's §3 semantics table
   (MC-REPORT.md:134-141) tabulates the before-state only as the
   `[BE-CPS-WF]` mislabel (live unresolved uses) and the dead-code
   exit-0 row; the shadow subclass's before-state (exit 0, live use,
   user-declared) is not disclosed. Mitigations verified: zero effect
   on the in-tree surface (my 683-file compile matrix is diff-empty,
   see check 7), the direction is fail-closed (a refusal, never an
   acceptance), and the REGISTER PROPOSAL's DON'T
   (MC-REPORT.md:355-367) reserves the spellings. Recommended: the
   controller folds one sentence into CBL-39 when applying ("the eight
   spellings are reserved: a user-declared variable of the same
   spelling under a non-owning purpose is refused identically").

2. **LOW (accuracy).** Test-count error: the report claims "18 new
   `test_mcm_*` tests" (MC-REPORT.md:165) / "test_call_cps.ml ×18"
   (§9, :425) / "20 value-level/located tests" (status line :12 and
   commit 9d7a855bc's message). Actual: **17** new `test_mcm_*`
   definitions and registrations in test_call_cps.ml
   (`grep -c '^let test_mcm_'` = 17; base had 198 `let test_`
   definitions, head 215; runner prints "Ran: 215 tests … OK"), plus 2
   in test_features.ml — 19 new total, not 20. All are real, run, and
   green.

3. **LOW (hygiene/wording).** The report's "verified `git status`
   clean" (MC-REPORT.md:250) and "the tree was fully restored"
   (:414) overstate: the **tracked** tree is clean, but **25 untracked
   `.uplc` probe outputs remain** in the worktree (7 corpus units,
   `examples/defi-staking-example.uplc`, 8
   `examples/family/contracts/FC0*/cabol/ref.uplc`, 7
   `test/family/cabol/c0*.uplc`,
   `test/fixtures/source_origin/replace_adjacent.uplc`; full list in
   `git status --porcelain`). Their mtimes (Oct 8 04:40–04:43) precede
   the first lane commit (04:44:52), i.e. pre-commit compile-matrix
   residue — consistent with the §5 incident story, but "clean" should
   have read "no tracked modifications". Inert for the merge (untracked
   files never merge); the controller may `git clean` the worktree.

## Checks run (all this session, serialized per the host-load law)

1. **Lane suites** (`DUNE_CACHE=enabled direnv exec . dune exec …`):
   `test_call_cps.exe` → "Ran: 215 tests in: 0.23 seconds. OK";
   `test_features.exe` → "Ran: 44 tests … OK"; `test_call_statement.exe`
   → "Ran: 17 tests … OK". Matches the report §4 tails (modulo finding
   2's count annotation).

2. **Own wrong-purpose probes (HEAD, via
   `_build/install/default/bin/cabol compile`)** — all on my shapes,
   none from the report:
   - `CURRENT-POLICY-ID` under SPENDING (live use): exit 1, located
     `…cabol:19:8: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING.
     (the policy id exists only in Minting ScriptInfo); SPENDING
     ScriptInfo carries no policy id`.
   - lowercase `current-policy-id` under VOTING: caught (exit 1,
     located 15:8) — no case bypass.
   - dead-code `MOVE CURRENT-VOTER` under CERTIFYING (destination
     never read): HEAD exit 1 located — the base silent-DCE acceptance
     is closed (BASE exit 0 "Wrote …dead_use.uplc", verified on the
     base worktree).
   - own-purpose minting program (CBL-04 header
     `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER."` +
     `SCRIPT-PURPOSE. MINTING.`, bare `CURRENT-POLICY-ID`): HEAD exit 0,
     writes UPLC — no over-gating.
   - **Base A/B** on a scratch worktree at b23ed9314: the live-use
     probe at BASE gives exactly the report's §2 quote — `error:
     [BE-CPS-WF] Free variable in CPS (compiler bug): CURRENT-POLICY-ID`
     + "not a user program error" note, exit 1. The mislabel claim is
     real.

3. **FAM-2 / value-level**: the identity-leg tests
   (`test_mcm_identity_leg_accepts_declared_policy` /
   `…rejects_other_policy`) run own-script-hash, bare
   CURRENT-POLICY-ID and own-script-credential against a
   redeemer-declared id over concrete V3 fixtures (`MintingScript =
   Constr 0 [B policy]`) through the full pipeline and reference CEK —
   accept iff the declared id equals the ScriptInfo currency symbol,
   i.e. the compared value is context-derived, not fabricated. Policy
   legs (exact-1000 accept; 999 / absent asset / 2 asset classes /
   burn −1000 each reject) and malformed-ScriptInfo legs (arity 0/2,
   integer payload, tag 7; minting-on-spending and spending-on-minting
   mirrors) all green in the 215. The S-02A gates are pinned at CPS
   level (`vc_contains_terror`) because the backend lowers TError to
   bare `error` — the report discloses this convention at
   MC-REPORT.md:183-188; fail-closed behavior is asserted on every
   path.

4. **Gate family vs preamble**: the 8-name family
   (src/cps/transform_expr.ml:260-268) matches the preamble's binding
   set 1:1 — CURRENT-SPENDING-UTXO (transform.ml:5449 field 0),
   CURRENT-POLICY-ID (5487), CURRENT-CERTIFICATE/CURRENT-CERT-INDEX
   (~5503/5514), CURRENT-STAKE-CRED (~5528), CURRENT-VOTER (~5541),
   CURRENT-PROPOSAL/CURRENT-PROPOSAL-INDEX (~5556/5567). No bound name
   ungated, no unbound name gated. Report code citations spot-verified:
   transform.ml:5466-5489 Minting arm (tag/arity/roundtrip gates),
   transform_context.ml:210-217 identity fallback, transform.ml:3160-3169
   I-C purpose gate, parser.mly default `Spending`.

5. **Fixture pins**: `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   — all five byte-identical to the report §6 values (e04afa5e…,
   3a8ae2ce…, 964b9604…, ad279f33…, a806be07…).

6. **Five locked-fixture routes, HEAD and base**: `cabol parse`,
   `pascard parse`, `adabasic parse`, `karda check`, `cardalog check` —
   all exit **0 at both commits**.

7. **Additive-only compile matrix (independent rerun)**: all 683
   `.cabol` files under `test/`+`examples/` copied to /tmp (avoiding
   the golden-overwrite incident class), compiled with the HEAD and
   base binaries: exit distributions 0×504 / 1×153 / 2×8 / 4×18 in
   both, `diff base.exits head.exits` → **empty**. CU-043 and CU-104
   (the two CURRENT-POLICY-ID corpus rows): exit 1 at both, diagnostic
   sharpened from `[BE-CPS-WF]` to the located purpose reject —
   posture unchanged, exactly as MC-REPORT.md:145-151 claims.

8. **UPLC byte-identity**: the same passing minting program compiled
   by the base and HEAD binaries → identical sha256
   `2dae5817ae58ee74c535bc99bde88987cfc4c80d3a7ac7414264c84c7e8eab16`.

9. **Failure-set gate**: `DUNE_CACHE=enabled direnv exec . dune test
   -j 1 --force` at lane head → exit 1 (recorded base failures fail the
   suite, as at base). Extracted failing-signature set contains **all
   17 recorded base signatures** (a4g-fc05-residual:12;
   adabasic-installed-api:{0,1,8}; constant provenance:{6,7}; CPS
   producer seams:{0,1,10,11,12,13}; flagship-envelope:5;
   lsp_compile_helper:5; pascard-pc03-installed-api:0;
   test_blaster_theorem_keywords:2; threshold-v2:15) plus 9 extras:
   driver-d2:{11,12,15,18,25,36,37}, driver-d3:22 (the pre-flagged
   load-sensitive route-timeout class) and reg-c07-lexer-columns:15
   (pre-flagged collision-sensitive; also absent from the base record
   and from the report's final run). Flake discrimination per the law:
   all three suites pass **standalone at HEAD** — test_driver_d2.exe
   "Ran: 50 tests … OK", test_driver_d3.exe "Ran: 27 tests … OK",
   reg_C07_lexer_columns.exe "Ran: 17 tests … OK". No NEW deterministic
   signature. The suite left the tree unchanged (pre/post `git status`
   identical).

10. **Sweep**: `python3 scripts/test/family/route_sweep.py --langs
    cabol --out …` → exit 0, "154 rows HOLD 154 IMPROVE 0 REGRESS 0";
    per-row `current_exit` compared against
    `sweep-r2-final.jsonl` → **0 mismatches**.

11. **Register proposal**: CBL-39 drafted with DO/DON'T
    (MC-REPORT.md:302-367); **free at controller HEAD f8923d7aa**
    (register tail is CBL-38; zero occurrences of "CBL-39" in
    `sections/cabol.md`). Numbering correct against the tail
    (KRD-26/CBL-38/CLG-25/ABA-30/PAS-24).

12. **Commit hygiene**: `git log --format=fuller` over the 3 commits —
    plain author identity, no trailers of any kind; `git remote -v`
    empty (never pushed).

## Notes

- The review dimensions' lane-specific items for MK/MP/ML/MA do not
  apply to MC; MC's own items (located CURRENT-* wrong-purpose
  refusals; additive-only compile-exit matrix) are checks 2 and 7.
- The report's §5 measurement incident (compile matrix overwriting
  checked-in sourcemap goldens, then `git checkout --` restore) is
  consistent with everything this review observed: no tracked file in
  the lane range is modified, and the residue class is confined to
  untracked outputs (finding 3). My own matrix ran on /tmp copies for
  exactly this reason.
- Report §8 finding 4 (pre-existing FUNCTION-composition
  `lift_data_arg` bug, recorded not fixed) and finding 5 (base
  golden drift) are outside this lane's diff — verified untouched by
  the range.

## Verdict rationale

ACCEPT: the deliverable is real and independently reproduced end to
end — a per-purpose, fail-closed, located minting boundary with FAM-2
context-only identity and CEK-level accept/reject evidence; additive
on the entire in-tree surface (683/683 exits identical, UPLC
byte-identical, sweep 0 REGRESS, locked fixtures byte-identical with
routes green before and after); every live-executable report claim
reproduced exactly. The three findings are documentation-level and
merge-time-fixable by the controller (one CBL-39 sentence, the test
count, worktree cleanup); none is a hidden limitation of the shipped
capability, a weakened pin, or a dishonest gate.
