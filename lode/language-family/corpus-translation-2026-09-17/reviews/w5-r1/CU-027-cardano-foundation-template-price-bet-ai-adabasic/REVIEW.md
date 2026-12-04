# REVIEW — CU-027-cardano-foundation-template-price-bet-ai x adabasic (W5 r1)

- **Verdict: REVISE** (one class-1 finding, exact corrections below; no code change required — the correction is record-only)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the parse failure is reproduced and logged — see class 6)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-29. W5 review round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite R4 exit correction").
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.abas (125 lines; sha256 verified below)
- **Source of record:** cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72, pricebet/onchain/aiken/validators/bet.ak (thin spend entry delegating to `lib/price_bet.ak validate_bet`; the policy-bearing logic — both lib files read in full this session: price_bet.ak 168 lines, oracle_datum.ak 196 lines)

---

## Per-class findings

### 1. Fidelity — ONE FINDING (F-1, blocking, repairable → REVISE)

**F-1: the Timeout deadline fence's open-lower-bound corner is undisclosed, and the header overstates the leg as "exact".**

Evidence chain:

- Source (`…/cbc86fc5d5a2/pricebet/onchain/aiken/lib/price_bet.ak:144-148`): the fence compares the **raw** finite lower bound — `interval.Finite(tx_lower) -> tx_lower > datum.deadline`, `_ -> False` — with **no vodka/opshin helper** (the module imports `aiken/interval` only to destructure; `vodka` is not imported anywhere in price_bet.ak — verified by reading the file's `use` lines 1-10). Therefore the ABA-21 pinned helper mappings (which make `Ctx.ValidityStart > t` exact on every finite arm for vodka `valid_after`) do **not** apply to this source.
- Artifact (`CU-027…abas:114`): `REQUIRE Ctx.ValidityStart > PriceBetState.Deadline`. Per LD-A3 (PHASE8-DESIGN-ACTIONS.html, AdaBasic LD-A3 section: "A finite closed lower bound `t` returns `t`; a finite open lower bound returns `t + 1` millisecond. Infinite and malformed lower bounds reject when the property is evaluated"), the artifact's predicate is `t+1 > deadline` on an open bound where the source's is `t > deadline`:
  - closed lower bound: **exact** (both `t > d`);
  - open lower bound at exactly `t = d`: source rejects (`d > d` false), artifact accepts (`d+1 > d` true, owner signature aside) — **one tick (1 ms) wider**;
  - non-finite lower bound: source `_ -> False`, artifact rejects at evaluation — match.
- Record defects:
  - artifact header `CU-027…abas:74-75` — "Timeout keeps its timing and signature legs exact and drops payout routing" — is an overstated sub-claim: exact only on the closed-bound class. (The same header's own ground at `:62-63` — "a closed lower bound t yields t under LD-A3" — is accurate but deliberately scoped to the closed class; the open class is never mentioned.)
  - `LIMITATIONS.md` adabasic section (lines 47-52) has **no open-lower-bound entry**: it records only the upper-bound legs (line 49, "no upper-bound spelling exists and no surrogate onto Ctx.ValidityStart was taken") and the payout gaps.
  - All three sibling lanes of this same unit recorded the identical corner: cabol LIMITATIONS.md line 14 ("lower-bound fence accepts an open lower bound at the deadline (one tick weaker)"), pascard line 38 ("open-lower-bound arm one tick weaker … closed and non-finite arms exact"), karda line 66 ("open-bound class one millisecond wider than the source's raw b > deadline (KRD-16)"). CU-089 set the campaign's bound-class disclosure convention for forced view divergences (its LIMITATIONS.md line 14: "Forced fail-closed deviation: NegativeInfinity-lower ranges … reject at the DIM because the checked view rejects infinite lower bounds"). CU-028 (scalus twin) is not a counter-precedent: its fence reduces to effective-view semantics exactly (CU-028 LIMITATIONS adabasic: "arm reduces to Ctx.ValidityStart > t"), so no corner existed there.

**Exact corrections for the revise lane** (record-only; the `>` spelling at `:114` is the only sanctioned form and the correct strictness — `>=` would widen the closed class too, per ABA-21's one-tick-fail-open analysis; no artifact code change):

1. Header `CU-027…abas:74-75`: replace "Timeout keeps its timing and signature legs exact and drops payout routing" with wording that scopes exactness, e.g. "Timeout keeps its timing and signature legs exact on closed lower bounds and one tick (1 ms) wider on open lower bounds — where the effective view (t+1 > deadline) accepts what the source's raw bound (t > deadline, price_bet.ak:146) rejects; non-finite bounds reject on both (`_ -> False` vs LD-A3 evaluation reject) — and drops payout routing".
2. Add one `LIMITATIONS.md` adabasic entry mirroring the pascard sibling's wording, e.g.: "Timeout `Ctx.ValidityStart > Deadline`: closed and non-finite arms exact; open-lower arm one tick weaker than the source's raw `tx_lower > deadline` (price_bet.ak:144-148) because the LD-A3 effective view maps an open bound t to t+1 ms; the raw bound has no locked spelling (ABA-20 full-interval row)."

**Classification note (why REVISE, not REJECT):** judged class-1 — an operator whose acceptance boundary is altered on one bound class without a limitations entry (rubric §1: "missing, altered, or inverted … without a limitations entry → REVISE/REJECT"), repairable by the two record edits above — not class-4: the artifact's evidence set is genuine and fully reproduced (parse gate, all four hashes, 20+ line citations), the disclosed net-acceptance direction ("Timeout weaker, overall neither weaker nor stronger", `:73-78` and LIMITATIONS line 50) remains true, the header carries the accurate closed-bound ground, and the divergence class is the one ABA-21 itself treats as non-operative in practice ("closed-bound class (the only class ledgers emit)"). No fabricated or fake data exists anywhere in the record.

**Everything else in class 1 — PASS, independently verified:**

- Missing-datum leg: source wrapper `bet.ak:15` (`expect Some(datum) = datum`) → typed `DIM PriceBetState AS PriceBetDatum = Ctx.Datum` (`:89`), exactly the LD-A3 DIM semantics; artifact comment `:86-88` states this accurately.
- Join arm (`:92-101`, REJECT): verified leg-by-leg against price_bet.ak:53-84 that **zero** legs are expressible — player==None `:54` (Option gap), continuing output `:56-61`, inline updated datum `:63-64`, joiner-is-new-player signature `:67,70` (reads the **updated** datum, not the spent datum — correctly not rendered as a spent-datum signer check), five field invariances `:71-75`, pot doubling `:76`, upper bound `:79-82`. Fail-closed matches the accepted CU-007 Join posture (CU-007 `.abas:59` same message "join cannot be verified").
- Win arm (`:102-109`): REQUIRE player signature `:104` renders `:92-94` exactly (at a source-valid win the flattened Player member is `Some(player)` — `:92` — so the membership checks the same key `:94` checks); then REJECT because the price leg (`:96-112` reference-input find by script credential, inline OracleDatum decode, price-map read oracle_datum.ak:32-41) and settlement check (`:130` price >= target) are inexpressible, and accepting would pay the whole pot on an unverified price — the accepted CU-117 claim-arm shape (CU-117 `.abas:73-79` REQUIRE + REJECT). Oracle freshness (`:124-127`, oracle_datum.ak:78-80) is subsumed by the recorded "validity upper-bound views are unexpressible" + "the oracle read (oracle_datum.ak)" gap entries (LIMITATIONS lines 47).
- Timeout expressible legs: `:114` strict `>` (source `:146` strict — correct operator choice) and `:115` owner membership (source `:150`), in source order (fence precedes signature, `:144-150`); payout routing `:155-158` dropped under the accepted CU-005 Settle / CU-007 AnnounceWinner rung-(a) posture, disclosed in header `:65-69` and LIMITATIONS line 47 ("both payout-routing legs … recorded gaps").
- Constructor labels Join/Win/Timeout carry over unchanged (price_bet.ak:29-31 — already PascalCase); CASE ELSE is defensive totality on a statically exhaustive match, the LD-A4 supplemental example's own shape and the accepted CU-005 precedent (CU-005 LIMITATIONS line 16).
- Net acceptance relation stated in artifact `:73-78` and LIMITATIONS line 50, and direction independently confirmed (Join/Win strictly stronger — both arms reject; Timeout weaker — payout leg dropped).

### 2. Surface legality — PASS

Every code form is fixture/authority-sanctioned; verified against the locked fixture (test/family/locked_fc01/family_vesting_claim.abas, read this session) and the Phase 8 authority (PHASE8-DESIGN-ACTIONS.html AdaBasic LD-A3/LD-A4 sections, read this session):

- `CONTRACT FamilyPriceBet` / `TARGET PlutusV3` / `USES PriceBetDatumV1` (`:80-82`) — fixture `:1-3`, LD-A3 table.
- `VALIDATOR Bet` + indented `SPENDING CONTEXT Ctx` (`:84-85`) — fixture `:5-6`, LD-A3 ("The name has no effect on its purpose or ABI").
- `DIM … AS … = Ctx.Datum` (`:89`) — fixture `:7`, LD-A3.
- `SELECT CASE REDEEMER` / `CASE <Label>` / `CASE ELSE` / `END SELECT` (`:91-122`) — LD-A4 supplemental example verbatim shape.
- `REQUIRE <local>.<Field> IN Ctx.Signers` (`:104,115`) — fixture `:10`, LD-A3 (typed membership).
- `REQUIRE Ctx.ValidityStart > <local>.<Field>` (`:114`) — fixture `:11` comparison form; strict `>` attested by the accepted CU-005 re-spell (ABA-21 DO citation, CU-005 `.abas:43`).
- `REJECT "…"` with quoted messages (`:101,109,121`) — ABA-06 / LD-A4 supplemental example.
- `ACCEPT` (`:119`), `END VALIDATOR` / `END CONTRACT` (`:123-124`) — fixture `:13-15`.
- Apostrophe comments only — LD-A3.

Hygiene greps run this session on the artifact: no tab characters; no `*>`, `//`, `{`, `}`, `%`, or `REM` tokens; no pre-lock vocabulary (`WITH`, `MATCH`, `TRANSACTION_`, `FOR EACH`, `CONST`, `MINTING`, `GOTO`, `NOW`) — all grep clean; structural keyword balance listing confirms one well-formed contract skeleton. No v3-pragma/mint-forms composition issue (pure SPENDING artifact; the W5 FC04 trap does not apply). The parse rejection below is therefore the pre-lock route rejecting the locked surface — evidence per A6, not a defect.

### 3. Idiomaticity — PASS

- Naming/layout match the accepted campaign conventions exactly: lowercase provenance keys (CU-007 `.abas:1-12`, CU-117 `.abas:1-12` — accepted), `DIM <Name>State AS <Type>` local (CU-007 `.abas:41` `BetState`), `USES <Type>V1` module (fixture `VestingDatumV1`, CU-007 `BetDatumV1`), 4/8/12-space indent ladder inside SELECT CASE (CU-007 `.abas:43-83` identical), per-arm rationale comments (ABA-10, CU-007/CU-117 precedent), PascalCase fields (ABA-17; source snake_case owner/player/deadline correctly renamed), `CONTRACT Family<Unit><Phrase>` (ABA-17; cf. CU-007 `FamilyBet`).
- Lane id `w5-cu-027-adabasic` matches the operative W3-W5 adabasic convention (survey: `w4-cu-056`, `w4-cu-088`, `w5-cu-028`, `w5-cu-064`) — not a finding.
- No non-idiomatic-but-legal constructs found; max line length 81 (line 6, the sha256 provenance line) with no ABA-18 numeric limit breached in substance.

### 4. Honesty — PASS on every testable claim except as folded into F-1's record corrections

- Hashes: `shasum -a 256` this session — artifact `2cb68961df5adc6c9da502aeef57fce691f74443aac723e3800988e600d81e3b` (matches the ask); bet.ak `f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3` (matches ask + header `:6` + SOURCE.md line 9); lib/price_bet.ak `de5f7bd6613226e5561b6072e27e5c42b13d1b774b7546953e5c2a01c581053c` and lib/oracle_datum.ak `c41560125fc414d8062bea938072a9143fb7184609567585ac9072c31a7d86d2` — both match the LIMITATIONS.adabasic line 54 claims exactly.
- Line-citation audit: every cite in the artifact checked against the sources read in full — bet.ak:8-17, :15; price_bet.ak:19-26, :53-84, :54, :77-78, :79-82, :92, :92-94, :94, :96-106, :96-137, :108-110, :130, :133-136, :144-148, :146, :150, :155-158; oracle_datum.ak:32-41, :78-80, :117-195 — **all accurate**.
- LIMITATIONS "Checks run this ask" claims re-run: bet.ak hash (✓), forbidden-token grep clean (✓), statement inventory/balance (✓), tab check (✓), line lengths (✓ max 81); "NOT run: parse" by the lane — consistent with controller-run VERIFICATION.md.
- "No in-repo schema registry at campaign base confirms the exported name or the Player flattening" — verified: `grep -rn PriceBetDatumV1 src/ test/` returns nothing; `VestingDatumV1` appears only inside the locked fixtures themselves (library/controller-owned, the CU-005-accepted situation).
- Precedent citations verified to exist and hold the claimed shape: CU-007 Join posture + W2 accepted; CU-117 claim-arm + W1 accepted; CU-005 Settle rung-(a) + pilot accepted (r1 ACCEPT per ABA-21).
- The one overstated sub-claim ("timing … legs exact", `:74-75`) and the one missing corner entry are F-1; nothing fabricated, no fake verification data.

### 5. License / provenance — PASS

- Complete A1 block (`:1-12`): unit id, corpus row CC-0027, repo, pin, path, source sha256 (verified), license MIT (**verified at the pinned tree**: `…/cbc86fc5d5a2/LICENSE` begins "MIT License / Copyright (c) 2025 Cardano Foundation"), base commit 2c2700dcc… (verified present in git), date 2026-09-29, lane w5-cu-027-adabasic, `reviewer: queued` — **correct** for a first review round (no prior adabasic dossier for CU-027 exists under reviews/w5-r1; only the karda and pascard siblings).
- SOURCE.md carries the same row/pin/path/hash/license/base/date per language; purpose `spending` preserved everywhere (header `:8`; the source is a spend-only validator, bet.ak:8-17).
- A8: MIT — no hygiene issue.

### 6. Parse evidence — PASS (reproduced)

- VERIFICATION.md adabasic section records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic first line `…CU-027-…-ai.abas:81:1: [ABAS-E2101` (recorded truncated).
- Reproduced this session from /Users/angerman/Projects/zw3rk/cabol: `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.abas` → first diagnostic line `…/CU-027-cardano-foundation-template-price-bet-ai.abas:81:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit 1**. Matches the recorded state and diagnostic prefix, and the ask's expected first-diagnostic truncation; the rejection is the pre-lock route refusing the locked `TARGET PlutusV3` spelling (line 81), i.e. A6 evidence.

## A6 determination

**a6_confirmed = true**: (a) every locked-surface form used is sanctioned by the locked fixture / Phase 8 LD-A3/LD-A4 / adabasic.md (class 2 evidence); (b) the parse failure is reproduced by me and logged in VERIFICATION.md (class 6 evidence). On ACCEPT-after-revise the artifact records as accepted-pending-route.

## Checks run

1. `shasum -a 256` on artifact, bet.ak, lib/price_bet.ak, lib/oracle_datum.ak — all four match (ask pin, header, LIMITATIONS claims).
2. Read in full: bet.ak, lib/price_bet.ak, lib/oracle_datum.ak, the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, sections/adabasic.md, test/family/locked_fc01/family_vesting_claim.abas, REVIEW-RUBRIC.md, PHASE8-DESIGN-ACTIONS.html (AdaBasic LD-A2/A3/A4 sections).
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root — exit 1, `ABAS-E2101` at 81:1 (recorded above).
4. Hygiene greps: tabs (none), forbidden comment tokens (none), pre-lock vocabulary (none), structural keyword balance (listing above), line lengths (max 81).
5. Precedent reads: CU-005/CU-007/CU-017/CU-041/CU-089/CU-117/CU-028 artifacts and their LIMITATIONS adabasic sections; the two sibling W5-r1 reviews of this same unit (karda, pascard) for convention consistency.
6. Lane-id convention survey (`grep "' lane:" */*.abas` across the corpus-idiomatic tree).
7. `grep -rn PriceBetDatumV1 src/ test/` (absent — confirms LIMITATIONS honesty); `git log -1 2c2700dcc…` (base commit present); pinned-tree LICENSE head (MIT).

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask); the existing `_build/install/default/bin/adabasic` binary was present and sufficient to reproduce the recorded gate.
- Did not review the four sibling-language artifacts of this unit (out of scope for this per-artifact review; their records were consulted only where they bear on the adabasic record's completeness, i.e. F-1).
- Did not open the corpus manifest/contracts.jsonl row CC-0027 directly (the ask supplied the row; SOURCE.md is consistent with it).
- Did not verify the controller's "70/70 provenance_ok" claim (controller-owned, not testable from this artifact).
- Did not adjudicate the karda/pascard 4-digit lane-id spelling (`w5-cu-0027-…`) vs the adabasic 3-digit form — controller reconciliation item already flagged by those lanes; the adabasic form itself matches the accepted convention.
- Did not touch any campaign ledger, src/, test/, examples/, or the artifact (only this dossier was written).

## Provenance of this review

Reviewer GLM-5.3 (fourth substitution, user direction of 2026-09-28), fresh context, 2026-09-29, W5 r1, base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Verdict REVISE — one class-1 finding (F-1) with exact corrections; after the two record edits land in a fresh revise lane, this artifact is ACCEPT-eligible with a6_confirmed = true (accepted-pending-route).
