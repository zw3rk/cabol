# VERDICT: ACCEPT — CU-146-plutus-apps-use-case-ping-pong × adabasic (W4 round 1)

Recommended recording: **accepted-pending-route** (a6_confirmed = true; the base-commit
route rejects the sanctioned `TARGET PlutusV3` spelling — reproduced below, and the
locked fixture itself fails identically through the same route).

- reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; campaign
  base commit (surface pin) `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review
  round 1 (campaign plan T-21).
- repo HEAD at review time: `7d4a1a0eedadd3c476945d047f3411ad75abdfea`, branch
  `integration/corpus-idiomatic-translation-20260917` (no branch switch; git read-only).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.abas`
  sha256 `99c000dc9e4c6ae9495514a67406f02bf603df0c50d7c960fa69c58d01ff064c` — **verified
  by my own `shasum -a 256` this session; matches the dispatch value.**
- corpus source of record: `PingPong.hs` at repo IntersectMBO/plutus-apps, pin
  `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path
  `plutus-use-cases/src/Plutus/Contracts/PingPong.hs` — read **in full** (187 lines);
  sha256 `8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f` — **verified
  by my own `shasum -a 256`; matches dispatch, artifact header :6 and SOURCE.md.**
- a6_confirmed: **true** — every locked-surface form the artifact uses is
  authority-sanctioned (§2) and the route parse failure is reproduced by me and logged
  in VERIFICATION.md (§6).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this
  dossier. No campaign ledger, src/, test/, Makefile, examples/ or locked-surface file
  was touched; the artifact was not modified; corpus code was never executed; no
  dune/make invocation.

Rubric scored: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(sha256 `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45` — computed
this session). Style authorities: `sections/adabasic.md` (rule ids ABA-01..ABA-24,
sha256 `a7f5bde4b12f68a18bf2737fea932bd9ec1062a8f77d0e9c80466fd2bfefba59`), the locked
fixture `test/family/locked_fc01/family_vesting_claim.abas` (re-verified this session:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the
guide's pin), and the Phase 8 authority
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
(sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`).

## 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the source's
on-chain half is either translated in the artifact or recorded in LIMITATIONS.md. I
verified the load-bearing claims against the pinned library sources, not the
translator's word:

- **Transition table** (`PingPong.hs:89-94`, four arms — all accounted for):
  - `(_, Stop) -> Just (mempty, State Stopped mempty)` (:91) → artifact `CASE Stop
    ACCEPT` (:114-119). The banner's claim (:38-43) that the source accepts **every**
    Stop-redeemer spend, from any state, unconditionally is **verified correct**: in the
    runner `mkValidator` (`OnChain.hs:114-141`, cited by the banner) every check on this
    leg is constant True — S1 `check` is `\_ _ _ -> True` (`OnChain.hs:94`, set by
    `mkStateMachine` :90-96); S2 is `checkThreadToken Nothing _ _ _ = True`
    (`ThreadToken.hs:99`; the machine passes `Nothing` at `PingPong.hs:98`); S3
    `isZero newValue` (`OnChain.hs:130`) is True because `newValue` is the transition's
    own `stateValue = mempty` (:91), not a transaction-observed value; S4
    `checkScriptContext newConstraints ptx` (`OnChain.hs:131`) is True because the
    transition's constraints are `mempty` and `checkScriptContext` is a conjunction of
    `all` over the four (empty) constraint lists (`Constraints/OnChain/V2.hs:46-51`;
    `mempty = TxConstraints mempty mempty mempty mempty`, `Constraints/TxConstraints.hs:309-310`).
    No thread-token value is subtracted from the input (`threadTokenValueInner Nothing =
    const mempty`, `OnChain.hs:73-75`). `CASE Stop ACCEPT` is therefore a faithful
    rung-(a) translation (ABA-22), not an omission — exactly as the artifact argues.
  - `(Pinged, Pong)` (:92) and `(Ponged, Ping)` (:93) → `CASE Ping`/`CASE Pong` REJECT
    (:102-113) with recorded reasons (banner :45-61; LIMITATIONS adabasic bullets 1-2):
    the old-state gate needs enum-constructor datum discrimination (no schema module
    resolves — my `grep -rn PingPongState src/ test/` exits 1; in-file type declarations
    are pre-lock only and `SELECT CASE` is sanctioned on REDEEMER only, ABA-20), and the
    S5 runner check — continuing output at the script address with inline datum and
    preserved value, `mustPayToTheScriptWithInlineDatum` at `OnChain.hs:137` inside the
    non-final branch :132-139, exactly as cited — has no locked-surface spelling
    (ABA-08's sanctioned projections are `Ctx.Signers`/`Ctx.ValidityStart`; value
    predicates are pre-lock, ABA-20). Fail-closed, strictly stronger, recorded.
  - catch-all `_ -> Nothing` (:94) plus the typed-redeemer decode class → `CASE ELSE
    REJECT "unsupported redeemer"` (:120-124), matching the source's rejection
    direction on both classes.
