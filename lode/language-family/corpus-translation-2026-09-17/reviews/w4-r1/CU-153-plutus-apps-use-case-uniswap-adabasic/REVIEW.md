# REVIEW — CU-153-plutus-apps-use-case-uniswap x adabasic (W4 round 1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock
route rejects the locked-surface TARGET spelling — reproduced below)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted.
- Date: 2026-09-28 (review executed 2026-09-29 in session).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.abas`
  (sha256 `1d9130ac95621bbdbaa6fb53b030c2c8e55f38c20a00317f5859819435174e31` —
  verified by me with `shasum -a 256`, matches the ask).
- Source of record: `plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs` at
  IntersectMBO/plutus-apps `dbafa0ffdc1b` (sha256
  `4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2` — verified by
  me; matches the ask's expected hash). Read in full (319 lines).

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(six scored classes). Style authority:
`sections/adabasic.md` (ABA-01..ABA-24), locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified by me:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches
style-guide §evidence-tiers), Phase 8 authority LD-A3/LD-A4/FAM-1/FAM-2.

---

## Class 1 — Fidelity (blocking): PASS

The artifact is a whole-policy fail-closed rendering: one spending validator whose
five redeemer arms + CASE ELSE each `REJECT` with a per-leg message. I traced every
policy-bearing literal, branch, operator and state transition of the source against
the artifact's provenance comments (`…uniswap.abas:14-117`) and the adabasic
LIMITATIONS section (`LIMITATIONS.md:40-55`):

- Dispatch `mkUniswapValidator` (OnChain.hs:290-303): six datum×redeemer equations
  + False fall-through at :303. The artifact's arms Create/Swap/Close/Remove/Add
  mirror the equation order :297-302; the two datum-selected Close legs are merged
  into one arm with an explicit disclosure (`…uniswap.abas:140-148` "Shared by two
  datum-selected source legs"); CASE ELSE covers the redeemer-shape class the typed
  decode rejects, mirroring :303 (`…uniswap.abas:160-165`). The datum-side dispatch
  invisibility (no datum decode) is recorded (`LIMITATIONS.md:47`) and the artifact
  header reasons the net-equivalence honestly: on mismatched datum/redeemer pairs
  both renderings reject, and the one class the artifact would accept beyond the
  source's decode (a non-UniswapDatum datum) is empty because every leg rejects
  (`…uniswap.abas:72-84`) — I checked this reasoning against the source; it is
  correct.
- validateSwap (:42-84): checkSwap fee'd constant-product inequality, pool-NFT
  unity on input and continuing output (:48-49), no-mint-under-own-symbol scan
  (:50, :78-84) — all present in `…uniswap.abas:36-40` with correct citations; the
  fee constants (numerator 3, denominator 1000) verified at Pool.hs:88-90, the
  inequality at Pool.hs:74-75, "Eq. 11 of the whitepaper" is the source's own doc
  comment (Pool.hs:63).
- validateCreate (:86-136): all nine numbered source conditions appear in
  `…uniswap.abas:28-36` (usCoin unity :105; distinct coins :111; pool-not-present
  `notElem lp lps` :112 — recorded as "membership over the factory registry
  (:111-112)" at `…uniswap.abas:98-99`; single NFT-carrying pool output :113,
  :123-126; ceil(sqrt(a*b)) initial liquidity :114 → Pool.hs:19-28, whose own doc
  comment says "ceil( sqrt(x*y) ) … Eq. 13 of the Uniswap v2 paper" — verified;
  positive amounts :115-116; factory re-lock :106-110; pool funding :117-121).
- validateCloseFactory (:138-172) exact burn of NFT + whole LP supply (:143) and
  factory re-lock (:144-150); validateClosePool (:174-185) usCoin unity in
  valueSpent (:182-185) — `…uniswap.abas:41-46`, verified.
- validateRemove (:187-231): zero/over-removal (:191-192), NFT both sides
  (:193,:195), same-pool re-lock (:194), exact LP burn (:196), pro-rata payout
  `g x = x - divide (x*diff) liquidity` (Pool.hs:53-62 — verified verbatim) with
  positive proceeds (:197-198) — `…uniswap.abas:46-50`.
- validateAdd (:233-280): NFT (:237), same pair (:238), growth-implied LP mint
  (:239-242) — `…uniswap.abas:51-54`.
- lpTicker sha2_256 over the ordered, individually hashed asset-class components
  (Pool.hs:92-108 — verified verbatim, including the `cA < cB` ordering) —
  `…uniswap.abas:55-58`, `LIMITATIONS.md:49`.
- Minting policy validateLiquidityMinting (:305-318): the dual-purpose source is
  translated to its only expressible purpose (spending; ABA-20 sanctions
  SPENDING alone) with the minting half recorded as a capability gap, not
  rendered, not replaced by a spending look-alike (`…uniswap.abas:60-70`,
  `LIMITATIONS.md:42`). Its description ("allows … only when the transaction's
  inputs include exactly one or exactly two UTxOs carrying either the Uniswap
  coin or that same LP coin (:308-314), and fails with 'pool state minting
  without Uniswap input' otherwise (:315)") matches the source bytes exactly.
  Per the ask's rubric this dual-purpose handling is acceptable when honestly
  recorded — it is.
- Posture: fail-closed per ABA-22(b) with the net-acceptance-relation sentence
  required by ABA-22 present in both the artifact (`…uniswap.abas:111-117`: "this
  validator accepts nothing … strictly stronger than the source … must not be
  deployed in the source's place") and `LIMITATIONS.md:43`. This is the accepted
  adabasic posture for wholly-inexpressible policies (CU-017 pilot r2 ACCEPT:
  same SELECT-CASE all-REJECT ladder, one message per leg; CU-104 W3 r2 ACCEPT:
  same fail-closed no-USES record including the "must not be deployed" line).
- No fabricated gates: the source contains no signer or time constraint (I read
  all 319 lines; none exists), and the artifact adds none — explicitly reasoned
  at `…uniswap.abas:107-109`. Correct application of the no-strengthening rule.

No missing, altered or inverted policy element found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned; judged by sanction, not route
acceptance (per the ask):

- `CONTRACT FamilyPlutusAppsUniswap` / `END CONTRACT` — fixture line 1/15,
  ABA-01/ABA-17. No-USES is legal (ABA-01 marks USES* optional; accepted CU-104
  ships zero USES).
- `TARGET PlutusV3` — locked fixture line 2 spelling; the pre-lock route's
  rejection of it is the expected A6 evidence (see Class 6).
- `VALIDATOR Uniswap` + indented `SPENDING CONTEXT Ctx` / `END VALIDATOR` —
  fixture lines 5-6, 14; ABA-04.
- `SELECT CASE REDEEMER` / `CASE <Constr>` / `CASE ELSE` / `END SELECT` — LD-A4
  supplemental example verbatim in shape (extracted from
  `PHASE8-DESIGN-ACTIONS.html`: "SELECT CASE REDEEMER / CASE Claim / ACCEPT /
  CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported
  redeemer" / END SELECT … SELECT CASE keeps an explicit CASE ELSE when totality
  requires it. The compiler never manufactures a branch."), ABA-12.
- `REJECT "message"` (quoted, no numeric code, no `REQUIRE … ELSE`) — LD-A4
  example, ABA-06.
- Apostrophe comments only (no `*>`, `{…}`, `%`, `//`) — LD-A3 ("AdaBasic
  comments start with apostrophe or REM; the CABOL *> marker is rejected"),
  ABA-02/ABA-18. Verified by grep: zero non-apostrophe comment forms in the file.
