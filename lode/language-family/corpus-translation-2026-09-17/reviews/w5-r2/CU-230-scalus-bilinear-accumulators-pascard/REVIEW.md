# Senior review — CU-230-scalus-bilinear-accumulators × pascard (W5 round 2, FINAL)

**Verdict: ACCEPT** (plain-accept path: the route accepts the artifact, so
this is a recorded acceptance, not accepted-pending-route). Zero blocking
findings across the six rubric classes. Both round-1 corrections verified
applied — the blocking header correction applied-exactly at both sites, the
SOURCE.md truncation fix applied-with-deviation (full sentence restored
verbatim; the doc-assembly fix duplicated a `## pascard` heading — companion
cosmetic defect, recorded below, not artifact-blocking).
a6_confirmed: **true** — every form the artifact uses is authority-sanctioned
(body is FC00 verbatim modulo program name = PAS-01/PAS-17 shell 1; `(** … *)`
provenance header = PAS-02; nothing else), and this reviewer reproduced the
mechanical gate: exit 0, clean, first diagnostic `name:
ScalusBilinearAccumulators`, matching VERIFICATION.md exactly. Per L-5 this
ACCEPT is FINAL at this round.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-30.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review
  round 2, FINAL (campaign plan T-21/L-5; second and final revise round — a
  REVISE here would have escalated to the controller).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.pascard`
  (sha256 7841da44104648a27636215a75dafd31ff0468e08c746f899a53e2c0a32f86e7 —
  matches the ask, verified by this reviewer; see SHA256SUMS). Read in full
  (109 lines).
- Corpus source of record: scalus3/scalus @ ea3f939bdc3b,
  `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala`
  (sha256 ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8 —
  matches the expected pin, verified by this reviewer). Read in full
  (79 lines). Dependency `accumulator/Poly.scala` (same pinned commit)
  sha256 2714df4822c75e93c17207bcf2f7816f4fd5f3b6c0bdbfc32a1e5a7bcf8404a3 —
  matches the header's citation, verified; read in full (72 lines).
- Revision integrity: `git diff 6d75c978b..HEAD -- <artifact>` shows the
  revision touched EXACTLY the two mandated correction sites (header :37-41
  and :76-78) and nothing else; the pre-revision blob hashes to
  020858b39a690fa34271c6b9af6ccc6abf3572b1f747415f0f1c5c7228670eac — the
  exact bytes the round-1 review recorded. No new body/surface changes
  slipped in with the revision.

---

## Round-1 corrections verified on current bytes

Round-1 dossier: `reviews/w5-r1/CU-230-scalus-bilinear-accumulators-pascard/REVIEW.md`
(verdict REVISE; one blocking finding + one secondary correction).

1. **Finding 1 (blocking, class 5 — false "same-repo" attribution, sites
   :38 and :73-74): applied-exactly.**
   - Dictated :38 replacement → artifact `.pascard:37-41` reads verbatim:
     "clauseless shell 1, the CU-085/CU-089 cross-repo
     (Anastasia-Labs/aiken-design-patterns) disposition for purpose-less
     library rows — no pre-W5 same-repo (scalus) precedent exists; the only
     same-repo pascard sibling with an accepted review, CU-227, has a
     minting source with real guards" — word-for-word the r1 exact
     correction (diff hunk 1 confirms the replacement span).
   - Dictated :73-74 replacement → artifact `.pascard:76-78` reads verbatim:
     "this artifact carries the accepted cross-repo pascard precedent
     (CU-084/CU-085/CU-089), bare accept, documented fail-open
     (PAS-19(c))" — word-for-word (diff hunk 2); the pre-existing trailing
     "- a recorded deviation, not a silence." remains after the replaced
     span, which r1 permitted ("the disposition itself needs no change").
   - The permitted CU-228 carrier sentence stands at `.pascard:42-43`, and
     its content is verified true by this reviewer: CU-228's SOURCE.md:6-7
     records source repo scalus3/scalus, pin ea3f939bdc3b… — same repo,
     same pinned commit as CU-230.
   - Substance of the corrected labels independently re-verified:
     CU-085/CU-089/CU-084/CU-086 SOURCE.md:6-7 all read
     "Anastasia-Labs/aiken-design-patterns" @ dab059406035… — so
     "cross-repo (Anastasia-Labs/aiken-design-patterns)" is accurate, and
     CU-085 (`.pascard:85-89`, purpose none :79) and CU-089
     (`.pascard:56-61`, purpose none :50) are indeed the clauseless
     purpose-none bare-accept disposition being cited.

2. **Secondary correction (SOURCE.md:26 truncation): applied-with-deviation.**
   The full purpose sentence is now present at `SOURCE.md:29`, verbatim
   from the artifact header `.pascard:99` (character-for-character match:
   "none (library module - no validator or script purpose declared in
   source; both exports are purpose-agnostic Boolean functions, so no
   purpose clause is written)"). Deviation: the restoring commit bc883e4b9
   ("restore truncated SOURCE.md purpose lines (CU-228/230 pascard)")
   replaced the truncated line with an entire new section, leaving a
   duplicated heading — SOURCE.md:23-25 is now an incomplete `## pascard`
   stub (heading + artifact line only) followed by the complete section at
   :26-30. Controller-owned companion cosmetic defect (same doc-assembly
   defect class as the original truncation); the transcription itself is
   now accurate. Not artifact-blocking; noted for controller cleanup.

