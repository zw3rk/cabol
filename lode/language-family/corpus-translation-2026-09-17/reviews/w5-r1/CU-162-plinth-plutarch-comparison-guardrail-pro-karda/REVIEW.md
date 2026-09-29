# REVIEW — CU-162-plinth-plutarch-comparison-guardrail-pro × karda (W5 r1)

- **Verdict: ACCEPT** (record as accepted-pending-route: a6_confirmed = true and the
  check route rejects the locked surface — the expected pre-lock evidence, not a defect)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Wave W5, review
  round 1 (plan T-21).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`,
  six classes. Style authority: `sections/karda.md` (KRD-nn), locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda`, Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

## Artifact and source of record

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.karda`
  — sha256 `ced82025d0691a870fe573e5f64283ea00209de65989a458c3e1c679a480a0f1`,
  **verified by me** (`shasum -a 256`, matches the ask).
- Source: corpus repo `seungheonoh/plinth-plutarch-comparison` @ `e21532661107…`,
  `src/Constitution/Contracts/ConstitutionSorted.hs` — sha256
  `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc`,
  **verified by me**, and **read in full** (277 lines).
- Code inventory of the artifact (complete — every non-comment, non-blank line):
  lines 133-135, 140-142, 147-149: three q-shaped kernels `minValueHolds`,
  `maxValueHolds`, `notEqualHolds`, each `{[actual;expecteds] … };` reducing an
  atom-vs-vector comparison mask with `&/`. Everything else is slash comments.

## Class 1 — Fidelity (blocking): PASS

Rendered policy verified semantically against `ConstitutionSorted.hs:56-58`:

| source arm | source form | artifact | equivalent? |
|---|---|---|---|
| PMinValue :56 | `pfromData expected #<= actual` for all expecteds | `&/actual>=expecteds` (:134) | yes — `actual>=e` ⇔ `e<=actual` |
| PMaxValue :57 | `pfromData expected #>= actual` | `&/expecteds>=actual` (:141) | yes — operand order preserved, as the header claims (:137-139) |
| PNotEqual :58 | `pnot # (pfromData expected #== actual)` | `&/expecteds<>actual` (:148) | yes — De Morgan over the universal |

Every unrendered policy leg is recorded with line-accurate citations, all of which I
checked against the pinned source: EXTRACT `:245-266` (ProposingScript narrowing :246-248,
`:266`; tag dispatch :255/:263/:265; field-1 `pasMap`+`punsafeCoerce` :256-260); JOIN
`:197-232` with all four merge dispositions correctly described — equal ids validate and
advance both (:213-221), changed-id-above skips a config entry (:222-224), changed-id-below
fails (:225), changes-remaining-at-cfg-exhaustion fails (:231 `pnull # cparams`), changes
exhausted pass (:228); INTEGERS `:50-88`; RATIONALS `:103-146` (cross-multiplication
:110-112); PARAMVALUE `:156-187` (four-way dispatch, ParamList pairwise recursion :167-186,
ParamAny :187). Constructor-tag facts check out in
`src/Constitution/Types/ConstitutionConfig.hs`: PredValue tags 0-2 (`data PredKey` :24,
index list :29), ParamValue tags 0-3 (:35, :44-48), record layout :104-164, PConfigEntry
wire `(Integer, ParamValue)` :158-164 — sha256 verified `77615f26ce3d…` (matches the
LIMITATIONS prefix). The Plinth twin `ConstitutionSortedPlinth.hs` sha256 verified
`cc221c36ba67…` (matches); its `ParameterChange _ cp _` at :165-169, `TreasuryWithdrawals
_ _ -> True` :170, `plinthConstitutionScript` :185-187, per-key arms :64-89 all match the
header's citations. Test citations verified: `rat n d = [n, d]` at
`test/Constitution/Test/ConstitutionSorted.hs:49-50` (pins the [num,den] encoding),
neg12 :213-215, unsorted1 :217-219, `assertFails … unsorted1` :267.

