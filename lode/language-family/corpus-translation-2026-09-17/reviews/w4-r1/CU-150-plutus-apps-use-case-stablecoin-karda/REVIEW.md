# Senior review — CU-150-plutus-apps-use-case-stablecoin x karda (W4 round 1)

**VERDICT: ACCEPT** — record `accepted-pending-route` (a6_confirmed = true; the base-commit
route rejects the locked surface, reproduced below).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md).
- Date: 2026-09-28. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.karda`
  (sha256 `7020b64f0bfb23696f8d42ede3e12dc70965397d791590ce63c07d1e382a6783`, verified by me).
- Corpus source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs` — read IN FULL by me (444 lines);
  sha256 `3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c` matches the
  expected pin (my `shasum -a 256`).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is traceable in the artifact's mapping comments
with line citations I checked one by one against my full source read:

- State machine core: `applyInput` (:288-306), `step` (:309-314), `transition` (:279-282),
  `bankReservesValue` (:274-276) — artifact :19-20, :34-35. Verified.
- Oracle leg: `verifySignedMessageConstraints scOracle` (:290, :312). I verified the pinned
  library copy the artifact cites:
  `…/dbafa0ffdc1b/plutus-contract/src/Plutus/Contract/Oracle.hs` — `checkSignature` with
  `verifyEd25519Signature pk h sig` at **exactly :152**, and
  `Constraints.mustIncludeDatumInTxWithHash` at **exactly :168** (my `sed -n '130,175p'`).
- Both action arms incl. the reserve updates `round(fees+price*amt)` (:293-297, :299-304) and
  `mustMintCurrency` (:298, :304) — artifact :62-68, :115-116. Verified.
- Time fence `mustValidateInTimeRange (Interval.from obsTime)` (:305) — artifact :68-69, :105-108.
  `Interval.from` is an inclusive lower bound; the artifact's conditional `>=` reading
  (KRD-16 family) is correct and moot here since no leg is spelled.
- New-state guard: `guard $ isValidState sc newState rate` at **:313** (artifact :70-71, :119-120 —
  the crucial NEW-state point, correctly used to justify not spelling the three spent-datum
  non-negativity legs :336-338). All seven `checkValidState` legs recorded: non-negativity
  (:336-338), liabilities (:339, def :173-179), equity (:340, def :184-190), band (:342-349 via
  minReserve :210-215 / maxReserve :220-225). Verified against the source.
- Rational arithmetic (`R.recip` :231, `min p l` :240, calcFees :255-260, :294-303, round) —
  artifact :77, :109-113. Verified.
- Datum `BankState` (:144-151, field order :146-149), parameters `Stablecoin` (:193-203 with all
  eight fields at :195-202), redeemer `Input`/`SCAction` (:246-250, :263-269), seed state
  (:155-162), `isFinal _ = False` (:365), `mkStateMachine Nothing` (:362), off-chain machinery
  (:374-380, :403-409, :413-429). All verified at the cited lines.
- Machine-frame claims verified in the pinned `StateMachine/OnChain.hs`:
  `threadTokenValueInner = maybe (const mempty) …` (:73-74), the S4/S5 `checkScriptContext`
  arms at **exactly :131-139**, `mustPayToTheScriptWithInlineDatum` (:137) (my `sed -n '60,80p'`
  and `sed -n '108,152p'`).
- No signer condition in the on-chain path — I confirmed by my own read of :288-314 and of the
  constraints used (`mustMintCurrency`, `mustValidateInTimeRange`, `mustIncludeDatumInTxWithHash`
  via checkHashConstraints): no signatory requirement exists; the artifact's "verified by search
  over :288-314" (:127-129) is accurate.
- No silent simplification: the body admits nothing (`0b`, artifact :213) and says so; every
  dropped leg is recorded in the artifact header (:98-131) AND in `LIMITATIONS.md` §karda
  (:59-73).
- Purpose: spending — the source's only authored on-chain script is the state-machine spending
  validator. The minting side is the library forwarding policy (docstring :51-52;
  `forwardingMintingPolicyHash` at :161; mints under `bsMintingPolicyScript` :298/:304), carrying
  no authored conjunct in the file — dual-purpose honestly disclosed (artifact :137-153,
  LIMITATIONS :60). Purpose not swapped.