---

## The six scored classes (scored afresh, fresh eyes)

### 1. Fidelity (blocking) — PASS, no findings

Source read in full: `@Compile object G1Accumulator` — two pure Boolean
exports, `verifyMembership` (:35-45) and `verifyNonMembership` (:65-78); no
validator, no datum/redeemer, no script purpose, and no policy-bearing
literals anywhere in the file (setup/acc/subset/proof/g1/disjointSet are all
function parameters — verified line by line; the header's claim
`.pascard:86-89` is accurate). Every policy leg is recorded as inexpressible
in LIMITATIONS.md (pascard section :24-29) with accurate source-line
references; each row re-verified by this reviewer against the source, the
style guide, and Poly.scala (read in full):

| Source leg | LIMITATIONS record | Re-verified |
|---|---|---|
| `g2 = setup !! 0` :41, :72 | PAS-15(6) positional indexing | source lines match |
| `bls12_381_millerLoop(acc,g2)`/`(proof,commitment)` :42-43, :73-76 | BLS builtins no surface spelling; PAS-08/PAS-13 (evidenced crypto predicates `SignedBy`/`Context.Redeemer.Sha256`) | match; my grep confirms bls/pairing/miller in 0 code lines corpus-wide (sole prose hit CU-087:53) |
| `bls12_381_finalVerify` :44, :77 | same | match |
| `bls12_381_mulMlResult` :75 | same | match |
| G1Element/G2Element parameter types :36-40, :66-71 | PAS-15(10) evidenced field types `PaymentKeyHash`/`Integer` only | match |
| proof tuple `(G2Element, G1Element)` + `._1/._2` :61, :70, :73-74 | no tuple type or projection in any register (PAS-15(9) covers sets) | match; no tuple form in fixture/FC00-FC07 |
| `Poly.getG2Commitment` foldLeft/lambda/List.map2/BigInt (Poly.scala :27-30, :62-70) | PAS-15(7)/(6)/(11) | match — Poly.scala read in full; `getFinalPoly` fold :27-30, `G2_scalarMul` :68 / `G2_add` :70 exactly as cited |

- Header prose spot-checked against the source, all accurate: the doc-block
  paraphrase (:6-9 ≈ source :8-16, KZG/hydrozoa compatibility and the
  costlier-G2-commitment trade), both pairing equations (:11 ≈ :22,
  :18-19 ≈ :49-50), the extended-GCD proof description (:17 ≈ :61), "g1 is
  a parameter ('the G1 generator point', :54, :67), not a source constant"
  (:23-24 ≈ source :54-55, :67), and the Poly dependency prose (:24-32 ≈
  Poly.scala :26-31, :62-71).
