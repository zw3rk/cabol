# REVIEW (W4 round 1) — CU-146-plutus-apps-use-case-ping-pong x pascard

**VERDICT: ACCEPT** (recordable as **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register PAS-17 shell-1 translation
(`program / params Context / type PingPongInput = (Ping, Pong, Stop) / begin … case
Context.Redeemer … end.`) of the plutus-apps PingPong state-machine spending validator,
with the redeemer wire ABI preserved in source order (PAS-18), all three constructors
kept as branches, and every inexpressible policy element (the datum-side state gate,
the SM framework's S5 continuation / S3 final-value checks, the off-chain endpoint
half) recorded in LIMITATIONS.md rather than silently simplified. The posture — three
bare accepts — is the documented fail-open rung (PAS-19(c)) in the accepted CU-084
(pilot) / CU-010 (W4 r1, ACCEPT) precedent line, with the net acceptance relation
(strictly weaker, strict superset) stated accurately. The disclosed controller r1 gate
fix (second enum deleted) is grammar-forced, policy-neutral, and ABI-preserving; the
final bytes audit clean independently of the controller's note.

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
direction (CLAUDE.md); date 2026-09-28 (review executed 2026-09-29 session); campaign
base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W4 review round 1 (plan T-21).

---

## 1. Fidelity (blocking) — PASS

The source's only on-chain component is `mkValidator = SM.mkValidator machine`
(PingPong.hs:102-104), whose entire policy is the `transition` function
(PingPong.hs:88-94) plus the SM framework wrapper. I verified every claim against the
pinned corpus checkout (sha256 8e4dc219… confirmed by my own `shasum -a 256`):

- **State gate** (Pong only from Pinged, Ping only from Ponged, Stop from any state;
  every other combination → Nothing → S6 False, OnChain.hs:140): lives wholly in the
  datum `PingPongState = Pinged | Ponged | Stopped` (PingPong.hs:53), a bare
  three-constructor variant. This surface spells datums only as records with typed
  fields (`PaymentKeyHash`/`Integer` only — PAS-04, PAS-15(3)/(10)); the discriminant
  has no equality form (only `>=` is evidenced — PAS-15(11), the CU-142 same-family
  ruling). Inexpressible and **recorded** (LIMITATIONS.md pascard bullet 1) — not a
  silent simplification. I additionally checked the alternative of an Integer-tag
  datum field: it would invent a wire-shape the source does not carry and still could
  not spell the required equality, so omitting the datum record is the sound, ruling-
  consistent choice.
- **Per-leg constraints**: each valid leg's TxConstraints is `mempty`
  (PingPong.hs:91-93 — verified by reading), so no per-leg literal exists to
  translate; `smCheck` is trivially true (`smCheck = \_ _ _ -> True`, OnChain.hs:94 —
  verified at that exact line) and there is no thread token
  (`SM.mkStateMachine Nothing`, PingPong.hs:98; `checkThreadToken Nothing _ _ _ =
  True`, ThreadToken.hs:99 — verified at that exact line).
- **Continuation checks**: non-final legs demand the preserved state value relocked
  with inline datum (`mustPayToTheScriptWithInlineDatum`, OnChain.hs:137, inside the
  claimed 134-139 window — verified); inexpressible (PAS-12, PAS-15(12)), recorded
  (bullet 3). The S3 final zero-value claim (OnChain.hs:130) is satisfied by
  construction — PingPong.hs:91 sets `stateValue=mempty` and `isFinal Stopped=True`
  — verified; nothing twisted.
- **Redeemer ABI**: `type PingPongInput = (Ping, Pong, Stop)` preserves source
  declaration order (PingPong.hs:62) → Constr 0/1/2 (PAS-18); all three constructors
  kept (PAS-18 dead-branch rule honored trivially — all are live dispatch arms).
- **Off-chain half** (schema :66-72, endpoints/drivers :119-181, 1-/2-lovelace seeds
  :120/:168): untranslated, recorded as host plumbing (PAS-15(14), A7) — the
  campaign's on-chain subject rule, applied identically by all five siblings and by
  the accepted CU-142 sibling.
- **No signer/deadline/validity/mint constraint in the source; none added** —
  verified by my full read of PingPong.hs. **Purpose: spending, not swapped** — the
  source declares no minting policy (unlike its GameStateMachine sibling); header
  records this explicitly.
- **Net acceptance relation**: "strictly weaker — accepts a strict superset; rejects
  nothing the source accepts" (LIMITATIONS bullet 5) — accurate: the artifact's only
  datum-side omissions widen acceptance; the enumerated extra classes (wrong state
  pair, wrong datum, missing continuation) are real extras the source rejects.

## 2. Surface legality (blocking) — PASS

Every form is sanctioned; no invented syntax; no cross-language leakage:

- **PAS-17 shell 1 exactly** (clauseless route register): `program …;` / `params
  Context` / one `type A = (…);` declaration / `begin … end.`; no era clause, no
  `purpose` clause — purpose lives only in the provenance header, exactly as CU-005/
  CU-017 (cited precedents) and the same-wave CU-142/CU-010 artifacts spell it. I
  read CU-142's pascard in full and confirmed it is the same shell.
- **PAS-04** action enum; **PAS-06** case dispatch — exhaustive over all three
  declared actions, bare constructor labels, `begin … end` per branch, punctuation
  byte-identical to the canonical `examples/family/contracts/FC05-vault-claim-cancel/
  pascard/vault.pascard:13-26` (non-final `end;`, final bare `end`, case bare `end`,
  program `end.`); **PAS-07** final bare `accept`, no `reject` (none exists on this
  surface), no `if`/loops/compound conditions. No FC04 minting forms present, so the
  W4 minting-shell hazard is not in play.
- **Phase 8 authority** (PHASE8-DESIGN-ACTIONS.html, read): "PasCard stays
  Pascal-shaped… types live in a Pascal type section… begin/end blocks… keep their
  Pascal roles" — the artifact complies; the authority's locked-register boundary
  (`uses/plutus v3/as`-casts) governs the locked fixture and does not conflict with
  the route register the style guide sanctions (PAS-17 shells 1-4).
- Parses clean on today's route (reproduced, §6) — expected for a pure route-register
  artifact; judged by sanction, not route acceptance, per the ask.

## 3. Idiomaticity (quality) — PASS

- Body is exactly the accepted CU-010 enum+case shape (CU-010 pascard, W4 r1 ACCEPT,
  a6_confirmed true — I read that dossier's verdict header; the LIMITATIONS claim
  "the accepted CU-010 enum+case shape" is therefore accurate). No deviation from an
  accepted precedent without justification.
- Naming per PAS-14: PascalCase program `PlutusAppsUseCasePingPong` derived from the
  unit slug; PascalCase type `PingPongInput` matching the same-family `GameInput`
  convention (CU-142); lowercase keywords. Header block comment in the FC05/FC06
  `(** … *)` campaign form (PAS-02).
- Lane id `w4-cu-0146-pascard` matches the `w{N}-cu-XXXX-pascard` convention I
  verified across W1 (`w1-cu-0001-pascard` …) through W4 (`w4-cu-0142-pascard`).

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited:

- All PingPong.hs line citations exact (53, 62, 88-94, 91-93, 98, 102-104, 120,
  122-146, 148-152, 154-181, 168, 183-186 — checked line-by-line against my full
  read).
- All library citations exact and the files exist in the pinned corpus checkout
  (plutus-contract vendored in the plutus-apps pin): `smCheck` OnChain.hs:94; S3
  :130; `mustPayToTheScriptWithInlineDatum` :137 (within claimed 134-139); S6 :140;
  `checkThreadToken Nothing` ThreadToken.hs:99.
- The one-enum grammar claims are real parser rules, not inventions:
  `src/pascard/surface_resolve.ml:981-985` emits PASC-P5-E016 "case dispatch admits
  exactly one action type declaration" for a second enum (with `related` on the
  first decl's span — matching the quoted diagnostic shape), and
  `surface_resolve.ml:1559-1561` emits PASC-P5-E017 `unknown action constructor %S`
  — the quoted E017 text matches the source verbatim.
- Net-relation statements and the fail-open posture disclosure are accurate and
  conservative.
- **Not independently verifiable**: the pre-fix two-enum draft's exact bytes and its
  gate diagnostics (draft line 88, span 87:6-87:19, E017 at 91:3). The draft is not
  in git history — `git log --follow` shows a single commit (7d4a1a0ee) and the
  working tree is clean, i.e. the fix was folded into the authoring commit. I verified
  instead that the underlying grammar rules exist as quoted, that the three records
  (VERIFICATION.md, LIMITATIONS.md, coverage row `controller_fix`) tell one
  consistent story, and that the final bytes are self-consistent. No evidence of
  fabrication.

**Controller gate fix — independent audit** (final bytes, not the controller's note):
the deletion of the datum-side `PingPongState` enum was grammar-forced (E016 above),
is policy-neutral (the deleted enum was referenced by no branch — the surviving body
dispatches only on `PingPongInput`), and is ABI-preserving (redeemer constructors stay
Ping/Pong/Stop = Constr 0/1/2; the alternative repair — deleting `PingPongInput`
instead — would have rebound the redeemer ABI to Pinged/Ponged/Stopped against the
source `Input`, the PAS-18 DON'T; LIMITATIONS fix-lane note (1) records exactly this).
The header's datum paragraph was rewritten to match post-fix reality and the rewrite
is disclosed (fix-lane note (2)); the "CU-142 sibling shell" phrasing is accurate
(CU-142 is shell 1 — verified) with the body-shape distinction from CU-142 honestly
drawn (note (3)). No finding introduced or masked by the edit that I can detect: the
three case branches are untouched bare accepts, correctly recorded fail-open.

## 5. License/provenance (blocking) — PASS

All 12 A1 header fields present and correct (artifact `.pascard:75-86`): unit-id
CU-146-plutus-apps-use-case-ping-pong; corpus-row CC-0146; source-repo
IntersectMBO/plutus-apps; source-commit dbafa0ffd…; source-path
plutus-use-cases/src/Plutus/Contracts/PingPong.hs; source-sha256 8e4dc219…
(verified by my own shasum); license Apache-2.0 (matches corpus row CC-0146);
purpose spending; base-commit 2c2700dcc… (exists: `git cat-file -t` → commit);
date 2026-09-28; lane w4-cu-0146-pascard; `reviewer: queued` — correct for an
artifact in its first review round. SOURCE.md consistent (pascard section carries the
same purpose and the controller-fix note). Apache-2.0 is not GPL/AGPL; no license
hygiene issue.

## 6. Parse evidence (blocking) — PASS

Reproduced myself from /Users/angerman/Projects/zw3rk/cabol:

```
_build/install/default/bin/pascard parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.pascard
→ name: PlutusAppsUseCasePingPong
  params: [Context]
  body: [case]
  EXIT=0
```

Exit 0, first diagnostic line `name: PlutusAppsUseCasePingPong` — matching
VERIFICATION.md (exit 0, parsed-clean, same diagnostic) byte-for-byte. The coverage
row records the same gate data plus the controller_fix disclosure.

**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(PAS-17 shell 1; PAS-04/06/07 route-register forms; FC05/FC06 canonical shapes; PAS-
18/19 applied per the accepted CU-084/CU-010 precedent line), and the parse result
(clean — route-register artifacts are expected to parse) is reproduced and logged.
The artifact is recordable as accepted outright (not accepted-pending-route: nothing
is rejected by the route).

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact → 6d5697505f2800de61ad23429ff6082b439a8b3fc59ab
   210e2dd1f0c0cdd430 (matches the ask and coverage row); on the corpus source →
   8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f (matches
   expected).
2. Full read of PingPong.hs (187 lines) — every line citation in the records
   checked.
3. `sed`/`grep -n` on the vendored plutus-contract OnChain.hs and ThreadToken.hs in
   the pinned corpus checkout — all cited framework lines verified.
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, diagnostic above.
5. `grep` on `src/pascard/surface_resolve.ml` — E016 (:981-985) and E017
   (:1559-1561) rules verified with exact message text.
6. Read of FC05 vault.pascard, FC00 (via style guide), the locked fixture header,
   CU-142/CU-010/CU-084/CU-089 pascard precedents, the CU-010 W4-r1 REVIEW.md
   verdict, lane-id convention grep across W1-W4, coverage.jsonl CU-146 row,
   Phase 8 authority pascard passages.
7. `git log --follow` + `git status` on the unit — single authoring commit 7d4a1a0ee,
   clean tree; `git cat-file -t` on the base pin.

## What I did NOT check

- Did not build anything (`dune`/`make` forbidden by the ask; not needed — the
  pascard binary was present and fresh enough to reproduce the gate exactly).
- Did not execute or simulate the artifact's on-chain semantics (no corpus code
  execution; no UPLC run) — legality and fidelity were judged by form and source
  reading, per the rubric.
- Could not independently verify the pre-fix draft's bytes/diagnostics (not in git
  history); verified the grammar rules and cross-record consistency instead (§4).
- Did not audit the sibling-language artifacts of this unit (cabol/karda/cardalog/
  adabasic) — out of scope for this per-artifact review.
- Did not verify PlutusTx `unstableMakeIsData` Constr 0/1/2 tag assignment by
  execution; accepted as standard PlutusTx semantics, consistent with PAS-18's own
  statement and every accepted pascard artifact to date.
- Did not treat any controller-assembled claim (SOURCE.md, LIMITATIONS.md,
  VERIFICATION.md, coverage row) as proof — each was audited against the artifact,
  the pinned source, the vendored libraries, or the parser source as above.
