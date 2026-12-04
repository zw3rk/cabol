# VERDICT: ACCEPT — CU-136-plutus-apps-use-case-crowdfunding × cardalog (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed
  2026-09-26 (host date; the dispatch's identity block carried the boilerplate date 2026-09-22 —
  recorded here so provenance is not misstated). This is the first review round for this cell: no
  `CU-136-…-cardalog` dossier existed in `reviews/w2-r1/` before this one (my `ls` of the reviews
  tree), so the artifact's `reviewer: queued` token is correct per CLG-19(1).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120
  artifacts across 24 units…", my `git rev-parse HEAD`), branch
  `integration/corpus-idiomatic-translation-20260917`. The unit directory is clean at HEAD
  (`git status --porcelain -- examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/`
  → empty, my run).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.clog`
  sha256 `a87e1253e712d32ef722734db50fad587bf43973a41cfa38219d727576d4551c` — **verified by my own
  `shasum -a 256` this session**; equals the dispatch value.
- source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`
  sha256 `1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` — verified by my own
  `shasum -a 256`; equals the dispatch value and the artifact header/SOURCE.md claim. Read **in
  full** (280 lines).
- verdict: **ACCEPT** — zero blocking findings in all six rubric classes; controller recording:
  **accepted-pending-route** (`parse-rejected-route-prelock`, reproduced and logged — §6).
- a6_confirmed: **true** — both limbs: (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§2 form inventory, form by form); (b) the route parse
  failure is reproduced by me byte-identical to VERIFICATION.md's cardalog entry (§6).

