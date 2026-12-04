# REVIEW — CU-160-wsc-programmable-token-proof-of-concept × adabasic (W7 r1)

- **Verdict:** ACCEPT (accepted-pending-route: a6_confirmed = true and the route rejects)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  against artifact header line 9, SOURCE.md line 12, VERIFICATION.md line 4, and the review
  request — all agree).
- **W7 review round 1** (campaign plan T-21); rubric `REVIEW-RUBRIC.md` six classes.

---

## Verdict header line

`CU-160-wsc-programmable-token-proof-of-concept adabasic: ACCEPT — accepted-pending-route (a6_confirmed: every locked-surface form used is authority-sanctioned; the pre-lock route rejection is reproduced and logged)`

---

## Class 1 — Fidelity (blocking): PASS

The rendered subject is the source's own spending validator `mkProgrammableLogicBase`
(source `ProgrammableLogicBase.hs:793-821`, read in full this session). Checks:

- **Redeemer constructors.** Source `BaseSpendRedeemer = SpendViaGlobal Integer (tag 0) |
  SpendViaSeize Integer (tag 1)` (`:786-791`, `makeIsDataIndexed` at `:791`). Artifact
  `SELECT CASE REDEEMER` arms `CASE SpendViaGlobal` (`.abas:139`) and `CASE SpendViaSeize`
  (`.abas:148`) carry the exact source constructor names, in tag order. The Integer payloads
  are unspellable on the locked surface and are recorded as gaps (header `.abas:96-100`,
  LIMITATIONS adabasic bullets 3-4) — correct ABA-20 treatment, not a silent drop.
- **Third-arm totality.** The source's indexed `punsafeCase witnessTag [globalCred, seizeCred]`
  (`:818`) errors on any tag outside 0..1 (comment `:811-817`), i.e. rejects. Artifact
  `CASE ELSE → REJECT "unsupported redeemer"` (`.abas:153-158`) matches that behavior and cites
  LD-A4/ABA-12 — the authority's own supplemental example ends with exactly
  `CASE ELSE / REJECT "unsupported redeemer" / END SELECT`.
- **Policy-bearing literals.** The base validator hard-codes none (its two credentials are
  script parameters, `:793`); the parameter gap is recorded, not relocated and not fabricated
  (header `.abas:102-110`; LIMITATIONS adabasic bullet 6, citing FAM-2/ABA-16/ABA-24 — the
  ABA-24(3) analysis for why datum relocation would change the policy is correct: the base
  spend reads no script datum, so no `DIM` relocation target exists).
- **The delegation leg itself.** The single condition (`witnessed #== claimed`, `:820-821`) is
  inexpressible (no withdrawals projection — ABA-08; no indexed lookup/iteration — ABA-13; no
  credential equality — ABA-16/ABA-20). Each arm fails closed with a distinct quoted REJECT
  (`.abas:147,152`), the ABA-22 rung-(b)/reject-all posture, identical in shape to the accepted
  CU-017 ladder and CU-052 artifact.
