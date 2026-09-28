# Senior review — CU-147-plutus-apps-use-case-prism x karda (W3 round 1)

**VERDICT: ACCEPT** — coverage may be recorded `accepted-pending-route` (a6_confirmed = true;
the base-commit route rejects the locked surface, reproduced below).
Zero blocking findings in all six rubric classes; non-blocking notes listed after.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.karda`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, DEFECT-REMEDIATION-PACKET §2);
  date 2026-09-27; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W3 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2; A6 caveat §5).

## Per-class scoring with evidence

### 1. Fidelity (blocking) — pass

Source read in full (119 lines) and hash-verified (below). Every policy-bearing element
of `StateMachine.hs` is either mapped or recorded:

- IDState `Active|Revoked` (`StateMachine.hs:36-38`) — stated artifact `:24`, `:36-38`;
  inexpressibility recorded `LIMITATIONS.md:48` (karda §).
- IDAction `PresentCredential|RevokeCredential` (`:42-44`) — stated artifact `:23-24`;
  no-redeemer carrier recorded `LIMITATIONS.md:47` (KRD-15(4)).
- `(Active, PresentCredential)` (`:66-70`): `mustBeSignedBy ucAddress` (`:68`), state
  stays Active / value preserved (`:69`) — stated artifact `:30-32`; gap recorded
  `LIMITATIONS.md:50`.
- `(Active, RevokeCredential)` (`:71-76`): authority signature (`:73`), `mustMintValue
  (inv ucToken)` "Destroy the token" (`:74`), `Revoked`/`mempty` (`:75`) — stated
  artifact `:33-37`; gaps recorded `LIMITATIONS.md:49-50` (KRD-15(6), no Value type).
- Catch-all `_ -> Nothing` (`:77`) and `isFinal Revoked = True` (`:84-85`) — stated
  artifact `:37-39`, `:65-67`; recorded `LIMITATIONS.md:48`.
- Boundary plumbing `mkUntypedValidator @ScriptContextV2` (`:93`), `V2.mkTypedValidator`
  (`:94`) — replaced by the combinator, mapping stated artifact `:41-50`.
- Off-chain `machineClient`/`mkMachineClient` (`:96-113`) — recorded out of scope
  `LIMITATIONS.md:55`, header `:109-113`.
- Sibling-file citations verified against
  `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Prism/Credential.hs`
  (read `:30-75`): `newtype CredentialAuthority` over `PaymentPubKeyHash` at `:35-38`,
  `Credential{credAuthority, credName}` at `:43-47`, `token`/`tokens` at `:66-73`, and
  the mint policy `validateMint` (authority-signature-only) correctly declared a
  different file/purpose outside this row (artifact `:25-27`, `LIMITATIONS.md:56`).
- Fail-closed posture (artifact `:74-84`, body `0b` at `:128`): I independently
  re-derived the unsoundness of every expressible residue under the redeemer-blind
  `[tx;datum]` policy — holder-only admits a holder-signed revoke that burns nothing
  (source refuses, `:71-76`); authority-only admits an authority-signed present the
  holder never approved (source refuses, `:66-70`); both-signed admits a double-signed
  spend that neither re-locks the state value nor burns the token (refused under both
  redeemers). The KRD-17(b) trigger ("accepting would authorize unverified state
  transitions") is genuinely met; rung (a) would be a false-accept class. Precedent:
  the same disposition was senior-ACCEPTed for the same source family in
  `reviews/w2-r2/CU-138-plutus-apps-use-case-escrow-karda/REVIEW.md` ("**VERDICT:
  ACCEPT** — coverage **accepted-pending-route**"); the contrast case CU-148 (pilot,
  single sound signature leg) spells its guard — the ladder is being applied
  discriminately, not blanketly.
- Net acceptance relation stated in the mandatory KRD-17 sentence — `LIMITATIONS.md:51`
  ("strictly stronger — rejects every transaction") matching artifact `:82-84`. The
  source contains no policy-bearing literals (no hashes/constants), so none are missing.
- Purpose `spending` preserved: the file's only on-chain subject is the state-machine
  typed spending validator (`:87-94`); the minting policy lives in sibling
  `Credential.hs` and is recorded as out of row. Not swapped.

### 2. Surface legality (blocking) — pass

Every form is locked-fixture-attested; no invented syntax; no cross-language leakage:

- Slash comments throughout — fixture `family_vesting_claim.karda:1`, KRD-02. Grep for
  `%` in the artifact: zero matches; `LC_ALL=C grep '[^ -~\t]'`: zero matches (ASCII
  only, no glyph/Unicode syntax, KRD-13).
- `imports:`PlutusV3`PrismDatumV1;` (artifact `:115`) — the fixture's exact import
  shape (`family_vesting_claim.karda:2`, KRD-03(1)).
- Named pure lambda `prismLogic:{[tx;datum] … };` (artifact `:121-129`) — fixture `:3-7`
  shape, KRD-03(2)/KRD-04 (body touches only checked values; no `cast`/`constrTag`/
  `unwrapJust` hand-decoding).
- Constant `0b` result (artifact `:128`) — Boolean atom per KRD-12; reject-all posture
  expressly permitted by KRD-17 ("reject-all as a policy lambda that never admits").
  KRD-15(8) flags constant-Boolean policies as "not attested in any locked source —
  confirm with review": confirmed here, per KRD-17 and the accepted CU-138 precedent
  (identical `0b` body).
- `compiledValidator:PlutusV3.spendingValidator[PrismDatumV1.PrismDatum; prismLogic];`
  (artifact `:134-137`) — fixture `:10-13`, KRD-03(3); purpose fixed by the call site
  (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact `:140`) —
  fixture `:16`, KRD-03(4)/KRD-05.
- No pre-lock layer mixing (KRD-01): no `plutus: v3` preamble, no `ctx: ScriptContext`,
  no `on Tag:` dispatch, no datum dot-paths, no retired vector-leg or dossier algebra.
- Module import resolution: no `*DatumV1` module files exist anywhere in-repo
  (`find … -name "*DatumV1*"` outside `_build`/`.git`: empty) — including the fixture's
  own `VestingDatumV1`; the import *form* is what the surface sanctions, and the
  module-from-installed-set convention is attested by 55 karda artifacts
  (`grep -l "imports:\`PlutusV3\`.*DatumV1;" …/*/*.karda | wc -l` → 55) including
  accepted CU-148 (`PubKeyDatumV1`) and CU-138 (`EscrowDatumV1`).
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` sha256 verified
  `454ed2ab…f9bf4` (matches the style guide's pin); `exportValidator` ×5,
  `constrType` ×4, `spendingValidator:{[datumType;userFunc]}` adapter form present.
- W3 minting-shell caveat: not applicable — spending artifact, no FC04 mint forms, no
  v3 pragma.

### 3. Idiomaticity (quality) — pass

- Reads as the fixture's shape with campaign-convention header; `prismLogic` /
  `compiledValidator` lowerCamelCase per KRD-11; entry registration per KRD-05.
- Lane id `w3-cu-0147-karda` (artifact `:11`) matches the accepted wave-token
  convention (`w1-cu-0154-karda` in CU-154 `:11`, `w2-cu-138-karda` in CU-138 `:11`);
  unit-based, not the retired `pilot-cc-NNNN` form (KRD-19(2)).
- Long exhaustive slash header matches the accepted W1/W2 house style (CU-138 is 151
  lines total). No rewrite suggestions.

### 4. Honesty (blocking) — pass

Every testable claim audited; none overstated, none fabricated:

- All header/source line citations verified against the pinned source (class 1 above).
- Credential.hs citations verified (class 1 above).
- "the CU-138 precedent" for the no-redeemer carrier and fail-closed disposition:
  verified in the CU-138 artifact (`:63-67`, `:91-94`) and its w2-r2 ACCEPT dossier.
- "the CU-154 disposition" for no-Value-type: verified — CU-154 karda spells its
  inexpressible remaining-value legs as fail-closed guards.
- "module files resolve from the installed module set (asserted by 26 sibling
  artifacts)" — direction and substance confirmed (55 today, superset; the lane's 26
  was its authoring-time snapshot).
- VERIFICATION.md karda section (exit 1, `karda syntax line 1, column 1-line 1,
  column 1: unexpected character`) — reproduced exactly by my own run (below). Not
  fabricated.
- `LIMITATIONS.md` karda section lists eleven gap/deviation entries plus three
  reviewer-facing uncertainties; each checked against source and surface — accurate,
  and the uncertainties honestly flag the judgment calls (incl. the rung-(a)
  alternative a reviewer could prefer, with its false-accept cost).
- The artifact claims to enforce nothing (reject-all) and says so; no fidelity
  overstatement is possible on that posture, and the strict-stronger net relation is
  correctly stated.

### 5. License/provenance (blocking) — pass

- A1 header complete (artifact `:1-12`): unit-id, corpus-row CC-0147, repo, pin
  `dbafa0ffdc1b…`, source path, source-sha256, license Apache-2.0, purpose spending,
  base-commit `2c2700dcc…`, date 2026-09-27, lane, reviewer. SOURCE.md mirrors all
  fields (`SOURCE.md:3-12`).
- Apache-2.0 is permissive — no GPL/AGPL hygiene issue (A8).
- Reviewer field reads `queued (a senior review is pending; you never self-accept)`
  (artifact `:12`) — this is the artifact's first review round, so `queued` is the
  correct value per the campaign rule (queued-plus-reviewer-id only on artifacts
  already through an earlier round); identical to the accepted CU-138/CU-148/CU-154
  convention.
- Artifact and source sha256 both verified by me (below).

### 6. Parse evidence (blocking) — pass

- VERIFICATION.md (`:30-35`) records command shape, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic line.
- Reproduced by me (below): exit 1, identical diagnostic. The locked fixture itself
  fails identically under the same binary, proving the rejection is the pre-lock route
  (as the style guide's Verification note records for 2026-09-22), not an artifact
  defect — A6 evidence, not a finding.

### A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses is
authority-sanctioned (fixture + KRD-02/03/04/05/11/12/17; module-import form
fixture:2), and the parse failure is reproduced and logged (VERIFICATION.md + this
review's runs). Per the verdict law, ACCEPT records as `accepted-pending-route`.

## Non-blocking notes

1. `PrismDatumV1` (like the fixture's own `VestingDatumV1`) has no in-repo module file;
   the asserted `constrType[0; `holder`authority!(PlutusV3.PubKeyHash;
   PlutusV3.PubKeyHash)]` content is unverifiable at this base commit. This is the
   established campaign convention (55 artifacts, accepted precedents CU-148/CU-138)
   and the datum is policy-inert here (body reads no field), so it does not affect the
   verdict — but a future route that resolves modules should re-check the declared
   shape at the wave integration gate.
2. LIMITATIONS' "26 sibling artifacts" count is today 55 — the claim's substance
   (convention established) is more than supported; the number was a snapshot, not a
   misstatement.
3. The karda section's rung-(a) alternative (holder gate) was considered and correctly
   rejected: it would admit authority-refused revokes — the recorded reasoning
   (artifact `:53-61`, LIMITATIONS karda uncertainty (1)) is sound.

## Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <corpus-source>StateMachine.hs` →
   `56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523` (matches ask and
   artifact `:6` / SOURCE.md `:9`); source read in full (119 lines).
2. `shasum -a 256 <artifact>.karda` →
   `65325376ba107d9ff80430855e6f82f79ef6f043d6853c09e0897f954162ae5c` (matches ask).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.karda`
   → stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
   `exit=1` (matches VERIFICATION.md `:32-35`).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, `exit=1` (route rejects the locked surface itself).
5. `grep -n '%' <artifact>` → no matches; `LC_ALL=C grep -n '[^ -~\t]' <artifact>` →
   no matches (no percent comments, ASCII only).
6. `find … -name "*DatumV1*" -not -path "*/_build/*" -not -path "*/.git/*"` → empty;
   `grep -l "imports:\`PlutusV3\`.*DatumV1;" examples/corpus-idiomatic/…/*/*.karda |
   wc -l` → 55.
7. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`; grep
   confirmed `exportValidator` ×5, `constrType` ×4, the `spendingValidator:{[datumType;
   userFunc]}` adapter form, and the "remain open decisions outside the locked FC01"
   constant-literal open decision.
