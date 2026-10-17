# R-P LANE REVIEW — gap-closure 2026-10-03, stage W1

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)
worktree: `/Users/angerman/Projects/zw3rk/cabol-rp-gap01`, branch `family/rp-gap01`
range: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (4 commits:
`56ca3bacd` substrate, `172e0dae0` main, `1799f9fb0` match extension,
`2e068b6f5` report)

## Verdict: REVISE

The implementation is sound and law-compliant; every gating check I ran
passes (ACL/amendment, fixture pins, additive-only spot-parses, lane
17/17, no new failing suite vs a clean base checkout). One blocking
finding is a false verification claim inside the author's report
(finding 1): the PC-03 note asserts a repo-root run "exits 0 on this
tree" and that "the lane's additive changes did not move any pinned
CRC" — neither replicates; the lane did move the `Cabol_pascard__Pascard`
CMI CRC (necessarily, since `pascore.mli`/`surface_ast.mli` grew) and the
pin was already red at base. The report must be corrected and the PC-03
re-pin surfaced to the controller before merge. The code needs no change.

## Findings

1. **BLOCKING (report accuracy, no code defect)** —
   `lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md:174-180`
   claims: "`dune exec _build/default/test/pascard/test_pc03_installed_api.exe`
   exits 0 on this tree, i.e. the lane's additive changes did not move any
   pinned CRC". Replicated neither part:
   - On this tree, from the repo root, the suite **exits 1**; the actual
     `Cabol_pascard__Pascard` CMI digest is `36b0dff901737f89c42335556bed8e1d`
     against the pin `a8385346fa3c737060b969b63be266b9`
     (`test/pascard/test_pc03_installed_api.ml:35-37`).
   - At the base commit `0de2afb39` (clean `git archive` checkout built
     green in `/tmp/rp-rev-base`), the same suite **also exits 1** with
     actual digest `7114a270757872d3988eabebd0edaf1e` — the pin was
     already broken at base, and the lane **did** move the CRC
     (base `7114a270…` → tree `36b0dff9…`), as the diff makes necessary:
     `src/pascard/pascore.mli:151-166` and `src/pascard/surface_ast.mli:103-122`
     grew public variants, and the test's own header documents that
     imported-interface CRC moves shift these pins. So the test verdict is
     red→red (no new failure — the report's FAIL/FAIL table row is
     correct), but the note's evidence claim and its conclusion are false
     and would mislead merge bookkeeping (the controller would believe no
     PC-03 re-pin is needed). The same §3.6 intro sentence "they pass under
     `dune exec` from the repo root … on BOTH trees" does not replicate:
     all three pre-existing failures fail identically from the repo root
     on both trees in my runs. Most plausible reconstruction: the author's
   green came from a stale `_build/install` (direct `dune exec` of an
   already-built exe does not rebuild the install tree). Required fix:
   correct §3.6 (drop the exits-0/did-not-move claims; state the CRC move
   and the pre-existing red pin) and flag PC-03 for deliberate controller
   re-pinning at merge.
2. **MINOR (documentation completeness)** — the semantics table's Tag row
   (`RP-REPORT.md:54`) lists only "non-Constr redeemer → UnConstrData →
   reject" as the failure mode, but a Tag-only arm also pins the tag's
   Constr arity to exactly 0: `src/pascard/canonical_v2.ml:1480-1509`
   (`arm_max_redeemer_index` counts only *field* reads; `Int_redeemer_tag`
   yields -1) → `constr_arity = 0` at `canonical_v2.ml:1552-1556`, so a
   fielded redeemer `Constr tag [x]` rejects at the exact-arity gate
   (`src/backend/residual_sc_fragment.ml:570-598` — PNullList reject).
   Fail-closed and consistent with the "reads declare the ABI" design the
   report argues for, but this policy-visible consequence of a bare Tag
   read deserves a sentence in the table / register proposal.
