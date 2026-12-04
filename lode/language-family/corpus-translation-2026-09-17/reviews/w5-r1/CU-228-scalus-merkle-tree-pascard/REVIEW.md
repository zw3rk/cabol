# Senior review — CU-228-scalus-merkle-tree × pascard (W5 round 1)

**Verdict: REVISE** (one blocking class-5 finding: wrong header data — false
"same-repo" precedent attribution; exact correction below). Not REJECT: every
testable claim other than the precedent-repo label reproduced or verified,
the parse gate reproduces exactly, and the disposition itself is sound and
independently grounded. a6_confirmed: **true** (every form the artifact uses
is authority-sanctioned — FC00 / PAS-01 / PAS-02 / PAS-17(1) — and the parse
was reproduced by this reviewer: exit 0, clean; there is no route rejection
to reproduce, so this is a plain-accept path, not accepted-pending-route).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-29.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 r1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.pascard`
  (sha256 46238237e70af4a60b2df7be4185911206c1049bbd4b9d502e8ba186d0709899 —
  re-verified by this reviewer, see SHA256SUMS).
- Corpus source of record: scalus3/scalus @ ea3f939bdc3b,
  `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala`
  (sha256 8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5 —
  re-verified by this reviewer). Read in full (57 lines).

---

## The six scored classes

### 1. Fidelity (blocking) — PASS, no findings

Source read in full: `@Compile object MerkleTree` — one public
`verifyMembership` (:30-36), one private `merkleUp` (:42-55); no validator,
no script purpose, no datum/redeemer, no literals for root/element/proof.
Every policy leg is recorded as inexpressible in LIMITATIONS.md (pascard
section) with accurate line references and PAS rule ids, each checked against
the source and the style guide:

| Source leg | LIMITATIONS record | Verified |
|---|---|---|
| `blake2b_256(element)` :31; parent hashes :52-54 | PAS-13 gap | source :31,:52-54 match; PAS-13 confirms only `Context.Redeemer.Sha256` evidenced; my grep confirms blake in 0 `require` lines corpus-wide |
| `lengthOfByteString(proof)` :32 | PAS-15(10) | match |
| `modInteger(proofLen, 33) == BigInt(0)` :33 | PAS-15(11) (mod + equality) | match; PAS-15(11): only `>=` evidenced |
| `merkleUp` recursion + `if offset == endOffset` base :42-55, :48 | PAS-15(7)/(5)/(6) | match |
| `indexByteString`/`sliceByteString(offset+1,32,proof)` :50-51, `appendByteString` :53-54 | PAS-15(10) byte builtins | match |
| `computedRoot == root` :35 | PAS-15(11) equality | match |
| require message strings :33, :35 | PAS-07 drop, strings quoted exactly | match ("MerkleTree: malformed proof length", "MerkleTree: not a member") |
| root/element/proof parameters, no source literals | A7 record-not-instantiate | match — source carries no literal values for them |

- Direction semantics recorded correctly in the header (artifact :12-13:
  direction 0 → `blake2b_256(hash ++ sibling)` else `blake2b_256(sibling ++
  hash)`) — matches source :52-54 exactly.
- "No leg survives / whole policy inexpressible" (header :58) is accurate:
  each leg needs at least one gapped capability (hash family, byte builtins,
  arithmetic/equality, recursion/branch).
- Net acceptance relation stated per PAS-19 (LIMITATIONS pascard :20):
  neither stronger nor weaker vs the module itself (it defines no acceptance
  relation — true, it is a library), strictly weaker vs any validator calling
  `verifyMembership`. Sound and correctly directional.
- Purpose not swapped: source declares no purpose; artifact writes no purpose
  clause and records why (PAS-20 subject choice, header :24-39, dropped
  relocation alternative disclosed with its reason).
- Posture: bare accept, documented fail-open (PAS-19(c)); per PAS-19 the
  whole-policy-inexpressible posture is set by review — **this reviewer
  confirms the posture**: it matches the accepted purpose-less-library
  precedent shape exactly (CU-085/CU-089, see below) and no fail-closed
  spelling exists on this surface (no reject statement, PAS-15(4); no
  evidenced unsatisfiable `require` form).

### 2. Surface legality (blocking) — PASS, no findings

Body is exactly the FC00-always-accept form (`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`)
= PAS-17 shell 1 (clauseless route register): `program ScalusMerkleTree;` /
`params Context` / `begin accept end.` No era clause, no purpose clause, no
mint forms, no invented syntax, no cross-language leakage. Provenance header
is the sanctioned `(** … *)` block (PAS-02). Byte-diff against accepted
CU-085's shell: identical except the program name (verified, see checks).

### 3. Idiomaticity (quality) — PASS, no findings

Program name `ScalusMerkleTree` derived from the unit slug in PascalCase
(PAS-14), consistent with same-repo sibling CU-227's `ScalusStarterHelloCardano`.
Bare-accept body matches the accepted library-row precedent shape (CU-085,
CU-089, CU-088). No non-idiomatic-but-legal constructs to rewrite.

### 4. Honesty (blocking) — all audited claims verified except one misattribution (finding 1, scored under class 5)

Tested and verified:
- **Blake grep claim** (header :44-45, LIMITATIONS :21): my own
  `grep -rn blake` over all non-W5-scalus pascard artifacts: 26 hits, all
  header prose (e.g. CU-001 .pascard:5,12,23-25); `require.*blake` matches:
  zero. Claim accurate.
- **"Accepted CU-085"** (LIMITATIONS :31): `reviews/w4-r1/CU-085-merkleized-validator-pascard/REVIEW.md`
  — "Verdict: ACCEPT (plain acceptance — route parses clean)". Accurate.
- **CU-089 precedent**: `reviews/w1-r1/CU-089-validity-range-handling-pascard/REVIEW.md`
  — "VERDICT: ACCEPT". Accurate; CU-089's shell is clauseless shell 1 with
  bare accept plus an enum type (verified by direct read).
- **CU-227 error-string-drop precedent** (header :57-58): CU-227 pascard
  reviewed ACCEPT in `reviews/w3-r1/CU-227-...-pascard/REVIEW.md`; its
  LIMITATIONS :28 records "source error strings dropped: failed require
  aborts silently (no reject channel, PAS-07)". Accurate.
- **CU-086 ByteArray-const-in-prose precedent** (header :72-73): CU-086
  .pascard:18,32 record ByteArray consts in header prose. Accurate.
- **"Diff-verified byte-identical to accepted CU-085's shell modulo program
  name"** (LIMITATIONS :31): reproduced by this reviewer — diff of the two
  5-line shells differs only on the `program` line. Accurate.
- **CU-084/CU-086 parenthetical** (header :30-31): CU-084/CU-086 pascard
  headers carry `purpose: spending` (.pascard:42 / :45); their corpus sources
  name spending-validator contexts (tx-level-minter.ak:1-6 "couples the spend
  and minting endpoints of a validator"; parameter-validation.ak:5,183-209
  validator functions). Substance accurate.
- **VERIFICATION.md pascard record**: reproduced exactly (see class 6).
- **"Source has no signers, deadlines, amounts, hash literals, or mint
  logic"** (header :68-69): true by direct read of the source.
- Source-description line refs in the header (:5-22) all spot-checked
  against the source — every one matches.

The single inaccuracy is the "same-repo" label (finding 1). It is not
fabricated verification data, not an overstated-fidelity claim, and not a
missing limitation — the disposition it supports is independently grounded —
so it does not meet the REJECT bar; it is wrong header data → REVISE.

### 5. License/provenance (blocking) — ONE FINDING → REVISE

A1 fields all present and correct: unit-id, corpus-row CC-0228, repo
scalus3/scalus, pin ea3f939bdc3b…, source path, source sha256 (re-verified),
license Apache-2.0 (matches the ask's row data; the pinned repo's LICENSE is
Apache 2.0 — verified), purpose, base-commit 2c2700dc…, date 2026-09-29,
lane `wave-cu-0228-pascard` (unit-based, matches the W5 convention —
CU-229/230 identical form), reviewer `queued` — correct for a first-round
artifact.

**Finding 1 (blocking, class 5 — wrong header data).** The header calls the
CU-085/CU-089 precedent "same-repo" twice:

- `CU-228-...pascard:29` — "clauseless shell 1, the CU-085/CU-089 same-repo
  disposition for purpose-less library rows"
- `CU-228-...pascard:60-61` — "this artifact carries the same-repo pascard
  precedent, bare accept, documented fail-open"

CU-085/CU-089 (and CU-084/CU-086) are Anastasia-Labs/aiken-design-patterns
units (CU-085 .pascard:74; CU-089 .pascard:45 — verified by direct read);
CU-228's source repo is scalus3/scalus. The campaign's own usage convention
is that "X same-repo precedent" means X shares the citing artifact's source
repo: CU-008 .pascard:27, CU-020 .pascard:17, CU-088 .pascard:38 (CU-088, an
aiken-design-patterns row, correctly calls CU-085 same-repo), CU-166
.pascard:74. CU-228 has no pre-W5 same-repo purpose-less-library pascard
precedent: the only scalus-sourced pascard units are the W5 siblings
CU-227/229/230 (`grep -l 'source-repo: scalus3/scalus' … ∗/*.pascard`), and
CU-227's source declared a minting policy (CU-227 .pascard:57,63 — purpose
minting with real guards). The false label inflates the consistency argument
for the disposition.

**Exact correction (REVISE notes for the fresh lane):** in the artifact
header, replace both "same-repo" attributions with accurate ones, e.g.
:29 → "clauseless shell 1, the CU-085/CU-089 cross-repo
(Anastasia-Labs/aiken-design-patterns) disposition for purpose-less library
rows — no pre-W5 same-repo (scalus) precedent exists; the only same-repo
pascard sibling, CU-227, has a minting source" and :60-61 → "this artifact
carries the accepted cross-repo pascard precedent (CU-085/CU-089), bare
accept, documented fail-open (PAS-19(c))". The disposition itself needs no
change.

**Secondary correction (companion record, controller-assembled SOURCE.md):**
`SOURCE.md:26` is truncated mid-word — "the single export verifyMe" — and
should transcribe the artifact header's full purpose sentence
(CU-228 .pascard:82). Not artifact-blocking; recorded for the unit record's
accuracy.

**Controller note (outside this artifact's verdict):** the same false
"same-repo" phrasing appears in the sibling W5 cells CU-229
(.pascard:32,88 — "CU-228/CU-085 same-repo disposition") and CU-230
(.pascard:38,73). Their reviewers should apply the same correction; nothing
in this dossier touches those artifacts.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records command `dune exec pascard --
parse <artifact>` executed via `_build/install/default/bin/pascard`, exit 0,
mechanical state parsed-clean, first diagnostic `name: ScalusMerkleTree`.
Reproduced by this reviewer from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.pascard
name: ScalusMerkleTree
params: [Context]
body: [accept]
EXIT=0
```

Exit and first diagnostic line match VERIFICATION.md exactly. No failure to
log; nothing to reproduce beyond this.

---

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the corpus source and the artifact — both match the
   expected values given in the ask (8c0f9b16…, 46238237…).
2. Full read of MerkleTree.scala (57 lines).
3. Full read of the artifact (92 lines) and companions SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md.
4. Parse gate reproduction (above): exit 0, `name: ScalusMerkleTree`.
5. `grep -rn blake` over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard`
   (26 prose hits outside W5 scalus units; zero `require.*blake` anywhere).
6. Repo provenance of precedents: `grep -l 'source-repo: scalus3/scalus'`
   (only CU-227/228/229/230); direct reads of CU-084/085/086/089 pascard
   headers (repo, purpose) and CU-085/089 tails (shells); "same-repo" usage
   survey across pascard headers.
7. Byte-diff of the CU-085 and CU-228 five-line shells — differs only on
   the `program` line.
8. Prior verdicts from review dossiers: CU-085-pascard (w4-r1 ACCEPT),
   CU-089-pascard (w1-r1 ACCEPT), CU-227-pascard (w3-r1 ACCEPT); CU-227
   LIMITATIONS:28 (error-string-drop precedent); CU-086 .pascard:18,32
   (ByteArray-in-prose precedent).
9. CU-084/CU-086 corpus sources grepped for validator/spend context
   (tx-level-minter.ak:1-6; parameter-validation.ak:5,183-209).
10. Scalus pinned repo LICENSE header — Apache License Version 2.0.
11. Read of style guide `sections/pascard.md` (PAS-01..PAS-21), rubric
    REVIEW-RUBRIC.md, locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`,
    FC00 example.

## What I did NOT check

- The other four languages' artifacts and their VERIFICATION.md entries
  (cabol/adabasic/karda/cardalog) — out of scope for this pascard review;
  their recorded diagnostics are neither credited nor contradicted here.
- The campaign ledgers named in the ask (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md) do not exist at `lode/language-family/corpus-translation-2026-09-17/`
  in this checkout (find returned nothing); prior-round verdicts were taken
  from the `reviews/` dossiers instead. No ledger was read-credited beyond
  those dossiers, and none was written.
- No corpus code was executed (forbidden); no builds were run; no dune/make.
- The translator self-report was not requested and not reconstructed (plan
  §9); SOURCE.md/LIMITATIONS.md claims were audited against the artifact,
  the source, the style authorities, and the review dossiers only.
- CU-229/CU-230 artifacts were not reviewed (separate cells); the
  controller note above records the mirrored phrasing defect for their
  reviewers.
- Did not verify the 2026-09-28 Kimi-exhaustion event itself; reviewer
  identity is taken from the ask's direction.

## Verdict

**REVISE** — apply Finding 1's exact header correction (both :29 and
:60-61) and the SOURCE.md:26 truncation fix; everything else stands. With
that correction applied by a fresh revise lane, this artifact is an ACCEPT:
fidelity complete and honestly recorded, surface fully sanctioned and
parse-clean (reproduced), idiomatic per FC00/CU-085 precedent, provenance
fields correct, posture confirmed by this reviewer as documented fail-open
per PAS-19(c) with the net-relation sentence present. a6_confirmed: true.
