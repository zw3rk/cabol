# REVIEW — CU-147-plutus-apps-use-case-prism x cabol (W3 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes.
**a6_confirmed: true.** Recommended coverage state: **accepted-pending-route**
(the pre-lock route rejects at the artifact's `01 SCRIPT-CONTEXT USAGE DATA
TAG 0.` line — the same locked form LOCK itself is rejected on; the rejection
is reproduced below and logged in VERIFICATION.md, and every form the artifact
uses is authority-sanctioned — §2). Remaining notes O-1..O-3 are non-blocking
observations; none consumes a revise round.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
direction after the Kimi allowance was exhausted (fourth substitution,
CLAUDE.md; packet §2 fallback law). Review date 2026-09-27; campaign base
commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author
lane (lane `w3-cu-0147-cabol`); no translator self-report was requested,
reconstructed, or consulted (bias control, plan §9) — the unit companions
(SOURCE.md / LIMITATIONS.md, controller-assembled from that self-report) were
audited as claims and none was credited as proof; every credited fact below
was re-derived from the sources or reproduced by command in this session.

Artifact under review (pinned bytes, sha256 re-computed this session, matches
the ask's pin `8c15e342…9b34c7`):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.cabol`
(195 lines). Corpus row CC-0147, Identity / credential, Apache-2.0.

Corpus source of record (read IN FULL this session, sha256 re-computed,
matches `56a0a897…6523`):
`…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs`.
Two sibling files the artifact's records cite were also read in full from the
same pinned repo: `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`
(the state-machine framework validator: S0–S6) and
`plutus-use-cases/src/Plutus/Contracts/Prism/Credential.hs` (the credential
token's mint policy and `token` construction), plus
`plutus-contract/src/Plutus/Contract/StateMachine/ThreadToken.hs`
(`checkThreadToken`).

---

## 1. Fidelity (blocking) — PASS

The source's on-chain policy is the compiled `StateMachine.mkValidator
(credentialStateMachine cd)` (StateMachine.hs:87-94): datum = `IDState`,
redeemer = `IDAction`, with S1 (`smCheck` ≡ True via `mkStateMachine`,
OnChain.hs:94), S2 thread-token check (trivially True — see below), and the
transition table at StateMachine.hs:62-77 driving S3/S4 (final) or S5
(continuing) or S6 (invalid). Every policy-bearing element traces:

| Source element | Evidence | Artifact |
|---|---|---|
| `(Active, PresentCredential)` → `mustBeSignedBy ucAddress` | StateMachine.hs:66-70,68 | `VALIDATE SIGNATURE OF WS-HOLDER-KEY` (artifact:171) |
| Present-leg continuation: machine stays `Active`, same value; S5 forces a continuing output at the script with inline datum + conserved value | StateMachine.hs:69; OnChain.hs:132-139 (`mustPayToTheScriptWithInlineDatum`, `txOwnOutputs`, `traceIfFalse "S5"`) | **gap, recorded** (banner:58-62, LIMITATIONS cabol bullet 1) |
| `(Active, RevokeCredential)` → `mustBeSignedBy (unCredentialAuthority $ credAuthority ucCredential)` | StateMachine.hs:71-73,73 | `VALIDATE SIGNATURE OF WS-AUTHORITY-KEY` (artifact:178) |
| Revoke burn `mustMintValue (inv ucToken)` | StateMachine.hs:74 | **gap, recorded** (banner:63-70, LIMITATIONS bullet 2) |
| Final state `Revoked` with `stateValue=mempty`; S3 `isZero` | StateMachine.hs:75; OnChain.hs:129-131; isFinal StateMachine.hs:83-85 | S3 subsumed: transition itself returns `mempty` (always zero — no behavioural content); the artifact's Revoked arm rejects all actions exactly as the source's `_ → Nothing → S6` requires (artifact:183-186). Recording verified accurate. |
| `_ → Nothing` (every other (state, action) pair) → S6 reject | StateMachine.hs:77; OnChain.hs:140 | `WHEN OTHER` rejects at both dispatch levels (artifact:179-181, 187-188) |
| No thread token (`mkStateMachine Nothing`) → S2 vacuous, no thread-token continuity | StateMachine.hs:83; **verified**: ThreadToken.hs `checkThreadToken Nothing _ _ _ = True` | Banner:36-37 records "no thread-token continuity to express" — correct, nothing missing |
| Datum is the raw `IDState` enum (not a `State` wrapper) | **verified**: OnChain.hs:98-100 `type instance DatumType (StateMachine s i) = s` | Artifact dispatches the OPTIONAL datum at Constr 0/1 (artifact:159-189) — correct level; the lane's flagged datum-encoding uncertainty (LIMITATIONS) is resolved by the source in the direction the artifact took |
| Constructor numbering Active=0/Revoked=1, PresentCredential=0/RevokeCredential=1 | `unstableMakeIsData ''IDState` / `''IDAction`, StateMachine.hs:118-119 (declaration order) | artifact:31-33, 138-139 — correct; LIMITATIONS honestly notes it is "reasoned from source, not re-derived by any tool" |
| Missing datum fails the typed-validator wrapper | V2 `mkUntypedValidator` decode path | `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (artifact:191-192) — faithful direction |
| Non-spending invocation | `mkUntypedValidator @ScriptContextV2` wrapping (StateMachine.hs:93) | rejects at the `TAG 1` SPENDING-INFO boundary (artifact:142; banner:93-94, LD-C3) |
| Off-chain `machineClient`/`mkMachineClient` (96-113), `makeLift` (115-117) | — | out of scope, recorded (LIMITATIONS last cabol bullet) |

Parameter fidelity: `UserCredential{ucAddress, ucCredential, ucToken}`
(StateMachine.hs:49-60) compiled in via `liftCode/applyCode` (StateMachine.hs:91).
The two fields with on-chain use (`ucAddress`, `credAuthority`→key hash) are
declared as `WS-HOLDER-KEY`/`WS-AUTHORITY-KEY` `PIC X(28) VALUE SPACES`
placeholders (artifact:112-114) — the CBL-30(3) disclosed spelling;
`credName`/`ucToken` feed only the gapped burn leg and are recorded in the
banner rather than declared (artifact:63-70) — see O-2.

Net acceptance relation (CBL-28): banner:86-94 states a **strict superset**
(both live arms weaker: signature gates hold, continuity/burn unexpressed) —
I re-derived this and it is correct: every source-accepted transaction passes
the artifact (its requirements — Just datum, Active state, known action,
signature — are all source requirements too), and the artifact additionally
accepts transactions lacking the continuing output / the burn. Missing datum,
Revoked state, unknown action, unknown state shape reject exactly as the
source. Non-spending purposes reject. No silent simplification found.

No purpose swap: the source file is the state-machine spending validator;
the sibling mint policy (`Credential.hs`) is a different file outside the
unit's pinned path, and the artifact does not attempt to render it (recorded,
banner:66-68 context). Purpose `spending` is correct.

## 2. Surface legality (blocking) — PASS

Judged by sanction, not route acceptance (rubric §2.2). Every construct in
the artifact:

- **Locked LINKAGE layout** (artifact:118-150) is form-for-form LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol:10-43`: `01
  SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with the
  identical 16 positional slots (FILLER + `*>` tail comments, CBL-09/CBL-23),
  `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (LOCK:20-22),
  `02 REDEEMER USAGE DATA.` (LOCK:31), `02 SPENDING-INFO USAGE DATA TAG 1.` +
  `03 SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.` + `04 TX-INDEX USAGE INTEGER.` (LOCK:34-37). Phase 8 LD-C3
  verified in the authority this session: "One inline, tagged LINKAGE record
  with ordered positional fields" (PHASE8-DESIGN-ACTIONS.html, LD-C3 row).
- **`03 CREDENTIAL-STATE USAGE DATA OPTIONAL.`** (untagged OPTIONAL) —
  accepted precedents: CU-017:109 and CU-019:100 (pilot ACCEPT), CU-111:138
  (W1 r1/r2), CU-135:218 and CU-149:272 (W2 r1 ACCEPT, same
  plutus-apps state-machine family).
- **`EVALUATE MATCHING` on that OPTIONAL item under `IS NOT OMITTED`
  dominance** (artifact:159-160) — LOCK:47 for the guard; CU-149:283-284
  (`IF AUCTION-STATE IS NOT OMITTED` / `EVALUATE MATCHING AUCTION-STATE`,
  W2 ACCEPT) is the identical composition.
- **Nested EVALUATE MATCHING** (state level → redeemer level,
  artifact:160-189) — CU-149:284-320 and CU-135:230-257 (both W2 ACCEPT,
  three levels deep in CU-135) — the campaign's established state-machine
  dispatch shape; CBL-14/15 (WHEN OTHER required at both levels — present).
- **Empty binds `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()`** for nullary
  constructors — campaign-wide accepted usage (CU-005, CU-021, CU-037,
  CU-039, CU-047, CU-105, CU-123, CU-135, CU-136, CU-138, CU-139, CU-149,
  CU-204, CU-205, CU-210, CU-212 …); the bind form itself is FC05:69-83.
- **`VALIDATE SIGNATURE OF WS-HOLDER-KEY`** (bare WS form) — CBL-17 FC07:37
  bare form; accepted campaign usage of the WS subject: CU-205:169, CU-210:292,
  CU-212:257-325 (W2 ACCEPT), CU-031:154-160 (W1), CU-024:321,389 (W2).
- **WORKING-STORAGE `PIC X(28) VALUE SPACES` placeholders** (artifact:112-114)
  — the CBL-30(3) DO spelling, CU-084:50 (r2-verified, cited by the rule
  itself); the banner carries the required deferral note (artifact:74-84).
- **Divisions/structure** — four divisions in order + `END CONTRACT
  CU-147-PRISM-CREDENTIAL.` (CBL-01); `COMPILER-TARGET. CARDANO-UPLC-V3.`
  (CBL-05, artifact:103-105); `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` +
  named verb-noun paragraph `VALIDATE-CREDENTIAL.` (CBL-06/CBL-20, LOCK:45-46
  form); no `SCRIPT-PURPOSE.` on the tagged LINKAGE with `* purpose:
  spending` in the banner instead (CBL-04 locked-surface clause, artifact:8).
- **Column discipline (CBL-02)** — verified mechanically: an awk sweep of all
  195 lines gives col-7 `*` comments (130 lines at 6 spaces), Area-A entries
  at col 8 (15 lines), all code sentences/continuations at col ≥ 12; running
  the identical sweep on LOCK yields the same class of layout, i.e. the
  artifact's indentation conventions are LOCK's.
- **No invented syntax, no cross-language leakage, no `COPY`/pseudo-import/
  embedded UPLC** (CBL-24, A7) — read line-by-line; every token appears in
  LOCK, FC00–FC07, or the accepted corpus artifacts cited above.
- **W3 minting-route caveat: N/A** — this is a spending artifact; it contains
  no FC04 mint forms (`Context.Tx.MintsExactlyOne` / `AuthoritySpent`), no
  `MINTING-POLICY-OF`, no v3-pragma composition.

## 3. Idiomaticity (quality) — PASS (notes O-1..O-3)

Reads like the accepted state-machine family artifacts (CU-135/CU-149 banner
style: source policy map with line pins, per-arm policy comments, CBL-26/28/30
citations, flagged compositions). Four distinct REJECT reason literals
(CBL-07); every accepted path ends in ACCEPT with no silent no-op branches;
`WS-` scratch prefix (CBL-21); `PIC X(28)` key hashes (CBL-22); `*>` inline
tails annotating the gapped slots (CBL-23). Non-blocking observations:

- **O-1 (cosmetic).** `AUTHOR. "W3-CU-147-CABOL."` (artifact:15) is
  unpadded while the lane field and the same-wave convention are zero-padded
  (`* lane: w3-cu-0147-cabol`, artifact:11; CU-013 writes
  `AUTHOR. "W3-CU-0013-CABOL".`). The A1-carrying comment banner is
  consistent, so this is a string-literal variance only.
- **O-2 (citation precision).** Banner:70 cites "(CU-013 unused-parameter
  precedent)". CU-013's records support only a loose reading — its cabol
  LIMITATIONS entry is about a source lambda parameter "never read" being
  folded (CU-013 LIMITATIONS.md:20, "datum_opt param never read, :41 …
  folded"), not a labelled validator-parameter convention, and CU-013 is a
  same-round W3 cell, not accepted precedent. The practice itself is sound
  under CBL-26 + CBL-30(3) (recorded gap; fabricating `VALUE SPACES`
  placeholders for fields with no procedure use would be worse), and it is
  disclosed in both banner and LIMITATIONS — so this is a citation nit, not a
  deviation from accepted precedent.
- **O-3 (citation precision).** Banner:29 cites "Credential.hs 39-56" for
  `ucToken` = exactly 1 token under the authority's own minting policy. The
  claim is substantively correct (`token = tokens credential 1`;
  `sym = Value.mpsSymbol (mintingPolicyHash $ policy credAuthority)` —
  Credential.hs:59-73) but the construction actually lives at 66-73 (the
  pascard section of the same unit's LIMITATIONS cites that range
  correctly).

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (cabol sections) was
audited; none overstated, none fabricated:

- OnChain.hs citations 98-100 (DatumType = s), 127-139 (S5 continuing output
  + inline datum + value), 129-131 (S3 final zero-value) — all verified
  against the pinned framework file (found at
  `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`; the Prism
  directory itself contains no OnChain.hs — the citations are to the
  framework's, which is the right file for `mkStateMachine`/`mkValidator`
  semantics).
- StateMachine.hs citations 36-38, 42-46, 49-60, 62-77, 68, 73, 74, 77,
  83-85, 91, 118-119 — all verified line-accurate.
- "the machine carries no thread token (mkStateMachine Nothing, 83)" —
  verified, plus ThreadToken.hs `checkThreadToken Nothing _ _ _ = True`
  (S2 vacuous).
- "The final-state zero-value check (S3) is subsumed" — verified sound:
  transition returns `stateValue=mempty` (StateMachine.hs:75), so S3 holds
  tautologically in the source; nothing behavioural is dropped.
- Net-acceptance sentence (CBL-28 mandatory) present and correct (see §1).
- Lane uncertainties honestly flagged (datum-encoding assumption — resolvable
  and resolved correctly; OPTIONAL-without-TAG and WS-placeholder signature
  compositions; constructor numbering reasoned not tool-derived) and "No
  parser/build checks were run per the ask" is stated — the parse evidence
  lives in the controller's VERIFICATION.md and is genuine (§6).
- SOURCE.md's campaign-scoped "(120/120 provenance_ok)" was not treated as
  proof; this unit's provenance was re-verified independently here (§5).
- No missing limitation found: working the source myself, the only
  inexpressible legs are exactly the recorded ones (S5 continuity, S4 burn
  via mustMintValue, cross-script policy id), plus the recorded out-of-scope
  items (off-chain clients, sibling mint policy).

## 5. License / provenance (blocking) — PASS

- Artifact header (artifact:1-12) carries all A1 fields: unit-id, corpus-row
  CC-0147, source-repo, source-commit, source-path, source-sha256, license
  Apache-2.0, purpose spending, base-commit, date 2026-09-27, lane
  `w3-cu-0147-cabol`, reviewer `queued` — the correct value for a
  first-round artifact (never self-filled; CBL-30(1)).
- `shasum -a 256` recomputed this session: artifact
  `8c15e34225b331d8a8dff89da35ca82f80797967ff9fea29afa63f54859b34c7` (matches
  pin), source `56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523`
  (matches pin) at the pinned path under
  `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/`.
- License verified against the repo: `LICENSE` is Apache License Version 2.0
  (2004) — permissive, no GPL/AGPL hygiene issue (A8).
- Lane id matches the W3 convention (`w3-cu-0013-cabol`, `w3-cu-0014-cabol`
  same wave; `w2-cu-135-cabol` etc. accepted waves).

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records the mechanical gate: command, exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic at `118:36`.
Reproduced by me this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.cabol
examples/.../CU-147-plutus-apps-use-case-prism.cabol:118:36: examples/.../CU-147-plutus-apps-use-case-prism.cabol:118:36: Syntax error
 118 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT: 1
```

Exit 1 matches; the first diagnostic line matches VERIFICATION.md's recorded
line (which truncates the repeated path at display width but carries the same
`…cabol:118:36:` position and prefix). The rejection is on the locked
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form — the identical rejection LOCK
itself receives on the pre-lock route (`10:36`, style-guide A6 caveat,
re-verified there 2026-09-22). This is A6 evidence, not a defect.

**A6 determination:** a6_confirmed = **true** — (a) every locked-surface form
the artifact uses is authority-sanctioned (LOCK / Phase 8 LD-C3 / style guide
CBL-04/05/06/07/09/12/13/14/15/17/21/22/23/30(3) / accepted precedents
CU-017, CU-019, CU-111, CU-135, CU-149, CU-205, CU-210, CU-212, CU-084 — §2),
and (b) the parse failure is reproduced (above) and logged in VERIFICATION.md.

## Checks run this session

1. `shasum -a 256` — artifact, source of record, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, LOCK, style guide, Phase 8 HTML (all recorded in
   SHA256SUMS; LOCK and the HTML match the style guide's pins).
2. Read in full: the artifact, StateMachine.hs, OnChain.hs (framework),
   Credential.hs, ThreadToken.hs (`checkThreadToken`), the rubric, the style
   guide, LOCK; targeted reads of CU-013/CU-014/CU-035/CU-084/CU-011/CU-135/
   CU-136/CU-138/CU-149/CU-154/CU-205 artifacts and CU-013 LIMITATIONS; W2
   verdict headers for CU-135/CU-149 cabol (both ACCEPT).
3. `_build/install/default/bin/cabol parse <artifact>` — exit 1, diagnostic
   118:36 (§6). No dune/make builds were run (ask forbids); the prebuilt
   binary was present and current enough to reproduce the recorded gate.
4. Column-discipline awk sweep over the artifact with LOCK as control.
5. Corpus-tree searches: `OnChain.hs` location; `WHEN CONSTR n ()`,
   `USAGE DATA OPTIONAL` (tagged vs untagged), `VALIDATE SIGNATURE OF WS-`
   precedent censuses across `examples/corpus-idiomatic/cardano-2026-08-29/`.

## What I did NOT check

- Did not run dune/make or any build (ask forbids); the parse binary was used
  as found — if it were stale relative to the base commit, the reproduced
  diagnostic (identical to the recorded one and to LOCK's canonical A6
  rejection) leaves no ambiguity about the gate's outcome.
- Did not execute any corpus code, and did not verify the controller's
  campaign-wide "120/120 provenance_ok" census (out of this artifact's scope;
  this unit's provenance was independently verified instead).
- Did not evaluate the sibling `.pascard/.abas/.karda/.clog` lanes of this
  unit (out of scope for this cabol review) beyond reading their LIMITATIONS
  sections where they bore on shared claims.
- Did not credit any SOURCE.md/LIMITATIONS.md self-report statement as proof;
  each credited statement above was re-derived from source or reproduced.

## Verdict

**ACCEPT** — recommended coverage state **accepted-pending-route**
(a6_confirmed). O-1..O-3 are cosmetic/citation-precision notes for the
controller's awareness; none is a rubric finding and none warrants a revise
round.
