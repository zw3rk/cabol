# REVIEW — CU-028-cardano-foundation-template-price-bet-sc × pascard (W5 round 1)

**VERDICT: ACCEPT**

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (W5 review
  round 1, campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.pascard`
  — sha256 verified `94c420b11629ee94dfe8e2fa5b748869d84656ad9d1daa3c046e59298700a0ea`
  (matches the ask).
- Source of record: `pricebet/fullstack/scalus/PricebetValidator.scala` from
  cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 —
  read in full; sha256 verified `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329`
  at
  `…/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/pricebet/fullstack/scalus/PricebetValidator.scala`
  (matches the ask's expected hash). Corpus code never executed; corpus tree read-only.
- a6_confirmed: **true** (see class 6).

---

## Checks run (all executed in this review, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact> <corpus source>` → both digests match the ask exactly.
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.pascard`
   → output `name: CardanoFoundationTemplatePriceBetSc` / `params: [Context]` /
   `body: [case]`, **exit=0** — reproduces VERIFICATION.md's pascard row (exit 0,
   parsed-clean, first diagnostic `name: CardanoFoundationTemplatePriceBetSc`)
   exactly. No build was needed or run; the existing binary answered.
3. `grep -rno 'Context\.Validity\.[A-Za-z]*' --include='*.pascard'` over the whole
   corpus-idiomatic tree → only `Validity.StartsAfter` (30 uses) and
   `Validity.StartsAtOrAfter` (22 uses). No upper-bound or negated validity
   spelling exists in any pascard artifact — the artifact's claimed new gap is real.
4. `grep -rni 'referenceinput…' --include='*.pascard'` → reference inputs appear
   only inside header comments as recorded gaps (CU-060/CU-028/CU-117/CU-157/CU-052);
   no access form exists — the second claimed new gap is real.
5. `grep -rn 'highest_bidder|end_time|exchange_rate…' --include='*.pascard'` →
   snake_case multiword datum fields are established accepted convention
   (CU-005:41, CU-006:41,43, CU-123:43,45, CU-135:50,52), so `exchange_rate`
   (artifact :145) is idiomatic.
6. Read the vendored helper the header pins —
   `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259`:
   `isEntirelyAfter(time)` is `time < fromTime` (closed from-bound) / `time <= fromTime`
   (open), non-finite → `false`. Every finite arm reduces to effective-lower-bound > t,
   so the STRICT `StartsAfter` spelling (artifact :160) is correct — pin verified verbatim.
7. Read vendored scalus v3 `Contexts.scala:1093-1094`: `isSignedBy(pk)` =
   `signatories.contains(pk)` — membership, so both the source's `isSignedBy`
   (Win :105) and `signatories.exists(_ === owner)` (Timeout :149) render faithfully
   as `Context.Tx.SignedBy(…)` (artifact :155,:159).
8. Read precedent artifacts cited by the header: CU-008 pascard (accepted W2
   same-repo sibling; identical shell-2 shape :151-161, Join fail-closed via the
   56-zero `nobody` const :154,:165, AnnounceWinner rung-(a) strictly-weaker record
   :60-64, isEntirelyBefore upper-bound gap record :88-92), CU-007 pascard (:51-54
   Join fail-closed PAS-19(b) precedent), CU-006 pascard (:31 Option-flattening
   precedent), CU-227 pascard (:24 "no upper-bound Ends* spelling exists in any
   pascard"), CU-019 pascard (:37-44 shell-2 `const owner` 56-zero form), CU-040
   pascard (:56-57 inline-vs-hashed not-expressible record), FC01 claim.pascard
   (declared record + implicit `Datum.` access, the artifact's exact datum pattern),
   FC05/FC06 (case punctuation, `StartsAfter`), locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`.
9. Line-citation audit: every source line range cited in the artifact header
   (:14-17, :30-36, :39-42, :47-53, :54, :62, :65-70, :72-79, :82-85, :88-90,
   :93-99, :103-105, :108, :110, :111-115, :117-126, :128-131, :134-138, :140-145,
   :147-152, :149, :152, :159, :161-164) was checked against the Scala file — all
   correct.
10. Artifact byte hygiene: `file` → "ASCII text"; no non-ASCII, no CRLF.

## The six rubric classes

### 1. Fidelity (blocking) — PASS

- Timeout keeps the expressible subset exactly and in source order: owner
  signature (`Context.Tx.SignedBy(Datum.owner)`, artifact :159 ← source :149) then
  the expiry fence (`Context.Validity.StartsAfter(Datum.deadline)`, artifact :160 ←
  source :152 `validRange.isEntirelyAfter(state.deadline)`), STRICT spelling
  verified against the vendored Scalus helper myself (check 6) and identical to the
  accepted CU-008 pin for the same helper.
- Win keeps its one expressible leg — the player signature (artifact :155 ← source
  :103-105 `isSignedBy(playerPkh)`); the isDefined guard is carried by the typed
  decode under the disclosed flattened ABI. Every dropped leg is recorded in
  LIMITATIONS.md (pascard section, line 22) with the right reasons, and I verified
  the two register-breaking gaps mechanically (checks 3 and 4): the negated
  deadline fence `!isEntirelyAfter` (:108) reduces to F <= deadline, which neither
  `StartsAfter` (F > t) nor `StartsAtOrAfter` (F >= t) can spell and no pascard
  artifact has ever spelled; the oracle evidence chain (:110-145) needs
  reference-input access, credential equality, token inspection, an inline foreign
  datum read, and Rational cross-multiplication — none evidenced on this surface
  (PAS-15(6)/(8)/(11)/(12)).
- Join fails closed (artifact :151 `require Context.Tx.SignedBy(nobody)`), the
  exact accepted CU-007/CU-008 spelling (PAS-19(b)); all seven inexpressible legs
  are enumerated in the header (:57-72) with correct source lines, including the
  correct adjudication that `SignedBy(Datum.player)` would read the spent datum and
  is not a guard for the source's continuing-datum joiner check (:88-90).
- Redeemer ABI preserved: `type PricebetAction = (Join, Win, Timeout)` (artifact
  :147) in source constructor order Join/Win/Timeout (source :39-42), all three
  kept, Win's payload drop recorded (PAS-15(3), PAS-18 satisfied — no drop, no
  reorder). Datum field order owner/player/deadline/exchange_rate preserved
  (artifact :141-146 ← source :30-36). Parameter `PricebetConfig(oracleScriptHash)`
  unmapped with both consumption sites in dropped legs — recorded (LIMITATIONS :25);
  no literal fabricated (the only literal, the 56-zero const, is the PAS-21(3)
  disclosed placeholder, CU-019-identical).
