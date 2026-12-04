# Senior review — CU-228-scalus-merkle-tree × pascard (W5 round 2, FINAL)

**Verdict: ACCEPT** (plain acceptance — the route parses the artifact clean;
not accepted-pending-route, since no route rejection exists to reproduce).
**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(PAS-17 shell 1, byte-identical to FC00 modulo the program name; PAS-01;
PAS-02 header; PAS-14 name) and the parse was reproduced by this reviewer:
exit 0, clean. Two residual defects found, both judged **non-blocking** under
this round's REVISE bar ("a defect serious enough to block acceptance");
both are recorded below with exact fixes for the controller's record. This is
the FINAL round per L-5.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 r2
  (campaign plan T-21/L-5; second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.pascard`
  (sha256 `03eec5c0f08df3dbc99ab38cc5fd1a588e34b43ea336bf7dc94a176b5604bdb4`
  — re-verified by this reviewer, see SHA256SUMS; this is the post-r1-revise
  artifact, distinct from the r1 bytes `46238237…`).
- Corpus source of record: scalus3/scalus @ ea3f939bdc3b,
  `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala`
  (sha256 `8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5`
  — re-verified by this reviewer). Read in full (57 lines).

---

## Round-1 corrections — verified on the current bytes

Round-1 dossier: `reviews/w5-r1/CU-228-scalus-merkle-tree-pascard/REVIEW.md`
(verdict REVISE; one blocking finding + one secondary correction).

1. **Finding 1, sub-correction :29** ("same-repo" → cross-repo wording):
   **applied-exactly**. The prescribed text is present verbatim at
   `CU-228-…pascard:28-32` — "clauseless shell 1, the CU-085/CU-089 cross-repo
   (Anastasia-Labs/aiken-design-patterns) disposition for purpose-less library
   rows - no pre-W5 same-repo (scalus) precedent exists; the only same-repo
   pascard sibling, CU-227, has a minting source" — with the pre-existing
   CU-084/CU-086 parenthetical retained (round 1 had itself verified that
   parenthetical as accurate, and I re-verified: CU-084 `.pascard:42` and
   CU-086 `.pascard:45` both carry `purpose: spending`).
2. **Finding 1, sub-correction :60-61**: **applied-exactly**. Prescribed text
   present verbatim at `CU-228-…pascard:63-65` — "this artifact carries the
   accepted cross-repo pascard precedent (CU-085/CU-089), bare accept,
   documented fail-open (PAS-19(c))" — plus one additive clause "- a recorded
   deviation, not a silence", which is not new prose but a quotation of the
   style guide's own CU-084 precedent wording (`sections/pascard.md:494-495`:
   "recorded as 'a recorded deviation, not a silence' in the header").
   `LIMITATIONS.md` pascard :31 was updated to the same cross-repo wording.
3. **Secondary correction (SOURCE.md:26 truncation)**: **applied-with-deviation**.
   The truncated line ("the single export verifyMe") is gone and the full
   purpose sentence is now present at `SOURCE.md:29`, matching artifact
   `.pascard:85` verbatim. Deviation: controller commit `bc883e4b9` ("restore
   truncated SOURCE.md purpose lines") replaced the truncated line with an
   entire new `## pascard` section instead of replacing the one line, leaving
   the old section's header and artifact line as a stale duplicate fragment at
   `SOURCE.md:23-25`. See finding 2 below.

Note for the record: the residual defect in finding 1 below was **inherited
verbatim from round-1's own prescribed correction** (its grep
`source-repo: scalus3/scalus` was un-anchored and matched
`scalus3/scalus-starter`); the revise lane complied exactly with what it was
ordered to apply.

---

## The six scored classes (scored afresh)

### 1. Fidelity (blocking) — PASS, no findings

Source read in full: `@Compile object MerkleTree` — one public
`verifyMembership` (:30-36), one private `merkleUp` (:42-55); no validator,
no script purpose, no datum/redeemer, no literals for root/element/proof.
Every policy leg is recorded as inexpressible in LIMITATIONS.md (pascard
section) with line references and PAS rule ids, each re-checked against the
source and the style guide this session:

