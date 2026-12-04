# REVIEW — CU-142-plutus-apps-use-case-game-state-machine × adabasic (W4 r1)

- **Verdict: ACCEPT** — recorded **accepted-pending-route** per the verdict law (a6_confirmed is true and the route rejects).
- **a6_confirmed: true.**
- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), date 2026-09-28. Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W4 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.abas`
- Source of record: `IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs` — read in full this session.

## Verdict header line

`unit_id=CU-142-plutus-apps-use-case-game-state-machine, language=adabasic, verdict=ACCEPT (accepted-pending-route), a6_confirmed=true`

## Six scored classes

### 1. Fidelity (blocking) — PASS

The on-chain policy of the source is the state-machine runner `mkValidator` (:229-231) over
`machine` (:223-227): `transition` (:191-219) with `isFinal Finished` (:226-227). Every
policy-bearing element traces to an artifact arm or a LIMITATIONS entry:

- `(Initialised …, MintToken)` leg (:198-205, mint-one at :199, value re-lock at :201-205) →
  `CASE MintToken` arm failing closed (`.abas:96-100`); gap recorded (LIMITATIONS adabasic,
  bullet 2 of that section, with the exact line cites — verified against the source).
- `(Locked …, Guess)` leg (:206-218) gated by `checkGuess` (:176-177, applied :207) with
  effects (:208 mint-pin/pay, :210 subtraction, :213-215 Finished-vs-Locked selection) →
  `CASE Guess` arm failing closed (`.abas:101-105`); each sub-leg gapped individually
  (LIMITATIONS bullets 3-5).
- Transition catch-all (:219) + `GameInput` decode (:180-186) → `CASE ELSE` arm
  `REJECT "unsupported redeemer"` (`.abas:106-109`) — identical convention to the accepted
  W3-r1 CU-147 adabasic artifact's ELSE arm.
- `isFinal` (:226-227), `Eq GameState`/`traceIfFalse "states not equal"` (:167-172),
  no-thread-token `mkStateMachine Nothing` (:225), the forwarding `mintingPolicy`
  (:240-241), `GameParam` non-use in validation (:72-77, comment :189-190, `_` bind :197),
  and the off-chain half (:146, :243-244, :247-263, :265-266) — every one recorded in
  LIMITATIONS with line cites I verified line-by-line against the full source read. The
  "no signer or time constraint exists in the source transition, so none is added" claim
  (artifact header :67-69) is correct: the transition's only constraints are
  `mustMintCurrency` (:199, :209) and `mustPayToAddress` (:208).
- Purpose (A9): dual-purpose source (spending validator + pure forwarding minting policy)
  rendered as spending with the minting half recorded as a capability gap — header
  `purpose: spending/minting (dual-purpose; built as spending)` (`.abas:8`), provenance
  paragraph `.abas:26-31`, LIMITATIONS "Minting purpose not rendered" bullet including the
  honest deployment warning. This matches the rubric's dual-purpose clause (judge the
  recording) and the exact header string of prior-wave accepted adabasic artifacts
  CU-113/CU-116/CU-150/CU-153 (`grep -m1 "^' purpose"` survey this session).
- Net acceptance relation stated with correct direction — strictly stronger: the artifact
  accepts nothing; the source conditionally accepts the MintToken and guess-hash-matching
  Guess steps (artifact header `.abas:81-87`; LIMITATIONS adabasic first bullet). ABA-22
  wording requirement met; reject-all posture is the ladder's rung (b), matching accepted
  CU-017 (pilot) and CU-137 (W3-r1 ACCEPT).

No silent simplification found: nothing on-chain in the source is dropped without a
recorded entry.

### 2. Surface legality (blocking) — PASS

The entire code surface is 13 statements (enumerated mechanically this session, excluding
comments/blanks): `CONTRACT` / `TARGET PlutusV3` / `VALIDATOR Game` /
`SPENDING CONTEXT Ctx` / `SELECT CASE REDEEMER` / `CASE MintToken` / `REJECT "…"` /
`CASE Guess` / `REJECT "…"` / `CASE ELSE` / `REJECT "…"` / `END SELECT` / `END VALIDATOR` /
`END CONTRACT` (`.abas:89-112`). Each is sanctioned:

- `TARGET PlutusV3` — fixture's exact spelling (`test/family/locked_fc01/family_vesting_claim.abas:2`, ABA-03).
- `VALIDATOR …` + `SPENDING CONTEXT Ctx` — fixture :5-6, ABA-04, LD-A3.
- `SELECT CASE REDEEMER` with named `CASE` arms, `CASE ELSE`, `END SELECT`, each arm
  terminating in `REJECT "…"` — the LD-A4 supplemental form, ABA-12/ABA-06/ABA-05; layout
  (4-space levels, CASE at 8) identical to accepted CU-147 `.abas` dispatch.
- No `USES` — zero-or-more per ABA-01 ("`USES`*"); accepted precedent CU-137 (W3-r1 ACCEPT)
  ships with none. No `DIM`: nothing readable exists to decode (see honesty, below).
- Apostrophe comments only (ABA-02/ABA-18). Byte scan this session: pure ASCII, no tabs,
  no trailing whitespace, no CR, no `*>`/`WITH`/`MATCH`/`CONST`/`FUNCTION` code forms —
  every grep hit for foreign markers landed inside apostrophe comment prose.
- Wave-relevant mint-forms note: N/A — the artifact uses no FC04 mint forms (spending
  validator only), so the known v3-pragma-plus-mint-forms grammar failure cannot arise.
- The route rejection is the canonical locked-surface rejection, not a defect: the locked
  fixture itself rejects with the identical diagnostic (`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1 — run this session), as does accepted CU-147 at its own `TARGET` line (line 96). HARNESS.md's
  surface-baseline caveat documents exactly this class.

