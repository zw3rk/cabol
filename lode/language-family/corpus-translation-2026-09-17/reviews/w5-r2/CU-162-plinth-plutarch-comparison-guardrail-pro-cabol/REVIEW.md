# Senior review — CU-162-plinth-plutarch-comparison-guardrail-pro × cabol (W5, round 2 — FINAL)

**VERDICT: ACCEPT** — recordable as `accepted-pending-route` (a6_confirmed = true
and the base-commit route rejects the locked surface). Zero blocking findings in
all six rubric classes. The single round-1 correction is applied exactly; the
revision introduced no new defects.

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (verified individually below), and the parse failure is
reproduced by me and logged in VERIFICATION.md (byte-identical first diagnostic).

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution (CLAUDE.md); date 2026-09-30; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 2, FINAL (plan T-21/L-5).

---

## Round-1 corrections verification

Round 1 (REVISE) had exactly one finding, F-1 (class 2): the `WHEN CONSTR 2`
arm carried zero statements (only comment lines), violating the grammar floor
and the shipped parser (`when_constr_arm` requires `nonempty_list(statement)`).
The exact correction offered two options; recommended (a) was `ACCEPT` inside
the arm + delete the trailing `ACCEPT.`.

- **F-1 — applied-exactly (option (a), the recommended shape).** Current
  artifact lines 219-224: `WHEN CONSTR 2 (WS-TREASURY-MAP, WS-TREASURY-HASH)`
  … comment block … `ACCEPT` at line 224, indented 18 (the same statement
  column as the sibling `REJECT BECAUSE` statements at lines 217/230); the
  trailing `ACCEPT.` after `END-EVALUATE.` is gone (line 232 is `END-EVALUATE.`,
  line 234 `END CONTRACT`). Verified independently by
  `git diff c0069de32 b78835356 -- <artifact>` (read-only): exactly two hunks —
  `+                  ACCEPT` inside the tag-2 arm, and removal of the trailing
  `ACCEPT.` plus its orphaned `*` separator. Nothing else changed between the
  round-1 artifact (sha256 `4e3ebc1e…`, per the r1 dossier) and the current
  bytes (sha256 `b07e020d…`, matches the ask pin). All three WHEN arms now
  carry ≥1 statement (tag-0: REJECT BECAUSE + literal, 217-218; tag-2: ACCEPT,
  224; OTHER: REJECT BECAUSE + literal, 230-231).

Round 1 also noted the empty arm was undisclosed in LIMITATIONS.md; with the
arm now carrying `ACCEPT` there is no deviation left to disclose, and
uncertainty 3's multi-tag-dispatch flag remains accurate as written.

## Class 1 — Fidelity (blocking): PASS

- Source of record read in full (277 lines) and hash-verified this session:
  `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc` (matches
  the row pin and the artifact header line 6). Artifact hash-verified →
  `b07e020d6958ca57059cff27cfe77cda72e6c9670dbb2365c7e224b29eec9f57` (matches
  the ask pin).
- **Purpose preserved, never swapped:** proposing. The TAG 5 LINKAGE boundary
  (`02 PROPOSING-INFO USAGE DATA TAG 5.`, artifact line 185) is the purpose
  declaration per the Phase 8 authority — "a constructor-bearing CABOL LINKAGE
  description" is a sanctioned purpose-boundary form
  (`PHASE8-DESIGN-ACTIONS.html:81`) and `ProposingScript = Constr 5
  [ProposalIndex, ProposalProcedure]` is the wire fact (line 93), which I read
  directly. Correctly no `SCRIPT-PURPOSE.` paragraph (CBL-04 locked rule; the
  authority's "TAG n on the script-info slot is the one purpose declaration"
  principle, line 584); purpose stated in the banner (`* purpose: proposing`,
  line 8).
