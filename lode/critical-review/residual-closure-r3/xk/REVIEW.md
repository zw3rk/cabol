verdict: ACCEPT

# Independent review — R3 wave-2 lane XK (karda certifying / voting / proposing)

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-xk-res01`, branch
`family/xk-res01`, diff `320b75b988e8349b6680b49322d3a8aaf03a2ee8..HEAD`
(3 commits: `287d6e620`, `0850f64e2`, `759f24929`).  Claimed outcome:
**shipped** — all three governance-purpose boundaries with value-level
semantics.  The claim is TRUE.  Every check below was run by this reviewer
in the worktree on 2026-10-12; commands and output tails are quoted.

## Dimension A — law compliance: PASS

1. **ACL scope exact.** `git diff --name-only 320b75b98..HEAD` lists
   exactly 8 files: `src/karda/locked_surface.ml`, `test/karda/dune`,
   `test/karda/test_karda_{certifying,voting,proposing}_route.ml` (new),
   `test/karda/test_karda_{minting,rewarding}_route.ml` (pinned flips),
   and `lanes/XK-REPORT.md`.  Zero files under `examples/` or
   `corpus-idiomatic/` (R3 owns no corpus rows) — verified by
   `git diff --name-only … -- examples/ lode/language-family/corpus-idiomatic/ | wc -l` → 0.
   Register/style-guide files untouched.
2. **The two pinned-test changes are sanctioned capability flips,
   disclosed.** `test/karda/test_karda_minting_route.ml:411-419`
   (diag-mint-parser) and `test/karda/test_karda_rewarding_route.ml:405-415`
   (diag-reward-parser): same malformed source (`magicValidator`), same
   code `KARD-E2801`, same `assert_refusal`/`~contains` assertion kind;
   the pinned string extends the four-spelling list to the complete
   six-combinator list (`…mintingValidator`, `certifyingValidator`,
   `votingValidator`, `proposingValidator`, `or exportValidator…`).  The
   new pin is strictly stronger (complete list), never weaker; nothing
   deleted.  Disclosed in the report §6.1 with before/after — the same
   wording-drift class the MK lane recorded (the rewarding test's own
   pre-existing comment documents the MK-round flip of this identical
   assertion).
3. **`test/karda/dune` purely additive**: the three new test names
   appended to `names` and `modules`; no entry removed (diff verified).
4. **Fixture pins byte-identical.** `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → all five digests equal the report §4's (and MK's) recorded values.
5. **Five locked-fixture routes exit 0 (after).** Ran
   `dune exec -- cabol parse …cabol` / `pascard parse` / `adabasic parse` /
   `karda check` / `cardalog check` → 0/0/0/0/0.  Before-exits are
   immediate from the byte-identical pins plus the additive-only sweep
   (below); the QR-wave base record and the worker's before measurements
   agree.
6. **No trailers, no push.** `git log --format='%B' 320b75b98..HEAD |
   grep -i "co-authored\|generated-by\|assisted-by"` → no matches; author
   is the plain configured identity on all three commits.  The branch has
   no upstream (`git status -sb` → `## family/xk-res01`, no tracking) and
   `origin/family/xk-res01` does not exist — never pushed.
7. **The disclosed §6.6 incident verified remediated.** The worker
   disclosed a shell-cwd misstep that briefly modified the controller's
   `test/karda/dune`; the controller checkout
   (`…/cabol`) shows zero diff on `test/karda/dune` and clean status for
   `test/karda/` — `git diff HEAD --stat -- test/karda/dune | wc -l` → 0.

## Dimension B — outcome honesty (shipped is TRUE): PASS

1. **The lane's suites, run by this reviewer (serialized, worktree HEAD):**
   - `test_karda_certifying_route.exe` → `Ran: 24 tests … OK` (exit 0)
   - `test_karda_voting_route.exe` → `Ran: 16 tests … OK` (exit 0)
   - `test_karda_proposing_route.exe` → `Ran: 17 tests … OK` (exit 0)
   Counts match the report §3 exactly (24+16+17=57).