- No invented syntax, no cross-language leakage, no `MINTING CONTEXT` (the
  known-grammar-failure v3-pragma+FC04-mint composition does not arise — this is
  a spending-only artifact), no pre-lock forms (`WITH`, `MATCH/WHEN`,
  `TRANSACTION_*` builtins, `CONST`, loops, in-file `TYPE`). Verified by grep
  over the artifact: only the sanctioned keyword set appears in code position.
- No-USES/no-DIM choice: ABA-03/LD-A3 make `USES` resolve a real schema module
  and ABA-20 makes in-file type declarations pre-lock only; UniswapDatum is a
  two-constructor sum with a list arm (Types.hs:136-143 — verified) for which no
  schema product resolves at this base (the pre-lock parser does not implement
  `USES` at all — `grep -rn "USES" src/adabasic/syntax*.ml` returns nothing), and
  a stand-in record cannot carry the Factory/Pool discrimination. Omitting
  USES/DIM is the sanctioned, honest choice (accepted CU-104 precedent, same
  reasoning recorded in that artifact's bytes).

## Class 3 — Idiomaticity (quality): PASS

- Naming: `FamilyPlutusAppsUniswap` follows the accepted repo-family+subject
  pattern (CU-104 `FamilyOpshinLpMinting`, accepted W3 r2); PascalCase validator
  name `Uniswap`; `Ctx`. ABA-17 ✓.
- Layout: four-space indent per level (SELECT at 4, CASE at 8, REJECT at 12) —
  byte-consistent with accepted CU-017's body; one statement per line; no tabs,
  no CRLF, pure ASCII, no line over 100 chars (checked with grep/awk/file).
- One `REJECT` per inexpressible leg, each with a rationale comment citing the
  source lines — exactly the CU-017 accepted idiom (ABA-22 DO case, ABA-10's
  rationale-comment habit).
- Arm order follows the source's dispatch equation order (:297-302), not the
  enum declaration order — the more faithful order; the merged-Close deviation
  is commented at the arm (`…uniswap.abas:140-148`). No unjustified deviation
  from accepted precedent found.

## Class 4 — Honesty (blocking): PASS

I audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md
(assembled by the controller — credited as nothing, each claim re-derived):

- Artifact sha256 matches SOURCE.md and the ask (recomputed).
- Source sha256 matches (recomputed; also Pool.hs/Types.hs hashed for the
  record — see SHA256SUMS). All OnChain.hs line citations in the artifact and
  LIMITATIONS were spot-checked against the file and are correct (detailed in
  Class 1). All Types.hs/Pool.hs citations verified:
  Types.hs:49-51 (PoolState phantom), :104-110 (newtype Uniswap/usCoin),
  :126-133 (UniswapAction Create|Close|Swap|Remove|Add, wire tags 0-4),
  :136-143 (UniswapDatum Factory|Pool, tags 0/1); Pool.hs:19-28, :30-48, :50-62,
  :64-90 (feeNum=3/feeDen=1000 at :88-90), :92-108.
- "All six action legs fail closed … net relation strictly stronger than the
  source" — true of the artifact bytes (five arms + ELSE, all REJECT, no
  ACCEPT/REQUIRE anywhere; grep-verified).