- **Every policy leg accounted for (re-checked against the source afresh):**
  - Tag 0 ParameterChange (source 255-262 runs the guardrail join): artifact
    REJECTs (`REJECT BECAUSE "GUARDRAIL PARAMETER CHECK NOT EXPRESSIBLE"`,
    lines 217-218) — keyed fail-closed leg, CBL-28(b) rung, recorded in
    LIMITATIONS.md with the correct justification (accepting would authorize
    unverified protocol-parameter changes) and the honest liveness loss
    (rejects compliant proposals the source conditionally accepts).
  - Tag 2 TreasuryWithdrawals (source 263 `pconstant True`): the arm now
    carries `ACCEPT` (line 224) — semantically identical to round 1's
    fall-through reading, spelled as LOCK does.
  - Other tags (source 265 `perror`): `WHEN OTHER REJECT BECAUSE "GOVERNANCE
    ACTION NOT RECOGNISED"` (230-231) — faithful; the neg12 test class
    verified in the repo's test file at lines 212-214
    (`neg12 = mkFakeContextFromGovAction InfoAction`, commented "non
    ParameterChange/TreasuryWithdrawals gov action").
  - Non-proposing purposes (source 266 `_ -> perror`): realized by the TAG 5
    decode boundary — decode mismatch rejects. Faithful direction.
- **Banner join semantics verified line-by-line against source 204-232:**
  equal ids → validate + advance both (213-221); changed id above the config's
  → skip a config entry (222-224); changed id below → fail (225); changes
  remaining at config exhaustion → fail (231, `pnull # cparams`); changes
  exhausted → pass (228, `pconstant True` at cparams-nil inside cfg-cons).
  Accurate.
- **Predicate semantics verified against 50-66** (MinValue `#<=`, MaxValue
  `#>=`, NotEqual `pnot #==`), **103-121** (rational cross-multiplication
  `num*den` comparisons at 110-112), **163-165** (`[num, den]` decode via
  phead/pthtail), **169-186** (ParamList pairwise recursion with False on
  actual-exhausted, `pnull` on pvs-exhausted), **187** (`PParamAny ->
  pconstant True`). All accurately described in the banner (lines 38-44) and
  correctly not emitted as dead arithmetic (CU-164 law; the accepted CU-164
  artifact's "misstate the policy as enforced" phrasing verified at its line
  56).
- **Wire arities:** ParameterChange binds 3 fields, TreasuryWithdrawals binds
  2 — pinned this session by the Plinth twin (`ParameterChange _ cp _`,
  `TreasuryWithdrawals _ _`, ConstitutionSortedPlinth.hs 165-171) and the
  repo's test builders (`ParameterChange Nothing changedParams Nothing`,
  `TreasuryWithdrawals Map.empty Nothing`, test file 35-43, 108-110).
- **Config first Data argument (source 273-275):** recorded gap with a reason
  chain I verified independently — LOCK:45 is the ONLY `PROCEDURE DIVISION
  USING` in the entire canonical set + LOCK (grep across FC00-FC07 ref.cabol +
  LOCK: exactly one match, one argument); CBL-06 marks multi-record USING
  lists DON'T; no script datum exists on a ProposingScript per the Phase 8
  wire facts; no expressible placeholder consumer (CU-143/CU-145/CU-063 law).
  Not silenced.
- **Net acceptance relation** (banner 112-120) verified against the artifact's
  actual behavior: strictly stronger — accepts exactly tag-2 TreasuryWithdrawals
  proposing proposals, rejects every ParameterChange and every other tag, and
  non-proposing contexts reject at decode. No input is accepted that the
  source rejects. Accurate.
- No silent simplification found.

## Class 2 — Surface legality (blocking): PASS (zero findings)

- The F-1 defect is gone: every WHEN arm has ≥1 statement — grammar floor
  (`docs/CABOL - Formal Grammar Specification.md`, `<evaluate-statement>`:
  each WHEN arm is `<statement> { <statement> }`) and shipped parser
  (`src/parser/parser.mly:1638-1642`, `when_constr_arm` …
  `stmts = nonempty_list(statement)`), both read this session.
