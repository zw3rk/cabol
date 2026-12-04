# W7 r1 senior review — CU-129-muesliswap-myield-contracts × pascard

**Verdict: ACCEPT** (a6_confirmed = true — every form used is route-register
sanctioned; parse evidence reproduced: exit 0, first diagnostic
`name: MuesliswapMyieldContracts`)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); W7 review round 1, campaign plan T-21.
- Date of review session: 2026-10-02 (wave-pinned artifact date 2026-09-30).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.pascard`
  — sha256 `fe04b36ef869927412351aadf94f5bf6bd5aea8bbf22112593c14905c7be6c07`
  (verified this session, matches the ask and coverage.jsonl).
- Source of record: `Minting.hs` at pin ece98ab609a9c11f5329f5532038fb33504aaa73
  — sha256 `0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616`
  (verified this session, matches the ask, units.jsonl, catalogue-map.jsonl);
  read in full (105 lines).

## Six scored classes

### 1. Fidelity (blocking) — PASS

Source policy (`Minting.hs:83-105`) has three legs; disposition in the artifact:

- **signedByOwner (unconditional conjunct of both branches)** — carried exactly:
  `require Context.Tx.SignedBy(owner);` over the real source PKH
  `a3f48e41257bd2dcd704ae173e1d25066d23d291d0b8a69c13522274`
  (artifact:106 == Minting.hs:79, byte-identical 56-hex). Verified the
  conjunct claim against Minting.hs:86 (burn arm) and :88 (mint arm) — the
  signature is required in both, so carrying it alone and exactly is correct.
- **nOfMYield singleton-composition leg (:97-102)** — dropped, recorded
  (LIMITATIONS pascard bullet 1) with fail-open direction and the
  MintsExactlyOne/AuthoritySpent non-fabrication rationale; the cited CU-137
  reasoning exists verbatim in CU-137's header (lines 20-23). No silent
  simplification.
- **Deadline leg (:88)** — dropped, recorded (bullet 3). I verified the
  decisive semantics myself: vendored
  `repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:430-431`
  reads `after h (Interval _ t) = upperBound h > t` — the header's citation is
  verbatim accurate and the upper-bound-fence reading is correct. The repo's
  own README.md:3 independently corroborates ("Minting must happen before the
  deadline (set to August 27, 2022, 15:00:00 GMT)"). `StartsAfter` would
  indeed invert the fence (lower-bound at/after deadline vs the source's
  range-strictly-before deadline) — not using it was correct.
- Deadline/token-name literals feed only dropped legs and are recorded in
  header prose, not as dead consts (CU-128 convention, verified at
  CU-128 `.pascard:81`); hex `4d5949454c44` = "MYIELD" and 1661612400000 ms
  = 2022-08-27T15:00:00Z both re-derived this session (`date -u -d @1661612400`).
- Purpose minting preserved (A9): header `purpose: minting` + clause
  `purpose minting` against source `MintingPolicy` (Minting.hs:62).
- Net acceptance relation stated per PAS-19 ("strictly weaker than the
  source") — verified sound: no source-accepted transaction lacks the owner
  signature, so none is rejected by the artifact.
- Every source line reference in the header prose checked against Minting.hs
  (:49-53, :57-59, :63, :69-81, :76-81, :79, :80, :83-105, :85, :86-90,
  :88-90, :92-94, :97-102, :99-100, :104-105, :72-74, :59) — all accurate.

### 2. Surface legality (blocking) — PASS

- Shell is PAS-17.2 exactly (params-before-purpose, no era clause):
  `program`(:103) / `params Context`(:104) / `purpose minting`(:105) /
  `const`(:106) / `begin`(:107) — the FC04 canonical minting arrangement
  (FC04 `port.pascard:1-4` is this exact clause order with `purpose minting`).
- `const owner: PaymentKeyHash = "<56-hex>";` + `require Context.Tx.SignedBy(owner);`
  is the FC02 idiom character-for-character (FC02 `port.pascard:3,6`; PAS-08).
- `require …;` then final bare `accept` then `end.` — PAS-07/FC04 punctuation
  exact; no `and`/`or` compounds, no `if`, no loops, no reject.
- No locked-register forms (no `uses`, no `plutus v3`, no typed params, no
  `var`/`as`), no invented syntax, no cross-language leakage, no
  dossier-only forms. One program per file; single .pascard in the unit dir.
- Route behavior correctly NOT used as the legality test: this is a
  route-register artifact and it parses clean (see class 6), which is the
  expected route-register outcome per the style guide's parse-gate note.
- Subject disclosure (CLG-18/PAS-20 family): the row's single on-chain
  subject (Minting.hs) is translated under `purpose: minting`, consistent
  with all five unit languages' headers (SOURCE.md) — no subject divergence
  for this cell. Posture divergence across the unit's languages
  (pascard expressible-subset vs adabasic fail-closed vs karda comment-only)
  is a controller reconciliation item per the ask, not a per-cell defect.

### 3. Idiomaticity (quality) — PASS

- Program name `MuesliswapMyieldContracts` derived from the unit slug in
  PascalCase (PAS-14); lowercase const `owner`; lowercase keywords.
- Body reads exactly like FC04 minus the mint guards the surface cannot
  express, i.e. the canonical minimal minting shell plus the FC02 signer
  const; campaign `(** … *)` banner present (PAS-02).
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (pascard sections) audited:

- Provenance pins/digests: verified independently (see header block above).
- All three pascard capability-gap bullets: verified against the source and
  the authorities (class 1). Cited precedents all exist and say what is
  claimed: CU-138 `.pascard:32-40` (upper-bound mapping, verified by read),
  CU-204 `.pascard:31-32` (no before-form / no boolean operators, verified
  by grep), CU-137 (MintsExactlyOne reasoning, verified by read), CU-128
  `.pascard:81` (no-dead-const convention, verified by grep).
- "License is 'unknown' exactly as the work order pins … corpus record
  empty": verified — catalogue-map.jsonl CC-0129 carries
  `license: unknown`, disposition `deferred-license-unverified`, reason
  "no LICENSE file at pinned commit ece98ab609a9"; the repo checkout root
  indeed has no LICENSE file (listed this session).
- VERIFICATION.md pascard section (exit 0 / parsed-clean / diagnostic)
  reproduced exactly this session (class 6).
- No overstated fidelity, no missing limitation, no fake verification data.
  The records are, if anything, more precise than the campaign norm and
  every precision checked out.

### 5. License/provenance (blocking) — PASS

All 12 A1 header fields present at the artifact top in canonical token order
(same order as CU-137's block and CU-005's keys-top arrangement):
unit-id / corpus-row (CC-0129) / source-repo / source-commit / source-path /
source-sha256 / license (unknown) / purpose (minting) / base-commit / date
(2026-09-30) / lane (`w7-cu-0129-pascard`, matching coverage.jsonl exactly) /
reviewer (`queued` — correct: this is r1, no earlier review round).
Every value verified against units.jsonl and catalogue-map.jsonl of record.
License disclosure judged per the ask (W7 user-ruling promotion): the header
discloses the empty corpus record and records `unknown` verbatim — accurate
and complete; the underlying license question was settled by the user on
2026-09-30 and is not re-litigated here.

### 6. Parse evidence (blocking) — PASS

Command run this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.pascard
```