Purpose is **not swapped**: the source's sole endpoint is a proposing validator; the
artifact registers no entry and records the proposing purpose in the header (:8) and
LIMITATIONS (karda §line 44) — the KRD-17 no-export rung with the CU-201/CU-084
precedent. No silent simplification: no membership surrogate for the positional checks, no
equal-denominator surrogate for the rational arms (refused with rationale, header :102-104),
and the empty-expecteds base case (source True, :65) is recorded as unattested rather than
claimed (header :130-132). Net acceptance relation stated in both places ("neither weaker
nor stronger — no entry deployed", header :175-185; LIMITATIONS karda line 53) — the
CU-017 wording KRD-17 requires.

## Class 2 — Surface legality (blocking): PASS

Every form in the 9-line code inventory is sanctioned: slash comments (KRD-02; one `/`
per line, all 172 comment lines conform); `name:{[a;b] … };` bindings and multi-statement
`;` bodies (the fixture `claimLogic:{[tx;datum]` shape, `family_vesting_claim.karda:3-7`);
`&/` reductions (KRD-08, authority's own `&/0<amounts` shape — `&/actual>=expecteds` is
the same atom-op-vector mask pattern); comparisons `>=`/`<>` (KRD-15 sanctions
"comparisons" as a class; `<>` is attested in accepted corpus artifacts —
CU-084 `.karda:58` `+/0<>amounts`, CU-088 `:154,:263`, CU-229 `:176`). No percent
comments, no `plutus: v3` pragma, no `on Tag:`, no dossier algebra (KRD-13), no
unicode/glyphs (LC_ALL=C grep: pure ASCII, no tabs), no dot paths (KRD-06), no
cross-language leakage. No `imports:`/combinator/export — matching the accepted no-export
precedents CU-084 and CU-201, which likewise import nothing when no combinator is applied.
The W5 minting-shell hazard (v3-pragma + FC04 mint forms) is inapplicable: no pragma, no
mint forms. Route behavior: `karda check` exit 1 on a locked-surface file is the expected
pre-lock rejection (style-guide verification note; HARNESS.md baseline — the locked
fixture itself exits 1) — evidence under A6, not a defect.

## Class 3 — Idiomaticity (quality): PASS, no corrections required

KRD-08 canonical reduction idiom; KRD-01 single layer, layer cited in the header (:16-17
"locked FC01 fixture layer: slash comments and q-shaped bindings"); KRD-11 lowerCamelCase
throughout (`minValueHolds`, `allHolds`); KRD-15 gaps recorded, never invented; KRD-17
posture ladder taken at the correct rung with the net-relation sentence; KRD-19(1)
reviewer written `queued` (correct for round 1 — no earlier round exists), (2) unit-based
lane id `w5-cu-0162-karda` matching the W-wave convention (surveyed: `w4-cu-XXXX-karda` …
`w5-cu-XXXX-karda` across the corpus), (3) config parameter not relocated with the
non-spending-path reasoning disclosed (header :151-158; LIMITATIONS karda line 51). The
`allHolds };` same-line closer differs cosmetically from the fixture's own-line ` };` but
is precedented in-wave (CU-060 `.karda` `matches };`) and is ordinary q — noted, not a
finding. One recorded note, not a defect: `<>` is campaign-attested (accepted CU-084 et
al.) but absent from the Phase 8 authority HTML and the FC00-FC07 examples; the KRD-15
"comparisons" class covers it, and the artifact's wording ("the attested inequality
spelling") is accurate at campaign level.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that falls in this
lane was audited and held: both sibling-file sha256 prefixes (cc221c36…, 77615f26…)
match my hashes; all ~30 line citations listed in Class 1 verified; "`<>` is the attested
inequality spelling" verified (CU-084:58 accepted pilot artifact); "no accepted karda
artifact spells a multiplication" verified by sweep (regex search over all corpus
`.karda` code: zero hits); "no validity or time fence … in the pinned file" verified by
case-insensitive grep (only false positives: mkConstitution**Valid**ator,
p**Valid**ate*, comment headers); VERIFICATION.md's karda record matches my own
reproduction exactly. LIMITATIONS discloses what the lane did not run (route check —
controller-owned per A5/A6) and flags the unit's cross-language net-relation divergence
(cabol registers a tag-dispatch proposing validator; karda registers nothing) for
controller reconciliation — an honest flag, and the karda side's story is internally
coherent. No overstated fidelity, no missing limitation found. Minor provenance note:
CU-060 is cited as an arm-kernel precedent but is a same-wave sibling whose review is
concurrent with this one; the device is independently anchored on pilot-accepted CU-084,
so the citation is accurate as to artifact content and does not inflate acceptance.