3. **MINOR (test gap)** — the report's consumption-matrix claim that mixed
   `ValuePaidToAtLeast` combos (e.g. literal beneficiary + `IntField`
   amount) refuse with the located `PASC-P5-E022`
   (`RP-REPORT.md:85-87`) has no case in
   `test/pascard/test_rp_redeemer_fields.ml`. I verified the behavior
   live (probe below: located `8:5 [PASC-P5-E022]`); one assert would pin
   it against regressions.

## Checks run (all during this review, in the worktree unless noted)

1. **ACL / paths** — `git log --name-status 0de2afb39..HEAD`: touched
   files are exactly `src/backend/residual_sc_fragment.{ml,mli}`,
   `src/pascard/{surface_ast,surface_ast.mli,surface_bridge,surface_resolve,pascore,pascore.mli,canonical_v2,v2_teaching,v2_teaching_core}.ml*`,
   `test/pascard/{dune,test_rp_redeemer_fields.ml,test_scalar_pkh_const.ml}`,
   `lode/.../lanes/RP-REPORT.md`. ⊆ WO-ACL ∪ amendment. The amendment is
   verified controller-side: `git -C <worktree> show
   integration/corpus-idiomatic-translation-20260917:lode/language-family/gap-closure-2026-10-03/work-orders/WO-RP.md`
   lists `src/backend/residual_sc_fragment.ml` + `.mli` under "ACL
   amendment dwfq-a796225f-1, 2026-10-03" (exactly the additive
   `with_redeemer_tag` combinator, own commit, no other substrate files);
   controller commit `7c5523af6` records the ruling. The substrate commit
   `56ca3bacd` is +54/+18 insertions, 0 deletions, one combinator + one
   binder-role + mli export — in scope. The report carries the marked
   amendment entry (§1) citing the ruling id.
2. **Hygiene** — no attribution trailers in the 4 commit messages (grep
   for co-authored/generated-by/assisted-by: none); no upstream for
   `family/rp-gap01` (not pushed); no tags contain the lane commits;
   commits linear single-parent; `git diff 0de2afb39..HEAD --
   test/family/locked_fc01 flake.nix corpus-idiomatic examples/corpus-idiomatic
   lode/language-family/locked-surface-migration-2026-09-14` → 0 files.
3. **Fixture pin check** (COMMON-LAWS) —
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   `e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…` — identical to
   the report §4, to the controller repo's copies, and to the base-commit
   git blobs (blob OIDs equal base==HEAD for all five). Route exits, run
   by me via `DUNE_CACHE=enabled direnv exec . dune exec <fe> -- <verb>
   <fixture>`: `exit=1` for cabol/parse, pascard/parse, adabasic/parse,
   karda/check, cardalog/check — the recorded pre-lock baseline.
4. **Additive-only spot-parse** — parsed 5 pascard corpus artifacts
   (read-only, controller repo) with the lane's `pascard`: CU-057, CU-006,
   CU-024, CU-229, CU-111 all `exit=0` with `name:` diagnostics, matching
   each unit's VERIFICATION.md baseline (`exit: 0`, parsed-clean). Also
   `examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard`
   and `FC02-hello-owner/pascard/port.pascard` → `exit=0`. Locked fixture
   rejects (`exit=1`). Grammar read branch-by-branch
   (`src/pascard/surface_bridge.ml:155-270`): the only newly accepted
   shapes are `X.Redeemer.Tag` / `X.Redeemer.IntField(n)` /
   `X.Redeemer.BytesField(n)`; the datum path, the "only Datum.<field>"
   rejection (same code/span/message), and the `v2_ident` error
   pass-through are preserved; the bare-`require` guard fires only on
   third components ∈ {tag,intfield,bytesfield} that no existing accept
   used. No positional renumbering (new AST/operand variants appended;
   existing matches only extended).
5. **Codegen byte-stability signal** — size/cost envelope prints are
   byte-identical base vs tree (`FC03-v2 pretty=61139 compact=38215
   map=20421 flat=649 double_cbor=655`; `FC01 … exceeded 245323 > 30000`
   in both) — consistent with field-less arms keeping arity 0 and the
   residual for existing programs being unchanged.