- The arm-internal `ACCEPT` with no trailing accept is authority-grounded:
  `ACCEPT` is an implemented statement (`src/parser/parser.mly:1951-1952`,
  `accept_statement: | ACCEPT { mk_node AcceptStmt … }`, read this session),
  and LOCK:47-55 is the byte-locked precedent for a branch-internal ACCEPT
  with all failure arms `REJECT BECAUSE` and no trailing accept.
- All other forms re-sanctioned afresh: four divisions fixed order +
  `END CONTRACT CU-162-CONSTITUTION.` (CBL-01; lines 129-138, 192, 234);
  `CONTRACT-ID.` from the unit id (CBL-20); `COMPILER-TARGET.
  CARDANO-UPLC-V3.` (CBL-05; line 136); tagged LINKAGE `USAGE DATA TAG n` +
  positional `FILLER USAGE DATA. *>` skips + 04-level nesting (CBL-09;
  LOCK:10-29, 31, 36-37; artifact 161-190 — TxInfo's 16 fields in LOCK's
  exact order); TAG 5 on the script-info slot (Phase 8:93; the locked-surface
  purpose form per line 81); `01 WS-GOVERNANCE-BINDS.` + `05 … USAGE DATA.`
  per-arm bind targets (accepted CU-086 `.cabol:133-134` — verified this
  session); `EVALUATE MATCHING <IDENTIFIER> … WHEN CONSTR n (binds) … WHEN
  OTHER … END-EVALUATE.` (CBL-15; FC05:68-88; parser.mly:1625 requires an
  IDENTIFIER scrutinee — `GOV-ACTION` is one); two distinct `REJECT BECAUSE`
  reason literals (CBL-07); `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`
  single-argument (LOCK:45; CBL-06); named verb-shaped paragraph
  `VALIDATE-PROPOSAL.` (CBL-06/20).
- No cross-language leakage (A7): a token sweep over non-comment lines found
  no host-language paths, C-family operators, pseudo-imports, embedded UPLC,
  or invented keywords. No minting shell present — the minting teaching forms
  are not applicable.
- No invented syntax anywhere; nothing demanded of the pre-lock route.

## Class 3 — Idiomaticity (quality): PASS

