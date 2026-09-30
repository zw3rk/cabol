# Senior review — CU-183-marlowe-example-zero-coupon-bond-variant × cardalog (W6, round 1)

**VERDICT: REVISE** — exactly one blocking finding (F-1, class 2, records-only:
the CLG-12-mandated LIMITATIONS notation for the LD-D3 directive forms is absent
from the cardalog section of `LIMITATIONS.md`; it exists only in the artifact
header). The correction is one bullet in the unit records — **the artifact bytes
need no change** (the artifact is hash-pinned; sha256 verified below). Modeled on
the CU-207 round-1/round-2 precedent and the accepted CU-145/CU-182 wording;
exact text in §F-1.
**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (fixture / Phase 8 LD-D1–LD-D4 / style guide CLG-*), and the
pre-lock route parse failure is reproduced by me and logged in `VERIFICATION.md`
(§6 below). Once F-1 is applied, the artifact stands as `accepted-pending-route`
(re-verified at the wave integration gate per HARNESS.md); nothing in this review
opposes it on fidelity, honesty, license, or parse-evidence grounds, and no
finding suggests REJECT. This consumes revise round 1 of the ≤2 law (rubric §4).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md, after the Kimi allowance was exhausted);
  date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.clog`
  — 396 lines (wc -l), 107 non-`%` lines (`grep -cv '^%'`, inventory below),
  sha256 `3fe12dd7e8c7b4b6e19eead691fc13020e5ec1d2de561c2acbc826c6097a3b3a`
  (my `shasum -a 256` run) = the hash the ask pins.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml`
  — 203 lines, read **in full**; sha256
  `0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f` (my run) =
  artifact header :6 = SOURCE.md:9 = the ask's expected value.
- **Companions audited as claims, credited as no proof:** `SOURCE.md`,
  `LIMITATIONS.md` (controller-assembled), `VERIFICATION.md` — every testable
  claim in them that I could run was run (§4, §6).
- **Bias control:** the translator self-report was neither requested nor
  reconstructed; verdict formed from the artifact, the source, the style
  authorities, and the rubric only.

## 0. Authorities used

- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; ACCEPT | REVISE | REJECT; ≤2 revise rounds; A6 caveat §5).
- CardaLog style guide: `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
  (CLG-01..CLG-19), read in full.
- Byte-locked fixture: `test/family/locked_fc01/family_vesting_claim.clog` —
  sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  (my run) = the style guide's pinned value (cardalog.md:7). Read in full (20 lines).
- Canonical FC05: `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`
  read in full (tag-fact + selector idiom, `tx_redeemer_constr/1`, `claim_tag(0).`).
- Phase 8 authority: `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  — consulted through the style guide's distillation (LD-D1–LD-D4 quotes at
  cardalog.md:95-106, :273-293); not independently re-rendered this session (see
  §7, not-checked).
- Wave registry: `waves/W6-selection.md` — "Marlowe contracts are labelled
  model-translation tracks (the Marlowe DSL compiles to Plutus Core via its own
  compiler; the source is the Marlowe contract definition, not raw Plutus)"
  (:23-25), row 183 = CU-183 / CC-0183 / Apache-2.0 (:41). The artifact's
  model-translation mandate is the registry's own note, as its header claims (:79-80).
- Precedents (accepted artifacts + their reviews, listed in §5).

## 1. Class 1 — Fidelity (blocking): **PASS**

The pinned source's on-chain policy is the Initialize `source:` block (yaml
:35-87; the operation list is the marlowe-cli driver). Every policy-bearing
literal, branch, operator, and state transition traces:

| Source (yaml, my read) | Artifact | Verdict |
|---|---|---|
| Lender role deposits 50000000 lovelace (ADA = `''`/`''` :41-43) into its own account :37-45 | clause 1 (:328-339), leg listed in header :151-171 | traced; custody legs on declared carriers |
| Pay 50000000 to party BorrowerRoleToken :46-55 | clause 1 carrier `loan_paid_to_borrower/1` | traced |
| Borrower deposits `add: 50000000`/`and: 3000000` = 53000000 :61-63 into its own account :58-68 | clause 2 (:348-359); sum stated :24-26 and :343 | traced; sum arithmetic checked (50000000+3000000=53000000); driver comment :29 "loan amount is 50 ADA and the interest amount is 3 ADA" confirms the reading |
| Pay 53000000 to party LenderRoleToken :69-80, then `close` :81 | clause 2 carrier `repayment_paid_to_lender/1`; no third datum stage (header :89-90) | traced |
| Inner `timeout: relative: 240` :82-83, `timeout_continuation: close` :84 | close clause 3 (:371-381), fence `From >= RepayTimeout` | traced |
| Outer `timeout: relative: 240` :85-86, `timeout_continuation: close` :87 | close clause 4 (:386-396), fence `From >= LoanTimeout` | traced (driver-unexercised arm kept for branch completeness, A2 — correct) |
| Driver: ShouldFail empty-input close pre-fence :162-170; Sleep 240 :175; empty-input close :179-186; narration "receiving their 2 ADA back" :177; minLovelace 2000000 :32; narration :91 | header :33-42, :186-206, :208-218; close tag Constr 2 :114-129 | traced; the row's namesake behaviour (timeout-close) is represented, not dropped |