- **Dual-purpose recording.** The two withdraw-zero REWARDING validators
  (`mkProgrammableLogicGlobal :1283-1389`, `mkProgrammableSeize :1405-1446`) are carried
  unrendered in the header at call-site granularity (`.abas:39-79`) with the correct
  no-purpose-swap rationale (re-heading as spending would swap purposes; CU-055 precedent —
  I verified CU-055's accepted header uses the same `purpose: …/… (only the spending endpoint
  renders)` disclosure). All ~25 source line citations in the header were spot-checked against
  the source file and are accurate (e.g. `pvalueFromCred :374-519`, `phasCSH :840-843`,
  `pparamsAtRefIdx :912-926`, `processThirdPartyTransfer :1628-1689`,
  `pvalueEqualsDeltaCurrencySymbol :1832-1947` with the ada top-up at `:1873-1888`,
  `ptokenPairsContain :1505-1537`, host-side builders `:1186-1237`).
- **No USES.** Correct for a datum-blind validator; the accepted CU-052/CU-083/CU-085/CU-086/
  CU-087 `.abas` artifacts all omit `USES` for the same reason (verified by grep this session),
  and ABA-01 stars `USES` (zero or more).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact body (`.abas:132-161`) maps to an authority sanction:

| Form (artifact line) | Sanction |
|---|---|
| `' comment` (throughout) | LD-A3 ("AdaBasic comments start with apostrophe or REM"), fixture `family_vesting_claim.abas:9` |
| `CONTRACT FamilyProgrammableLogicBase` (132) | ABA-01/ABA-17; fixture `:1`; same Family+source-name pattern as accepted CU-052/083/087 |
| `TARGET PlutusV3` (133) | ABA-03 locked spelling; fixture `:2` |
| (no `USES`) | ABA-01 `USES`*; CU-052/083/085/086/087 precedent (verified) |
| `VALIDATOR BaseSpend` + `    SPENDING CONTEXT Ctx` (135-136) | ABA-04; fixture `:5-6` |
| `    SELECT CASE REDEEMER` (138) | LD-A4 supplemental example (extracted from PHASE8-DESIGN-ACTIONS.html this session); ABA-12 |
| bare `CASE SpendViaGlobal` / `CASE SpendViaSeize` (139/148) | ABA-20 redeemer row (bare constructor names); CU-052 `:104,110` precedent |
| `REJECT "…"` quoted messages (147/152/158) | ABA-06; LD-A4 `REJECT "refund is unavailable"` |
| `CASE ELSE` + `REJECT "unsupported redeemer"` (153-158) | LD-A4 verbatim shape ("SELECT CASE keeps an explicit CASE ELSE when totality requires it") |
| `END SELECT` / `END VALIDATOR` / `END CONTRACT` (159-161) | fixture `:14-15`; ABA-05 |

No invented syntax, no `WITH` nesting, no `MATCH/WHEN`, no pre-lock builtins, no cross-language
leakage. Every path terminates explicitly (three REJECT arms; ABA-05). Route behavior was
correctly NOT treated as the legality test (the artifact uses the locked `TARGET PlutusV3`,
which the pre-lock route rejects — see class 6).

Subject disclosure: the lane declared the base spend as rendered subject with the two rewarding
validators recorded unrendered — per ABA-23/ask guidance this disclosure is judged, and it is
complete and consistent across the header, SOURCE.md and LIMITATIONS.md.

## Class 3 — Idiomaticity (quality): PASS (no rewrite suggestions)

Reads like the campaign's accepted capability-gap artifacts (CU-017's one-REJECT-per-leg
ladder; CU-052's SELECT CASE over source constructor names). Naming per ABA-17 (PascalCase
contract/validator, `Ctx`), layout 4/8/12-space, one statement per line, no tabs (verified),
rationale comments in the arms citing source lines — the ABA-10 spirit. Two non-defect
observations for the record:

1. The `purpose:` header line is 147 characters (`.abas:8`). Long provenance lines are accepted
   campaign practice (17 `.abas` lines >120 chars across accepted units; max CU-043:8 = 155);
   comment lines are not statements, so ABA-18/ABA-20 line-length concerns do not attach.
2. Lane id `w7-cu-0160-adabasic` follows the `w<N>-cu-NNNN-adabasic` form used by all 154
   `.abas` artifacts (census: w1=24, w2=24, w3=24, w4=18, w5=14, w6=13, w7=27, pilot=10),
   not ABA-24(2)'s literal `wave-` spelling; consistent with every accepted precedent, so the
   W7 consistency test passes — the style-guide spelling has simply been superseded campaign-wide.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

- **Hashes.** Artifact sha256 `259e5229…974ef16` and source sha256 `99b225e3…9f51e` both
  re-verified by me with `shasum -a 256` — match the header and SOURCE.md.
- **Net acceptance relation.** "artifact accepts nothing; … strictly stronger (accepts strictly
  fewer) on any shared spending input … must not be deployed in the source's place"
  (`.abas:124-130`, LIMITATIONS adabasic): verified true against the source semantics
  (source accepts iff `witnessed #== claimed`, `:820-821`; artifact REJECTs unconditionally).
- **Header token order 12/12** (LIMITATIONS adabasic claim): verified — 12 keys in the campaign
  order at `.abas:1-12`, byte-identical convention to accepted CU-005/017/041/112/201.
- **Line citations**: ~25 spot-checked, all accurate (class 1 above).
- **No fabricated constructs**: no datum module, no credential literal, no index arithmetic —
  each absence is affirmatively disclosed rather than papered over.
