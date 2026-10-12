verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

Lane XL (cardalog certifying/voting/proposing, R3 wave 2), worktree
`/Users/angerman/Projects/zw3rk/cabol-xl-res01`, branch `family/xl-res01`,
diff range `320b75b988e8349b6680b49322d3a8aaf03a2ee8..HEAD` (2 commits:
`2f8d4ae48` implementation, `0818485ca` lane report). Reviewed
2026-10-12. The claimed outcome is **shipped** for all three purposes
(checked-relation boundaries on the ML wave-1 idiom, CLG-25 lowering
posture unchanged) — I verified that claim against the diff and by running
the lane's routes, suites and my own probes. No REJECT-grade or
REVISE-grade finding; the findings below are LOW/INFO.

## A. Law compliance — PASS

- **ACL**: `git diff --name-only` over the range shows exactly 7 files:
  `XL-REPORT.md` (the report), `src/cardalog/{cardano_relations.ml,
  cardano_relations.mli, reference_runtime.ml}`, `test/cardalog/{dune,
  test_governance_boundary.ml, test_ox_h11_installed_client.ml}` — all
  inside the WO ACL (`src/cardalog/`, `test/cardalog/`, the report).
  No corpus ledger, no register file, no `test/family/`, no `flake.nix`
  touched (R3 owns no corpus rows; no dispositions file is expected —
  WO-R3-XL.md:47-50 declares dispositions N/A).
- **Pinned-test change = sanctioned capability flip**: the only existing
  test modified is `test/cardalog/test_ox_h11_installed_client.ml:218-236`
  — the `cardano_relations.mli` digest re-pin
  `4c3cc750… → a9ad58d56f1bf01464eb17415a685288`, disclosed in the report
  §7.4 with before/after. Assertion strength unchanged (same exact-digest
  list member, never deleted or conditionalized); the flip is forced by
  the eight new relations/fixture parameters landing in the interface. I
  verified the digest through the test's own pipeline: md5 of
  `_build/install/default/lib/cabol/cardalog/cardano_relations.mli` =
  md5 of `src/cardalog/cardano_relations.mli` =
  `a9ad58d56f1bf01464eb17415a685288` = the pin at
  test_ox_h11_installed_client.ml:233. The in-place re-pin follows the
  same XR/ML lineage documented in that file.
- **Fixture pins byte-identical**: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  at HEAD matches COMMON-LAWS' recorded values and the base commit
  (`git show 320b75b9:… | shasum` compared for .cabol/.clog; the full
  diff touches nothing under `test/family/`).
- **Five locked-fixture route exits 0 before/after** — verified on BOTH
  sides myself (base side via a scratch `git worktree` at `320b75b9`):
  `cabol.exe parse`, `pascard_main.exe parse`, `adabasic_main.exe parse`,
  `karda_main.exe check`, `cardalog_main.exe check` all exit 0 at base and
  at HEAD with **byte-identical stdout** (3 runs each for karda; the
  `CPS optimizations: 2 substitutions` line is on stderr identically on
  both sides — an initial apparent diff was my capture asymmetry, not a
  behavior change).
- **No attribution trailers** (both commit messages plain, verified via
  `git log --format`); **no push** (no remote branch contains HEAD);
  **no weakened or deleted test** anywhere in the diff.

## B. Outcome honesty — PASS (the shipped claim is TRUE)

- **Value-level semantics per purpose exist and are real**: the eight
  relations read the purpose-head payload — `cert_kind`/`cert_{pubkey,
  script}_credential` (TxCert kind tag + credential by kind),
  `voter_role`/`voter_{pubkey,script}_credential` (Voter role tag + key
  by kind), `proposal_action`/`proposal_deposit` (GovAction tag +
  deposit) — materialized from context fixtures only
  (src/cardalog/cardano_relations.ml:1393-1463 fixture laws,
  :2582-2682 materialization), semidet, fail-closed on absent fixtures
  (zero rows), wrong-kind credential views zero rows
  (`credential_fixture_rows`, cardano_relations.ml:1425-1440).
