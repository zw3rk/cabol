# Lane R4MV report — mint-field views in spending (the census class, ship-or-record per language)

lane: R4MV (WO `work-orders/WO-R4C-MV.md`; RESIDUAL-CLOSURE-2026-10-05
stage R4 census-class wave)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4mv-res01`, branch
`family/r4mv-res01`, base = the controller HEAD at dispatch `e582c2e00`
(>= the R4-P0 gate-fix merge; includes the work order).
Worker: GLM-5.3-Flash implementation lane; independent GLM-5.3 review
expected per COMMON-LAWS. All commands below ran in this worktree during
this lane.

## 1. Summary

**Outcome: SHIPPED — the spending-side mint-field-views class closed at
the surface level in all five languages, every new form value-level
tested through the real pipeline, ZERO disposition flips (honest
adjudication: every recorded-gap census row carries at least one
standing blocker beyond the mint view, and every accepted row is
byte-frozen this wave), 10 rows' LIMITATIONS notes sharpened with route
evidence (`R4MV-dispositions.json`).**

| language | shipped form | carrier register | value evidence |
|---|---|---|---|
| cabol | `CALL "count-mint-assets-under-policy" USING policy RETURNING n` — the per-policy distinct-name census (absent policy reads 0) | CBL-31 CALL catalogue (proposal **CBL-42**) | 6 CEK tests on concrete V3 SPENDING fixtures (`test_call_cps` 258/258 OK) |
| karda | `tx[`mint;`count_at(`script\|"<56-hex>")]` (per-policy census) and `tx[`mint;`count]` (whole-mint census) — BOTH routes (checked value_view + locked module surface), FAM-2 `script` law carried | KRD-20/KRD-27 (proposal **KRD-30**) | 16/16 + 20/20 OK (`test_value_views`, `test_karda_mint_view_route`); accept/reject matrices, nothing-else composition, burn entries, located E2827/E2700/E2701 |
| adabasic | `MINTS_ASSET_EXACTLY(Policy, TokenName, Quantity)` — the equality twin of the ABA-25 at-least family; ANY-sign quantity (an exact -1 is the burn census the trivially-true `>=` bound law forbids) | ABA-25 family (proposal **ABA-37**, arity code ABAS-E2404) | 14/14 OK (`test_va_value_predicates`); exact census, absent-asset 0, negative-literal burn, located E2404/E2255/E2257 |
| pascard | `Context.Tx.MintsAssetExactly(symbol, token, quantity)` — the equality twin of the PAS-22 at-least family on the spending surface; any sign; no non-negative guard (equality is not trivially true on the absent-asset zero) | PAS-22 family (proposal **PAS-27**) | 15/15 OK (`test_vp_value_predicates`); exact census, burn census with negative literal, located refusals |
| cardalog | `mint_policy_asset_count(currency_symbol::in, integer::out) is semidet` — the per-policy mint census at the CLG-26 checked/referenced level (In-keyed like `tx_mint_asset`; one (policy, count) row per policy in the mint fixture; absent policy/fixture → no rows) | CLG-26 family (proposal **CLG-29**, codes E2980..E2984+E2985, verified unused repo-wide incl. lode/) | 26/26 OK (`test_minting_boundary`); counts, absent-policy fail-closed, burn entries, bytewise literal key |

Plus: `=` (exact equality) over karda mint views is confirmed already
lowering through the generic comparison path (typed.ml admits view
equality against an integer literal; value_view emits Cmp_eq → PEq) —
verified by the MK exemplar's exact-quantity matrix, still green.

Commits (six, in order): `ded94304e` cabol, `89b22176c` karda,
`d1e4de586` + `6aef95375` adabasic (ship + digest re-pin), `29f5b73e2`
pascard, `9363c66d6` cardalog.

## 2. CENSUS (WO item 1)

Seed: `scripts/test/family/gap_census.py` class `mint-field-views`
(`\bmint(ed)?\b.{0,40}\b(field|view|value|asset|quantity)`, `\bmint
value\b`, `\bmint-field\b`, `\bminting context\b.{0,30}\b(view|field)`),
run at this base over `examples/corpus-idiomatic/cardano-2026-08-29/`
(154 units, 8122 bullets). The class matches **226 bullets in 58 units**
(the WO's "177-bullet class" was the count at authoring; the corpus has
grown since): cabol 34 (30 units), pascard 33 (29), adabasic 37 (31),
karda 64 (45), cardalog 58 (47).

Hand verification of the gated bullets (the full extract was re-derived
bullet-by-bullet this session; the dominant named blockers, in order of
frequency): "no tx mint view / KRD-15(6)" (superseded at R3 by KRD-20's
checked views and KRD-27's purpose-uniform `script` view — many bullets
predate the mint wave and their notes still name it), "no
locked relation exposes the tx mint field" (cardalog — superseded at
the checked level by CLG-26's family), "PAS-15(12)/PAS-11 no mint-value
form / invented accessors barred" (pascard), "ABA-20 no mint-field
access" (adabasic), and — the true residual this wave closes — "no
per-policy/whole-map census; value-of-mint-asset is a per-name lookup
only" (cabol CBL-31/CBL-39), "the whole-Value singleton form ('nothing
else minted under the policy') needs the census (R4)" (karda MK
deferral), "no negative-quantity form / no minted-quantity comparison"
(adabasic, pascard), "len==1 under the policy" (cardalog).

Mesh edges disclosed: the census patterns also catch bullets whose
subject is the R3 minting-purpose boundary (e.g. CU-001 "unreachable
without a minting entry") and bullets where the mint view is one blocker
among several (traversal, crypto, byte construction). Those stay with
their own classes; the per-row adjudications below name them.

## 3. Per-language ship detail (WO item 2)

### cabol — `count-mint-assets-under-policy`

- `src/cps/transform_v3_helpers.ml`: `vc_bounded_count_value_assets_under_policy`
  (static-unroll, MINT OCCURS bounds) + `vc_count_value_assets_under_policy`
  (fix-walker) + `count_mint_assets_under_policy_lookup` (ctx path) +
  `count_mint_assets_pairs` / `count_mint_assets_under_policy_pairs`
  (explicit pair-list path for the karda locked surface); exported in
  the `.mli`. Continuation structure mirrors the proven
  `vc_bounded_count_value_assets` / `vc_count_value_assets` exactly
  (inline single-param continuations; no multi-param conts — none exist
  in the codebase).
- `src/cps/transform.ml`: handler `count_mint_assets_under_policy`
  (one USING param lifted to data, located usage refusal) + dispatch
  table entry.
- Value tests (`test/test_call_cps.ml`, R4MV section, all green):
  exact two-name census accepts; a foreign-policy entry fails the
  nothing-else leg; deviating count rejects; absent policy reads 0
  (zero-census accepts, nonzero claim rejects); burn entries count;
  located usage refusals (missing/extra USING) at line/col pins. The
  queried policy rides the REDEEMER (FAM-2: external policy by
  configuration, never a literal).

### karda — census views on both routes

- Checked route: `typed.ml` view type + dispatch (`count_at` over the
  mint domain with `expect_cs` — `script` or 56-hex; zero-arg `count`);
  `value_view.ml` lowering reuses the cabol census walkers
  (`count_mint_assets_under_policy_lookup` / `count_mint_assets_lookup`
  via the `v3txInfo` binding); `audit_plan.ml` audit text arms.
- Locked route (`locked_surface.ml`): `EMintCountAt`/`EMintCount` parse
  beside `EMintAsset` (policy slot generic at parse, `script`-only at
  check with the mint view's own FAM-2/KRD-12 wording), `LMintCountAt`
  lowers through `count_mint_assets_under_policy_pairs` with the
  pre-derived own policy; `LMintCount` through `count_mint_assets_pairs`;
  `expr_mentions_mint` (LMintCountAt derives the own id; LMintCount does
  not); `preferred_repr`/`emit_as_int` arms.
- Tests: checked route (`test_value_views.ml`, 16/16) — count_at accept/
  reject/other-policy/absent-zero/burn-counts; whole-census three-asset
  accept, singleton accept, foreign-policy reject, empty-mint 0; the
  "whole = under-policy" composition (CU-051's no-other-policy leg);
  located E2701 arities and the E2700 unknown-key message now naming
  `asset`, `count_at`, `count`. Locked route
  (`test_karda_mint_view_route.ml`, 20/20) — check-positives, literal
  census slot refuses E2827 with the FAM-2 wording, eval matrix (own
  one/two-name, foreign-only, absent, whole-singleton vs foreign vs
  second-name).
- Stale pin moved, strength unchanged: the pre-existing
  "unknown checked-view key for `mint`" diagnostic pin spelled
  `count_at` as the unknown key — this lane sanctioned that key, so the
  pin moved to a still-unknown key (`nonsense`), same code (KARD-E2700),
  same exact span (2:18-2:26). `typed.mli` digest reconciled in
  `test/karda/installed_api_baseline.json` (the karda.md §8 mechanism;
  `fl-w2-installed-client` 10/10 OK).

### adabasic — `MINTS_ASSET_EXACTLY`

- Check: `basic_check_intrinsic.ml` (name constant, ABAS-E2404 arity
  code — the next free code, verified against src/adabasic; operand
  type codes reuse the register rows E2255/E2256/E2257; the quantity
  operand checker allows ANY-sign literals — the at-least bound law's
  negative-literal rejection does not apply to an equality target),
  FUNCTION-name reservation, predicate placement list, dispatch.
- Core/lowering: `basic_core.ml{,i}` `Mints_asset_exactly` node;
  `basic_core_residual`, `basic_core_explain`, `basic_eval_validation`,
  `basic_eval`, `basic_function_graph`, `basic_signer_runtime`,
  `adabasic_canonical_cli` arms; `basic_value_residual.ml` —
  `resolve_quantity` (any-sign; vs `resolve_bound`'s non-negative law),
  `RMints_exact` leg + `mint_exact_leg` (PEq on the looked-up quantity,
  no non-negative guard), recognizer, name, `is_value_expression`.
- `basic_core.mli` digest re-pinned in
  `test/adabasic/test_adabasic_installed_api.ml` (the file's own
  re-pin convention). The `adabasic-installed-api:{0,1,8}` failures are
  INHERITED-1..3 (the `syntax_ast.mli` pin, recorded in
  base-test-failures.txt) — unchanged, not this lane's to fix.
- Tests (`test_va_value_predicates.ml`, 14/14): parse/check-positive ×3
  spellings incl. the negative literal; semantics (9=9 accept, 9=8/9=10
  reject, absent 0=0 accept, wrong token reject); burn census (exact -1
  literal accepts the -1 burn, rejects +1 and the empty mint); located
  E2404 arity at 13:13, E2255/E2257 at operand positions.

### pascard — `Context.Tx.MintsAssetExactly`

- Surface → P → CPS: `surface_ast.ml{,i}` `V2_mints_asset_exactly`;
  `surface_bridge.ml` parse arm (`"tx", "mintsassetexactly"`, Integer
  slot via `v2_int_expr` — any sign); `surface_resolve.ml` conversion
  (finite-range literals only — the at-least route's PASC-P5-E009
  non-negative law does not apply); `pascore.ml{,i}` P node + both
  equality arms; `datum_bound_core.ml`, `output_datum.ml` (operand
  walker + no-case-arm name), `gov_boundary.ml` / `reward_cred.ml` /
  `validity_upper.ml` composition guards, `v2_teaching.ml` /
  `v2_teaching_core.ml` route-totality arms, `canonical_v2.ml`
  (rendering text + predicate spans); `value_predicates.ml`
  `is_value_predicate`, both operand walkers, `predicate_uses_own_hash`,
  pretty name, `int_equal` (PEq, no guard), `mint_exact_leg`
  (mint_value → value_qty → int_equal), lowering dispatch.
- Purpose law unchanged: the family stays Spending-only
  (PAS-22's PASC-P5-E013 gate applies via the shared lists).
- Tests (`test_vp_value_predicates.ml`, 15/15): exact census accept/
  reject matrix (4=4, 3, 5, foreign policy, foreign token, absent-0
  accepts EXACTLY 0); burn census (-1 literal, rejects +1 and empty);
  located refusals (arity falls to the family's expected-token
  diagnostics; quoted non-hex policy literal refuses at resolve).
- The `flagship-envelope:5` failure is INHERITED (base-test-failures
  line 13; identical observed 245323 > 30000 at base, re-proven by a
  stash run during this lane).

### cardalog — `mint_policy_asset_count`

- `cardano_relations.ml{,i}`: relation enum + name + modes
  (`currency_symbol::in, integer::out`) + determinism (Semidet) +
  five-code signature block (CLOG-E2980..E2984; the per-relation
  diagnostic code CLOG-E2985; E2979 is the ML pairing guard,
  E2980..E2985 verified unused repo-wide including lode/ before
  assignment); `t` field `mint_policy_assets`, registry field
  `mint_policy_asset_count`; fixture rows compute one (policy, count)
  row per policy carried by the mint fixture (distinct token names;
  structural equality on the decoded Named atoms — the bytewise decoded
  payload, never the hex spelling); the CLOG-E2512 fixture-pairing guard
  extended to the new declaration; materialization + record wiring.
- `reference_runtime.ml`: `mint_policy_asset_count` binds the
  `mint_policy_assets` typed table (reserved-declaration gated).
- Tests (`test_minting_boundary.ml`, 26/26): counts the queried
  policy's names (2 incl. a burn entry, foreign 9 excluded); absent
  policy → no row (fail-closed, never a default 0 row); burn entries
  count; the uppercase twin literal keys bytewise (2, not 3 — the
  repeated spelling decodes to the same policy).
- `cardano_relations.mli` digest re-pinned in
  `test_ox_h11_installed_client.ml` (2/2 OK).

## 4. CORPUS adjudication (WO item 3) — zero flips, 10 note refreshes

Every census row was screened for flip eligibility. **No row flipped**,
for one of two honest reasons, each verifiable in the row's own record:

1. **Accepted rows are byte-frozen this wave** (goal §0.7; the R4-P2
   precedent in CU-023's own LIMITATIONS note). Five accepted rows got
   note refreshes recording that the class form now lands: CU-023
   (the "only" leg = count-mint-assets = 1 ∧ count-mint-assets-under-
   policy = 1), CU-043 (whole-value mint equality), CU-056 (non-empty
   mint under the beacon policy), CU-128 (mint == mempty via
   count-mint-assets = 0), CU-108 adabasic (amount==1 via
   MINTS_ASSET_EXACTLY) and CU-108 cardalog (len==1/amount==1 at the
   checked level).
2. **Recorded-gap rows carry standing blockers beyond the mint view**:
   CU-016 adabasic (the user token's name is an input read, ABA-08; the
   own-policy operand is identity, FAM-2 — no honest spending-side
   spelling), CU-062 pascard (the mint arm is a second purpose, PAS-01;
   token-possession legs), CU-095 cabol (the constructed name
   collection_name ++ serial; oracle legs), CU-201 karda (comment-only
   artifact; KRD-12/KRD-15 corners) — each sharpened to name the landed
   form AND the exact remaining residual.

Route evidence re-run 2026-10-13 for every touched row: cabol parse ×5
exit 0; adabasic parse ×2 exit 0; pascard parse ×1 exit 0; cardalog
check ×1 exit 0; karda check exit 1 with `karda vector: empty` (the
comment-only artifact's standing refusal — the recorded posture).
`R4MV-dispositions.json` carries all 10 rows with these notes and
provenance; LIMITATIONS.md is per-row sharpened (a `— R4MV
(2026-10-13): …` addition to the specific bullet); every touched unit's
VERIFICATION.md gained a `## R4 R4MV provenance` heading. No artifact
bytes moved anywhere.

## 5. SUBSTRATE reuse (WO item 4)

The wave reused, did not re-implement: cabol's landed census walkers
(`vc_count_value_assets` family) gained a policy filter instead of new
plumbing; karda's two routes consume those same walkers (the locked
surface via the exported pairs-path helpers); adabasic's at-least leg
machinery (`mint_leg`, `value_lookup`, `threshold`) is mirrored by
`mint_exact_leg` with an equality builder; pascard's `mint_leg` →
`mint_exact_leg` reuses `txinfo_fields`/`mint_value`/`value_qty`;
cardalog's per-policy count is a computed table over the SAME
`mint_fixture_rows` the ML family materializes. The honest posture note:
adabasic has no per-policy mint census form yet (the CU-108 residual
names it) — a carrier design for a future wave, per the WO's substrate
law.

## 6. Gates (commands run this lane)

- Builds: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0
  at every step (final clean).
- Lane suites (fresh, this session, all OK): `test_call_cps` 258/258;
  karda `test_value_views` 16/16 + `test_karda_mint_view_route` 20/20
  (+ `dune runtest test/karda --force` 79 suites OK, no FAILED);
  `test_va_value_predicates` 14/14; `test_vp_value_predicates` 15/15;
  `test_minting_boundary` 26/26.
- Failure-set gate: full `DUNE_CACHE=enabled direnv exec . dune test -j
  1 --force` (log `/tmp/r4mv-full-test.log`), failing signatures vs
  `base-test-failures.txt` (18): all 18 base signatures reproduce; the
  two deltas investigated and resolved as follows.
  - `reg-c07-lexer-columns:16` vs the recorded `:15` — SAME case name
    ("FIX3: preprocessed PARSE-004 points at typo token"), the recorded
    environment mechanism (the shared `reg-c07-fix3.cabol` path under
    the default TMPDIR): fresh-TMPDIR rerun at this head PASSES 17/17,
    and a stashed BASE run with the default TMPDIR fails at :16
    identically — the record's case index is stale (the suite now lists
    17 tests), the mechanism and case are the recorded one. Not a new
    signature by name; the controller may re-index the record.
  - `Equivalence Tests:7:multisig_equivalence` (+ in one solo rerun
    `:8:multisig_accept_threshold_met`) — the external aiken
    evaluation leg flaking under host load: every captured failure
    block shows `Oracle: Accept / CABOL: Accept / Aiken: Reject` (the
    CABOL leg oracle-exact in all), the suite executes ZERO lane-built
    code (frozen goldens + external `pluc` + `nix run nixpkgs#aiken`),
    and the failing case moves between runs at identical HEAD (head:
    3 failed / 6 passed solo; base: 11 consecutive passes — the flake
    rate is host-load-bound, and the lane's diff cannot influence
    external evaluator subprocesses). Recorded here per the scheduling
    law (contended external-process outcomes are inconclusive), NOT
    attributed to the lane; controller-booked if it persists.
  - The gate law's one-rerun discriminator ran clean and DECIDED both
    deltas (`/tmp/r4mv-full-test2.log`): `Equivalence Tests:7:multisig_
    equivalence` did NOT fail in the rerun (environment flake confirmed
    — the external aiken leg), and reg-c07 flapped back to the RECORDED
    `reg-c07-lexer-columns:15` signature (this time case "FIX3:
    preprocessed PARSE-038 points at OCCURS" — the same shared
    `reg-c07-fix3.cabol` temp-file mechanism, sibling case; the rerun's
    failure set matches the 18-record exactly). The rerun's failure set
    is the base record, byte for byte.
- Route sweeps (this session): `python3 scripts/test/family/
  route_sweep.py --langs <lang>` for cabol, pascard, adabasic, karda,
  cardalog — each `154 rows HOLD 154 IMPROVE 0 REGRESS 0`. **0 REGRESS.**
- Fixture pins (before == after == stage0):
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  (.cabol), `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`
  (.pascard), `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
  (.abas), `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
  (.karda), `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  (.clog). Five route exits (before): 0/0/0/0/0 (the first-pass loop
  showed two transient exit-1s on adabasic/cardalog; five consecutive
  reruns exit 0 — flakes per the one-rerun law). Five route exits
  (after): recorded in §7 below.

## 7. Uncertainties / findings

- The five after-route exits were first attempted while the background
  full-suite rerun held the dune lock (all five exited 1 with "A running
  dune instance has locked the build directory"); they were re-run
  clean after it finished: **cabol parse 0, pascard parse 0, adabasic
  parse 0, karda check 0, cardalog check 0** — unchanged from before.
- The equivalence-suite flakes are recorded (§6) with the leg-level
  evidence; if the controller wants airtight separation, the suite's
  aiken leg could gain a retry budget — left to a controller decision,
  not done in this lane.
- `count-mint-assets`'s existing note ("number of distinct assets
  carried by txInfo.mint") is the whole-map census; the class's
  "whole == under-policy" composition states "nothing else minted" —
  spelled in the register proposals' DO examples.
- karda's checked-route mint census with a 56-hex literal policy works
  under any purpose (the views are purpose-free reads); the locked
  route's census is `script`-keyed only (FAM-2), mirroring KRD-27.

## 8. REGISTER PROPOSAL

Numbering assumes same-stage siblings may race; the controller owns the
final numbers (tails verified this session: CBL-41, PAS-26, ABA-36,
KRD-29, CLG-28).

---

**CBL-42 — The per-policy mint census: `count-mint-assets-under-policy`.**
The mint-field view family gains the per-policy census as a documented
CALL probe (LD-C4; CBL-25/CBL-31): `CALL "count-mint-assets-under-policy"
USING policy RETURNING n` — the number of DISTINCT token names
`txInfo.mint` carries under `policy` (a burn entry counts; an absent
policy reads 0). Combined with `count-mint-assets` (the whole-mint
census, CBL-31) it states "nothing else minted under any other policy"
(whole = under-policy), and with `value-of-mint-asset` (per-name
quantity, CBL-39) the exact [(name, quantity)] shape. The policy operand
is external configuration (a datum/parameter-carried policy id) — never
a literal (FAM-2/CBL-30). DO (spending-side burn census, FC-shaped):

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "count-mint-assets-under-policy"
                    USING POLICY-ID OF GAME-DATUM
                    RETURNING WS-UNDER.
               IF WS-UNDER IS NOT EQUAL TO 1
                  REJECT BECAUSE "exactly one asset burns under the policy"
               END-IF.
               CALL "count-mint-assets" RETURNING WS-WHOLE.
               IF WS-WHOLE IS NOT EQUAL TO WS-UNDER
                  REJECT BECAUSE "nothing else minted under another policy"
               END-IF.
               CALL "value-of-mint-asset"
                    USING POLICY-ID OF GAME-DATUM TOKEN-NAME
                    RETURNING WS-MINT.
               IF WS-MINT IS NOT EQUAL TO -1
                  REJECT BECAUSE "the burn quantity deviates"
               END-IF.
               ACCEPT.
```

DON'T: treat 0 from `count-mint-assets-under-policy` as "the map is
empty" (it reads 0 for an ABSENT policy — pair it with
`count-mint-assets` for the whole-map claim), or a runtime-indexed or
datum-supplied policy without the same guard discipline as CBL-32.

---

**PAS-27 — Exact-quantity mint reads: `Context.Tx.MintsAssetExactly(symbol, token, quantity)`.**
The PAS-22 value-predicate family gains the equality twin of
`MintsAssetAtLeast`: `require Context.Tx.MintsAssetExactly(symbol, token, quantity);`
— the TxInfo mint field carries EXACTLY `quantity` of the asset.
`quantity` is an Integer slot (datum field, quoted-integer literal, or
M-P arithmetic) of ANY sign — an exact `-1` is the burn census the
at-least family's non-negative bound law (trivially-true `>=`) cannot
state. Absent asset = 0 (so `MintsAssetExactly(p, t, 0)` is the
no-mint-of-asset leg); malformed mint shapes fail closed; duplicate
matching map entries reject (the PAS-22 walk law). The family's
Spending-only purpose law (PASC-P5-E013) and flat-body placement
(PASC-P5-E025) apply unchanged.

```pascard
  require Context.Tx.MintsAssetExactly("706f6c69637941", "737562736372697074696f6e", 1);
  require Context.Tx.MintsAssetExactly(Datum.policy, Datum.tokenName, -1);
```

DON'T: a non-negative-only reading (the negative literal is the point —
it is the exact burn), or an unquoted hex-shaped cs/tn (PAS-22's
quoting law).

---

**ABA-37 — `MINTS_ASSET_EXACTLY(Policy, TokenName, Quantity)`: the exact-quantity mint read.**
The ABA-25 value-predicate family gains the equality twin: one
`REQUIRE MINTS_ASSET_EXACTLY(Policy, TokenName, Quantity)` states the
transaction mint carries exactly `Quantity` of (Policy, TokenName).
Policy/TokenName are `ByteString` datum fields (ABA-16/FAM-2: no
literal spellings); `Quantity` is an `Integer` datum field or an
integer literal of ANY sign — an exact `-1` is the burn census; the
at-least family's negative-bound rejection (ABAS-E2261) does not apply
to an equality target. Absent asset reads 0 (`EXACTLY …, 0` = the
asset is neither minted nor burned). Wrong arity refuses ABAS-E2404;
wrong operand types refuse at the operand (E2255/E2256/E2257).

```basic
    ' The reference NFT must burn exactly -1 under the policy.
    REQUIRE MINTS_ASSET_EXACTLY(Policy, RefTokenName, -1)
```

DON'T: a negative literal at an AT_LEAST bound (still ABAS-E2261 — the
trivially-true `>=` law), or folding the predicate into an `IF`
(ABA-25's placement law).

---

**KRD-30 — The mint census views (`count_at`, `count` over `` `mint ``).**
The checked value-view grammar (KRD-20) and the locked module surface
(KRD-27) gain the census half of the mint view: `tx[`mint;`count_at(p)]`
— the number of DISTINCT token names minted under the policy `p`
(`` `script `` = the context-derived own policy id, FAM-2; a 56-hex
literal is the checked route's keyed spelling) — and `tx[`mint;`count]`
— the number of distinct (policy, token) assets of the WHOLE mint map.
Burn entries count; an absent policy reads 0; the walks are the
complete no-cap fix traversals (KRD-10). Consumption follows the value
views: require comparisons against integer literals (KRD-20's law),
`=` included — an exact census is a read, not a fold. The locked
surface refuses a literal census policy slot with the mint view's own
wording (KARD-E2827, FAM-2/KRD-12). The whole-map composition states
"nothing else minted": `(tx[`mint;`count_at(`script)] = 1) &
(tx[`mint;`count] = 1)` — the R3-MK-deferred whole-Value singleton
leg.

```q
purpose: spending
under: tx[`mint;`count_at(`script)]
whole: tx[`mint;`count]
require["nothing else minted"] (under = 1) & (whole = 1)
```

DON'T: key the locked-surface census with a literal policy slot (the
E2827 FAM-2 refusal), or treat an absent policy's 0 as a whole-map
reading (`count` is the whole map; `count_at` is per-policy).

---

**CLG-29 — The per-policy mint census: `mint_policy_asset_count/2`.**
The CLG-26 minting family gains the per-policy census at the checked
level: `pred mint_policy_asset_count(currency_symbol::in, integer::out)
is semidet.` — for a GROUND policy key, the number of distinct token
names the transaction's mint map carries under it (a burn entry counts;
a policy absent from the mint map has NO row — the clause fails closed,
never a default 0 row; an absent mint fixture materializes zero rows).
The In-keyed policy column follows the `tx_mint_asset` law (CLG-26:
call only with a bound key — `CLOG-E2301` otherwise); the count is
computed from the shared mint fixture (the same rows `tx_mint/3`
enumerates), deduplicated on the canonicalized decoded atoms — a
repeated hex spelling is one asset, never an inflated count. Reserved
definition (defining it in source is `CLOG-E2980..E2984`/`-E2985`);
status: checked and reference-executed, accepted-pending-route (A6),
the family's standing status.

```prolog
pred mint_policy_asset_count(currency_symbol::in, integer::out) is semidet.
pred one_name() is semidet.
one_name :- mint_policy_asset_count("3c3c…(56 hex)", 1).
```

DON'T: call with an unbound In key (CLOG-E2301), or expect a 0 row for
an absent policy (the absence IS the failure).

## 8. Re-base onto the explicit-purpose landing (2026-10-13)

Merged `a0cb5da33` (the explicit-purpose landing: CABOL purpose
paragraphs PURP001-6 + TAG-word groups + the 154-corpus migration, the
PasCard ep_* compiler with the locked state machine deleted, cardalog
locked modules compiling, the new cabol fixture pin) into this lane's
`family/r4mv-res01` (base `e582c2e00`) per the steering law — every
gate re-run on the merged tree before the merge commit.

**Conflicts resolved (3 files):**

- `src/adabasic/basic_check_intrinsic.ml` — the landing's EP-ADABASIC
  M4 rewrite deleted the `*_name` string-constant block and moved
  dispatch to `Basic_plutus_v3.find_intrinsic` (the shipped
  `PlutusV3.abas` table). The lane's `is_mints_asset_exactly` ported to
  the table form (`is_primitive Plutus_v3.Mints_asset_exactly`); the
  lane's E2404 error-code block, `check_integer_quantity_operand`,
  `check_mints_asset_exactly`, the reserved-name collision arm, the
  `is_intrinsic` row and the `check_call` dispatch survived the
  auto-merge and sit on the new surface unchanged.
- `src/karda/locked_surface.ml` — the landing's M2/M4 split gutted the
  monolith (−3186 lines) into `Locked_lex/Locked_parse/Locked_check/
  Locked_resolve/Locked_ast/Locked_emit/Locked_prim` + the declared-view
  registry. The lane's mint-census locked-route surface ported
  faithfully onto the split: `EMintCountAt/EMintCount` + `LMintCountAt/
  LMintCount` in `Locked_ast` (repr, spans, names walks,
  `expr_mentions_mint`), the `count_at`/`count` postfix branches in
  `Locked_parse`, checker arms in `Locked_check` (now also carrying the
  M4 tx-in-scope + library-declaration gating the mint view has), the
  CPS emit arms in `Locked_emit`, `V_mint_count_at/V_mint_count` rows in
  `Locked_prim`, resolver arms in `Locked_resolve`, and the four census
  view declarations (+ ScriptContext aliases) in the shipped
  `src/karda/lib/PlutusV3.karda`. The census `value_view.ml` arms moved
  off `Ctx.empty_context` onto the landing's `ledger_context`
  (empty-context ledger reads refuse since the explicit-purpose change).
- `test/adabasic/test_adabasic_installed_api.ml` — both sides re-pinned
  the `basic_core.mli` installed-API digest over differently-shaped
  files; re-pinned to the merged interface
  (`4b71957abb67c49dbc67c538bb66e775`), both sides' provenance comments
  kept.

**Ported pins/enumerations (the landing's counting tests):**
`test_ep_m4_plutusv3` 36→37 declared intrinsics (+ the
`MINTS_ASSET_EXACTLY` row), `test_ep_karda_m4` 5→9 library views /
sibling-strip 4→8. Both suites re-run green at the merged head.

**Inherited exhaustion arms (the lane's new constructors over the
landing's new match sites):** `Mints_asset_exactly` in
`basic_purpose_read.ml` (requirement table + three operand walkers) and
`basic_pure_cps.ml` (the ledger-read row); the two karda census prims in
`locked_resolve.ml`.

**Gates re-run on the merged tree (2026-10-13):**

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0 (after
  the port's exhaustion fixes; log /tmp/build3.log).
- Full failure-set gate `DUNE_CACHE=enabled direnv exec . dune test -j
  1 --force` (log /tmp/gate2.log): 14 of the 18 record signatures
  reproduce; `adabasic-installed-api:{0,1,8}` (INHERITED-1..3) do NOT
  fail any more — the landing re-pinned the stale `syntax_ast.mli`
  digests the record was holding; fewer failures than the record, not a
  regression. Two outside-record deltas, both discriminated:
  - `reg-c07-lexer-columns:16` vs the recorded `:15` — byte-identical
    case name to the lane's §6 resolution ("FIX3: preprocessed PARSE-004
    points at typo token", the shared `reg-c07-fix3.cabol` temp-file
    mechanism under the default TMPDIR); the controller ruling already
    notes the record's index is stale (the suite lists 17 tests).
  - `driver-d2:{3,6,8,10,11,12,13,16,18,24,25,33}` — the process-timing
    flake class: solo reruns at the merged head move the failing subset
    run to run and one of six reruns exits 0; a detached worktree at the
    LANDING ITSELF (a0cb5da33, lane changes absent) fails the SAME
    suite harder (moving 7-10-case subsets including :33 across two
    runs, full pass on the third) with the suite byte-identical on both
    sides of the merge (`git diff e582c2e00..a0cb5da33 -- test/
    family_driver/` empty, lane side empty). Not introduced by the
    merge; environment class per the scheduling law. (A direct-exe
    `test_adabasic_installed_api` failure outside dune's env was the
    shell's nix OCAMLPATH shadowing the installed stublib — it passes
    under `dune runtest test/adabasic --force`, whose only failure is
    the in-record `a4g-fc05-residual:12`.)
- Route sweeps: `python3 scripts/test/family/route_sweep.py --langs
  cabol,pascard,adabasic,karda,cardalog --out
  sweep-r4mv-rebase-merge.jsonl` — **770 rows HOLD 770 IMPROVE 0
  REGRESS 0; all five languages 154/154 HOLD. 0 REGRESS.**
- Fixture pins: all five sha256 pins match
  `fixture-pins-stage0.txt` byte-exact at the merged tree, including the
  NEW cabol pin `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd
  357ce84af5` (the landing's purpose-paragraph text; the lane never
  touched the locked fixtures).
- Five locked-fixture route exits at the merged tree: `cabol parse`
  exit 0 (`FAMILY-VESTING-CLAIM`), `adabasic parse` exit 0 (purpose
  SPENDING), `pascard parse` exit 0, `cardalog check` exit 0 (locked
  manifest v1 JSON), `karda check` exit 0.
- Lane headline suites re-run directly at the merged head:
  `test_ep_m4_plutusv3` OK, `test_ep_karda_m4` OK,
  `test_karda_mint_view_route` OK, `test_value_views` OK,
  `test_vp_value_predicates` OK, `test_va_value_predicates` OK,
  `test_minting_boundary` OK — the census and exactly-twin surface
  carries over the landing unchanged.
