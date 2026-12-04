# Senior review — CU-166-plinth-plutarch-comparison-certifying-vo × pascard (W5 r1)

VERDICT: ACCEPT
a6_confirmed: true (every form authority-sanctioned; parse reproduced by this reviewer, exit 0 — no route rejection, so this is a plain ACCEPT, not accepted-pending-route)

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after
the Kimi allowance was exhausted. Date 2026-09-29. Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review round 1 (campaign plan T-21). Reviewer is
not the author lane; the translator self-report was neither requested nor reconstructed — only
the controller-assembled SOURCE.md / LIMITATIONS.md were audited, and none of their claims was
credited as proof without independent verification.

Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.pascard
sha256 66352443331ad51570d2410f5cce220f0f1002f54d7e9f178aa0db9af2e119ee — re-verified this session (matches the ask's pin).

---

## Findings

No blocking findings in any of the six rubric classes. Two non-blocking observations recorded
for the controller; neither requires a revise round.

### F-1 (non-blocking, precision nit — honesty class, not a breach)
Header line 37 cites "pool/committee/resign negatives, driver :201-204+". In
test/Certifying/Test/Certifying.hs the bench list at :201-204 names only the no-confidence,
stake-pool and pool-register reject scenarios; the committee negative is a test case at :187
and the resign (TxCertResignColdCommittee) negative exists only inside the conformance
generator at :244. The trailing "+" hedges this and the load-bearing fact is the source's own
default-false arm (Certifying.hs:77), which I verified directly, so this is citation looseness
in corroborative material, not a misstatement of policy. No correction required.

### F-2 (non-blocking, recorded for completeness — controller gate fix audit)
The disclosed controller r1 normalization ("unwrapped the wrapped purpose header value onto one
line") cannot be diffed against the pre-fix bytes: the artifact has exactly one commit
(c0069de32, "controller r1 gate passed") and the pre-fix working-tree state was never committed.
I audited the FINAL bytes instead: the purpose value at artifact:101 is one coherent line whose
content matches the same-repo sibling CU-162's pattern exactly ("purpose: … this surface has no
certifying purpose clause - gap 13 - so the clauseless shell carries the purpose in this header
only, never swapped to spending"); all twelve A1 fields (artifact:94-105) are single-line and
single-occurrence — no duplication (CU-162's duplicated trailing field block is absent here, so
the fix left this artifact cleaner than its sibling); no join artifacts (the only double spaces
in the file are the 3-space field-block indentation); the narrative (artifact:1-93) is complete
with no truncated sentence; the file is pure printable ASCII, 113 lines. The normalization
preserves the lane's expressed policy (certifying purpose, clauseless shell, never swapped to
spending) and I found no finding introduced or masked by it. Recorded as verified-on-final-bytes
only.

---

## The six scored classes

### 1. Fidelity (blocking) — PASS
Source read in full (91 lines) and hash-verified. Every policy-bearing element traced:

- Entry narrowing: PCertifyingScript match, perror on every other ScriptInfo (Certifying.hs:88-90)
  → no certifying script-info view on this surface; recorded (LIMITATIONS.md:19, "certifying
  script-info view unexposed (only SpendingScript downcast is evidenced, PAS-05)"). Under the
  artifact's reject-all posture non-certifying contexts are also rejected — consistent direction.
- Certificate dispatch: pasConstr decomposition (:61-63), index 0 accepts outright (:66), index 1
  → pisEntirelyAfter (:67), indices 2/3 → pisDelegateToAbstain on the certificate's second field
  `phead # (ptail # certFields)` (:69-75), default False (:77) — all traced in the header
  (artifact:19-37) with accurate line citations (each checked against the source), all recorded
  unrendered (LIMITATIONS.md:18-20).
- Time-fence operator strictness: closed bound `time #> threshold`, open bound `time #>= threshold`
  (:38), PNegInf → False (:39), PPosInf → True (:40), upper bound unread (:33) — header records
  each arm with correct citations (artifact:23-29, 58-65); the PAS-16 strict-StartsAfter mapping
  is recorded-not-rendered (LIMITATIONS.md:21) and the +inf vacuous-pass divergence is recorded
  as a fail-closed subclass (LIMITATIONS.md:22). Correct: the finite arms are arm-for-arm the
  vodka derivation pinned strict by PAS-16.
- Delegation payload check: delegIdx #== 1 (:47-48), DRep constr index 1 (:49-51) — recorded
  (LIMITATIONS.md:19); the header's twin corroboration (DelegVote DRepAlwaysAbstain,
  CertifyingPlinth.hs:48-50; DelegStakeVote fails — driver negatives at test/Certifying/Test/
  Certifying.hs:135-143, exercised :181/:184) verified against both files.
- Expiration parameter: redeemer-slot first script argument, pasInt (:85), driver apply order
  [expiration, ctx] (:156) — verified verbatim at test/.../Certifying.hs:156
  (`applyArguments script [PlutusTx.toData exp, PlutusTx.toData ctx]`). No carrier on this
  surface; datum relocation correctly declined (a certifying validator consumes no datum) and no
  expiration literal invented (artifact:47-54, LIMITATIONS.md:20) — the PAS-21(3)/A7 discipline.
- Redeemer: the source dispatches no redeemer constructor (bare integer, :85), so no enum is
  declared and PAS-18 raises no wire position (artifact:65-68, LIMITATIONS.md:23) — correct
  reading. The trust-model inversion (re-casting the ledger-authenticated certificate dispatch
  as a submitter-chosen redeemer enum) is explicitly rejected and recorded (artifact:44-47,
  LIMITATIONS.md:24) — correct; that rendering would be fail-open.
- Purpose: certifying, carried in the header only, never swapped (artifact:101) — the source is
  a certifying validator; A9 satisfied. No silent simplification: the single rendered guard is
  explicitly labeled an instantiation placeholder, not a source value (artifact:81-85), and the
  net acceptance relation (strictly stronger, disclosed liveness loss) is stated in both the
  header (artifact:87-92) and LIMITATIONS.md:25 — the PAS-19 requirement.

### 2. Surface legality (blocking) — PASS
Body (artifact:107-113) is seven lines, every one sanctioned by the route register (one of the
two evidence registers, style guide PAS-01): `program N;` + `params Context` (FC00-always-accept/
pascard/port.pascard:1-2), `const signatory: PaymentKeyHash = "<56 hex>";` (FC02-hello-owner/
pascard/port.pascard:3 — verified 56 hex chars by measurement), `require Context.Tx.SignedBy(
signatory);` (FC01-vesting/pascard/claim.pascard:8, FC02:5), final bare `accept` (FC00:4, PAS-07),
`end.` (FC00:5). Shell is PAS-17(1) clauseless route register — no era clause, no purpose clause,
exactly as the style guide pins for a purpose the surface cannot spell (PAS-15(13): purposes
other than spending/minting are unexercised; PAS-17(1): "the purpose lives only in the
provenance header"). Const inside the clauseless shell is FC02-exact (FC02 is itself a
clauseless shell carrying a const). Grep confirms no `plutus v3`, no `uses`, no `purpose`
clause, no `type`/`var`/`case`/`reject(`/`:=`/`as` forms in the body — the only grep hits are
inside the `(** … *)` header narrative. No cross-language leakage, no invented syntax, no FC04
minting forms (not a minting unit). No v3-pragma-plus-mint-forms composition risk.

### 3. Idiomaticity (quality) — PASS
- Program name `PlinthPlutarchComparisonCertifyingVo` derived from the unit slug in PascalCase
  (PAS-14), matching the same-repo W1 precedent `PlinthPlutarchComparisonVestingSpend`
  (CU-164 .pascard:75).
- Lowercase typed scalar const `signatory` (PAS-14), the same identifier choice as the same-wave
  governance siblings (CU-143 .pascard:130, CU-162 .pascard:86).
- One require per line, final bare accept, no semicolon (PAS-07).
- Header layout (narrative, then the A1 field block, closing `reviewer: queued *)`) matches the
  same-repo W1 precedent CU-164 .pascard:62-73 exactly.
- Posture idiom: PAS-19(b) fail-closed on the PAS-21(3) 56-zero placeholder, following the W5
  governance convention (CU-143 .pascard:95-106, applied by same-repo CU-162 .pascard:63-78) —
  both read this session; consistent conventions, no unjustified deviation. Lane id
  `w5-cu-0166-pascard` (artifact:104) matches the campaign-wide wN-cu-NNNN-pascard form in force
  since W1 (CU-164 .pascard:72 `w1-cu-164-pascard`), not a deviation.

### 4. Honesty (blocking) — PASS
Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was audited; none
overstates. Verified this session: source sha256 (recomputed, matches), twin sha256 aa4f39ee…
(recomputed over CertifyingPlinth.hs, matches artifact:7-8), every source-line citation listed
in class 1 above (checked in-file), driver citations :156 / :145-147 (negUnregisterAlways, the
`always`-range negative, exercised at :177) / :135-143 (DelegStakeVote negatives) — see F-1 for
the one loose ":201-204+" citation; "the pinned snapshot carries no license text - the cabal
declares BSD-3-Clause" (artifact:100) — verified: no LICENSE/COPYING file at the pinned repo
root, `license: BSD-3-Clause` in plinth-plutarch-paper-code.cabal, and the corpus
licenses/seungheonoh/plinth-plutarch-comparison/ directory is empty; the corroborative claim
"the unit's adabasic sibling states the same empty-acceptance relation" (artifact:91-92) —
verified at CU-166-…abas:93 ("empty acceptance set; strictly stronger than the source"); the
pascard lane's prediction "route-register forms expected to parse" (LIMITATIONS.md:27) — borne
out by my own parse run. The counterfactual surface-semantics claim ("the surface guard rejects
non-finite bounds", LIMITATIONS.md:22) concerns a guard that is not rendered and is subsumed by
the reject-all posture — nothing rides on it; noted under "not checked". No fabricated
verification data: the controller-recorded parse result in VERIFICATION.md was independently
reproduced exactly.

### 5. License/provenance (blocking) — PASS
All twelve A1 fields present, single-line, single-occurrence (artifact:94-105): unit-id, corpus-row
CC-0166 (verified against corpus manifest/contracts.jsonl row CC-0166 — repo, "Script purpose:
Certifying", Governance delegation all match), source-repo, source-commit e2153266… (pin verified
by content hash), source-path, source-sha256 (recomputed, matches), license BSD-3-Clause
(permissive — no A8 hygiene issue; in-snapshot evidence is the cabal declaration, honestly
qualified in the header), purpose certifying, base-commit 2c2700dc… (matches the ask), date
2026-09-29, lane w5-cu-0166-pascard, reviewer `queued` — correct for a round-1 artifact (the
queued-plus-reviewer-id form is for artifacts already through an earlier round). SOURCE.md rows
for pascard match the artifact (purpose certifying; controller r1 gate fix recorded, consistent
with VERIFICATION.md:22).

### 6. Parse evidence (blocking) — PASS
VERIFICATION.md:18-22 records: command via `_build/install/default/bin/pascard`, exit 0,
mechanical state parsed-clean, diagnostic first line `name: PlinthPlutarchComparisonCertifyingVo`.
Reproduced by this reviewer, exact command from the ask, run from /Users/angerman/Projects/zw3rk/cabol:

    _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.pascard

Output: `name: PlinthPlutarchComparisonCertifyingVo` / `params: [Context]` / `body: [require;
accept]`, exit 0. Matches the recorded gate exactly. No parse failure exists to log, and the
clean parse is consistent with the artifact's all-route-register form set (a clean parse is not
itself the legality test — A3 was judged by sanction in class 2, per the ask).

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → 66352443331ad51570d2410f5cce220f0f1002f54d7e9f178aa0db9af2e119ee (matches ask pin).
2. `shasum -a 256 <corpus>/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs` → c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026 (matches expected).
3. Full reads: Certifying.hs (91 lines), CertifyingPlinth.hs (86), test/Certifying/Test/Certifying.hs (266), artifact (113), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md, locked fixture test/family/locked_fc01/family_vesting_claim.pascard, FC00/FC01-claim/FC02 examples, CU-162/CU-143/CU-164 pascard artifacts, CU-019 pascard (const section).
4. Parse gate (see class 6) — exit 0, diagnostic reproduced.
5. `shasum -a 256` on CertifyingPlinth.hs → aa4f39ee8e070ad857a40148bb35b882835b38fc41cbd2c9838cfaa4f6c89b25 (matches artifact:8).
6. Placeholder length measurement: the const literal is exactly 56 hex characters.
7. Corpus row check: `grep CC-0166 <corpus>/manifest/contracts.jsonl` → row matches repo/purpose/category; `manifest/repositories.jsonl:97` carries the same repo mapping.
8. License evidence: no LICENSE/COPYING in the pinned repo root (find); `license: BSD-3-Clause` in plinth-plutarch-paper-code.cabal; corpus licenses/seungheonoh/plinth-plutarch-comparison/ empty.
9. Adabasic sibling corroboration: grep on CU-166 .abas:93 → "empty acceptance set; strictly stronger…".
10. Purpose-value tally across all corpus pascard artifacts: CU-166 is the only `certifying`; voting (CU-167) and certifying/rewarding (CU-060) are same-wave W5 — no prior-wave precedent exists either way, so sanction rests on PAS-17(1)/PAS-15(13), which it satisfies.
11. Git provenance: `git log --follow` → single commit c0069de32 contains the artifact (post-fix bytes only); working tree clean for the unit dir.
12. Byte hygiene: 113 lines, pure printable ASCII; only double spaces are the field-block indentation.

## What I did NOT check

- Pre-fix (pre-normalization) artifact bytes: not recoverable — never committed (see F-2). The
  controller's VERIFICATION.md note was not treated as proof; the final bytes were audited
  independently instead.
- The "2026-09-23 user license promotion recorded in the CC-0166 row" (artifact:100): the user
  decision itself lives in the controller's campaign catalogue, which this review does not open;
  I verified instead the underlying in-snapshot facts (no license text present; cabal declares
  BSD-3-Clause) and the same-repo precedent (CU-162/CU-164 both record BSD-3-Clause).
- The counterfactual claim that PasCard's StartsAfter rejects non-finite lower bounds
  (LIMITATIONS.md:22): surface-interpreter semantics were not executed; nothing in the artifact
  renders a time guard, so no artifact behavior depends on it.
- No compiler/build beyond the named parse command (forbidden by the ask); no corpus code
  executed; no campaign ledger, migration dossier, or locked-surface file written.
- The sibling languages' artifacts of this unit (cabol/adabasic/karda/cardalog) were read only
  where cited for corroboration (LIMITATIONS sections, .abas:93); their reviews are separate
  cells.

## Verdict rationale

The artifact is a minimal, fully sanctioned PAS-17(1) clauseless shell whose entire source
policy — certificate-class dispatch, time-fence strictness, abstain-delegation check — is
unspellable on this surface (no certifying script-info view, no certificate datum, no redeemer
integer carrier), is traced arm-for-arm in the header with accurate citations, is recorded in
LIMITATIONS.md without silence, and is replaced by the campaign's pinned fail-closed posture
(PAS-19(b) on the PAS-21(3) 56-zero placeholder) with the net acceptance relation stated.
Provenance is complete and hash-true, the license evidence is honestly qualified, and the
mechanical gate was reproduced exactly by this reviewer. ACCEPT; the controller may record the
verdict (A11/A12). Since the route accepts the artifact (exit 0), no pending-route qualifier
applies.