| Source leg | LIMITATIONS record | Re-verified this session |
|---|---|---|
| `blake2b_256(element)` :31; parent hashes :52-54 | :21, PAS-13 | source matches; PAS-13 (`sections/pascard.md:308-327`) — only `Context.Redeemer.Sha256` evidenced, "other hash families (`sha3_256`, `blake2b…`) — none evidenced"; my grep: `require.*blake` over ALL pascard artifacts = 0 hits, and 0 code-line blake occurrences (all hits in the 11 prior-wave files sit inside `(** … *)` headers) |
| `lengthOfByteString(proof)` :32 | :24, PAS-15(10) | match (`pascard.md:364`: evidenced field types PaymentKeyHash/Integer only) |
| `modInteger(proofLen, 33) == BigInt(0)` :33 | :22, PAS-15(11) | match (`pascard.md:365`: only comparison `>=` evidenced) |
| `merkleUp` recursion + `if offset == endOffset` base :42-55, :48 | :23, PAS-15(7)/(5)/(6) | match (`pascard.md:358-360`) |
| `indexByteString`/`sliceByteString` :50-51, `appendByteString` :53-54 | :24, PAS-15(10) | match |
| `computedRoot == root` :35 | :25, PAS-15(11) | match |
| require message strings :33, :35 | :26, PAS-07 | match — strings quoted exactly; PAS-07 (`pascard.md:196-202`): `reject` appears in no fixture/example, a failed `require` aborts |
| root/element/proof parameters, no source literals | :27, A7/PAS-21(3) | match — source carries no literal values for them; relocation alternative disclosed and dropped with its reason (header :35-42) |

- Direction semantics in the header (:12-13: direction 0 →
  `blake2b_256(hash ++ sibling)` else `blake2b_256(sibling ++ hash)`) match
  source :52-54 exactly.
- Net acceptance relation (header :65-70, LIMITATIONS :20): neither stronger
  nor weaker vs the module itself (true — a library defines no acceptance
  relation), strictly weaker (accepts a strict superset) vs any validator
  calling `verifyMembership` (true — bare accept checks nothing). Per PAS-19
  the net-relation sentence is present.
