# Senior review — CU-162-plinth-plutarch-comparison-guardrail-pro × cabol (W5, round 1)

**VERDICT: REVISE** — one class-2 (surface legality) blocking finding (F-1) with the
exact correction below. Classes 1, 3, 4, 5, 6 pass with zero blocking findings.
**a6_confirmed: false** — solely because of F-1: one form the artifact uses (a
zero-statement `WHEN CONSTR` arm) is not authority-sanctioned; every other
locked-surface form is sanctioned and the route rejection is independently
reproduced and logged. One cheap mechanical fix clears both.

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution (CLAUDE.md); date 2026-09-29; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 1 (plan T-21).

---

## F-1 (class 2, blocking) — empty `WHEN CONSTR 2` arm: zero statements, unsanctioned

**Where:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol:219-223`

```
219              WHEN CONSTR 2 (WS-TREASURY-MAP, WS-TREASURY-HASH)
220      *    TreasuryWithdrawals (ConstitutionSorted.hs 263): the
221      *    source's own pconstant True - the arm accepts
222      *    unconditionally; the binds state the arm's wire
223      *    shape and are deliberately unconsumed.
224              WHEN OTHER
```

The arm carries only column-7 comment lines — zero statements. Four independent
authorities forbid this shape:

1. **Grammar floor:** `docs/CABOL - Formal Grammar Specification.md:129-132` —
   `<evaluate-statement> ::= EVALUATE ( <identifier> | TRUE ) { WHEN
   <value-or-condition> <statement> { <statement> } } [ WHEN OTHER <statement>
   { <statement> } ] END-EVALUATE` — every WHEN arm requires at least one
   `<statement>`.
2. **Shipped parser:** `src/parser/parser.mly` `when_constr_arm` production —
   `WHEN CONSTR tag = INTEGER_LITERAL LPAREN binds = separated_list(COMMA_DELIM,
   constr_bind) RPAREN stmts = nonempty_list(statement)` — `nonempty_list` makes
   ≥1 statement mandatory, so this arm is a syntax error on the post-lock route
   too, not merely pre-lock pending-route.
3. **Canonical authority:** `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:68-88`
   — every `WHEN CONSTR` arm (including the accepting `WHEN CONSTR 2
   (RV-ADMIN-PK)` arm that falls through to the trailing `ACCEPT.`) carries at
   least one statement.
4. **Corpus convention:** mechanical scan (python3, this session) of all 114
   corpus `.cabol` artifacts + 8 canonical `ref.cabol` + LOCK found exactly two
   empty WHEN arms in existence: this one and W5 sibling CU-166 `.cabol:190`
   (itself unreviewed — not an accepted precedent). Every accepted artifact
   gives each arm ≥1 statement.

Also unrecorded: LIMITATIONS.md flags the multi-tag dispatch composition
(uncertainty 3) but never discloses the empty arm — so the deviation is neither
sanctioned nor recorded (rubric class 2 + the W5 deviation-without-justification
law).

**Exact correction (choose one, both mechanically minimal):**

- **(a) Recommended — purely authority-grounded (LOCK shape):** put `ACCEPT`
  inside the arm and delete the trailing `ACCEPT.` (artifact line 233). LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol:47-55` is the byte-locked
  precedent for a branch-internal `ACCEPT` with no trailing accept, all failure
  arms `REJECT BECAUSE`; `ACCEPT` is a statement in the shipped parser
  (`src/parser/parser.mly:1951`).
  ```
              WHEN CONSTR 2 (WS-TREASURY-MAP, WS-TREASURY-HASH)
                  ACCEPT
  ```
