# Senior review — CU-230-scalus-bilinear-accumulators × pascard (W5 round 1)

**Verdict: REVISE** (one blocking class-5 finding: wrong header data — false
"same-repo" precedent attribution at `.pascard:38` and `.pascard:73-74`;
exact correction below). Not REJECT: every other testable claim reproduced or
verified — checksums, all source line references, the dependency prose and
hash, the grep claim, the precedent dispositions (substance true, repo label
wrong), and the parse gate reproduces exactly; the disposition itself is
sound and independently grounded. a6_confirmed: **true** (every form the
artifact uses is authority-sanctioned — FC00 / PAS-01 / PAS-02 / PAS-17(1) —
and the parse was reproduced by this reviewer: exit 0, clean; there is no
route rejection to reproduce, so this is a plain-accept path, not
accepted-pending-route).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-29.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review
  round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.pascard`
  (sha256 020858b39a690fa34271c6b9af6ccc6abf3572b1f747415f0f1c5c7228670eac —
  matches the ask, verified by this reviewer; see SHA256SUMS).
- Corpus source of record: scalus3/scalus @ ea3f939bdc3b,
  `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala`
  (sha256 ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8 —
  matches the expected pin, verified by this reviewer). Read in full
  (79 lines). Dependency `accumulator/Poly.scala` (same pinned commit)
  sha256 2714df4822c75e93c17207bcf2f7816f4fd5f3b6c0bdbfc32a1e5a7bcf8404a3 —
  matches the header's citation, verified; read in full (72 lines).

---

## The six scored classes

### 1. Fidelity (blocking) — PASS, no findings

Source read in full: `@Compile object G1Accumulator` — two pure Boolean
exports, `verifyMembership` (:35-45) and `verifyNonMembership` (:65-78); no
validator, no datum/redeemer, no script purpose, and no policy-bearing
literals anywhere (no signers, deadlines, amounts, hash literals, or policy
ids — setup/acc/subset/proof/g1/disjointSet are all function parameters) —
the header's claim to that effect (:82-86) is accurate. Every policy leg is
recorded as inexpressible in LIMITATIONS.md (pascard section) with accurate
line references, each checked against the source and the style guide:

| Source leg | LIMITATIONS / header record | Verified |
|---|---|---|
| `g2 = setup !! 0` :41, :72 | PAS-15(6) positional indexing | source lines match; PAS-15(6): loops/collection iteration in no register |
| `bls12_381_millerLoop(acc, g2)` / `(proof, commitment)` :42-43, `millerLoop` pairs :73-76 | BLS builtins no surface spelling (PAS-08/PAS-13: evidenced crypto predicates are `SignedBy` / `Context.Redeemer.Sha256`) | match; my grep confirms bls/pairing/miller in 0 code lines corpus-wide (sole prose hit CU-087:53) |
| `bls12_381_finalVerify(lhs, rhs)` :44, :77 | same | match |
| `bls12_381_mulMlResult(lhs1, lhs2)` :75 | same | match |
| G1Element/G2Element parameter types :36-40, :66-71 | PAS-15(10): evidenced field types `PaymentKeyHash`/`Integer` only | match |
| proof tuple `(G2Element, G1Element)` + `._1/._2` :61, :70, :73-74 | no tuple type or projection in any register (PAS-15(9) covers sets) | match; no tuple form in fixture/FC00-FC07 |
| `Poly.getG2Commitment` foldLeft/lambda/List.map2/BigInt arithmetic (Poly.scala :27-30, :62-70) | PAS-15(7) functions/recursion, PAS-15(6) iteration, PAS-15(11) arithmetic (only `>=` evidenced) | match — Poly.scala read in full; :27-30 and :62-70 are exactly those folds, `G2_scalarMul` :68 / `G2_add` :70 |

- Pairing-equation prose (:22, :49-50), doc spans (:8-15 ≈ doc block :8-16,
  :35-45, :65-78), the extended-GCD proof description (:61), and "g1 is a
  parameter (:54, :67), not a source constant" — every one spot-checked
  against the source; all accurate.
- "No leg survives, so the whole module is inexpressible" (:71-72) is
  accurate: each leg of both functions needs at least one gapped capability.
- Net acceptance relation stated per PAS-19 (header :75-82, LIMITATIONS :30):
  neither stronger nor weaker against the module itself (it is a function
  library that defines no acceptance relation — true), strictly weaker
  (accepts a strict superset) against any validator calling
  verifyMembership/verifyNonMembership and rejecting on false. Sound and
  correctly directional; matches the accepted CU-087 wording shape.
- Purpose not swapped: the source declares none; the artifact writes no
  purpose clause and records why (PAS-20 subject choice, header :34-49, with
  the dropped datum/redeemer relocation alternative disclosed and reasoned —
  relocation cannot make any leg expressible, so instantiating a validator
  would fabricate an acceptance relation).
- Posture (PAS-19 closing clause defers to review): **this reviewer confirms
  the bare-accept documented-fail-open posture (PAS-19(c))**. It matches the
  accepted purpose-less-library precedent shape (CU-085/CU-089, both r1
  ACCEPT per their dossiers' citations and shell reads below), and no
  fail-closed spelling exists on this surface: no reject statement
  (PAS-15(4)), and the only unsatisfiable-`require` route would fabricate a
  signer/hash leg the source does not have (A7, PAS-08).

### 2. Surface legality (blocking) — PASS, no findings

Body (:101-105) is exactly the FC00-always-accept form
(`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`) =
PAS-17 shell 1 (clauseless route register): `program
ScalusBilinearAccumulators;` / `params Context` / `begin` / `  accept` /
`end.` — no era clause, no purpose clause, no mint forms, no invented syntax,
no cross-language leakage, and no locked-register hybridization (the locked
fixture's `uses` / `plutus v3;` / typed params / `var` / `as` forms
`test/family/locked_fc01/family_vesting_claim.pascard:1-15` are all absent).
Provenance header is the sanctioned `(** … *)` block (PAS-02) carrying all
A1 fields (:88-99).

### 3. Idiomaticity (quality) — PASS, one non-blocking observation

Program name `ScalusBilinearAccumulators` derived from the unit slug in
PascalCase (PAS-14), consistent with same-repo sibling CU-227's
`ScalusStarterHelloCardano` and CU-228's `ScalusMerkleTree`. Bare-accept body
matches the accepted library-row precedent shape (CU-085 `:85-89`, CU-089
`:56-61`, CU-228 `:88-92` — all read directly). No non-idiomatic-but-legal
constructs to rewrite.

**Non-blocking observation (controller reconciliation).** Lane token
`wave-cu-0230-pascard` (:98): every accepted prior-wave pascard artifact uses
`w<N>-cu-NNNN-pascard` (CU-084 `pilot-`, CU-086/089 `w1-`, CU-227 `w3-`,
CU-085/087 `w4-`; my lane survey), and the same-wave majority uses `w5-`
(CU-0027/028/159/162/166/167/214); only the W5 scalus pascard trio
(CU-228/229/230) plus two cabol cells use the `wave-` spelling. It is
defensible against the letter of PAS-21(2) (`wave-<unit-slug>-pascard`) and
consistent within the trio; both sibling r1 reviews passed it. I did not open
coverage.jsonl (hard law), so the registry match — PAS-21(2)'s operative
constraint — is left to the controller, as the CU-229 r1 review also noted.

### 4. Honesty (blocking) — all audited claims verified except one misattribution (scored under class 5)

Tested and verified (commands and outputs under "Checks run"):

- **Checksum claims**: artifact, G1Accumulator.scala, and Poly.scala hashes
  all recomputed and matched the header/ask values.
- **Grep claim** (header :60-62, LIMITATIONS :25): "grep over all prior-wave
  pascard artifacts finds bls/pairing/miller only in header prose … sole hit:
  CU-087 :53" — reproduced: sole hit outside CU-230's own header is
  `CU-087-utxo-indexer/CU-087-utxo-indexer.pascard:53`, prose; zero hits in
  any code line corpus-wide. Accurate.
- **CU-085/CU-089 disposition** (header :38): both are clauseless
  purpose-none bare-accept artifacts (CU-085 `:85-89` + `:79` purpose none;
  CU-089 `:56-61` + `:50` purpose none) — substance true (repo label false,
  finding 1).
- **CU-084/CU-086 parenthetical** (header :40-41): "took purpose spending
  only where the source itself named spending validators" — artifact side
  verified (CU-084 `.pascard:42`, CU-086 `.pascard:45`, both `purpose:
  spending`); source side verified by me in the pinned corpus:
  `tx-level-minter.ak:1` "couples the spend and minting endpoints of a
  validator", `:18` "meant to be used in your spending validator";
  `parameter-validation.ak:5` "instances of a specific spending [validator]",
  `:183/:202` `validator_function` legs. Accurate.
- **CU-228 carrier claim** (header :39-40): sibling CU-228 is same repo
  (scalus3/scalus) and same pinned commit (ea3f939bdc3b), clauseless
  purpose-none bare accept (`.pascard:88-92`, `:82`) — true.
- **"No G1/G2 or BigInt literal form exists on this surface"** (:85-86,
  PAS-15(10)): consistent with the style guide's evidenced register.
- **Poly.scala "read for dependency prose only … not the pinned unit
  source"** (LIMITATIONS :34): honest scoping; its hash and line citations
  verify.
- **VERIFICATION.md pascard record**: reproduced exactly (see class 6).
- **Lane disclosure** (LIMITATIONS :31-32): "Parse gate not run by this lane
  (ask forbids parsers/builds) — controller runs … and writes VERIFICATION.md
  (A5/A6)"; "Header reviewer left literal 'queued' per PAS-21(1)" — both
  consistent with what exists.

The single inaccuracy is the "same-repo" label (finding 1). It is not
fabricated verification data, not an overstated-fidelity claim, and not a
missing limitation — the dispositions it supports are independently grounded
and accurately named — so it does not meet the REJECT bar; it is wrong header
data → REVISE, the same scoring the CU-228 r1 review applied to the identical
construction (that dossier's controller note pre-named this artifact's
:38/:73 for the same correction).

### 5. License/provenance (blocking) — ONE FINDING → REVISE

A1 fields all present and correct (:88-99): unit-id, corpus-row CC-0230,
repo scalus3/scalus, pin ea3f939bdc3b…, source path, source sha256
(re-verified), license Apache-2.0 (matches the ask's row data and the pinned
repo's license family), purpose none (accurately worded), base-commit
2c2700dc…, date 2026-09-29, lane `wave-cu-0230-pascard` (see class-3
observation), reviewer `queued` — correct for a first-round artifact.

**Finding 1 (blocking, class 5 — wrong header data).** The header calls the
CU-085/CU-089 precedent "same-repo" twice:

- `CU-230-…pascard:38` — "clauseless shell 1, the CU-085/CU-089 same-repo
  disposition for purpose-less library rows"
- `CU-230-…pascard:73-74` — "this artifact carries the same-repo pascard
  precedent, bare accept, documented fail-open (PAS-19(c))"

CU-085/CU-089 (and CU-084/CU-086) are Anastasia-Labs/aiken-design-patterns
units (CU-085/CU-089 SOURCE.md "Source repo (upstream):" — verified by
direct read); CU-230's source repo is scalus3/scalus. The campaign's own
usage convention is uniform that "X same-repo precedent" means X shares the
citing artifact's source repo — my grep over pascard headers: CU-008:27
(→CU-005/CU-006), CU-020:17 (→CU-005/CU-006/CU-008), CU-088:38,57 (an
aiken-design-patterns row correctly calling CU-085/CU-087 same-repo),
CU-166:74 / CU-167:63 (→CU-162). CU-230 has no pre-W5 same-repo
purpose-less-library pascard precedent: the only scalus-sourced pascard units
are CU-227/228/229/230 (`grep -l 'scalus3/scalus' …/*/SOURCE.md`), CU-227's
source declared a minting policy with real guards (`.pascard:57,63-71`:
`purpose minting`, `MintsExactlyOne` + `SignedBy(admin)` — verified), and
CU-228/229 are concurrent W5 cells (unreviewed at this artifact's authoring
time; CU-228's r1 review is REVISE, CU-229's is ACCEPT, neither a precedent
when the header was written). Unlike CU-229's compound ("CU-228/CU-085
same-repo disposition", which contained the genuinely same-repo CU-228 and
was ruled loose-but-non-blocking), CU-230's attribution has no true same-repo
element in either sentence. The false label inflates the consistency
argument for the disposition.

**Exact correction (REVISE notes for the fresh lane):** in the artifact
header, replace both "same-repo" attributions with accurate ones, e.g.
:38 → "clauseless shell 1, the CU-085/CU-089 cross-repo
(Anastasia-Labs/aiken-design-patterns) disposition for purpose-less library
rows — no pre-W5 same-repo (scalus) precedent exists; the only same-repo
pascard sibling with an accepted review, CU-227, has a minting source with
real guards" and :73-74 → "this artifact carries the accepted cross-repo
pascard precedent (CU-084/CU-085/CU-089), bare accept, documented fail-open
(PAS-19(c))". The disposition itself needs no change; the true carrier
sentence about sibling CU-228 (:39-41) may stand.

**Secondary correction (companion record, controller-assembled SOURCE.md):**
`SOURCE.md:26` truncates the purpose transcription mid-word — "both exports
are purpose a" — and should transcribe the artifact header's full purpose
sentence (`.pascard:95`). Not artifact-blocking; recorded for the unit
record's accuracy (same defect class as CU-228's SOURCE.md:26).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records command `dune exec pascard --
parse <artifact>` executed via `_build/install/default/bin/pascard`,
exit 0, mechanical state parsed-clean, first diagnostic
`name: ScalusBilinearAccumulators`. Reproduced by this reviewer from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.pascard
name: ScalusBilinearAccumulators
params: [Context]
body: [accept]
EXIT=0
```

Exit and first diagnostic line match VERIFICATION.md exactly. Since the route
accepts (exit 0), this is a plain-accept path — no failure to log, nothing
further to reproduce.

---

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact (020858b3…), G1Accumulator.scala
   (ea97d820…), and Poly.scala (2714df48…) — all match the ask / header
   citations; companion SOURCE.md/LIMITATIONS.md/VERIFICATION.md hashed for
   SHA256SUMS.
2. Full reads: G1Accumulator.scala (79 lines), Poly.scala (72 lines), the
   artifact (105 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Parse gate reproduction (transcript above): exit 0,
   `name: ScalusBilinearAccumulators`.
4. `grep -rin -E 'bls|pairing|miller' examples/corpus-idiomatic/cardano-2026-08-29/ --include='*.pascard'`
   — all hits are CU-230's own header prose plus the sole prior-wave prose
   hit CU-087:53; zero code hits.
5. Shell-shape direct reads: CU-084/085/086/089/227/228 pascard (program /
   params / purpose / begin / accept / end. lines and `purpose:` fields).
6. Lane survey: `grep -h 'lane:' examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard | sort | uniq -c`
   (pilot-/w1-/w3-/w4-/w5- vs wave- forms) and `grep -rl 'lane: wave-cu'`
   (CU-228/229/230 pascard + CU-063/CU-214 cabol only).
7. Repo provenance of precedents: `grep -l 'scalus3/scalus' …/*/SOURCE.md`
   (only CU-227/228/229/230); direct reads of CU-085/CU-087/CU-089 SOURCE.md
   repo/pin lines (Anastasia-Labs/aiken-design-patterns @ dab059406035…).
8. "same-repo" usage-convention grep across pascard headers (CU-007/008/010/
   020/028/060/085/088/166/167).
9. CU-084/CU-086 corpus-source substance: greps in the pinned
   aiken-design-patterns checkout (tx-level-minter.ak:1,18;
   parameter-validation.ak:5,183,202).
10. Style authorities read: `sections/pascard.md` (PAS-01..PAS-21),
    REVIEW-RUBRIC.md, locked fixture
    `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines),
    `examples/family/contracts/FC00-always-accept/pascard/port.pascard`.