### 3. Idiomaticity (quality) — PASS (no findings)

- Naming follows ABA-17 and the campaign family: `FamilyPlutusAppsGameStateMachine` sits in
  the `FamilyPlutusApps*` series of the same repo's accepted/precedent units
  (CU-137 `FamilyPlutusAppsCurrency`, CU-147 `FamilyPlutusAppsPrism`); one PascalCase
  validator name `Game`; context `Ctx`.
- Layout: four-space indent per level, one statement per line, lowercase REJECT messages
  matching CU-017/CU-137/CU-147 house style, rationale comment before each arm (ABA-10).
- Provenance-comment block style (length, blank line after the header keys, per-arm
  grounding with `:line` cites) matches accepted CU-137/CU-147; header keys lowercase as in
  every accepted adabasic artifact since the pilot (CU-017 et al.).
- The reviewer-line parenthetical ("a senior review is pending; you never self-accept") is
  verbatim the accepted CU-147 form; the lane id `w4-cu-0142-adabasic` matches the
  convention of all accepted W1-W3 artifacts (`w3-cu-0137-adabasic`, `w3-cu-0147-adabasic`)
  — ABA-24(2)'s literal `wave-` spelling is the outlier the campaign never followed, and
  the deviation is disclosed in LIMITATIONS rather than hidden.

### 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md:

- Both sha256 pins verified by me (`shasum -a 256`): artifact
  `a0992e2103efb1097e65e0b82d7f9c8b7e7d4f2740745a588af677a867f3cb6f`, source
  `379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a`.
- Every source line cite in the artifact header and the adabasic LIMITATIONS section was
  checked against the full source read — all accurate (spot-verified: :19-23, :146, :152-153,
  :156-165, :167-172, :176-177, :180-186, :189-190, :191-219, :197, :198-205, :206-218,
  :208-215, :223-227, :225-227, :229-231, :240-241, :243-244, :247-263, :249, :250-251,
  :258-259, :265-266).
- Each inexpressibility claim grounds in an ABA-20 table row: crypto predicates pre-lock
  only; byte-string equality unsanctioned (fixture/authority sanction only `IN` membership
  and PosixTime comparisons); redeemer access limited to constructor selection; no
  output/value/mint machinery; in-file `TYPE` declarations pre-lock only; non-spending
  purposes unsanctioned. All correct readings of the style guide.
- The lane's "byte-level self-checks … passed" claim re-run by me: no tabs, no trailing
  whitespace, no CR, ASCII-only — passes.
- VERIFICATION.md's parse claim reproduced verbatim (see class 6). The "parse route not
  run [in-lane]" disclosure is consistent with the work-order interlock and with the
  controller-run evidence recorded in VERIFICATION.md.
