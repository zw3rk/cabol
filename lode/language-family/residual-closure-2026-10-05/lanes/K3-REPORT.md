# Lane K3 report — karda undeclared-type residuals ×13 (KARD-E2830)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worker: GLM-5.3-Flash, isolated
worktree `cabol-k3-res01`, branch `family/k3-res01` (base = R0 baseline
`c28eeb4ee`). Independent GLM-5.3 review expected per COMMON-LAWS.

## Summary

Eleven of thirteen rows flipped to `accepted`, two recorded as
`recorded-gap`:

- **6 declared-name retargets** inside the already-imported module — the
  artifact referenced a stand-in type name; the module set declares the
  record under its own name: CU-006 `AuctionStateV1.AuctionState`,
  CU-017 `EscrowDatumV1.initiation`, CU-047 `ListingDatumV1.Listing`,
  CU-118 `SubscriptionDatumV1.subscription_datum`, CU-146
  `PingPongStateV1.pinged`, CU-153 `UniswapDatumV1.uniswap_pool`.
- **4 import swaps** to the sibling module that declares the unit's own
  mined shape (class-guidance preference 1): CU-024 → `StateV1.State`,
  CU-048 → `NebulaTradeDatumV1.NebulaTradeDatum`, CU-138 →
  `EscrowContributorDatumV1.escrow_contributor_datum`, CU-212 →
  `EscrowV1.escrow`.
