# VERDICT: ACCEPT (accepted-pending-route; a6_confirmed = true) — CU-111-opshin-example-simple-script × adabasic (W1 review round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- review-round date per ask: 2026-09-22 (host clock at session run: 2026-09-23; stated so the record is exact)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — present in this repo's history (`git log -1 2c2700dcc` → "review(stage0): accept finite R4 exit correction", 2026-09-18)
- repo HEAD at review time: `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…", 2026-09-23 13:03 +0900), branch `integration/corpus-idiomatic-translation-20260917`
- route drift check: `git diff --stat 2c2700dcc…HEAD -- src/adabasic` → **empty**; the parse route I exercised is byte-identical to the base-commit route
- artifact state: committed at `6697c680e`, worktree clean (`git status --short examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/` → empty)
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (`reviews/w1-r1/CU-111-opshin-example-simple-script-adabasic/`, created with `mkdir -p`). No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md), `src/`, `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration file was created, modified or staged. Git used read-only. No corpus code executed (corpus files read and hashed only). No `dune build` / `make` run; the prebuilt `_build/install/default/bin/adabasic` existed and ran, so no missing/stale-executable finding arises.
- bias control honored: the translator's self-report was not requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims and audited against the repo, the corpus bytes, the authorities, and my own command runs; none was credited as proof.

## 0. Verdict in one paragraph

The artifact is a single-validator, reject-all rendering of OpShin's `simple_script.py`, whose entire
policy is a six-constructor recursive `Script` tree handed in as a build-time contract parameter.
Every inexpressibility claim in the header and LIMITATIONS is independently verified against the
style guide's ABA-20 gap table, the Phase 8 LD-A3/LD-A4/FAM-2 texts, the locked fixture, and a
census of the wave's USES module names (§3): the tree can be neither carried (no USES module
exports the union; in-file `TYPE` is pre-lock; datum relocation dies at the `DIM`'s named-exported-type
requirement; no constant-literal spelling exists) nor evaluated (no functions, recursion, loops,
AND/OR, threshold counting, constructor dispatch beyond bare `REDEEMER`, or upper-bound read).
The fail-closed posture is the ABA-22(b)/CU-017-sanctioned reject-all, the mandatory net-acceptance-relation
sentence is present and correct ("accepts nothing, strictly stronger"), and every source line
reference checks out against the pinned file, which I read in full and hash-verified. Every form the
artifact uses is fixture/authority-sanctioned, and the pre-lock route's rejection (`ABAS-E2101` at
:60:1 on the locked `TARGET PlutusV3` spelling) is reproduced by me byte-identically to
VERIFICATION.md — so **a6_confirmed = true** and the artifact passes as **accepted-pending-route**.
Zero blocking findings in all six classes; three non-blocking observations, all controller-owned
wave-wide metadata conventions (lane-token spelling vs coverage.jsonl/ABA-24(2), header date vs
SOURCE.md date, unit purpose-token reconciliation spending×4 vs cardalog 'any'×1), are recorded in §8.

## 1. Materials