- **(b) Alternative — FC05 fall-through shape preserved:** keep the trailing
  `ACCEPT.` and put `CONTINUE` in the arm — `CONTINUE` is an implemented
  statement (`src/parser/parser.mly:1730-1732`, "COBOL no-op. Lowers to
  VUnit"). Weaker authority grounding (not exercised by the canonical set, cf.
  the style guide's caution on unexercised forms), so controller's call.

With either fix applied, re-run the parse gate and re-confirm A6.

---

## Class 1 — Fidelity (blocking): PASS

- Source of record read in full (277 lines) and hash-verified:
  `shasum -a 256` → `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc`
  (matches the row pin). Artifact hash-verified → `4e3ebc1e4c78755d2b77c551947f6775d058088d0788be927940c33bf80a2413`.
- **Purpose preserved, never swapped:** proposing. The TAG 5 LINKAGE boundary
  (`02 PROPOSING-INFO USAGE DATA TAG 5.`, artifact line 185) is the purpose
  declaration per the Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html:77-93`:
  "a constructor-bearing CABOL LINKAGE description" is a sanctioned purpose
  boundary; `ProposingScript = Constr 5 [ProposalIndex, ProposalProcedure]` at
  line 93). Correctly no `SCRIPT-PURPOSE.` paragraph (CBL-04 locked rule);
  purpose stated in the banner (`* purpose: proposing`, line 8).
- **Every policy leg accounted for:**
  - Tag 0 ParameterChange (source 255-262 runs the guardrail join): artifact
    REJECTs — keyed fail-closed leg, CBL-28(b) rung, recorded in LIMITATIONS.md
    with the correct justification (accepting would authorize unverified
    protocol-parameter changes) and the honest liveness loss (rejects compliant
    proposals the source conditionally accepts). Correct rung for a guardrail.
  - Tag 2 TreasuryWithdrawals (source 263 `pconstant True`): the arm accepts via
    fall-through to the trailing `ACCEPT.` — semantically faithful; only its
    zero-statement spelling is F-1.
  - Other tags (source 265 `perror`): `WHEN OTHER REJECT BECAUSE
    "GOVERNANCE ACTION NOT RECOGNISED"` — faithful; the neg12 test class was
    verified in the repo's test file (~line 213, `neg12 = mkFakeContextFromGovAction InfoAction`).
  - Non-proposing purposes (source 266 `_ -> perror`): realized by the TAG 5
    LINKAGE decode boundary — faithful direction (decode mismatch rejects).
  - Merge-join semantics in the banner verified line-by-line against source
    204-232: equal ids → validate + advance both; changed id above the config's
    → skip a config entry (222-225); changed id below → fail (225); changes
    remaining at config exhaustion → fail (231); changes exhausted → pass (228).
    Accurate.
  - Predicate semantics verified against 50-66 (int MinValue ≤ / MaxValue ≥ /
    NotEqual ≠), 103-121 (rational cross-multiplication), 163-165 ([num, den]
    decode), 169-186 (ParamList pairwise), 187 (ParamAny True). Accurately
    described; correctly not emitted as dead arithmetic (CU-164 law, verified
    accepted precedent).
  - Wire arities: ParameterChange binds 3 fields, TreasuryWithdrawals binds 2 —
    both pinned by sibling modules I verified (see Class 4) and consistent with
    the repo's own test builders.
- **Config first Data argument:** recorded gap with the correct reason chain
  (one-argument USING boundary at LOCK:45; no datum on a ProposingScript per
  Phase 8 wire facts; no expressible placeholder consumer). Not silenced.
- **Net acceptance relation** stated per CBL-28 and verified against the
  artifact's actual behavior: strictly stronger; accepts exactly tag-2
  proposals; no input accepted that the source rejects.
- No silent simplification found.

## Class 2 — Surface legality (blocking): ONE finding (F-1 above)

All other forms sanctioned:

- `USAGE DATA TAG n` tagged LINKAGE + positional `FILLER USAGE DATA. *>` skips
  (CBL-09; LOCK:10-29 — TxInfo's 16 fields in LOCK's exact order, with
  positions 8/9 spelled as FILLER where LOCK has TIME-RANGE/SIGNATORY);
  `02 REDEEMER USAGE DATA.` (LOCK:31; CU-086:165 identical); 04-level nesting
  under 03 (LOCK:36-37).
- TAG 5 on the script-info slot: Phase 8 authority line 93 (first cabol
  artifact to use it — no precedent to deviate from; the artifact sets the
  convention correctly from the authority).
- `01 WS-GOVERNANCE-BINDS.` + `05 … USAGE DATA.` per-arm bind targets: accepted
  precedent CU-086 `.cabol:133-134` (W1 r1 ACCEPT, itself citing the CU-019
  spelling).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE.`
  (CBL-15; FC05:68-88); scrutinee is an IDENTIFIER as the parser requires;
  comma-separated binds as in CU-086:196.
- `REJECT BECAUSE` with two distinct reason literals (CBL-07); trailing
  `ACCEPT.` (FC05:89); `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` single-argument
  (LOCK:45, LD-C3); named verb-shaped paragraph `VALIDATE-PROPOSAL.` (CBL-06/20);
  four divisions fixed order + `END CONTRACT CU-162-CONSTITUTION.` (CBL-01);
  `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05).
- No cross-language leakage: no host-language paths, no C-family operators, no
  pseudo-imports, no embedded UPLC, no invented keywords (A7 pass). No
  v3-pragma+mint-forms composition (no minting shell present — not applicable).

## Class 3 — Idiomaticity (quality): PASS

Reads like the FC00-FC07 canon: FC05-style shape-documenting banner
(FC05:6-32), FC05-style per-arm WS binds (FC05:43-53), dispatch-by-tag with
WHEN OTHER, CBL-07 distinct reject reasons. `CONTRACT-ID. CU-162-CONSTITUTION.`
derived from the unit id (CBL-20); `AUTHOR. "W5-CU-0162-CABOL."` matches the
accepted CU-086 `AUTHOR. "W1-CU-0086-CABOL."` convention; lane id short form
`w5-cu-0162-cabol` matches accepted W1 practice (`w1-cu-0086-cabol`,
`w1-cu-164-cabol`) — LIMITATIONS uncertainty 1 is resolved affirmatively by
precedent, no deviation. Column discipline verified mechanically this session:
0 tabs, all comments `*` at col 7, Area A at col 8, `USAGE` at col 32 on all
TAG lines (matching LOCK's layout), no code line >72 columns; only banner
lines 6 (sha256, 87 cols) and 12 (reviewer, 76 cols) exceed 72 — exactly the
accepted CU-086/CU-164/CU-143 convention as disclosed in LIMITATIONS
uncertainty 5. No quality findings beyond F-1 (which is blocking, not merely
quality).

## Class 4 — Honesty (blocking): PASS

Every testable companion claim was audited; none failed:

- All banner/LIMITATIONS source-line citations checked against the pinned
  source: 272-276 (mkConstitutionValidator), 247-248 (PProposingScript match),
  249, 250-252 (pasConstr decode), 253-265 (pcond), 256-261 (tag-0 arm), 263
  (tag-2 True), 265 (perror fall-through), 197-232 (prunRules), 222-225/228/231
  (join branches), 156-187 (pvalidateParamValue), 50-66, 103-121, 163-165,
  169-186, 187, 32-33 (pcheck), 273-275 (config decode). All accurate.
- `ConstitutionConfig.hs` sha256 verified:
  `77615f26ce3caac216592a0f54da79853190cac465f17b99a324c74d5422f5b4` — matches
  the banner's `77615f26…`. PredKey MinValue/MaxValue/NotEqual = tags 0/1/2 at
  its lines 27-29; ParamValue tags 0-3 at 42-48; PConfigEntry two-field record
  (paramId, paramValue) at 158-164 — all as claimed.
- Test-builder claims verified in
  `test/Constitution/Test/ConstitutionSorted.hs`: ProposalProcedure /
  ParameterChange Nothing changedParams Nothing builders at ~33-43; `pos5 =
  mkFakeContextFromGovAction (TreasuryWithdrawals Map.empty Nothing)` commented
  "always accepted" at ~108-110; `neg12 = … InfoAction` at ~213. All as claimed.
- Plinth-twin variant (ConstitutionSortedPlinth.hs, sha256 `cc221c36…`
  verified) recorded as unselected variant — correct W1-selection convention
  (the CU-164 r1 F-2 law, here applied from the start).
- Precedent citations verified as ACCEPTED artifacts: CU-086 (W1 r1 ACCEPT,
  a6 true), CU-164 (W1 r2 ACCEPT), CU-137 (W3 r1 ACCEPT) — and their cited
  content (WS USAGE DATA binds; "a dead COMPUTE would misstate enforcement";
  "no map literal or map-holding PIC exists on the locked surface") is really
  there.
- Lane honestly disclosed "no parser/build run" and the posture is stated with
  the exact net relation; VERIFICATION.md data matches my independent
  reproduction exactly (Class 6). No overstated fidelity, no missing limitation
  for any gapped policy leg, no fake verification data.

## Class 5 — License/provenance (blocking): PASS

BSD-3-Clause (permissive — no A8 issue). Artifact header lines 1-12 carry every
A1 field: unit-id, corpus-row CC-0162, source-repo, pin e21532661107…, path,
source sha256, license, purpose, base-commit 2c2700dc…, date 2026-09-29, lane,
reviewer `queued` — correct for a round-1 artifact (the parenthetical matches
the accepted CU-164 convention verbatim). SOURCE.md carries the matching block
and the correct artifact path/purpose.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section) records command via
`_build/install/default/bin/cabol`, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol:161:36`.
Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-162-…-pro.cabol:161:36
…  161 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
exit=1
```

Exact match (exit code and first diagnostic line). The rejection is the locked
`TAG 0` form at 161:36 — the identical A6 class as the LOCK baseline's 10:36
failure (style-guide A6 caveat): sanctioned form, pre-lock route. Logged ✓.
(The pre-lock route stops at line 161 and never reaches the F-1 arm at 219;
per the parser grammar cited in F-1, the post-lock route would reject line 219
as well — which is exactly why F-1 cannot hide behind A6.)

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact → `4e3ebc1e…a2413` (matches ask pin); on corpus
   source → `ab554403…4bcdc` (matches row pin); on ConstitutionConfig.hs →
   `77615f26…` (matches banner); on ConstitutionSortedPlinth.hs → `cc221c36…`
   (matches karda LIMITATIONS); test file hashed `69b2d4b9…`.
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   `…cabol:161:36` — matches VERIFICATION.md exactly.
3. Read the pinned source in full (277 lines) and line-verified every citation.
4. Read sibling modules read-only: ConstitutionConfig.hs (tag indexes, record),
   ConstitutionSortedPlinth.hs (hash only), test/Constitution/Test/ConstitutionSorted.hs
   (builders 33-43, pos5 ~108-110, neg12 ~213).
5. Phase 8 authority searched/read (lines 70-110): ProposingScript = Constr 5
   wire fact + LINKAGE-as-purpose-boundary sanction.
6. Grammar production read (`docs/CABOL - Formal Grammar Specification.md:129-132`)
   and parser productions read (`src/parser/parser.mly` evaluate_statement /
   when_constr_arm / when_other_clause / CONTINUE / ACCEPT).
7. Mechanical empty-WHEN-arm scan (python3) over 114 corpus `.cabol` + 8
   canonical `ref.cabol` + LOCK → only CU-162:219 and CU-166:190.
8. Mechanical layout scan (python3): tabs, col-7 stars, Area A, >72 columns.
9. Convention greps: lane ids and reviewer/author/banner-overflow lines across
   CU-086/CU-164/CU-143; review dossiers read-only for CU-086 (W1 r1 ACCEPT),
   CU-164 (W1 r2 ACCEPT), CU-137 (W3 r1 ACCEPT).

## What I did NOT check

- The unit's four non-cabol artifacts (pascard/abasik/karda/cardalog… namely
  .pascard/.abas/.karda/.clog) and their VERIFICATION.md entries — out of scope
  for this cabol review; not reproduced.
- No dune build / make was run (forbidden); the existing
  `_build/install/default/bin/cabol` binary was used as-is and was present and
  executable.
- Campaign ledgers (coverage.jsonl / review-log.jsonl / units.jsonl etc.) were
  not found under corpus-translation-2026-09-17/ and were not consulted beyond
  the review dossiers; no ledger was written.
- Corpus code was never executed (read-only).
- The Plutus V3 wire facts were cross-checked only against the Phase 8
  authority and the repo's own modules/tests, not against plutus-ledger-api
  sources.
- Whether a MAP-OF-based spelling could express more of the join was not
  adjudicated: the locked-surface campaign law and accepted CU-137 precedent
  treat data-map reads as a gap, and the pfix recursion / list-length gap
  (CBL-25) is independent of it.
- CU-166's parallel empty arm (same wave) was noted, not reviewed.
