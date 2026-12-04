# VERDICT: ACCEPT — CU-147-plutus-apps-use-case-prism × adabasic (W3 review round 1)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
  exhausted (fallback law: CLAUDE.md, packet §2). Date 2026-09-27. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.abas`
- **a6_confirmed: true.** Recommended recording per the verdict law: **accepted-pending-route**
  (the route rejects the fixture's own `TARGET PlutusV3` spelling; the failure is reproduced and
  logged — §6). Never weaken the artifact to satisfy the pre-lock route.

## 0. Verdict in one paragraph

The artifact is a faithful expressible-subset translation of the Prism state-machine spending
validator with every gap honestly recorded and direction-explicit. All six rubric classes pass
with zero cell-blocking findings: every authored policy leg of `transition`
(StateMachine.hs:62-77) is traced or fail-closed with recorded justification (ABA-22 rung (b)
on Revoke, rung (a) on Present, both directions stated); every surface form is
fixture/authority-sanctioned with no invented syntax (grep-clean) and no pre-lock mixing; the
layout and idiom are the accepted CU-138 shape almost exactly; the header/records contain no
overstated claim I could falsify; provenance is complete and hash-verified; the mechanical
parse gate reproduces byte-identically. Three non-blocking observations (O-1, O-2, I-1) are
logged below as controller-level/systemic notes under the same doctrine the accepted CU-138
w2-r2 review applied to its O-1/O-2 ("observations, not findings"), none of which touches the
artifact's policy bytes.

## 1. Provenance and hashes (all run this session from `/Users/angerman/Projects/zw3rk/cabol`)

- `shasum -a 256` artifact → `28446ef44ab87688d21d05ac376b9b060a6c31aeac4603436d246f8ba760fc3c`
  = the ask's pin. ✓
- `shasum -a 256` pinned source
  `…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs`
  → `56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523` = the expected corpus
  sha256. ✓ Source read IN FULL (120 lines).
- Sibling `Credential.hs` (same pinned checkout) read :30-75 to audit the cross-file citations;
  pinned repo `LICENSE` head confirms Apache License Version 2.0 (A8 clean, matches the
  Apache-2.0 row/header). ✓

## 2. Class 1 — Fidelity: PASS

Every policy-bearing literal, branch, operator, and state transition of
`StateMachine.hs`:

| Source (verified against my full read) | Artifact | Disposition |
|---|---|---|
| `(Active, PresentCredential) → mustBeSignedBy ucAddress` (:66-68) | `REQUIRE CredentialDatum.HolderAddress IN Ctx.Signers` (.abas:110) | traced; typed membership is the exact `txSignedBy`↔`IN Ctx.Signers` spelling (ABA-15/LD-A3) |
| `State Active currentValue` unchanged output (:69) | not expressible (no output/value access, ABA-08/ABA-20) | recorded: header :56-61 + LIMITATIONS adabasic "weaker on Present"; rung (a) with the alternative rung (b) explicitly offered to the reviewer (LIMITATIONS :43) |
| `(Active, RevokeCredential) → mustBeSignedBy (unCredentialAuthority $ credAuthority …)` (:73) | `REQUIRE CredentialDatum.AuthorityAddress IN Ctx.Signers` (.abas:115) | traced (unwrapped-at-:73 verified; Credential.hs newtype :35-38 is the PaymentPubKeyHash wrapper) |
| `mustMintValue (inv ucToken)` burn (:74) + `State Revoked mempty` (:75) | `REJECT "credential token burn cannot be verified"` (.abas:121) | fail-closed rung (b), recorded (LIMITATIONS adabasic :34, :39): accepting would retire the credential while the token stays live; REQUIRE-then-REJECT arm shape is the accepted CU-136 (:108-114) / CU-042 (:89-90) form |
| catch-all `_ → Nothing` (:77) + IDAction decode (:42-46, :119) | `CASE ELSE REJECT "unsupported redeemer"` (.abas:122-126) | traced |
| `isFinal Revoked` (:84-85) + reject-everything-from-Revoked | no state field (flattened) | recorded honestly as "covered structurally, not enforced" (header :41-50; LIMITATIONS :36) with the structural argument spelled out — sound within the disclosed datum-named trust model since the Revoke arm never accepts |
| lifted `UserCredential` parameter (:87-94, :115) | relocated into datum as {HolderAddress, AuthorityAddress} | ABA-24(3) relocation, disclosed as trust-model change (header :27-39; LIMITATIONS :37) — CU-138/CU-148/CU-154 pattern verified in those artifacts' bytes |
| `ucToken`/`Credential.token` (:55-56, :111; Credential.hs:66-73) | not carried | recorded (LIMITATIONS :38, CU-154 pattern — verified verbatim in CU-154's own header :38 "feed only the gapped retention leg and are not carried") |
| `machineClient`/`mkMachineClient` (:96-113), `makeLift`/`unstableMakeIsData` (:115-119) | not translated | recorded (LIMITATIONS :40) — off-chain/codec plumbing, correct exclusion |

Purpose `spending` preserved (state-machine spend validator; the sibling Credential.hs mint
policy is correctly scoped out — unit path is StateMachine.hs only, and LIMITATIONS :39
records it as context, not rendered policy). Net acceptance relation — weaker on Present,
stronger on Revoke — is stated in the artifact header (:79-84) and per-leg in the LIMITATIONS
adabasic section (:34-35). No silent simplification found.

## 3. Class 2 — Surface legality: PASS

Every form is sanctioned, checked one-by-one against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, read this session) and the Phase 8
authority via the style guide's rule citations:

- `CONTRACT/TARGET PlutusV3/USES <Mod>` (fixture :1-3, ABA-03 — locked spelling, not the
  pre-lock `Cardano.PlutusV3`); `VALIDATOR <Name>` + `SPENDING CONTEXT Ctx` (fixture :5-6,
  ABA-04 — the only sanctioned purpose); `DIM … AS … = Ctx.Datum` (fixture :7, ABA-07);
  `REQUIRE <Local>.<Field> IN Ctx.Signers` (fixture :10, ABA-09/ABA-15 — `Ctx.Signers` is a
  sanctioned projection, ABA-08); `SELECT CASE REDEEMER / CASE / CASE ELSE / END SELECT` with
  explicit totality (LD-A4 supplemental example, ABA-12); `ACCEPT` (fixture :13, ABA-05);
  `REJECT "…"` quoted-message form (LD-A4, ABA-06); `END VALIDATOR/END CONTRACT`
  (fixture :14-15, ABA-01).
- Grep for unsanctioned/pre-lock/sibling syntax (`MATCH`, `WITH`, `TRANSACTION_*`, `CONST`,
  `TYPE`, `FOR EACH`, `WHILE`, `Cardano.`, `IMPORT`, `FUNCTION`, `ELSE REJECT`, `GOTO`) over
  the artifact: **no hits** (grep exit 1). No cross-language leakage; apostrophe comments only
  (ABA-02/ABA-18).
- W3-specific mint-forms hazard: N/A — the artifact contains no mint forms and no pragma
  concept; SPENDING-only shell matches the accepted CU-138 shape.
- A6 determination (rubric §5): (a) every locked-surface form is authority-sanctioned — the
  rejecting line 96 `TARGET PlutusV3` is the fixture's own line-2 spelling, and the rejection
  (`ABAS-E2101` "dotted target name") stems from the pre-lock route's dotted-name demand, not
  from any unsanctioned construct; (b) the parse failure is reproduced and logged (§6).
  **a6_confirmed: true.**

## 4. Class 3 — Idiomaticity: PASS

The artifact reads like the accepted corpus-adabasic house style, and is a near-exact
structural twin of the w2-r2-ACCEPTED CU-138 artifact (I read its bytes and its review):

- `CONTRACT FamilyPlutusAppsPrism` follows `Family<Unit><Phrase>` (ABA-17) and the CU-138
  `FamilyPlutusAppsEscrow` naming; validator `Credential`, local `CredentialDatum`, fields
  `HolderAddress`/`AuthorityAddress` all PascalCase per ABA-17.
- One `REQUIRE` per condition in policy order with rationale comments per leg (ABA-10/ABA-18);
  four-space indents, one statement per line, uppercase keywords; SELECT CASE at body level
  with CASE at +4 and arm bodies at +8 — the CU-138/CU-136 accepted layout.
- `USES IDStateV1` stand-in named for the source's own state data type `IDState` — the CU-135
  method, verified verbatim in CU-135's bytes (`USES AuctionStateV1`, .abas:73,84).
- `CASE ELSE REJECT "unsupported redeemer"` matches the LD-A4 example message and every
  accepted sibling; the inexpressible-leg message ("credential token burn cannot be verified")
  follows the CU-017 one-message-per-inexpressible-leg ladder.

## 5. Class 4 — Honesty: PASS

I audited every claim in SOURCE.md/LIMITATIONS.md (adabasic-relevant) I could test, crediting
none as proof:

- All source line citations in the header and LIMITATIONS verified against my full read
  (:36-40, :42-46, :51-52, :55-56, :62-77, :66-70, :68, :69, :71-76, :73, :74, :75, :77,
  :79-94, :84-85, :87-94, :96-113, :111, :115, :115-119 — all accurate).
- Cross-file claims verified in Credential.hs: mint policy is authority-signature-gated
  (`txSignedBy`, validateMint ~:52-56 + policy :58-63 — the cited :52-63 span holds);
  `Credential.token` builds the one-token value at the policy's own symbol
  (`mpsSymbol (mintingPolicyHash …)` + `singleton`, :66-73 as cited). ✓
- Every expressibility-gap claim matches the ABA-20 table (mint inspection, output/value
  access, in-file type declarations, non-spending purposes — all unsanctioned). ✓
- "Parse route not run per the ask" (LIMITATIONS :41) — consistent with VERIFICATION.md being
  the controller's record; the controller's recorded command/exit/diagnostic is real (§6).
- The lane's uncertainty paragraph (LIMITATIONS :43) explicitly offers the rung-(b)
  alternative for the Present arm rather than hiding it — the opposite of overstatement.
- No overstated fidelity, fake verification datum, or missing limitation identified.

## 6. Class 5 + Class 6 — provenance: PASS; parse evidence: PASS

**Class 5:** header block (.abas:1-12) complete: unit-id, corpus-row CC-0147, source-repo,
pinned commit, source-path, source-sha256 (my hash matches), license Apache-2.0 (pinned
LICENSE verified), purpose spending, base-commit = campaign pin, date 2026-09-27,
lane `w3-cu-0147-adabasic`, reviewer `queued`-headed (see O-1). Lane-id zero-padding matches
the accepted CU-138 `w2-cu-0138-adabasic` spelling already dispositioned systemic/non-blocking
in the w2-r2 review. SOURCE.md fields agree with the header and my hashes.

**Class 6 — my reproduction** (exact command, run from `/Users/angerman/Projects/zw3rk/cabol`,
pre-existing binary, no dune/make invoked):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.abas:96:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1; the diagnostic is **byte-identical** to VERIFICATION.md:28 (verified with `diff`
against the recorded string, not just eyeballed) and matches the ask's recorded mechanical
state `parse-rejected-route-prelock`. VERIFICATION.md records command, exit, state, diagnostic,
date, and the base pin. ✓

## 7. Checks run (all this session; each passed unless stated)

1. `shasum -a 256` artifact → matches ask pin ✓
2. `shasum -a 256` pinned StateMachine.hs → matches expected corpus hash ✓
3. Full read of StateMachine.hs + per-line citation audit ✓
4. Read Credential.hs :30-75 (citation audit) + pinned LICENSE head ✓
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic diffed
   byte-identical to VERIFICATION.md:28 ✓
6. Read locked fixture `family_vesting_claim.abas`; form-by-form sanction audit vs
   adabasic.md ABA-01…ABA-24 ✓
7. `grep -n "MATCH\|WITH \|TRANSACTION_\|CONST \|TYPE \|FOR EACH\|WHILE\|Cardano\.\|IMPORT\|FUNCTION\|ELSE REJECT\|GOTO"` over the artifact → no hits ✓
8. Precedent byte-audits: CU-138 (+ its w2-r2 REVIEW.md), CU-136, CU-139, CU-144, CU-042,
   CU-148, CU-154, CU-135, CU-017 `.abas` ✓
9. Reviewer-field census across all 82 `.abas` artifacts: 77 bare `queued`, 5 parenthetical
   (CU-051/053/149/213 — none with a prior accepted review — plus this one) ✓
10. Read REVIEW-RUBRIC.md and sections/adabasic.md in full ✓

## 8. What I did NOT check

- I did not run `dune`/`make` or build anything (per the ask); the `adabasic` binary was
  pre-existing at `_build/install/default/bin/`.
- I did not execute corpus code and did not write inside the corpus root (read-only).
- I did not verify the controller-level "120/120 provenance_ok" claim (not per-artifact
  testable here) and did not audit the non-adabasic sections of the shared LIMITATIONS.md
  (out of scope for this adabasic cell).
- I did not verify "no schema products resolve at this base" by route (the parse rejects at
  TARGET before module resolution); I judged it by convention consistency with the accepted
  CU-138/CU-135/CU-148/CU-154 stand-in spellings.
- I did not read or touch any campaign ledger (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) per the hard law.
- ABA-21 time-helper pinning: N/A — the artifact contains no time comparison.

## 9. Non-blocking observations (controller-level/systemic; none touches the artifact's bytes)

- **O-1 (header convention, ABA-24(1)):** `.abas:12` reads
  `reviewer: queued (a senior review is pending; you never self-accept)`. The accepted
  campaign spelling — all 77 senior-reviewed artifacts, e.g. CU-138 `.abas:12` — is bare
  `queued`, and this is the artifact's first review round, so `queued` is correct. The value's
  head token IS `queued`, no reviewer identity is asserted, and the parenthetical disclaims
  self-acceptance (the opposite of the ABA-24(1) failure mode); the drift is wave-uniform
  (five same-generation artifacts: CU-051/053/149/213 + this). Dispositioned a systemic
  observation, not a cell finding, per the CU-138 w2-r2 O-1/O-2 doctrine. Recommended
  controller action: normalize to bare `queued` wave-wide when recording (the controller
  overwrites this field at acceptance anyway).
- **O-2 (LIMITATIONS placement, ABA-22):** the adabasic section states both legs' directions
  explicitly (:34 "stronger on Revoke", :35 "weaker on Present") but carries no labeled
  combined net-relation sentence; the combined sentence lives in the artifact header
  (:79-84). CU-138's applied round-1 F-1 placed such a labeled sentence in the LIMITATIONS
  section. Since LIMITATIONS.md is controller-assembled and the reviewed artifact itself
  carries the full paragraph, this is a controller assembly note, not an artifact defect.
  Recommended one-liner when recording: "Net acceptance relation: neither weaker nor
  stronger — weaker on Present (no continuation proof; datum-named holder), stronger on
  Revoke (no revoke accepted)."
- **I-1 (informational, citation precision):** header :29-30 cites
  "credAuthority, Credential.hs:35-38" — that span is the `CredentialAuthority` PaymentPubKeyHash
  newtype; the `credAuthority` *field* sits at Credential.hs:45. The claim it supports (the
  authority is a key-hash newtype, unwrapped at StateMachine.hs:73) is accurate; no action
  required.

## 10. Verdict law application

Classes 1-6 all PASS with zero cell-blocking findings; O-1/O-2/I-1 are observations under the
campaign's accepted systemic-observation doctrine. **Verdict: ACCEPT**; recommended recording
per the ask's verdict law: **accepted-pending-route** (a6_confirmed true; the route rejects
the fixture-sanctioned `TARGET PlutusV3` spelling; the failure is reproduced and logged).