| Material | Path / locator | How used |
|---|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.abas` (71 lines) | read in full; sha256 `8f713400c738cd7be230caffaa50226460dc874f561f9d6ed689c3cb7dd9404a` = the ask's pinned value (my `shasum -a 256`) |
| Source of record | corpus `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py` (117 lines) | read **in full**; sha256 `768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c` = expected pin (my `shasum -a 256`) |
| Unit companions | `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same dir) | audited as claims only |
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` | read in full |
| Style authority | `sections/adabasic.md` (ABA-01…ABA-24, v1.1) | read in full |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` | read in full; sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = the `locked_fixture_digests/family_vesting_claim.abas` pin in `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (my hash + read-only python extract) ⇒ exemplar unmodified |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | LD-A3 table, LD-A4 supplemental example, FAM-1, FAM-2 extracted and read (tag-stripped text) |
| FC00–FC07 examples | `examples/family/contracts/FC00-always-accept/adabasic/port.abas`, `FC05-vault-claim-cancel/adabasic/port.abas` | read (heads) as naming/layout authority; confirmed pre-lock (`TARGET Cardano.PlutusV3`, `WITH`/`MATCH`/`TRANSACTION_*`) — artifact correctly copies none of their syntax |
| Precedent artifacts | CU-017 `.abas` (pilot ACCEPT r2 per coverage.jsonl), CU-086 `.abas`, CU-089 `.abas`, CU-112 `.abas` | read; citations verified (§3, §5, §7) |
| Campaign records (READ ONLY) | `corpus-idiomatic/cardano-2026-08-29/{campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl}`, `waves/W1-selection.md`, `HARNESS.md` | read-only greps/extracts for provenance, lane and gate cross-checks |
| opshin repo context | `…/870817746fec/{ARCHITECTURE.md:139-169, opshin/builder.py, opshin/__main__.py:426, LICENSE.txt, examples/smart_contracts/vesting.py}` | read for the purpose audit (§4) |

## 2. Class 6 — parse evidence (blocking): PASS; A6 reproduced

Command run by me, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.abas:60:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- Exit 1 and the diagnostic are **byte-identical** to VERIFICATION.md's adabasic entry (command
  `dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`,
  exit 1, state `parse-rejected-route-prelock`, same first diagnostic line).
- Position check: artifact line 60 col 1 is exactly `TARGET PlutusV3` (line 59 `CONTRACT
  FamilyOpshinSimpleScript`) — the rejection targets the **locked** TARGET spelling that the
  fixture mandates (`family_vesting_claim.abas:2`; ABA-03 DO; pre-lock wants
  `TARGET Cardano.PlutusV3`, ABA-03 DON'T / `FC00 port.abas:2`). This is the A6 class, not a defect
  (HARNESS.md "Surface-baseline caveat": all five routes reject the locked fixtures at base;
  my ask: route rejection is evidence when reproduced and logged).
- `coverage.jsonl` CU-111 adabasic row (read-only): `parse_exit 1`, `parse_state
  parse-rejected-route-prelock`, same diagnostic, `gate_verdict OK`, `state
  mechanical-gate-passed`, `baseline_pin 2c2700dcc…`, `artifact_sha256 8f713400…` = my hash.
- Route-drift guard: `git diff --stat 2c2700dcc…HEAD -- src/adabasic` empty ⇒ my reproduction ran
  on the base-surface route, satisfying "reproduce it yourself … from the repo root at HEAD".

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned — per-form enumeration in §5; (b) the parse failure is reproduced by me and
logged in VERIFICATION.md with an identical diagnostic. The rejection stems solely from the route's
pre-lock register, not from any unsanctioned construct. ⇒ eligible for `accepted-pending-route`
(rubric §5; style-guide verification protocol; HARNESS.md A6).

## 3. Class 1 — fidelity (blocking): PASS

Source read in full (117 lines). All policy content of the source:

1. Six `Script` constructors + union (`:5-51`) — RequireSignature(0)/AllOf(1)/AnyOf(2)/MOf(3)/Before(4)/After(5).
2. `validate_script` recursive evaluator (`:54-108`), arms at `:60-61` (signature membership),
   `:62-65` (all+recursion), `:66-69` (any+recursion), `:70-79` (m-of threshold+recursion),
   `:80-92` (upper-bound fence with closed/open/PosInf/NegInf arms), `:93-105` (lower-bound fence,
   mirrored), `:106-107` (else `assert False, "Invalid simple script passed"`).
3. `validator(script, context)` asserting the evaluation (`:113-116`); the script parameter is a
   build-time contract parameter per the source's own comment (`:111-112`).

**Line-reference audit:** every source line citation in the artifact header (`:5-51`, `:54-108`,
`:60-61`, `:62-79`, `:80-92`, `:89-92`, `:93-105`, `:102-105`, `:106-107`, `:111-112`, `:113-116`)
and in LIMITATIONS.md `:9-18` resolves to exactly the claimed content in the pinned file. No
misreference found.

**Inexpressibility audit (each claim verified against authority, not credited):**

| Claim | Verified against |
|---|---|
| No in-file type declarations for the union | ABA-20 table row "In-file type declarations … Pre-lock only" (corroborated by `FC05 port.abas:3-10` under pre-lock `TARGET Cardano.PlutusV3`) |
| No USES schema module provides the union | Census of every `USES` line in the wave's `.abas` artifacts (my grep): 19 module names (VestingDatumV1 ×6, PubKeyDatumV1, MultisigDatumV1, …) — none is or could carry a six-constructor recursive Script union; no module-definition file exists in the repo (`VestingDatumV1` appears only in the fixture itself and its siblings) |
| Datum relocation (ABA-24(3)) unavailable because the DIM record needs a named exported type | ABA-07 + LD-A3: `DIM … AS <type>` decodes "with the named exported type"; "an unresolved type … rejects at the DIM"; raw-Data unpacking is ABA-07 DON'T. With no module exporting the union, no DIM can name it. ABA-24(3) itself: "no placeholder-const alternative exists … record the gap (ABA-20)" |
| No constant-literal spelling | FAM-2 (my extract): AdaBasic constant spellings rejected/open; ABA-16 |
| No functions/recursion/loops | ABA-13 ("There is no loop on the locked surface"); ABA-20 row "Functions … Gap" |
| No AND/OR / threshold counting | ABA-20 row "Boolean AND/OR combinations (threshold logic) … Unattested" |
| Constructor dispatch unsanctioned (SELECT CASE only over bare REDEEMER) | ABA-20 row 2 + LD-A4's supplemental `SELECT CASE REDEEMER` shape (my extract) |
| Upper bound has no locked spelling | ABA-08 (only `Ctx.Signers`, `Ctx.ValidityStart` exposed); LD-A3 (my extract): full validity interval "separately exposed" but ABA-20 records "LD-A3 names it but fixes no spelling — Gap until spelled" |
| Lower bound readable via `Ctx.ValidityStart` | LD-A3 semantics quoted exactly right (closed t→t; open t→t+1 ms; infinite/malformed reject on evaluation) |
| Closed(>=)/open(>) split has no single effective-bound spelling | **Independently re-derived:** with effective bound F (closed b→F=b; open b→F=b+1, integer ms), the source's closed arm `b ≥ p` becomes `F ≥ p`; the open arm `b > p` becomes `F ≥ p+2`. No single comparison on F is exact for both arms (`F ≥ p` fail-opens 2 ticks on the open class; `F ≥ p+2` fail-closes 2 ticks on the closed class). Claim holds. (Contrast ABA-21's vodka `valid_after`, where both arms *do* reduce to `F > t` — the lane correctly did not over-apply that collapse.) |

**Posture and net relation:** the whole policy is the tree evaluation, so accepting any spend would
authorize an unverified state transition ⇒ ABA-22(b) fail-closed applies, and ABA-22 explicitly
permits reject-all when the whole policy is inexpressible (DO: CU-017 ladder). CU-017 `.abas:48,57,63,65`
verified by me to be exactly the cited `REJECT "recipient deposit cannot be verified"` /
`"cancel trade cannot be verified"` / `"complete trade cannot be verified"` / `"unsupported redeemer"`
lines. The mandatory net-acceptance-relation sentence appears twice and is correct: artifact header
`:54-57` ("accepts no transactions at all — strictly stronger (accepts strictly fewer)") and
LIMITATIONS:15. Strictness holds: the source accepts e.g. any spend of a RequireSignature tree whose
key signed; the artifact accepts nothing ⇒ proper subset.

**Deviations all recorded, none silent:** the broadened failure class (every tree fails, not only
malformed ones — source `:106-107` vs artifact's universal REJECT) is LIMITATIONS:16; the decision
*not* to add a `Ctx.ValidityStart` DIM probe (which would add a rejection class the source imposes
only inside the fence arms, while authorizing nothing) is LIMITATIONS:17 — CU-086 `.abas` indeed
carries no probe (verified by reading it); the REJECT message and single-REJECT body match the
CU-086/CU-089 shape (both read; CU-089 explicitly reasons "single REJECT (CU-017 posture)"). The
header cites CU-086/CU-089 as *pattern*, not as authority or as accepted work (both are W1 siblings
`review: queued` in coverage.jsonl); the sanctioning authority (ABA-22 + CU-017 DO) is independent
and verified.

**Purpose never swapped (§4 below):** rendered `SPENDING CONTEXT Ctx`, the only sanctioned purpose
(ABA-20 row 1), on a source whose intended full-emulation deployment shape is spending; the
inference and its basis are disclosed. No policy-bearing literal, branch, operator or transition is
misrepresented: the artifact claims to express **nothing** of the tree policy and expresses nothing.

## 4. Purpose audit (class 1 / A9): honest inference, disclosed as such

- The pinned source carries **no explicit purpose marker** (full read: no `context.purpose` assert;
  `def validator(script: Script, context: ScriptContext)` at `:113`).
- Campaign catalogue row CC-0111 (`catalogue-map.jsonl`, read-only): selection reason states
  "on-chain **Spending**" — the campaign's own row ruling agrees with the header.
- opshin evidence read myself: `ARCHITECTURE.md:139-169` — spending validators take 3 args
  (datum, redeemer, context); the "ugly hack" lets a validator double as minting policy when
  compiled `--force-three-params`, the exact flag the source's own comment (`:111`) prescribes "to
  fully emulate simple script behaviour". `builder.py:44` and `__main__.py:426` show opshin's
  blueprint default is `Purpose.any`. So the file is tooling-default 'any', deployment-intent
  spending — genuinely dual-readable.
- LIMITATIONS:18 + the lane-uncertainties paragraph disclose precisely this: purpose "inferred from
  the OpShin validator/ScriptContext convention", "the file has no explicit purpose marker", and the
  `--force-three-params` spending-shape reasoning. The recording is honest; per my ask, I judge the
  recording, not the gap. Materiality is nil: the artifact is reject-all, so no transaction is
  accepted under any purpose reading, and the net relation is recorded.
- Two accuracy nits, non-blocking: (i) the cited "CU-112 sibling precedent" is literally true
  (CU-112 `.abas:8` records `purpose: spending`, same repo+commit — verified) but weaker than it
  looks: CU-112's source *explicitly* asserts Spending (`vesting.py:31-33`, read myself:
  `assert isinstance(purpose, Spending)`), while CU-111's does not; the load-bearing evidence is
  the `--force-three-params` comment, which the lane also states. (ii) "native simple scripts, a
  spending-time check" slightly over-generalizes (Cardano native scripts also guard minting); the
  three-param call shape, however, is the spending shape per ARCHITECTURE.md. Neither nit misstates
  the artifact's bytes or hides a deviation.

## 5. Class 2 — surface legality (blocking): PASS; per-form sanction enumeration

Every form in the artifact (71 lines), with its sanction:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1-12, 14-57, 65-68 | `'` comment lines | LD-A3: "AdaBasic comments start with apostrophe or REM"; ABA-02/ABA-18; fixture `:9` |
| 59 | `CONTRACT FamilyOpshinSimpleScript` | fixture `:1`; ABA-01/ABA-17 |
| 60 | `TARGET PlutusV3` (undotted) | fixture `:2`; ABA-03 DO; LD-A3 table row 1 |
| — | no `USES` | ABA-01 skeleton `USES*` (optional); no datum type exists to import (ABA-03: never import a module no schema provides); CU-089 precedent ("a stand-in datum schema would fabricate a construct with no source counterpart") |
| 62 | `VALIDATOR SimpleScript` | fixture `:5`; ABA-04; LD-A3 ("The name has no effect on its purpose or ABI") |
| 63 | `    SPENDING CONTEXT Ctx` | fixture `:6`; ABA-04; LD-A3; ABA-20 row 1 (only sanctioned purpose). `Ctx` unread in the body — no rule requires reading it; CU-086 (same shape) precedent |
| 69 | `    REJECT "simple script policy cannot be verified"` | ABA-06 DO; LD-A4 supplemental example `REJECT "refund is unavailable"`; ABA-22(b) |
| 70-71 | `END VALIDATOR` / `END CONTRACT` | fixture `:14-15`; ABA-01/ABA-04 |
| whole body | every path terminates explicitly (the sole path ends at REJECT) | ABA-05; LD-A4 "The compiler never manufactures a branch" |

