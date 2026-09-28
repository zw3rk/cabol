# REVIEW — CU-147-plutus-apps-use-case-prism × pascard (W3 round 1)

- **verdict:** `ACCEPT`
- **a6_confirmed:** true (all forms authority-sanctioned; artifact parses clean on
  today's route, so there is no rejection to caveat — plain `accepted`, not
  accepted-pending-route)
- **reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2)
- **date:** 2026-09-27 (review session date 2026-09-28)
- **campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **round:** W3 review round 1 (campaign plan T-21)
- **rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (verdict rules re-read this session, :44-53)

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.pascard`
(sha256 `8ef6083e…f2ffc8770`, verified by me — matches the ask).

Source of record: `…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs`,
read in full (120 lines); sha256 verified by me:
`56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523` — matches the ask.

---

## 1. Fidelity (blocking) — PASS

Every policy-bearing element of the pinned source traced in the artifact or
recorded in LIMITATIONS.md:

| Source element | Disposition |
|---|---|
| `(Active, PresentCredential) → mustBeSignedBy ucAddress` (StateMachine.hs:66-70) | Traced: `require Context.Tx.SignedBy(Datum.address);` (.pascard:63) |
| `(Active, RevokeCredential) → mustBeSignedBy (unCredentialAuthority $ credAuthority ucCredential)` (:71-73) | Traced: `require Context.Tx.SignedBy(Datum.authority);` (.pascard:67); CredentialAuthority-newtype flattening disclosed in header (:22-25), verified against Credential.hs:34-38 |
| `mustMintValue (inv ucToken)` burn (:74) | Recorded gap (header :30-39; LIMITATIONS pascard item 3); `inv ucToken` = −1 singleton verified against Credential.hs:66-73 (`token = tokens credential 1`) |
| state/value frames (:69 Active keeps, :75 Revoked empties) + isFinal (:84-85) + catch-all `_ → Nothing` (:77) | Recorded (LIMITATIONS pascard items 2 and 6; header :39-50) |
| Parameter `UserCredential` → datum record | Disclosed relocation per PAS-21.3 (header :20-23; item 1) |
| `ucToken`/`credName` dropped | Recorded (item 5) |
| Redeemer ABI PresentCredential=Constr 0, RevokeCredential=Constr 1 (:42-46, unstableMakeIsData :119) | Preserved in source order (.pascard:59) — PAS-18 |

I additionally verified, from the same pinned commit, that the state-machine
framework really enforces the transition's TxConstraints on-chain — the
artifact's honesty claims about what the source accepts/rejects stand on this:
`plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs:117-139` runs
`checkScriptContext newConstraints ptx` (S4/S5), so "a revoke that does not burn
the credential token passes here, fails in the source" (LIMITATIONS pascard
item 4) is true, and the signature legs are genuine on-chain policy of the
source, not off-chain hints.

Two non-blocking accuracy notes (recorded for the controller; neither triggers a
rubric class):

- **N-1 (record accuracy, conservative direction).** Header (:40) and
  LIMITATIONS pascard item 2 list "thread token" among the dropped source
  structures. The source machine has **no thread token**:
  `credentialStateMachine cd = StateMachine.mkStateMachine Nothing …`
  (StateMachine.hs:83), and in the framework `checkThreadToken Nothing _ _ _ =
  True` (ThreadToken.hs:99) / `threadTokenValueInner Nothing = const mempty`
  (OnChain.hs:74-75). The record overstates the *gap* list, not the fidelity —
  no policy consequence; no class-1 trigger (nothing policy-bearing is missing).
- **N-2 (precision of the net-relation sentence).** LIMITATIONS pascard item 4
  says "faithful on PresentCredential (signature is that transition's only
  constraint, StateMachine.hs:68)". The parenthetical is literally true, but the
  source's on-chain Present policy additionally enforces the framework-added
  continuing-output constraint (`mustPayToTheScriptWithInlineDatum`,
  OnChain.hs:136-139), whose drop is recorded in item 2 ("a flat
  redeemer-dispatched spend policy, not a state machine"). A strict
  whole-acceptance reading would say weaker on both legs; read together the
  record is not misleading and no claim in it is false within its stated scope.

Purpose (A9): preserved — the pinned file is the spending state machine
(`purpose: spending`, .pascard:9); the catalogue row's "Mixed" purpose comes
from the sibling Credential.hs mint policy, which is out of the pinned source
path and is recorded as such (LIMITATIONS pascard item 8 + the lane-uncertainty
purpose-attribution flag). The W3 selection itself notes "CU-147
(StateMachine.hs main; Credential.hs in scope)" (W3-selection.md:217) as a
work-order-time split directive; the unit pinned StateMachine.hs and the
residual is honestly flagged. Dual-purpose recording judged acceptable per the
ask.

## 2. Surface legality (blocking) — PASS

The file is exactly PAS-17 shell 1 (clauseless route register):
`program PlutusAppsUseCasePrism;` / `params Context` / record + enum
declarations / `begin … end.`, no era clause, no `purpose` clause (the purpose
lives in the header comment, .pascard:9). Every form is sanctioned:

- shell + record + enum: PAS-17.1, FC01 `claim.pascard:1-6`, CU-005 `.pascard:37-46` (cited precedent, verified)
- `case Context.Redeemer of` dispatch, bare constructor labels, `begin…end`
  branches, `end;`/bare `end`/bare `end`/`end.` punctuation: PAS-06, FC05
  `vault.pascard:15-26`, FC06 `port.pascard:16-28` — byte-parallel
- `require Context.Tx.SignedBy(Datum.<field>);` + bare `accept`: PAS-07/PAS-08,
  FC01 `claim.pascard:8-10`
- `(** … *)` provenance header: PAS-02 (FC05:1-3 / FC06:1-4 form)
- field types `PaymentKeyHash` only: PAS-04 (evidenced set)

Grep over the whole file for `reject|if |for | and | or |otherwise|when |match|
switch|data |validator|function|procedure|uses |plutus|purpose|module|import|0x`
hits only inside the header comment (lines 1-51); the code body (53-71) is
clean; exactly one `program`. No cross-language leakage, no invented syntax.
W3-specific law satisfied: no FC04 mint forms and no `plutus v3` pragma
anywhere, so the known v3-pragma-plus-mint-forms grammar failure cannot arise.

## 3. Idiomaticity (quality) — PASS (one non-blocking observation)

Reads like the FC05/FC06 canonical dispatch shape; program name derived from the
unit slug in PascalCase (PAS-14); lowercase record fields; enum named after the
source's `IDAction`. **O-1:** the datum record keeps the source parameter name
`UserCredential` where the campaign's dominant convention and the PAS-21(3)
relocation precedents use a `*Datum` suffix (CU-032 `SimpleWalletDatum`, CU-148
`PubKeyDatum`). Non-Datum record names exist in accepted precedent (CU-112, r1
ACCEPT per style guide PAS-16, uses `VestingParams`; also `Registration`,
`Listing`, `PaymentChannel`, `State` in wave artifacts), so this is an
observation, not a revise trigger. No rewrite demanded.

## 4. Honesty (blocking) — PASS

Every testable claim audited:

- VERIFICATION.md pascard block (exit 0 / parsed-clean / diagnostic
  `name: PlutusAppsUseCasePrism`) — reproduced exactly by me this session (see
  §6). Not fabricated.
- "Shell 1 … match the CU-005 r1-ACCEPT artifact" — verified: CU-005 uses the
  identical shell shape and is the PAS-16/PAS-17-cited r1-ACCEPT precedent.
- Credential.hs citations (:35-38 newtype over PaymentPubKeyHash; :52-63
  validateMint; :66-73 token singleton) — verified against the pinned file.
- "no Value or string/byte-array datum field types on this surface
  (PAS-15(10)/(12))" — matches the style guide's evidenced-type set.
- Revoke-leg weakness and Present-leg constraint-faithfulness claims — verified
  against source + framework OnChain.hs (see §1, incl. notes N-1/N-2).
- The one inaccuracy found (N-1, phantom thread token) overstates a gap — the
  conservative direction; it is not an overstated fidelity claim, a missing
  limitation, or fake verification data, so it does not engage the class-4
  REJECT rule.

## 5. License / provenance (blocking) — PASS

Header carries all A1 fields (.pascard:1-13): unit-id, corpus-row CC-0147,
source-repo IntersectMBO/plutus-apps, pin dbafa0ffd…, source-path, source-sha256
(verified by me), license Apache-2.0 (confirmed from the pinned repo's
`LICENSE`, "Apache License … Version 2.0"), purpose spending, base-commit
matching the campaign pin, date 2026-09-27, lane `w3-cu-0147-pascard`
(W3-consistent spelling — all W1/W2/W3 pascard lanes use `wN-cu-NNNN-pascard`,
grep-verified), `reviewer: queued` — correct for a first-round artifact (never
self-filled, PAS-21(1)). Catalogue row CC-0147 matches (name, category
Identity / credential, repo). No GPL/AGPL hygiene issue. SOURCE.md fields agree
with the header and the ask.

## 6. Parse evidence (blocking) — PASS

Command run by me, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.pascard
```