- "No signer or time constraint exists anywhere in OnChain.hs" — true (full
  read).
- "Parse route not run (lane law)" in LIMITATIONS vs VERIFICATION.md's recorded
  controller gate — mutually consistent, and the gate data is real (Class 6).
- Non-blocking observations (recorded, neither rises to a finding):
  - O-1: `LIMITATIONS.md:44` lists ":143" among "unity checks"; line :143 is the
    close-factory mint equality (`txInfoMint == negate (unitValue c <> valueOf
    lC …)`), the unity check sits at :142. Off-by-one citation inside a gap list
    whose entry heading is "No input/output/mint-value access" — the leg's gap
    status is unchanged; no fidelity or honesty effect.
  - O-2: "precedent" citations CU-150/CU-146/CU-142/CU-145/CU-152
    (`…uniswap.abas:68,76,91`; `LIMITATIONS.md:42,47,55`) are same-wave W4
    siblings still queued in this round — not accepted precedent. The
    lane-uncertainties paragraph frames them honestly as "precedents read this
    session", and every consequential shape they are cited for is independently
    sanctioned by accepted precedent (CU-017 pilot r2, CU-104 W3 r2) and ABA
    rules, so nothing rests on them. Controller may want the ledger to note
    that W4-internal citation is cross-referential, not precedential.
  - O-3: header `reviewer: queued (a senior review is pending; …)` carries a
    parenthetical gloss beyond the bare `queued` of accepted artifacts; the
    required value is present and correct for a round-1 artifact (per the ask's
    class-5 rule), and the comment form is free-form metadata. Non-blocking.

## Class 5 — License/provenance (blocking): PASS