- **isFinal / machine / entry point**: `isFinal Stopped` (:99-100), `mkStateMachine
  Nothing` (:98), `mkValidator` (:102-104), datum/redeemer types (:53, :62) — every
  banner line-cite checked against the file; all correct.
- **Datum decode class**: the artifact's no-USES/no-DIM posture (banner :66-72) and the
  disclosed widening on Stop (LIMITATIONS bullet 4) are the honest recording of the one
  class where the artifact accepts what the source rejects (a datum that fails to
  decode as `PingPongState` never reaches the source's step table).
- **Off-chain half** (schema :66-72, error type :73-86, wiring :106-117, endpoints
  :119-152, run drivers :122-143, `combined` :154-163, `simplePingPong*` :165-181, the
  1-/2-lovelace seeds :120/:168): every line-cite checked; all is wallet/PAB/compile
  plumbing with no validator leg — the validator never reads the seed values. The
  `Eq` instance (:57-60) has no on-chain consumer in the runner (I read `mkValidator`
  end to end — no `(==)` on state data), so it falls under the same off-chain umbrella;
  no on-chain policy content is missed.
- **Purpose (A9)**: the file defines no minting policy (full read; thread-token slot is
  `Nothing`, :98 — contrast `GameStateMachine.hs:240-241` in the sibling unit), so
  `spending` is the source's only script purpose and the header's `' purpose: spending`
  preserves it. No dual-purpose disclosure was owed.

No silent simplification found: the one strengthening (turn legs) and the one widening
(datum decode on Stop) are both recorded, with a correct net-relation sentence.

## 2. Surface legality (blocking) — PASS

Inventory of every form in the artifact body (`.abas:96-127`) against the authorities:

| Form | Lines | Sanction |
|---|---|---|
| `CONTRACT FamilyPlutusAppsPingPong` / `END CONTRACT` | :96, :127 | fixture :1, :15; ABA-01/ABA-17 |
| `TARGET PlutusV3` | :97 | fixture :2; ABA-03 (locked spelling) |
| `VALIDATOR PingPong` | :99 | fixture :5; ABA-04 |
| `    SPENDING CONTEXT Ctx` | :100 | fixture :6; ABA-04 |
| `    SELECT CASE REDEEMER` … `    END SELECT` | :102, :125 | ABA-12 DO; LD-A4 — and I confirmed `SELECT CASE REDEEMER` + `CASE ELSE` occur verbatim in `PHASE8-DESIGN-ACTIONS.html` (grep) |
| `CASE <Constructor>` / `CASE ELSE` | :103, :109, :114, :120 | ABA-12 |
| `ACCEPT` | :119 | fixture :13; ABA-05/ABA-12 |
| `REJECT "…"` | :108, :113, :124 | ABA-06 (quoted message) |
| `'` comments | :1-95, body comments | fixture :9; ABA-02/LD-A3 |

- No `USES`/`DIM`: legal — ABA-01's order is `CONTRACT → TARGET → USES* → validators`
  (star = optional) and nothing in the body reads the datum; the reason is disclosed in
  the banner (:66-72).
- Negative greps this session: `*>` comments — none (exit 1); `MATCH`/`WHEN `/`WITH
  `/`TRANSACTION_`/`FOR EACH`/`CONST `/`GOTO` — none (exit 1); tab characters — none
  (exit 1); indentation is pure 0/4/8/12 spaces (awk measurement), per ABA-18.
- **Route behavior is not the legality test, and the rejection is the sanctioned-form
  class**: `_build/install/default/bin/adabasic parse <artifact>` exits 1 at
  `:97:1: [ABAS-E2101] TARGET requires a dotted target name` — and the control run of
  the locked fixture through the same binary exits 1 with the *identical* code at
  `:2:1`. The route is demanding the pre-lock dotted `Cardano.PlutusV3` spelling that
  ABA-03 lists as a DON'T. This is A6 evidence, not a defect; no weakening is owed to
  the route.

## 3. Idiomaticity (quality) — PASS (observations, no findings)

- Naming/layout: `Family<Unit><Phrase>` contract name, PascalCase validator, `Ctx`,
  uppercase keywords, one statement per line, 4-space indents (ABA-17/ABA-18) — matches
  the fixture's discipline and the accepted CU-017 ladder exactly.
- The per-leg `REJECT "… cannot be verified"` + `CASE ELSE "unsupported redeemer"`
  ladder is the accepted campaign idiom (CU-017 `.abas`, cited in ABA-22's DO).
- Header: lowercase-dash keys and `lane: w4-cu-0146-adabasic` match the campaign
  convention (CU-017 pilot `pilot-cu-0017-adabasic`; CU-047 W2 `w2-cu-047-adabasic`;
  W4 siblings `w4-cu-0141/0142/0144-adabasic` — checked).
- Observation (no finding): the reviewer line reads `queued (a senior review is
  pending; you never self-accept)` rather than bare `queued`. Corpus-wide census this
  session: 87 `.abas` files bare vs 13 with the parenthetical — but the variant carries
  **accepted** precedent (CU-051, CU-053, CU-213 adabasic were ACCEPTed in W3-r1 with
  the identical line; verified in `reviews/w3-r1/*/REVIEW.md`), it leads with `queued`,
  claims no reviewer identity, and ABA-24(1) has the controller fill the field at
  acceptance. A tolerated minority spelling, not a deviation without precedent.
- Observation (no finding): the banner cites `ThreadToken.hs:98` for the constant-True
  clause, which sits at :99 (:98 is the function's signature line). Within the
  campaign's line-cite tolerance; the unit's own pascard section cites :99. Nothing to
  correct.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that I could
check, I checked; none is overstated, none is fake:

- Hashes: artifact and source both match dispatch (my own `shasum -a 256`).
- Library citations: `OnChain.hs:94` (`smCheck` constant True), `:114-141` (runner span),
  `:130` (S3), `:131` (S4), `:132-139` (S5), `:140` (S6); `ThreadToken.hs:98-99`
  (`checkThreadToken Nothing … = True`) — all verified by reading the pinned files.
  The banner's derived claim "the source validator accepts every Stop-redeemer spend of
  the state UTXO, from any state, unconditionally" is correct (see §1's chain).
- "No schema module resolves at this base" — corroborated: `grep -rn PingPongState
  src/ test/` → exit 1 (no matches).
- Net acceptance relation ("neither weaker nor stronger overall — matches the source on
  the Stop leg up to the decode class, strictly stronger on both turn legs"): I
  re-derived it independently from the transition table + runner and agree, including
  the S6 pairs and the redeemer-decode class, both of which the artifact also rejects.
- The 1-/2-lovelace literals are correctly characterized as off-chain configuration
  the validator never reads (:120/:168 are `SM.runInitialise` client arguments).
- Parse data: VERIFICATION.md's adabasic block (exit 1, parse-rejected-route-prelock,
  diagnostic `…abas:97:1: [ABAS-E2101] TARGET requires a dotted target name`) is
  genuine — I reproduced the identical diagnostic and exit code (§6).
- Disclosure quality: the lane's judgment call (`CASE Stop ACCEPT` vs uniform
  fail-closed) is flagged *for* senior review rather than buried; the decode-class
  widening is disclosed against the artifact's interest. This is the opposite of
  self-acceptance bias.
- One nuance, recorded here for the controller, not a defect: the banner and
  LIMITATIONS cite "CU-141/CU-142 same-repo precedent" — those are sibling W4 cells
  still carrying `reviewer: queued`, i.e. concurrent work, not accepted prior-wave
  precedent. Nothing in the artifact asserts they were accepted, and every substantive
  claim they corroborate stands independently on ABA-20 rule-grounding and my own
  greps, so no claim rests on them.

## 5. License / provenance (blocking) — PASS

- Artifact header `.abas:1-12` carries all A1 fields with correct values: unit-id,
  corpus-row `CC-0146`, source-repo `IntersectMBO/plutus-apps`, pin
  `dbafa0ffd…021a9a`, source-path, source-sha256 (verified), license `Apache-2.0`
  (verified: the pinned repo's LICENSE is "Apache License Version 2.0"),
  base-commit = the campaign surface pin, date 2026-09-28, lane
  `w4-cu-0146-adabasic`, reviewer `queued` (first review round — correct; this cell has
  not been through an earlier round).
- SOURCE.md mirrors the same block, names the correct artifact path, and records
  purpose `spending` matching the header. No GPL/AGPL exposure.

## 6. Parse evidence (blocking) — PASS (A5/A6)

Command run by me this session, exactly as the ask specifies, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.abas
```

Output (verbatim): `examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.abas:97:1: [ABAS-E2101] TARGET requires a dotted target name`
Exit code: `1`.

This matches VERIFICATION.md's recorded diagnostic (its adabasic block, line 33) and
the dispatch's expected first diagnostic (`…abas:97:1: [ABAS-E2101] TARGET requires`).
Control run, same binary and cwd:
`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires
a dotted target name`, exit `1` — the locked fixture itself is rejected at its own
`TARGET PlutusV3` line by the pre-lock route, confirming the artifact's rejection is
the sanctioned-form class (style guide, "Surface-baseline caveat"). Mechanical state
`parse-rejected-route-prelock` is correctly recorded in VERIFICATION.md.

**A6 determination**: (a) every locked-surface form the artifact uses is
authority-sanctioned (§2 table); (b) the parse failure is reproduced (above) and logged
in VERIFICATION.md. → **a6_confirmed = true**; with the route rejecting, the artifact
records as **accepted-pending-route**.

## Checks run this session

1. `shasum -a 256` on the artifact → `99c000dc…064c` (matches dispatch).
2. `shasum -a 256` on the pinned `PingPong.hs` → `8e4dc219…76f6` (matches dispatch,
   header :6, SOURCE.md).
3. Read `PingPong.hs` in full (187 lines).
4. Read `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs` in full —
   verified :94, :114-141 (S0-S6 spans), `mustPayToTheScriptWithInlineDatum` :137.
5. Read `StateMachine/ThreadToken.hs` :70-102 — `checkThreadToken Nothing _ _ _ = True`
   (:99).
6. Read `Ledger/Tx/Constraints/OnChain/V2.hs` :43-82 — `checkScriptContext` = `all`
   over the four constraint lists.
7. Read `Ledger/Tx/Constraints/TxConstraints.hs` :277-316 — `mempty` has all lists
   empty.
8. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, ABAS-E2101 at
   :97:1 (reproduction above).
9. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, ABAS-E2101 at :2:1 (control).
10. `grep -rn PingPongState src/ test/` → exit 1 (no schema/module anywhere).
11. Greps on the artifact for `*>`, `MATCH|WHEN |WITH |TRANSACTION_|FOR EACH|CONST
    |GOTO`, tab characters → all exit 1 (clean).
12. Indent measurement (awk) on `.abas:96-127` → 0/4/8/12 spaces only.
13. `grep` PHASE8-DESIGN-ACTIONS.html → `SELECT CASE REDEEMER` present, `CASE ELSE`
    present (LD-A4 sanction confirmed in the authority itself).
14. Header/lane convention survey across the corpus (CU-005/017/047/085/103/141/142/144
    + reviewer-line census 87 bare / 13 parenthetical) and prior-wave verdict lookup
    (`reviews/w3-r1/{CU-051,CU-053,CU-213}-…-adabasic/REVIEW.md` → ACCEPT) to resolve
    the reviewer-line-spelling question.
15. `head -3` of the pinned repo's LICENSE → Apache License Version 2.0.

## What I did NOT check

- The four sibling artifacts (`.cabol`, `.pascard`, `.karda`, `.clog`) — out of scope
  for this per-artifact verdict; hashed only (see SHA256SUMS) to corroborate
  SOURCE.md's per-language rows.
- No dune/make/build of any kind (forbidden by the ask); the parse route was exercised
  only through the pre-existing `_build/install/default/bin/adabasic` binary.
- The route's behavior on the body *after* `TARGET` — unobservable: the route halts at
  the first locked-surface token, which is precisely why A6 rests legality on sanction
  rather than route acceptance (adjudicated in §2, not left open).
- Campaign ledgers (`coverage.jsonl`, `units.jsonl`, `review-log.jsonl`,
  `campaign.lock.json`, `catalogue-map.jsonl`) — not read beyond directory listings
  needed to locate prior-wave dossiers; no ledger consistency audit was in this ask.
- SOURCE.md's controller-process claims ("90/90 provenance_ok", T-19 selection
  mechanics) — process metadata not testable from the artifact; the artifact-level
  provenance they summarize was independently re-verified (items 1-2 above).
- CU-141's `.abas` body in full (header/lane fields only); CU-142's was read in full as
  the closest sibling.

## Findings

None blocking, none requiring correction. Two non-blocking observations are recorded
for the controller in §3 (reviewer-line minority spelling with accepted W3 precedent;
`ThreadToken.hs:98`-vs-`:99` line-cite nit) and one provenance-of-citation nuance in
§4 ("CU-141/CU-142 precedent" cites concurrent W4 siblings — corroborative only, no
claim rests on them).

**Verdict: ACCEPT** — zero findings across all six rubric classes; record as
**accepted-pending-route** (a6_confirmed = true, route rejection reproduced and logged).
