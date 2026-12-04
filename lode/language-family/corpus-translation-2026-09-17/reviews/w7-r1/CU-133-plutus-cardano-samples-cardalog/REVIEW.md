# W7 r1 senior review — CU-133-plutus-cardano-samples x cardalog

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
**Reviewer:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
reasoning max — fourth-substitution review provider per the user's 2026-09-28 direction
(CLAUDE.md); date 2026-09-30; W7 review round 1 (campaign plan T-21); campaign base
commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.clog`
sha256 `068458c69966776030f3e0f453f3a2b92f450acbc7da645095bbef3e761a77f0` — recomputed
this session, matches the ask and `coverage.jsonl` (`shasum -a 256`, see checks).
**Source:** `repositories/ernius/plutus-cardano-samples/3b5476e45725/src/MathBounty.hs`
sha256 `b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78` — recomputed
this session, matches the ask, `units.jsonl`, and the artifact header. Read in full
(205 lines).

## The translation in one paragraph

The source's entire on-chain policy is `validateSolution (MathBountyDatum y) x ctx =
traceIfFalse "Wrong guess" $ x*x == y` (MathBounty.hs:59-62) — a spending validator
(source's own comment, :56) that accepts a spend iff the redeemer's square equals the
datum target; the deadline leg is commented out at the source (:51, :63-66), so there is
no time policy. The locked cardalog surface cannot read an integer redeemer (fixture:13
ignores `_Redeemer`; `tx_redeemer_constr/1` narrows tags, not ints — CLG-15 row) and
cannot construct `x*x` (arithmetic beyond ground comparisons unattested, CLG-07/CLG-15;
CU-110:70-75 verified). The artifact therefore takes CLG-17 rung (b): it exports
`validate_solution/1` and gives it no clause — reject-all, fail-closed — refusing the
datum-only spending-shell clause that would accept every well-formed-datum spend
(fail-open on the source's "Wrong guess" rejection class), per the accepted CU-110 /
CU-103 / CU-113 precedents.

## Six scored classes

### 1. Fidelity (blocking) — PASS

- Every policy-bearing element of the source is accounted for. The single check
  `x*x == y` (:62), the datum shape `MathBountyDatum { mTarget :: Integer }` (:49-52),
  the redeemer type Integer (:76), the spending purpose (:56, funded :129, spent :165),
  the commented-out deadline leg (:51, :63-66), the parameterless compile (:82), and
  the off-chain endpoints/trace (:126-133, :151-172, :188-204) — each is either traced
  in the artifact header narration (.clog:14-88) or recorded as a gap in
  `LIMITATIONS.md` (cardalog section). Every source line citation I checked resolves
  exactly: :49-52, :51, :56, :59-62, :63-66, :74-77, :82, :85, :121-123, :126-133,
  :129, :151-172, :165, :188-204, :196-202 (all verified against the full source read).
- No silent simplification: the whole-policy gap is the recorded posture, not a
  quiet drop. No on-chain literal exists in the source to carry (the only integers
  4 / 10_000_000 / 2 / slot 20 are off-chain trace values, :196-203); the artifact
  fabricates no fact (CLG-10/A7) — correct.
- Purpose preserved (A9): `% purpose: spending` (.clog:8); never swapped.
- Net acceptance relation stated per CLG-17 (.clog:67-71 and LIMITATIONS cardalog
  bullet 3): strictly stronger than the source — correct, since the artifact's
  acceptance set is empty and the source conditionally accepts.

### 2. Surface legality (blocking) — PASS

- Forms used in the artifact body (.clog:90-101): `module/2` with export list,
  `use_module(cardano_plutus_v3)`, `plutus(v3)`, `export_validator/1`, percent
  comments, and no clause. Every one is fixture-attested
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`) and inside the Phase 8
  authority's ordinary-Prolog form list (PHASE8-DESIGN-ACTIONS.html, text above the
  `From >= Deadline` block at html:390-394: "module/2, use_module/1, predicate
  indicators, directives, compound terms, ... and the final period"; and
  "export_validator/1 separately selects the UPLC entry ... a solution accepts; no
  solution rejects").
- My own foreign-syntax scan (`grep -nE '/\*|^\s*#|\s->\s|!|\s;\s|:- import|:- include|:- uses|:- purpose|validator |succeeds_with|now\(|current_time|findall|forall|bagof|setof|call\('`)
  over the artifact returned one hit only — .clog:73, the prose word "validator" inside
  a percent comment (my pattern's false positive, not a draft `validator ... succeeds_with`
  header). No `/* */`, `#`, `->`, `;`, `!`, invented directives, accessors, aggregates,
  or cross-language spellings.
