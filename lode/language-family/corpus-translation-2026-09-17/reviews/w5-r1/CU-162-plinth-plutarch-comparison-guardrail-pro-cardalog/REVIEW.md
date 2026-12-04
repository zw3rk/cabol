# REVIEW — CU-162-plinth-plutarch-comparison-guardrail-pro × cardalog (W5 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6 — a6_confirmed true, route rejects on a
locked-surface form, failure reproduced and logged)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the
  Kimi allowance was exhausted. Date 2026-09-29. Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review round 1 (plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.clog`
  (sha256 `b7331742c8e1f2b922d4091f5540f47466d65b693e8dcfe579001875755b82d7`, verified this
  session — matches the ask).
- Source of record: `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Constitution/Contracts/ConstitutionSorted.hs`
  in the corpus snapshot, read IN FULL (277 lines); sha256 verified this session:
  `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc` — matches the ask.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The source is a single-purpose Conway PROPOSING guardrail
(`mkConstitutionValidator :: PData :--> PScriptContext :--> PUnit`,
ConstitutionSorted.hs:272-276) whose entire policy rides the proposing scriptInfo
(PProposingScript match at :248; every other scriptInfo perror at :266), the
governance-action constructor-index dispatch (:250-265: index 0 ParameterChange →
prunRules over the ChangedParameters map at field 1, :256-261; index 2
TreasuryWithdrawals → outright accept, :263; else perror, :265), and the sorted
merge-join plus int/rational/list predicate walks (:42-232). Every one of these
elements is recorded in the artifact header (`CU-162-…clog:14-146`) with line
references I verified against the source, and every gap class is recorded in
`LIMITATIONS.md` (cardalog section, :59-71). Line-citation spot audit, all correct:
pcheck :32-33; MinValue/MaxValue/NotEqual :56-58; vacuous-true :65, :87, :121, :145;
rational cross-multiplication :110-112; ParamList recursion with length-mismatch
failure :167-186 (:181, :184); ParamAny :187; merge-join equal/skip/below branches
:213-225; config-exhausted `pnull` :231; changed-exhausted True :228; coercion
:274-275. The source contains no policy-bearing literal (the guardrail config is a
runtime parameter; the only "constants" are constructor tags), so no literal was
droppable. The purpose is preserved (`% purpose: proposing`, :8) and never swapped:
the header (:57-68) correctly argues a spending_script swap would invert the gate.
Posture: reject-all via a clauseless `constitution_guardrail/1` — sanctioned by
CLG-17 rung (b) for whole-policy inexpressibility, structurally identical to the
accepted W3 precedent CU-104 (`.clog:79-90, 113-117`, read this session) and
consistent with same-wave CU-060; the refusal of a dead tag-fact ladder is reasoned
and cited (CU-162 `.clog:109-113`, CLG-10 no-dead-fact; CU-017's kept-tag-fact form
differs because there the tag was reachable via an attested relation). Net
acceptance relation stated and correct: strictly STRONGER (empty acceptance set;
the source's conditional accepts at :213-221/:255-262 and the outright accept :263
are all rejected) — `CU-162-…clog:114-126`, LIMITATIONS.md cardalog :68.

### 2. Surface legality (blocking) — PASS

Forms used, all sanctioned: `%` comments (CLG-01; fixture:9 style);
`:- module/2` + `:- use_module(cardano_plutus_v3).` + blank + `:- plutus(v3).` +
`:- export_validator(constitution_guardrail/1).` (`CU-162-…clog:169-174`) — the exact
locked skeleton of `test/family/locked_fc01/family_vesting_claim.clog:1-7` minus the
datum-module import and traversal_bound, each omission justified in-header (:139-146:
no spending datum exists — CU-104/CU-060 precedent; no clause enumerates, and unused
bounds are located errors per LD-D2/CLG-13) and matching accepted CU-104's identical
omissions. Clauseless entry per CLG-17. Names are policy-descriptive snake_case
(CLG-14). No invented accessors, no `->`/`;`/cut/`findall`, no Mercury syntax, no
foreign comment forms: byte scan found zero tab lines and zero non-ASCII lines, and
no `/*` or `#` outside `%` comments. The two-line wrap of the module directive
(:169-170) is a line-wrap of the locked module/2 form, not a new form — prior-wave
CU-146 kept an 83-char module line unwrapped, so no column law is in force, and the
same wrap appears in the three same-wave siblings CU-164/166/167. Route behavior is
not the legality test: the artifact's parse failure is on the module/2 export-list
`[` — the identical form the locked fixture itself fails on (reproduced below).

### 3. Idiomaticity (quality) — PASS

The code portion follows the locked fixture's directive order exactly and the body
comment models the FC05 technical-comment style quoted in CLG-01; the whole shape is
byte-for-byte in the family of accepted CU-104 (verified by reading both). There is
no algorithmic code to be non-idiomatic about — the entire policy is recorded as
gaps, per the CLG-15/CLG-17 discipline. No CLG rule citations to levy.

### 4. Honesty (blocking) — PASS

Every testable claim in the header/LIMITATIONS/VERIFICATION was audited and held:
- "147 code-position spending_script occurrences and zero
  proposing/certifying/rewarding/minting purpose constructors" (`CU-162-…clog:59-63`):
  my awk sweep over all campaign `.clog` code lines (comment lines excluded) found
  exactly **147** spending_script lines and **0** purpose-constructor lines; the
  canonical FC00–FC07 `examples/family/contracts/*/cardalog/*.clog` also grep clean
  (exit 1). Exact match.
- "arithmetic sweep … found only the single infix additions of CU-018 (184-185),
  CU-023 (217) and CU-039 (178) — multiplication and is/2 are unattested"
  (`CU-162-…clog:84-87`): my sweep found exactly those three code locations for `+`
  (CU-018:184-185, CU-023:217, CU-039:178), **0** code lines with `*`, **0** with
  `is`. Exact match.
- Sibling citation `ConstitutionConfig.hs` sha256
  `77615f26ce3caac216592a0f54da79853190cac465f17b99a324c74d5422f5b4`
  (`CU-162-…clog:149-155`): recomputed — matches. Tag claims verified in the file:
  PredKey MinValue/MaxValue/NotEqual = tags 0/1/2; ParamValue
  ParamInteger/ParamRational/ParamList/ParamAny = tags 0-3; PConfigEntry = wire pair
  (Integer, ParamValue).
- Scalus citation (`CU-162-…clog:156-160`): `repositories/scalus3/scalus/ea3f939bdc3b/
  scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala:516-526`
  exists and shows `enum GovernanceAction` with ParameterChange first (index 0) whose
  second field is `parameters: ChangedParameters`, and TreasuryWithdrawals third
  (index 2). Matches the header's facts.
- "the CU-143 _Votes record" for data-carried map enumeration unattested: CU-143's
  `.clog:366-369` binds the votes map as the named ignore `_Votes` inside the datum
  pattern — the map is never enumerated; the citation is accurate.
- Posture citations verified by reading: CU-017 (pilot; tag fact kept, no selecting
  clause), CU-201 (pilot; succeeding boundary shell — the form this artifact refuses),
  CU-104 (W3; identical clauseless reject-all body), CU-060 (same wave; identical
  posture rationale).
- VERIFICATION.md data is genuine (reproduced below, exact span match). LIMITATIONS.md
  cardalog states the controller-verifies-route posture and discloses the off-surface
  Scalus grounding for the index facts — honest framing, and those facts only annotate
  the recorded gap; the clauseless body does not depend on them.
- No overstated fidelity anywhere: the artifact claims an empty acceptance set, which
  is exactly what the clauseless body delivers.

### 5. License/provenance (blocking) — PASS

Artifact header :1-12 carries unit-id, corpus-row CC-0162, repo, pin e215326…, path,
source sha256 (matches), license BSD-3-Clause (permissive — no A8 issue), base commit
2c2700dc…, date 2026-09-29, lane `w5-cu-162-cardalog`, reviewer `queued` — correct for
a round-1 artifact (queued-plus-reviewer-id is only for artifacts already through an
earlier round, per the ask). SOURCE.md carries the same block plus the cardalog
section (artifact path, purpose proposing, provenance verified). Lane id matches the
campaign-wide convention (all 114 `.clog` headers use `wN-cu-NNNN-cardalog`;
CLG-19.2's `wave-<unit-slug>-cardalog` is realized as this shape across prior
accepted waves — no deviation from accepted precedent).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md cardalog section records command (`dune exec cardalog -- check`,
executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: examples/…/CU-162-…clog:170:11-170:11: inval…`.
I reproduced it myself, exactly as the ask names it:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.clog   (from /Users/angerman/Projects/zw3rk/cabol)
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.clog:170:11-170:11: invalid character '['
exit 1
```

Span 170:11 is the `[` of the module/2 export list — the same locked form on which
the byte-locked fixture itself fails (my run:
`CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33:
invalid character '['`, exit 1; identical to the HARNESS.md 2026-09-22 baseline cited
by the style guide and the artifact header). Failure is evidence, not a defect.

**A6 determination: confirmed.** Every locked-surface form the artifact uses is
authority-sanctioned (fixture + CLG-01/02/03/14/17 + Phase 8 LD-D1..LD-D4, all present
in PHASE8-DESIGN-ACTIONS.html), and the parse failure is reproduced and logged.
Record as **accepted-pending-route**.

## Findings

No blocking findings in any of the six classes. Three non-blocking observations for
the controller:

1. **VERIFICATION.md cardalog diagnostic truncated mid-word** (line 44 ends `…170:11-170:11: inval`).
   Cosmetic recording artifact; command/exit/state are complete and my reproduction
   supplies the full text (`invalid character '['`). No correction required for
   acceptance; a future VERIFICATION.md refresh may quote the diagnostic in full.
2. **Header self-labels "accepted-pending-route per A6"** (`CU-162-…clog:163-167`) while
   A6 confers that status only by senior review (VERIFICATION.md's own law line states
   this correctly). The phrasing is anticipatory but is the established campaign
   convention — accepted W3 CU-104 (`:75-77`) and same-wave CU-060 carry the identical
   sentence — so it is a convention note, not an honesty finding. With this review the
   label becomes true.
3. **Module directive wraps over two lines** (:169-170) where prior-wave CU-146 kept an
   83-char module line on one. No `.clog` column law exists in the style guide, the
   wrap is consistent with the three same-wave siblings, and the wrapped form is the
   locked module/2 itself. Cosmetic only.
4. (Controller note, outside this lane) SOURCE.md's pascard/adabasic "Purpose (header)"
   lines are truncated mid-sentence (":26 …fails every", ":33 …no spending") —
   controller-assembly artifact in sibling-language sections; flagged for those units'
   own reviewers, no bearing on the cardalog verdict (the cardalog section :43-47 is
   complete and accurate).

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `b7331742…5b82d7` (matches ask); source → `ab554403…4bcdc`
   (matches ask); ConstitutionConfig.hs → `77615f26…22f5b4` (matches header citation).
2. Read ConstitutionSorted.hs in full (277 lines) and audited every line citation in
   the artifact header and LIMITATIONS (list in §1 above).
3. `_build/install/default/bin/cardalog check <CU-162 artifact>` → exit 1,
   `CLOG-LC2-E-PARSE: …:170:11-170:11: invalid character '['` (reproduction above).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33: invalid character '['` (baseline match; binary is a symlink to
   `src/cardalog/cardalog_main.exe`; no `src/cardalog/*.ml` is newer than it — not stale
   by mtime; I did not build).
5. awk sweeps over all campaign `.clog` code lines (comment lines excluded):
   spending_script = 147; proposing/certifying/rewarding/minting_script = 0; `*` = 0;
   `is` = 0; `+` = exactly CU-018:184-185, CU-023:217, CU-039:178.
6. `grep` canonical FC00–07 cardalog examples for purpose constructors → none (exit 1).
7. Byte scan of the artifact: 0 tab lines, 0 non-ASCII lines, no `/*`/`#` outside `%`.
8. Read precedents: locked fixture; CU-104 (W3, accepted shape); CU-060 (same wave);
   CU-017, CU-201 (pilot forms); CU-143 `_Votes` context (:355-375); FC00 port.clog.
9. scalus Contexts.scala:510-530 read (enum order verified); ConstitutionConfig.hs
   tag blocks read.
10. Lane-id census: `% lane:` across all 114 campaign `.clog` → `wN-cu-NNNN-cardalog`
    convention, `w5-cu-162-cardalog` consistent; CU-104 = w3, CU-017/CU-201 = pilot.
11. Phase 8 authority grepped: LD-D1..LD-D4 and cardalog sections present.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the `cardalog` binary
  was used as found.
- I did not verify the controller's "70/70 provenance_ok" tally (SOURCE.md:15) beyond
  its consistency with the W5 shape (14 units × 5 languages; 14 `w5-cu-*-cardalog`
  lane headers counted).
- I did not review the sibling-language artifacts (.cabol/.pascard/.abas/.karda) — out
  of lane; only their SOURCE.md sections were read, and the two truncated lines there
  are noted in finding 4.
- I did not execute any corpus code (hard law); the scalus/ConstitutionConfig reads
  were text reads only.
- I did not independently re-derive the CU-055/CU-056/CU-084/CU-085/CU-086/CU-087/CU-088/CU-089
  dispositions cited as gap-precedents beyond confirming the files exist and reading
  CU-017/CU-060/CU-104/CU-143/CU-201; none is load-bearing for this artifact's own gaps.
- I did not touch any campaign ledger, the artifact, or anything under
  `examples/corpus-idiomatic/` (read-only throughout); my only writes are REVIEW.md and
  SHA256SUMS in this dossier.
