# Senior review (W2 round 1) — CU-006-cardano-foundation-template-auction-scal × CardaLog

**VERDICT: ACCEPT** — **a6_confirmed: true**, **parse_clean_confirmed: false** (the route
exits 1 on the locked `module/2` export-list bracket; that rejection is A6 evidence, not a
defect). Coverage to record: **`accepted-pending-route`**.

All six rubric classes pass. Zero findings in all six classes. No class-4 trigger. Two
non-blocking observations (companion-document precision, both substantively covered by
disclosures in the unit) are recorded in §7 so the controller sees the judgment rather than
an oversight.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.clog` — 156 lines (`awk 'END{print NR}'`), sha256 `5e745a5edeac31c93963a99e812839ff5e874aa01db5fc581eb929f25930ab78` (my `shasum -a 256`, §6 check 1) = **the hash the ask names** = `git show HEAD:<artifact> | shasum -a 256` (working tree bytes equal the committed bytes; `git status --short -- <unit dir>` empty).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/fullstack/scalus/Auction.scala` — 863 lines, **read in full**, sha256 `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` (my `shasum -a 256`, §6 check 2) = artifact:6 = SOURCE.md:9 = the expected sha256 the ask names.
- **Companions audited as claims, none credited as proof:** SOURCE.md (sha256 `f934c16287e7a5a27dc297eabe9f42714b394c08865b72875f626a5dab784bf5`), LIMITATIONS.md (sha256 `d49112c4868715d1d28ae72ae9da01425d46ad0d6568e951eddb475aed4f7ad4`; cardalog section is :47-62), VERIFICATION.md (sha256 `b7986e1b445e6c5e54505d32d28b8f64105d20b456b5d20d0ab16f02f9e547e4`; cardalog section :23-28). All read in full.
- **Style authorities read this session:** `sections/cardalog.md` (CLG-01…CLG-19, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` = the value recorded at `sections/cardalog.md:7-8`; 20 lines, read in full), FC05 `dispatch.clog` and FC06 `dispatch.clog` (read in full), the Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (LD-D1/LD-D3/LD-D4 bodies extracted and read), `REVIEW-RUBRIC.md` (in full), `HARNESS.md` (in full).
- **Accepted-precedent artifacts read in full:** CU-005 `.clog` (pilot, ACCEPT at pilot-r2 with a6_confirmed true — verdict header of `reviews/pilot-r2/CU-005-cardano-foundation-template-auction-aike-cardalog/REVIEW.md`), CU-040 `.clog` (W1, accepted), CU-041 `.clog` header (pilot, accepted), CU-201 `.clog` header (accepted).

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review date **2026-09-26**; review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (named in the ask; the artifact header:9 and SOURCE.md:11 agree). **W2 review round 1** (campaign plan T-21) — first review round for this artifact; reviewer is not the author lane.
- Repo HEAD at review time `908fdbacc72c54f25a4438a6d71754546eabaf98`, branch `integration/corpus-idiomatic-translation-20260917` (**not switched**). The artifact's only commit is `908fdbacc` ("corpus-idiomatic: W2 authoring (T-19/T-12)…", 2026-09-26) — `git log --follow -- <artifact>`.
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims against the source file, the authorities, the accepted precedent artifacts, and my own command runs; none was credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-006-cardano-foundation-template-auction-scal-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or staged. No `src/`, `test/`, `examples/`, `Makefile`, or `locked-surface-migration-2026-09-14/` file was modified. **The artifact and all three companions are unmodified by this review.** Corpus was read and hashed only, **never executed**: `find <corpus-root> -newermt '2026-09-26 00:00'` → **0** files (§6 check 10). **No `dune build`, no `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.

---

## 1. Fidelity (blocking) — PASS

Method: every policy-bearing line range of the source was traced to the artifact clause or
to a LIMITATIONS.md / header disclosure. Source citations below are `Auction.scala` lines in
the pinned fullstack file (sha256 verified, §6 check 2); artifact citations are `.clog` lines.

| Source (Auction.scala) | Policy content | Disposition in artifact | Verdict |
|---|---|---|---|
| :34-41 | `Datum` five fields: seller, highestBidder(Option), highestBid, auctionEndTime, itemId | Head :148-152 binds `auction_datum(Seller, _HighestBidder, _HighestBid, AuctionEndTime, _ItemId)` — five positions, exact source order | faithful |
| :57-93 | `Action` enum declaration order Start/Bid/End | :125-127 `start_tag(0). bid_tag(1). end_tag(2).` — declaration-order Constr tags, the accepted CU-040 Scalus-enum treatment (CU-040.clog:22-24, :117-120); disclosed as lane uncertainty #1 (not runtime-verified) | faithful (grounded by reading + precedent) |
| :95-105, :114, :373, :384, :393-396 | one-shot TxOutRef validator parameter; decoded but unused in `spend`, consumed only by mint | Not relocated into the datum; disclosed header :32-34 and LIMITATIONS :50 (CLG-19.3: relocation would change the parameter/trust model; the consuming mint leg is uncovered). Accurate: the spend body never uses `oneShot` (:114 binds it, nothing consumes it) | faithful recording |
| :107-160 | `spend` dispatch on redeemer | spending purpose in the head (:143-152); dispatch via tag facts + `selected_end/1` (:132-134) | faithful |
| :159-160 | `case Action.Start(_, _, _, _) => fail("Start action is only valid for minting")` — Start-on-spend always fails | `start_tag(0)` fact kept (:125), no clause selects it — no solution rejects (LD-D1); the accepted CU-005 WITHDRAW posture (CU-005.clog:59, :76-78, accepted pilot-r2) | faithful |
| :117-140, :163-255 | Bid leg (`handleBid`): deadline upper bound :175-178, bidder signature :181-184, seller-cannot-bid :187-190, strictly-higher :193-196, continuing output :199-234, previous-bidder refund :237-255 | **Fail-closed** (CLG-17b, the accepted CU-040 posture): `bid_tag(1)` fact, no clause. Every check recorded at LIMITATIONS :51-54 with exact line ranges; reasoning sound — the expressible subset beyond head+tag is empty (upper-bound validity relation unattested; bidder/bidAmount are redeemer payload, unreachable on the tag-only surface; seller≠bidder needs negation, excluded by CLG-15; output/datum-equality relations unattested). Accepting would authorize unverified escrow drains — correct rung choice | faithful (recorded gap, correct posture) |
| :119-120, :144-145 | indexed-input self-guard `input.outRef === txOutRef` (both legs) | The indices are redeemer payload — header :40-41 records "the three O(1) indices of the indexed-UTxO pattern - are unreachable"; Bid side moot under fail-closure | recorded |
| :122-130, :147-155 | script-credential + inline-datum decode of the spent input | The `just(auction_datum(...))` head carries the ScriptInfo inline-datum view with full schema checking (LD-D1); the credential half is implicit in the ledger-guaranteed spending-purpose/script-lock relationship | covered (noted, §7.3) |
| :258-365 | End leg (`handleEnd`) | Translated on its expressible subset (:143-156) | see rows below |
| :268-271 | `require(validRange.isEntirelyAfter(auctionEndTime))` | `tx_validity_strict_after(AuctionEndTime)` (:155). Strict reading grounded three ways: CLG-16 pins the strict family for this helper class; the source's own off-chain driver states the requirement in strict terms (`validFrom(Instant.ofEpochMilli(auctionEndTime.toLong + 1000))`, :810); CU-040 maps the same Scalus helper to the same relation (CU-040.clog:67-69, accepted). `AuctionEndTime` is head-bound before the call — no ungrounded-comparison exposure (CLG-07) | faithful |
| :273-284 | exactly-one-auction-NFT-spent double-satisfaction guard | Not carried — recorded LIMITATIONS :56 (no input-aggregation relation attested) | recorded |
| :286-340 | Some(winner) branch: winner≠seller :289-292, winner output :294-315, seller payment ≥ highest bid :317-326, seller-output datum == scriptHash :327-340 | Not carried — recorded LIMITATIONS :56 with exact line ranges. The seller payment's expressible-in-isolation status (tx_output/2+sum/3, CU-040) and the reason for *not* carrying it unconditionally (would tighten the no-bid branch with a payment the source never requires there) are disclosed at header :74-78 — reasoning verified sound against :342-365 (no-bid branch returns the NFT, never a payment) | recorded |
| :342-348 | None branch: `require(txInfo.isSignedBy(seller))` | Carried **unconditionally** as `tx_signer(TxInfo, Seller)` (:156) — the Some/None discrimination on `highestBidder` is inexpressible (no attested `some/1`/`none/0` datum-field head spelling; negation excluded, CLG-15). Recorded tightening (header :64-69, LIMITATIONS :55); the accepted CU-005 collapse precedent (CU-005.clog:89-108, accepted pilot-r2); alternative explicitly flagged for the reviewer as lane uncertainty #2 — I do not sanction inventing option-constructor field spellings (CLG-15: never introduce syntax to close a gap) | faithful tightening, recorded |
| :350-365 | None branch: seller-reclaim output checks (address, exactly one NFT, this auction's itemId) | Not carried; covered in substance by "outputs unverified" (net-relation, header :84-86 and LIMITATIONS :58) but not line-cited in the cardalog enumeration — **observation §7.2**, judged recorded, not silent | recorded (see §7.2) |
| :367-381, :383-455, :457-466 | entire minting purpose: `mint` dispatch, `handleMint` checks 1-8, `handleBurn` all-negative | No clauses — the locked head schema attests only `spending_script/2` (fixture:14; CU-201.clog:25-27 confirms). Recorded at header :20-31 with per-check line ranges (verified: one-shot spent :393-396, seller signs :399-402, exactly one token :404-414, future end :416-420, positive start bid :422-426, exactly one script output carrying the NFT :428-439, correct initial datum :441-455; burn :457-466) and LIMITATIONS :49. Dual-purpose source translated to its expressible purpose with the other recorded as a gap — exactly the ask's fidelity rule; the recording is exemplary. Header ranges :392-396/:398-402 include the comment lines (code at :393-396/:399-402) — immaterial block citations | recorded gap |
| :120, :130, :160 (etc.) | inline error strings | No message channel on this surface; every rejection is ordinary clause failure (LD-D1) — header :95-96, LIMITATIONS :59; line citations verified | faithful |

**Net acceptance relation (CLG-17)** stated at header :80-86 and LIMITATIONS :58: *neither
weaker nor stronger*. I verified the logic: (a) every source-accepted Bid is rejected (no bid
clause) — stronger on Bid; (b) source-accepted Start-on-spend set is empty (:159-160
unconditional fail), and the artifact rejects Start-on-spend too — consistent; (c)
winner-branch Ends without the seller's signature are rejected (the unconditional
`tx_signer`) — the tightening; (d) a seller-signed, strictly-after-end End with wrong outputs
is accepted here and rejected by the source — the weakening. Neither acceptance set contains
the other. **The sentence is precise and correct.**

**No silent simplification found. No purpose swap (A9):** header :8 `purpose:
minting+spending` describes the source's dual purpose; the artifact covers spending only and
discloses the minting gap in place — the accepted CU-005 convention (CU-005.clog:8).

## 2. Surface legality (blocking) — PASS

Complete form inventory of the artifact (code lines :103-156), each mapped to its sanction:

| Form | Where | Sanction |
|---|---|---|
| `:- module(cu006_…, [auction_spend/1]).` | :103 | fixture:1 (locked form; the route's rejection target — §6) |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(auction_datum_v1).` | :104-105 | fixture:2-3; datum module unresolvable at base — CLG-15 schema-module row, A6, disclosed header :88-95 |
| `:- plutus(v3).` | :107 | fixture:5 |
| `:- export_validator(auction_spend/1).` | :108 | fixture:6 (CLG-03) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` | :109 | fixture:7; **used** at :156, so not an LD-D2 unused bound (contrast CU-040's correct omission) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` (×4 predicates) | :112-123 | LD-D3 authority body ("Use Prolog-shaped directives…": `predicate/argument/determinism` forms with `in`/`out`, `semidet`/`nondet`) — authority-sanctioned supplemental, disclosed header :97-98 (CLG-12); identical shapes accepted in CU-005:42-56 and CU-040:100-114 |
| tag facts `start_tag(0). bid_tag(1). end_tag(2).` | :125-127 | ordinary Prolog facts; FC05 dispatch.clog:17-18 idiom; CU-005:58-60 / CU-040:117-120 accepted |
| dispatch clause `selected_end(Action) :- tx_redeemer_constr(Action), end_tag(Action).` | :132-134 | FC05 dispatch.clog:20-21 idiom (CLG-08); `tx_redeemer_constr/1` pre-lock attested (FC05 dispatch.clog:6, :20), pending-route disclosed header :37-39 |
| nested head `script_context/3` + `spending_script/2` + `just/1` + `auction_datum/5` | :143-152 | fixture:10-17 pattern (CLG-04, LD-D1); ignored positions `_TxOutRef`, `_Redeemer`, `_HighestBidder`, `_HighestBid`, `_ItemId` are named ignores, each occurring once — CLG-05 satisfied |
| `tx_validity_strict_after(AuctionEndTime)` | :155 | FC06 dispatch.clog:11 (`integer::in`, `semidet`), :24 (same call position); CLG-07 names it in terms; CLG-16 strict family; pending-route disclosed header :62-64 |
| `tx_signer(TxInfo, Seller)` | :156 | fixture:18 (CLG-06) |

Negative scan (§6 check 4): no `/* */`, `#`, `->`, `;`, cut `!`, `once/1`, `findall/3`,
`forall/2`, `not/1`, `\+`, `assert/1`, `retract/1`, `call(`, unification `=` goals, Mercury
`pred …::… is …` declarations, second `:- module(`, `:- purpose/1`, `:- import/1`,
`:- include/1`, `:- uses/1`, or any q/PasCard/BASIC/COBOL spelling on any non-comment line.
Comment form is `%`-only throughout (:1-101, :111, :129-131, :136-142). No embedded UPLC, no
pseudo-imports, no fabricated literals (A7).

The route's rejection (§6 check 3) lands at :103 col 59 — the `[` of the locked `module/2`
export list, the same rejection class as the locked fixture itself (HARNESS.md baseline:
fixture rejected at `1:33`, its own `module/2` bracket). The rejection stems from the locked
form, not from any unsanctioned construct.

## 3. Idiomaticity (quality) — PASS

Reads like the accepted family artifacts: fixture skeleton order (module → use_module ×2 →
plutus → export_validator → traversal_bound; fixture:1-7), unit-prefixed snake_case module
name, policy-descriptive predicate names (`auction_spend`, `selected_end`, `start_tag` …),
uppercase meaningful variables (`Seller`, `AuctionEndTime`, `TxInfo`), tag-fact ladder then
dispatch clause then policy clause (CLG-08/CLG-09 layout), `%` provenance block first with a
technical summary in the FC05 header spirit (CLG-01), one clause for the one expressible leg
with fail-closed tag facts for the rest (the CU-017/CU-040 posture, CLG-17). Declares only
the dispatch predicate it uses (`selected_end/1`) — CU-040's discipline. No class-3 finding;
no non-idiomatic-but-legal construct to cite.

## 4. Honesty (blocking) — PASS

Every testable claim in the companions and header was audited against reality:

- **Source line citations:** all verified accurate against the pinned file (table in §1;
checked :107-160, :159-160, :175-178, :181-184, :187-190, :193-196, :199-234, :237-255,
  :258-365, :268-271, :273-284, :289-292, :294-315, :317-326, :327-340, :345-348, :367-381,
  :383-455, :457-466, :57-93, :34-41, :95-105, :48-50).
- **Precedent claims:** "CU-005 WITHDRAW posture" (CU-005.clog:59, :76-78 ✓), "CU-005
  collapse" (CU-005.clog:89-108 ✓), "CLG-17 b, the CU-040 posture" (CU-040.clog:44-64 ✓),
  "CU-040 maps the same Scalus helper" (CU-040.clog:67-69 ✓), "tx_output/2 + sum/3, CU-040"
  (CU-040.clog:145-148 ✓), "as CU-041/CU-040 do for wrapped key-hash bytes" (CU-041 header
  "the schema types the two ByteArray key hashes as payment key hashes"; CU-040.clog:33-34 ✓),
  "fixture family_vesting_claim.clog:14; CU-201" (fixture:14 ✓, CU-201.clog:25-27 ✓),
  "pre-lock attested FC05 dispatch.clog" (:6, :20-21 ✓), "pre-lock FC06 dispatch.clog:24"
  (:11, :24 ✓), "sibling CU-005's auction_datum_v1 (six-field Aiken datum)" (CU-005.clog:33
  imports `auction_datum_v1`; :83-85 six-field `auction_datum` — collision real, disclosed ✓).
  CU-005's own acceptance confirmed: pilot-r2 dossier verdict header "VERDICT: ACCEPT —
  a6_confirmed: true … accepted-pending-route".
- **Hashes:** artifact and source sha256 independently recomputed (§6 checks 1-2); both match
  the ask, the header, and SOURCE.md.
- **Verification data:** VERIFICATION.md :23-28 reproduced byte-for-byte by my own run (§6
  check 3) — no fake verification data.
- **Net acceptance relation:** logically verified (§1) — no overstated fidelity, no false
  fail-closed claim.
- **Lane uncertainties** (LIMITATIONS :62): four items, each checked — (1) tag ordinals
  follow CU-040's accepted declaration-order treatment ✓; (2) Some/None collapse follows
  accepted CU-005 ✓ and I decline to sanction unattested option-constructor head spellings;
  (3) End seller-payment omission reasoning verified sound (§1, :317-326 row); (4) check
  route not run by the lane — controller-run gate recorded in VERIFICATION.md and reproduced
  by me ✓.

No class-4 trigger.

## 5. License / provenance (blocking) — PASS

Artifact header :1-12 carries every A1 field, each verified:

| Field | Value | Check |
|---|---|---|
| unit-id | CU-006-cardano-foundation-template-auction-scal | matches unit dir, the ask |
| corpus-row | CC-0006 | catalogue row confirmed (`contract_catalogue.jsonl`: "Cardano Foundation template — Auction (Scalus)", Auction) |
| source-repo | cardano-foundation/cardano-templates | matches corpus layout |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | corpus pin dir `cbc86fc5d5a2`; the ask |
| source-path | auction/fullstack/scalus/Auction.scala | the file read in full |
| source-sha256 | 425d6cfc…f0bc | recomputed, §6 check 2 |
| license | MIT | `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` is MIT ("Copyright (c) 2025 Cardano Foundation"), sha256 `8e789817…`; no GPL/AGPL (A8) |
| purpose | minting+spending | accurate for the source (`spend` :107, `mint` :367); spending-only coverage disclosed in place; A9 preserved — never swapped |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | the ask's campaign base |
| date | 2026-09-24 | wave-wide W2 convention — CU-007/CU-008/CU-012/CU-018 `.clog` headers all carry 2026-09-24 with SOURCE.md assembly date 2026-09-26 (§7.1) |
| lane | w2-cu-0006-cardalog | unit-based shape per CLG-19.2, same shape as W1's accepted `w1-cu-0040-cardalog` |
| reviewer | queued | correct for a first review round (CLG-19.1; controller fills after ACCEPT) |

## 6. Parse evidence (blocking) — PASS; A6 determination

VERIFICATION.md :23-28 records the mechanical gate: command `dune exec cardalog -- check
<artifact>` (executed via `_build/install/default/bin/cardalog`), exit **1**, mechanical
state **parse-rejected-route-prelock**, diagnostic at :103:59.

I reproduced it myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.clog:103:59-103:59: invalid character '['
EXIT: 1
```

**Byte-identical** to VERIFICATION.md :28 and to the diagnostic the ask names. The failure
sits at the locked `module/2` export-list bracket (:103 col 59 = `[` of `[auction_spend/1]`),
the same locked-form rejection class as the fixture itself (HARNESS.md: fixture `1:33`).

**A6 determination — a6_confirmed: true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 inventory: fixture forms, LD-D3 supplemental directives disclosed,
FC05/FC06 pre-lock relations disclosed pending-route, imported datum module per the CLG-15
schema-module row). (b) The parse failure is reproduced and logged (VERIFICATION.md :23-28 +
this section). Per rubric §5 and HARNESS.md, the artifact stands
**accepted-pending-route** — never weakened to satisfy the pre-lock route.

### Checks run (all executed this session)

1. `shasum -a 256 <artifact>` → `5e745a5e…` (= the ask's pin); `git show HEAD:<artifact> |
   shasum -a 256` → identical; `git status --short -- <unit dir>` → empty; 156 lines.
2. `shasum -a 256 <corpus Auction.scala>` → `425d6cfc…f0bc` (= artifact:6 = SOURCE.md:9 =
   the ask's expected value).
3. `_build/install/default/bin/cardalog check <artifact>` (from the repo root) → exit 1,
   diagnostic byte-identical to VERIFICATION.md :28 (quoted above).
4. Forbidden-construct scan: `grep -n '/\*\|#\|->\|;\|!\|findall\|forall\|once(\|not(\|\\+\|assert\|retract\|call(' <artifact>` with `%`-comment lines excluded → **no matches**.
5. Authority hashes: fixture `a806be07…` (= cardalog.md:7-8); REVIEW-RUBRIC.md `cf881b7a…`,
   HARNESS.md `2bed4901…`, PHASE8 `454ed2ab…`, FC05 dispatch `192c3b9f…`, FC06 dispatch
   `be6e0bd4…` — the last four identical to the pilot-r2 dossier's pins (authorities unchanged
   since the accepted pilot reviews).
6. Precedent reads: CU-005/CU-040 `.clog` in full; CU-041/CU-201 `.clog` headers; pilot-r2
   CU-005 dossier verdict line; LD-D3/LD-D4 bodies extracted from the Phase 8 HTML.
7. License: `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` read (MIT);
   catalogue row CC-0006 read from `catalogue/tables/contract_catalogue.jsonl`.
8. W2 sibling header convention: CU-007/CU-008/CU-012/CU-018 `.clog` headers grepped — all
   `date: 2026-09-24`, `lane: w2-cu-XXXX-cardalog`, `reviewer: queued`.
9. CU-040 LIMITATIONS cardalog section read in full (accepted recording template).
10. Corpus untouched: `find <corpus-root> -newermt '2026-09-26 00:00'` → 0 files.
11. `git rev-parse HEAD` → `908fdbacc…`; `git branch --show-current` →
    `integration/corpus-idiomatic-translation-20260917` (not switched); no staging commands run.

### What I did NOT check

- No `dune build`, no `make` (forbidden by the ask); the route binary was pre-built and run
  directly. If the binary were stale, that would be a finding — I record that I did not
  verify the binary's freshness against sources; the diagnostic it emitted is the one the
  campaign baseline and VERIFICATION.md record for this exact surface, and the HARNESS.md
  baseline (recorded 2026-09-22 at the base commit) matches the same rejection class.
- I did not run any compiler on the Scalus source; the Start=0/Bid=1/End=2 tag assignment is
  grounded by reading (declaration order, the universal Plutus enum encoding), the accepted
  CU-040 precedent, and the lane's disclosed uncertainty #1 — not by execution.
- I did not read `src/cardalog/*` product sources; surface sanction was judged from the
  locked fixture, the Phase 8 authority, the style guide, and the canonical FC00-FC07
  examples (the authorities the rubric names).
- I did not audit the sibling-language artifacts (`.abas`/`.cabol`/`.karda`/`.pascard`)
  beyond their LIMITATIONS line-citation patterns, used only as completeness
  cross-references for §7.2.
- Campaign ledgers (`units.jsonl`, `coverage.jsonl`, `campaign.lock.json`,
  `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md`) were not consulted for the verdict
  and were never modified.

## 7. Non-blocking observations (considered; judged not findings)

**§7.1 — Header date vs companion dates.** Artifact :10 `date: 2026-09-24`; SOURCE.md :12 and
VERIFICATION.md :3 say 2026-09-26. All W2 sibling artifacts carry 2026-09-24 (§6 check 8), so
the header follows the wave-wide lane-authoring-date convention while the companions carry
the controller's assembly date. Field present, plausible, wave-consistent — not wrong header
data.

**§7.2 — None-branch reclaim outputs (:350-365) line citation.** The cardalog "End leg not
carried" bullet (LIMITATIONS :56) enumerates :273-284, :289-292, :294-315, :317-326,
:327-340, but not the None-branch seller-reclaim output checks at :350-365, which the
sibling sections of the same file do cite (adabasic :20 "no-bid NFT-reclaim outputs
(:350-365)"; cabol :40 "unsold reclaim output checks (:350-365)"). The checks are covered in
substance by the net-relation sentence ("seller-signed strictly-after Ends pass with outputs
unverified", header :84-86 / LIMITATIONS :58) and by the bullet's own general reason ("no
attested relations"). Rubric class 1 asks for a limitations entry; an entry exists and the
policy decision is traceable through it. Judged **recorded, not silent** — a line-citation
precision nit the controller may polish at integration, not a blocking gap.

**§7.3 — Disclosure locus of pending-route/supplemental forms.** The accepted cardalog
template (CU-005 LIMITATIONS :49; CU-040's "Pre-lock pending-route constructs used:" and
LD-D3 bullets) itemizes pre-lock relations and LD-D3 directives in LIMITATIONS.md. This unit
puts the same disclosures, with per-relation citations, in the artifact header
(tx_redeemer_constr :37-39; tx_validity_strict_after :62-64; LD-D3 directives :97-98; datum
module :88-95) plus the datum-module and general accepted-pending-route bullets in
LIMITATIONS :57, :60. CLG-12's "note that in LIMITATIONS.md when used" is satisfied in
substance (the note exists in the unit, prominently, in the artifact itself). No reader is
misled; the A6 evidence chain is complete. Judged a placement variance, not a finding.

**§7.4 — Comment-inclusive line ranges.** The header's mint enumeration cites :392-396 and
:398-402 where the require code is :393-396 and :399-402 (the leading comment lines are
included). Block citations including their comment lines are immaterial to fidelity.

## 8. Verdict

**ACCEPT.** Zero findings in all six rubric classes. **a6_confirmed: true**; the artifact may
be recorded **accepted-pending-route** (rubric §5: the rejected forms are sanctioned, and the
parse failure is reproduced and logged). Reviewer id for the controller's ledger:
`moonshot-kimi/k3` (W2 round 1, per the 2026-09-24 third substitution).