8. Read in full: rubric, style guide `sections/karda.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`, artifact, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, CU-138 karda, CU-148 karda; read Credential.hs
   `:30-75`, CU-154 karda head/tail; verdict line of
   `reviews/w2-r2/CU-138-plutus-apps-use-case-escrow-karda/REVIEW.md`.
9. Git: read-only only (`ls`, `grep`, `find`, `shasum`, `sed -n` on corpus file); no
   branch switch, no add/commit, no writes outside this dossier.

## What I did NOT check

- CU-135 karda (cited alongside CU-138 as no-redeemer precedent) — not read this
  session; the operative precedent CU-138 was verified instead, and the no-redeemer
  fact is independently established by the fixture's `[tx;datum]` policy signature and
  KRD-15(4).
- The installed module set itself — no route can resolve `PrismDatumV1` at this base
  (the route rejects the locked surface at line 1, column 1); I verified the
  convention's attestation, not an actual module resolution (non-blocking note 1).
- No dune/make builds (forbidden by the ask); the karda binary used was the
  pre-existing `_build/install/default/bin/karda` snapshot — it existed and executed.
- The unit's four sibling-language artifacts (.cabol/.pascard/.abas/.clog) and the
  cabol/pascard/adabasic/cardalog sections of the companions — out of scope for this
  karda review; their VERIFICATION.md entries were not re-run.
- SOURCE.md's controller-level "120/120 provenance_ok" claim — controller ledger
  data, not independently verifiable here; this unit's provenance was verified
  directly instead (checks 1-2).
- The translator's self-report — not requested, not reconstructed (bias control,
  plan §9); SOURCE.md/LIMITATIONS.md claims were audited against reality, not
  credited as proof.
- Semantic execution of the artifact (no UPLC execution; none is possible for a
  locked-surface artifact at this base commit).