Reads like the FC00-FC07 canon: FC05-style shape-documenting banner;
FC05-style per-arm WS binds (FC05:43-53); dispatch-by-tag with WHEN OTHER;
distinct reject reasons (CBL-07); the LOCK branch-internal ACCEPT shape. Column
discipline verified mechanically this session (python3): 0 tabs, all comments
`*` at col 7, Area A at col 8, `USAGE` at col 32 on all four TAG lines
(matching LOCK's layout), no code line >72 columns; only banner lines 6
(sha256, 87 cols) and 12 (reviewer, 76 cols) exceed 72 — exactly the accepted
convention as disclosed in LIMITATIONS uncertainty 5 (CU-086 line 6 = 87 cols;
CU-164 lines 6 = 87 and 12 = 76 with the identical queued-plus-prose
parenthetical — both verified this session). `AUTHOR. "W5-CU-0162-CABOL."`
and lane `w5-cu-0162-cabol` match the accepted CU-086/CU-164 convention
(CU-086: `W1-CU-0086-CABOL.` / `w1-cu-0086-cabol`; CU-164:
`w1-cu-164-cabol`) — LIMITATIONS uncertainty 1 is resolved affirmatively by
precedent. No quality findings.

## Class 4 — Honesty (blocking): PASS

Every testable companion claim was audited against reality; none failed:

- All banner/LIMITATIONS source-line citations checked against the pinned
  source read in full: 272-276 (mkConstitutionValidator), 247-248
  (PProposingScript match), 249, 250-252 (pasConstr decode), 253-265 (pcond),
  255-262 (tag-0 arm), 263 (tag-2 True), 265 (perror), 266 (non-proposing
  perror), 197-232 (prunRules), 222-225/228/231 (join branches), 156-187
  (pvalidateParamValue), 50-66, 103-121, 163-165, 169-186, 187, 32-33
  (pcheck), 273-275 (config decode). All accurate.
- `ConstitutionConfig.hs` sha256 verified this session:
  `77615f26ce3caac216592a0f54da79853190cac465f17b99a324c74d5422f5b4` —
  matches the banner's `77615f26...`. PredKey MinValue/MaxValue/NotEqual =
  tags 0/1/2 at its lines 27-29; ParamValue ParamInteger/ParamRational/
  ParamList/ParamAny = tags 0/1/2/3 at 42-48; PConfigEntry two-field
  (paramId, paramValue) record at 158-164 — all as claimed.
- Test-builder claims verified in `test/Constitution/Test/ConstitutionSorted.hs`
  (sha256 `69b2d4b9…`): ProposalProcedure / ParameterChange Nothing
  changedParams Nothing builders at 35-43; `pos5 = mkFakeContextFromGovAction
  (TreasuryWithdrawals Map.empty Nothing)` commented "always accepted" at
  107-110; `neg12 = … InfoAction` at 212-214. All as claimed.
- Plinth twin `ConstitutionSortedPlinth.hs` sha256 verified this session:
  `cc221c36ba672e3f84f8bb001722f18127be0bde252d977575a3bae531840ea7` (matches
  the karda section's citation); recorded as the unselected variant — the
  correct W1-selection convention. It corroborates the action indices
  (ParameterChange / TreasuryWithdrawals → True) at its lines 165-171.
- Map-gap and recursion-gap claims agree with the campaign authorities I read:
  the Formal Grammar Specification contains no map construct (grep: zero
  matches for MAP-OF/MAP-NAME/map) and its function catalogue (lines 202-209)
  has no map read/lookup; CBL-25 forbids user recursion and lists no
  list-length intrinsic; the accepted CU-137 artifact states "no map literal
  or map-holding PIC exists on this surface" (its lines 70-71, verified).
- Precedent citations verified as ACCEPTed artifacts with the cited content
  really present: CU-086 cabol (W1 r1 ACCEPT; WS USAGE DATA binds at 133-134),
  CU-164 cabol (W1 r2 ACCEPT; dead-COMPUTE law at line 56), CU-137 cabol
  (W3 r1 ACCEPT; map gap at 70-71) — dossier verdicts read this session.
- The lane's "no parser/build run" disclosure stands, and the controller
  re-gate is honestly recorded in VERIFICATION.md ("re-gated post
  w5-r1-revise 2026-09-30") with data matching my independent reproduction
  exactly (Class 6). The revision commit (b78835356, 2026-09-29) is
  consistent with the header DATE-WRITTEN/banner date. No overstated
  fidelity, no missing limitation for any gapped policy leg, no fake
  verification data.

## Class 5 — License/provenance (blocking): PASS

BSD-3-Clause (permissive — no A8 issue). Artifact header lines 1-12 carry
every A1 field, each verified against the ask and the pinned corpus: unit-id,
corpus-row CC-0162, source-repo, pin e21532661107…, path, source sha256
(ab554403… — hash-matched), license, purpose proposing, base-commit
2c2700dc…, date 2026-09-29, lane w5-cu-0162-cabol, reviewer
`queued (a senior review is pending; you never self-accept)` — queued-plus-
prose is correct for an artifact unaccepted at review time (CBL-30(1): filled
only by the controller after ACCEPT; the ask confirms this for round 2).
SOURCE.md carries the matching block, the correct artifact path, and purpose
proposing. The ledger records the review (controller-owned; not written by me).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section) records the command
(`_build/install/default/bin/cabol parse <artifact>`), exit 1, mechanical
state `parse-rejected-route-prelock` (re-gated post w5-r1-revise 2026-09-30),
and the diagnostic `error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/
cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/
CU-162-plinth-plutarch-comparison-guardrail-pro.cabol:161:36`. Reproduced this
session from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol:161:36
…  161 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
exit=1
```

Exact match on exit code and first diagnostic line. The rejected form is the
locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` at 161:36 — the identical A6
class as the LOCK baseline's 10:36 failure (style-guide A6 caveat, verified
2026-09-22 at this base commit): a sanctioned CBL-09 form on the pre-lock
route. Rejection is evidence, not a defect; the artifact must not be weakened
for the old route. Unlike round 1, no second latent defect hides behind the
route stop: I verified independently that the grammar/parser requires ≥1
statement per WHEN arm and that the artifact satisfies it (all three arms),
so the post-lock route has no known obstacle in this artifact.

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol; read-only + my dossier writes only)

