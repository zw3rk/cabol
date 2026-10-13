verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)

Lane R4MV (`family/r4mv-res01`, lane base `e582c2e00`, merge of landed head
`a0cb5da33` in two-parent commit `c4bb72c5c`). Object of review: the lane
side (`e582c2e00..9f1986c60`, 67 files +3193/−51) and the lane's ports
inside the merge commit (`a0cb5da33..HEAD`, 81 files). All commands below
were run by me, in the lane worktree, at the merged head `c4bb72c5c`, on
2026-10-13.

## Dimension A — law compliance: PASS

1. **[PASS] ACL scope exact.** `git diff --name-status e582c2e00..9f1986c60`
   lists 67 files: five languages' `src/<lang>/` + cabol substrate
   (`src/cps/transform{,_v3_helpers}.ml{,i}`), `test/<lang>/` +
   `test/test_call_cps.ml`, the 9 derived units' `LIMITATIONS.md`/
   `VERIFICATION.md` under `examples/corpus-idiomatic/cardano-2026-08-29/`
   (CU-016/023/043/056/062/095/108/128/201 = the 10 disposition rows), the
   report and `R4MV-dispositions.json`. No ledger
   (`corpus-idiomatic/…/coverage.jsonl`, `STATUS.md`,
   `migration-ledger.json`), no `test/family/locked_fc01/`, no `flake.nix`,
   no style-guide register file appears in the diff.
2. **[PASS] Accepted-row artifact bytes frozen.** The corpus diff touches
   ONLY `LIMITATIONS.md`/`VERIFICATION.md` — no `.cabol/.pascard/.abas/
   .karda/.clog` artifact file is in the lane diff. Every LIMITATIONS
   change is a pure appended `— R4MV (2026-10-13): …` sharpening on an
   existing bullet (read hunk-by-hunk); no bullet deleted, no posture
   weakened. Every touched unit gained the `## R4 R4MV provenance`
   VERIFICATION heading (verified in all 9 diffs).
3. **[PASS] Fixture pins = the LANDED pins.** My run:
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
   pascard,abas,karda,clog}` → `8d249a7e6ba3f89254539fdb643c9450851fdf458a
   e34a1efb48cd357ce84af5` (.cabol — the landing's new pin),
   `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` — byte-identical to
   `lode/language-family/residual-closure-2026-10-05/fixture-pins-stage0.txt`
   at the merged tree.
4. **[PASS] Five route exits 0.** My runs: `dune exec cabol -- parse
   …family_vesting_claim.cabol` 0; `pascard -- parse` 0; `adabasic --
   parse` 0; `karda -- check` 0; `cardalog -- check` 0 (locked manifest v1
   JSON).
5. **[PASS] No trailers, never pushed, no tag at HEAD.**
   `git log --format='%B' e582c2e00..HEAD | grep -E '^(Co-authored-by|
   Signed-off-by|Generated-by|…):'` → "NO TRAILER LINES". The branch has no
   upstream (`git branch -vv`), `git tag --points-at HEAD` is empty.
6. **[PASS] Pinned-test changes are disclosed capability flips that keep
   posture/strength.** karda unknown-key pin `count_at`→`nonsense`: same
   code KARD-E2700, same span 2:18-2:26, in-diff comment
   (test/karda/test_value_views.ml, lane diff); I reproduced the moved
   diagnostic live (below). `installed_api_baseline.json` typed.mli and
   `test_adabasic_installed_api.ml` basic_core.mli digest re-pins: the
   merged pin `4b71957abb67c49dbc67c538bb66e775` equals the actual md5 of
   `src/adabasic/basic_core.mli` at HEAD (my `md5 -q`). EP counting re-pins
   36→37 / 5→9 / sibling 4→8 add the new surface rows with exact-count
   assertions intact (`git diff a0cb5da33..HEAD --
   test/adabasic/test_ep_m4_plutusv3.ml test/karda/test_ep_karda_m4.ml`).
   `test/adabasic/test_adabasic.ml` +3−1 is an additive match-arm extension
   (`Mints_asset_exactly` in `a3a_core_expr_shape`).

## Dimension B — outcome honesty: PASS