- **The lane's suite is green as claimed**: `DUNE_CACHE=enabled direnv
  exec . dune exec test/cardalog/test_governance_boundary.exe` →
  `Ran: 20 tests in: 0.13 seconds. OK` (exit 0).
- **Wrong-purpose fail-closed probed on MY OWN shapes per purpose**
  (independent OCaml probe compiled against the built libs, shapes I
  constructed — different payload bytes than the lane's tests): for each
  of certifying/voting/proposing, a `purpose(<p>).` residual accepts its
  matching V3 ScriptInfo (my own TxCert/Voter/ProposalProcedure shapes)
  and **rejects all five foreign well-formed ScriptInfo shapes, all
  malformed field counts (0..4 minus the true arity), and a wrong-tag-
  right-arity shape** — 33/33 checks, plus FAM-2 refusals
  (`CLOG-E2508` located) on my own source shapes (`voter_role(1).` fact,
  `proposal_deposit(5).` fact, `voter_script_credential(X) :- …` rule
  head), plus the relation-level wrong-purpose case (certifying policy
  under a voting-only fixture → zero `certify` rows), plus the pairing
  guard firing located (`CLOG-E3059`) on a voter fixture without a voter
  family. Probe output ended `ALL PROBES PASSED` (37 probe-ok lines).
  The shapes match `src/cps/transform.ml:5409-5411`
  (CertifyingScript=Constr 3 [Integer, TxCert], VotingScript=Constr 4
  [Voter], ProposingScript=Constr 5 [Integer, ProposalProcedure]) and
  `src/backend/purpose_gate.ml:22-29` guard_shape.
- **Wave-1 template followed, no minting regression**: the implementation
  mirrors the ML minting machinery (pairing guards mirror the ML
  `CLOG-E2979` guard at cardano_relations.ml base:1682-1685; planner
  stubs mirror the ML fallback; same five-code signature blocks /
  duplicate codes; same fixture-value canonicalization through the
  pre-existing XR helpers `pubkey_hash_fixture_value` base:1187). The
  banked wave-1 suites still pass in my run: `test_minting_boundary`
  22 tests OK, `test_gen10_context_purpose` 7 tests OK.
- **Failure-set gate (full serialized suite)**: `DUNE_CACHE=enabled
  direnv exec . dune test -j 1 --force` (full tree, ~30 min) → dune exit
  1 (expected: recorded base failures exist). Signature extraction
  against `base-test-failures.txt`: **all 17 recorded signatures
  reproduce exactly** (a4g-fc05-residual:12, adabasic-installed-api:0/1/8,
  constant provenance:6/7, CPS producer seams:0/1/10/11/12/13,
  flagship-envelope:5, lsp_compile_helper:5,
  pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2,
  threshold-v2:15) — **0 NEW surviving signatures**. Two out-of-record
  outcomes appeared in my run and were discriminated:
  1. `driver-d2:33` (and 8 more d2 cases on a targeted rerun) — the
     ask's NOTE names exactly this load-sensitive driver-d2/d3
     route-timeout class. A/B at the base commit (scratch worktree at
     `320b75b9`): driver-d2 at BASE records **Errors: 48** in its oUnit
     log under the same conditions (host load average 83.5; two
     `test_driver_d2.exe` processes from the previous Thursday, 200+
     CPU-minutes each, still spinning — not signalled, per the
     AGENTS.md law). The base side fails far worse than HEAD; the
     class is environmental, not a lane break (the lane touches no
     driver code; failing cases are 1-second process-supervision
     budget tests).
  2. `generated-model-invalid-renderers seed=51888 iteration=0` —
     deterministic; **I reproduced it byte-identically at the base
     commit myself** (`./_build/default/test/property/
     test_generated_properties.exe` in the base worktree prints the
     same GENERATED-PROPERTY-FAILED line). Matches the worker's §3.4
     classification. The worker's other two --force flakes
     (Equivalence:3, reg-c07:16) did not appear in my run at all —
     consistent with flake classification.
- **Recorded postures honest**: the report's §6 remaining-open list
  names the exact forms (CLG-25 lowering posture; locked-surface in-head
  spellings still refused; GEN-10 record-view route spending/minting
  only) — each checked against the tree (compile untouched,
  `src/cardalog/locked_surface.ml` untouched).

## C. Implementation correctness — PASS

Read the full implementation diff (+617/-2 cardano_relations.ml, +80
mli, +32 reference_runtime.ml):

- **Fail-closed on malformed data**: negative kind/role/action tags and
  negative deposit are located analyze errors `CLOG-E3073..E3076`
  (cardano_relations.ml:1407-1417, 1442-1463); credential payload width
  rides the shared 56-hex law `CLOG-E2513` through the pre-existing
  helper; fixture-without-family is the located pairing error
  `CLOG-E3040`/`E3059`/`E3072` (cardano_relations.ml:1906-1951); wrong-
  kind views materialize zero rows (never a cross-kind payload); absent
  fixtures materialize zero rows for every view.
- **Guards additive-only**: every new guard fires only when a new
  fixture parameter is supplied (`None → Ok ()`); existing programs
  cannot hit the new error paths — consistent with the sweep (154 HOLD,
  0 REGRESS) and the identical per-row exits.
- **No silent acceptances found**: rows materialize only under exact
  registry declarations; the new tables re-verify under the same
  fail-closed raw-origin replay as every other table
  (cardano_relations.ml:3551-3580); `typed_tuple_matches` arms enforce
  the nominal kinds (cardano_relations.ml:3290-3310).
- **Exact-position diagnostics**: the suite pins spans for the full
  five-code matrix (`E3022`@2:6, `E3023`@2:16, `E3024`@2:25,
  `E3025`@2:33, `E3026`@2:41), family arity pins @2:6, the `det`
  regression pin `E3069`@2:40, pairing errors @1:1, fixture-tag errors
  @2:1 — all green in my run.
- **Error codes**: `CLOG-E3022..E3076` verified unique — no duplicates
  within cardano_relations.ml (55 distinct codes), no use outside it
  except the new test and the pre-existing `E3020/E3021` in
  locked_surface.ml (below the assigned range, no collision).
- **No worker-disclosed incidents** in this lane's report (nothing to
  tree-match; overwrites/guards all clean by inspection of the diff).

## D. Test quality + report honesty — PASS

- The 20-test suite is value-level (binding assertions on concrete
  fixtures, `External_typed` provenance, bytewise cross-case constant
  join, mismatch reject, wrong-kind zero rows, absent-fixture zero
  rows, FAM-2 refusal at exact span, full diagnostic matrix, residual
  route per purpose with accept/reject/malformed on concrete V3 data) —
  green in my run. `dune test -j 1 --force test/cardalog/` → 61
  per-runner `Ran:` blocks, 61 `OK`, 0 `FAILED`/`Error` lines;
  `dune test -j 1 test/cardalog/` → exit 0.
- **Report claims match the diff and my measurements**: 20-test suite ✓,
  61 OK blocks ✓, sweep numbers ✓ (`sweep: 154 rows HOLD 154 IMPROVE 0
  REGRESS 0`, exit 0; per-row `current_exit` diff vs
  `sweep-r3w1-final.jsonl` = 0, verified programmatically), fixture
  pins ✓, digest ✓, code ranges ✓, corpus grep (zero occurrences of the
  eight reserved names under `examples/` and `test/family/`) ✓.
- **REGISTER PROPOSAL present and correctly numbered**: new rule
  **CLG-27** + CLG-15 amendment. Register tail verified **CLG-26** both
  in the worktree and at controller HEAD (`d760a38f`,
  `sections/cardalog.md:1243`) — CLG-27 free, matching the expected
  next number; the CLG-15 amendment follows the XR (line 979) / ML
  (line 1233) amendment idiom; DO/DON'T examples verbatim-ready.
- **Admitted limitations true and scoped**: §7.1 pool-voter-on-pubkey-
  domain is pinned by a test and recorded in the registry limitation;
  §7.2 tag-census trust boundary matches the ML fixture-trust precedent;
  §7.3 gate scope (tag + exact field count only) I confirmed exactly by
  probe — an always-accept `purpose(certifying).` skeleton accepts a
  Certifying ScriptInfo whose TxCert field is an integer; this is the
  banked S-02 GEN-10 gate scope, `src/backend/purpose_gate.ml` is
  untouched by this diff, and the report discloses it verbatim. No
  hidden limitation found.

## Findings

1. **[LOW, cosmetic]** `fixture_span_of` is called with
   `registry.proposal_deposit` twice for the proposing family
   (src/cardalog/cardano_relations.ml:2626-2629) — the third slot of a
   three-slot helper on a two-member family. Harmless (the second slot
   already covers it); no semantic effect.
2. **[LOW, immaterial]** Report §3 says the suite ran in 0.12s; I
   measured 0.13–0.15s across three runs. Timing only.
3. **[INFO]** The purpose gate validates tag + exact field count only;
   payload-type malformedness beyond the gate is accepted for
   always-accept skeletons — disclosed (report §7.3), pre-existing
   banked scope (`src/backend/purpose_gate.ml`, untouched), confirmed by
   my probe. Correctly recorded as the gate's scope, not pursued.
4. **[INFO]** My full-suite run surfaced the load-sensitive driver-d2
   route-timeout class (the ask's NOTE names it): `driver-d2:33` in the
   embedded run, more cases on targeted rerun; the base-commit A/B shows
   48 errors at base under the same host load (83.5, with pre-existing
   Thursday zombie d2 processes). Environmental; not a lane break; the
   lane touches no driver code.
5. **[INFO]** The deterministic property failure
   (`generated-model-invalid-renderers`) reproduces byte-identically at
   the base commit (verified by me in a scratch base worktree) —
   pre-existing, surfaced only under `--force`, not cardalog-linked.

## Checks run (commands and output tails)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune exec
  test/cardalog/test_governance_boundary.exe` → `Ran: 20 tests in: 0.13
  seconds.` / `OK` (exit 0; also 0.15s on a second run).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force
  test/cardalog/` → 61 `Ran:` blocks / 61 `OK` / 0 `FAILED`;
  `dune test -j 1 test/cardalog/` → `dune-test-exit:0`.
- Independent probe (compiled with ocamlfind against
  `_build/install/default/lib`, sources in /tmp, not in the worktree):
  37 `probe-ok` lines, final line `ALL PROBES PASSED` (per-purpose
  accept + 5 foreign rejects + malformed arities + wrong tag; FAM-2 ×3;
  relation-level wrong-purpose; disclosed gate-scope case).
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` →
  matches COMMON-LAWS/base (e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…,
  a806be07…).