- Purpose not swapped: source declares no purpose; artifact writes no purpose
  clause (PAS-17 shell 1: "NO era clause, NO `purpose` clause — the purpose
  lives only in the provenance header", `pascard.md:435-438`), with the
  subject choice disclosed per PAS-20 (header :24-42, dropped
  relocation/instantiation alternative with its reason).
- Posture: whole-policy inexpressible → bare accept, documented fail-open
  (PAS-19(c)). PAS-19 says review sets the posture in this case
  (`pascard.md:496-498`); **this reviewer confirms the posture** — it matches
  the accepted purpose-less-library precedent shape exactly (CU-085/CU-089,
  both `purpose: none`, both clauseless bare-accept shells, verified by
  direct read), no fail-closed spelling exists on this surface (no reject
  statement, PAS-15(4); no evidenced unsatisfiable `require` form).

### 2. Surface legality (blocking) — PASS, no findings

Body verified byte-identical to the FC00 route-register exemplar modulo the
program name — my diff of the artifact tail vs
`examples/family/contracts/FC00-always-accept/pascard/port.pascard` differs
only on `program ScalusMerkleTree;` vs `program FamilyAlwaysAccept;`, and vs
accepted CU-085's shell only on `program ScalusMerkleTree;` vs
`program MerkleizedValidator;`. That is exactly PAS-17 shell 1 (clauseless
route register: `program N;` / `params Context` / `begin … end.`, no era
clause, no purpose clause) — `sections/pascard.md:434-441`. Provenance header
is the sanctioned `(** … *)` block with the plan §8-A1 fields (PAS-02,
`pascard.md:62-77`). No era clause, no purpose clause, no mint forms, no
invented syntax, no cross-family leakage, no dossier-only forms (PAS-15
grep-verified list respected). The artifact parses clean on today's route —
expected for route-register forms per the parse-gate note
(`pascard.md:375-384`) — and A3 is judged by sanction here: every form is
FC00/locked-fixture-sanctioned.

### 3. Idiomaticity (quality) — PASS, no findings

Program name `ScalusMerkleTree` derived from the unit slug in PascalCase
(PAS-14, `pascard.md:329-344`), consistent with same-org sibling CU-227's
`ScalusStarterHelloCardano`. Bare-accept clauseless body matches the accepted
purpose-less-library disposition shape (CU-085 `program MerkleizedValidator;
params Context begin accept end.` — verified by direct read). Lane id
`wave-cu-0228-pascard` follows PAS-21(2) unit-based convention (CU-229
`.pascard:116` `wave-cu-0229-pascard`, CU-230 `.pascard:102`
`wave-cu-0230-pascard`). No non-idiomatic-but-legal constructs to rewrite.

### 4. Honesty (blocking) — PASS; one residual prose inaccuracy scored under class 5

Every testable claim audited this session:

- **Blake grep claim** (header :46-48, LIMITATIONS :21): reproduced —
  `grep -rn 'require.*blake'` over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard`
  = **0** hits; all blake occurrences in the 11 prior-wave files containing
  'blake' are inside `(** … *)` header comments (0 code-line occurrences
  after the closing `*)`). Claim accurate.
- **"Accepted CU-085 / CU-089"** (header :29, :63-64, LIMITATIONS :31):
  verified — `reviews/w4-r1/CU-085-merkleized-validator-pascard/REVIEW.md`
  first line "**Verdict: ACCEPT** (plain acceptance — route parses clean)";
  `reviews/w1-r1/CU-089-validity-range-handling-pascard/REVIEW.md` first line
  "**VERDICT: ACCEPT**". Both headers carry
  `source-repo: Anastasia-Labs/aiken-design-patterns` (CU-085 `.pascard:74`,
  CU-089 `.pascard:45`) and `purpose: none (library module …)` (CU-085
  `.pascard:79`, CU-089 `.pascard:50`) — the "cross-repo
  (Anastasia-Labs/aiken-design-patterns) disposition for purpose-less
  library rows" attribution is accurate.
- **CU-227 error-string-drop precedent** (header :59-60, LIMITATIONS :26):
  verified — `CU-227 …/LIMITATIONS.md:28` records "source error strings
  dropped: failed require aborts silently (no reject channel, PAS-07)";
  CU-227×pascard verdict ACCEPT (`reviews/w3-r1/CU-227-scalus-starter-hello-cardano-pascard/REVIEW.md`,
  "W3 round 1", a6_confirmed true); CU-227 pascard `purpose: minting`
  (`.pascard:57`).
- **CU-086 ByteArray-const-in-prose precedent** (header :75-76): verified —
  CU-086 `.pascard:18,32` record the ByteArray consts in header prose.
- **"Diff-verified byte-identical to accepted CU-085's shell modulo program
  name"** (LIMITATIONS :31): reproduced by this reviewer (diff output above —
  differs only on the `program` line).
- **CU-084/CU-086 parenthetical** (header :32-34): verified — CU-084
  (`CU-084-transaction-level-minting/.pascard:42`) and CU-086 (`.pascard:45`)
  both carry `purpose: spending`.
- **VERIFICATION.md pascard record**: reproduced exactly (see class 6),
  including the honest re-gate note "(re-gated post w5-r1-revise 2026-09-30)".
- **"The source has no signers, deadlines, amounts, hash literals, or mint
  logic"** (header :70-72): true by direct read of the source.
- Header source-description line refs (:5-22) all spot-checked against the
  source this session — every one matches.

The one residual inaccuracy (CU-227 mislabeled "same-repo", finding 1 below)
is not an overstated fidelity claim, not a missing limitation, and not fake
verification data — the REJECT bar is not met, and the load-bearing half of
its sentence is true (verified below).

### 5. License/provenance (blocking) — PASS with ONE non-blocking finding

A1 fields all present and correct at `.pascard:78-89`: unit-id
`CU-228-scalus-merkle-tree`; corpus-row `CC-0228`; source-repo
`scalus3/scalus`; pin `ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`; source
path; source-sha256 `8c0f9b16…` (re-verified by me); license `Apache-2.0`
(the pinned repo's LICENSE begins "Apache License" — verified by direct
read); purpose `none (library module …)`; base-commit `2c2700dc…` (the
campaign base per the ask); date 2026-09-29 (translation date; the r1-revise
and re-gate are separately stamped in VERIFICATION.md); lane
`wave-cu-0228-pascard` (unit-based, matches the verified W5 sibling
convention); reviewer `queued (a senior review is pending; you never
self-accept)` — correct for an unaccepted artifact per PAS-21(1) and this
round's instruction.

**Finding 1 (non-blocking, class-5 prose inaccuracy).** Artifact header
`:31-32` says "the only same-repo pascard sibling, CU-227, has a minting
source". CU-227's source repo is **`scalus3/scalus-starter`** (verified
`CU-227-…pascard:52`), not `scalus3/scalus` — it is a same-organization
sibling, not same-repo. The true same-repo pascard siblings are CU-229 and
CU-230 (`source-repo: scalus3/scalus` verified at `.pascard:108` / `:94`),
both W5 contemporaries (W5-selection.md:69-71 lists 228/229/230; CU-227 is
absent), both `purpose: none (library module …)` (`.pascard:113` / `:99`).
Crucially the LOAD-BEARING half of the sentence — "no pre-W5 same-repo
(scalus) precedent exists" — is **TRUE**: my exact-match grep
`grep -l 'source-repo: scalus3/scalus$'` returns only CU-228/229/230, all
W5; and correcting the mislabel makes the header's conclusion stronger, not
weaker (CU-227 is not same-repo at all, so the absence of a same-repo
precedent is even cleaner than stated). The defect was inherited verbatim
from round-1's prescribed correction, whose un-anchored grep matched
scalus-starter; the revise lane applied the prescription exactly as ordered.
No A1 field is wrong; no fidelity, honesty, or verification claim is
inflated; the disposition (CU-085/CU-089 cross-repo precedent) is
independently verified. Not serious enough to block acceptance at this final
round. Suggested controller fix (record-only, docs pass): `:31-32` → "no
pre-W5 same-repo (scalus) precedent exists; the same-org scalus-starter
sibling CU-227 (pre-W5) has a minting source, and the same-repo siblings
CU-229/CU-230 are W5 contemporaries, not precedents".

**Finding 2 (non-blocking, companion-record hygiene).** `SOURCE.md:23-25`
carries a stale duplicate fragment: a `## pascard` heading followed by only
the Artifact line, immediately before the complete `## pascard` section at
:26-30. Cause established from the git history (read-only): commit
`bc883e4b9` ("restore truncated SOURCE.md purpose lines (CU-228/230
pascard)") replaced the truncated Purpose line with an entire new section
instead of replacing the one line (diff inspected: `- Purpose (header): none
(… the single export verifyMe` → `+ ## pascard + Artifact + full Purpose +
Provenance`). The controller-assembled companion is accurate in content (the
full purpose sentence at :29 matches artifact `:85` verbatim) but malformed
in structure. Fix: delete `SOURCE.md:23-25`. Not artifact-blocking; the
artifact itself is not affected.