2. **No regression of the banked wave-1 lanes**: `test_karda_minting_route`
   (23 OK), `test_karda_rewarding_route` (25 OK), `test_karda_locked_route`
   (43 OK); whole directory `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/karda/` → **exit 0**, zero `FAILED: Cases:` blocks.  (The report's
   "76 test executables" count was not independently re-counted — dune is
   silent on success — but the load-bearing exit-0/zero-failures claim is
   reproduced.)
3. **Independent wrong-purpose probes on MY OWN shapes, per purpose.**
   Built a scratch 22-probe program in `/tmp/xk_probe` linked against the
   worktree's installed libs (`ocamlfind … -package cabol.karda,
   cabol.backend -linkpkg`), evaluating compiled residuals on adversarial
   V3 ScriptContexts.  All as expected (`PROBE_TOTAL: ALL AS EXPECTED`):
   - certifying: Constr 3 arity 3 (surplus) → REJECT; arity 1 (short) →
     REJECT (tailList CEK); foreign tag 6 → REJECT; tag 3 arity 2 →
     ACCEPT (sanity); ScriptInfo field 0 as bytes → ACCEPT (the index is
     genuinely unexposed — report §6.4 confirmed).
   - voting: tag 4 arity 2 (surplus) → REJECT; arity 0 → REJECT; voter as
     `I` (non-Constr) → REJECT (`unConstrData` CEK); tag 2 (rewarding
     shape) → REJECT; arity 1 sanity → ACCEPT.
   - proposing: tag 5 arity 1 → REJECT; arity 3 → REJECT; procedure
     Constr 7 (wrong tag) → REJECT; procedure arity 2 (short) → REJECT;
     procedure `B` → REJECT; tag 0 (minting shape) → REJECT; sanity
     ACCEPT.
   - malformed ScriptContext arity 2 → REJECT (fail-closed); see finding
     N3 for the arity-4 note.
   - **FAM-2 beyond the lane's pins**: mint view under VOTING and under
     PROPOSING → REJECT (`derive_own_policy` fail-closed; the lane pinned
     certifying only); literal identity slot
     (`asset("aabb";…)`) under certifying → refused at check with
     `KARD-E2827` located (line/column present).
4. **Wave-1 idiom followed.** Compared against KRD-27 (register
   `sections/karda.md:1057`, controller HEAD): same locked four-part
   module form, same "declared shape IS the runtime predicate" law
   (rewarding credential law) — correctly applied to the SUBJECT CELL
   (TxCert field 1 / Voter field 0 / ProposalProcedure field 1), which is
   the right adaptation since the governance ScriptInfo shapes are fixed
   by the purpose; KRD-05 exactly-one-combinator extended to six; noun-
   parameterized diagnostics (`unknown certificate/voter/proposal key`).
   Tags/indices verified against `src/common/plutus_v3.ml:65-67,92-105`
   (`certifying_tag=3/certificate_idx=1`, `voting_tag=4/voter_idx=0`,
   `proposing_tag=5/procedure_idx=1`) and `src/cps/transform.ml:5409-5411`.
5. **Failure-set gate (required, full scale).** Ran the full serialized
   forced suite in the background:
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`
   → exit 1 (expected), log `/tmp/xk_full_gate.log`.  Extracted the
   failing signatures with the lane-merge regex
   (`^Error: ([^:]+:[0-9]+):`): **19 signatures — ALL 17 base signatures
   reproduce** (`constant provenance:{6,7}`, `CPS producer
   seams:{0,1,10,11,12,13}`, `flagship-envelope:5`,
   `adabasic-installed-api:{0,1,8}`, `lsp_compile_helper:5`,
   `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
   `threshold-v2:15`, `a4g-fc05-residual:12`) plus only `driver-d2:33`
   and `driver-d2:35`.  Discrimination: solo rerun
   `./_build/default/test/family_driver/test_driver_d2.exe` → exit 1,
   `Ran: 50 tests … Failures: 3`, all `route exceeded 1.000 seconds`
   (the known load-sensitive route-timeout class; the ask's own note
   names it, lane CL recorded it, and the worker proved it standing at
   the base commit in a detached checkout of `320b75b98`).  Decisive for
   attribution: `test/family_driver/dune` shows `test_driver_d2` links
   `cabol.family_driver cabol.family_evidence cabol.common unix ounit2`
   only — **zero karda dependencies** — so this lane's diff is outside
   its dependency graph.  No NEW standing signature attributable to the
   lane.  (The worker's additional contention flakes — family-portfolio,
   equivalence, blaster, reg-c07 — did not fail at all in this rerun,
   consistent with their contended-class discrimination.)
6. **Sweep**: `python3 scripts/test/family/route_sweep.py --langs karda`
   → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` (exit 0) — matches
   the report; additive-only holds (the corpus substring hits for
   "certifyingValidator" are comment text `pcertifyingValidator`, which
   the `owns` prefix scan `PlutusV3.certifyingValidator[` does not match).

## Dimension C — implementation correctness: PASS

1. `decode_certifying`/`decode_voting`/`decode_proposing`
   (`src/karda/locked_surface.ml:3000-3220`): exact-arity validation
   (`H.validate_exact_list`, which rejects short lists via the fixed
   TailList chain and surplus via NullList — `src/cps/
   transform_v3_helpers.ml:28-40`) runs BEFORE the subject-cell access
   (`access_field_at` at certificate_idx/voter_idx/procedure_idx);
   UnConstrData on a non-Constr ScriptInfo/subject fails closed (probe-
   verified); the TError messages name the purpose shape and the declared
   record with expected tag/arity.  Continuation discipline mirrors
   `decode_datum`/`decode_credential`/`decode_minting` (k_body scopes the
   dispatch; k_tag immediately around its jump site).
2. `derive_own_policy` (`:2584-2629`) is UNCHANGED and dispatches on the
   ScriptInfo tag: minting/spending derive; every other shape TErrors
   ("does not carry a derivable own policy id").  The new kinds are added
   only to the derive-arm selector (`:3279`) so the mint view under
   governance purposes routes through the same fail-closed dispatch —
   probe-verified for voting and proposing.
3. Check side: per-kind nouns threaded through the unknown-key and
   symbol-key refusals (`kind_noun` `:501-506`, `check_expr` `:1347-1369`);
   policy-arity message per kind ("exactly [tx;cert/voter/proposal]"
   `:1793-1804`); parser accept set and BOTH error branches list all six
   combinators (`:1042-1094`); `owns` gains the three spellings
   (`:1174-1177`); backend stamps `Script_context.Certifying/Voting/
   Proposing` (kernel constructors verified `src/kernel/script_context.ml:12-14`).
4. Fail-closed everywhere I probed; no silent acceptance found; no
   existing test weakened (the only two pinned-test edits are the
   disclosed flips above; the whole karda directory incl. the QR/XR/MK/K1
   suites passes).

## Dimension D — test quality + report honesty: PASS

1. Value-level tests are real: CEK evaluation on concrete V3
   ScriptContexts (16-field TxInfo builders), both-direction wrong-purpose
   matrices, exact-arity and malformed-decode laws, and accept/reject on
   real payload bytes (voting signer leg on real signatory bytes;
   proposing deposit fence on the real lovelace integer: accept@1000 /
   reject@100).  Individually green (ran above).
2. Report claims match the diff and my reruns: case counts, the two
   disclosed pins, gates (build exit 0; karda dir exit 0; sweep; pins;
   route exits; full-gate signature set), no artifact rewrites claimed or
   made, dispositions N/A per the WO's own DoD ("no coverage rows owned —
   dispositions N/A"; the WO governs scope over COMMON-LAWS' return
   contract).