- The no-USES/no-DIM choice is disclosed with reasoning (payloads uncarriable; every leg
  fails closed so no leg reads a typed record), consistent with accepted CU-137's no-USES
  posture. One provenance nit, not a defect: the artifact cites CU-141 (same-repo,
  same-wave W4, review in flight — not yet an accepted precedent) alongside CU-137/CU-017;
  since every substantive posture also rests on CU-137 (W3-r1 ACCEPT) and CU-017 (accepted
  pilot), no claim depends on an unaccepted precedent.
- SOURCE.md's wave-level "90/90 provenance_ok" is a controller claim about all lanes that I
  could not re-verify beyond this unit (both unit hashes verify); noted, not credited as
  this artifact's proof.

No overstated fidelity, no missing limitation, no fabricated verification data found.

### 5. License/provenance (blocking) — PASS

Header (`.abas:1-12`) carries every A1 field with values matching the ask's row data:
row id CC-0142, repo `IntersectMBO/plutus-apps`, pin `dbafa0ffd…`, path, source sha256
(verified), license Apache-2.0 (permissive — A8 clean), base commit, date 2026-09-28, lane.
`reviewer: queued` (+ the campaign-standard parenthetical, as on accepted CU-147) — correct
for a first-round artifact; no self-accept. SOURCE.md's adabasic section matches the
artifact header verbatim. Apache-2.0 corpus row, translation-only use — no license issue.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md (adabasic section) records: command via `_build/install/default/bin/adabasic`,
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
  `…CU-142-…abas:90:1: [ABAS-E2101] TARGET requires a dotted target name`.
- Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.abas`
  → exit 1, `…abas:90:1: [ABAS-E2101] TARGET requires a dotted target name` — identical to
  the recorded diagnostic. Line 90 is `TARGET PlutusV3` (the locked spelling).
- Cross-checks run: the locked fixture rejects identically at its line 2 (exit 1); accepted
  CU-147 rejects identically at its line 96; same-wave CU-141 at its line 60. HARNESS.md
  documents this exact baseline diagnostic class for the locked surface.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
authority-sanctioned (enumerated in class 2 — fixture spelling for `TARGET PlutusV3`,
LD-A4/ABA-12 for the `SELECT CASE` family, ABA-06 for `REJECT "…"`, LD-A3/fixture for
`SPENDING CONTEXT`); and (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. Per the verdict law, the artifact may be recorded
**accepted-pending-route**.

## Checks run (all this session)

1. `shasum -a 256` on artifact and corpus source — both match the pinned values.
2. Full read of `GameStateMachine.hs` (274 lines) — every header/LIMITATIONS line cite verified.
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root — exit 1,
   `[ABAS-E2101] TARGET requires a dotted target name` at 90:1 (matches VERIFICATION.md).
4. Same route on the locked fixture, CU-141, CU-147 — identical diagnostic class, exit 1 each.
5. Byte scan (python): no tabs, no trailing whitespace, no CR, ASCII-only; code-surface
   enumeration (13 statements).
6. Precedent reads: CU-017, CU-137, CU-141, CU-147 `.abas` artifacts; review-dossier
   verdict lookups establishing CU-137-adabasic and CU-147-adabasic as W3-r1 ACCEPTs;
   dual-purpose purpose-header survey across waves; W4-selection.md row CC-0142; HARNESS.md
   surface-baseline caveat; REVIEW-RUBRIC.md; sections/adabasic.md (ABA-01..ABA-24);
   locked fixture.

## What I did NOT check

- Did not run `dune build`/`make` (forbidden); the prebuilt `_build/install/default/bin/adabasic`
  was present and current enough to reproduce the recorded diagnostic — staleness relative
  to HEAD is untested and immaterial to this review (the campaign judges against the base pin).
- Did not verify SOURCE.md's "90/90 provenance_ok" wave-level claim beyond this unit's two hashes.
- Did not review the sibling-language artifacts (.cabol/.pascard/.karda/.clog) or their
  SOURCE.md/LIMITATIONS sections — out of scope for this adabasic dossier.
- Did not credit any translator self-report; the controller-assembled SOURCE.md/LIMITATIONS.md
  claims were audited against reality as required, not taken as proof.
- Did not check whether a schema module could in principle carry byte-string payloads beyond
  what the locked fixture/authority attest (no attested byte-string field spelling exists in
  the evidence tiers; with every leg fail-closed the choice cannot weaken the artifact).
