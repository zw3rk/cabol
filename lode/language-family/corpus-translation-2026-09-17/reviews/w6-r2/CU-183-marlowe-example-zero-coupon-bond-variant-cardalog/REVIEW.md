# Senior review — CU-183-marlowe-example-zero-coupon-bond-variant × cardalog (W6, round 2 — FINAL)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock
route rejects the locked surface, reproduced and logged below). Zero blocking
findings across the six rubric classes on a fresh, full re-score. The round-1
sole blocking finding (F-1, records-only: CLG-12 LD-D3 notation missing from
LIMITATIONS.md) is applied **exactly** — verbatim diff against the round-1
supplied text is clean — and the optional non-blocking line-citation nit is
applied as a records correction. The artifact bytes are unchanged from round 1
(sha256 = the ask's pin = round-1's recorded hash), so the revision could not
and did not introduce artifact defects; I re-scored all six classes from the
bytes anyway and re-derived every testable record claim myself. No finding at
any severity blocks acceptance; no finding suggests REJECT. Per the verdict
law this ACCEPT is FINAL at this round; per L-5 no third round exists.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md, after the Kimi allowance was
  exhausted); date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 2 (campaign plan T-21/L-5). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.clog`
  — 396 lines (`wc -l`), 107 non-`%` lines (`grep -cv '^%'`), read in full;
  sha256 `3fe12dd7e8c7b4b6e19eead691fc13020e5ec1d2de561c2acbc826c6097a3b3a`
  (my `shasum -a 256`) = the ask's pin = round-1's recorded hash (byte-identical
  artifact across rounds; the revision touched only `LIMITATIONS.md`).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml`
  — read **in full** (203 content lines); sha256
  `0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f` (my run) =
  the ask's expected value = artifact header :6 = SOURCE.md:9.
- **Companions audited as claims, credited as no proof:** `SOURCE.md`,
  `LIMITATIONS.md` (controller-assembled), `VERIFICATION.md` — every testable
  claim in them that I could run was run (§4, §6).
- **Bias control:** translator/reviser/controller notes are not proof; the
  round-1 dossier was read only to extract its findings and exact corrections
  for the corrections-verified step. The fresh score below was formed from the
  artifact, the source, the style authorities, and the rubric.

## 0. Round-1 corrections verified (on current bytes)