- **Relative-timeout handling (the row's difference from CU-169):** the yaml pins
  NO absolute constant (both `relative: 240`, :83/:86 — verified), so there is
  nothing to spell as a literal; the model carries the creation-resolved value as
  a datum field (`zcb_state_awaiting_loan(LoanTimeout)` :333, `zcb_state_awaiting_repayment(RepayTimeout)`
  :353). The grounding citation is exact — I read
  `marlowe-cli/src/Language/Marlowe/CLI/Types.hs`: `someTimeoutToMilliseconds`
  (:672) resolves `RelativeTimeout seconds` via `addUTCTime seconds <$> getCurrentTime`
  (:674-676) into integer milliseconds, and `toMarloweTimeout` (:684-685) wraps it
  as `P.POSIXTime`. The trust-model change (timeout field trusted like the stage
  tag, both protocol-maintained state) is disclosed in the header (:97-101) and
  LIMITATIONS (cardalog bullet 3 + uncertainty 1, with the cross-language
  pascard divergence flagged for controller reconciliation per CLG-18).
- **Fence directions grounded:** I read
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:620-630` verbatim —
  `When _ timeout cont` (:620): `endTime < timeout` → `NotReduced` (:623-624,
  cases stay applicable); `timeout <= startTime` → `Reduced … state cont`
  (:627-628, continuation replaces cases); otherwise
  `AmbiguousTimeIntervalReductionError` (:629-630). Deposit fences `From < Timeout`
  and close fences `From >= Timeout` over the closed lower-bound view
  `tx_validity_start/2` (LD-D1) follow these directions under the by-source rule
  (CLG-16: no vodka/opshin helper involved); the start-vs-interval-end edge is
  disclosed (:137-149, and LIMITATIONS uncertainty 2) rather than silently
  resolved — the CU-182/CU-169 one-tick disclosure class.
- **Redeemer tags 0/1/2:** lane-chosen encodings of the three pinned input-list
  shapes (loan deposit :111-113; repayment arm :58-68 never applied by this
  driver but source structure — kept per A2; `inputs: []` :166/:180), disclosed
  as encodings (:114-129). This is the FC05 canonical idiom (dispatch.clog:4-5
  assigns tags to redeemer shapes) and the CU-169 sibling's own posture for tags
  0/1. The close tag's deviation from CU-169/CU-170's "no close tag is invented"
  is factually justified: I grepped all nine W6 Marlowe yaml sources — only
  `zero-coupon-bond-delayed-timeout.yaml` contains `ShouldFail`/`Sleep`/`inputs: []`
  (2 hits; `zero-coupon-bond-immediate-timeout.yaml` has 1 but is not a W6 unit;
  all eight siblings' yamls have 0), and CU-169 (:77-79) and CU-170 (:235) do say
  "no close tag is invented" on exactly the premise this row breaks.
- **No silent simplification; purpose preserved (A2/A9):** every inexpressible
  leg (role-token authorization, deposit custody, role payouts keyed by pkh-less
  roles, continuation relock, custody release) is enumerated per leg in the
  header (:151-206) and carried on declared no-clause carriers
  (:280-294 declarations, no defining clauses — the CU-145-accepted framing,
  CLG-17b). The Mint op and payout-script Withdraw are scoped off-chain with the
  CU-145 convention (:59-71); `purpose: spending` is not swapped (:73-76).
- **Net acceptance relation:** "stronger than the source" (:220-232, LIMITATIONS
  bullet 5) is accurate — every clause calls a carrier with no clauses, so no
  admissible context yields a solution; nothing is accepted anywhere, in
  particular nothing is accepted where the source rejects (the pre-fence close is
  rejected by the spelled fence and by the protocol's :627-628 rule alike).
- **Minor (non-blocking) records nit:** header :26 cites "add literals 60-62" —
  the deposit add/and pair sits at :61-63 (`deposits:` :61, `add: 50000000` :62,
  `and: 3000000` :63); :60 is the role_token line. The companion pay citation
  "70-72" is exact and both sums fold to 53000000. No policy weight; may be
  folded into the F-1 records edit; does not by itself demand artifact-byte
  changes.

## 2. Class 2 — Surface legality (blocking): **one finding (F-1)**; all constructs sanctioned

Complete code-line inventory (107 non-`%` lines incl. blanks — `grep -vn '^%'`,
full enumeration this session):

| Lines | Form | Sanction |
|---|---|---|
| :248 | `:- module(cu183_marlowe_example_zero_coupon_bond_variant, [zero_coupon_bond_variant_spend/1]).` | fixture:1 form; module name = unit lowercase snake (CLG-02); identical convention to CU-169 `cu169_…` |
| :249-250 | `:- use_module(cardano_plutus_v3).` / `:- use_module(zcb_delayed_state_v1).` | fixture:2-3; schema + per-contract module (CLG-15 product-schema row → A6; datum module lane-declared, disclosed header :241-242 + LIMITATIONS bullet 4; `*_state_v1` naming has intra-wave precedent: CU-169 `zcb_state_v1`, CU-182 `financial_swap_state_v1`) |
| :252-253 | `:- plutus(v3).` / `:- export_validator(zero_coupon_bond_variant_spend/1).` | fixture:5-6; LD-D1; CLG-03 |
| :262-294 | 11 × LD-D3 directive triples `:- predicate/1`, `:- argument/4`, `:- determinism/2` | LD-D3 verbatim (CLG-12); tag tests `integer,in,semidet`, selectors `integer,out,semidet`, carriers `tx_info,in,semidet` — the consumption logic and the `tx_info` type are the style guide's own CLG-12 example (cardalog.md:278-282); `integer` = pre-lock FC05 vocabulary (dispatch.clog:7) — **notation duty owed, see F-1** |
| :302-304 | `lender_deposit_tag(0). borrower_repay_tag(1). timeout_close_tag(2).` | FC05 dispatch.clog:17 idiom (CLG-08) |
| :306-316 | selectors over `tx_redeemer_constr/1` | FC05 dispatch.clog:19-21 idiom (CLG-08/CLG-09); `tx_redeemer_constr/1` pre-lock attested, pending-route noted (LIMITATIONS bullet 4) |
| :328-396 | 4 nested-head clauses `script_context(TxInfo,_Redeemer,spending_script(_TxOutRef,just(<datum>(T))))` + `tx_validity_start/2` + one comparison | fixture:10-20 shapes (CLG-04/CLG-05/CLG-07); `_Redeemer`/`_TxOutRef` named ignores; comparisons `<` and `>=` both sanctioned (CLG-16 sanctions the `>`/`>=`/`<` family; accepted CU-204 spells `From < Deadline`); operands ground before comparison (CLG-07) — `From` from the relation, `*Timeout` from the head pattern |
| (absent) | no `traversal_bound/2` | correct per LD-D2/CLG-13: no enumeration is walked (no `tx_signer/2` goal; carriers have no clauses), an unused bound is a located error — same as CU-169 (:161-165) and CU-207 |

A7 clean: no invented syntax, no cross-language leakage (no PasCard/BASIC/COBOL/q
spellings — scan of all 107 code lines), no embedded UPLC, no fabricated hex or
identity literals (no `pkh/1`, no quoted strings in code), no pseudo-imports
beyond the two CLG-15-recognized schema modules, no cut/if-then-else/disjunction/
negation/aggregates/recursion (scan clean), comments are `%`-only (CLG-01),
one module per file (CLG-02).

### F-1 (blocking, class 2 — records-only): the CLG-12 LD-D3 notation is missing from `LIMITATIONS.md`

- **Rule:** cardalog.md:289-293 (CLG-12): the LD-D3 directive forms "are
  authority-sanctioned supplemental forms, not fixture-attested; **note that in
  `LIMITATIONS.md` when used**."
- **Fact:** the artifact uses eleven directive declarations (:262-294). The
  notation exists in the artifact header (:239-241, "CLG-12: authority-sanctioned
  supplemental, not fixture-attested") but the cardalog section of the unit's
  `LIMITATIONS.md` (:55-63) contains no CLG-12/LD-D3/directive notation — its
  pending-route bullet 4 names only `tx_redeemer_constr/1` and the datum module.
- **Precedent:** CU-207 round 1 (`reviews/w1-r1/CU-207-gimbalabs-helios-faucet-cardalog/REVIEW.md:3-5`)
  was REVISEd for exactly this ("the CLG-12-mandated LIMITATIONS notation for the
  LD-D3 directive forms is absent … the artifact bytes need no change"), accepted
  at r2 only after the one-bullet fix; accepted CU-145 carries it
  (LIMITATIONS cardalog: "LD-D3 directive forms (authority-sanctioned
  supplemental)"); W6 sibling CU-182 carries it ("LD-D3 directives are
  authority-sanctioned supplemental, not fixture-attested"). CU-183 deviates from
  this accepted convention without recorded justification. (Campaign practice is
  admittedly mixed — several accepted artifacts lack the note — but the explicit
  rule text plus one spent revise round plus the intra-wave CU-182 example make
  the LIMITATIONS.md placement the convention of record.)
- **Exact correction (sole blocking change; artifact bytes untouched):** append
  to the cardalog section of `LIMITATIONS.md`, after the current bullet 5 and
  before the "Lane uncertainties" paragraph, one bullet modeled on the CU-207-r2
  accepted text:

  ```
  - LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:262-294, eleven declarations) for the tag/selector/carrier relations: authority-sanctioned supplemental forms that no canonical `.clog` (FC00–FC07) uses yet (CLG-12; already noted in the artifact header :239-241 — this bullet lands it in LIMITATIONS.md per the rule and the CU-207-r2/CU-145/CU-182 convention); the `integer` type atom is pre-lock FC05 vocabulary (dispatch.clog:7) and `tx_info` is the style guide's own CLG-12 example type — pending-route with the whole artifact (A6).
  ```

- Optional (fold into the same records edit, non-blocking): correct the header
  line citation "add literals 60-62" to :61-63 in the records narrative (the
  artifact header text itself is hash-pinned and may stay; the correction note
  lives in LIMITATIONS).

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads like the locked fixture extended by the canonical FC05 idiom: locked
directive skeleton in order (CLG-02), one explanatory `%` comment per clause
(CLG-01, modeled on fixture:9), tag facts + selectors exactly as
dispatch.clog:17-21, nested heads with deep datum patterns (CLG-04), one
comparison after grounding (CLG-07), snake_case policy-descriptive names —
`zero_coupon_bond_variant_spend`, `selected_timeout_close`,
`contract_release_executed` (CLG-14). One clause per case, four cases over two
datums × two actions (CLG-08). Lane id `w6-cu-183-cardalog` matches the
wave-dominant W6 convention (all eight W6 siblings use `w6-cu-NNN-cardalog`;
surveyed by `grep -h "^% lane:" …/*.clog`). Structure is the CU-169 sibling
extended by the two row-specific facts (datum timeout fields, close clauses) —
consistent campaign conventions, deviations (close tag, datum fields) recorded
and justified (header :100-129; LIMITATIONS uncertainties 1-2).

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was
tested; none overstated, none fabricated:

- Source sha256 `0c35e64…dec1f` — my `shasum -a 256` = header :6 = SOURCE.md:9. ✓
- "Semantics.hs:620-630 … read this session" — I read the span; every sub-claim
  (:623-624, :627-628, :629-630) is verbatim true. ✓
- "CLI Types.hs:672-679 … toMarloweTimeout (:684-685)" — I read the span;
  sub-claims (:674-676 addUTCTime/getCurrentTime, :684-685 POSIXTime wrap)
  verbatim true. ✓
- "unlike all eight W6 Marlowe .clog siblings' drivers — EXERCISES the
  timeout-close path" — verified by grep over all nine W6 yaml sources (only
  this row's yaml has ShouldFail/Sleep/empty-input; CU-169 :77-79 and CU-170 :235
  do write "no close tag is invented"). ✓
- CU-169 characterization ("absolute POSIXTime constants there
  1929587625000/1961123625000") — verified in the CU-169 artifact (:247, :266). ✓
- Driver facts: minLovelace 2000000 :32; narration :91 and :177; ShouldFail
  :162-170; Sleep :175; `inputs: []` :166/:180; Withdraw :144; Mint :21-27 — all
  line-checked against my full source read. ✓
- SOURCE.md "Four clauses (loan leg, repayment leg, close-from-each-stage)" —
  count matches (:328, :348, :371, :386). ✓
- Net-relation claim (stronger than the source) — re-derived by me: all four
  clauses call no-clause carriers ⇒ zero solutions everywhere. ✓
- The one imprecision found (header :26 "60-62" vs actual :61-63) is a
  line-citation nit with correct values and correct sums — not an overstatement.

## 5. Class 5 — License/provenance (blocking): **PASS**

Header block (:1-12) carries: unit id, corpus row CC-0183, repo, pinned commit
`99f432d8…`, source path, source sha256 (verified), license Apache-2.0 (= the
corpus catalogue row CC-0183 and the ask), purpose `spending`, base commit
`2c2700dc…` (= the campaign base), date 2026-09-30, lane, reviewer
`queued (a senior review is pending; you never self-accept)` — round 1, so
`queued` is correct (the ask's rule; the parenthetical is the accepted
convention — CU-145:12, CU-204:12, CU-182:13 identical). Apache-2.0 needs no
user decision (A8). No GPL/AGPL involvement. Wave registry row confirms the
mapping (W6-selection.md:41).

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

  Exit and diagnostic match VERIFICATION.md (its recorded line is the same first
  line, truncated in the file at the same prefix). The rejection lands at the
  `[` of the locked `:- module(…, […]).` export list at :248 — byte-identical in
  kind to the fixture's own baseline rejection (HARNESS.md 2026-09-22:
  `family_vesting_claim.clog:1:33: invalid character '['`). The 247 preceding
  `%` lines parse clean; the artifact contains no pre-lock-register forms.
- **A6 determination: confirmed (true).** (a) Every form the artifact uses is
  sanctioned — §2 table; the rejected form is the fixture's own module
  directive, not an unsanctioned construct. (b) The parse failure is reproduced
  by me (above) and logged in VERIFICATION.md. Rubric §5 conditions met; the
  artifact is not to be weakened to satisfy the pre-lock route.

## 7. Checks run (all commands executed this session, from the repo root)

1. `shasum -a 256` over artifact + pinned source — both match the ask (§ top).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` — matches
   the style-guide pin.
3. Full reads: artifact (396 lines), source yaml (203 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, rubric, cardalog.md style guide, fixture,
   FC05 dispatch.clog, CU-169 sibling artifact (269 lines).
4. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic
   above (§6).
5. `grep -vn '^%'` full code-line inventory + forbidden-form scan (cut, `->`,
   `;`, once/1, findall/3, forall/2, bagof/3, setof/3, not/1, `\+`, assert,
   retract, `/*…*/`, `#`) — clean; 107 non-comment lines all sanctioned.