6. **Lane tests** — `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv
   exec . dune exec -j 1 test/pascard/test_rp_redeemer_fields.exe`:
   ```
   .................
   Ran: 17 tests in: 1.78 seconds.
   OK
   ```
   (`dune test -j 1 test/pascard/test_rp_redeemer_fields.exe` as an alias
   target does not exist — the stanza is an action test; the direct exec
   above is the lane's own recorded invocation.) Tests are value-level:
   concrete Constr redeemers through `Eval_reference`, accept and reject
   sides, primitive-named decode failures (`unbdata`/`unidata`/
   `unconstrdata`/`taillist`), short+long field lists, pinned
   line:col diagnostics (8:46 E005, 5:28 E010, 8:50 E010, 8:33 E002,
   8:37 E010), and the prior-Sha256 accept/reject pair.
7. **Language-scoped suite** — `DUNE_CACHE=enabled direnv exec . dune
   test -j 1 test/pascard` → exit 1 with exactly three failing suites:
   `threshold-v2:15`, `flagship-envelope:5`, `pascard-pc03-installed-api:0`.
   Verified pre-existing: at a clean base checkout (`git archive
   0de2afb39` → `/tmp/rp-rev-base`, `dune build -j 1` exit 0) all three
   suites exit 1 from the repo root with identical assertion sites and
   messages (threshold `test_threshold_v2.ml:896-897` "FC03 FC03-v2:
   pretty finite envelope"; flagship `test_flagship_envelope.ml:257-264`
   "exceeded 245323 > 30000"; pc03 Pascard CMI digest mismatch). The lane
   introduces **no new failing suite** in the pascard scope.
8. **Mixed-operand probe** (finding 3 evidence) — hand-written
   `ValuePaidToAtLeast(<56-hex literal>, Context.Redeemer.IntField(0))`
   via `pascard check`: `fail:` with
   `/tmp/rp-rev-probes/mixed.pascard:8:5: error: [PASC-P5-E022]
   unsupported teaching lowering…` — located, fail-closed, as the report's
   matrix claims.
9. **Correctness read of the full diff** — lowering matches the semantics
   table: `with_redeemer_field` (redeemer walk → UnConstrData → SndPair →
   n×TailList → HeadList → UnIData/UnBData) and the new
   `with_redeemer_tag` (UnConstrData → FstPair, tag already an integer)
   at `src/backend/residual_sc_fragment.ml:3201-3350`; the dispatch gate
   `validate_exact_list` (`residual_sc_fragment.ml:570-598`) rejects
   short lists at PTailList and long lists at the PNullList named reject;
   resolver diagnostics are fatal (`src/pascard/surface_resolve.ml:1741-1742`
   — non-empty diagnostics ⇒ `Error`), so the placeholder operands on
   error paths (`"<invalid>"`, `Int_lit 0`) never reach codegen; all
   `*_bound` consumers pre-exist at the base commit (checked against
   `git show 0de2afb39:src/backend/residual_sc_fragment.mli`). The only
   existing test file touched (`test_scalar_pkh_const.ml`, +9−2) extends
   two matches to cover the new operand variant with the exact prior
   assertion text — no weakening. The report's §6 limitations (opaque
   evaluator rejects, raw `tailList` short-list diagnostic, E025 as
   defense-in-depth, exact-arity design choice) all match what the code
   shows.

## Honesty assessment

The report is present, structured per COMMON-LAWS §return-contract, and
its gating claims replicate: fixture digests/exits, 17/17 lane suite,
spot-parse invariance, ≥10-artifact record, FAIL/FAIL base comparison for
the failing family, GAP-class "narrowed, not retired" with named
remaining gaps (comparisons between reads, CountUnique threshold from
read, Boolean/nested-Constr reads), and a verbatim REGISTER PROPOSAL
(PAS-33 + PAS-13 amendment) that matches the observed surface. The one
false claim is finding 1 (the PC-03 root-run/“did not move any pinned
CRC” note, and the cwd-sensitivity mechanism sentence it rests on). That
is a verification-accuracy defect in a mandatory deliverable, not a
hidden code regression — hence REVISE, not REJECT.