3. Admitted limitations verified TRUE and scoped: the declared-record
   inventory bound (§6.2 — `PartiesDatumV1.Parties` = Constr 0/2 fields,
   `BeneficiaryDatumV1.BeneficiaryDatum` = Constr 0/1, `TimeLockDatumV1.
   TimeLockDatum` = Constr 0/3 per `src/family_datums/
   family_datums_data.ml:684,792` and the TimeLockDatum row; the other V3
   shapes are pinned as the reject side); the proposing field-order
   mapping law (§6.3 — the committed suite uses TimeLockDatum, whose
   [lockUntil;owner;beneficiary] order maps [deposit;returnAddr;
   governanceAction] positionally); the cert-index non-exposure (§6.4 —
   probe-confirmed); the textual `owns` corner (§6.5).
4. REGISTER PROPOSAL present and correctly numbered: drafts **KRD-28**;
   the controller register tail is KRD-27 (`sections/karda.md`, verified
   `grep -o "KRD-[0-9]*" … | sort -u | tail` → KRD-27) and no KRD-28
   exists anywhere under `sections/` — no collision.  The KRD-15(2)
   closure amendment targets an existing row (the expected amendment
   class).  DO/DON'T examples are consistent with the shipped semantics —
   the DON'T encodes exactly the field-order trap the worker hit and
   disclosed.