Ledger note: the campaign ledgers named in the ask (campaign.lock.json,
catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
STATUS.md) do not exist at
`lode/language-family/corpus-translation-2026-09-17/` in this checkout
(directory listing: HARNESS.md, REVIEW-RUBRIC.md, reviews, sections,
STYLE-GUIDE.md, waves, WORK-ORDER-TEMPLATE.md) — same as round 1. "The
ledger records the review" is therefore not verifiable here; no ledger was
read-credited and none was written.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records command `dune exec pascard --
parse <artifact>` executed via `_build/install/default/bin/pascard`, exit 0,
mechanical state parsed-clean (re-gated post w5-r1-revise 2026-09-30), first
diagnostic `name: ScalusMerkleTree`. Reproduced by this reviewer from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.pascard
name: ScalusMerkleTree
params: [Context]
body: [accept]
EXIT=0
```

Exit and first diagnostic line match VERIFICATION.md exactly. The re-gate
after the r1 revision is honestly stamped — the recorded evidence
corresponds to the current bytes (I verified the current artifact's sha and
re-ran the gate on those bytes myself). No failure to log; nothing further
to reproduce.

---

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact (`03eec5c0…`, matches the ask) and the
   corpus source (`8c0f9b16…`, matches the ask).
2. Full read of MerkleTree.scala (57 lines); full read of the artifact (96
   lines) and companions SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Parse gate reproduction (above): exit 0, `name: ScalusMerkleTree`.
4. `grep -rn 'require.*blake'` over all pascard artifacts → 0 hits; per-file
   scan of the 11 prior-wave files containing 'blake' → all occurrences
   inside `(** … *)` headers, 0 code-line occurrences.
5. Exact-match `grep -l 'source-repo: scalus3/scalus$'` → CU-228/229/230
   only; direct read of CU-227's `source-repo:` line (scalus-starter).
6. CU-227 wave/verdict/purpose: `reviews/w3-r1/CU-227-…-pascard/REVIEW.md`
   header (W3 round 1, ACCEPT, 2026-09-27/28); CU-227 `.pascard:57`
   `purpose: minting`; CU-227 LIMITATIONS:28 (error-string drop).
7. W5 membership: `waves/W5-selection.md:69-71` (228/229/230 listed; CU-227
   absent); `reviews/w5-r1/` contains 70 dossiers, none for CU-227.
8. CU-085/CU-089 repo + purpose + verdicts (headers read directly; w4-r1 and
   w1-r1 REVIEW.md verdict lines).
9. Shell diffs: artifact tail vs FC00 `port.pascard` and vs CU-085's shell —
   each differs only on the `program` line (command output in class 2/4).
10. CU-084 (`:42`) / CU-086 (`:45`) `purpose: spending`; CU-086
    ByteArray-const-in-prose lines 18, 32.
11. Scalus pinned repo LICENSE head — "Apache License".
12. Read-only git: `git log --oneline` for the unit dir (c0069de32 →
    b78835356 → bc883e4b9) and `git show bc883e4b9` SOURCE.md diff (explains
    the duplicate fragment).
13. Read in full: style guide `sections/pascard.md` (PAS-01..PAS-21),
    REVIEW-RUBRIC.md, locked fixture
    `test/family/locked_fc01/family_vesting_claim.pascard`, FC00
    `port.pascard`.
14. Lane convention check: CU-229 `:116` / CU-230 `:102` lane fields.

## What I did NOT check

- The other four languages' artifacts and their VERIFICATION.md entries
  (cabol/adabasic/karda/cardalog) — out of scope for this pascard review;
  neither credited nor contradicted.
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) do not exist in this checkout
  (verified by directory listing); nothing recorded there is credited.
- No corpus code was executed (forbidden); no dune/make builds were run; the
  only executable invoked was the prebuilt
  `_build/install/default/bin/pascard` parse gate named by the ask.
- The Phase 8 authority
  (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
  98 KB) was confirmed present but not deep-read: the artifact uses only
  route-register forms whose sanction is fully settled by the style guide,
  the locked fixture, and FC00; no Phase 8-specific form is in play.
- Translator/reviser self-reports were not requested and not reconstructed
  (plan §9); SOURCE.md/LIMITATIONS.md claims were audited against the
  artifact, the source, the style authorities, the review dossiers, and my
  own greps only.
- CU-229/CU-230 artifacts were not reviewed (separate cells with their own
  round-2 reviews); they appear here only as facts bearing on CU-228's
  header claims.
- Did not verify the 2026-09-28 Kimi-exhaustion event itself; reviewer
  identity is taken from the ask's direction.

## Verdict

**ACCEPT — FINAL (W5 round 2).** Fidelity complete and honestly recorded
(every source leg traced or limitation-recorded, all line refs and PAS ids
re-verified); surface fully sanctioned (PAS-17 shell 1, byte-identical to
FC00 modulo program name) and parse-clean (reproduced: exit 0,
`name: ScalusMerkleTree`, matching VERIFICATION.md); idiomatic per
PAS-14/FC00/CU-085 precedent; A1 provenance fields complete and correct
(source sha and license re-verified); parse evidence recorded and
reproduced, including the honest post-revise re-gate stamp. Two residual
defects are recorded as NON-BLOCKING findings for the controller's record:
(1) the inherited CU-227 "same-repo sibling" mislabel at `.pascard:31-32`
(CU-227 is scalus3/scalus-starter; the load-bearing "no pre-W5 same-repo
precedent exists" half is TRUE and was verified by exact-match grep;
correcting the label strengthens the header's conclusion); (2) the stale
duplicate `## pascard` fragment at `SOURCE.md:23-25` left by the controller's
restore commit bc883e4b9. Neither rises to "serious enough to block
acceptance" at this final round, and neither touches the artifact's
translation substance, its A1 block, or its verification data.
a6_confirmed: **true** (plain-accept path — route parses clean; there is no
route rejection to reproduce).