- Net acceptance relations stated per branch and whole-artifact (LIMITATIONS :21-23,
  :28) per PAS-19. No silent simplification found.

### 2. Surface legality (blocking) — PASS

- Shell is PAS-17 shell 2 exactly: `program`/`params Context`/`purpose spending`/
  `const`/`type record`/`type enum`/`begin … end.` — byte-for-byte the accepted
  CU-019/CU-008 arrangement; no era clause, so the FC04-mint-forms composition
  hazard does not apply (no mint forms present at all).
- Every construct is sanctioned: multi-line record (FC01 claim:3-6), bare-label
  action enum (FC06:14), `case Context.Redeemer of` with PAS-06 punctuation
  (`end;`/`end;`/bare `end`/bare `end`/`end.` — verified against FC05:15-26),
  `require …;` + bare `accept` (FC01:8-10, PAS-07), `SignedBy` (FC01:8, PAS-08),
  typed hex const (FC02:3, PAS-21(3)), `Context.Validity.StartsAfter(Datum.t)`
  (FC06:23), implicit `Datum.` access (FC01:8, PAS-05). Field types are
  `PaymentKeyHash`/`Integer` only (PAS-04). No invented syntax, no cross-language
  leakage, no pseudo-imports, no embedded UPLC (A7).
- The route parse accepts it (check 2, exit 0) — route-register artifact, parsed
  clean; A3 judged by sanction, and every form is sanctioned.

### 3. Idiomaticity (quality) — PASS

