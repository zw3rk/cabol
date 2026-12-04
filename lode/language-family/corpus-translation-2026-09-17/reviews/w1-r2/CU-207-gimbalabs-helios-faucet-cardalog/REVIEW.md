# Senior re-review (W1 round 2 — FINAL) — CU-207-gimbalabs-helios-faucet × cardalog

**VERDICT: ACCEPT** — the single round-1 blocking finding (F-1) is applied exactly as
prescribed and all six rubric classes pass on independent re-derivation. Disposition:
**accepted-pending-route** (a6_confirmed: true — §7). Zero blocking findings; the
carried items (§8) are controller-owned integration-gate advisories, not artifact
defects.

**Dossier provenance note:** this path previously held a same-verdict dossier authored
by a qwen3.8-max instance during the earlier invocation of this round-2 run (interrupted
by the 2026-09-23 quota exhaustion). Per the user's 2026-09-23 interim-provider
directive, reviews in this window are GLM-5.3-Flash; the file was replaced by this
fresh, independent GLM-5.3-Flash review — same verdict (ACCEPT, a6_confirmed true),
reached from my own checks below, with reviewer provenance stated honestly. My
SHA256SUMS (regenerated this session) pins the bytes this review audited.

**Round-1 correction verification (done first, per the ask):**

- Round-1 dossier: `reviews/w1-r1/CU-207-gimbalabs-helios-faucet-cardalog/REVIEW.md` —
  REVISE with **exactly one** blocking finding, F-1 (class 2, CLG-12): the cardalog
  section of `LIMITATIONS.md` lacked the mandated supplemental-form notation for the
  LD-D3 directives at artifact:88-90; the prescribed correction was ONE bullet with
  exact text, placed after the disposition bullet and before the "Lane uncertainties"
  paragraph, with **artifact bytes explicitly unchanged** ("the artifact bytes need no
  change", round-1 REVIEW.md:4-5, :123-129).
- `git show fccd5ef18^:examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/LIMITATIONS.md | shasum -a 256`
  → `446d203bc3c6159083bea937d6d7ba442955aae6bb5429fa42e36807260a8543` = the round-1
  dossier's pinned LIMITATIONS.md hash (SHA256SUMS:4) — the pre-revision state was
  recovered exactly.
- `git diff` of that round-1 blob against the working tree shows the **only**
  cardalog-section change is one line inserted at LIMITATIONS.md:50; `cmp` of that line
  against the round-1 REVIEW.md's prescribed bullet text → **byte-for-byte identical**
  (`F1-BULLET-EXACT-MATCH`), at the prescribed position (after the :49 disposition
  bullet, before the :52 "Lane uncertainties" paragraph). The remaining diffs are
  sibling-lane sections (adabasic :20, cabol :36, pascard :73-89) owned by those
  languages' own round-1 findings — outside this review's scope, untouched by the
  cardalog correction.
- Artifact bytes: `shasum -a 256` →
  `867d88627b716e96268389b64d1d901fd8bd2f7fcc9d531770d82116cbe30551` = the ask's pin =
  the round-1 dossier's pinned bytes (SHA256SUMS:1) = `git show fccd5ef18^` artifact
  hash = `coverage.jsonl` CU-207/cardalog `artifact_sha256`. Unchanged, exactly as the
  round-1 correction prescribed (`wc -l -c`: 99 lines / 5497 bytes; `grep -c
  '^faucet('` → 0 — no clause head exists).

## Reviewer identity

- Model **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the
  session model), fresh context; interim reviewer per the user's 2026-09-23 directive
  while the qwen3.8-max quota is exhausted (resets 2026-10-04). Review date **2026-09-22**
  as pinned by the review ask (this dossier executed 2026-09-24); campaign plan
  T-21/L-5, **W1 RE-REVIEW round 2 (FINAL revise round)**; rubric
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (read in full).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-read from
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (`"campaign_base_commit"`)
  = artifact header :9 = SOURCE.md:11 = VERIFICATION.md:4.
- Reviewer is not the author; the translator's self-report was not requested or
  reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md are
  controller-assembled from that self-report and were audited claim-by-claim, credited
  as no proof; every testable claim was re-derived first-hand (§4).
- Writes: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No ledger write, no
  artifact/companion write, no `src/`/`test/`/`Makefile`/`examples/` write, no locked
  fixture or migration-dossier write, no branch switch (read-only `git` only), no
  corpus code executed, no `dune build`/`make` run.

## 1. Class 1 — Fidelity (blocking): **PASS** (re-derived against the source, read in full)