11. Sibling r1 dossiers read for round consistency:
    `reviews/w5-r1/CU-228-…-pascard/REVIEW.md` (REVISE — identical finding,
    controller note naming CU-230:38,73) and
    `reviews/w5-r1/CU-229-…-pascard/REVIEW.md` (ACCEPT — non-blocking
    loose-compound ruling).

## What I did NOT check

- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — hard law; in particular the
  coverage.jsonl lane-field match for `wave-cu-0230-pascard` is deferred to
  the controller.
- The sibling-language artifacts (.cabol/.abas/.clog) and their
  VERIFICATION.md entries — out of scope for this pascard review; their
  LIMITATIONS.md sections (including cabol's List.scala/G2.scala citations)
  are neither credited nor contradicted here, except the pascard-relevant
  disclosures noted above.
- No corpus code was executed; no builds, dune, or make were run.
- The translator self-report was not requested and not reconstructed
  (plan §9); SOURCE.md/LIMITATIONS.md claims were audited against the
  artifact, the sources, the style authorities, and the review dossiers
  only.
- The 2026-09-28 Kimi-exhaustion event was not independently verified;
  reviewer identity is taken from the ask's direction.
- CU-229/CU-230 sibling-language cells are separate reviews; nothing in this
  dossier touches their artifacts.

## Verdict

**REVISE** — apply Finding 1's exact header correction (both :38 and
:73-74) and the SOURCE.md:26 truncation fix; everything else stands. With
that correction applied by a fresh revise lane, this artifact is an ACCEPT:
fidelity complete and honestly recorded (whole-module inexpressibility with
every leg gapped and cited), surface fully sanctioned and parse-clean
(reproduced by this reviewer), idiomatic per FC00/CU-085/CU-089 precedent,
provenance fields otherwise correct, posture confirmed by this reviewer as
bare-accept documented fail-open per PAS-19(c) with the net-relation sentence
present and sound. a6_confirmed: true.