Output: `name: PlutusAppsUseCasePrism` / `params: [Context]` / `body: [case]`,
**exit 0**. First diagnostic line `name: PlutusAppsUseCasePrism` — matches
VERIFICATION.md's recorded mechanical state (parsed-clean) and diagnostic
exactly. A6: every locked-surface form the artifact uses is
authority-sanctioned (§2) and there is no parse failure to reproduce →
**a6_confirmed = true**; since the route accepts, the artifact is plain
`accepted` (not accepted-pending-route).

## Checks run this session

1. `shasum -a 256` on the artifact and the pinned source (both match the ask).
2. Full read of StateMachine.hs (120 lines), the artifact (71 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. `pascard parse` on the artifact — exit 0, diagnostic recorded (§6).
4. Byte-level grep of the artifact for unsanctioned constructs (all hits in the
   header comment only); `grep -c '^program'` = 1.
5. Framework verification from the same pinned commit: OnChain.hs `mkValidator`
   (:117-139), `mkStateMachine` (:85-95), `threadTokenValueInner` (:74-75);
   ThreadToken.hs `checkThreadToken` (:97-100); Credential.hs (:30-75).
6. Catalogue row CC-0147 and W3-selection.md entries for CU-147 (:98, :217);
   repo LICENSE head.
7. Convention surveys (grep across `examples/corpus-idiomatic/**//*.pascard`):
   lane-id spellings; datum-record name suffixes; CU-005 shell; style guide +
   rubric re-read; FC01/FC05/FC06/FC07 examples read; locked fixture read.

## What I did NOT check

- The translator's self-report (not in the repo; not requested — bias control).
  SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims; nothing
  in them was credited as proof.
- The sibling lanes' artifacts in the same unit (.cabol/.abas/.karda/.clog) —
  out of scope for this per-artifact review; their LIMITATIONS sections were
  read only where they bore on the shared source reading.
- The work order for this cell (not provided) — the claim that no shell was
  pinned is unverifiable here; it is immaterial because both shells 1 and 2 are
  sanctioned (PAS-17) and shell 1 is used correctly.
- `units.jsonl`/`catalogue-map.jsonl` (not found under the campaign dir) —
  provenance was instead verified directly against the ask's source-of-record
  fields, the catalogue CSV row, and my own hash of the pinned file.
- No dune build / make was run (per the ask); the prebuilt
  `_build/install/default/bin/pascard` was used as-is and worked.
- Semantic execution of the artifact (no UPLC run) — legality was judged by
  sanction against the two registers per the rubric, not by execution.