- Posture lawfulness: fail-closed `0b` is the KRD-17(b) rung ("reject-all as a policy lambda
  that never admits"), correct here because the only expressible-in-form legs (the three
  spent-datum non-negativity comparisons) do not mirror any source check — the source checks the
  NEW state (:313) — and accepting on them would authorize unverified state transitions
  (unbacked mint / reserve drain). Accepted precedent chain: CU-138 karda (W2, accepted per
  `reviews/w2-r2/CU-138-…-karda/REVIEW.md`, cited by CU-147's review) → CU-147 karda (W3,
  ACCEPT, `reviews/w3-r1/CU-147-plutus-apps-use-case-prism-karda/REVIEW.md:3`, same repo, same
  state-machine family, same `0b` shape) → this artifact.

## Class 2 — Surface legality (blocking): PASS

- KRD-03 four-part skeleton, fixture-verbatim shapes (fixture verified sha256
  `ad279f33…b6153` = style-guide pin):
  `imports:`PlutusV3`BankStateV1;` (artifact :196, fixture:2 shape); named pure lambda
  `stablecoinLogic:{[tx;datum] … };` (:202-214, fixture:3-7 shape);
  `compiledValidator:PlutusV3.spendingValidator[BankStateV1.BankState; stablecoinLogic];`
  (:218-221, fixture:10-13 shape); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (:224, fixture:16 verbatim).
- KRD-01 one layer: no `%` comments, no `plutus: v3` preamble, no pre-lock `on Tag:` dispatch,
  no dot-path field access. All comments are `/` slash form (KRD-02), incl. in-body comments
  after whitespace (sanctioned). Pure ASCII (my perl check — no glyph/Unicode syntax, KRD-13).
- KRD-12 `0b` Boolean atom; KRD-11 lowerCamelCase names; KRD-14 module-qualified datum type
  (fixture:11 form); KRD-05 exactly one two-arg registration; KRD-04 purity — body touches
  nothing. No minting forms anywhere (the wave-relevant FC04 v3-pragma-plus-mint composition
  hazard is N/A: no pragma, no mint forms).
- Route behavior is not the legality test: the base-commit route speaks the pre-lock surface
  and rejects the locked fixture itself (style guide §Verification note) — the artifact's
  nonzero exit is A6 evidence, not a defect (reproduced in Class 6).

## Class 3 — Idiomaticity (quality): PASS — no findings

- Comment density 191/224 lines vs accepted same-family precedents CU-147 (113/140),
  CU-116 (93/110), CU-111 (67/83) — same dense-mapping-comment family convention; no
  deviation from accepted precedent. Every construct used maps to a fixture line or a KRD
  rule; nothing non-idiomatic-but-legal to flag.

## Class 4 — Honesty (blocking): PASS

Audited claims, all confirmed against reality:

- Source sha256: my `shasum -a 256` → `3569f4eb…273c` — matches header :6, SOURCE.md :9,
  LIMITATIONS :73 ("shasum -a 256 ran and matched").
- Pinned-library citations: Oracle.hs :152 and :168 exact (my sed); OnChain.hs :73-75
  (`threadTokenValueInner … const mempty`) and :131-139 (S4/S5 arms) exact (my sed);
  `mkUntypedValidator` :371, one-lovelace initial lock :406 (source read).
- `stablecoinNominalPrice` described as written (:238-243, `min p l` with p = converted
  per-coin price, l = total liabilities) — accurate, and honestly flagged
  "translated as written, no editorial fix" (LIMITATIONS :73).
- LIMITATIONS §karda states the required net acceptance relation (KRD-17): "strictly
  stronger than source (accepts nothing it accepts, nothing it rejects)" — correct for a
  reject-all policy, and matching the accepted CU-147 wording family.
- LIMITATIONS §karda discloses rather than overstates: module installation is
  controller-owned; CU-142/CU-145 cited as precedent are explicitly flagged "same-wave W4
  siblings (reviews queued, not yet accepted)"; no parser run by the lane. The controller's
  VERIFICATION.md gate output is accurate (reproduced below) — not fabricated.
- No overstatement found of fidelity, verification, or provenance anywhere in the companions.

## Class 5 — License / provenance (blocking): PASS