6. `sed -n` reads of `Semantics.hs:605-640` and `Types.hs:655-690` in the pinned
   corpus repo copy (read-only; no corpus code executed) — citations verified.
7. `grep -c 'ShouldFail\|Sleep'` + `grep -n 'inputs: \[\]'` over all nine W6
   Marlowe yaml sources in the pinned repo — only this row's yaml exercises the
   timeout-close path.
8. `grep` of CU-169/CU-170 artifacts — "no close tag is invented" premise and
   the two absolute constants verified.
9. Convention surveys: `grep -h "^% lane:" examples/…/*/*.clog` (lane ids);
   per-unit cross-tab of `:- predicate(` usage vs LIMITATIONS cardalog notation
   (CLG-12) — basis of F-1's precedent claim (CU-207 r1/r2, CU-145, CU-182 read
   directly; CU-175's survey hit was a false positive on the word "directives"
   in an unrelated sentence, re-checked).
10. `grep` CC-0183 in the corpus catalogue (`contract_catalogue.jsonl`) — row,
    license, naming confirmed.
11. `waves/W6-selection.md` — model-translation track note (:23-25) and row 183
    (:41) verified.
12. Review-dossier verdict greps for precedents cited: CU-145 cardalog w4-r1
    ACCEPT (carrier framing), CU-207 w1-r1 REVISE / w1-r2 ACCEPT (CLG-12
    notation), CU-204 w1-r1 ACCEPT (strict `<` precedent).