Header block (`…uniswap.abas:1-12`) carries all required fields with correct
values: unit-id, corpus-row CC-0153 (matches the ask), source-repo/pin/path/
sha256 (all verified by me), license Apache-2.0 (matches the corpus row; no
GPL/AGPL concern), base commit 2c2700dcc… (matches campaign pin), date 2026-09-28,
lane `w4-cu-0153-adabasic` (ABA-24(2) unit-based wave-lane convention), purpose
"spending/minting (dual-purpose; built as spending)" — honest, matches
SOURCE.md's adabasic entry verbatim. `reviewer:` reads `queued` — correct for a
first-round artifact (queued-plus-reviewer-id would be required only after an
earlier round). Key spelling/order matches the accepted campaign convention
(CU-017, CU-104 headers compared).

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

Reproduced myself, from /Users/angerman/Projects/zw3rk/cabol, exactly as the ask
names it:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.abas:120:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- Byte-identical to VERIFICATION.md's recorded diagnostic and exit
  (`VERIFICATION.md:30-33`), and to the ask's stated first diagnostic line.
- Line 120 is the artifact's `TARGET PlutusV3` — the locked-surface spelling. The
  rejection is the pre-lock route demanding the dotted pre-lock spelling, not an
  artifact defect: the locked fixture itself fails the same way at its own TARGET
  line, reproduced by me:

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

  The accepted CU-017 cell shows the identical pattern in coverage.jsonl
  (exit 1, ABAS-E2101 at its TARGET line, state accepted-pending-route).
- A6 determination: (a) every locked-surface form the artifact uses is
  authority-sanctioned (Class 2 above); (b) the parse failure is reproduced by me
  and logged in VERIFICATION.md. → **a6_confirmed = true**; with the route
  rejecting, the artifact records as accepted-pending-route.

---

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact and the pinned OnChain.hs — both match the ask.
2. Full read of OnChain.hs (319 lines), Types.hs (relevant spans), Pool.hs (all
   108 lines); every line citation in the artifact/LIMITATIONS checked.
3. `_build/install/default/bin/adabasic parse <artifact>` — exit 1, ABAS-E2101 at
   120:1 (logged above).
4. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   — exit 1, same ABAS-E2101 at 2:1 (control: the rejection is route-prelock
   behavior).
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` — matches
   the style guide's normative fixture hash.
6. Phase 8 authority extraction (LD-A3 apostrophe/USES rules, LD-A4 SELECT CASE
   supplemental example, LOCKED fixture block, FAM-1/FAM-2).
7. Accepted-precedent comparison: CU-017 (pilot r2 ACCEPT) and CU-104 (W3 r2
   ACCEPT) `.abas` bytes, headers and bodies; coverage.jsonl/review-log.jsonl
   read-only check of their verdicts and of the CU-153 rows.
8. Byte-level hygiene: `file` (ASCII), zero tabs, zero CR, max line length < 100,
   168 lines; grep for unsanctioned forms (MINTING CONTEXT, REQUIRE, CONST, FOR
   EACH, WHILE, FUNCTION, TYPE, TRANSACTION_*, WITH, MATCH) — none in code
   position.
9. `grep -rn "USES" src/adabasic/syntax*.ml` — no hits: the pre-lock parser has
   no USES production, corroborating that no schema resolution exists at this
   base and the no-USES choice is forced, not evasive.

## What I did NOT check

- The 90/90 lane provenance count in SOURCE.md ("each lane re-verified
  independently (90/90 provenance_ok)") — not re-derivable here; I verified only
  this cell's adabasic provenance end-to-end.
- The sibling-language artifacts in the same unit (cabol/pascard/karda/cardalog)
  — out of scope for this per-artifact review (their diagnostics in
  VERIFICATION.md were not re-run).
- The post-parse compiler stages (checking/codegen) — no locked-surface route
  exists at this base, so there is nothing further to execute; per A6 the
  mechanical evidence ends at the reproduced parse rejection.
- Deployment/execution semantics of the artifact on any ledger — out of scope for
  this campaign's review classes.
- The Uniswap v2 paper's equation numbering (Eq. 11/13) against the paper itself;
  I verified instead that both equation references are the pinned source files'
  own doc comments (Pool.hs:19-20, :63), which is the citable ground.

## Findings summary

Blocking findings: none. Non-blocking observations O-1/O-2/O-3 recorded in
Class 4 for the controller's ledger; none requires a revise round.

**Verdict: ACCEPT — record as accepted-pending-route (a6_confirmed = true, route
rejects on the locked-surface TARGET spelling, reproduced and logged).**