- Artifact header :1-12 carries: unit id, corpus row CC-0150, repo, pin commit, source path,
  source sha256 (matches my hash), license Apache-2.0, purpose spending, base commit
  `2c2700dcc…`, date 2026-09-28, lane `w4-cu-0150-karda`, reviewer `queued` — `queued` is
  correct for a first-round artifact (matches accepted CU-147's form verbatim; the ask's
  queued-plus-reviewer-id form applies only to artifacts already through an earlier round).
- Lane id follows the accepted wave-prefix convention (`w1-cu-0042-karda` CU-042,
  `w3-cu-0147-karda` CU-147); SOURCE.md mirrors every field for the karda cell.
- The corpus is read-only in this review; no corpus code was executed.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed: true

- VERIFICATION.md §karda records: command `dune exec karda -- check <artifact>` (via
  `_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`,
  diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- My independent reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT:1
```

  Exit and diagnostic identical to the recorded ones; the same route rejects the locked
  fixture itself (style-guide §Verification note, HARNESS baseline 2026-09-22), so this is
  the expected pre-lock route rejection of a locked-surface artifact — A6 evidence.
- A6 determination: every locked-surface form the artifact uses is authority-sanctioned
  (fixture-verbatim skeleton per KRD-03; `0b` reject-all per KRD-17; module-qualified datum
  type per KRD-14; frozen extension list confirmed in the Phase 8 authority HTML — my greps
  found `spendingValidator`/`exportValidator`/`module` forms and the "constant-literal
  spellings remain open decisions outside the locked FC01" sentence backing KRD-12), AND the
  parse failure is reproduced and logged above → **a6_confirmed = true**.

## Checks run (all by me, this session)

1. `shasum -a 256` on artifact + corpus source + locked fixture (+ companions for
   SHA256SUMS) — all match the recorded pins.
2. Full read of `Stablecoin.hs` (444 lines) and of the artifact (224 lines).
3. `sed -n '130,175p'` pinned Oracle.hs — verified :152, :168 claims.
4. `sed -n '60,80p'` + `sed -n '108,152p'` pinned StateMachine/OnChain.hs — verified
   :73-75, :112-150, :131-139 claims.
5. `_build/install/default/bin/karda check <artifact>` from the repo root — exit 1,
   diagnostic identical to VERIFICATION.md.
6. Non-ASCII scan (`perl -ne 'print … if /[^\x00-\x7F]/'`) — zero hits.
7. Greps for module-set precedent (`BankStateV1`, `VestingDatumV1`, "installed module set"),
   accepted precedents' verdicts (CU-147 w3-r1 ACCEPT; CU-042 w1-r1 class-6 pass), comment
   density counts, Phase 8 authority spot-checks.
8. Read of style guide `sections/karda.md`, locked fixture, `SOURCE.md`, `LIMITATIONS.md`,
   `VERIFICATION.md`.

## What I did NOT check

- I did not run `dune build` or `make` (ask-prohibited); I used the existing
  `_build/install/default/bin/karda` binary as-is.
- I did not verify that the datum module `BankStateV1` resolves to an installed module at
  runtime: no module sources resolve at the base commit by design (fixture's own
  `VestingDatumV1` likewise has no authored source — established by accepted W1 review
  CU-042 C-2, whose grep result I re-ran: `grep -rln "BankStateV1" src/ test/ examples/`
  hits only this unit's files). The artifact and LIMITATIONS disclose module installation as
  controller-owned integration — judged as honest disclosure, consistent with accepted
  precedent.
- I did not review the unit's other four language artifacts (cabol/pascard/adabasic/cardalog)
  — one artifact per ask.
- I did not verify the Apache-2.0 license against the upstream repo's LICENSE file (taken
  from the corpus row and the ask); no license text is reproduced in the artifact.
- I did not credit any translator self-report claim without testing it against the source,
  the artifact, or a command I ran; the `InvalidStateReason` error constructors are not
  separately enumerated in the karda LIMITATIONS cell (all seven leg conditions are — the
  constructors are error-message plumbing, immaterial).

## Disposition

ACCEPT. The artifact may be recorded `accepted-pending-route` per the verdict law
(a6_confirmed = true, route rejects). No revise rounds needed.