Bias control: I never saw any translator self-report (none is in the repo and none was requested).
SOURCE.md/LIMITATIONS.md were controller-assembled from lane self-reports; every testable claim in
them was audited against the source and the repository (§4); none was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Source on-chain policy (my full read of Crowdfunding.hs at the pinned commit): one **spending**
validator — `mkValidator :: Campaign -> PaymentPubKeyHash -> CampaignAction -> V2.ScriptContext -> Bool`
(:170-175) compiled into `typedValidator = V2.mkTypedValidatorParam @Crowdfunding …` (:139-143),
`contributionScript` (:180-181); datum `PaymentPubKeyHash` (the contributor's key hash, :137);
redeemer `CampaignAction = Collect | Refund` (:99, `unstableMakeIsData` :101 → Collect = Constr 0,
Refund = Constr 1 by declaration order). No other script purpose exists in the file — no
purpose-swap question arises (A9).

Trace of every policy-bearing element (all source line refs verified against my own read):

| Source element | Artifact disposition | Evidence |
|---|---|---|
| Datum = contributor `PaymentPubKeyHash` (:137, :209) | **EXPRESSED**: head pattern `just(campaign_contributor_datum(Contributor))`, one-field datum constructor from imported `campaign_contributor_datum_v1` (datum schemas come only from imported modules — CLG-15 row; fixture:3 pattern) | `.clog:179,200`; LIMITATIONS.md:31 (lane uncertainty 1 discloses the newtype→one-field-constructor wrap) |
| Redeemer `Collect | Refund` dispatch (:99,101,171-175) | **EXPRESSED**: tag facts `collect_tag(0).` / `refund_tag(1).` + `selected_collect/selected_refund` over `tx_redeemer_constr/1` — FC05/FC06 idiom | `.clog:157-166`; FC05 `dispatch.clog:17-21`, FC06 `dispatch.clog:18-21` (my reads); pending-route disclosed LIMITATIONS.md:35 |
| Refund fence `refundRange = ValidityInterval.from (campaignCollectionDeadline cmp)` (:129-132) `contains txInfoValidRange` (:150) | **EXPRESSED, decision-exact on this surface**: `Interval.from` is a closed lower bound; containment ⇒ whole validity range at/after collectionDeadline ⇒ `From >= CollectionDeadline` (inclusive family; same-repo sibling CU-135 spells this identical helper family the same way — verified `CU-135….clog:60-62,191-192`) | `.clog:183-185`; source :129-132,150 |
| Refund signer `txSignedBy contributor` (:152) | **EXPRESSED**: `tx_signer(TxInfo, Contributor)` with `Contributor` bound from the datum in the head | `.clog:182`; fixture:18 relation |
| Collect fence `collectionRange = ValidityInterval.interval deadline collectionDeadline` (:124-127) `contains txInfoValidRange` (:158) | lower half **EXPRESSED** (`From >= Deadline`, closed lower bound); upper half (validity end ≤ collectionDeadline) **inexpressible** — locked surface attests only `tx_validity_start/2` (style guide CLG-07: "Only `tx_validity_start/2` is attested on the locked surface", sections/cardalog.md:172-173) — carried by declared **clauseless** `collection_window_upper_honoured/2` (CLG-17; CU-135 `payout_settlement_honoured/1` carrier precedent verified clauseless at `CU-135….clog:156-158,193`) | `.clog:205-209`; LIMITATIONS.md:31 |
| Collect signer `txSignedBy (campaignOwner campaign)` (:160) | **EXPRESSED**: `tx_signer(TxInfo, Owner), campaign_owner(Owner)` — owner from the deployment relation, never from the contributor-chosen datum | `.clog:203-204`; source :160 |
| `Campaign` validator parameter (record :83-91, `makeLift` :93; applied via `mkTypedValidatorParam` :139-143; "part of the script address" :162-169) | No validator-parameter construct on the locked surface → clauseless deployment relations `campaign_owner/1`, `campaign_deadline/1`, `campaign_collection_deadline/1` (CLG-19(3) disclosed-placeholder alternative; CU-019 `factory_owner/1` precedent verified clauseless — directives at CU-019 `.clog:70-72`, use at :95, no fact clauses). Datum relocation correctly **rejected**: the contributor chooses the datum (:209), so relocation would hand owner+deadlines to the contributor — a policy change | `.clog:143-151` (directives only, no clauses — my grep for `^campaign_` fact lines in the artifact: none); LIMITATIONS.md:32 |
| No output/value constraints in either source branch (:146-160) | None in the artifact | `.clog:174-209` (full read) |
| Off-chain bodies — `contribute` endpoint incl. client-side `lessThan deadline` window (:203-230, :208-209) and post-deadline watch/refund driver (:214-230); `scheduleCollection` (:235-254); `mkCampaign` (:116-122); `theCampaign` (:192-197); `campaignAddress` (:184-185); emulator traces (:258-279) | Untranslated — off-chain PAB/client logic with no on-chain locked-surface counterpart; recorded (CU-148/CU-135 convention; CU-148's own off-chain note verified at CU-148 `.clog:50`) | LIMITATIONS.md:34; header `.clog:88-93` |
| `theCampaign` sample values (:192-197): `startTime + 20000`, `startTime + 30000`, `mockWalletPaymentPubKeyHash (knownWallet 1)` | **Not rendered as facts** — offsets from slot-zero time, no absolute literal, mock key with no hex literal in the source (verified :194-196); no fabricated `pkh/1` constant anywhere in the artifact (A7; CLG-19(3) DON'T respected) | `.clog` full read (no literals); LIMITATIONS.md:33 |

Net acceptance relation (CLG-17 requires the sentence): stated in the header (`.clog:81-86`) and
LIMITATIONS.md:33 — as written the artifact is **stronger than the source** (reject-all: every leg
consumes a clauseless deployment relation, so no clause yields a solution); per leg, once deployment
values are filled, Refund is neither weaker nor stronger (complete leg), Collect alone would be
weaker on the gapped upper containment. This matches the artifact's actual structure (my read:
no `campaign_owner/1`, `campaign_deadline/1`, `campaign_collection_deadline/1`, or
`collection_window_upper_honoured/2` clauses exist — only LD-D3 declarations).

No silent simplification found; every inexpressible element has a LIMITATIONS entry.

## 2. Surface legality (blocking) — PASS

Form inventory of the artifact (full read, `.clog:114-209`) against sanction:

| Form | Sanction |
|---|---|
| `:- module(cu136_plutus_apps_use_case_crowdfunding, [campaign_spend/1]).` | fixture:1 shape; name lowercase snake (CLG-14); export list matches `export_validator` |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(campaign_contributor_datum_v1).` | fixture:2-3 (CLG-02); no `import/include/uses` invented |
| `:- plutus(v3).` / `:- export_validator(campaign_spend/1).` | fixture:5-6 (CLG-03) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture:7 verbatim shape (CLG-13); bound is used — `tx_signer/2` appears in both clauses (LD-D2 unused-bound error avoided) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` directive block (`.clog:131-155`) | Phase 8 LD-D3 Prolog-shaped directives verbatim ("Use Prolog-shaped directives. Do not import Mercury declaration syntax"); CLG-12: authority-sanctioned supplemental, disclosed in LIMITATIONS.md:35 as not fixture-attested. Modes/types consistent: signer test `campaign_owner/1` is `payment_key_hash, in, semidet` (LD-D3 "a signer test consumes a key, so it is in and semidet"); `selected_*` are `integer, out, semidet` matching FC05's `tx_redeemer_constr(integer::out) is semidet` |
| Nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(campaign_contributor_datum(...))))` | fixture:10-17 (CLG-03/CLG-04); purpose lives structurally in the head |
| Named ignores `_Redeemer`, `_TxOutRef`, `_Contributor` | CLG-05 / LD-D1; `_Contributor` correctly binds-but-ignores the datum field on Collect (source `validCollection` never reads the datum, :154-160) — schema still checks the position |
| `tx_signer/2`, `tx_validity_start/2` imported relations; no local redeclaration | CLG-06/CLG-07; LD-D3 "a contract does not repeat them" |
| `From >= CollectionDeadline.` / `From >= Deadline.` after grounding | fixture:19-20 (CLG-07 grounding order) |
| Tag facts + `selected_refund/selected_collect` dispatch over `tx_redeemer_constr/1` | CLG-08/CLG-09; FC05 `dispatch.clog:17-21` / FC06 `dispatch.clog:18-21` (my reads); CLG-15 redeemer row: pre-lock attested → pending-route, disclosed |
| Clauseless deployment relations (`campaign_owner/1` etc., directives only) | CLG-19(3) DO-pattern; CU-019 `factory_owner/1` verified clauseless (CU-019 `.clog:70-72,95`, no facts) |
| Percent comments only; one `%` per line | CLG-01; full-file scan — no `/* */`, `#`, or foreign comment forms |