| Round-1 finding | Status |
|---|---|
| **F-1 (blocking, records-only):** append the CLG-12/LD-D3 notation bullet to the cardalog section of `LIMITATIONS.md`, after bullet 5, before "Lane uncertainties", exact text supplied in r1 §F-1 | **applied-exactly.** `LIMITATIONS.md:62` carries the bullet; a mechanical `diff` of :62 against the r1 supplied text (re-typed from r1 REVIEW.md §F-1 verbatim, this session) reports no differences — "VERBATIM MATCH". Position is as specified: after bullet 5 (:61, the net-relation bullet), before the "Lane uncertainties" paragraph (:65). Content of the bullet independently re-verified: the artifact has exactly 11 `:- predicate(` / 11 `:- argument(` / 11 `:- determinism(` directives spanning :262-294 (my `grep -c`); `integer` is pre-lock FC05 vocabulary (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:7` — my read); `tx_info` is the style guide's own CLG-12 example type (cardalog.md:280). |
| **Optional non-blocking nit:** the header's "add literals 60-62" citation is off by one (actual :61-63); r1 allowed the fix to live in LIMITATIONS rather than editing the hash-pinned artifact | **applied.** `LIMITATIONS.md:63` records the correction ("Records correction (W6 r1 review, non-blocking nit): … the deposit add/and pair sits at yaml :61-63 (`deposits:` :61, `add: 50000000` :62, `and: 3000000` :63; :60 is the role_token line)"). I re-checked against my full source read: `deposits:` :61, `add: 50000000` :62, `and: 3000000` :63, `:60` is `role_token: BorrowerRoleToken` — the record is factually exact; the companion pay is at :70-72 as the header says. |

No other file changed in the unit directory relative to round 1's audit basis
beyond the two appended bullets (artifact hash identical; the cardalog section
otherwise matches the r1-quoted bullets 1-5 and the uncertainties paragraph).

## 1. Class 1 — Fidelity (blocking): **PASS**

The pinned source's on-chain policy is the Initialize `source:` block (yaml
:35-87; the operation list is the marlowe-cli driver — the wave registry's own
model-translation note, `waves/W6-selection.md:23-25`, row 183 at :41). Every
policy-bearing literal, branch, operator, and state transition traces:

| Source (yaml, my full read) | Artifact | Verdict |
|---|---|---|
| Lender role deposits 50000000 lovelace (ADA = `''`/`''` :41-43) into its own account :37-45 | clause 1 (:328-339); leg enumerated header :151-171 | traced |
| Pay 50000000 to party BorrowerRoleToken :46-55 | clause 1 carrier `loan_paid_to_borrower/1` (:283-285, no clauses) | traced |
| Borrower deposits `add: 50000000` + `and: 3000000` = 53000000 :61-63 into its own account :58-68 | clause 2 (:348-359); sum stated :24-26, :343 | traced; arithmetic checked (50000000+3000000=53000000); yaml comment :29 ("loan amount is 50 ADA and the interest amount is 3 ADA") confirms the reading |
| Pay 53000000 to party LenderRoleToken :69-80, then `close` :81 | clause 2 carrier `repayment_paid_to_lender/1`; no third datum stage (header :89-90) | traced |
| Inner `timeout: relative: 240` :82-83, `timeout_continuation: close` :84 | close clause 3 (:371-381), fence `From >= RepayTimeout` | traced |
| Outer `timeout: relative: 240` :85-86, `timeout_continuation: close` :87 | close clause 4 (:386-396), fence `From >= LoanTimeout` | traced (driver-unexercised arm kept for branch completeness, A2) |
| Driver: ShouldFail empty-input close pre-fence :162-170; Sleep 240 :175; empty-input close :179-186; narration "receiving their 2 ADA back" :177; minLovelace 2000000 :32; narration :91 | header :33-42, :186-206, :208-218; close tag Constr 2 :114-129, :302-304 | traced; the row's namesake timeout-close behaviour is represented, not dropped |

- **Relative timeouts:** I verified the yaml pins NO absolute constant (both
  `relative: 240`, :83/:86) — nothing to spell as a literal, none fabricated
  (CLG-10/CLG-19). The creation-resolved value rides the datum
  (`zcb_state_awaiting_loan(LoanTimeout)` :333, `zcb_state_awaiting_repayment(RepayTimeout)`
  :353). Grounding re-verified by me: `marlowe-cli/src/Language/Marlowe/CLI/Types.hs`
  `someTimeoutToMilliseconds` (:672) resolves `RelativeTimeout seconds` via
  `addUTCTime seconds <$> getCurrentTime` (:674-676) into integer milliseconds,
  `toMarloweTimeout` (:684-685) wraps as `P.POSIXTime` — verbatim true (my
  `sed -n '655,690p'`). The trust-model disclosure (timeout field trusted like
  the stage tag) stands in header :97-101 and LIMITATIONS uncertainties :65.
- **Fence directions grounded:** I read `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`
  :605-640 verbatim — `When _ timeout cont` (:620): `endTime < timeout` →
  `NotReduced` (:623-624); `timeout <= startTime` → `Reduced … state cont`
  (:627-628); else `AmbiguousTimeIntervalReductionError` (:629-630). Deposit
  fences `From < Timeout` and close fences `From >= Timeout` over
  `tx_validity_start/2` follow these directions under the by-source rule
  (CLG-16: no vodka/opshin helper); the start-vs-interval-end edge is disclosed
  (header :137-149, LIMITATIONS uncertainties :65), not silently resolved.
- **Redeemer tags 0/1/2:** lane-chosen encodings of the three pinned input-list
  shapes (loan deposit :111-113; repayment arm :58-68 kept per A2; `inputs: []`
  :166/:180), disclosed as encodings (:114-129). The close-tag deviation from
  CU-169/CU-170's "no close tag is invented" is factually justified: CU-169
  :77-79 and CU-170 :235 say it on the premise "(no op exercises it)", and I
  grepped the seven distinct sibling yamls (CU-169/170/171/172/174/175/176/182;
  CU-172 and CU-182 share `swap-of-ada-for-ada.yaml` per their SOURCE.md) —
  **0 hits** for `ShouldFail|Sleep|inputs: []` in all seven; only this row's
  yaml (plus non-W6 `zero-coupon-bond-too-late.yaml`/`-immediate-timeout.yaml`)
  exercises the close path. Dropping the shape would drop the row's namesake
  behaviour (A2).
- **No silent simplification; purpose preserved (A2/A9):** every inexpressible
  leg (role-token authorization, deposit custody, role payouts, continuation
  relock, custody release) is enumerated per leg in the header (:151-206) and
  carried on five declared no-clause carriers (:280-294, directives only — the
  CU-145-accepted framing, CLG-17b). The Mint op and payout-script Withdraw are
  scoped off-chain (:59-71); `purpose: spending` not swapped (:73-76).
- **Net acceptance relation:** "stronger than the source" (header :220-232,
  LIMITATIONS :61) re-derived by me: all four clauses call a carrier with no
  defining clauses ⇒ no admissible context yields a solution; nothing is
  accepted anywhere, in particular nothing is accepted where the source rejects
  (the pre-fence close is rejected by the spelled fence and by the protocol's
  :627-628 rule alike).

## 2. Class 2 — Surface legality (blocking): **PASS** (F-1 now applied)

Code-line inventory (107 non-`%` lines incl. blanks — `grep -cv '^%'`; full
artifact read):

| Lines | Form | Sanction |
|---|---|---|
| :248 | `:- module(cu183_marlowe_example_zero_coupon_bond_variant, [zero_coupon_bond_variant_spend/1]).` | fixture:1 form; module name = unit lowercase snake (CLG-02); matches all nine W6 siblings' convention |
| :249-250 | `:- use_module(cardano_plutus_v3).` / `:- use_module(zcb_delayed_state_v1).` | fixture:2-3; CLG-15 product-schema row → A6; datum module lane-declared, disclosed header :241-242 + LIMITATIONS :60 |
| :252-253 | `:- plutus(v3).` / `:- export_validator(zero_coupon_bond_variant_spend/1).` | fixture:5-6; LD-D1; CLG-03 |
| :262-294 | 11 LD-D3 directive triples (11 each `:- predicate/1`, `:- argument/4`, `:- determinism/2` — my `grep -c`) | LD-D3 verbatim (CLG-12); tag tests `integer,in,semidet`, selectors `integer,out,semidet`, carriers `tx_info,in,semidet` = the style guide's own CLG-12 example types; **notation duty now discharged at LIMITATIONS.md:62 (F-1 applied exactly)** |
| :302-304 | `lender_deposit_tag(0). borrower_repay_tag(1). timeout_close_tag(2).` | FC05 dispatch.clog:17-18 idiom (CLG-08) |
| :306-316 | selectors over `tx_redeemer_constr/1` | FC05 dispatch.clog:20-21 idiom (CLG-08/CLG-09); pre-lock attested, pending-route noted (LIMITATIONS :60) |
| :328-396 | 4 nested-head clauses `script_context(TxInfo,_Redeemer,spending_script(_TxOutRef,just(<datum>(T))))` + `tx_validity_start/2` + one comparison | fixture:10-20 shapes (CLG-04/05/07); `<` and `>=` both sanctioned (CLG-16 comparison families; fixture:20 `>=`; accepted CU-169 spells `From <`); operands ground before comparison |
| (absent) | no `traversal_bound/2` | correct per LD-D2/CLG-13: no enumeration is walked (no `tx_signer/2` goal; carriers have no clauses); an unused bound is a located error |

A7 clean: no invented syntax, no cross-language leakage (no PasCard/BASIC/
COBOL/q spellings — scan of all 107 code lines), no embedded UPLC, no
fabricated hex or identity literals (no `pkh/1`, no quoted strings in code), no
pseudo-imports beyond the two CLG-15-recognized schema modules, no
cut/if-then-else/disjunction/negation/aggregates/recursion (my forbidden-form
grep over code lines: no hits), comments are `%`-only (CLG-01), one module per
file (CLG-02).

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads like the locked fixture extended by the canonical FC05 idiom: locked
directive skeleton in order (CLG-02), one explanatory `%` comment per clause
(CLG-01, modeled on fixture:9), tag facts + selectors exactly as
dispatch.clog:17-21, nested heads with deep datum patterns (CLG-04), one
comparison after grounding (CLG-07), snake_case policy-descriptive names —
`zero_coupon_bond_variant_spend`, `selected_timeout_close`,
`contract_release_executed` (CLG-14). One clause per case, four cases over two
datums × two actions (CLG-08). Lane id `w6-cu-183-cardalog` matches the uniform
wave convention (my `grep -h '^% lane:'` over all nine W6 Marlowe cardalog
artifacts: all nine are `w6-cu-NNN-cardalog`). Structure is the CU-169 sibling
extended by the two row-specific facts (datum timeout fields, close clauses) —
consistent campaign conventions, deviations recorded and justified (header
:100-129; LIMITATIONS uncertainties :65).

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was
re-run by me this session; none overstated, none fabricated:

- Source sha256 `0c35e64…dec1f` — my `shasum -a 256` = header :6 = SOURCE.md:9. ✓
- "Semantics.hs:620-630" and "Types.hs:672-679 / :684-685, read this session"
  (header :48-57, :131-149, :362-366; SOURCE.md cardalog :44) — I read both
  spans; every sub-claim (:623-624, :627-628, :629-630; :674-676, :684-685) is
  verbatim true. ✓
- "unlike all eight W6 Marlowe .clog siblings' drivers — EXERCISES the
  timeout-close path" (header :33-34) — verified: 0 hits for
  `ShouldFail|Sleep|inputs: []` across the seven distinct sibling yamls. ✓
- CU-169 characterization ("absolute POSIXTime constants there
  1929587625000/1961123625000") — verified in the CU-169 artifact (:247, :266). ✓
- Driver facts: minLovelace 2000000 :32; narrations :91/:177; ShouldFail
  :162-170; Sleep :175; `inputs: []` :166/:180; Withdraw :144; Mint :21-27 —
  all line-checked against my full source read. ✓
- SOURCE.md "Four clauses (loan leg, repayment leg, close-from-each-stage)" —
  count matches (:328, :348, :371, :386). ✓
- Net-relation claim (stronger than the source) — re-derived: all four clauses
  call no-clause carriers ⇒ zero solutions everywhere. ✓
- New r2 records (LIMITATIONS :62-63) — content verified (§0 above); the
  header's one line-citation imprecision ("60-62") is now honestly recorded
  with the correct :61-63 and correct values/sums, rather than hidden. ✓
- The header/records tension none: "lane ran no builds, parsers, or compilers"
  refers to the authoring lane; VERIFICATION.md's recorded gate run is the
  mechanical-evidence record the rubric's A5/A6 requires, and its diagnostic
  matches my own reproduction exactly (§6). Nothing contradicts.

## 5. Class 5 — License/provenance (blocking): **PASS**

Header block (:1-12) carries: unit id, corpus row CC-0183, repo, pinned commit
`99f432d8…`, source path, source sha256 (verified by me), license Apache-2.0
(= the ask; = the wave registry row :41; = the pinned repo's own LICENSE file,
which I read — "Apache License / Version 2.0"), purpose `spending`, base commit
`2c2700dc…` (= the campaign base), date 2026-09-30, lane, reviewer
`queued (a senior review is pending; you never self-accept)` — the artifact is
unaccepted at review time, and the ask states queued-plus-prose is correct for
this round; the field is filled only by the controller after ACCEPT
(CLG-19.1). Catalogue row CC-0183 confirmed (my grep of the corpus catalogue:
"Marlowe example — Zero-coupon bond variant", repo marlowe-lang/marlowe-cardano).
Apache-2.0 needs no user decision (A8). No GPL/AGPL involvement.

## 6. Class 6 — Parse evidence (blocking): **PASS** + A6 determination

- `VERIFICATION.md` (cardalog block :37-42) records command, exit 1, mechanical
  state `parse-rejected-route-prelock`, and the diagnostic first line.
- **My reproduction** (run from `/Users/angerman/Projects/zw3rk/cabol`, this
  session):

  ```
  $ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.clog
  cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.clog:248:59-248:59: invalid character '['
  EXIT: 1
  ```

  Exit and diagnostic match VERIFICATION.md:42 (same first line, truncated in
  the file at the same prefix). The rejection lands at the `[` of the locked
  `:- module(…, […]).` export list at :248 — identical in kind to the locked
  fixture's own baseline rejection (style guide read-first item 1, HARNESS.md
  2026-09-22: `family_vesting_claim.clog:1:33: invalid character '['`). The
  247 preceding `%` lines parse clean; the artifact contains no
  pre-lock-register forms.
- **A6 determination: confirmed (true).** (a) Every form the artifact uses is
  authority-sanctioned (§2 table; the rejected form is the fixture's own module
  directive, not an unsanctioned construct — including the LD-D3 directives,
  sanctioned supplemental forms whose LIMITATIONS notation duty is now
  discharged). (b) The parse failure is reproduced by me and logged in
  VERIFICATION.md. Rubric §5 conditions met; the artifact is not to be weakened
  to satisfy the pre-lock route.

## 7. Checks run (all commands executed this session, from the repo root)

1. `shasum -a 256` over artifact + pinned source — both match the ask (§ top).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` — matches
   the style-guide pin (cardalog.md:7).
3. Full reads: artifact (396 lines), source yaml (203 content lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, round-1 REVIEW.md, rubric,
   cardalog.md style guide, locked fixture, FC05 dispatch.clog.
4. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic
   above (§6), matching VERIFICATION.md.
5. `grep -cv '^%'` (107) + forbidden-form scan over code lines (`!`, `->`, `;`,
   `once/`, `findall`, `forall`, `bagof`, `setof`, `not(`, `\+`, `assert`,
   `retract`, `/*`, `#`) — clean.
6. `sed -n '605,640p'` of `Semantics.hs` and `sed -n '655,690p'` of
   marlowe-cli `Types.hs` in the pinned corpus repo copy (read-only; no corpus
   code executed) — citations verified verbatim.
7. Sibling-yaml survey: SOURCE.md path extraction for all eight W6 Marlowe
   siblings + `grep -c 'ShouldFail\|Sleep\|inputs: \[\]'` over the seven
   distinct sibling yamls — 0 hits everywhere.
8. `grep` of CU-169/CU-170 artifacts — absolute constants (:247/:266) and the
   "No close tag is invented … (no op exercises it)" premise (:77-79, :235)
   verified; `sed -n '70,90p'` of CU-169 read directly.
9. Lane-id survey: `grep -h '^% lane:'` over all nine W6 Marlowe cardalog
   artifacts — uniform `w6-cu-NNN-cardalog`.
10. Corpus catalogue grep for CC-0183 (row, contract name, repo) + read of the
    pinned repo's LICENSE (Apache 2.0).
11. F-1 verbatim diff: round-1 §F-1's exact bullet text vs `sed -n '62p'` of
    LIMITATIONS.md — "VERBATIM MATCH"; `grep -c` of the three directive forms
    (11/11/11).
12. `ls` of the campaign dir and `reviews/` — ledger files
    (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
    review-log.jsonl, STATUS.md) do not exist in this checkout (see §8).
    HEAD recorded: `774866f7ccc21b67d95467b91c55fe014d6aca18`.

## 8. What I did NOT check

- **Not run:** `dune build` / `make` (prohibited by the ask); the cardalog
  binary was used as found at `_build/install/default/bin/cardalog`. No other
  route was tried (`parse` is not a cardalog subcommand per the style guide).
- **Not verified:** campaign ledgers — they do not exist under
  `lode/language-family/corpus-translation-2026-09-17/` in this checkout (my
  `ls`: only HARNESS.md, REVIEW-RUBRIC.md, STYLE-GUIDE.md,
  WORK-ORDER-TEMPLATE.md, reviews/, sections/, waves/), so cross-ledger checks
  (coverage.jsonl lane ids, units.jsonl artifact hash) are **not run**; the
  lane id was checked against the wave-dominant artifact-header convention
  (§3) instead.
- **Not verified:** what the lane actually executed ("no builds/parsers/
  compilers run per work order") — no lane telemetry exists for me; nothing
  contradicts it, and the records are consistent with it (§4).
- **Not done:** the Phase 8 HTML was used through the style guide's verbatim
  LD-D1–LD-D4 quotations (cardalog.md:95-106, :273-293), not re-rendered from
  the HTML this session.
- **Out of scope:** the four sibling-language artifacts of this unit
  (.cabol/.pascard/.abas/.karda) and their cross-language datum-shape
  reconciliation (CLG-18) — controller's per-unit reconciliation; I audited
  the cardalog side only. Other W6 round-2 reviews are parallel; I did not
  read their dossiers.
- **Not independently derived:** the Marlowe protocol's runtime behaviour (no
  corpus code executed) — all semantic grounding is from reading the pinned
  sources, which I re-read myself this session.

## 9. Verdict

**ACCEPT** — zero findings in all six rubric classes on the fresh re-score;
the round-1 blocking finding is applied exactly (§0). **a6_confirmed: true**
(§6). The artifact is recorded **accepted-pending-route** (the pre-lock route
rejects the locked fixture surface, reproduced and logged; re-verification at
the wave integration gate per HARNESS.md). FINAL at this round per the L-5
revise-round law — no further round exists; the controller records the verdict.