Source of record
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl`
read in full this session (61 lines); `shasum -a 256` →
`aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03` = the ask's expected
value = artifact header :6 = SOURCE.md:9 = `units.jsonl` CU-207 `source_sha256`. The
artifact is unchanged since round 1; I re-verified the trace at every policy-bearing
element:

- `spending faucet` (:1) → header `% purpose: spending` (:8); every purpose including
  Spending rejects via the clauseless entry — recorded (LIMITATIONS:48). Purpose never
  swapped; the all-purpose rejection is the recorded posture, judged by its recording (A9).
- Datum `{withdrawalAmount: Int, faucetTokenName: ByteArray}` (:3-6, first main arg
  :18) → `:- use_module(faucet_datum_v1).` (:79) + comment :74-78 documenting
  `faucet_datum(WithdrawalAmount, FaucetTokenName)` in source field order;
  LIMITATIONS:44 records that the input-datum decode gate is not separately spelled
  (the clauseless entry binds no head).
- Redeemer enum, sole ctor Withdraw → Constr 0 (:8-13) → `withdraw_tag(0).` (:92) +
  comment :84-87; payload `senderPkh`/`accessTokenName` (:10-11) unbound —
  LIMITATIONS:42 (CLG-15 redeemer-pattern gap, CU-019 treatment). Constr 0 is flagged
  in the lane uncertainties as declaration-order reasoning, not execution (honest).
- `ACCESS_TOKEN_SYMBOL`/`FAUCET_TOKEN_SYMBOL` = bare `#` (:15-16) → artifact :31-34;
  LIMITATIONS:46. Verified against the source: the constants' only uses are :26/:32
  (MintingPolicyHash::new), both inexpressible legs; the artifact's only literal is the
  integer `0` — no hex fabricated (CLG-19.3).
- `get_current_validator_hash`/`outputs_locked_by` (:20-21), `get_current_input().value`
  (:22), `MintingPolicyHash::new`/`AssetClass::new` (:26-36), `outputs_sent_to` (:37),
  length gates `==1 && >=1` (:38-39), four `value.get` reads (:40-43), SPV1
  `in − out == withdrawalAmount` (:44), SPV2 (:45), SPV3 (:46), SPV4 Inline-datum
  decode + `datumOut == datumIn` (:47-53) → LIMITATIONS:41-42 (no locked relation
  exposes inputs/outputs/values/asset-class construction/output counts/datum equality;
  SPV1 additionally needs arithmetic construction — CLG-07 attests ground comparisons
  only); artifact comment :36-49.
- SPV5 else-false (:55-57), SPV6 else-false (:59) → subsumed by zero-solution
  rejection (LIMITATIONS:43); `.trace("SPVn")` wrappers (:44-46, :52, :56, :59)
  dropped with no policy effect (LIMITATIONS:47; CU-204 precedent re-verified at
  `CU-204-vesting.clog:53-57` — identical treatment).
- No signature, no validity-interval constraint anywhere in the source (confirmed by my
  full read: no `tx.signers`, no validity-range access) → artifact :65-67; no
  `traversal_bound/2` declared — correct, since LD-D2 (Phase 8 text extracted this
  session) makes unknown/duplicate/**unused**/contradictory bounds located errors.
- Rung selection CLG-17(b) fail-closed reject-all: a clause guarded only by the
  expressible tag/datum-shape gates would accept any correctly-shaped faucet spend with
  none of the SPV1-SPV4 token accounting — the artifact's drain rationale (:51-57) — so
  reject-all is the mandated rung, sanctioned verbatim by CLG-17 ("reject-all as the
  entry relation with a tag-fact ladder and no satisfying clause"; the CU-017
  `deposit_tag(0).` ladder shape re-verified at `CU-017-….clog:50-54`). Net acceptance
  relation sentence present (LIMITATIONS:40 "strictly STRONGER than the source") and
  correct by hand: artifact acceptance set = ∅ ⊊ source acceptance set.

No silent simplification: every policy-bearing literal, branch, operator, and state
transition of the source is either represented or recorded in LIMITATIONS.md. **PASS.**

## 2. Class 2 — Surface legality (blocking): **PASS** (F-1 applied)

Code-line inventory re-derived (`grep -vn '^%'`): exactly 9 code lines — :72, :73, :79,
:81, :82, :88-90, :92 — everything else is `%` comments (CLG-01). Every form is
sanctioned by the locked fixture, the Phase 8 authority, or the style guide:

| Line | Form | Sanction (re-checked this session) |
|---|---|---|
| :72 | `:- module(cu207_gimbalabs_helios_faucet, [faucet/1]).` | fixture:1; name = unit lowercase snake (CLG-02) |
| :73 | `:- use_module(cardano_plutus_v3).` | fixture:2; CLG-15 schema-module row (unresolvable product library at base → A6) |
| :79 | `:- use_module(faucet_datum_v1).` | fixture:3 `*_datum_v1` pattern |
| :81 | `:- plutus(v3).` | fixture:5 |
| :82 | `:- export_validator(faucet/1).` | fixture:6; LD-D1 ("maps a solution to acceptance and no solution to rejection") |
| :88-90 | `:- predicate/1`, `:- argument/4`, `:- determinism/2` for `withdraw_tag/1` (`integer, in` / `semidet`) | LD-D3 directive grammar verbatim ("Use Prolog-shaped directives. Do not import Mercury declaration syntax"; the signer-test consumption logic `in`/`semidet`); now CLG-12-notated at LIMITATIONS:50 (F-1 applied) |
| :92 | `withdraw_tag(0).` | FC05 `dispatch.clog:17` `claim_tag(0).` idiom (CLG-08); kept with no selecting clause per CLG-17(b) |
| (absent) | no `faucet/1` clause; no `traversal_bound/2` | CLG-17(b) reject-all; LD-D2 unused bound = located error |