Output: `name: MuesliswapMyieldContracts` / `params: [Context]` /
`body: [require; accept]`, **exit 0** — reproducing VERIFICATION.md's pascard
entry (exit 0, parsed-clean, first diagnostic `name: MuesliswapMyieldContracts`)
exactly. A6: every locked-surface form used is authority-sanctioned (class 2)
and there is no parse failure to log — a6_confirmed = true (route-register
artifact parses, as the style guide's parse-gate note expects).

## Controller r1 gate fix — audited, no finding introduced or masked

The disclosed fix moved the 12-key provenance block to the comment top and
relocated the terminator to the prose end. Audit performed on the FINAL bytes:

- Structure: one well-formed `(** … *)` block, opens at line 1 column 1,
  exactly one `*)` in the file (grep count = 1), prose coherent end-to-end
  with no truncation; parses clean post-fix (reproduced).
- Values: all 12 keys match units.jsonl / coverage.jsonl of record; no drift,
  no duplicates, no loss detectable.
- Digest: coverage.jsonl's `artifact_sha256` (fe04b36…) matches the on-disk
  final bytes — consistent with "digests re-taken post-fix".
- Precedent: prior-wave accepted pascard artifacts are genuinely mixed on
  intra-comment key position — CU-005 keys-top (`unit-id:` at line 2),
  CU-019 (`:24`) and CU-201 (`:18`) prose-first. PAS-02 requires the leading
  `(** … *)` block and the A1 fields but pins no intra-comment order; the fix
  normalizes to the CU-005 arrangement. Both arrangements are
  accepted-precedent shapes; a comment-position edit cannot change the
  parse outcome or the body policy. No finding introduced or masked.

## Findings

None blocking. Non-finding notes for the record:

1. Header prose describes the CU-137 sibling shape as "consts + bare guard";
   CU-137 itself uses an inline hex literal with no `const` declaration.
   Trivially loose descriptor of shape kinship; no policy content. No action.
2. Unit-level posture divergence (pascard weaker / adabasic fail-closed /
   karda comment-only) — controller reconciliation item per the ask, not a
   per-cell defect.
3. Campaign-wide: key-block position inside the PAS-02 banner should
   eventually be pinned one way (accepted precedent is mixed); this artifact
   now sits on the CU-005 side. Controller housekeeping, not an artifact fix.

## Checks run (all this session, from the repo root unless noted)

1. `shasum -a 256` on the artifact and the corpus Minting.hs — both match.
2. Full reads: Minting.hs (105 lines), artifact (110 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md,
   locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`,
   FC04/FC02 `port.pascard`, CU-137 pascard.
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0,
   `name: MuesliswapMyieldContracts` (gate reproduced).
4. `grep` of vendored `Interval.hs` → `after`/`before` at :425-431.
5. `date -u -d @1661612400` → 2022-08-27T15:00:00Z.
6. README.md:3 read (fence direction, owner PKH, deadline, MYIELD).
7. Repo-root listing at the pin → no LICENSE file.
8. units.jsonl / catalogue-map.jsonl / coverage.jsonl greps for CU-129 —
   values, lane id, controller_fix, review state.
9. Precedent greps/reads: CU-138 `.pascard:32-40`, CU-204 `.pascard:31-32`,
   CU-128 `.pascard:81`, CU-005/CU-019/CU-201 key-block positions.
10. `git log --oneline -- <artifact>` → single commit 0851e64b7 (see below);
    `git status` clean for the unit directory.
11. Comment-form scan: one `*)`, no `--`/`#` forms.
12. Phase 8 authority grep (purpose declaration language) — nothing
    contradicting the sanctioned forms.

## What I did NOT check

- A pre-fix vs post-fix byte diff of the controller edit: impossible — the
  path has a single commit (0851e64b7) already carrying the fixed state; no
  pre-fix bytes exist in git. Audited the final bytes and the records instead
  (section above).
- The four sibling-language cells' internal claims (this is a per-artifact
  pascard review; sibling sections of the shared companions were read as
  context only and credited as nothing).
- The "5/5 provenance_ok" lane self-reports for non-pascard lanes
  (controller-assembled; not proof, not re-verified).
- The repo's own legacy plutus-apps `Ledger.after` re-export source (absent
  from the corpus checkout; the corpus-vendored Interval.hs read plus the
  repo README independently ground the fence direction — and the pascard
  record honestly labels its ground as "corpus-vendored").
- Whether the sibling MuesliSwap pool repo is GPL-3.0 (color claim in
  LIMITATIONS, non-load-bearing).
- No corpus code was executed; no builds; no writes outside this dossier.
