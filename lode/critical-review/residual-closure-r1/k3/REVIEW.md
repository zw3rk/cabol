verdict: ACCEPT

# K3 lane review — karda KARD-E2830 ×13 (residual-closure R1)

Reviewed diff `c28eeb4ee..ee8c129f7` (4 commits) in worktree
`cabol-k3-res01`, branch `family/k3-res01`. All four review dimensions
verified by execution in this session; every check below was run by the
reviewer, none inherited from the author's report.

## Findings

1. **minor — CU-047 retarget pins the CU-105 canonical record where a
   unit-mined module existed.** The retarget
   `ListingDatumV1.ListingDatum -> ListingDatumV1.Listing`
   (`examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.karda:61`)
   pins the module's canonical `Listing` (tag 0, arity 3: price, vendor,
   owner — mined from CU-105;
   `src/family_datums/family_datums_data.ml:685-687`), while the installed
   set also carries `AskDatumV1.ask_datum` (tag 0, owner + payouts — mined
   from CU-047's own clog:126 + LIMITATIONS.md:18;
   `src/family_datums/family_datums_data.ml:364-369`), which is closer to
   the unit's own recorded shape and is the module the unit's clog sibling
   imports. NOT a forced flip: the accepted shape is the declared record of
   the module the artifact itself imports (KRD-14 sanctioned), the guard
   reads only the declared `owner` field (artifact :53), the divergence is
   disclosed in the disposition note ("the module's alternates record
   CU-047's own payout-carrying sibling shape as divergent-by-source"), and
   the original W2 import choice is preserved. Controller may prefer
   AskDatumV1 for cross-language shape consistency at ledger-flip time; not
   blocking.
2. **minor — CU-048 pinned record is narrower than the source's sum wire
   shapes (disclosed).** `NebulaTradeDatumV1.NebulaTradeDatum` (tag 0,
   single `owner`) narrows the decode vs the source's Listing|Bid sum
   (tag 0/arity 3 and tag 1/arity 2, owned by sibling TradeDatumV1;
   `src/family_datums/family_datums_data.ml:1060-1064`). The Cancel guard
   reads only the declared `owner` (artifact :132), the swap targets the
   unit's own mined module, and the artifact header records the dropped
   variant payloads and Sell/Buy legs — faithful, disclosed, not blocking.
3. **observation (controller-owned, correctly flagged by the lane) —
   CU-118's coverage.jsonl row carries an absolute controller-repo
   path.** `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` records
   `/Users/angerman/Projects/zw3rk/cabol/examples/...CU-118...karda`, so
   the worktree sweep graded the controller's unfixed copy (CU-118 shows
   HOLD, not IMPROVE). The report discloses this (K3-REPORT.md
   "Uncertainties" §2). Reviewer re-ran the route on the worktree
   artifact: exit 0. The scripted ledger flip from K3-dispositions.json
   covers the row; the controller should re-point/re-check the path from
   the merged tree.
4. **observation (controller-owned, pre-existing) — the stage-0 base
   failure record does not itemize the non-OUnit property failure.** The
   full suite carries `GENERATED-PROPERTY-FAILED
   property=generated-model-invalid-renderers` /
   `Failure("officialIrSourceJsonCandidateCircuits expected [], got
   [lookup_balance]")` from test/property (no `Error: <name>:<idx>`
   signature). It reproduces identically in the stage-0 base capture
   `/tmp/res-stage0-fulltest.log:4911` — pre-existing at the campaign
   base, outside this lane's scope, recorded here so the merge gate does
   not mistake it for a lane regression.

## Checks run (all by the reviewer, in the worktree, this session)

- **Lane commits / trailers / push:** `git log c28eeb4ee..HEAD` → 4
  commits (b79b4ac04 checker fix + tests, 5a166619d artifact rewrites,
  8eff31318 provenance notes, ee8c129f7 report + dispositions); trailer
  grep (co-authored/generated-by/assisted-by) → no match; `git branch -vv`
  → no upstream (never pushed); `git status --short` → clean.
- **ACL:** `git diff --name-only c28eeb4ee..HEAD` → exactly 25 files: 10
  own-row `.karda` artifacts + 11 own-row `VERIFICATION.md` + K3-REPORT.md
  + K3-dispositions.json + `src/karda/locked_surface.ml` +
  `test/karda/test_karda_locked_route.ml`. No controller-owned file, no
  other lane's row, no `test/family/locked_fc01/`, no register file.
- **Fixture pins (COMMON-LAWS check, run myself):**
  `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` —
  byte-identical to the report's pins. All five routes exit 0 (cabol /
  pascard / adabasic `parse`; karda / cardalog `check`). An earlier
  batch-loop run of mine reported five exit-1s — that was my own zsh
  word-splitting bug (empty verb), re-run individually: 0 0 0 0 0.
- **Per-row routes (13):** `DUNE_CACHE=enabled direnv exec . dune exec
  karda -- check <artifact>` → CU-006/017/024/047/048/061/118/138/146/153/212
  all exit 0; CU-019 exit 1 `KARD-E2830 line 70, column 18-line 70,
  column 30: type FactoryDatum is not declared … no recorded shape`;
  CU-033 exit 1 `KARD-E2830 line 58, column 19-line 58, column 32:
  type RegistryDatum is not declared … no recorded shape`. Matches the
  dispositions file exactly.