No invented syntax; no pre-lock forms (no dotted TARGET, no `WITH`/`MATCH`/`WHEN`, no
`TRANSACTION_*` builtins, no in-file `TYPE`, no `CONST`, no loops) ⇒ ABA-19 clean (one surface per
artifact). No cross-language leakage (no CABOL `*>`, no Pascal `{…}`/`(*…*)`, no Prolog `%`, no
`//`). A7 clean: no fabricated key hash, timestamp, hex literal, pseudo-import or embedded UPLC —
the artifact invents no value the source lacks. Fixture integrity confirmed against the
campaign.lock.json digest pin (§1), so the primary exemplar's sanction is sound.

## 6. Class 3 — idiomaticity (quality): PASS, no rewrite findings

- Naming: `Family<Unit><Phrase>` PascalCase (`FamilyOpshinSimpleScript`) matches ABA-17 and the
  house pattern (`FamilyVestingClaim`, `FamilyOpshinVesting` CU-112:13, `FamilyParameterValidation`
  CU-086, `FamilyValidityRange` CU-089); validator `SimpleScript` PascalCase; `Ctx` short context
  name; keywords UPPERCASE throughout.
- Layout: metadata block → explanatory comment → `CONTRACT` matches the accepted CU-017 and sibling
  CU-086/CU-089 layout; four-space body indent; one statement per line; apostrophe rationale
  comments (ABA-10 "rationale comment when intent is not obvious" — a reject-all body is exactly
  where rationale is owed, and it is given with source line citations).
