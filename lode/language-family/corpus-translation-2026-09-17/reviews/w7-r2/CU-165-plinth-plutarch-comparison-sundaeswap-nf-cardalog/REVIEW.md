# W7 r2 FINAL senior review — CU-165-plinth-plutarch-comparison-sundaeswap-nf x cardalog

**Verdict: ACCEPT** (accepted-pending-route per A6 — `a6_confirmed: true`; zero
findings in all six rubric classes; the round-1 REVISE finding is applied exactly
and the revision introduced no new defects). Per L-5 this is the FINAL round: this
ACCEPT records the artifact accepted-pending-route; no further revise loop.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); W7 review round 2 (campaign plan T-21/L-5).
- Date of record: 2026-09-30 (wave pin; review executed 2026-10-02).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog`
  (sha256 `e8aee1fa7a9a59c08a1d2bb832992f2dc2564c023579a2e7b2727a3005315b19` —
  recomputed this session, matches the ask and `coverage.jsonl`; byte-identical to
  the round-1 state, as the round-1 correction targeted only LIMITATIONS.md).
- Bias control: translator/reviser/controller notes are not proof;
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as controller-assembled claims —
  every load-bearing claim re-derived below by my own reads and runs.

---

## 1. Round-1 corrections verification

Round-1 dossier (`reviews/w7-r1/CU-165-…-cardalog/REVIEW.md`) issued exactly one
finding with an exact correction. Verified against the current bytes:

**F-1 (class 3 — CLG-12 LD-D3 note missing from LIMITATIONS.md cardalog section):
applied-exactly.** `LIMITATIONS.md:87` carries the required sentence verbatim —
"LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`,
`:- determinism/2`, artifact:175-180) for the two tag relations are
authority-sanctioned supplemental forms no canonical `.clog` uses yet (CLG-12);
the `integer` type atom follows the CU-037/CU-061 spelling (pre-lock FC05
dispatch.clog:7 vocabulary) — pending-route with the whole artifact." — appended as
a bullet to the cardalog section exactly as the correction instructed. Verified
three ways: direct read of LIMITATIONS.md:87; the committed diff
(`git diff 0a6db8879^ 0a6db8879 -- …/LIMITATIONS.md` shows this line as the only
cardalog-relevant insertion; the same commit's only other unit change is the
pascard cell, out of scope here); and both internal references in the note check
out (artifact:175-180 are exactly the six directive lines; FC05
`dispatch.clog:7` is `pred claim_tag(integer::in) is semidet.` — read this
session). The `.clog` sha256 is unchanged from round 1, so the code artifact could
not have regressed. The worktree is clean for this unit (`git status --porcelain`
on the unit dir: empty).

## 2. Per-class scoring (afresh, fresh eyes)

### Class 1 — Fidelity (blocking): PASS

Source read IN FULL this session (423 lines), sha256 verified (`b99020a6…d26a2e34`,
matches the pin). Every policy-bearing leg of `Settings.hs` is traced in the
artifact or recorded as a gap in LIMITATIONS.md:69-89 — all line citations in the
header re-checked against the source this session:

| Source leg | Source lines | Disposition |
|---|---|---|
| Entry dual dispatch (PSpendingScript 412/PDJust 414-417 → psettingsValidator; PDNothing 418 perror; PMintingScript 419-421; else 422 perror) | 408-422 | header 14-21; purpose `spending+minting` never swapped |
| Boundary guard: address equality (299-305, 312-313), value-minus-lovelace equality (160-171 applied 308, `CurrencySymbol ""` at 167), no-mint (181-184 applied 309-310) | 294-323 | header 21-35; LIMITATIONS:73-76 |
| Redeemer dispatch SettingsAdminUpdate/TreasuryAdminUpdate | 316-323 | retained as tag facts (artifact:182-183), values verified below |
| pcheckSettingsAdminUpdate: settings-admin multisig + staking keys/treasury address/treasury allowance unchanged | 198-225 | header 29-32; LIMITATIONS:77, 80 |
| pcheckTreasuryAdminUpdate: treasury-admin multisig + 9 unchanged fields | 231-288 | header 33-35; LIMITATIONS:77, 80 |
| pmultisigSatisfied: Signature/AllOf/AnyOf/AtLeast/Before/After/ScriptWit | 80-129 | header 36-45; LIMITATIONS:77-79; tags 0-6 verified against sibling |
| pfindOwnInput outRef scan / plistHeadOutput first-output walk | 135-150, 174-179 | LIMITATIONS:73 |
| pgetOutputDatum | 152-158 | LIMITATIONS:80 |
| pmintsExactlyOneToken (single currency entry = own policy, single token "settings" qty 1 at :348/:387) | 329-358 | LIMITATIONS:76, 83; shape verified by my own read of the nested pelimList structure |
| spendsBootUtxo over plistAnyInput | 389-396, 186-192 | LIMITATIONS:81 |
| pfindSettingsOutput inline-datum script-output scan | 360-380 | LIMITATIONS:82 |
| bootUtxo parameter / TokenName "settings" constant | 408-409, 387 | LIMITATIONS:83 — not relocated, no literal fabricated |

- Tag values independently verified against the sibling types file (read in full
  this session, sha256 `cfe2642dd2a7a…` matches the LIMITATIONS:89 pin):
  `SettingsState.hs:37-46` makeIsDataIndexed gives Signature=0…ScriptWit=6;
  `:80-84` gives SettingsAdminUpdate=0 / TreasuryAdminUpdate=1 — the artifact's
  `settings_admin_update_tag(0). treasury_admin_update_tag(1).` are correct.
- The would-be spending-head datum spelling (artifact:190-194) matches
  PSettingsDatum's 12 fields in exact declaration order (SettingsState.hs:181-193:
  psdSettingsAdmin…psdExtensions) — verified field by field.
- Before/After semantics (finite bound with inclusive/exclusive refinement,
  non-finite → False) match source 107-126 exactly as header 42-43 states.
- Reject-all posture is CLG-17 rung (b); net-relation sentence present and the
  direction independently verified: the artifact's acceptance set is empty, a
  strict subset of the source's conditional acceptance set → strictly STRONGER;
  deployment warning present (header 120-121, LIMITATIONS:71).
- No silent simplification; no purpose swap.

### Class 2 — Surface legality (blocking): PASS

Code section (artifact:163-183) uses only sanctioned forms, each re-verified this
session:
- `:- module/2` first with wrapped export list — the fixture's form
  (`test/family/locked_fc01/family_vesting_claim.clog:1`, read this session);
  module name `cu165_…` follows the accepted CU-061/CU-161 convention.
- `:- use_module(cardano_plutus_v3).` / `:- use_module(settings_datum_v1).` —
  fixture:2-3 pattern; datum module named-not-resolvable per CLG-15 last row,
  disclosed (LIMITATIONS:84) — the fixture itself imports exactly such a module
  (`vesting_datum_v1`).