No invented syntax, no cross-language leakage (no PasCard/BASIC/COBOL/q spellings), no
embedded UPLC, no pseudo-imports beyond the two CLG-15-recognized schema modules, no
fabricated literals. The F-1 bullet's two factual claims were re-verified:
`grep -l ":- predicate(" examples/family/contracts/FC0*/cardalog/*.clog` → **no
matches** (exit 1 — the CLG-12 "No canonical `.clog` uses the directive forms yet
… note that in `LIMITATIONS.md` when used" trigger holds, cardalog.md:291-293), and
FC05 `dispatch.clog:7` is `pred claim_tag(integer::in) is semidet.` — the `integer`
atom is indeed pre-lock FC05 vocabulary. **PASS.**

## 3. Class 3 — Idiomaticity (quality): **PASS**

Unchanged artifact; it already reads like the accepted pilot shapes: locked directive
skeleton in fixture order (CLG-02), tag-fact ladder in the FC05 idiom (CLG-08),
snake_case policy-descriptive naming (`withdraw_tag`, entry `faucet` — name carries no
semantics per CLG-14/authority), percent-comment-only documentation with the wave's
provenance-banner convention (CU-017/CU-019/CU-025 cross-checked this session). No
rewrite suggestions.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable companion claim re-derived first-hand; none overstated:

- LIMITATIONS:40 clauseless entry / :42 payload unbound / :43 tag fact without
  selecting clause / :44 datum import only / :45 no traversal_bound / :46 no call site,
  no hex fabricated / :47 traces dropped / :48 every purpose rejects — all **true**
  (greps and full artifact read above).
- **The applied F-1 bullet (LIMITATIONS:50)**: directives at artifact:88-90 — true;
  "no canonical `.clog` (FC00–FC07) uses yet (CLG-12)" — true (grep exit 1);
  "`integer` … pre-lock FC05 vocabulary (dispatch.clog:7)" — true (line read);
  "pending-route with the whole artifact (A6)" — consistent with VERIFICATION.md:23-28.
- Artifact comment cross-references re-verified: CU-017 tag ladder (`.clog:50-54`);
  CU-025 clauseless reject-all (`split_payment/1` "carries NO satisfying clause",
  :48/:79/:88/:90); CU-204 trace treatment (:53-57); HARNESS baseline citation
  (artifact :69-70 — HARNESS.md baseline section dated 2026-09-22, cardalog check
  exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid character '['` on the locked fixture).
- No fake verification data: VERIFICATION.md's cardalog block (:23-28) is byte-identical
  to my independent reproduction (§6); the regenerated file (:3 "2026-09-23
  (regenerated after W1 revise round 1)") keeps the cardalog state honest
  (`parse-rejected-route-prelock`, exit 1). **PASS.**

## 5. Class 5 — License/provenance (blocking): **PASS** (carried controller advisories)

Header :1-12 carries all twelve keys in template order: unit-id; corpus-row CC-0207 (=
`units.jsonl` `contract_id`); source-repo; source-commit `59037411336a…` (= pin
directory = units.jsonl); source-path `contracts/faucet.hl` (= units.jsonl; the
companion `one-shot.hl` is outside the selected scope per units.jsonl notes);
source-sha256 (= my shasum run); license MIT (= units.jsonl; pinned repo `LICENSE`
opens "MIT License / Copyright (c) 2023 Context Solutions Inc.";
`licenses/gimbalabs` present in the corpus tree — A8 clean); purpose spending; base
commit (= campaign.lock.json); date; lane; reviewer. SOURCE.md fields agree on
row/repo/pin/path/sha/license (:3-11).

The reviewer field reads `queued (a senior review is pending; you never self-accept)` —
no reviewer id self-filled, the correct state per CLG-19(1) (the controller fills
reviewer ids only after ACCEPT, and the round-1 correction prescribed the artifact
bytes unchanged, preserving the sha256 identity with the coverage row). Carried
advisories (round-1 A-1/A-2/A-3/A-5, all controller-owned at the wave integration gate;
not findings then, and per the final-round verdict law not converted into findings
now): A-1 header lane token `w1-cc-0207-cardalog` (row-based) vs `coverage.jsonl`
`w1-cu-207-cardalog` (unit-based) vs CLG-19(2) — systemic across the wave, held at
integration per STATUS.md item 2 / pilot-t17 S-9; A-2 header date 2026-09-22
(work-order pin) vs SOURCE.md/coverage 2026-09-23; A-3 reviewer-field parenthetical
normalization; A-5 the cardalog lane's SOURCE.md:33 "Provenance verified by lane: yes"
is still not attested inside its own lane-uncertainties block (no shasum run recorded
there) — substance verified first-hand by me instead (source sha256 matches the pin);
no dishonesty inferred.

## 6. Class 6 — Parse evidence (blocking): **PASS**

VERIFICATION.md:23-28 records command `dune exec cardalog -- check <artifact>`
(executed via `_build/install/default/bin/cardalog`), exit 1, state
`parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE:
…CU-207-gimbalabs-helios-faucet.clog:72:42-72:42: invalid character '['`.

**My independent reproduction (this session, from the repo root):**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog:72:42-72:42: invalid character '['
EXIT=1
```

`cmp` of my diagnostic line against the VERIFICATION.md:28 payload → **IDENTICAL**
(`DIAG-IDENTICAL`). Coverage row agrees (parse_exit 1, same diagnostic, same state,
gate_verdict OK, artifact_sha256 = current bytes). Column check: artifact line 72 is
`:- module(cu207_gimbalabs_helios_faucet, [faucet/1]).` and character 42 is `[` — the
module/2 export-list bracket, the **same locked form** the pre-lock route rejects in
the locked fixture itself (fixture:1 char 33; HARNESS.md baseline 2026-09-22). The
rejection is pre-lock-route baseline evidence, not a defect (rubric §5 / plan A6);
route behavior was not used as the legality test.

## 7. A6 determination — **a6_confirmed: true**

- (a) **Sanction:** every locked-surface form the artifact uses is
  authority-sanctioned — re-verified this session against the byte-locked fixture,
  the Phase 8 authority (LD-D1/D2/D3 text extracted from
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`),
  and `sections/cardalog.md` (CLG-01/02/08/12/15/17/19). The round-1 F-1 finding was a
  documentation duty about sanctioned forms, not an unsanctioned construct; no finding
  alleges invented syntax.
- (b) **Reproduction + log:** the parse failure is reproduced by me (exit 1,
  byte-identical diagnostic, §6) and logged in VERIFICATION.md:23-28 with state
  `parse-rejected-route-prelock`.

## 8. Findings

**Blocking: none.** The sole round-1 blocking finding (F-1) is applied exactly
(byte-identical bullet at the prescribed position); no new blocking finding in any of
the six classes.

**Advisory (controller-owned; no revise-lane action):** carried A-1 (lane-token
reconciliation at the wave integration gate), A-2 (header date vs
SOURCE.md/coverage date), A-3 (reviewer-field parenthetical normalization), A-5
(cardalog lane provenance attestation not recorded in its lane-uncertainties block).
All four are recorded in the round-1 dossier §5 and remain integration-gate items;
none is a per-artifact last-round correction under the final-round verdict law.

## 9. Checks run (exact commands, this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog`
   → `867d8862…551` (= ask pin = round-1 pin = coverage row); `git show
   fccd5ef18^:<artifact> | shasum -a 256` → same (artifact untouched by the revise lane).
2. `git show fccd5ef18^:<unit>/LIMITATIONS.md | shasum -a 256` → `446d203b…8543` (=
   round-1 SHA256SUMS:4); round-1 blob vs working-tree `diff` → sole cardalog change is
   the :50 bullet; `cmp` of :50 against the round-1 prescribed text →
   `F1-BULLET-EXACT-MATCH`.
3. `shasum -a 256 <corpus faucet.hl>` → `aff230e8…c03` (= ask pin = header :6 =
   SOURCE.md:9 = units.jsonl); file read in full (61 lines).
4. `_build/install/default/bin/cardalog check examples/…/CU-207-….clog` → exit 1,
   diagnostic `…72:42-72:42: invalid character '['`; `cmp` against the VERIFICATION.md:28
   payload → `DIAG-IDENTICAL`.
5. Full reads: artifact (99 lines), LIMITATIONS.md, SOURCE.md, VERIFICATION.md,
   REVIEW-RUBRIC.md, sections/cardalog.md (444 lines), locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog` (19 lines), FC05
   `cardalog/dispatch.clog` (23 lines), round-1 dossier REVIEW.md + SHA256SUMS, and the
   superseded prior r2 dossier (provenance note above).
6. Python text extraction of PHASE8-DESIGN-ACTIONS.html: fc01-cardalog ordinary-form
   list; LD-D1 (solution→acceptance / no-solution→rejection), LD-D2
   (unknown/duplicate/unused/contradictory bounds = located errors), LD-D3
   (Prolog-shaped directive grammar; no Mercury; imported relations not repeated;
   in/semidet consumption logic), LD-D4.
7. `grep -l ":- predicate(" examples/family/contracts/FC0*/cardalog/*.clog` → no
   matches (exit 1) — CLG-12 trigger holds; `grep -c '^faucet('` on the artifact → 0;
   `grep -vn '^%'` → 9 code lines.
8. Ledger reads (read-only): `campaign.lock.json` `campaign_base_commit` = 2c2700dc…;
   `units.jsonl` CU-207 row (CC-0207/MIT/W1/repo/commit/path/sha ✓, companion
   one-shot.hl noted out of scope); `coverage.jsonl` CU-207 cardalog row
   (artifact_sha256 = current bytes, parse_exit 1, same diagnostic,
   parse-rejected-route-prelock, lane w1-cu-207-cardalog, gate_verdict OK);
   `review-log.jsonl` CU-207 rows (5 round-1 verdicts by qwen3.8-max integrated,
   including this unit's REVISE).
9. Cross-reference spot-checks: CU-017 `.clog:50-54` tag-fact ladder; CU-025
   `.clog:48,79,88,90` clauseless reject-all; `CU-204-vesting.clog:53-57` trace
   treatment; HARNESS.md baseline section (dated 2026-09-22; cardalog check exit 1,
   `1:33 invalid character '['`).
10. License: pinned repo `LICENSE` head → MIT / Context Solutions Inc.;
    `licenses/gimbalabs` present in the corpus tree.
11. `wc -l -c` artifact → 99 lines / 5497 bytes.

## 10. What I did NOT check

- **No build**: `dune build`/`make` prohibited by the ask; the `cardalog` binary was
  used as-found at `_build/install/default/bin/cardalog`; its freshness is inferred
  from byte-identical agreement with the recorded 2026-09-22/23 baseline, not verified
  against current `src/`.
- **No `cardalog plan`/`compile`** and no machine check of the reject-all semantics —
  the LD-D1 by-hand reading (zero clauses ⇒ no solution ⇒ reject) is unverified
  mechanically (the lane's own disclosed caveat, LIMITATIONS:52 item 3).
- **No corpus code execution** (prohibited): Helios `.trace` semantics and the
  single-constructor enum → Constr 0 encoding judged from the pinned source text; the
  digitless `#` empty-ByteArray reading is text-based (LIMITATIONS:52 item 1).
- **No upstream fetch**: commit `59037411336a…` not verified against GitHub; provenance
  = the locally pinned corpus tree + sha256 identity with units.jsonl/SOURCE.md/header.
- Sibling-language artifacts not audited (.abas/.cabol/.karda/.pascard have their own
  reviewers); the sibling-section diffs in LIMITATIONS.md (adabasic/cabol/pascard) and
  the sibling VERIFICATION.md blocks were read only to confirm the cardalog-scoped
  diff, not scored.
- The filled W1 work order is not in the repo: the header date/lane "work-order pin"
  attribution rests on the sibling lanes' recorded notes and wave-wide header
  uniformity, not on the dispatch document itself.
- Campaign step-6 self-report cross-check is the controller's; nothing here
  reconstructs the translator's self-report.