- **CU-061**: no artifact change — the artifact already names
  `MultisigDatumV1.MultisigDatum` and the module set declares exactly
  that record (mined from this unit's banner). The refusal was
  checker-side name shadowing: the module set carries two case-colliding
  CamelCase siblings (`MultiSigDatumV1` from CU-144,
  `MultisigDatumV1` from CU-061) and `Family_datums.find`'s
  case-insensitive either-spelling scan returned the data-order first
  match (`MultiSigDatumV1`, CU-144's different shape). Fixed in
  `src/karda/` (lane ACL): `locked_surface.check_program` now resolves an
  exact canonical CamelCase/snake spelling first, with the either-spelling
  lookup as fallback (`src/karda/locked_surface.ml:1445-1466`).
- **CU-019 / CU-033**: `recorded-gap` — the installed module set records
  NO constrType shape for `FactoryDatumV1` / `RegistryDatumV1`
  (name-resolvable, shape-unrecorded; the D-S mining law keeps an empty
  `constructors` list where no unit record pins a field list, never a
  fabricated shape). No sanctioned `Module.Type` reference exists to
  retarget to; provisioning would need a `Family_datums` addition
  (controller-owned, outside this lane's hard ACL) or an inline artifact
  declaration (module-side vocabulary, refused by the KRD-22 DON'T).

## Per-class verdict (KARD-E2830, checker-semantic, 13 rows)

| Row | Disposition | Mechanism |
|---|---|---|
| CU-006 | accepted | retarget `Datum` → `AuctionState` (policy reads no datum field, 0b) |
| CU-017 | accepted | retarget `EscrowDatum` → `initiation` (sum tag 0; 0b body) |
| CU-019 | recorded-gap | module shape-unrecorded; unblocks via controller datum-schema decision |
| CU-024 | accepted | import swap → `StateV1.State` (unit's own banner shape) |
| CU-033 | recorded-gap | module shape-unrecorded; unblocks via controller datum-schema decision |
| CU-047 | accepted | retarget `ListingDatum` → `Listing` (guard reads declared `owner`) |
| CU-048 | accepted | import swap → `NebulaTradeDatumV1.NebulaTradeDatum` (guard reads declared `owner`) |
| CU-061 | accepted | checker resolution fix (exact-canonical-first); artifact unchanged |
| CU-118 | accepted | retarget `SubscriptionDatum` → `subscription_datum` (0b body) |
| CU-138 | accepted | import swap → `EscrowContributorDatumV1.escrow_contributor_datum` (0b body) |
| CU-146 | accepted | retarget `PingPongState` → `pinged` (nullary sum tag 0; 0b body) |
| CU-153 | accepted | retarget `UniswapDatum` → `uniswap_pool` (sum's Pool arm; 0b body) |
| CU-212 | accepted | import swap → `EscrowV1.escrow` (guards read declared `buyer`/`seller`) |

Provenance discipline: every rewritten combinator retarget references a
record the installed module set already declares (KRD-14 sanctioned
form); six of the eight fail-closed bodies read no datum field, so the
tag+arity the combinator fixes never changes acceptance (net relation
unchanged; recorded per row in the dispositions file and in each unit's
`VERIFICATION.md` under `## R1 K3 provenance`). CU-047/CU-212 read
declared fields (`owner`; `buyer`/`seller` as T_unrecorded → the
membership-left TUnknown arm), the same fields their headers document.

## Semantics of the one surface change (module resolution)

`src/karda/locked_surface.ml` (`check_program`, step 1):

| Spelling | Before | After |
|---|---|---|
| `MultisigDatumV1` (exact canonical of CU-061's mined module) | resolved to `MultiSigDatumV1` (CU-144 shape: signatories/minNumSignatures) → E2830 on `MultisigDatum` | resolves to `MultisigDatumV1` (CU-061 shape: signers/threshold/fund_policy_id/fund_asset_name/spending_limit) |
| `MultiSigDatumV1` (exact canonical of CU-144's module) | `MultiSigDatumV1` | unchanged (exact match, same schema) |
| any non-canonical spelling (e.g. `nosuchmoduleV1`, case variants) | case-insensitive either-spelling `FD.find` | unchanged (fallback path) |
| `HololockerStateV1` (exact canonical; only corpus user spells `HoloLockerStateV1`) | would resolve to `HoloLockerStateV1` (data-order first) | resolves to `HololockerStateV1`; both declare the identical owner/status State, so no observable change |

The two collision pairs were computed over all 135 module names
(case-insensitive CamelCase duplicates): `MultiSigDatumV1`/
`MultisigDatumV1` and `HoloLockerStateV1`/`HololockerStateV1` — no
snake_case collisions. Blast radius verified by grep: karda artifacts
spelling `MultisigDatumV1` = CU-061 only; `MultiSigDatumV1` = CU-144
(+ 7 import lines in `test/karda/test_karda_locked_route.ml`, all exact
canonical, all still passing); `HoloLocker*` = CU-050 only (sweep HOLD,
exit 0). Sibling-language artifacts (e.g. CU-061 `.abas`) resolve through
their own language checkers — untouched.

## Test evidence (all commands run in this session)

- New/extended suite `test/karda/test_karda_locked_route.ml` (43 tests,
  was 40): check-positive `form-module-case-collision` (the CU-061
  spelling + signers/threshold idiom checks clean — refused E2830 before
  the fix); located diagnostic `collision-sibling-type` (the resolution
  does not smear the other way: `MultisigDatumV1.MultiSigDatum` refuses
  `KARD-E2830 line 10, column 19-line 10, column 32: type MultiSigDatum
  is not declared by the imported module MultisigDatumV1
  (MultisigDatumV1): the module's constrType records declare MultisigDatum
  (KRD-14)`); value-level `module-case-collision-threshold` — the
  compiled residual evaluated on teaching ScriptContexts: the tag-0,
  arity-5 record's threshold idiom accepts 2-of-3 and 3-of-3, rejects
  1-of-3, 0-of-3, a 2-field wrong-arity datum, and a tag-1 datum.
  Run: `./_build/default/test/karda/test_karda_locked_route.exe` →
  `Ran: 43 tests in: 0.78 seconds. OK` (one interim failure during
  development was this test's own expected-line arithmetic — the
  diagnostic named line 10, the test first asserted line 8; fixed to the
  diagnostic's located span).
- Full serialized suite:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` (log
  `/tmp/k3_fulltest.log`) → exit 1 with EXACTLY the 17 recorded base
  signatures (`lode/.../residual-closure-2026-10-05/base-test-failures.txt`);
  signature diff script over the log: `BASE: 17 | LOG: 17`,
  `NEW (in log, not in base): []`,
  `BASE not in log: []` — no new failing signature, none masked. The
  failing set contains no karda executable.
- Karda route sweep: `python3 scripts/test/family/route_sweep.py
  --langs karda` → `sweep: 154 rows  HOLD 144  IMPROVE 10  REGRESS 0`,
  exit 0. The 10 IMPROVEs are this lane's rewritten rows
  (`accepted-pending-route` → exit 0). The three HOLDs among my rows:
  CU-019 and CU-033 (the recorded-gaps — correctly still refusing), and
  CU-118, whose `coverage.jsonl` row records an ABSOLUTE path into the
  controller repo
  (`/Users/angerman/Projects/zw3rk/cabol/examples/...CU-118...karda`),
  so the worktree sweep checked the controller's unfixed copy. In this
  worktree CU-118's artifact exits 0:
  `DUNE_CACHE=enabled direnv exec . dune exec karda -- check
  examples/.../CU-118-...karda` → exit 0 (also via the installed binary),
  and the disposition records the flip for the controller's scripted
  ledger update.
- Per-row routes (11 accepted): `dune exec karda -- check` on each of
  CU-006/017/024/047/048/118/138/146/153/212 after rewrite → exit 0 ×10
  (diagnostics replaced by `CPS optimizations: N substitutions` on
  stderr), plus CU-061 → exit 0 after the resolution fix.
- The two gap rows still refuse located, unchanged:
  CU-019 `KARD-E2830 line 70 … FactoryDatumV1 … no recorded shape`,
  CU-033 `KARD-E2830 line 58 … RegistryDatumV1 … no recorded shape`.

## Fixture pin check (before AND after — all identical)

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits on the five locked fixtures: cabol/pascard/adabasic `parse`
and karda/cardalog `check` — all exit 0 before the changes and all exit
0 after (the QR-wave record state), re-run via the installed binaries.

## Build discipline

`DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0 (before the
artifact edits, after the checker fix, and after the test edits);
`dune test -j 1` serialized as recorded above. No lake/lean commands.

## Uncertainties / findings for the reviewer

1. **CU-061 fix mechanism.** The WO class guidance lists import-swap /
   provision / recorded-gap. CU-061 needed none of the three: the
   declaration EXISTS (mined from this unit's own banner) and the
   artifact already names it — the checker's case-insensitive lookup
   shadowed it with the case-colliding CU-144 sibling. Recording that as
   a "gap" would have recorded a defect as a law; the fix changes
   resolution ONLY for exact-canonical spellings inside `src/karda/`
   (lane ACL), keeps the either-spelling fallback for everything else,
   and ships check-level, located-diagnostic, and value-level tests
   including the negative (sibling) direction. The alternative of
   rewriting the artifact to reference `MultiSigDatum` with
   `signatories`/`minNumSignatures` field reads was rejected: that would
   have translated the CU-144 contract's shape into the CU-061 artifact.
2. **CU-118's coverage ledger path** is absolute into the controller
   repo (all five languages), so lane-worktree sweeps grade the
   controller's copy. Flagged for the controller at merge: the scripted
   ledger flip from this lane's dispositions file should also re-point
   (or re-check) that row from the merged tree.
3. **Sum-typed datums (CU-017/CU-146/CU-153).** The locked combinator
   fixes ONE constructor's tag+arity; the recorded sums have no
   single-tag spelling. The retargets pin the source's declaration-order
   record (tag 0; `uniswap_pool` for CU-153 where the spending face
   dispatches Pool rows). All three bodies admit nothing (KRD-17(b)),
   so the decode narrowing never changes acceptance; disclosed in the
   artifact comments and provenance notes.
4. **The two shape-unrecorded modules cannot be unblocked lane-side.**
   Both unit records pin no field list (CU-019: "products list carried
   by the continuing output datum"; CU-033: the spend handler ignores
   its datum); the D-S library's mined-never-invented law correctly
   keeps them shape-less, and both artifacts are fail-closed policies
   that read no datum field. A future mined declaration flips both
   mechanically.

## REGISTER PROPOSAL

Verbatim-ready amendment; controller applies (numbering at controller
discretion — drafted as an amendment to KRD-14).

```markdown
**KRD-14 amendment (residual-closure lane K3, 2026-10-07): module
resolution prefers the exact canonical spelling.** DO: spell the imported
datum module exactly as the installed module set canonically names it —
the census spelling of the unit's own mined module. The checker resolves
an exact canonical CamelCase/snake spelling to its own constrType records
first and falls back to the case-insensitive either-spelling lookup, so
two case-colliding CamelCase siblings in the mined set
(`MultiSigDatumV1`/`MultisigDatumV1`,
`HoloLockerStateV1`/`HololockerStateV1`) each resolve to their own
record instead of the data-order first match shadowing the other.
DO (CU-061, route-verified):
`imports:`PlutusV3`MultisigDatumV1;` …
`compiledValidator:PlutusV3.spendingValidator[MultisigDatumV1.MultisigDatum; policy];`
DON'T: use a case variant to reach a sibling module's shape — under the
canonical `MultisigDatumV1` spelling the sibling's constructor name
refuses located (`MultisigDatumV1.MultiSigDatum` → `KARD-E2830 … the
module's constrType records declare MultisigDatum`), and an undeclared
type never guesses a wire shape (KRD-14). Where NO module records the
shape (name-resolvable, shape-unrecorded), the reference stays refused
and the row records the gap — provisioning lands in the module set
(controller-owned), never inline in the artifact (KRD-22 DON'T).
```

## Commits on `family/k3-res01`

1. `b79b4ac04` — checker exact-canonical-first module resolution + 3
   tests (src/karda, test/karda).
2. `5a166619d` — 10 artifact rewrites (declared-record retargets +
   import swaps), routes exit 0.
3. (this commit) — per-unit `## R1 K3 provenance` notes,
   `K3-REPORT.md`, `K3-dispositions.json`.