- **Semantic intent (base comparison):** full non-comment diff of the 10
  artifacts is confined to combinator type references + `imports:` lines
  (git diff -U0 filtered) — no guard, require, or body line touched. The
  seven claimed fail-closed bodies verified: CU-006:125, CU-017:57,
  CU-024:123, CU-118:236, CU-138:143, CU-146:138, CU-153:257 all end
  `0b` with zero `datum`` ` reads. Field-reading rows verified:
  CU-047:53 reads `owner`; CU-048:132 reads `owner`; CU-212:131,133 read
  `buyer`/`seller` — all declared by the pinned records. CU-118 base
  comparison via `git show c28eeb4ee:<repo-relative-path>` (absolute-path
  row, worktree prefix stripped) → single-token retarget
  `SubscriptionDatumV1.SubscriptionDatum -> …subscription_datum` at :243.
- **Declared shapes:** every referenced module/record verified in
  `src/family_datums/family_datums_data.ml` — AuctionStateV1.AuctionState
  :382-386, EscrowDatumV1.initiation :532-536, StateV1.State :1012-1015,
  ListingDatumV1.Listing :685-687, NebulaTradeDatumV1 :748-751,
  MultisigDatumV1 :736-739, SubscriptionDatumV1.subscription_datum
  :1030-1033, EscrowContributorDatumV1 :526-529, PingPongStateV1.pinged
  :838-841, UniswapDatumV1.uniswap_pool (tag 1) :1078-1081,
  EscrowV1.escrow :550-553; FactoryDatumV1 :556-559 and RegistryDatumV1
  :934-937 carry empty `constructors` (shape-unrecorded). Gap rows'
  "no other mined module declares it" claims verified: StorageDatumV1
  (CU-033's own clog module) is also shape-unrecorded (:1019-1024);
  ProductDatumV1 declares a different type for CU-020.
- **Checker fix correctness (src/karda/locked_surface.ml:1446-1466):**
  `find_schema` prefers an exact canonical CamelCase/snake match over
  `FD.find`'s case-insensitive data-order first match, fallback unchanged
  → unknown imports still refuse KARD-E2810. Collision analysis
  independently recomputed over all 135 module names: exactly two
  case-insensitive collisions (Multi/MultisigDatumV1, Holo/Hololocker…),
  and in both the data-order-first module shadows the second (data
  indices 63/64 and 47/49) — the report's semantics table is exact. Blast
  radius verified by grep + route: only CU-061's `.karda` spells the
  shadowed name; CU-144 (`MultiSigDatumV1`, exact) and CU-050
  (`HoloLockerStateV1`, exact) still exit 0 after the fix. The CU-061
  close-HEAD diagnostic in the class card ("imported module
  MultisigDatumV1 (MultiSigDatumV1)") proves the misresolution was real —
  this is a defect fix, not a shape-acceptance change; the sibling
  direction still refuses located (tested).
- **Provenance notes:** exactly one `## R1 K3 provenance` heading in each
  of the 11 touched units' VERIFICATION.md (grep-counted).
- **Language-scoped tests (as the review ask names):**
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda` → exit 0;
  direct executable run → `Ran: 43 tests in: 0.95 seconds. OK` (40 + 3
  new). Test-file diff is additions only (108 insertions, 0 deletions) —
  no weakened assertion. The three new tests are value/diagnostic-level,
  not structural smoke: check-positive on the CU-061 spelling; located
  refusal `KARD-E2830 … line 10` naming module + declared record for the
  sibling direction; and a real-evaluation threshold matrix
  (compile_auto → Eval.evaluate_validator_with_data) accepting 2-of-3
  and rejecting 1-of-3, 0-of-3, wrong-arity (2 fields), wrong-tag
  (tag 1) datums against the tag-0/arity-5 record.
- **Full serialized suite (base-signature gate, run myself):**
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1 with
  EXACTLY the 17 recorded base signatures (my extraction:
  `BASE: 17 | LOG: 17`, `NEW: []`, `BASE not in log: []` against
  `…/residual-closure-2026-10-05/base-test-failures.txt`); the lone
  non-OUnit property failure reproduces byte-identically at the campaign
  base capture (finding 4). No karda executable in the failing set.
- **Route sweep:** `python3 scripts/test/family/route_sweep.py --langs
  karda` → `sweep: 154 rows  HOLD 144  IMPROVE 10  REGRESS 0`, exit 0;
  the 10 IMPROVE artifacts enumerated from the sweep JSONL are exactly
  this lane's 10 rewrites; CU-118's HOLD is the absolute-path ledger
  artifact (finding 3).
- **Dispositions file:** valid JSON, 13 rows, unit set == WO's 13 rows,
  all five fields present per row, 11 `accepted` + 2 `recorded-gap` —
  matches the report's per-class table and the diff (no touched row
  missing, no claimed-accepted row the diff doesn't re-express; CU-061's
  no-artifact-change posture is correctly the 11th accepted).
- **Register citations:** KRD-14 (karda.md:181), KRD-17(b) (:292),
  KRD-22 (:757), KRD-10 (:133) all exist and say what the notes claim.

## Honest-reporting assessment

Report and dispositions are complete (both mandatory deliverables
committed), the REGISTER PROPOSAL is present, and every uncertainty I
could independently check is accurately disclosed: the CU-061
fix-mechanism deviation from the three listed guidance options (a defect
fix inside the lane ACL with tests, including the negative direction),
the CU-118 absolute-path ledger issue, the sum-typed decode narrowing on
CU-017/146/153, and the CU-047 alternates divergence. I found no
limitation in the diff that the report hides. The two recorded-gaps are
correct postures (register-refused shapes, mining law cited, unblocking
owner named), not dodge — the alternative modules are themselves
shape-unrecorded.

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)