- "No leg survives, so the whole module is inexpressible" (:74-75) is
  accurate: each leg of both functions needs at least one gapped capability.
- Net acceptance relation per PAS-19 (:78-86, LIMITATIONS :30): neither
  stronger nor weaker against the module itself (a function library defines
  no acceptance relation — true), strictly weaker (accepts a strict
  superset) against any validator calling verifyMembership/
  verifyNonMembership and rejecting on false. Sound and correctly
  directional; matches the accepted CU-085/CU-089 wording shape.
- Purpose not swapped (A9): the source declares none; the artifact writes
  no purpose clause and records why (PAS-20 subject choice, :34-52, with
  the dropped datum/redeemer relocation alternative disclosed and reasoned:
  relocation cannot make any leg expressible, so instantiating a validator
  would fabricate an acceptance relation).
- Posture (PAS-19 closing clause defers to review): **this reviewer confirms
  the bare-accept documented-fail-open posture (PAS-19(c))** — now carried
  by the correctly-labeled cross-repo precedent. It matches the accepted
  purpose-less-library precedent shape (CU-085/CU-089, read directly this
  session), and no fail-closed spelling exists on this surface: no reject
  statement (PAS-15(4)), and the only unsatisfiable-`require` route would
  fabricate a signer/hash leg the source does not have (A7, PAS-08).

### 2. Surface legality (blocking) — PASS, no findings