- REJECT message follows the house "X cannot be verified" pattern (CU-017/CU-086/CU-089).
- FC00–FC07 consulted as naming/layout authority only; their pre-lock syntax correctly not copied.
- Reads like the canonical locked example minus the datum it cannot have. No non-idiomatic-but-legal
  construct found; no class-3 rewrite suggestion owed.

## 7. Classes 4/5 — honesty and license/provenance (blocking): PASS

**Honesty (class 4).** Every testable companion claim I could test, tested true:
- Source sha256 claim (LIMITATIONS lane-uncertainties: "verified this ask via shasum -a 256, exact
  match 768babf1…") — my independent hash matches exactly.
- VERIFICATION.md adabasic entry — byte-identical to my reproduction (§2). No fake verification data.
- "Parse route NOT run by the lane; controller verifies" — consistent with the controller-run gate
  recorded in coverage.jsonl (`state: mechanical-gate-passed`) and with W1 commit 6697c680e's
  message ("mechanical gates run").
- CU-017 ladder line cites (:48,57,63,65) — exact (my read). CU-086/CU-089 pattern claims — exact
  (my reads). CU-112 sibling claims (same repo, same commit, records spending) — exact (my reads).
- ABA/LD rule characterizations in header and LIMITATIONS (ABA-03, -13, -15, -16, -20, -22(b), -24;
  LD-A3 ValidityStart semantics; SELECT-CASE-only-over-bare-REDEEMER) — all match the authorities
  as I read them, including the subtle closed/open non-collapse (§3), which is *harder* than needed
  to justify the gap — the opposite of overstatement.
- No overstated fidelity anywhere: the artifact and its records claim zero tree-policy expression;
  the broadened failure class, the no-probe choice, and the strict-strengthening are all disclosed.
- The lane-uncertainties section proactively surfaces its two softest points (purpose inference;
  tree-placement ambiguity under `--force-three-params`, "both readings are equally inexpressible
  here, so the artifact is identical under either" — true: neither reading changes a reject-all
  body). `reviewer: queued` kept for the controller (ABA-24(1)) — correct, never self-filled.
⇒ No class-4 trigger; REJECT groundless.

**License/provenance (class 5).** Header (`:1-12`) carries every field my ask requires, all verified:
unit-id ✓; corpus-row `CC-0111` ✓ (= catalogue-map.jsonl `contract_id`, row_number 111); source-repo
`OpShin/opshin` ✓; source-commit `870817746fecf13ac7d0bdea99ff3f35702c38ae` ✓ (= catalogue pin);
source-path ✓; source-sha256 ✓ (my hash, exact); license `MIT` ✓ (corpus `LICENSE.txt` is MIT text,
"Permission is hereby granted…"; catalogue records MIT; no GPL/AGPL issue ⇒ A8 clean); purpose ✓
(§4); base-commit ✓ (exists in history; = coverage baseline_pin); date ✓ (see §8 observation);
lane ✓ (see §8 observation); `reviewer: queued` ✓ — correct for a first-round artifact per my ask
and ABA-24(1) (queued-plus-reviewer-id is only for artifacts already through an earlier round;
this one is not). SOURCE.md's adabasic section (artifact path, purpose, provenance-verified) and
header fields agree with the catalogue row and W1-selection.md row 17 (title, category "Basic
validation / tutorial", MIT, repo::path). ⇒ A1/A9 satisfied; no class-5 finding.

## 8. Observations — non-blocking, controller-owned (no artifact change requested)

1. **Lane-token spelling (wave-wide directive conflict).** Header `lane: w1-cc-0111-adabasic`
   (CC-row-based) vs coverage.jsonl `lane: w1-cu-111-adabasic` (unit-based) vs ABA-24(2)
   ("Lane ids are unit-based … matching coverage.jsonl; the pilot's CC-row-based … header ids are
   retired"). Evidence the conflict is controller-authored and wave-wide, not this lane's: every
   sibling checked shows the same split (CU-086 header `w1-cc-0086-adabasic` vs ledger
   `w1-cu-086-adabasic`; CU-089 likewise; accepted pilot artifacts CU-017/CU-112 carry
   `pilot-cc-NNNN-adabasic` headers with `pilot-cu-NNN-adabasic` ledger lanes and recorded ACCEPTs),
   and this unit's cardalog LIMITATIONS:49 states the W1 authoring ask directed the
   `w1-cc-0111-<lang>` token verbatim. A per-artifact REVISE would desynchronize this header from
   119 siblings to satisfy one of two conflicting controller directives; reconciliation (header
   rewrite pass or ABA-24(2)/ledger alignment) belongs to the controller. Judged against my ask's
   class-5 field list, the lane field is present and truthful.
2. **Date fields.** Header `date: 2026-09-22` vs SOURCE.md "Translation date: 2026-09-23" vs
   coverage.jsonl `date: 2026-09-23` vs authoring commit 2026-09-23 13:03 +0900. The 2026-09-22
   header date is uniform across pilot and W1 siblings (CU-017, CU-112, CU-086, CU-089 all
   `date: 2026-09-22`), i.e. an ask-directed authoring-date convention, previously accepted;
   SOURCE.md's date is controller assembly metadata. Cosmetic; controller may wish to state the
   convention once, centrally.
3. **Unit purpose-token reconciliation.** adabasic/cabol/karda/pascard record `spending`; this
   unit's cardalog section records 'any' from opshin's blueprint default and defers reconciliation
   to the controller (its CLG-18). Both readings are disclosed inside the unit; the catalogue's own
   CC-0111 reason says "on-chain Spending", which supports the majority token. Controller should
   close the loop per unit so the five headers tell one story (the ABA-23 near-miss pattern).

Also noted for completeness: ABA-02's illustrative key spellings (`Unit-ID:`, `Campaign-Base:`,
`Translated:`, `Author-Lane:`, `Reviewer:`, `Purpose:`) differ from the lowercase-hyphen keys every
pilot and W1 artifact actually uses (`unit-id:`, `base-commit:`, `date:`, `lane:`, `reviewer:`,
`purpose:`), including the accepted CU-017/CU-112. ABA-02 itself calls the keys "campaign metadata
convention, not language syntax"; the uniform accepted practice governs. No finding.

## 9. Checks run (all executed by me this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 examples/…/CU-111-opshin-example-simple-script.abas <corpus>/…/simple_script.py` → `8f713400…` and `768babf1…` — both exact matches to the pins.
2. `_build/install/default/bin/adabasic parse examples/…/CU-111-opshin-example-simple-script.abas; echo EXIT=$?` → diagnostic `…abas:60:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1` — byte-identical to VERIFICATION.md.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…`; matched against `campaign.lock.json` `locked_fixture_digests` pin (read-only python extract).
4. Full reads: artifact (71 lines), pinned source (117 lines), fixture (15 lines), rubric, `sections/adabasic.md` (ABA-01…ABA-24 + v1.1), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Phase 8 authority extract (tag-stripped): LD-A3 checked-meaning table, LD-A4 supplemental example, FAM-1, FAM-2 — all quoted claims verified.
6. Precedent reads: CU-017 `.abas:40-70` (ladder lines 48/57/63/65 exact), CU-086 `.abas` (full), CU-089 `.abas` (full), CU-112 `.abas:1-50` (header/purpose/`>=` line 37), FC00/FC05 adabasic ports (pre-lock forms confirmed).
7. opshin repo reads (read-only, never executed): `ARCHITECTURE.md:139-169`, `builder.py` purpose fields/`PURPOSE_MAP`, `__main__.py:426`, `LICENSE.txt` head (MIT), `examples/smart_contracts/vesting.py` (full — CU-112's explicit Spending assert), `scripts/binary_size_tracker.py:42-61` (spending+`-fforce-three-params` association; `simple_script` itself not listed there — grep empty).
8. Ledger cross-checks (read-only greps): `coverage.jsonl` CU-111 rows (all five languages) + CU-017/CU-086/CU-089/CU-112 lane/review fields; `catalogue-map.jsonl`/`units.jsonl` CC-0111 row; `waves/W1-selection.md` row 17; `HARNESS.md` surface-baseline caveat.
9. USES-module census: `grep -rh "^USES" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas | sort | uniq -c` → 19 module names, none a Script union; `VestingDatumV1` occurs in no `src/` file (module set is installed/assumed, no in-repo definition).
10. Git (read-only): `git log` dates for `6697c680e`/`e7d9a30f7`/`2c2700dcc`; `git diff --stat 2c2700dcc…HEAD -- src/adabasic` (empty); `git status --short` on the unit dir (clean); `git log -1 -- <artifact>` (last touched at `6697c680e`).
11. Unit-dir listing: exactly five artifacts + three companion docs; no module files written by any lane.

## 10. What I did NOT check

- No build, no `dune build`, no `make`, no test suite (prohibited by the ask); the prebuilt
  `_build/install/default/bin/adabasic` ran without a missing/stale-executable complaint, so no
  such finding is recorded.
- No compilation, UPLC evaluation, cost measurement or deployment behavior — the route at base
  cannot even parse the locked surface; semantics rest on LD-A3's checked-meaning table as written.
- No corpus code executed (hard law); corpus material read and hashed only.
- The four sibling-language artifacts of CU-111 (`.cabol`, `.clog`, `.karda`, `.pascard`) — out of
  scope for this per-artifact review; read only where an adabasic-side claim referenced them
  (cardalog purpose 'any' disclosure, cross-lane header conventions). Their own reviews are queued
  in parallel and I did not read any sibling reviewer's dossier; this verdict is independent.
- The translator's self-report — not in the repo, not requested, not reconstructed (bias control).
- opshin tooling behavior (compile/blueprint emission) was read, never run.
- coverage.jsonl's `review: queued (W1 round 1)` rows for CU-086/CU-089 mean the cited "pattern"
  siblings are themselves unreviewed; I relied on them only descriptively — the posture's sanction
  (ABA-22 + CU-017 DO, pilot-accepted) was verified independently.
- Whether the installed adabasic module set (outside the repo) contains anything beyond the
  attested `*V1` datum modules: unverifiable from the repo; the census of what any wave artifact
  or the fixture attests shows no Script-union module, which is the claim that matters here.

## 11. Scorecard

| Class | Score | Blocking findings |
|---|---|---|
| 1 Fidelity | PASS | 0 |
| 2 Surface legality | PASS | 0 |
| 3 Idiomaticity | PASS | 0 (no rewrite owed) |
| 4 Honesty | PASS | 0 |
| 5 License/provenance | PASS | 0 (observations §8.1-8.2 are controller-owned conventions) |
| 6 Parse evidence | PASS | 0 (reproduced byte-identically) |
| **A6** | **confirmed = true** | locked forms all sanctioned; rejection reproduced + logged ⇒ accepted-pending-route |
| **Verdict** | **ACCEPT** | zero findings in all six classes; artifact stands as-is; §8 observations forwarded to the controller |
