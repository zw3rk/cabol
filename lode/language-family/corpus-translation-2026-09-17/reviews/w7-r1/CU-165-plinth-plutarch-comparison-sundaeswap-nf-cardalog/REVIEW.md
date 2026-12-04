# W7 r1 senior review — CU-165-plinth-plutarch-comparison-sundaeswap-nf x cardalog

**Verdict: REVISE** (one class-3 idiomaticity finding, exact correction below; all five
blocking classes pass; `a6_confirmed: true`)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); W7 round 1 (campaign plan T-21).
- Date of record: 2026-09-30 (wave pin; review executed 2026-10-02).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog`
  (sha256 `e8aee1fa7a9a59c08a1d2bb832992f2dc2564c023579a2e7b2727a3005315b19` —
  recomputed this session, matches the ask and `coverage.jsonl`).
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md audited as controller-assembled claims, none credited
  as proof — every load-bearing claim re-derived below.

---

## 1. Per-class scoring

### Class 1 — Fidelity (blocking): PASS

Source read in full (423 lines) with sha256 verified (`b99020a6…`, matches the pin).
Every policy-bearing leg of `Settings.hs` is either traced in the artifact or recorded
as a gap in LIMITATIONS.md (cardalog section):

| Source leg | Lines | Disposition in artifact/limits |
|---|---|---|
| Entry dual dispatch (PSpendingScript 412 / PMintingScript 419 / else perror 422) | 408-422 | header 14-21; purpose `spending+minting`, never swapped |
| PDJust datum decode / PDNothing perror | 413-418 | header 18-20; code comment (artifact:189) |
| pmultisigSatisfied: Signature/AllOf/AnyOf/AtLeast/Before/After/ScriptWit | 80-129 | LIMITATIONS:77-79; tags 0-6 verified against sibling |
| pfindOwnInput / plistHeadOutput positional walks | 135-150, 174-179 | LIMITATIONS:73 |
| pgetOutputDatum | 152-158 | LIMITATIONS:80 |
| pvalueWithoutLovelace (incl. `CurrencySymbol ""` at :167) | 160-171 | LIMITATIONS:75 (whole-leg gap, literal inside range) |
| pvalueIsZero no-mint | 181-184 | LIMITATIONS:76 |
| pmintsExactlyOneToken (incl. qty 1 at :348, name "settings" at :387) | 329-358 | LIMITATIONS:76, 83 |
| spendsBootUtxo / plistAnyInput | 389-396, 186-192 | LIMITATIONS:81 |
| pfindSettingsOutput inline-datum scan | 360-380 | LIMITATIONS:82 |
| pcheckSettingsAdminUpdate (admin multisig + 3 unchanged) | 198-225 | LIMITATIONS:77, 80 |
| pcheckTreasuryAdminUpdate (treasury multisig + 9 unchanged) | 231-288 | LIMITATIONS:77, 80 |
| psettingsValidator boundary (addr/value/noMint/dispatch) | 294-323 | header 21-35; gaps 2-5 |
| Redeemer tags SettingsAdminUpdate/TreasuryAdminUpdate | 316-323 | retained as tag facts (artifact:182-183), values verified |

- Tag values verified against the sibling types file (read this session):
  `SettingsState.hs` `makeIsDataIndexed` gives MultisigScript Signature=0…ScriptWit=6
  and SettingsRedeemer SettingsAdminUpdate=0 / TreasuryAdminUpdate=1 — the artifact's
  `settings_admin_update_tag(0). treasury_admin_update_tag(1).` (artifact:182-183) are
  correct. Sibling sha256 `cfe2642dd2a7a85a782445c531ad16cbc35b4109b4cb63fac0e07f0d8592a3ca`
  matches the `cfe2642d…` pin in LIMITATIONS:88.
- The would-be spending-head datum spelling (artifact:190-194) matches PSettingsDatum's
  12 fields in exact declaration order (psdSettingsAdmin…psdExtensions, verified against
  the sibling source).
- Reject-all posture is CLG-17 rung (b) with the net acceptance relation stated
  ("strictly STRONGER", LIMITATIONS:71) — direction verified correct (artifact accepts
  nothing; the source conditionally accepts) and the deployment warning is present.
- No silent simplification found; no purpose swap.

### Class 2 — Surface legality (blocking): PASS (a6_confirmed true)

Code section (artifact:163-183) uses only sanctioned forms:
- `:- module/2` first, wrapped export list — fixture:1 form (CU-161 uses the same wrap);
  module name `cu165_…` follows the accepted CU-061/CU-161 convention.
- `:- use_module(cardano_plutus_v3).`, `:- use_module(settings_datum_v1).` — fixture:2-3
  pattern; datum module named-not-resolvable per CLG-15 last row, noted (LIMITATIONS:84).
- `:- plutus(v3).`, `:- export_validator(settings_policy/1).` — fixture:5-6.
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` with `semidet` and type `integer`
  — LD-D3 authority-sanctioned (verified in PHASE8-DESIGN-ACTIONS.html LD-D3 section:
  `:- predicate(tx_signer_candidate/2). :- argument(… , 1, tx_info, in). …` and "det,
  semidet, multi, and nondet describe result count"); `integer, in` spelling identical to
  accepted CU-061 (artifact:108-116) and CU-037.
- Tag facts `settings_admin_update_tag(0).` — CLG-08 tag-fact form (FC05 dispatch:17-21;
  CU-061:118-120).
- No clause for the entry: CLG-17 explicitly permits "reject-all as the entry relation
  with a tag-fact ladder and no satisfying clause"; accepted precedent CU-061 (W1, final
  ACCEPT 2026-09-24 per review-log.jsonl) has the identical shape.
