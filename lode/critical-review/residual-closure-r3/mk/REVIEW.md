verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

# Lane MK review — karda minting: policy leg first, then the combinator

Worktree `/Users/angerman/Projects/zw3rk/cabol-mk-res01`, branch
`family/mk-res01`, diff `b23ed93149f14182d88a97927e39a15eeb683f2f..HEAD`
(3 commits: step-1 `c665e67e6`, step-2 `85c75fee8`, report `385b6127c`).
Reviewed against `work-orders/COMMON-LAWS.md`, `work-orders/WO-R3-MK.md`,
the report, and the register at
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(note: the review dispatch's path `sections/karda.md.md` carries a doubled
extension; the register file is `karda.md`).

The claimed outcome is "shipped" and it is TRUE at the value level: the
minting purpose boundary exists on the locked module form with real
semantics (BE-009 CEK accept/reject on concrete V3 ScriptContexts), FAM-2
identity is context-derived only, and wrong-purpose shapes reject
fail-closed in both directions. All gates rerun by this reviewer; details
below. Two LOW findings and one INFO — none weakens the boundary, the
pins, or the honesty of the report; both LOWs are follow-up-able.

## Findings

1. **LOW — the mint view does not enforce its head symbol (KRD-06
   asymmetry with the index-at-depth path).** The parser's mint-view
   branch fires on the tokens after `[` regardless of the head expression
   (`src/karda/locked_surface.ml:604` — `Some (TSym "asset") when k1 =
   "mint"` inside `parse_postfix`'s bracket loop, which follows ANY atom),
   and the checker's `EMintAsset` case
   (`src/karda/locked_surface.ml:1345-1389`) validates the policy slot and
   token name but never refuses a non-`tx` subject — unlike `EIndex`,
   which refuses "index-at-depth reads the checked tx parameter (KRD-06);
   this subject is not the TxInfo parameter" at
   `src/karda/locked_surface.ml:1340-1343`. Verified by probe (this
   reviewer's own shape, run in a pristine-HEAD /tmp tree):
   `datum[`mint;`asset(`script;"6e6674")] <= 1` **compiles green** and at
   runtime reads `tx.mint` through the FAM-2 derive (probe output:
   `DATUM-HEAD: ACCEPTED (compiles green)`; qty 1 accepted, qty 2
   rejected). Impact assessment: the accepted program still computes the
   TRUE minted quantity under the context-derived own policy — no
   fabricated identity, no wrong-purpose acceptance, no weakened pin; and
   no corpus row can reach it (sweep 154 HOLD / 0 drift). It is grammar
   laxness on an unsanctioned spelling of the NEW form (KRD-27's draft
   sanctions only `tx[`mint;…)]`), not a regression of a refused class:
   at base the same source refused KARD-E28xx (EIndex subject refusal).
   Recommended follow-up: mirror EIndex's subject refusal in the
   `EMintAsset` check. Not merge-gating: the sanctioned form's semantics
   are fully pinned and value-tested.

2. **LOW — report §5 row-count/table mismatch (CU-203 missing from the
   per-row assessment).** `MK-REPORT.md:204-205` says "K2's 11
   minting-purpose rows" then lists 12 IDs (CU-001, 051, 053, 095, 104,
   108, 113, 129, 137, 201, **203**, 227); the §5 table
   (`MK-REPORT.md:213-225`) has 11 rows and omits CU-203-nft-multisig.
   The count/list is inherited verbatim from K2's own report
   (`lanes/K2-REPORT.md:61-63`, same "11" + 12 IDs with CU-113/CU-001
   dual-noted) — the worker copied faithfully rather than miscounting,
   but the per-row unblocking assessment is one row short of its own
   list. Assessment-only section (no artifacts rewritten — correct per
   the WO); the controller owns the R3-exit dispositions, so nothing
   shipped is wrong. Follow-up: add CU-203's row (its blocking legs are
   the KRD-12 identity-literal class shared with CU-053/CU-227).

