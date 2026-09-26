# Senior review (W2 round 1) — CU-012-cardano-foundation-template-crowdfund-sc × cardalog

**VERDICT: ACCEPT** — `a6_confirmed: true`. Zero findings in all six rubric classes; the
controller records **accepted-pending-route** (A6): every locked-surface form the artifact uses
is authority-sanctioned (limb a), and the route rejection is reproduced by this reviewer and
logged in `VERIFICATION.md` (limb b) — the `cardalog check` exit-1 at `175:59` is the pre-lock
baseline rejecting the lock's own `module/2` export-list token `[`, the identical failure mode
the HARNESS.md 2026-09-22 baseline records for the locked fixture itself, not an artifact defect.

**Reviewer identity.** Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-26 (the ask's recorded review date is 2026-09-22, the round-1
queue date; this dossier was written in the 2026-09-26 session). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. I am not the author lane (`w2-cu-0012-cardalog`).
The translator's self-report was never consulted; `SOURCE.md`/`LIMITATIONS.md` were treated as
claims under audit and every testable claim was re-derived below — none is credited as proof.

**Artifact under review.**
`examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.clog`,
sha256 `c23ab619856e9491c8afcbbf009d52a3173c66753ba55a7410b951d10111f159` — recomputed by me with
`shasum -a 256`, matches the ask's pin byte-for-byte.
Source of record: corpus file
`…/cardano-templates/cbc86fc5d5a2/crowdfund/fullstack/scalus/Crowdfunding.scala`, sha256
`b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1` — recomputed by me, matches
the ask's pin and the header/`SOURCE.md` claim. Read in full (818 lines).

---

## Class 1 — Fidelity (blocking): PASS

The source defines three script purposes across two scripts: `CrowdfundingValidator.spend`
(source `Crowdfunding.scala:255-364`), its campaign-NFT `mint` arm (`:674-684`,
`handleCreateMint :686-766`, burn arm `:768-776`), and the separate
campaignId-parameterized `DonationMintingPolicy.validate` (`:153-170`, donate-mint `:172-213`,
burn `:221-244`). The artifact covers the spending purpose alone; both minting purposes are
recorded capability gaps (artifact header `.clog:30-47`; `LIMITATIONS.md:35-38`). The rubric
directs me to judge the recording, not the gap: the recording is complete and accurate.

Verified traceability of every policy-bearing element (source line → artifact or recorded gap;
all source lines read by me in the pinned file):

- **Redeemer tags.** Action enum declaration order `:76-129` (Create `:78`, Donate `:90-95`,
  Withdraw `:107-112`, Reclaim `:124-129`) → tag facts `create_tag(0). donate_tag(1).
  withdraw_tag(2). reclaim_tag(3).` (`.clog:206-209`). Payload-bearing fields are inexpressible
  and recorded (`.clog:49-57`; `LIMITATIONS.md:39`) — CLG-15 redeemer-payload gap, grounded in
  the fixture's `_Redeemer` ignore (`family_vesting_claim.clog:13`) and CLG-09.
- **Withdraw campaign branch** (`:294-316`, `:434-505`) → the artifact's single clause
  (`.clog:226-241`): strict-after clock (`:443-446` → `tx_validity_strict_after(Deadline)`),
  goal gate `totalSum >= goal` (`:450` → `TotalSum >= Goal`), recipient signature (`:455-458` →
  `tx_signer(TxInfo, Recipient)`). The seven dropped gates (input/ref equality `:294`,
  campaign-NFT presence `:303-304`/`:607-618`, ascending-index guard `:460-461`/`:620-632`,
  donation lovelace fold `:463-467`, recipient-output routing `:469-478`, burn verification
  `:480-481`/`:647-672`, partial-withdrawal datum rebuild + NFT preservation `:483-505`) are
  each itemized in the header (`.clog:101-110`) and `LIMITATIONS.md:42` with line numbers that
  all land. The kept gate set preserves the source's sole Withdraw authority (recipient
  signature); the header states plainly that this leg is **strictly wider** (`.clog:98-113`,
  `:159-161`) — no silent simplification.
- **Donate leg** — fail-closed (CLG-17(b)): tag fact kept, no clause selects it. Every
  condition of the source arm (`:264`, `:376-379`, `:381-382`, `:384-399`, `:401-410`,
  `:412-421`, `:423-431`) is recorded inexpressible (`.clog:114-125`; `LIMITATIONS.md:40`).
  The stated rationale is correct: the spent campaign UTxO is the pot holder, so a tag-only
  clause would authorize an unverified drain — accepting is not a lawful approximation.
- **Reclaim leg** — fail-closed: I confirmed the source's reclaim carries **no signer gate**
  (`handleReclaimSpend :516-605` contains no `isSignedBy`); its anti-theft property is the
  per-donation donor-lookup / exact-lovelace fold (`:550-578`, V009), inexpressible here. The
  header's "a clock+goal clause would let any party drain the whole pot" (`.clog:136-139`) is
  accurate. Recorded at `LIMITATIONS.md:41`.
