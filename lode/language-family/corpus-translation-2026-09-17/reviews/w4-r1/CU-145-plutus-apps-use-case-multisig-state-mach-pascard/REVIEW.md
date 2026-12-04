# Senior review (W4 round 1, T-21) — CU-145-plutus-apps-use-case-multisig-state-mach × pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**.

All six rubric classes pass with zero blocking and zero corrective findings. The
controller records plain **accepted (parse clean)** — the route accepts the artifact
(exit 0, reproduced this session, §6), so accepted-pending-route relief is not needed
and not implied, exactly the encoding of the accepted CU-061/CU-144 re-reviews
(`reviews/w1-r2/CU-061-…-pascard/REVIEW.md`, `reviews/w1-r2/CU-144-…-pascard/REVIEW.md`).
Three non-blocking observations (O-1..O-3, §7) are recorded for the controller; none
requires a lane edit.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.pascard`
  (sha256 `dd0085ba90b8274b4e4b89aeb4b0014bc27768ba346215e4917817a684ea7bfd` — verified
  this session, §6 check 1; matches the ask).
- Source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs`, sha256
  `880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85` — verified this
  session against the local corpus copy (§6 check 2), read **in full** (283 lines);
  supporting library `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs`
  read at the cited lines (§6 check 7).
- Corpus row: CC-0145, Multisig wallet, Apache-2.0 (A8 clean — no GPL/AGPL).

## Reviewer identity

Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; campaign
base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1 (campaign
plan T-21). Reviewer is not the author (authoring lane `w4-cu-0145-pascard` per
artifact header :140; this review is an independent spawn).

**Bias control (plan §9):** the translator's self-report was not requested, not read,
and not reconstructed. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated
strictly as claims to audit; none was credited as proof. Every testable
pascard-relevant claim in them was checked against the source bytes, the style
authorities, the review dossiers of cited precedents, and re-run gates (§6); items I
did not check are in §8.

---

## 1. Class 1 — Fidelity (blocking): **PASS**

Every policy-bearing literal, branch, operator and state transition of the source is
either rendered in the artifact or recorded in the header banner / `LIMITATIONS.md`
pascard section with accurate line citations. The transition function
(`MultiSigStateMachine.hs:195-238`) over `MSState` (:95-105) and `Input` (:114-128)
is covered leg by leg:

| Source element | Artifact / record | Verified |
|---|---|---|
| `(Holding, ProposePayment pmt)` guard `isValidProposal` (Value.leq, :164-165,198) | inexpressible (PAS-15(11)/(12)); branch fail-closed on the placeholder (:155-158); liveness loss disclosed (banner :54-61; LIMITATIONS pascard bullet 2) | ✓ read; rung (b) posture matches the CU-061 r1 ruling (below) |
| `(CollectingSignatures, AddSignature pk)` guards `isSignatory pk params && not (containsPk pk pks)` (:205-206) + `mustBeSignedBy pk` (:207) | membership in param set (no surface form), duplicate check (dropped list), redeemer-payload signature (no channel, PAS-13) all recorded; fail-closed (:159-162) | ✓ read |
| `(CollectingSignatures, Cancel)` `mustValidateInTimeRange (ValidityInterval.from deadline)` (:214-221) | rendered `Context.Validity.StartsAtOrAfter(Datum.deadline)` (:163-166) — the accepted CU-136 family mapping for this exact helper; fail-open residual on the dropped substrate disclosed (banner :70-79; LIMITATIONS bullet 9) | ✓ read + library lines verified (§6 check 7) |
| `(CollectingSignatures, Pay)` threshold `proposalAccepted` (:176-179,223) | inexpressible (PAS-15(9)/(10)); fail-closed (:167-168) | ✓ read |
| Pay `mustPayToAddress recipient amount` (:228) | rendered `Context.Tx.ValuePaidToAtLeast(Datum.recipient, Datum.amount)` (:169) — the FC05 idiom; exact-equality coarsening recorded (PAS-12 bars inventing an exact form) | ✓ read |
| Pay time fence `lessThan (deadline - 1)` (:225-227) | exclusive upper bound + arithmetic dropped — no Ends* predicate on this surface; "no Starts* stand-in spelled" (banner :92-98; LIMITATIONS bullet 6) — matches the recorded CU-135/CU-136 gap, which I re-read in both units' LIMITATIONS | ✓ read + library lines verified |
| Pay value math `currentValue - paymentAmount` + `Ada.isZero` Finished/Holding relock (:229,232-234) | dropped, recorded (LIMITATIONS bullet 7) | ✓ read |
| `_ -> Nothing` + generic SM substrate (input-state decode, transition-defined check, continuing-output datum equality, value conservation, `mkStateMachine Nothing` thread token, `isFinal Finished`, :238,242-246) | recorded as the no-input-accessor gap with the CU-087/CU-088 precedent (banner :12-17; LIMITATIONS bullet 9) — I verified both units' pascard LIMITATIONS do record the tx-inputs/outputs accessor gap | ✓ read |
| `Params mspSignatories/mspRequiredSigs` (:87-92) | no surface form; datum relocation declined with reasons (set-typed datum field unevidenced, Phase 8 LD-P2 — I grounded the LD-P2 quote in the authority HTML; FC03 const-set would need fabricated key hashes + invented threshold, A7/PAS-21(3)); PAS-21(3) 56-zero placeholder stands in, header states no real key satisfies it (:49-51,146) | ✓ read; identical to the ACCEPTed CU-144 r2 disposition for the same `Params` |
| Datum `MSState` variant → flattened record `amount/recipient/deadline` in source `Payment` field order (:71-78) | disclosed flattening (PAS-15(3); banner :19-33; LIMITATIONS bullet 8); discriminant / field presence / collected list / `Eq` instances (:82-84,107-112) recorded dropped; every retained field is consumed by an expressible guard | ✓ read |
| Redeemer ABI `ProposePayment, AddSignature, Cancel, Pay` (:114-128, `unstableMakeIsData` :282) | `type MultiSigInput = (ProposePayment, AddSignature, Cancel, Pay);` (:152) — source declaration order preserved, no constructor dropped, case exhaustive (PAS-18, PAS-06); payloads' lack of channel recorded (PAS-13) | ✓ read |
| Dead helpers `proposalExpired`/`valuePreserved`/`valuePaid` (:167-192) | claimed defined-but-unused; I re-ran the grep — every occurrence is definition-internal, none exported (:20-30), none called | ✓ ran (§6 check 5) |
| Off-chain PAB half (:144-149,259-275) | not translated, recorded as host plumbing (PAS-15(14)) | ✓ read |
| Net acceptance relation | "neither weaker nor stronger — mixed per branch": Propose/Add/Pay strictly stronger (reject everything via unsatisfiable placeholder), Cancel weaker by the dropped substrate — I checked each direction against the transition semantics; correct (PAS-19 sentence present) | ✓ reasoned |

No silent simplification found. Purpose preserved: the source validator is a V2
spending state-machine validator (`mkValidator :: Params -> V2.ValidatorType
MultiSigSym`, :248-250; `StateMachine` validators spend); header `purpose: spending`
(:137) and body `purpose spending` (:145) — never swapped (A9).