Negatives verified by my full read: no cut/if-then-else/disjunction/negation/aggregates/
assert/meta-call (CLG-15 exclusions); no Mercury `pred … is …` declarations (CLG-12 DON'T); no
invented accessors (`field/3`, `datum_field/3`, positional decode — CLG-04 DON'T); no `pkh/1` or
hex literals (none needed — LD-D4; no fabrication, A7); no dossier-draft validator headers
(CLG-03 DON'T); no cross-language leakage (no q-bracket application, no BASIC/COBOL/PasCard
spellings — the only `[…]` in the file is the sanctioned `module/2` export list, fixture:1).

## 3. Idiomaticity (quality) — PASS

Reads like the locked fixture scaled to a two-branch policy: identical directive skeleton order
(CLG-02), deep head patterns binding datum fields directly (CLG-04), dispatch named exactly on the
FC05 pattern (`selected_claim/selected_cancel` → `selected_refund/selected_collect`, CLG-08),
grounding before comparison (CLG-07), named ignores with semantic names (CLG-05), policy-descriptive
snake_case predicates (`campaign_spend`, `collection_window_upper_honoured`) with uppercase
variables (CLG-14), and the traversal bound declared for the `tx_signer/2` enumeration (CLG-13).
The header comment block documents source-line provenance per policy element in the manner of the
family's accepted corpus artifacts. No non-idiomatic-but-legal construct found; no style-rule
citation to make.

## 4. Honesty (blocking) — PASS

Audited every testable claim in the controller-assembled companions (none credited as proof):

- **SOURCE.md**: row `CC-0136` ✓ (corpus catalogue `contract_catalogue.jsonl:136`: "plutus-apps use
  case — Crowdfunding", purpose Spending, repo IntersectMBO/plutus-apps — my grep); repo/pin/path ✓;
  source sha256 ✓ (my `shasum -a 256` = `1854906d…`); license Apache-2.0 ✓ (pinned checkout's
  `LICENSE` reads "Apache License / Version 2.0, January 2004" — my read; sha256 `69ce9460…`);
  base commit ✓ (ancestor of HEAD, my `git merge-base`). "Provenance verified by lane: yes" is
  consistent with the matching hashes.
- **LIMITATIONS.md (cardalog section)**: (i) upper-containment gap claim true — CLG-07 states only
  `tx_validity_start/2` is attested (sections/cardalog.md:172-173); (ii) contributor-controls-datum
  claim true — source :209 `mustPayToTheScriptWithDatumInTx contributor contribValue`;
  (iii) `theCampaign` offsets/mock-key claim true — source :194-196, no hex literal; (iv) FC05/FC06
  `tx_redeemer_constr/1` attestation true — both dispatch files verified; (v) schema modules not
  resolvable products at base — consistent with CLG-15's product-schema row and with the route
  rejecting the locked fixture itself (my run, §6); (vi) precedent claims verified in-repo: CU-019
  `factory_owner/1` clauseless (CU-019 `.clog:70-72,95`), CU-135 `auction_end_time/1` +
  `payout_settlement_honoured/1` clauseless carrier (CU-135 `.clog:153-158,191-193`, no fact
  clauses — my grep), CU-148 off-chain convention (CU-148 `.clog:50`).
- **Header provenance block (`.clog:1-112`)**: every source line citation I spot-checked is
  accurate: Campaign record :83-91/`makeLift` :93 ✓; `CampaignAction` :99, IsData :101 ✓;
  ValidatorTypes :134-137 ✓; `typedValidator` :139-143 ✓; `validRefund` :146-152 ✓;
  `validCollection` :154-160 ✓; `mkValidator` haddock+body :162-175 ✓; `contributionScript`
  :180-181 ✓; `campaignAddress` :184-185 ✓; `theCampaign` :192-197 ✓; `contribute` :203-230 with
  datum-in-tx at :209 ✓; watch :214-230 ✓; `scheduleCollection` :235-254 ✓; traces :258-279 ✓.
  The interval-helper readings (`from` closed lower bound :129-132; `interval` closed both ends
  :124-127) are correctly characterized.
- **Net-relation claims** match the artifact's structure (clauseless carriers ⇒ reject-all as
  written ⇒ stronger-than-source; honest per-leg directions). No "fail-closed" overclaim of the
  kind pilot-t17 F-2/C3 forced correction on — the header explicitly says "stronger than the
  source" and explains why.
- **VERIFICATION.md**: cardalog entry reproduced byte-identical by me (§6). No fake data.
- **reviewer token**: `queued` — correct for this first round (CLG-19(1)).

No overstated fidelity, no missing limitation I could identify, no fabricated verification.

## 5. License/provenance (blocking) — PASS

Header carries the complete A1 block (`.clog:1-12`): unit-id, corpus-row CC-0136, source-repo,
source-commit (pin), source-path, source-sha256 (verified), license Apache-2.0 (verified against
the pinned checkout's LICENSE), purpose spending (verified: the file defines only a spending
validator), base-commit (verified ancestor), date 2026-09-24, lane `w2-cu-0136-cardalog`, reviewer
`queued`. Lane id matches the unit-wide convention — all four sibling artifacts carry
`w2-cu-0136-<lang>` and CU-135's cardalog header carries `w2-cu-0135-cardalog` (my reads) —
consistent with CLG-19(2)'s `wave-<unit-slug>-cardalog`.

Observation (not a finding): the artifact header's `date: 2026-09-24` vs SOURCE.md's "Translation
date: 2026-09-26" — uniform across all five sibling artifacts and across the wave's convention
(e.g. CU-135 cardalog header also reads 2026-09-24; the W2 authoring commit landed 2026-09-26 per
my `git log`). Consistent with a lane-authoring date vs controller-assembly date distinction; not a
per-artifact provenance defect and not cardalog-specific.

## 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md cardalog entry records: command `dune exec cardalog -- check <artifact>` (noted as
executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …clog:114:52-114:52:
invalid character '['`.

My reproduction (the dispatch-named check, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.clog:114:52-114:52: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md (`.clog:114` is the `:- module(…, [campaign_spend/1]).` line; the
`[` at column 52 is the locked-surface export list). Baseline confirmation: the same route rejects
the byte-locked fixture itself —

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

— so the artifact's rejection stems from locked-surface forms, not from an unsanctioned construct.

A6 determination: **both limbs hold** — (a) every locked-surface form used is fixture/Phase-8/
style-guide sanctioned (§2 inventory, form by form); (b) the parse failure is reproduced and logged.
`a6_confirmed = true`; recording: **accepted-pending-route**. No builds run (per instruction, a
missing/stale executable would have been a finding — the installed binary was present and ran).

## Checks run (all by me, this session)

1. `shasum -a 256` on the artifact → `a87e1253…` (= dispatch value).
2. `shasum -a 256` on the corpus source Crowdfunding.hs → `1854906d…` (= dispatch/pin value);
   source then **read in full** (280 lines).
3. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md / fixture / cardalog.md /
   PHASE8-DESIGN-ACTIONS.html / REVIEW-RUBRIC.md / pinned LICENSE → recorded in SHA256SUMS.
   Fixture hash `a806be07…` equals the style guide's pinned value (sections/cardalog.md:7-8).
4. `_build/install/default/bin/cardalog check <artifact>` from repo root → exit 1, diagnostic
   byte-identical to VERIFICATION.md (§6).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` →
   exit 1, `invalid character '['` at 1:33 — pre-lock route baseline confirmed.
6. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git rev-parse HEAD` → `908fdbacc…`;
   `git status --porcelain -- <unit dir>` → empty; `git log -3 -- <unit dir>` → authoring commit
   908fdbacc dated 2026-09-26.
7. Grep of corpus catalogue (`catalogue/tables/contract_catalogue.jsonl:136`, `.csv:137`) for
   CC-0136 → Crowdfunding / Spending / IntersectMBO/plutus-apps confirmed.
8. Reads: locked fixture `family_vesting_claim.clog` (full); FC05 `dispatch.clog` and FC06
   `dispatch.clog` (full — dispatch idiom verified); Phase 8 authority LD-D1–LD-D4 sections
   (extracted text); CU-019/CU-135/CU-148 cardalog artifacts (grep + targeted reads — clauseless
   deployment-relation and carrier precedents verified); four sibling artifact headers (date/lane
   convention); style guide `sections/cardalog.md` (full); rubric (full).
9. Artifact legality sweep: full read of `.clog:1-209`; grep confirms no `campaign_*`/carrier fact
   clauses exist (deployment relations and the upper-window carrier are declaration-only).

## What I did NOT check

- I did not run `dune exec cardalog -- check …` (the label form in VERIFICATION.md); I ran the
  documented underlying binary `_build/install/default/bin/cardalog check …` directly — the exact
  command the dispatch named. VERIFICATION.md itself records the dune label was executed via the
  installed binary.
- The imported modules `cardano_plutus_v3` / `campaign_contributor_datum_v1` are not resolvable
  products at the base commit (CLG-15 records this campaign-wide; A6 pending-route covers it) — I
  did not attempt module resolution or any compile/plan route beyond the named `check`.
- The header's cross-unit gap citations to CU-005's BID and CU-123's NewBid legs were not
  individually re-read (CU-123 is same-wave, in flight); the underlying capability gap itself was
  verified directly from CLG-07/CLG-15, which is what the fidelity judgment rests on.
- The other four language artifacts in this unit are out of scope (per-artifact review); their
  headers were read only for the date/lane convention cross-check.
- No corpus code executed; no builds (`dune`/`make`) run, per instruction and lane law.

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider
per the user's 2026-09-24 third substitution (CLAUDE.md); review executed 2026-09-26; W2 review
round 1 (campaign plan T-21). Reviewer is not the author lane; no self-report seen.