- Deviations from the fixture skeleton are both precedented and justified in-header:
  no datum-module import (.clog:79-82, CU-110:112-114 verified — no clause references
  the datum shape) and no `traversal_bound` (.clog:82-85; CLG-13/LD-D2: unused bounds
  are located errors). The no-tag-ladder deviation from CU-110 is recorded and
  justified (.clog:62-67: the source defines no redeemer constants; a fact-less ladder
  would be dead code — CU-201:38 verified).

### 3. Idiomaticity (quality) — PASS (one minor note, below)

- Module name `cu133_plutus_cardano_samples` = the unit's lowercase snake identifier
  (CLG-02; same pattern as accepted `cu110_opshin_example_pool_validator`, CU-110:125).
- Entry `validate_solution/1` names the source validator, snake_case, policy-descriptive
  (CLG-03/CLG-14; CU-110 exports `pool_validator/1` the same way).
- Campaign provenance block first, percent comments only, one module per file,
  directive order as the fixture (CLG-01/CLG-02). Header carries all A1 keys:
  unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256,
  license, purpose, base-commit, date, lane, reviewer (.clog:1-12).
- Structure follows the accepted W4 precedent CU-110 (accepted w4-r1, see checks):
  subject paragraph, CLG-15 expressibility paragraph, CLG-17 posture paragraph with
  the net-relation sentence, CLG-19.3 parameters paragraph, CLG-02 skeleton notes,
  then the reject-all body comment. Consistent campaign convention.

### 4. Honesty (blocking) — PASS

- Audited every testable companion claim. SOURCE.md "Provenance verified by lane: yes"
  is consistent with reality (both hashes recomputed by me and matching). The
  VERIFICATION.md cardalog record (exit 1, `parse-rejected-route-prelock`, diagnostic
  at 90:41) is exactly what I reproduced. The LIMITATIONS cardalog section's line
  citations all resolve (see class 1). The claim "the on-chain validator is the row
  subject (no CLG-18 selection needed)" is accurate: the pinned file MathBounty.hs
  defines exactly one validator; the multi-script split was made at wave selection
  (`waves/W7-makeup-selection.md:26,54` record CC-0133 keeping src/MathBounty.hs with
  the license caveat travelling).
- License disclosure is honest: LIMITATIONS states Apache-2.0 is recorded verbatim
  from the work order under the W7 promotion caveat and that the lane did not inspect
  the upstream LICENSE. `units.jsonl` CC-0133 confirms the underlying facts (empty
  corpus licenses/ record; cabal self-declaration only; PROMOTED by explicit user
  decision). Per the ask I judge the disclosure, not the settled license question.
- No overstated fidelity: the artifact claims exactly what it is — reject-all,
  strictly stronger — and the code (no clause) is precisely that.

### 5. License / provenance (blocking) — PASS