Body (`.pascard:105-109`) is exactly the FC00-always-accept form
(`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`,
read this session): `program ScalusBilinearAccumulators;` / `params
Context` / `begin` / `  accept` / `end.` — PAS-17 shell 1 (clauseless
route register), PAS-01 shell order exact. No era clause, no purpose
clause, no minting teaching forms, no invented syntax, no cross-language
leakage, no locked-register hybridization (the locked fixture's `uses` /
`plutus v3;` / typed params / `var` / `as` forms,
`test/family/locked_fc01/family_vesting_claim.pascard:1-15`, are all
absent). Provenance header is the sanctioned `(** … *)` block (PAS-02,
FC05/FC06 form) carrying all A1 fields (:92-103). Phase 8 authority
(`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
PasCard-actions section, extracted this session): "The locked PasCard
fixture is normative. The type-section, constant, and subrange fragments
below are supplemental forms for their named actions" — the artifact uses
none of the supplemental fragments (no type section, no const, no
subrange), so nothing Phase-8-gated is in play. Judge-by-sanction per the
ask: every form used is sanctioned; the route happens to accept it (exit
0), which is consistent — FC00 is route-register canon.

### 3. Idiomaticity (quality) — PASS, no rewrite findings

Program name `ScalusBilinearAccumulators` derived from the unit slug in
PascalCase (PAS-14), consistent with the scalus siblings CU-227
`ScalusStarterHelloCardano` and CU-228 `ScalusMerkleTree` (both read this
session). Bare-accept body matches the accepted library-row precedent
shape (CU-085 `:85-89`, CU-089 `:56-61`, CU-228 `:91-95` — all read
directly). No non-idiomatic-but-legal constructs to rewrite.

**Non-blocking observation (controller reconciliation, unchanged from
r1).** Lane token `wave-cu-0230-pascard` (:102): it is the *literal*
PAS-21(2) template (`wave-<unit-slug>-pascard`), while the W5 majority
uses `w5-cu-…` (my lane survey: `wave-` occurs in exactly the pascard trio
CU-228/229/230; `w5-` in CU-0027/028/060/063/064/143/159/162/166/167/214).
PAS-21(2)'s operative constraint is "matching coverage.jsonl", which I may
not open (hard law) — deferred to the controller, exactly as r1 and both
sibling r1 reviews deferred it. Internally consistent within the trio.

### 4. Honesty (blocking) — PASS, all auditable claims verified

Tested and verified (commands and outputs under "Checks run"):

- **Checksum claims**: artifact (7841da44…), G1Accumulator.scala
  (ea97d820…), Poly.scala (2714df48…) — all recomputed this session, all
  match the ask / header citations.
- **Grep claim** (:63-65, LIMITATIONS :25): "a grep over all prior-wave
  pascard artifacts finds bls/pairing/miller only in header prose, never
  in code (sole hit: CU-087 :53 prose)" — reproduced exactly: excluding
  CU-230's own file, the sole hit is
  `CU-087-utxo-indexer/CU-087-utxo-indexer.pascard:53`, and it is inside
  the `(**` header's Posture prose; zero hits in any code line.
- **CU-085/CU-089 disposition** (:38-39): both verified clauseless
  purpose-none bare-accept artifacts of the aiken-design-patterns repo —
  now correctly labeled cross-repo (the r1 misattribution is fixed).
- **CU-084/CU-086 parenthetical** (:43-44): artifact side verified
  (CU-084 `.pascard:50`, CU-086 `.pascard:53`, both `purpose spending`);
  source side verified by me in the pinned corpus
  (lib/aiken-design-patterns/tx-level-minter.ak:1 "couples the spend and
  minting endpoints of a validator", :18 "meant to be used in your
  spending validator"; parameter-validation.ak:5 "instances of a specific
  spending [validator]", :183/:202 `validator_function` legs). Accurate.
- **CU-227 guard description** (:40-41): verified — CU-227 `.pascard`
  carries `purpose minting` (:65 header field / :65 clause), `const admin:
  PaymentKeyHash = "0000…"` (56-zero disclosed placeholder), `require
  Context.Tx.MintsExactlyOne();` and `require Context.Tx.SignedBy(admin);`
  — "a minting source with real guards" is true.
- **CU-228 carrier** (:42-43): same repo scalus3/scalus, same pin
  ea3f939bdc3b (SOURCE.md:6-7) — true.
- **"No G1/G2 or BigInt literal form exists on this surface"** (:89-90,
  PAS-15(10)): consistent with the style guide's evidenced register.
- **A7 / no fabrication** (:86-89): verified — G1Accumulator.scala contains
  no literal values; nothing instantiated.
- **Poly.scala scoping** (LIMITATIONS :34): "read as dependency evidence
  for prose only; it is not the pinned unit source" — honest scoping; its
  hash and every line citation verify.
- **VERIFICATION.md pascard record**: reproduced exactly (see class 6),
  including the honest "re-gated post w5-r1-revise 2026-09-30" annotation.
- **Lane disclosures** (LIMITATIONS :31-32): parse gate not run by the
  authoring lane, controller runs it and writes VERIFICATION.md;
  reviewer left literal 'queued' — both consistent with what exists.

One wording-precision nuance, recorded as a non-blocking finding (not
dishonest data): "the only same-repo pascard sibling with an accepted
review, CU-227" (:40-41) — CU-227's repository is in fact
`scalus3/scalus-starter` (pinned 8b2a87ea…, per its SOURCE.md:6-7), the
same org's sibling repository, not `scalus3/scalus`. The sentence's own
parenthetical "same-repo (scalus)" frames the family scope, the clause
discloses the ABSENCE of precedent (it operates against the artifact's
consistency argument, so it cannot inflate it), and its operative content
is true under either reading: CU-227 is a minting row with real guards —
not a purpose-less-library precedent — and the pre-W5 scalus3/scalus
pascard census is exactly zero (my census: scalus-sourced units are CU-227
[scalus-starter] + CU-228/229/230 [scalus, W5 concurrent] only). This
wording was dictated verbatim by the round-1 review's own exact
correction, so the revise lane complied exactly with the mandate; the
precision note belongs to the controller, not to a third revise round.

### 5. License/provenance (blocking) — PASS, no findings

A1 fields all present and correct (`.pascard:92-103`): unit-id
CU-230-scalus-bilinear-accumulators; corpus-row CC-0230; source-repo
scalus3/scalus; source-commit ea3f939bdc3beb9e7390b4609c46420d3a53c8e6;
source-path exact; source-sha256 ea97d820… (re-verified by this reviewer);
license Apache-2.0 (matches the ask's row data — no GPL/AGPL hygiene issue,
A8); purpose none (accurately worded and consistent with LIMITATIONS);
base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; date 2026-09-29
(authoring date; the post-revise re-gate is separately dated 2026-09-30 in
VERIFICATION.md — honest); lane wave-cu-0230-pascard (see class-3
observation); reviewer `queued` — correct for this round per the ask
(queued-plus-prose is the unaccepted-artifact form; the controller fills
it on acceptance per PAS-21(1)/A11-A12). The ledger records the review —
not touched by this reviewer (hard law).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records command `dune exec pascard --
parse <artifact>` executed via `_build/install/default/bin/pascard`, exit
0, mechanical state parsed-clean ("re-gated post w5-r1-revise 2026-09-30"),
first diagnostic `name: ScalusBilinearAccumulators`. Reproduced by this
reviewer from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.pascard
name: ScalusBilinearAccumulators
params: [Context]
body: [accept]
EXIT=0
```

Exit code and first diagnostic line match VERIFICATION.md exactly. The
route accepts, so this is a plain-accept path — no failure to log, nothing
further to reproduce. (The executable resolved via the symlink
`_build/install/default/bin/pascard -> ../../../default/src/pascard/pascard_main.exe`;
no missing/stale-executable finding.)

**A6 determination:** every form the artifact uses is authority-sanctioned
(FC00 verbatim body, PAS-01/PAS-02/PAS-17 shell 1, Phase-8-consistent —
no supplemental fragments used), and the mechanical gate is reproduced by
this reviewer (exit 0). a6_confirmed = true.

---

## Findings (all non-blocking; recorded for the controller)

1. **[non-blocking, companion record] SOURCE.md duplicated `## pascard`
   stub.** `SOURCE.md:23-25` is an incomplete `## pascard` section (heading
   + artifact line only) immediately followed by the complete section at
   :26-30 — introduced by the bc883e4b9 restoration replacing the truncated
   purpose line with a whole new section. The purpose transcription itself
   is now complete and verbatim-accurate (:29 = `.pascard:99`). Controller
   doc-assembly cleanup; not artifact-blocking. (Same commit left the
   analogous cardalog line truncated at `SOURCE.md:47` — out of this
   pascard review's scope, noted for the cardalog cell's reviewer.)
2. **[non-blocking, header prose precision] "same-repo … CU-227"** at
   `.pascard:40-41`: CU-227 is `scalus3/scalus-starter`, a sibling
   repository in the same org, not `scalus3/scalus`. Scoped by the
   sentence's own "(scalus)" parenthetical; operates as an
   absence-of-precedent disclosure; operative content true (minting row
   with real guards, verified; pre-W5 scalus3/scalus pascard census is
   zero). Wording was dictated verbatim by the r1 exact correction;
   recorded for controller awareness, no artifact change required.
3. **[non-blocking, deferred] Lane token registry match.**
   `wave-cu-0230-pascard` is the literal PAS-21(2) template but the W5
   majority spelling is `w5-…`; the coverage.jsonl match (the operative
   PAS-21(2) constraint) is deferred to the controller (hard law — this
   reviewer may not open the ledgers).

---

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact (7841da44… — matches the ask),
   G1Accumulator.scala (ea97d820… — matches the pin),
   Poly.scala (2714df48… — matches the header citation); companions
   SOURCE.md (de8b599e…), LIMITATIONS.md (3cd8bfe5…), VERIFICATION.md
   (ec62c291…) hashed for SHA256SUMS.
2. Full reads: the artifact (109 lines), G1Accumulator.scala (79 lines),
   Poly.scala (72 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   round-1 REVIEW.md, the rubric, the pascard style guide (PAS-01..PAS-21),
   the locked fixture `family_vesting_claim.pascard` (20 lines),
   `FC00-always-accept/pascard/port.pascard` (5 lines).
3. Parse gate reproduction (transcript above): exit 0,
   `name: ScalusBilinearAccumulators` — matches VERIFICATION.md.
4. Revision diff: `git diff 6d75c978b..HEAD -- <artifact>` — exactly the
   two mandated correction sites; `git show 6d75c978b:<artifact> |
   shasum -a 256` = 020858b3… (the r1-reviewed bytes). Also
   `git show bc883e4b9 -- <SOURCE.md>` to establish how the duplicate
   `## pascard` stub arose.
5. `grep -rin -E 'bls|pairing|miller' examples/corpus-idiomatic/cardano-2026-08-29/ --include='*.pascard'`
   excluding CU-230's own file — sole hit CU-087:53, prose (context read:
   inside the `(**` header's Posture passage); zero code hits.
6. Precedent direct reads: CU-084/CU-085/CU-086/CU-089/CU-227/CU-228
   SOURCE.md repo/pin lines + pascard shells (program/params/purpose/
   begin/accept/end. and `purpose:` fields).
7. CU-084/CU-086 source-side verification in the pinned aiken-design-
   patterns checkout (tx-level-minter.ak:1,18; parameter-validation.ak:5,
   183,202).
8. Scalus census: per-SOURCE.md `scalus3/scalus[a-z-]*` extraction —
   CU-227 scalus-starter; CU-228/229/230 scalus (exact).
9. Lane survey: `grep -h 'lane:' …/*/*.pascard | sort | uniq -c` —
   `wave-` only in CU-228/229/230; W5 majority `w5-`.
10. Phase 8 authority PasCard-actions section extracted (locked fixture
    normative; supplemental fragments named-actions-only).

## What I did NOT check

- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — hard law; in particular the
  coverage.jsonl lane-field match for `wave-cu-0230-pascard` and the A11/A12
  acceptance bookkeeping are deferred to the controller.
- The sibling-language artifacts (.cabol/.abas/.karda/.clog) and their
  VERIFICATION.md entries — separate reviews; their LIMITATIONS.md sections
  are neither credited nor contradicted here beyond the pascard-relevant
  disclosures (the cardalog SOURCE.md:47 truncation is noted in finding 1
  for that cell's reviewer only).
- Whether CU-227/228/229's reviews are recorded as accepted in the ledger —
  taken from the r1 dossier's citations and consistent artifact state
  (CU-227 `reviewer:` line says a senior review was pending at authoring
  time); not independently re-derived from review-log.jsonl (hard law).
- The 2026-09-28 Kimi-exhaustion event was not independently verified;
  reviewer identity is taken from the ask's direction.
- No corpus code was executed; no dune build or make was run (the ask
  forbids it; the existing `_build` binary was used read-only for the parse
  gate, as the ask instructs).
- The translator's and reviser's self-reports are not in the repo and were
  neither requested nor reconstructed (plan §9); SOURCE.md/LIMITATIONS.md
  claims were audited against the artifact, the sources, the style
  authorities, git history, and my own command output only.

## Verdict

**ACCEPT — FINAL (round 2, L-5).** Round-1's single blocking finding is
corrected exactly (verified byte-level via git diff), the artifact scores
zero blocking findings afresh across all six classes, the parse gate
reproduces clean (exit 0) by this reviewer's own run, and the three
recorded findings are non-blocking companion/prose/registry items deferred
to the controller. The controller records the acceptance (A11/A12) and may
fill the `reviewer:` field. a6_confirmed: true; plain-accept path (the
route accepts — exit 0 — so accepted-pending-route does not apply).