- **Create on spending** fails in the source (`:363-364`); the artifact keeps `create_tag/1`
  with no selecting clause — identical rejection behavior (`.clog:140-142`).
- **Donation-input else-branches** of Withdraw/Reclaim (`:317-322`, `:356-361`) always reject
  here (payload-list membership inexpressible; a spent 2-field DonationDatum fails the
  six-field head schema) — recorded tightening (`.clog:143-148`; `LIMITATIONS.md:43`).
- **Clock semantics.** The header's grounding of `isEntirelyAfter` as strict (`.clog:74-86`)
  is correct: the corpus-vendored Scalus `v1/Contexts.scala:253-259` reads closed arm
  `time < fromTime`, open arm `time <= fromTime` — i.e. `F > deadline` under the Phase-8
  closed-`t` / open-`t+1` normalization (PHASE8 `fc01-cardalog`: "closed `t` becomes `t`, and
  open `t` becomes `t + 1` millisecond"). Corroborating pins verified: `build.sbt:6`
  `val scalusVersion = "0.18.2"`; the unit driver
  `test/CrowdfundingEmulatorTest.scala:462` schedules
  `.validFrom(Instant.ofEpochMilli(currentDatum.deadline.toLong + 1000))`.
- **Parameters.** `CrowdfundingValidator` is unparameterized (campaign NFT policyId = own
  script hash, `:303`, `:342`) → no deployment relation needed; `DonationMintingPolicy`'s
  campaignId parameter belongs to the uncovered script — no fabricated deployment fact
  (`.clog:150-156`; `LIMITATIONS.md:37`). CLG-19.3 satisfied.
- **Net acceptance relation** stated honestly (`.clog:158-164`; `LIMITATIONS.md:49`):
  "neither weaker nor stronger" — Withdraw strictly wider, all other legs/purposes strictly
  narrower. This is the CLG-17-required sentence and it is accurate.

No policy-bearing literal, branch, operator, or state transition is missing or altered without
a limitations entry. Off-chain Scala scaffolding (`CrowdfundingContract`/`DonationMintingContract`
blueprint objects `:784-817`) is host code, outside validator scope by campaign convention (A7).

## Class 2 — Surface legality (blocking): PASS

Form-by-form against the locked fixture (`test/family/locked_fc01/family_vesting_claim.clog`,
hash re-verified `a806be07…`), the Phase 8 authority (§fc01-cardalog, LD-D1–LD-D4), and
`sections/cardalog.md`:

- Directive skeleton (`.clog:175-181`) = fixture:1-7 exactly: `module/2` with export list,
  `use_module(cardano_plutus_v3)`, `use_module(crowdfunding_datum_v1)`, `plutus(v3)`,
  `export_validator/1`, `traversal_bound(tx_signer/2, signatories_of(1))` (CLG-02, CLG-03,
  CLG-13). One module per file; no invented directives.
- Clause head (`.clog:226-237`) = fixture:10-17 pattern: `script_context/3`,
  `spending_script(_TxOutRef, just(crowdfunding_datum(TotalSum, Goal, Recipient, Deadline,
  _Withdrawn, _DonationPolicyId)))` — six fields in source order (`:33-41`), datum constructor
  supplied by the imported schema module exactly as `vesting_datum/2` is in the fixture
  (CLG-04). Named ignores `_Redeemer`, `_TxOutRef`, `_Withdrawn`, `_DonationPolicyId` are
  semantically named and never rebound (CLG-05, LD-D1).
- `tx_signer(TxInfo, Recipient)` — imported checked relation, not re-declared (CLG-06, LD-D3).
- `TotalSum >= Goal` (`.clog:240`) — one comparison, both sides ground at evaluation (both are
  head-bound by the schema match); `>=` is the attested operator family (fixture:20). Satisfies
  CLG-07's grounding law and LD-D1's arithmetic relations. **Lane-flagged uncertainty #2
  adjudicated in the artifact's favor** — see class 3.
- `tx_validity_strict_after(Deadline)` (`.clog:239`) — pre-lock attested
  (`FC06-htlc-hashlock/cardalog/dispatch.clog:24`, declared `:11` with `integer::in`; Deadline
  is head-ground here), pending-route, recorded (`LIMITATIONS.md:47`; CLG-07/CLG-15/CLG-16).
- Tag dispatch: `create_tag(0).` … `selected_withdraw(Action) :- tx_redeemer_constr(Action),
  withdraw_tag(Action).` (`.clog:206-213`) = `FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`
  idiom (CLG-08); `tx_redeemer_constr/1` pre-lock attested (`FC05:6,:20-21`), pending-route,
  recorded (`LIMITATIONS.md:47`).
- LD-D3 Prolog-shaped directives `:- predicate/1`, `:- argument/5`, `:- determinism/2`
  (`.clog:190-204`) — authority-sanctioned supplemental forms (LD-D3, CLG-12), used for the
  local helpers only; modes/determinism coherent (tag tests `in`/`semidet`; the selector
  `out`/`semidet`). Recorded as not fixture-attested (`LIMITATIONS.md:48`; `.clog:167-169`).
- Percent comments only; no Mercury `pred … is …` lines, no cut/`->`/`;`/negation/aggregates,
  no foreign spellings, no embedded UPLC, no pseudo-imports (CLG-01, CLG-08, CLG-15; A7).

The parse route's rejection is the pre-lock baseline (see class 6) — evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture extended by the FC05 dispatch idiom: lowercase snake_case
policy-descriptive names (`crowdfunding_spend/1`, `selected_withdraw/1`, `withdraw_tag/1`),
uppercase meaningful variables (CLG-14); header documentation in percent blocks (CLG-01);
traversal bound declared because the Withdraw clause enumerates signatories (CLG-13,
`.clog:170-171`); one clause per case with fail-closed legs carrying their tag facts (CLG-08,
CLG-17, the CU-017 RecipientDeposit posture). The only non-fixture shape is `TotalSum >= Goal`
with both sides datum-bound: the fixture compares a relation-bound variable against a
head-bound one (`From >= Deadline`, fixture:19-20), but the grounding law it encodes — "compare
once, with both sides ground"; "arithmetic before variables are ground" is the located error —
is fully satisfied here, and the shape reads naturally. Not a rewrite candidate. No
non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the controller-assembled companions and the artifact header was audited
against reality (none credited as proof):

- Hashes: artifact and source sha256 recomputed — match the pins and the header/`SOURCE.md`
  values (`SOURCE.md:9`, `.clog:6`).
- Source-line citations: the full enumeration in the header (`.clog:14-173`) and
  `LIMITATIONS.md:35-49` was spot-verified against the pinned source — every cited line range
  lands on the construct it names (CampaignDatum `:33-41`; donationTokenName `:151`;
  spend `:255-364`; mint `:674-684`; validate `:153-170`; enum `:76-129`; DonationDatum
  `:60-64`; create-mint checks `:693-766`; burn arms `:682-684`, `:768-776`; withdraw gates
  `:443-505`; donate gates `:264-431`; reclaim gates `:516-605`; else-branches `:317-322`,
  `:356-361`; NFT presence def `:612-618` (header cites the doc block from `:607`)).
- Cross-reference claims verified where load-bearing: CU-011's sibling datum module is indeed
  the distinct `crowdfund_datum_v1` (`CU-011-…-crowdfund-ai.clog:128-130`) vs this artifact's
  `crowdfunding_datum_v1` (`.clog:177`); CU-040 cardalog W1 round-2 dossier exists with verdict
  ACCEPT / `a6_confirmed: true` (`reviews/w1-r2/CU-040-…-cardalog/REVIEW.md`), grounding the
  "same Scalus helper, r1/r2 accepted" cite (`.clog:82-83`); HARNESS.md baseline 2026-09-22
  records cardalog `check` exit 1 `CLOG-LC2-E-PARSE … 1:33 invalid character '['` on the locked
  fixture (`HARNESS.md:64,74`), as the header claims (`.clog:172-173`).
- No fake verification data: `VERIFICATION.md`'s cardalog record reproduces exactly (class 6).
- The net acceptance relation is not overstated — no false fail-closed claim; the wider
  Withdraw leg is stated in terms (the pilot-t17 §5 failure mode is avoided).
- `SOURCE.md`'s per-language purpose tokens: cardalog "minting+spending" (`SOURCE.md:32`)
  matches the source's actual purpose set (spend + mint + second minting policy) and the
  artifact header's `% purpose: minting+spending` (`.clog:8`).

## Class 5 — License/provenance (blocking): PASS

Header carries every A1 field: unit id (`.clog:1`), corpus row CC-0012 (`:2`), upstream repo +
pinned commit + path (`:3-5`), source sha256 (`:6`), license MIT (`:7`), purpose (`:8`), base
commit (`:9`), date (`:10`), lane (`:11`), reviewer (`:12`). License verified at the pinned
repo: `cardano-templates/LICENSE` is MIT ("Copyright (c) 2025 Cardano Foundation") — matches
the corpus row (per the ask) and all records. Reviewer field reads `queued` (`.clog:12`) —
correct for an artifact entering round 1 (CLG-19.1). Lane id `w2-cu-0012-cardalog` matches the
wave-wide unit-based convention (all 28 sibling `.clog` headers surveyed follow
`w1|w2|pilot-cu-NNNN-cardalog`; CLG-19.2). Non-blocking observation, audited: the header date
`2026-09-24` differs from `SOURCE.md`/`VERIFICATION.md`'s `2026-09-26` — every other W2 `.clog`
artifact sampled (CU-006/007/008/011/018/023/024/033/047) likewise carries `2026-09-24`, so
this is the wave's lane-authoring-date vs controller-gate-date convention, not a defect.

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

`VERIFICATION.md:23-28` records: command `` `dune exec cardalog -- check <artifact>` (executed
via _build/install/default/bin/cardalog) ``, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …/CU-012-….clog:175:59-175:59: invalid character '['`.

My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`, no build performed):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.clog:175:59-175:59: invalid character '['
EXIT=1
```

Exit and located diagnostic identical to the record (absolute vs relative path only). `.clog:175`
is the `:- module(cu012_cardano_foundation_template_crowdfund_sc, [crowdfunding_spend/1]).`
line; column 59 is the export-list `[` — the same rejection the pre-lock route gives the locked
fixture (`HARNESS.md:64,74`). A6 limb (a): every locked-surface form sanctioned (class 2
enumeration). Limb (b): failure reproduced and logged. **`a6_confirmed: true` —
accepted-pending-route.** No weakening to the pre-lock surface is demanded (rubric §5).

---

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact → `c23ab619…f159` — matches the ask's pin.
2. `shasum -a 256` on the corpus source → `b5e1b0d1…55b1` — matches the ask's pin.
3. Full read of the pinned source `Crowdfunding.scala` (818 lines) and of the artifact (253 lines).
4. Full read of `REVIEW-RUBRIC.md`, `sections/cardalog.md`, the locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog`, `FC05`/`FC06` `cardalog/dispatch.clog`,
   and Phase 8 authority sections `fc01-cardalog` + LD-D1–LD-D4
   (`PHASE8-DESIGN-ACTIONS.html:369-409`, `:771-863`).
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic reproduced
   (quoted above).
6. Vendored Scalus grounding: `v1/Contexts.scala:253-259` (`isEntirelyAfter`: closed
   `time < fromTime`, open `time <= fromTime`), `:264-269` (`isEntirelyBefore`) — as cited.
7. `crowdfund/fullstack/scalus/build.sbt:6` → `val scalusVersion = "0.18.2"`.
8. `grep validFrom …/test/CrowdfundingEmulatorTest.scala` → `:462`
   `.validFrom(Instant.ofEpochMilli(currentDatum.deadline.toLong + 1000))`.
9. CU-011 sibling datum module: `CU-011-…-crowdfund-ai.clog:128-130` → `crowdfund_datum_v1`
   (distinct from this artifact's `crowdfunding_datum_v1`).
10. `HARNESS.md:45-74` — pre-lock baseline, locked fixture rejected at `1:33 invalid character '['`.
11. `reviews/w1-r2/CU-040-cardano-foundation-template-vault-scalus-cardalog/REVIEW.md` —
    verdict ACCEPT, `a6_confirmed: true` (the cited strict-mapping precedent).
12. `cardano-templates/cbc86fc5d5a2/LICENSE` → MIT License, Copyright (c) 2025 Cardano Foundation.
13. Wave-convention survey: `% date:`/`% lane:` headers of all sibling `.clog` artifacts
    (28 lane ids; 9 other W2 date samples all `2026-09-24`).
14. `shasum -a 256` of all evidence files — recorded in this dossier's `SHA256SUMS`.

## What I did NOT check

- The corpus catalogue row CC-0012 itself (no catalogue jsonl found at the corpus root); the
  row id/category/license are taken from the ask, with the license independently confirmed at
  the pinned repo's `LICENSE`.
- `coverage.jsonl` lane-id row for this unit (ledger file not located under the campaign
  directory; lane-id consistency was judged against the 28 sibling artifact headers instead).
- Cross-reference precedents CU-006 ("Bid gap", "posture"), CU-019/CU-039 (`find_input` gap),
  CU-025 (no-call-site treatment), CU-017 (tag-fact posture) beyond their names — these are
  orientation cites (CU-006 is in this same unreviewed wave); every load-bearing justification
  stands independently on the locked fixture, FC05/FC06, the Phase 8 authority, and CLG rules.
- The sibling-language artifacts of this unit (`.abas`, `.cabol`, `.karda`, `.pascard`) —
  outside this review's scope.
- The emulator test beyond line 462 and the blueprint/off-chain Scala objects (`:784-817`) —
  host scaffolding, outside validator scope by campaign convention (A7).
- `cardalog plan`/`compile` — not the named check; the route is pre-lock and would reject the
  locked surface identically. No `dune build`/`make` was run (forbidden); the installed
  `_build` executable was present and current for the named check.

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution. Round: W2 review round 1
(campaign plan T-21). Not the author of the artifact; no translator self-report consulted.