- Reads exactly like the FC05/FC06/CU-008 lineage: one guard per line, source leg
  order per branch, exact PAS-06/PAS-07 punctuation, PascalCase program name
  derived from the unit slug (PAS-14, CU-008-consistent), `exchange_rate` follows
  the accepted corpus snake_case multiword-field convention (check 5). No
  non-idiomatic-but-legal constructs to rewrite; no style-rule deviations found.

### 4. Honesty (blocking) — PASS

- Audited every testable claim: both sha256s (check 1), the parse row (check 2 —
  exact reproduction), the validity-spelling register (check 3), the
  reference-input gap (check 4), the Scalus Contexts.scala:253-259 pin (check 6 —
  verbatim correct, including the non-finite→false arm), every precedent citation
  (check 8 — CU-006/007/008/019/0227/040 all exist and say what is claimed), and
  every source line citation (check 9). LIMITATIONS states the two
  beyond-PAS-15-register gaps as new, discloses the Option-flattening ABI change
  with per-branch decode consequences, and the header's per-branch net-relation
  sentences are accurate (Join strictly stronger/liveness loss; Win strictly weaker
  on artifact-ABI datums; Timeout exact on joined, stronger on unjoined). No
  overstated fidelity, no missing limitation, no fake verification data.

### 5. License/provenance (blocking) — PASS

- Artifact header (:1-13) carries unit id, corpus row CC-0028, repo, pinned commit,
  source path, source sha256 (verified), license MIT, purpose spending, base
  commit, date 2026-09-29, lane `w5-cu-028-pascard` (the corrected CU-008 lane-id
  convention), and `reviewer: queued` — correct for a first-round artifact
  (queued-plus-reviewer-id is only for artifacts already through an earlier round).
  SOURCE.md's pascard block is consistent with all of the above. MIT is
  license-hygiene clean (no GPL/AGPL question, A8).

### 6. Parse evidence (blocking) — PASS; a6_confirmed = true

- VERIFICATION.md records the mechanical gate for pascard: command, exit 0,
  mechanical state parsed-clean, first diagnostic `name: CardanoFoundationTemplatePriceBetSc`.
  I reproduced it myself (check 2): identical diagnostic, exit 0. Every
  locked-surface form in the artifact is authority-sanctioned (class 2), and there
  is no parse failure to log — the artifact parses clean on the pre-lock route
  because it is a pure route-register artifact. Both conjuncts of the A6
  determination hold; this is a plain ACCEPT, not accepted-pending-route.

## Non-blocking observations (not findings)

- The source's own-input access `tx.findOwnInputOrFail(ownRef)` (:57) has no
  explicit pascard LIMITATIONS entry; its only consumers (continuation-output
  census, spent lovelace) are already recorded as dropped legs, so it is subsumed —
  noted for completeness only.
- The cardalog sibling of this unit fails Win closed while this artifact keeps the
  player signature (rung (a)); the divergence is disclosed in both units' records
  and is controller-owned reconciliation, not a per-artifact defect. The pascard
  posture follows this language's own accepted lineage (CU-008 AnnounceWinner,
  PAS-19(a) default) and was explicitly flagged by the lane for reviewer
  adjudication; I adjudicate it consistent.
- VERIFICATION.md's pascard row says the parse was "executed via
  _build/install/default/bin/pascard, snapshot copy" (controller-run per the unit's
  lane/controller split); my independent reproduction makes the provenance question
  moot.

## What I did NOT check

- The unit's other four language artifacts (cabol/adabasic/karda/cardalog) — out of
  scope for this per-artifact review.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — read/write out of scope; nothing
  in them was credited.
- No `dune build` / `make` (forbidden); the pascard binary already existed and ran.
- Other routes' parse/check behavior (only the pascard parse gate was named and run).
- On-chain execution semantics of the artifact (no execution asked; route behavior
  is not the legality test).
- Detailed content of same-wave sibling CU-027 (aiken) — consulted only as context
  for the disclosed cross-language posture divergence.
- The translator self-report — not in the repo, not requested, not reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality and none credited as
  proof (all conclusions above rest on my own reads and runs).