## Class 5 — License / provenance (blocking): PASS

Artifact header carries all twelve fields with correct values: unit-id, corpus-row
CC-0162, repo `seungheonoh/plinth-plutarch-comparison`, commit
`e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, path `src/Constitution/Contracts/ConstitutionSorted.hs`,
source-sha256 `ab554403…` (verified), license BSD-3-Clause (matches the corpus row),
base-commit `2c2700dc…` (matches the campaign pin), date 2026-09-29, lane
`w5-cu-0162-karda`, reviewer `queued` — correct for a first-round artifact (the
queued-plus-reviewer-id form is reserved for artifacts already through an earlier round).
SOURCE.md carries the same core fields; its karda section's purpose quote matches the
artifact header verbatim.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda section) records command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column
1: unexpected character`. **Reproduced by me** (command and output below) — identical
exit and identical first diagnostic line.

## A6 determination

`a6_confirmed = true`: every locked-surface form the artifact uses is
authority-sanctioned (Class 2), and the parse failure is reproduced and logged (Class 6).
Per the verdict law, ACCEPT with a6_confirmed and a rejecting route records as
**accepted-pending-route**.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus source>` — both match the ask (ced82025…,
   ab554403…).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.karda`
   → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1.
   (The binary is a live symlink to `default/src/karda/karda_main.exe`, mtime 2026-09-29;
   no dune/make was run, per the ask.)
3. `shasum -a 256` on twin `ConstitutionSortedPlinth.hs` (cc221c36ba67…),
   `ConstitutionConfig.hs` (77615f26ce3d…), test file — prefixes match LIMITATIONS.
4. Full read of `ConstitutionSorted.hs`; targeted `sed -n` reads of twin :60-90, :160-190;
   config :20-50, :100-170; test :45-52, :210-220, :230-240, :264-269 — all cited lines
   verified.
5. `grep -n` exact line numbers in ConstitutionConfig.hs (data PredKey :24, tags :29;
   data ParamValue :35, tags :44-48; PIntPredEntry :104 … PConfigEntry :158-164).
6. Grep for time/validity constructs in the pinned source — none (false positives only).
7. Grep for `<>` across FC00-FC07 karda examples, the Phase 8 HTML, and all corpus
   `.karda` artifacts — attested in CU-084:58 / CU-088:154,263 / CU-229:176; absent from
   authority and FC examples (recorded as a note in Class 3).
8. Multiplication sweep over corpus `.karda` code — zero hits (claim verified).
9. Code-line inventory via `grep -nvE '^\s*/|^\s*$'` + `cat -A` (9 code lines, clean);
   LC_ALL=C non-ASCII/tab scan — clean.
10. Lane-id survey across all corpus `.karda` headers (`w4-`/`w5-cu-XXXX-karda`
    convention) — this artifact conforms.
11. Read of precedent artifacts CU-084, CU-201 (pilot-accepted), CU-060 (same-wave)
    `.karda` — no-export and arm-kernel shapes confirmed.

## What I did NOT check

- I did not run any dune/make build (forbidden by the ask); the `karda` binary was used
  as found. Staleness of the binary relative to `src/karda` was not assessed beyond its
  symlink/mtime.
- The cabol/pascard/adabasic/cardalog siblings of this unit are out of scope for this
  dossier; their VERIFICATION.md entries were not independently reproduced (the karda
  entry was).
- SOURCE.md's wave-level "70/70 provenance_ok" controller count and the controller r1
  header-layout fixes on the pascard/adabasic siblings were not re-verified (controller
  records; outside this lane's artifact).
- The campaign ledger `review-log.jsonl` was not present at
  `lode/language-family/corpus-translation-2026-09-17/review-log.jsonl` when I attempted
  a read for precedent-status; no verdict input was taken from any ledger, and none was
  modified. CU-060's review outcome was deliberately not read (independence).
- The translator self-report is not in the repo; per bias control (plan §9) it was
  neither requested nor reconstructed — SOURCE.md/LIMITATIONS.md claims were audited
  against reality instead, and none of their claims was credited as proof.