- `:- plutus(v3).`, `:- export_validator(settings_policy/1).` — fixture:5-6.
- LD-D3 directives `:- predicate/1`, `:- argument/4`, `:- determinism/2` with
  `semidet` — authority text re-extracted this session from
  PHASE8-DESIGN-ACTIONS.html LD-D3 section (verbatim directive forms; "det,
  semidet, multi, and nondet describe result count"); the `integer, in` spelling
  identical to accepted CU-061 (artifact:108-116, read this session) whose
  LIMITATIONS:57 carries the matching note.
- Tag facts — CLG-08 form (FC05 dispatch.clog:17-21; CU-061:118-120).
- No clause for the entry — CLG-17 explicitly permits "reject-all as the entry
  relation with a tag-fact ladder and no satisfying clause"; accepted precedent
  CU-061 (r2 ACCEPT 2026-09-24, review-log.jsonl read this session) has the
  identical shape.
- No invented accessors, no cut/`;`/`->`/negation (repo-wide sweep of code
  position across campaign + FC examples + fixture this session — none), no
  foreign marker comments, no fabricated literals (CLG-10), no traversal_bound —
  correctly omitted since no clause enumerates (LD-D2: unused bounds are errors).
- Route behavior treated as evidence per the ask and rubric §5: my own run
  reproduces the rejection at the locked module/2 export-list form (§5 below),
  the same `invalid character '['` class HARNESS.md:74 records for the locked
  fixture itself.

### Class 3 — Idiomaticity (quality): PASS

The single round-1 finding is now cured (§1). The artifact reads like the
accepted same-posture precedent CU-061 (directive skeleton → LD-D3 block with
comment → tag facts → trailing posture comment; near line-for-line same shape as
CU-061:100-131, re-read this session) and the same-repo sibling CU-161; naming
`settings_policy/1`, `…_tag/1` per CLG-14; lane id `w7-cu-0165-cardalog` matches
coverage.jsonl and the `w<wave>-cu-<row>-cardalog` convention (CU-061:11:
`w1-cu-0061-cardalog`). No new idiomaticity defects — the `.clog` is byte-identical
to round 1 and the LIMITATIONS addition mirrors CU-061 LIMITATIONS:57's note form.

### Class 4 — Honesty (blocking): PASS

Every testable claim re-audited this session; none overstated, none fabricated:
- Census "137 artifacts; 197 spending_script( code-position hits; 0
  minting_script(" (header:60-62, LIMITATIONS:89): I measured both reconstructible
  boundaries myself — pre-W7 (`git ls-tree 0851e64b7^`, 127 .clog files): 189
  spending_script( hits, 0 minting_script(; today: 154 files, 218 hits, 0
  minting_script(. The lane's 137/197 mid-wave state sits exactly between
  (127+10 files, 189+8 hits) and is disclosed as the lane's own 2026-10-02 greps.
  The load-bearing conclusion (spending_script attested, minting_script never in
  code position) holds at every state I measured.
- "zero validity-end/upper relations": verified — my sweep found 0 code-position
  `tx_validity_end`/`tx_validity_upper`/`validity_end`; only tx_validity_start
  (92), tx_validity_strict_after (8), tx_validity_lower (6, pre-lock) exist.
- "zero withdrawal-field relations": verified — 0 code-position
  `tx_withdrawal`/`wdrl`; all 141 raw "withdraw" code lines are user-defined
  predicate names (spot-checked CU-005: `withdraw_tag/1` declarations and fact).
- "FC04 authority_spent/2 has no locked counterpart": verified — 1 occurrence
  total, the pre-lock `examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3`
  (read this session); 0 in campaign code position.
- "pinned snapshot carries no LICENSE file": verified — `find . -maxdepth 2
  -iname '*license*'` in the pin → no match. (Corroboration only, not credited as
  proof: the repo's own `plinth-plutarch-paper-code.cabal` declares
  `license: BSD-3-Clause` — read this session.)
- All other "no attested relation" gap claims (address/credential, value-content,
  own-input/output selection, output-datum read, mint-field, input-field):
  verified by my relation-functor sweep over ALL campaign .clog + FC00-FC07
  cardalog + the locked fixture — the entire attested relation vocabulary is
  tx_signer/tx_signatory/tx_signed_by, tx_validity_start/strict_after/lower,
  tx_output, tx_redeemer_constr/message, spending_script, plus user-defined
  predicates; none covers those legs.
- Precedent citations are real: CU-083/CU-084/CU-095/CU-108/CU-161/CU-201 unit
  directories exist; CU-161 LIMITATIONS:85 (positional indexing) and :87
  (value-accounting) carry the cited records (grep this session).
- VERIFICATION.md data genuine: my own run reproduces exit 1 and the identical
  diagnostic (§5). The lane honestly records "ran no builds, parsers, or
  compilers" while the gate rows are the controller's — consistent with
  coverage.jsonl (read this session).
- Net-relation sentence present and correct (CLG-17 requirement).

### Class 5 — License/provenance (blocking): PASS

Header block complete and correct (artifact:1-12): unit-id, corpus-row CC-0165,
repo, pin e2153266…, path, source sha256 (recomputed, matches), license
BSD-3-Clause, purpose spending+minting, base commit 2c2700d…, date 2026-09-30,
lane w7-cu-0165-cardalog, reviewer `queued` plus prose — correct for an
unaccepted artifact at this round per the ask (r1 verdict was REVISE; the field
is controller-filled only after ACCEPT per CLG-19.1). coverage.jsonl row matches
the artifact exactly (sha, lane, parse_exit 1, state, review "REVISE (W7 round
1)"). W7 license disclosure judged as the ask directs: the empty-repo-license
situation and reliance on the controller's 2026-09-30 ruling are disclosed
(LIMITATIONS:89); the underlying user ruling is not re-litigated here.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cardalog section, lines 42-47) records command, exit 1,
mechanical state `parse-rejected-route-prelock`, and the first diagnostic line —
all reproduced by me this session (§5, command and output below). The recorded
truncated diagnostic matches the ask's expected first line and my reproduction's
prefix verbatim.

---

## 3. Checks run (commands + outcomes)

1. `shasum -a 256` on the artifact → `e8aee1fa…5315b19` (matches ask +
   coverage.jsonl; byte-identical to round 1).
2. `shasum -a 256` on corpus source
   `…/e21532661107/src/Settings/Contracts/Settings.hs` → `b99020a6…d26a2e34`
   (matches pin); file read in full (423 lines).
3. `shasum -a 256` on sibling `…/src/Settings/Types/SettingsState.hs` →
   `cfe2642d…8592a3ca` (matches LIMITATIONS:89 pin); read in full — tags
   0-6 (:37-46), redeemer 0/1 (:80-84), 12-field datum order (:181-193) confirmed.
4. Parse gate (exact ask command, from repo root):
   `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog`
   → **exit 1**, first line:
   `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog:164:11-164:11: invalid character '['`
   — reproduces VERIFICATION.md's recorded diagnostic (same prefix, truncated
   there) and exit. 164:11 is the wrapped module export list — the identical
   `invalid character '['` rejection class HARNESS.md:74 records for the locked
   fixture (1:33). Expected locked-surface evidence, not a defect.
5. Census sweeps (code position = non-%-initial non-empty lines; python over
   files/globs): today 154 .clog files → spending_script( 218 across 106 files,
   minting_script( 0; pre-W7 boundary via `git ls-tree -r --name-only
   0851e64b7^` + `git show` per file → 127 files, spending_script( 189,
   minting_script( 0. tx_validity_end/upper/validity_end: 0. tx_withdrawal/wdrl:
   0. authority_spent: 0 campaign (1 total = pre-lock FC04 port.clog:3).
   Relation-functor sweep across campaign + FC0*/cardalog + fixture: attested
   vocabulary = tx_signer(108)/tx_signatory(20)/tx_signed_by(1),
   tx_validity_start(92)/tx_validity_strict_after(8)/tx_validity_lower(6),
   tx_output(17), tx_redeemer_constr(169)/tx_redeemer_message(2),
   spending_script(219), minting_script(0) — nothing covering the recorded gaps.
6. `find … -maxdepth 2 -iname '*license*'` in the pinned repo → no match;
   `grep -i '^license' plinth-plutarch-paper-code.cabal` → `license: BSD-3-Clause`.
7. `git diff 0a6db8879^ 0a6db8879 -- <unit>/LIMITATIONS.md` → the F-1 sentence is
   the only cardalog-relevant change (one pascard-section edit in the same commit
   belongs to the pascard cell); `git status --porcelain -- <unit>/` → clean.
8. Authority/precedent reads this session: locked fixture
   (`test/family/locked_fc01/family_vesting_claim.clog`, 20 lines, fixture:14 is
   the attested spending_script/2), PHASE8-DESIGN-ACTIONS.html LD-D3 section
   (HTML-tag-stripped extraction: verbatim directive forms + determinism tokens),
   style guide `sections/cardalog.md` (all cited CLG rules), FC05
   `dispatch.clog` (full; :7 is the `integer::in` vocabulary; :17-21 the tag-fact
   idiom), FC04 `port.clog:1-10` (authority_spent), CU-061 `.clog:100-131` +
   LIMITATIONS:55-62 (accepted same-shape precedent + its LD-D3 note), CU-037
   LIMITATIONS:44 (LD-D3 note), CU-161 LIMITATIONS:85/:87 (cited records).
9. Ledgers (read-only): coverage.jsonl CU-165 cardalog row matches the artifact
   (sha, lane, exit, state, review); review-log.jsonl — CU-165 cardalog r1 REVISE
   (revise lane queued per L-5), CU-061-aiken-upgradable-multisig cardalog r1
   REVISE 2026-09-23 → r2 ACCEPT (FINAL) 2026-09-24 accepted-pending-route; W7-r1
   cardalog spread 21 ACCEPT / 6 REVISE.

## 4. What I did NOT check

- No dune/make build was run (ask forbids); `_build/install/default/bin/cardalog`
  was used as found — it existed and executed.
- The lane's exact mid-wave census state (137 files / 197 hits) is no longer
  reconstructible post-commit; I verified both boundaries (127/189 pre-W7,
  154/218 today) and the consistency arithmetic only, as reported in §2 class 4.
- The four sibling language artifacts of this unit (cabol/pascard/adabasic/karda)
  are out of scope for this cell; unit-level posture divergence (mint-leg subject
  in cabol/pascard, spending in adabasic/karda, dual reject-all here) is disclosed
  per-language in LIMITATIONS and is a controller reconciliation item per the ask —
  not a per-cell defect. (The pascard cell's own r1 correction, applied in the same
  commit, is likewise out of scope here.)
- The underlying license ruling (user-settled 2026-09-30) was not re-litigated;
  only the disclosure was judged, per the ask.
- CU-201/CU-095/CU-084/CU-108/CU-083/CU-052/CU-019/CU-025/CU-055 disposition texts
  were not opened beyond CU-161; the load-bearing facts those citations support
  were re-established by my own sweeps (§3.5) and the cited units' existence
  verified (§2 class 4).

## 5. Findings

None. Zero findings in all six rubric classes; the round-1 class-3 finding is
applied exactly and no new defect was introduced (the code artifact is
byte-identical to round 1; the only cardalog-relevant change is the verbatim
LIMITATIONS.md:87 insertion).

Non-finding observations (no action required, carried from r1, unchanged bytes):
- Census "137/197" describes a mid-wave corpus state; consistent with both
  boundaries I measured — recorded as honest, not exact-today.
- The trailing comment's perror-arm list "(150, 158, 179, 418, 422)"
  (artifact:188) omits the nil-branch perror at Settings.hs:147 inside the same
  gapped helper (135-150); trivial, not policy-bearing (the whole leg is a
  recorded gap; the omission understates rather than overstates).

## 6. A6 determination

`a6_confirmed: true` — every locked-surface form the artifact uses is
authority-sanctioned (fixture directive skeleton + PHASE8 LD-D3 directives with
the CU-061 `integer, in`/`semidet` spelling + CLG-08 tag facts + CLG-17(b)
reject-all/no-clause posture, all matched to the accepted CU-061 precedent), and
the parse failure is reproduced by me (exit 1, `164:11 invalid character '['` on
the locked wrapped-export-list form — the same rejection class the fixture itself
records) and logged in VERIFICATION.md. The artifact is recorded
**accepted-pending-route** — FINAL at this round per L-5.
