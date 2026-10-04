# REVIEW — W7 r1 — CU-165-plinth-plutarch-comparison-sundaeswap-nf × adabasic

- **Verdict: ACCEPT (accepted-pending-route; a6_confirmed = true)**
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); W7 review round 1 (campaign plan T-21).
- Date of review: 2026-09-30 (session date 2026-10-02).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: exists,
  ancestor of HEAD via `git merge-base --is-ancestor`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.abas`
- Corpus source of record: `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Settings/Contracts/Settings.hs`

## Verdict rationale per rubric class

### 1. Fidelity (blocking) — PASS

The source (read in full, 423 lines) is a dual-purpose Plutarch settings
validator: a spending arm (envelope + two admin-update redeemer legs behind a
recursive 7-constructor multisig) and a minting arm (one-shot "settings" token
bootstrap). I traced every policy-bearing element of the source to either the
artifact or a LIMITATIONS entry:

- Spending envelope conjuncts — own-output-at-own-address (`Settings.hs:312`),
  value unchanged modulo lovelace (`:308` via `pvalueWithoutLovelace :160-171`),
  empty mint (`:309-310` via `pvalueIsZero :181-184`): recorded gap
  (LIMITATIONS adabasic bullet 2); no context projection beyond
  `Ctx.Signers`/`Ctx.ValidityStart` exists (ABA-08, verified against the style
  guide and LD-A3's "declared members" text in PHASE8-DESIGN-ACTIONS.html).
- SettingsAdminUpdate leg (`:198-225`; multisig on psdSettingsAdmin + staking
  keys / treasury address / treasury allowance unchanged `:219-221`) and
  TreasuryAdminUpdate leg (`:231-288`; multisig on psdTreasuryAdmin `:269` +
  nine unchanged fields `:270-278`): both rendered as fail-closed `REJECT` with
  the correct field enumerations in the CASE comments (`.abas:150-167`). I
  verified the enumerations field-by-field against the 12-field datum
  (SettingsState.hs:52-65): settings leg keeps 3, treasury leg keeps 9, and the
  header's "fields a treasury update may change" (treasury address, allowance,
  staking keys) is exactly the complement. Correct.
- Multisig arms Signature/AllOf/AnyOf/AtLeast/Before/After/ScriptWit
  (`:91-129`): each arm's semantics described in the header (`.abas:69-76`)
  matches the source operators (`#<=` count for AtLeast; inclusive/exclusive
  bound handling for Before/After; script-credential withdrawal membership for
  ScriptWit). Gap recorded with per-construct reasoning (ABA-13 no iteration,
  ABA-20 no datum-constructor dispatch, ABA-08 no withdrawals, ABA-20 no
  validity upper bound). Sound.
- Mint arm (`pmintsExactlyOneToken :329-358` incl. TokenName "settings" `:387`,
  `spendsBootUtxo :389-396`, `pfindSettingsOutput :360-380` with unused payload
  `:372`): described accurately in the header (`.abas:78-86`) and recorded as a
  purpose gap (only SPENDING sanctioned, ABA-20 row 1). The dual-purpose
  recording is honest: built as the expressible purpose (spending), minting
  recorded as gap — the ask's acceptable dual-purpose case.
- Purpose never swapped: header `purpose: spending/minting (dual-purpose; built
  as spending)` — identical token to accepted W7 sibling CU-062; entry-point
  dispatch (`:408-422`) described faithfully, `PDNothing -> perror` (`:418`)
  recorded as "subsumed by the empty acceptance set".
- bootUtxo parameter (`:408-409`): recorded, not relocated, with the ABA-24(3)
  reasoning (no datum position, no sanctioned CONST spelling per ABA-16/FAM-2,
  consumer sits in the gapped mint arm) — matches accepted CU-161 precedent
  (`CU-161-...abas:125-128`, LIMITATIONS:52).