## 8. What I did NOT check

- **Not run:** `dune build` / `make` (prohibited by the ask); the cardalog
  binary was used as found at `_build/install/default/bin/cardalog`. No other
  route (`parse` is not a cardalog subcommand per the style guide) was tried.
- **Not verified:** campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`,
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — none of
  these files exist under `lode/language-family/corpus-translation-2026-09-17/`
  in this checkout (only HARNESS.md, REVIEW-RUBRIC.md, STYLE-GUIDE.md,
  WORK-ORDER-TEMPLATE.md, reviews/, sections/, waves/), so cross-ledger checks
  (e.g. CLG-19.2's "lane ids … matching coverage.jsonl", artifact sha in
  units.jsonl) are **not run**; the lane id was instead checked against the
  wave-dominant artifact-header convention (§3).
- **Not verified:** what the lane actually executed ("no builds/parsers/compilers
  run per work order", "git not run") — no lane telemetry exists for me; nothing
  contradicts it, and the artifact/records are consistent with it.
- **Not done:** the Phase 8 HTML was used through the style guide's verbatim
  LD-D1–LD-D4 quotations, not re-rendered from the HTML this session.
- **Out of scope:** the four sibling-language artifacts of this unit
  (.cabol/.pascard/.abas/.karda) and their cross-language datum-shape
  reconciliation (CLG-18) — controller's per-unit reconciliation; I audited the
  cardalog side only. The other eight W6 cardalog reviews are parallel reviews;
  I did not read their dossiers.
- **Not independently derived:** the Marlowe protocol's runtime behaviour (no
  corpus code was executed) — all semantic grounding is from reading the pinned
  sources, which I re-read myself.

## 9. Verdict

**REVISE** — one blocking records-only correction (F-1, §2); exact bullet text
supplied; artifact bytes unchanged. **a6_confirmed: true** (§6). After F-1 is
applied and re-verified, the artifact stands as `accepted-pending-route` at the
wave integration gate. No honesty, license, or parse-evidence findings; no
finding suggests REJECT. Revise round 1 of max 2 consumed.