3. **INFO — `reg-c07-lexer-columns:16` reproduces at the BASE commit in
   this environment.** My full-forced-suite run showed 5 signatures
   beyond the 17 base ones: `driver-d2:{11,12,29}`, `driver-d3:6`
   (discriminated as load flakes — solo rerun of `test/family_driver/`
   exit 0) and `reg-c07-lexer-columns:16`, which PERSISTS solo at HEAD.
   Per the flake law I A/B'd it at the base commit `b23ed9314` in a fresh
   /tmp tree: **it fails identically there** ("FIX3: preprocessed
   PARSE-004 points at typo token", 1/17) — pre-existing, absent from
   `base-test-failures.txt`, and unreachable from this lane's
   `src/karda/`+`test/karda/` diff (a cabol/pascard lexer-column
   regression test). No NEW lane-attributable signature stands. The
   controller may want to record this environment-sensitivity class.

## Dimension A — law compliance (all pass)

- **ACL scope**: `git diff --name-only b23ed9314..HEAD` is exactly
  `src/karda/locked_surface.ml`, `test/karda/dune`,
  `test/karda/test_karda_mint_view_route.ml`,
  `test/karda/test_karda_minting_route.ml`,
  `test/karda/test_karda_rewarding_route.ml`,
  `lode/language-family/residual-closure-2026-10-05/lanes/MK-REPORT.md`
  — all inside the WO ACL (`src/karda/`, `test/karda/`, the report).
- **Pinned-test updates**: exactly ONE pre-existing test file touched.
  The disclosed wording flip (`MK-REPORT.md:233-247`) is real and
  strength-preserving: `test_karda_rewarding_route.ml:408-414` keeps code
  `KARD-E2801` and pins the COMPLETE new spelling list ("…`rewardingValidator`,
  `mintingValidator`, or `exportValidator`…") — the parser message
  legitimately gained the third purpose
  (`src/karda/locked_surface.ml:1043,1047`). No assertion weakened; no
  other pinned test modified. `test/karda/dune` changes are suite
  registration only.
- **Fixture pins byte-identical**: zero diff in the range on
  `test/family/locked_fc01/`; `shasum -a 256` at HEAD reproduces the
  report's five digests (e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…,
  a806be07…).
- **Five locked-fixture route exits 0 before AND after** (this reviewer's
  own runs, both sides): base tree (git archive of `b23ed9314`) and HEAD
  worktree, `dune exec <lang> -- parse|check <fixture>` — all five exit 0
  on both sides.
- **No attribution trailers** (`git log --format='%H%n%B'` over the three
  commits: no co-authored/generated-by/assisted-by). **No push** (branch
  has no upstream: `git rev-parse --abbrev-ref @{u}` → "no upstream
  configured").
- **Corpus ledgers / register untouched**: no diff under `examples/`,
  `corpus-idiomatic/`, `sections/`, `migration-ledger.json`. R3 owns no
  corpus rows; dispositions N/A per the WO — consistent.
- **REGISTER PROPOSAL correctly numbered**: KRD-27 is FREE at the
  controller HEAD (register tail is KRD-26 at `sections/karda.md:1010`;
  "KRD-27" appears nowhere in the register). KRD-15(2) and KRD-23's
  minting note are amendments to existing rows (no new number needed) —
  matching the WO's "REGISTER PROPOSAL (amend KRD-15(2))". DO/DON'T
  examples present (`MK-REPORT.md:329-352`).

## Dimension B — outcome honesty: "shipped" is TRUE

- **Two-step order (WO's NEVER-both-at-once law)** — verified as two
  separately-gated commits: step-1 `c665e67e6` (2026-10-08 04:51:55)
  contains ZERO occurrences of `mintingValidator` (grep over
  `git show c665e67e6`) — pure policy leg — and its tree (git archive)
  passes the WHOLE `test/karda/` directory serialized (`dune test -j 1
  test/karda/` → exit 0, zero FAILED blocks): the policy-leg commit was
  green standalone BEFORE the combinator commit `85c75fee8` (05:01:01)
  landed.
- **The lane's own suites, rerun by this reviewer**:
  `test_karda_mint_view_route.exe` → `Ran: 17 tests in: 0.14 seconds. OK`;
  `test_karda_minting_route.exe` → `Ran: 23 tests in: 0.12 seconds. OK`
  (counts match the report exactly). Whole directory forced:
  `dune test -j 1 --force test/karda/` → exit 0.
- **K1's no-export postures still refuse E2832**: the
  `test_k1_no_export_postures` stanza (17 cases) is green under dune's
  wiring in the forced directory run. (A direct `dune exec` of that
  executable fails for a missing stanza setenv — an invocation artifact,
  not a lane issue; under `dune test` it is green.)
- **Wrong-purpose fail-closed on MY OWN shapes** (probe suite in a
  pristine-HEAD /tmp tree, 11/11 green): voting (Constr 4) and proposing
  (Constr 5) ScriptInfos under the minting residual reject; malformed
  ScriptInfos reject (DataList, Map, Integer — beyond the worker's
  raw-bytes case); minting tag with 2 fields AND with 0 fields rejects
  against the declared arity-1 record; the REWARDING residual rejects a
  minting ScriptInfo (third direction, worker tested
  spend-on-minting/mint-on-{spending,rewarding,certifying}); my own
  spending fence policy rejects a minting ScriptInfo while ACCEPTING a
  well-formed spending context (the reject is the purpose boundary, not a
  broken policy); per-token slice exactness (own policy minting nft=1 +
  abc=5, each view reads its own token; perturbing either rejects).
- **FAM-2 identity from context only**: the policy slot is the symbolic
  `` `script ``; a literal or other symbol refuses `KARD-E2827` located
  with the FAM-2/KRD-12 wording (`src/karda/locked_surface.ml:1348-1358`,
  pinned at line 4 by the worker's tests and rerun green). The
  datum-declared policy id is the SANCTIONED shape as the review dispatch
  notes: `decode_minting` (`src/karda/locked_surface.ml:2904-2940`) fixes
  the ScriptInfo's own Constr tag + exact arity against the imported
  record and the policy reads the declared field 0 off the ScriptInfo's
  own field list — context-derived, never a literal (verified at value
  level by the worker's field-equality matrix and my slice probes).
- **Failure-set gate (REQUIRED)**: full serialized forced suite
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` → exit 1;
  failing-signature set = ALL 17 base signatures reproduce (constant
  provenance:{6,7}, CPS producer seams:{0,1,10,11,12,13},
  adabasic-installed-api:{0,1,8}, flagship-envelope:5, lsp_compile_helper:5,
  pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2,
  threshold-v2:15, a4g-fc05-residual:12) + the 5 load/base-drift
  signatures resolved in finding 3 (driver-d2/d3 flakes discriminated by
  solo rerun; reg-c07:16 A/B'd at base). **Zero NEW lane-attributable
  signatures.**
- **Sweep**: `python3 scripts/test/family/route_sweep.py --langs karda`
  → exit 0, `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` — matches
  the report; additive-only holds at corpus scale.

## Dimension C — implementation correctness

Read the full `locked_surface.ml` diff (604 insertions). Fail-closed
posture verified in code and at runtime: `decode_minting` TErrors on
wrong tag and on arity mismatch (`validate_exact_list` with the
declared-record message, `src/karda/locked_surface.ml:2904-2940`);
`derive_own_policy` (`:2522-2572`) TErrors on every ScriptInfo shape
that is not minting/spending; `find_own_input` (`:2574-2636`) TErrors on
an own reference absent from the inputs and on a non-Script payment
credential; a non-Constr ScriptInfo fails `UnConstrData` in the CEK (my
probes). Under KMinting the own policy id is read from the
already-validated ScriptInfo field — no second dispatch
(`:2985-2996`); under spending hosts the derive resolves the own input
completely (no cap). Diagnostics carry exact spans (the suites pin
`line 4` locations and exact codes; rerun green). The inertness law is
real: `cp_mentions_mint` gates the derive, pinned by the worker's
inertness test and corroborated by the sweep's 0 drift. The one
correctness gap found is finding 1 (head-symbol laxness).

## Dimension D — test quality + report honesty

The 17 + 23 cases are genuine value-level tests (concrete V3 Data
fixtures, CEK evaluation, accept/reject matrices, located diagnostics),
individually rerun green by this reviewer. Report claims match the diff
everywhere I checked: file list, commit list and order, test counts,
fixture digests, route exits, sweep numbers, failure-set account
(including the worker's own driver-d2 contention record — my run
reproduced the same class and the same green solo rerun), the XR quote
(`XRkarda-REPORT.md:228-230` verbatim: "no minted-amount views … every
real minting policy would degenerate"). Disclosed incidents are honest
and scoped (§6.1-6.7); the runtime-only declared-arity law is a mirrored
design choice from the rewarding precedent, disclosed with its pin. No
hidden limitation found beyond finding 1 (which is a grammar corner of
the new form, not a hidden limitation of a claimed capability — the
claimed capabilities are all true).

## Verdict

**ACCEPT.** The deliverable — a per-purpose fail-closed minting boundary
with FAM-2 identity on the locked module form, shipped in the WO's
two-step order — exists, is value-verified (by the lane's suites and by
this reviewer's own-shape probes), and every gate reruns green. Findings
1-2 are LOW follow-ups (a KRD-06-consistency refusal for the mint view's
head symbol; CU-203's missing §5 row) and finding 3 is controller-side
environment bookkeeping; none is a weakened pin, a silent acceptance of
an unsanctioned purpose, or dishonest reporting.

*Checks were run read-only in the worktree (plus /tmp probe trees at
HEAD, step-1, and base commits); the only file written in the worktree
is this dossier.*