1. `shasum -a 256` on the artifact → `b07e020d…c9f57` (matches ask pin);
   on the pinned corpus source → `ab554403…4bcdc` (matches row pin); on
   ConstitutionConfig.hs → `77615f26…`, ConstitutionSortedPlinth.hs →
   `cc221c36…`, test/Constitution/Test/ConstitutionSorted.hs → `69b2d4b9…`
   (all match their citations).
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1, first
   diagnostic `…cabol:161:36` — byte-identical to VERIFICATION.md.
3. `git diff c0069de32 b78835356 -- <artifact>` (read-only) → exactly the F-1
   correction (a); no other change.
4. Read the pinned source in full (277 lines) and line-verified every banner
   and LIMITATIONS citation.
5. Read LOCK, FC05 ref.cabol, style guide sections/cabol.md in full; grep of
   `PROCEDURE DIVISION` across FC00-FC07 + LOCK (only LOCK:45 uses USING, one
   argument); Phase 8 authority read at lines 75-93 and 580-590; LD-C3
   located in phase8-action-ledger.json.
6. Grammar floor read (`docs/CABOL - Formal Grammar Specification.md`,
   evaluate-statement rule; function catalogue 202-209; zero map constructs);
   parser productions read (`src/parser/parser.mly` when_constr_arm 1638-1642,
   EVALUATE MATCHING IDENTIFIER 1625, accept_statement 1951-1952,
   when_other_clause 1656-1662).
7. Mechanical layout scan (python3): 0 tabs; all comments col-7 `*`; all code
   lines ≤72 cols; USAGE at col 32 on all TAG lines; the new `ACCEPT` at
   statement indent 18 matching its sibling arms; banner overflow only lines
   6 (87) and 12 (76).
8. A7 leakage sweep (grep over non-comment lines): clean.
9. Precedent verification: review dossiers read for CU-086 cabol (W1 r1
   ACCEPT), CU-164 cabol (W1 r2 ACCEPT), CU-137 cabol (W3 r1 ACCEPT); the
   cited artifact lines (CU-086:133-134 binds, lane/author header;
   CU-164:56 dead-COMPUTE; CU-137:70-71 map gap) verified present.

## What I did NOT check

- The unit's four non-cabol artifacts (.pascard/.abas/.karda/.clog) and their
  VERIFICATION.md entries — out of scope for this cabol review; not reproduced.
- No dune build / make was run (forbidden); the existing
  `_build/install/default/bin/cabol` binary was used as-is (present and
  executable; no stale-executable condition encountered).
- Campaign ledgers were neither found under corpus-translation-2026-09-17/
  nor consulted beyond the review dossiers; no ledger was written.
- Corpus code was never executed (read-only).
- Plutus V3 wire facts were cross-checked against the Phase 8 authority and
  the repo's own modules/tests only, not against plutus-ledger-api sources.
- Whether a MAP-OF-based spelling could express more of the join was not
  re-adjudicated: MAP-OF is absent from the campaign authorities (grammar,
  LOCK, FC set, Phase 8), the accepted CU-137 precedent treats data-map reads
  as a gap, and the join is independently blocked by the pfix-recursion /
  list-length gap (CBL-25) regardless.
- CU-166's parallel round-1 empty arm (same wave, noted by r1) is out of
  scope for this review.
- The controller's coverage.jsonl reconciliation of the short lane id
  (LIMITATIONS uncertainty 1) — ledger-side, not writable or readable here;
  the id itself matches accepted CU-086/CU-164 practice.