- Net acceptance relation stated per ABA-22: "the artifact accepts nothing —
  strictly stronger than the source on any shared spending input; the minting
  half is unexercised (different purpose)" — correct (reject-all ⊇ the source's
  reject set on spending; minting is a different purpose this surface cannot
  express). Fail-closed rung (b) justification ("rendering the signer conjunct
  alone would authorize unverified admin rewrites") is sound: every source
  acceptance conjuncts the multisig with unchanged-field checks against the
  unreachable output datum, so any partial render would be fail-open.

### 2. Surface legality (blocking) — PASS (A3/A7)

Every form in the body (`.abas:143-175`) is sanctioned:
`CONTRACT FamilySettings` / `TARGET PlutusV3` / `VALIDATOR Settings` /
`SPENDING CONTEXT Ctx` (fixture `test/family/locked_fc01/family_vesting_claim.abas`,
sha re-verified `964b9604…`); `SELECT CASE REDEEMER` … `CASE <label>` …
`CASE ELSE` … `REJECT "…"` … `END SELECT` (LD-A4 supplemental example, verified
verbatim in PHASE8-DESIGN-ACTIONS.html: "SELECT CASE REDEEMER CASE Claim ACCEPT
CASE Refund REJECT \"refund is unavailable\" CASE ELSE … END SELECT");
`END VALIDATOR`/`END CONTRACT`; apostrophe comments only (LD-A3). No `WITH`,
`MATCH`, `TRANSACTION_*`, `FOR EACH`, `CONST`, `MINTING CONTEXT`, or any
invented syntax; no pseudo-imports; no embedded UPLC (A7). Absence of
USES/DIM matches the accepted fail-closed convention (CU-062/142/150/161 —
verified by grep: none of the four has USES or DIM; CU-017's DIM-keeping
variant is the disclosed alternative, net acceptance identical). The reject-all
body terminates every path explicitly (ABA-05) with quoted REJECT messages
(ABA-06).

### 3. Idiomaticity (quality) — PASS

- Layout/indentation (4/8/12 spaces), one statement per line, uppercase
  keywords, PascalCase names (`Family<Unit><Phrase>`, validator `Settings`,
  `Ctx`): matches the fixture and the CU-017/062/142/150/161 CASE-ladder
  skeletons I diffed.
- REJECT message pattern "<leg> cannot be verified" + `CASE ELSE REJECT
  "unsupported redeemer"`: exact accepted-precedent idioms (CU-017
  `.abas:48,57,63,65`; CU-062 `.abas:150-179`).
- Rationale comments inside each CASE branch: matches CU-062/161 practice.
- Provenance keys lowercase 12-key block: campaign convention from the pilot
  onward (CU-005/017 headers compared); ABA-02 declares the keys metadata
  convention, not language syntax.
- Max line 81 chars (the sha256 line), no tabs, no trailing whitespace, pure
  ASCII, file ends `END CONTRACT\n`. No `_` continuation needed.

### 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited:
- Artifact sha256 `6fce4894…f6a67` and source sha256 `b99020a6…a2e34`
  re-verified by my own `shasum -a 256` — both match the ask, the header, and
  `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (read-only).
- Every source line citation in the artifact header (~30 refs) checked against
  my full read of Settings.hs — all accurate (incl. `:387` TokenName literal,
  `:372` unused payload, `:418` PDNothing).
- Sibling-module claims verified by reading SettingsState.hs in full
  (sha256 `cfe2642dd2a7…` — matches the cabol/karda lanes' recorded sibling
  hash): 12-field datum (`:181-194` Plutarch / `:52-65` Plinth) ✓;
  7-constructor MultisigScript with indices 0-6 (`:145-170` / `:37-46`) ✓;
  two-constructor redeemer ✓.
- Precedent claims verified: CU-142/150/062/161 no-USES/no-DIM fail-closed
  skeletons confirmed by grep; CU-017 keeps USES+DIM (the disclosed
  alternative); CU-161 parameter posture identical.
- W7 license caveat disclosed as instructed (LIMITATIONS adabasic "Lane
  uncertainties"); I independently corroborated BSD-3-Clause via the pinned
  repo's `.cabal` `license: BSD-3-Clause` field. No overstatement anywhere:
  the artifact claims to render nothing and renders nothing.
- One inaccuracy found (see Findings, F-1) — a descriptive error about the
  source's datum schema in the header prose with no policy consequence and no
  overstated fidelity; it fires none of the six rubric classes (the correct
  field enumeration appears twice elsewhere in the same file).

### 5. License/provenance (blocking) — PASS

Header carries all required fields: unit-id, corpus-row CC-0165, repo, pin
`e21532661107`, path, source sha256, license BSD-3-Clause, base commit
`2c2700dcc…`, date 2026-09-30, lane `w7-cu-0165-adabasic`, purpose. `reviewer:`
reads `queued (a senior review is pending; you never self-accept)` — `queued`
is correct for a round-1 artifact (the annotation matches accepted CU-062's
identical form; no self-acceptance, no invented reviewer id). The corpus
catalogue row CC-0165 (read from the catalogue jsonl) carries no license field
— the W7 user-ruling-promotion caveat case; the header value matches the
campaign's units.jsonl record verbatim and is independently corroborated by the
repo's .cabal. Disclosure judged per the ask; the underlying license question
was settled by the user on 2026-09-30.

### 6. Parse evidence (blocking) — PASS (A5/A6)

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.abas:144:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

VERIFICATION.md records exit 1, mechanical state parse-rejected-route-prelock,
first diagnostic `…abas:144:1: [ABAS-E210` — a prefix-exact match of my
reproduction. Line 144 is `TARGET PlutusV3`, the fixture's own locked spelling;
the pre-lock parser demands a dotted name (`src/adabasic/syntax_parser.ml:1020`
"TARGET requires a dotted target name"). The locked fixture itself fails the
same way on the same route (`family_vesting_claim.abas:2:1: [ABAS-E2101] …`,
EXIT=1 — my run), proving the rejection is the pre-lock route rejecting the
locked surface, evidence per A6, not an artifact defect.

**A6 determination:** every locked-surface form used is fixture/authority
sanctioned (class 2 above) AND the parse failure is reproduced and logged →
`a6_confirmed = true`; the route rejects → the artifact records as
**accepted-pending-route**.

## Findings

- **F-1 (non-blocking observation, recorded for the controller — no rubric
  class fires, verdict unaffected):** header `.abas:30-31` describes the datum
  as "settings, metadata and treasury admins as MultisigScript". In the pinned
  sibling the metadata admin is an **Address**, not a MultisigScript
  (`sdMetadataAdmin :: Address`, SettingsState.hs:54; `psdMetadataAdmin ::
  Term s (PAsData PAddress)`, :183). Only the settings (:53) and treasury
  (:55) admins are MultisigScript. No rendered or gapped disposition relies on
  the wrong phrase — the artifact renders no datum access, the multisig-recursion
  gap is driven by the two real multisig admins, and the same file enumerates
  the treasury leg's kept fields correctly twice (`.abas:60-64` and the CASE
  TreasuryAdminUpdate comment `:161-163`, which lists the metadata admin among
  the *kept* fields, exactly as the source `:271` does). Related nit in the
  same paragraph: `SettingsRedeemer is SettingsAdminUpdate | TreasuryAdminUpdate
  (:208-213)` cites the Plutarch twin, whose constructors are the P-prefixed
  `PSettingsAdminUpdate`/`PTreasuryAdminUpdate` (:208-213); the unprefixed
  names are the Plinth mirror (:75-77). The CASE labels map 1:1 to the source
  dispatch (`:319-322`) either way. Suggested one-phrase correction if the file
  is ever touched again: "settings and treasury admins as MultisigScript,
  metadata admin as an address". Not a revise-round trigger: fidelity class
  fires only on missing/altered/inverted policy-bearing elements of the
  *translation* (none — the entire datum policy is a recorded gap), and the
  honesty class fires on overstated fidelity (none — the artifact
  under-renders by design and says so).
- **F-2 (reconciliation item per the W7 review instruction, not a per-cell
  defect):** unit-level posture divergence inside CU-165 — cabol and pascard
  built the minting arm (the row's subject), adabasic and karda built the
  spending arm, cardalog is whole-policy fail-closed. Each cell discloses its
  own choice in its header (adabasic: dual-purpose token + mint gap). This is
  surface-capability-driven divergence to be reconciled by the controller at
  the unit level, exactly as the ask directs.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → `6fce48945c9aa685469def2202724b994b690691a0099a1cb9341203f72f6a67` (matches ask).
2. `shasum -a 256` on the corpus source → `b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34` (matches ask, header, units.jsonl).
3. `shasum -a 256` on the locked fixture → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style guide).
4. Full read of Settings.hs (423 lines) and SettingsState.hs (219 lines); all artifact line citations verified; datum/multisig/redeemer schema claims verified (F-1 discrepancy found and characterized).
5. `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1, `[ABAS-E2101] TARGET requires a dotted target name` at `:144:1` (VERIFICATION.md reproduced).
6. Same route on `test/family/locked_fc01/family_vesting_claim.abas` → exit 1, same code at `:2:1` (pre-lock route rejects the locked surface itself).
7. grep of `src/` for `USES` — no occurrence anywhere: the locked USES construct has no route support at this base, corroborating "no schema module resolves at this campaign base".
8. Phase 8 authority text extracted from PHASE8-DESIGN-ACTIONS.html for LD-A3/LD-A4/FAM-2 — all style-guide quotes confirmed ("The name has no effect on its purpose or ABI", "one module name per line", "apostrophe or REM", "never hashes a label", SELECT CASE supplemental form, "never manufactures a branch").
9. Precedent skeleton greps over CU-017/052/062/142/150/161 `.abas` — fail-closed no-USES convention and CASE-ladder posture confirmed; CU-017's DIM-keeping variant confirmed; CU-161's parameter-recording precedent confirmed.
10. Header-convention comparison across CU-005/017/052/062/161 headers (lowercase 12-key block, purpose tokens, `reviewer: queued`).
11. `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (read-only): CU-165 record — license verbatim, W7 subject pin to Settings.hs per T-27, user promotion note.
12. Corpus catalogue row CC-0165 (read-only): category "Protocol NFT minting", Script purpose "Minting", no license field (W7 caveat case).
13. Pinned repo `.cabal` → `license: BSD-3-Clause`; `README.md:15` → "SundaeSwap NFT | ./src/Settings | Minting | … Minting of authorizing NFT"; `SettingsPlinth.hs` twin exists.
14. `git log -1 2c2700dcc…` and `git merge-base --is-ancestor` → base commit exists, ancestor of HEAD.
15. Artifact hygiene: `file` (ASCII), `wc -l` (175), trailing-newline check, tab/trailing-whitespace grep (none), foreign-comment-form grep (none; the only `//` hit is inside the repo URL), max line length 81.

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/karda/cardalog
  artifacts and their VERIFICATION.md entries) — out of scope for this per-cell
  review; only noted as the F-2 reconciliation item.
- The translator's self-report — not in the repo, not requested, not
  reconstructed (plan §9 bias control). SOURCE.md/LIMITATIONS.md were treated
  as claims to audit, not proof; none of their adabasic-section claims was
  credited untested.
- No dune/make builds (forbidden by the ask; the existing
  `_build/install/default/bin/adabasic` binary sufficed for the A5/A6 gate).
- Whether a SettingsDatum schema module might resolve on some future locked
  route — no USES machinery exists in `src/` at this base, which is the claim
  actually made ("no schema module resolves at this campaign base"); future
  surface work is out of scope.
- The corpus bytes beyond Settings.hs / SettingsState.hs / README / .cabal
  (never executed corpus code; corpus tree read-only throughout).

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max. Review provider per the user's 2026-09-28 fourth substitution
direction (CLAUDE.md, "Fourth review-provider substitution — 2026-09-28");
reviewer never the author lane.