- Header block complete and correct against the campaign records I read: repo
  `ernius/plutus-cardano-samples`, commit `3b5476e...535`, path `src/MathBounty.hs`,
  sha256 `b653bfd9...f78`, license Apache-2.0, base commit `2c2700dcc...36f`,
  date 2026-09-30, lane `w7-cu-0133-cardalog` (matches `coverage.jsonl` lane field),
  purpose spending. Reviewer field reads `queued` — correct for a round-1 artifact
  never through an earlier review round (CLG-19.1; the ask's rule).
- A8 hygiene: Apache-2.0 with the user promotion disclosed; no copyleft-without-ruling
  situation.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the diagnostic (truncated at "invali").
- I reproduced it: `_build/install/default/bin/cardalog check <artifact>` from the
  repo root → exit 1, `cardalog check: CLOG-LC2-E-PARSE: .../CU-133-plutus-cardano-samples.clog:90:41-90:41: invalid character '['`.
  The recorded diagnostic matches (same path, same span 90:41-90:41).
- The rejection is the locked-surface `[` of the module export list at .clog:90 —
  the same class and position pattern as the locked fixture's own baseline failure,
  which I also reproduced: exit 1, `CLOG-LC2-E-PARSE: .../family_vesting_claim.clog:1:33-1:33: invalid character '['`
  (fixture:1 `[` at column 33; artifact:90 `[` at column 41). The artifact speaks the
  locked surface and fails exactly where the fixture fails — the A6 pattern, not an
  old-register artifact parsing clean.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: `module/2` + export list, `use_module/1`, `plutus(v3)`,
`export_validator/1` are the locked fixture's own forms (fixture:1-7); percent comments
per CLG-01; no clause is the CLG-17 rung-(b) reject-all posture the accepted CU-110
precedent established. (b) The parse failure is reproduced and logged (my run above;
VERIFICATION.md record).

## Findings

None blocking. Three non-blocking observations recorded for the controller:

1. **Unit-level posture divergence (reconciliation item, not a cell defect — per the
   review ask).** For the same source, the unit's pascard cell is documented fail-open
   ("the artifact accepts any spend of the bounty output ... documented fail-open,
   PAS-19(c)", LIMITATIONS.md pascard section) while cardalog/adabasic/karda are
   fail-closed/reject-all (LIMITATIONS.md cardalog/adabasic/karda sections). The
   cardalog cell's own rung choice is correct on its terms (CLG-17 reserves rung (c)
   for no-op-ish source accepts, which `x*x == y` is not). Controller should reconcile
   the unit's posture story as the ask directs.
2. **Minor precedent-citation imprecision in the header.** .clog:66 cites "the CU-201
   no-dead-fact rule as applied in CU-110:78" — CU-110:78 is the head-shape sentence
   ("(spending_script/2 over the purpose's out_ref, the CU-112:24-28"); the
   no-expressible-subset reasoning it points at sits at CU-110:82-83. The load-bearing
   citation (CU-201:38, "no dead fact is fabricated here") is accurate. Documentation
   nit only; no correction required for acceptance.
3. **Promotion-date wording.** LIMITATIONS cardalog says the row was "admitted under
   the 2026-09-30 user license rulings"; `units.jsonl` and `waves/W7-makeup-selection.md:54`
   record the promotion on 2026-09-23 (the ask frames the user's settlement as
   2026-09-30, which the lane echoed). Disclosure substance is accurate either way;
   noting for the ledger only.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and source → `068458c6...a77f0` / `b653bfd9...0f78`,
   both matching the ask, the header, `coverage.jsonl`, and `units.jsonl`.
2. Read MathBounty.hs in full (205 lines) and the artifact in full (100 lines);
   Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/cardalog.md, the locked fixture.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE: ...clog:90:41-90:41: invalid character '['` (recorded above).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `CLOG-LC2-E-PARSE: ...clog:1:33-1:33: invalid character '['` —
   HARNESS.md baseline reproduced.
5. Foreign-syntax grep over the artifact (pattern recorded in §2) → clean.
6. Precedent line-citation verification against the actual files: CU-110:53-57 ✓
   (integer-redeemer/`tx_redeemer_constr` text at :56-57), CU-110:70-75 ✓ ("arithmetic
   construction beyond ground comparisons is unattested" at :75), CU-110:77-83 ✓
   (shell refusal), CU-110:112-114 ✓ (skeleton precedent), CU-103:88-92 ✓ (shell
   refusal text at :89-92), CU-113:85-87 ✓, CU-201:38 ✓ ("no dead fact").
7. Campaign records (read-only): `units.jsonl` CC-0133 row (promotion + multi-script
   split), `coverage.jsonl` CU-133 cardalog row (sha/lane/gate match),
   `review-log.jsonl` CU-110 cardalog w4-r1 ACCEPT (a6_confirmed true) — precedent
   weight confirmed; `waves/W7-makeup-selection.md:26,54`.
8. Phase 8 authority spot check: LD-D1..LD-D4 sections present
   (PHASE8-DESIGN-ACTIONS.html:152-155, 771-845); ordinary-Prolog form list at
   html:390-394.

## What I did NOT check

- No build of any kind (per the ask); the cardalog check binary was present
  (`_build/install/default/bin/cardalog` symlink, Sep 29) — no staleness finding.
- The sibling-language artifacts (.cabol/.pascard/.abas/.karda) were not reviewed;
   their posture divergence is noted from LIMITATIONS only.
- The upstream repository's LICENSE text was not inspected (out of scope; the license
  question was settled by the user per the ask — I judged the disclosure only).
- No semantic-equivalence execution was run (none exists for this route; with zero
  clauses the net relation holds by inspection).
- The controller's pascard r1 header-block edit (VERIFICATION.md note) was not
  audited — different cell.
- The w4-r1 CU-110 dossier REVIEW.md itself was not read; CU-110's accepted status was
  taken from `review-log.jsonl` and the artifact was compared directly.