**Posture concurrence (the lane's flagged uncertainty #2):** applying rung (b)
fail-closed to ProposePayment (whose own demanded evidence is a value comparison)
extends the CU-061 r1 ruling ("rung (c) documented fail-open is barred … accepting an
unthresholded `Sign` authorizes unverified fund extraction … rung (b) fail-closed is
the correct posture", `reviews/w1-r1/CU-061-…-pascard/REVIEW.md` §2 F-2) from
threshold legs to a leg whose bare acceptance would admit unverified consumption of
the machine UTxO with the substrate also dropped. I concur: with the value guard
inexpressible AND the substrate absent, rung (a) collapses to a bare accept, which
the CU-061 bar forbids for exactly this fund-safety reason; the liveness loss is
disclosed in three places. Same for AddSignature and Pay (Pay = the literal CU-061
threshold situation).

## 2. Class 2 — Surface legality (blocking): **PASS**

Form-by-form trace against the two sanctioned registers (style guide
`sections/pascard.md` preamble), the locked fixture, and Phase 8:

- Shell: `program` / `params Context` / `purpose spending` / `const` / `type record`
  / `type enum` / `begin … end.` — **PAS-17(2)** (params-before-purpose, no era
  clause) with the const-before-type order byte-identical to the ACCEPTed CU-061 r2
  artifact (`CU-061-….pascard:96-107`); the const+type composition is also carried by
  accepted/precedent shell-2 artifacts corpus-wide (17 files, §6 check 6).
- Provenance banner `(** … *)` — PAS-02 (FC05/FC06 form).
- `const signatory: PaymentKeyHash = "<56 zeros>";` (:146) — the PAS-21(3) DO form,
  exactly CU-019:40 / CU-144:43 / CU-061:99; literal verified 56 hex chars (§6 check 4).
- `type MultiSigDatum record … end;` (:147-151) — PAS-04 (FC01 claim:3-6); field
  types `Integer`/`PaymentKeyHash` only, the two evidenced types (PAS-15(10)).
- `type MultiSigInput = (…);` (:152) — PAS-04 (FC05:13, FC06:14), PAS-18 order.
- `case Context.Redeemer of` with bare constructor labels, `begin … end` branches
  (:154-172) — PAS-06; punctuation exactly FC05 (`end;` non-final, bare `end` final
  branch, bare `end` case, `end.` program); exhaustive over all four declared
  constructors; no default branch.
- `require Context.Tx.SignedBy(signatory);` — PAS-08 const form (FC02:5).
- `Context.Validity.StartsAtOrAfter(Datum.deadline)` — PAS-10 (FC01-claim:9, FC05:18).
- `Context.Tx.ValuePaidToAtLeast(Datum.recipient, Datum.amount)` — PAS-12 (FC05:19).
- Bare `accept` with no semicolon — PAS-07.
- No reserved-word collisions (CU-061 r1 F-1 class): no field/constructor/identifier
  named `threshold`/`end`/etc.; the parse exiting 0 mechanically confirms.
- Hygiene: exactly one `program` block (§6 check 5), ASCII-only, no tabs, trailing
  newline (§6 check 4).

No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC,
no `reject`, no `if`, no `and/or`, no loops (A7). Route behavior was not used as the
legality test — but the route's exit 0 is consistent with the route-register reading.

## 3. Class 3 — Idiomaticity (quality): **PASS**

The file reads like the canonical FC05 family with the CU-061/CU-144 corpus banner:
PascalCase program name from the unit slug (`PlutusAppsUseCaseMultiSigStateMachine`,
matching the family convention `PlutusAppsUseCaseMultiSig`/`PlutusAppsUseCaseGameStateMachine`),
PascalCase types, lowercase record fields and const, lowercase keywords, two-space
indent, one `require` per line (PAS-14/PAS-07). The enum name `MultiSigInput`
preserves the source's own `Input` type name exactly as the CU-142 sibling preserved
`GameInput`. The datum field selection is policy-driven (each retained field feeds an
expressible guard) rather than a mechanical copy. No non-idiomatic-but-legal
construct found; no rewrite suggestions required.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim audited; none overstated, none fabricated:

- sha256 of artifact and source: recomputed, match (§6 checks 1-2).
- `VERIFICATION.md` pascard entry (exit 0, parsed-clean, diagnostic
  `name: PlutusAppsUseCaseMultiSigStateMachine`): reproduced byte-identically (§6 check 3).
- All ~30 source line citations in the banner and LIMITATIONS checked against the
  file — accurate (including the four `ValidityInterval.hs` library citations
  72-76/98-101/78-82/103-106, §6 check 7).
- "grep-verified" dead-helper claim: re-ran the grep myself — true (§6 check 5).
- **Precedent-status claims** (the CU-061 r1 F-5 failure class) — all accurate this
  time: "accepted CU-061/CU-144" (LIMITATIONS :39) — both are W1 r2 ACCEPT
  (dossiers read, §6 check 8); "the CU-061 round-1 senior-review posture" — the w1-r1
  dossier exists and did pin rung (b) for this situation; "CU-087/CU-088 precedent" —
  both units' pascard LIMITATIONS record the input-accessor gap (re-read); "CU-136
  Refund precedent" — CU-136 renders `StartsAtOrAfter` for this exact helper (re-read);
  "CU-135/CU-136 gap" (upper-bound validity) — recorded in both units' LIMITATIONS
  (re-read); CU-142 is cited as "sibling", never as accepted — correct, it is an
  unreviewed same-wave sibling. This artifact does not repeat the sibling-as-accepted
  pattern.
- LIMITATIONS is complete (A10): every gap in §1's table has an entry; the three
  judgment calls are flagged as lane uncertainties inviting exactly this review
  (containment-vs-emission reading of `mustValidateInTimeRange`; the ProposePayment
  rung-(b) extension; parse expectation). The net-relation sentence is present and
  correct (PAS-19).
- No fake verification data; the controller-assembled provenance is honest about the
  parse-gate law (nonzero exit = evidence for locked-surface artifacts; parsed-clean
  artifacts get A3 judged by sanction, not route acceptance — which is what I did).

## 5. Class 5 — License/provenance (blocking): **PASS**

A1 header block complete (artifact :130-141): unit-id ✓; corpus-row CC-0145 ✓;
source-repo/commit/path ✓ (match the ask and the local corpus tree); source-sha256 ✓
(recomputed); license Apache-2.0 ✓ (corpus row; not GPL/AGPL — A8 clean, no user
ruling needed); purpose spending ✓; base-commit `2c2700dcc…` ✓ (the campaign pin);
date 2026-09-28 ✓ (wave date); lane `w4-cu-0145-pascard` ✓ — unit-based form per
PAS-21(2) as corrected by CU-061 r1 F-4 (`w{wave}-cu-{row}-pascard`, matching the
accepted CU-061/CU-144 headers); reviewer `queued` ✓ — correct for a round-1 artifact
(queued-plus-reviewer-id is only for artifacts already through an earlier round).

## 6. Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact> <corpus source>` → `dd0085ba…eabfd` /
   `880bd40f…76b85` — both match the ask.
2. Read the corpus source **in full** (283 lines) — transition legs, helpers, datum,
   params, off-chain half, export list all read directly.
3. Parse gate, exactly as the ask names it:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.pascard`
   → stdout `name: PlutusAppsUseCaseMultiSigStateMachine` / `params: [Context]` /
   `body: [case]`, **exit 0** — matches VERIFICATION.md pascard byte-for-byte on the
   first diagnostic line, exit and mechanical state.
4. Const literal length via awk → 56; `LC_ALL=C grep -n '[^ -~]'` → no matches
   (ASCII-only); `tail -c 1 | od -c` → `\n`; `grep -c $'\t'` → 0.
5. `grep -c "^program "` → 1 (single program block); dead-helper grep re-run on the
   source — all occurrences of the three names are definition-internal, none in the
   export list, none called.
6. Corpus-wide shell-2 scan (17 files with `purpose`+`const`+`type`, no era clause)
   including accepted CU-061 — clause order `const` → `type record` → `type enum`
   matches the accepted precedent; read CU-061, CU-144, CU-142, CU-136 pascard
   artifacts and CU-087/088/135/136 LIMITATIONS for the cited precedent claims.
7. Read `plutus-tx-constraints/…/ValidityInterval.hs` at the cited lines: `from`
   (:72-76, `[a,+∞]`), `toLowerBound` closed (:98-101), `lessThan` (:78-82,
   `[-∞,a)`), `toUpperBound` open (:103-106) — the banner's mathematical readings
   are the library's own.
8. Read review dossiers: `reviews/w1-r1/CU-061-…-pascard/REVIEW.md` (r1 REVISE, F-1
   reserved word, F-2 set-field/rung-(b) ruling, F-5 sibling-as-accepted),
   `reviews/w1-r2/CU-061-…-pascard/REVIEW.md` (ACCEPT, a6 true, parse clean),
   `reviews/w1-r2/CU-144-…-pascard/REVIEW.md` (ACCEPT, placeholder fix applied).
9. Grounded Phase 8 LD-P2 directly in
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   ("Pascal sets remain limited to ordinal element types").

## 7. Non-blocking observations (controller-level, no lane edit required)

- **O-1:** banner :6 cites "MultiSigStateMachine.hs:248-253" for `mkValidator`; the
  block is :248-250 (the range overruns into `typedValidator` :252-257). Cosmetic
  citation overhang; no misstatement of content.
- **O-2:** the Cancel branch's `StartsAtOrAfter` follows the CU-136 emission-side
  reading of `mustValidateInTimeRange`; under the strict containment reading the
  lower-edge relation is still equivalent (tx range ⊆ [d,∞) forces tx lower ≥ d), so
  the spelling is safe under both readings — the lane's uncertainty #1 already
  records the framing question for the controller's family-wide reconciliation.
- **O-3:** `amount: Integer` coarsens `paymentAmount :: Value` and `recipient:
  PaymentKeyHash` coarsens `paymentRecipient :: Address` (nominal coarsenings,
  disclosed in the banner :23-27). Since the Pay branch is fail-closed on the
  placeholder, the coarsened operands never admit a source-forbidden transaction;
  no policy effect today, worth remembering if the placeholder is ever instantiated.

## 8. What I did NOT check

- The unit's four sibling-language artifacts (cabol/adabasic/karda/cardalog) and
  their LIMITATIONS/VERIFICATION entries — out of scope for this pascard review;
  their reviews are separate cells.
- No compiler/backend execution beyond the `pascard parse` gate (the ask names only
  parse; no dune build/make was run, per the ask's prohibition).
- The translator's self-report (not in the repo, not requested, not reconstructed).
- Campaign ledgers (coverage.jsonl/units.jsonl/review-log.jsonl) were not consulted
  for this verdict; precedent statuses were established from the review dossiers
  directly (§6 check 8).
- `TxConstraints.hs:344-345` (the containment-reading cite in LIMITATIONS uncertainty
  #1) — not re-read; the spelling is safe under both readings (O-2), so the
  adjudication is unnecessary for this verdict.