- No invented accessors, no cut/`;`/`->`/negation, no foreign marker comments, no
  fabricated literals (CLG-10 — none present), no traversal_bound — correctly omitted
  since no clause enumerates (unused bounds are LD-D2 errors; header:141-143).
- Route behavior treated as evidence per the ask: rejection at artifact:164:11
  (`invalid character '['`) is the same locked module form as fixture:1 that HARNESS.md
  records the fixture itself failing with (exit 1, `1:33 invalid character '['`).

### Class 3 — Idiomaticity (quality): ONE FINDING (F-1 below)

Otherwise reads exactly like the accepted same-posture precedent CU-061 and the
same-repo sibling CU-161: provenance block → directive skeleton → tag facts → trailing
posture comment; naming `settings_policy/1`, `…_tag/1` per CLG-14; lane id
`w7-cu-0165-cardalog` matches coverage.jsonl and the `w<wave>-cu-<row>-cardalog`
convention (CU-061: `w1-cu-0061-cardalog`).

### Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:
- "137 artifacts; 197 spending_script( code-position hits; 0 minting_script("
  (header:60-62, LIMITATIONS:88): reproduced at both reconstructible boundaries —
  pre-W7 127 files / 189 hits (`git ls-tree 0851e64b7^` + grep, %-initial lines
  excluded), current 154 / 218; the lane's 137/197 is an internally consistent
  mid-wave state (127+10 early W7 files → 189+8 hits; 12 of the 27 W7 files carry
  ≥1 hit today). minting_script( = 0 in code position pre-W7 and now (5 files mention
  it in comments only). Load-bearing conclusion (spending_script attested, minting_script
  never) holds at every state.
- "zero validity-end/upper relations": verified — only `tx_validity_start` (91) and
  `tx_validity_strict_after` (6) appear in code position; all 3 `tx_validity_end` hits
  are % comment lines (CU-082:43,81,116).
- "zero withdrawal-field relations": verified — 0 occurrences of any
  `tx_withdrawal`/`wdrl` accessor in code position; all 141 raw "withdraw" lines are
  user-defined predicate names (e.g. `withdraw_tag`, `selected_withdraw`).
- "FC04 authority_spent/2 has no locked counterpart": verified — 0 campaign code-position
  uses; the form exists only in the pre-lock example
  `examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3`.
- "pinned snapshot carries no LICENSE file": verified —
  `find . -maxdepth 2 -iname '*license*'` in the pin → 0 matches. (Corroboration, not
  credited as proof: the repo's own `plinth-plutarch-paper-code.cabal` declares
  `license: BSD-3-Clause`.)
- "count/2 is pre-lock only" and "tx_validity_start/2 yields only the closed lower
  bound": match CLG-11/CLG-07 verbatim.
- VERIFICATION.md data genuine: my own run reproduces exit 1 and the identical
  diagnostic prefix (§2 below). The lane honestly records "ran no builds, parsers, or
  compilers" while the gate rows are the controller's — consistent with coverage.jsonl.
- Net-relation sentence present and correct (CLG-17 requirement).

### Class 5 — License/provenance (blocking): PASS

Header block complete: unit-id, corpus-row CC-0165, repo, pin e2153266…, path,
source sha256 (recomputed, matches), license BSD-3-Clause, purpose, base commit,
date 2026-09-30, lane, reviewer `queued` — correct for a first-round artifact
(coverage.jsonl: `state: authored-pending-review`, `review: queued (W7 r1)`).
W7 license disclosure judged as the ask directs: the empty-repo-license situation and
the reliance on the controller's 2026-09-30 ruling are disclosed (LIMITATIONS:88), and
the ruled value is independently corroborated by the cabal field above.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all reproduced (§2).

---

## 2. Checks run (commands + outcomes)

1. `shasum -a 256` on artifact → `e8aee1fa…5315b19` (matches ask + coverage.jsonl).
2. `shasum -a 256` on corpus source `…/e21532661107/src/Settings/Contracts/Settings.hs`
   → `b99020a6…d26a2e34` (matches pin). Read in full.
3. `shasum -a 256` on sibling `…/src/Settings/Types/SettingsState.hs` → `cfe2642d…`
   (matches LIMITATIONS:88); cited line ranges 37-46 / 75-84 / 145-167 / 181-197 read —
   tags, redeemer order, 12-field datum order all confirmed.
4. `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-165-…-sundaeswap-nf.clog`
   (from repo root, exact ask command) → exit 1, first line:
   `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog:164:11-164:11: invalid character '['`
   — reproduces VERIFICATION.md's recorded diagnostic (truncated form) and exit.
5. Census sweeps (grep, %-initial lines excluded as the header specifies):
   spending_script( code-position: 218 across 154 files now; 189 across 127 pre-W7
   files; minting_script(: 0 both states; tx_validity_end: 0 code-position;
   tx_withdrawal/wdrl accessors: 0 code-position; authority_spent: 0 campaign
   code-position.
6. `find … -maxdepth 2 -iname '*license*'` in the pinned repo → 0 matches;
   `grep -i '^license' plinth-plutarch-paper-code.cabal` → `license: BSD-3-Clause`.
7. Precedent reads: locked fixture (`test/family/locked_fc01/family_vesting_claim.clog`
   — fixture:14 is the attested `spending_script/2`), CU-061 .clog (identical reject-all
   shape; lane `w1-cu-0061-cardalog`; final ACCEPT in review-log.jsonl 2026-09-24),
   CU-037/CU-161/CU-162 LIMITATIONS (LD-D3 note present in CU-037:44 and CU-061:57;
   absent in the W7 siblings), FC05 `dispatch.clog` (tag-fact idiom),
   FC04 `port.clog:3` (authority_spent).
8. Authority: PHASE8-DESIGN-ACTIONS.html LD-D3 section contains the exact
   `:- predicate/argument/determinism` directive forms and the semidet determinism
   token; HARNESS.md:74 records the cardalog route baseline (exit 1,
   `invalid character '['`) matching my reproduction.
9. coverage.jsonl / review-log.jsonl (read-only): CU-165 cardalog row matches the
   artifact (sha, lane, exit, state); CU-061 verdict history confirms accepted
   precedent status.

## 3. What I did NOT check

- No dune/make build was run (ask forbids); `_build/install/default/bin/cardalog` was
  used as found — it existed and executed.
- The lane's exact mid-wave census state (137 files / 197 hits) is no longer
  reconstructible post-commit; I verified both boundaries (127/189, 154/218) and the
  consistency argument only, as reported above.
- The four sibling language artifacts of this unit (cabol/pascard/adabasic/karda) are
  out of scope for this cell; unit-level posture divergence (mint-leg subject in
  cabol/pascard, spending in adabasic/karda, dual reject-all here) is disclosed
  per-language and is a controller reconciliation item per the ask — not a per-cell
  defect.
- The underlying license ruling (user-settled 2026-09-30) was not re-litigated; only
  the disclosure was judged.
- CU-201/CU-095/CU-084/CU-108 disposition texts were not opened; the load-bearing
  facts those citations support were re-established by my own sweeps (§2.5).

## 4. Findings

**F-1 (class 3 — idiomaticity; precedent deviation without recorded justification).**
The LD-D3 tag-fact directives at artifact:175-180 are authority-sanctioned
supplemental forms that no canonical `.clog` uses, and CLG-12 requires that fact to be
"note[d] … in LIMITATIONS.md when used". Both accepted precedents the artifact itself
cites as its spelling sources comply: CU-061 LIMITATIONS.md:57 ("LD-D3 directive
declarations … authority-sanctioned supplemental forms that no canonical `.clog` uses
yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary") and
CU-037 LIMITATIONS.md:44. CU-165's LIMITATIONS.md cardalog section carries no LD-D3
note (grep `LD-D3|directive` → 0 hits); the note exists only in the artifact header
(artifact:143-145). Per the review law ("a W7 artifact deviating from an accepted
precedent without recorded justification is an idiomaticity finding") this is a
finding; the `.clog` itself is clean.
**Exact correction** (revise lane / controller): append to the cardalog section of
`examples/corpus-idiomatic/cardano-2026-08-29/CU-165-…-sundaeswap-nf/LIMITATIONS.md`:
"LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`,
artifact:175-180) for the two tag relations are authority-sanctioned supplemental
forms no canonical `.clog` uses yet (CLG-12); the `integer` type atom follows the
CU-037/CU-061 spelling (pre-lock FC05 dispatch.clog:7 vocabulary) — pending-route with
the whole artifact."

Non-finding observations (no action required):
- Census "137/197" describes a mid-wave corpus state; consistent with both verified
  boundaries (§2.5) — recorded as honest, not exact-today.
- The trailing comment's perror-arm list "(150, 158, 179, 418, 422)" omits the nil-branch
  perror at Settings.hs:147 inside the same gapped helper (135-150); trivial, not
  policy-bearing.

## 5. A6 determination

`a6_confirmed: true` — every locked-surface form used is authority-sanctioned
(fixture directive skeleton + LD-D3 directives + semidet + CLG-08 tag facts + CLG-17
reject-all/no-clause posture, all precedent-matched), and the parse failure was
reproduced by me and is logged in VERIFICATION.md. The artifact is
accepted-pending-route once F-1 is applied.