7. **[PASS] Census re-derives exactly.** My run:
   `python3 scripts/test/family/gap_census.py --json /tmp/r4mv-census.json`
   → `units: 154  bullets: 8122`, class `mint-field-views` **226 total —
   cabol 34, pascard 33, adabasic 37, karda 64, cardalog 58** — matching
   report §2 verbatim; my independent re-implementation of the four quoted
   patterns over the corpus LIMITATIONS finds **58 units** (report: 58) and
   30/29/31/47 cabol/pascard/adabasic/cardalog unit sections (report:
   30/29/31/47; karda 45 per the script's heading rules). Sample
   hand-verified far beyond 8 rows: all 9 adjudicated units are in the
   census; non-adjudicated samples CU-001, CU-007, CU-008, CU-012, CU-014,
   CU-019, CU-020, CU-031, CU-044, CU-045, CU-050, CU-061, CU-084, CU-104,
   CU-116, CU-147 — each either names a beyond-mint standing blocker in its
   own text (e.g. CU-084.pascard "PAS-15(11) negation, (12) Value ops";
   CU-147.karda "no Value type on this surface"; CU-061.cabol "every policy
   token at amount -1" — an all-names quantifier a census cannot state),
   belongs to the disclosed R3 minting-purpose mesh edge (CU-084/CU-104 —
   exactly §2's disclosure), or is an accepted byte-frozen row (CU-045's
   cabol whole-value bullet). No silently-skipped flip-eligible row found.
8. **[PASS] Dispositions JSON contract-valid, zero flips.** Valid JSON
   array of 10 objects, each with `unit_id/artifact/disposition/note/
   provenance`, dispositions ∈ {accepted, recorded-gap} (4 accepted, 6
   recorded-gap). Every recorded-gap note names the exact missing form AND
   an unblocking condition (CU-016 "Unblocks when a spending-side
   own-policy projection lands"; CU-062 "…a pascard per-policy census form
   and a multi-purpose composition decision"; CU-095 "…at the
   bytestring-construction class"; CU-108.clog names the A6 route gap;
   CU-201 names the comment-only shape). The only prior in-campaign
   disposition for these artifacts (K2: CU-201.karda recorded-gap,
   `lanes/K2-dispositions.json`) is unchanged — no flip anywhere.
9. **[PASS] Route evidence re-run reproduces exactly** (my runs):
   cabol parse ×5 (CU-023/043/056/095/128) exit 0; adabasic parse ×2
   (CU-016, CU-108) exit 0; pascard parse ×1 (CU-062) exit 0; cardalog
   check ×1 (CU-108, locked manifest) exit 0; karda check CU-201 **exit 1,
   `karda vector: empty`** — the recorded standing refusal.
10. **[PASS] Key value-level suites re-run green (mine, at merged head):**
    `test_call_cps` **259/259 OK** (report's 258/258 was the pre-merge lane
    head; the landing itself added +45/−4 lines to this file — see finding
    20); `test_value_views` 16/16 OK; `test_karda_mint_view_route` 20/20
    OK; `test_va_value_predicates` 14/14 OK; `test_vp_value_predicates`
    15/15 OK; `test_minting_boundary` 26/26 OK;
    `test_fl_w2_installed_client` 10/10 OK; `test_ox_h11_installed_client`
    2/2 OK.
11. **[PASS] Shipped-surface probes, one per language, accept + located
    refusal, through the real routes (my runs):**
    - cabol: CU-023 spliced with `CALL "count-mint-assets-under-policy"
      USING WS-POLICY-ID RETURNING WS-MINT` → `cabol parse` exit 0 and
      `cabol compile -o out.uplc` exit 0 ("Wrote …out.uplc") — full-pipeline
      accept. Missing-USING variant: `cabol cps` exit 2 (fail-closed); the
      pre-existing CBL-39 `value-of-mint-asset` arity misuse behaves
      byte-identically (exit 2, same exception) — the new probe mirrors the
      established family; the located refusal is asserted at the API level
      in the green `test_call_cps` (transform.ml:4097
      `Error.raise_located … "count-mint-assets-under-policy requires
      (policy) and a RETURNING variable"`).
    - adabasic: `MINTS_ASSET_EXACTLY(Policy, TokenName, -1)` → `adabasic
      check` `ok:` exit 0 (the negative-literal burn census accepts);
      wrong arity → exit 1, `/tmp/…abas:13:13: error: [ABAS-E2404]
      MINTS_ASSET_EXACTLY expects exactly 3 arguments (policy, name,
      quantity), got 2` — located exactly at the 13:13 pin the report
      claims.
    - pascard: `require Context.Tx.MintsAssetExactly(policyA, tokenA, -1)`
      → `pascard parse` exit 0; wrong arity → exit 1 at
      `9:55: error: [PASC-P5-E010] expected ','` — the family's
      expected-token diagnostic, located.
    - karda: `under: tx[`mint;`count_at("<56-hex>")]` + `whole:
      tx[`mint;`count]` composition → `karda check` `ok:` exit 0; unknown
      key → exit 1 `KARD-E2700 line 2, column 19-line 2, column 27: unknown
      checked-view key `nonsense` for `mint`; the sanctioned keys are
      `asset`, `count_at`, `count`` — the live diagnostic names the two new
      keys. (Locked-route E2827 literal-slot refusals: 6 occurrences in
      test_karda_mint_view_route.ml:289,297 — green in my 20/20 run.)
    - cardalog: the family is checked/reference-executed at A6 (the
      CLG-26 standing status, disclosed); my probe of the public `cardalog
      check` route on a free-form module is correctly refused by the LC2
      locked-shape gate (exit 1, located CLOG-LC2-E-SIGNATORY / E-SHAPE),
      i.e. no unsanctioned route was opened; the value-level surface is
      proven by the 26/26 suite (counts incl. burn entries, absent-policy
      fail-closed no-row, bytewise uppercase-twin dedup — read at
      test/cardalog/test_minting_boundary.ml:680-712).
12. **[PASS] E-code assignment honest.** `grep -rn 'E298[0-5]'` over the
    tree (excluding _build) finds the codes only in
    `src/cardalog/cardano_relations.ml` (the new signature block) and the
    lane's own report — "verified unused repo-wide incl. lode/" holds at
    the merged head.

## Dimension C — re-base fidelity: PASS

13. **[PASS] Merge commit names exactly the 3 documented conflicts.**
    `git show c4bb72c5c` header: `# Conflicts: src/adabasic/
    basic_check_intrinsic.ml, src/karda/locked_surface.ml,
    test/adabasic/test_adabasic_installed_api.ml` — the report's §8 list.
14. **[PASS] Both sides preserved in every conflict resolution.**
    - basic_check_intrinsic.ml: landing's table dispatch
      (`Plutus_v3.find_intrinsic` at :155) AND the lane's
      `is_mints_asset_exactly = is_primitive Plutus_v3.Mints_asset_exactly`
      (:202), checker arm (:386), `check_call` dispatch (:1695), E2404
      block/`check_mints_asset_exactly`/`check_integer_quantity_operand`
      (6 occurrences).
    - karda: the landing's split stands (locked_surface.ml now 218 lines;
      Locked_lex/parse/check/resolve/ast/emit/prim present) and the lane's
      census surface is ported into it — `EMintCountAt/EMintCount` in
      locked_ast.ml (4), locked_parse.ml (4), locked_check.ml (2);
      `LMintCountAt/LMintCount` in locked_ast.ml (5), locked_emit.ml (4),
      locked_check.ml (2); `V_mint_count_at/V_mint_count` rows with
      `"TxInfo.mint.count_at"/"TxInfo.mint.count"` names in locked_prim.ml
      :49-58; resolver arms locked_resolve.ml:153,158; shipped library
      `view TxInfo.mint.count_at;` + ScriptContext alias in
      src/karda/lib/PlutusV3.karda:75-76; `DECLARE INTRINSIC
      MINTS_ASSET_EXACTLY(…)` in src/adabasic/lib/PlutusV3.abas:30.
    - test_adabasic_installed_api.ml: re-pinned to the merged interface —
      digest `4b71957abb67c49dbc67c538bb66e775` (:145) equals the actual
      `md5 -q src/adabasic/basic_core.mli` at HEAD; both sides' provenance
      comments kept (:101-134).
15. **[PASS] No landing content silently reverted.** Of the 503 files the
    landing changed (e582c2e00..a0cb5da33) and the lane's own diff never
    touched, only 14 differ at HEAD — exactly the documented port/count
    files (the 12 karda/adabasic split modules + lib files, the 2 EP
    counting tests). I read the 17 deleted lines among them: all are
    pattern-match arm extensions (`| EMintAsset _` → `| EMintAsset _ |
    EMintCountAt _ | EMintCount _` class) or exact-count re-pins. No
    upstream deletion.
16. **[PASS] Gates re-run by me on the merged tree.** Build:
    `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0. Sweep:
    `python3 scripts/test/family/route_sweep.py --langs cabol` →
    `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` (the report's merged
    sweep claims 5×154 HOLD; I re-ran cabol per the review scope).
17. **[PASS] driver-d2 contention discrimination holds under my own
    rerun.** Solo quiet-window run: `dune exec -j 1
    test/family_driver/test_driver_d2.exe` → `Ran: 50 tests in: 9.50
    seconds. OK`, exit 0 — the contended signature does not reproduce
    solo at the merged head, consistent with the report's
    landing-itself-fails-harder evidence. Per the ask: the 4
    upstream-fixed signatures (adabasic-installed-api:{0,1,8} +
    pascard-pc03-installed-api:0) absent from the merged gate are landing
    improvements (PASS); reg-c07:15 absence is the ruled TMPDIR class
    (PASS). The full `dune test -j 1 --force` gate was NOT re-run by me
    (hours-scale); the lane's /tmp/gate2.log claim of 14/18 + 2
    discriminated deltas is consistent with everything I did run, and the
    discriminable parts were independently confirmed.

## Dimension D — report + register: PASS

18. **[PASS] Report claims match the diff.** Six ship commits listed in §1
    match `git log` exactly (`ded94304e` cabol, `89b22176c` karda,
    `d1e4de586`+`6aef95375` adabasic, `29f5b73e2` pascard, `9363c66d6`
    cardalog); census numbers re-derive (finding 7); all gate numbers I
    re-ran match (findings 10, 16); the dated RE-BASE section §8 documents
    the 3 conflicts and the gates re-run on the merged tree, all verified
    (findings 13-17).
19. **[PASS] REGISTER PROPOSAL present; THIS lane drafted CBL-42, PAS-27,
    ABA-37, KRD-30, CLG-29** (report §8:333-474, each with verbatim rule
    text + DO + DON'T). I verified the claimed tails exist in the register
    files today: CBL-41 (cabol.md), PAS-26 (pascard.md), ABA-36
    (adabasic.md), KRD-29 (karda.md), CLG-28 (cardalog.md:428) — so this
    lane's five next-numbers are correctly sequenced against the racing
    siblings; final numbers are the controller's.
20. **[NOTE, severity minor] test_call_cps count 258→259.** Report §1/§6
    say 258/258 (true at the pre-merge lane head); at the merged head I
    count 259 — the landing itself added tests to test/test_call_cps.ml
    (`git diff e582c2e00..a0cb5da33 -- test/test_call_cps.ml` = +45/−4).
    The re-base §8 re-ran the suites "OK" without restating the count. Not
    a dishonesty — recording for the controller's ledger.

## Findings (all minor; none blocks merge)

21. **[minor] Duplicate section number "## 8"** in R4MV-REPORT.md —
    "## 8. REGISTER PROPOSAL" (line 325) and "## 8. Re-base onto the
    explicit-purpose landing" (line 476). Cosmetic; renumber on merge.
22. **[minor] Dispositions provenance wording** — five recorded-gap rows
    (CU-016.abas, CU-062.pascard, CU-095.cabol, CU-108.abas, CU-108.clog
    in R4MV-dispositions.json) carry provenance "No artifact change —
    accepted row, byte-frozen (goal §0.7)" while their `disposition` is
    `recorded-gap`. The wording tracks the artifact's own parse state
    (all five routes exit 0 — I re-ran them) rather than the class-row
    disposition; CU-201.karda uses the correct recorded-gap wording. The
    controller should not read "accepted" from the provenance field when
    scripting ledger flips — use `disposition`.
23. **[minor] Committed sweep artifact outside the enumerated ACL.**
    `lode/language-family/residual-closure-2026-10-05/
    sweep-r4mv-rebase-merge.jsonl` was committed inside the merge commit
    (evidence of the §8 sweep). The WO's write ACL names report +
    dispositions; sibling lanes' sweep files sit untracked in the
    controller tree. Generated evidence, harmless, but strictly beyond the
    enumerated list — controller may untrack on merge.
24. **[observation, pre-existing backlog] cabol CALL-probe arity misuse
    surfaces on the `cabol cps` route as an uncaught
    `Cabol_cps.Transform_error.Error(_)` (exit 2), not a located CLI
    diagnostic** — the new probe mirrors CBL-39's identical behavior (I
    reproduced both); the located refusal is real at the API level
    (asserted with line/col pins in the green test_call_cps). Backlog
    item, not a lane defect.

## Verdict

ACCEPT. Every law dimension passed under my own runs; the ship is real,
additive, value-level tested, honestly reported; the re-base preserved
both sides with gates re-run; zero flips is the truthful adjudication
(accepted rows frozen, recorded-gap rows carry named standing blockers I
spot-verified in their own bullet text). Findings 20-24 are minor
record-keeping notes for the controller.