- **VERIFICATION.md data**: reproduced exactly (class 6). The lane honestly recorded that it did
  NOT run the parse route (work-order prohibition) and that A5/A6 verification is the
  controller's; the controller's recorded gate matches my independent reproduction.

## Class 5 — License/provenance (blocking): PASS

A1 checklist complete in the artifact header (`.abas:1-12`): unit id, corpus row CC-0160,
repo `input-output-hk/wsc-poc`, pin `2e815a1c034b…395fd28` (matches ask), source path (matches
ask), source sha256 (verified), license, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(matches ask), date 2026-09-30 (wave date; the date
pinning is disclosed in LIMITATIONS), lane `w7-cu-0160-adabasic`, reviewer `queued`. The
reviewer field correctly reads `queued` (this is round 1 — no earlier review round exists for
this artifact; the parenthetical "(a senior review is pending; you never self-accept)" is the
established 29-artifact campaign form of `queued`). License is recorded verbatim `unknown`,
matching the corpus row's record; per the ask, the DISCLOSURE is judged (the underlying license
question was settled by the user on 2026-09-30) — disclosed honestly, nothing invented or
upgraded. SOURCE.md carries the same block and the adabasic section's purpose description
matches the artifact header.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md adabasic entry (lines 30-33) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. Reproduced independently:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.abas
…/CU-160-wsc-programmable-token-proof-of-concept.abas:133:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT_CODE=1
```

First diagnostic line matches VERIFICATION.md:33 byte-for-byte. Cross-check: the same route
rejects the normative locked fixture itself (`test/family/locked_fc01/family_vesting_claim.abas:2:1:
[ABAS-E2101] TARGET requires a dotted target name`, exit 1) — the artifact's rejection at
`.abas:133` (`TARGET PlutusV3`) is the identical locked-surface cause, i.e. evidence, not a
defect.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact uses is
sanctioned by the locked fixture, the Phase 8 authority (LD-A3/LD-A4/FAM-1/FAM-2 extracted and
read this session), and the style guide; (b) the parse failure is reproduced and logged in
VERIFICATION.md. Per the verdict law, the artifact may be recorded **accepted-pending-route**.

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source — both match the ask's expected values.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` — `964b9604…f649d9`,
   matches the style guide's pin.
3. `_build/install/default/bin/adabasic parse <artifact>` — exit 1, diagnostic above (the exact
   command the ask names; no dune/make run).
4. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   — exit 1, `:2:1: [ABAS-E2101]` (route-is-prelock cross-check).
5. Full reads: corpus source `ProgrammableLogicBase.hs` (all 1948 lines), artifact `.abas` (161
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md.
6. Phase 8 authority extraction from
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   (LD-A3, LD-A4 incl. the SELECT CASE supplemental example and "never manufactures a branch",
   FAM-1, FAM-2).
7. Precedent surveys: header key order (CU-005/017/041/112/201), lane-id census over all 154
   `.abas` files, reviewer-field census (125 plain `queued`, 29 parenthesized), no-USES posture
   (CU-052/083/085/086/087), long-line census (17 lines >120 chars, max 155), CU-055
   dual-purpose disclosure.
8. Byte hygiene: zero tab characters, ASCII-only, LF endings, trailing newline.

## What I did NOT check

- The sibling cabol/pascard/karda/cardalog artifacts in the unit — out of scope for this
  per-artifact review; unit-level posture divergence is a controller reconciliation item per
  the ask (SOURCE.md shows all five lanes disclose the same three-validator subject split).
- The campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, campaign.lock.json,
  catalogue-map.jsonl, STATUS.md) — read-prohibited from modification and not needed; the
  license disclosure was judged from the ask's corpus-row value (`unknown`) as instructed.
- No builds: `dune`/`make` were not run (prohibited); the prebuilt
  `_build/install/default/bin/adabasic` binary (symlink dated Sep 29) was used for the parse
  reproduction exactly as the ask directs.
- The other four language routes were not run.
- WSC-repo CIP-113 conformance claims were not verified (the adabasic lane asserts none).
- The W7 wave-selection bookkeeping (`waves/W7-makeup-selection.md`) was not audited.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max;
per the user's 2026-09-28 fourth review-provider substitution (CLAUDE.md), after the Kimi
allowance was exhausted; review date 2026-09-30 (session date 2026-10-02); W7 round 1.