## Findings

1. **[PASS] Shipped outcome true, all three boundaries** — evidence §B1-B4.
2. **[PASS] Failure-set gate clean** — 17/17 base reproduce; extras only
   the driver-d2 route-timeout class, provably outside the lane's
   dependency graph (zero karda deps) — evidence §B5.
3. **[NOTE, pre-existing, not this lane's diff — informational for the
   controller]** `bind_context`
   (`src/karda/locked_surface.ml:2772-2799`) validates the ScriptContext
   Constr tag but not exact arity 3: a 4-field ScriptContext is tolerated
   (probe: ACCEPT under a well-formed certifying ScriptInfo at field 2),
   while a short context fails closed (headList CEK).  This property is
   uniform across ALL six purposes (the function predates the lane and is
   unchanged in the diff — verified against the diff range), so it is not
   a wrong-purpose acceptance introduced here; the ScriptInfo itself
   remains strictly gated.  Recording it because no lane has disclosed
   the ScriptContext-level arity asymmetry; harmless on real V3 data
   (ScriptContext is exactly 3 fields on-chain).
4. **[NOTE] Worker's full-gate flake census was load-dependent** (44
   signatures with family-portfolio/equivalence/blaster/reg-c07
   contended-vs-solo vs my 19) — the worker discriminated each honestly;
   my rerun reproduces the stable set exactly.  No action.

## Checks run (commands + tails)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Three lane suites + minting/rewarding/locked suites (executables direct)
  → all `OK` (24/16/17/23/25/43).
- `… dune test -j 1 test/karda/` → exit 0, 0 `FAILED:` blocks.
- Five locked-fixture routes → 0/0/0/0/0.
- `python3 scripts/test/family/route_sweep.py --langs karda` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`.
- `… dune test -j 1 --force` (full, background) → exit 1; 19 signatures;
  17/17 base reproduce; extras driver-d2:33/35 only.
- Solo `test_driver_d2.exe` rerun → `Ran: 50 tests … Failures: 3`,
  route-timeout class only.
- 22-probe adversarial program (own shapes, per purpose) →
  `PROBE TOTAL: ALL AS EXPECTED` (tails quoted in §B3).
- Register/ACL/trailer/pin/no-push checks → all clean (§A).

Verdict: **ACCEPT** — the three governance-purpose boundaries genuinely
exist with value-level semantics, wrong-purpose and malformed inputs fail
closed in both directions on shapes the lane never saw, FAM-2 holds, the
banked wave-1 lanes are unregressed, the failure-set gate has no new
standing signature, and the report is honest (its two pin updates are the
sanctioned disclosed class; its limitations are true and scoped).