- Five locked routes at HEAD and at base (scratch worktree
  `320b75b9`): all exit 0, stdout identical (`route1..5: IDENTICAL`
  after banner normalization; karda verified over 3 runs/side; stderr
  `CPS optimizations: 2 substitutions` identical both sides).
- `python3 scripts/test/family/route_sweep.py --langs cardalog` →
  `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0` (exit 0); per-row
  exits vs `sweep-r3w1-final.jsonl`: 0 diffs.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (full tree,
  backgrounded) → exit 1; failing-signature set = the 17 recorded base
  signatures + the two discriminated out-of-record items above (d2 A/B
  at base: oUnit log `Errors: 48`; property reproduced at base).
- md5 of installed/source `cardano_relations.mli` → both
  `a9ad58d56f1bf01464eb17415a685288`, equal to the pin
  (test_ox_h11_installed_client.ml:233).
- `grep -o 'CLOG-E30xx' | sort | uniq -c` → no duplicates; 55 distinct
  codes E3022..E3076; no use outside cardano_relations.ml + the new
  test (+ pre-existing E3020/E3021 in locked_surface.ml).
- `git log --format` (no trailers), `git branch -r --contains HEAD`
  (empty — not pushed), `git diff --name-only` (7 files, all in ACL).
- Register tails: worktree + controller HEAD `sections/cardalog.md`
  both end at CLG-26 → CLG-27 proposal correctly numbered.

## Verdict

**ACCEPT** — the claimed outcome (all three purpose boundaries shipped
with value-level, FAM-2, fail-closed wrong-purpose semantics on the
wave-1 idiom; CLG-25 lowering posture honestly recorded as unchanged)
is true and fully evidenced; laws held (ACL exact, one disclosed
capability flip at identical strength, fixtures byte-identical, routes
identical before/after, sweep 0 REGRESS, failure-set gate 0 NEW
surviving signatures); the report is honest with scoped, true
limitations and a correctly numbered register proposal.
