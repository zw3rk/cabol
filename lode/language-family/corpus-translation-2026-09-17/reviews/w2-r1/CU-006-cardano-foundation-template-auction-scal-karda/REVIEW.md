# Senior review (W2 round 1) — CU-006-cardano-foundation-template-auction-scal × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The route rejects the artifact at the campaign base commit
(`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` and to the locked fixture's own baseline rejection), so the
controller-side recording is **accepted-pending-route** per rubric §5 and the
ask's verdict law. The artifact is a fail-closed (constant `0b`) spending
validator for the Cardano Foundation Scalus auction template whose entire
policy obligation set — Action redeemer dispatch, validity upper bound, all
output/value traversal, the minting endpoint, the one-shot validator parameter
— is inexpressible on the locked Karda surface; every leg is recorded with
source-line citations in the artifact's own comments and in `LIMITATIONS.md`,
each of which I re-verified against a full read of the pinned source. The
fail-closed reasoning (the two paths' time fences contradict, so any accepting
redeemer-blind policy admits a source-rejected spend) is logically sound and
mechanically checkable from the helper semantics in the pinned Scalus snapshot,
which I read. Four non-blocking observations (§8) are controller-owned; none
requires an artifact line change.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.karda` — 137 lines, sha256 `d08ba0f0960bdec9959c68505e8410bc54e34bbfa9b8f8fafeb800a5ed502e98` = the hash the ask names (my `shasum -a 256`, check 1). `git status --porcelain` on the unit directory is empty (check 17) — unmodified by me.
- **Corpus source of record (read in full, 863 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/fullstack/scalus/Auction.scala` — sha256 `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` = the expected value in the ask, in the artifact header (:6), in `SOURCE.md:9`, and in `units.jsonl` CU-006 `source_sha256` (checks 2/18). Read and hashed only; **no corpus code executed**.
- **Corroboration read (not the source of record):** pinned repo `LICENSE` (MIT, Cardano Foundation 2025 — verifies header :7 / `SOURCE.md:10` / `units.jsonl` license), and the corpus's pinned Scalus snapshot `scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:250-270` (`isEntirelyAfter`/`isEntirelyBefore` semantics — §4, claims H5/H6).
- **Companions audited, none credited as proof:** `SOURCE.md` (45 lines), `LIMITATIONS.md` (106 lines; karda section = :64-78), `VERIFICATION.md` (43 lines; karda section = :30-35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 9; cited regions 186–194, 405–450, 865–1004, 1258–1290 read this session); `REVIEW-RUBRIC.md` read in full. Precedent artifacts read: `CU-042-…-vesting-scal.karda` (W1 fail-closed scalus sibling: `vestingLogic` ends `0b` :92, `spendingValidator` :97, `exportValidator` :103), `CU-084-transaction-level-minting.karda` (no-export disposition where no combinator is sanctioned, :20-45), `CU-005-…-auction-aike.karda` (`imports:`PlutusV3`AuctionDatumV1;` :27 — the differently-shaped Aiken twin module), `CU-017`/`CU-040` karda (0b fail-closed presence, grep), W2 sibling headers `CU-007`/`CU-008`/`CU-012` karda (date/lane/reviewer conventions).
- **Campaign ledger read-only cross-checks:** `corpus-idiomatic/cardano-2026-08-29/units.jsonl` CU-006 row (`unit_id`, `source_sha256`, `license: MIT` — all match the header); base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` verified an existing commit (`git cat-file -t` → `commit`, check 11).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**. Date **2026-09-22** (ask-pinned reviewer date; executed this session on host date 2026-09-26). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. **W2 review round 1** (campaign plan T-21); review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so every claim in them was treated as an assertion to test, never as proof — §4 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-006-cardano-foundation-template-auction-scal-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged — ledgers were **read only**. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is, exactly as the ask names (staleness not audited, §7). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source is a **dual-purpose** `DataParameterizedValidator`
(`Auction.scala:104-467`): `spend` (:107-160) dispatches the `Action` redeemer
to `Bid`/`End` and refuses `Start` outright (:159-160); `mint` (:367-381)
dispatches `Start` to `handleMint` (:383-455) and every other redeemer to
`handleBurn` (:457-466). The artifact states the spending half via the only
sanctioned combinator, keeps the header purpose token `spending/minting` (:8)
so **no purpose is swapped** (A9), registers no minting entry (KRD-15(2)
recorded gap), and fails closed on spending. I traced every policy-bearing
element of the source to the artifact or to a limitations entry:

| Source element | Where recorded |
|---|---|
| Redeemer dispatch Bid/End/Start-refuse (:116-160) | inexpressible (no redeemer argument on the locked combinator) — artifact :35-38, LIMITATIONS :66 (KRD-15(4)) |
| Indexed `input.outRef === txOutRef` self-check (:120, :145) | combinator owns spent-input identification — artifact :30-33; grounded in authority :934-935 (`cast[SpendingScript;…]` checks tag 1, arity 2, the ignored output reference) |
| Script-credential + required inline-datum input decode (:122-130, :147-154) | combinator owns required-Just datum decode — artifact :32-35; authority :920-921, 934-936 |
| Bid fence `isEntirelyBefore(auctionEndTime)` (:175-178) | unspellable (needs finite upper bound) — artifact :47-50, LIMITATIONS :68 |
| Bidder signature (:181-184), bidder ≠ seller (:187-190), raise (:193-196) | redeemer-carried bidder/amount unspellable — artifact :55-56, :113-115, LIMITATIONS :72 |
| Continuing output: address pin, new-datum equality, NFT preserved ×1, lovelace ≥ bid (:199-234) | output/value traversal inexpressible — artifact :56-58, :115-118, LIMITATIONS :71 (KRD-15(5)) |
| Previous-bidder exact refund (:237-252) incl. `refundOutputIdx ≥ 0` | same two gaps — artifact :57-58, LIMITATIONS :71-72 |
| End fence `isEntirelyAfter(auctionEndTime)` (:268-271) | spellable as strict `>` over the lower bound but unenforced (fences contradict) — artifact :40-54, LIMITATIONS :69 |
| One-auction-NFT-spent fold (:273-284) | inexpressible — artifact :58-59, LIMITATIONS :71 |
| Winner output address/no-bundling/itemId (:294-315) | inexpressible — artifact :59, :119-121, LIMITATIONS :71 |
| Seller payout ≥ highestBid + scriptHash-tagged output datum (:317-340) | inexpressible — artifact :59-60, :121-122, LIMITATIONS :71 |
| No-bid reclaim: seller signature (:345-348), seller output NFT (:350-365) | signature spellable-but-unenforced (its guarded payout checks are output traversal); output checks inexpressible — artifact :52-54, :60, LIMITATIONS :70-71 |
| Mint `Start`: one-shot spend (:393-396), seller sign (:399-402), exactly one token `itemId` qty 1 (:405-414), end in future (:417-420), `startingBid > 0` (:423-426), exactly one script output with NFT + exact initial inline datum (:429-455); burn all-negative (:457-466) | no minting combinator sanctioned (KRD-15(2)); obligations kept in prose — artifact :68-80, LIMITATIONS :73 |
| One-shot `TxOutRef` validator parameter (:105-114, consumed only mint-side :393-396) | no locked parameter construct; KRD-19 datum relocation declined (would reshape the source's `Datum` for a mint-side-only consumer); recorded as gap, not left an unresolved symbol — artifact :82-90, LIMITATIONS :74 |
| `Datum` field `highestBidder: Option[PubKeyHash]` (:34-41) | no single-tag `constrType` spelling; module owns the field; policy reads no datum field — artifact :92-106, LIMITATIONS :75 |
| Off-chain `AuctionFactory`/`AuctionInstance` tx builders (:509-863) | host driver code, not translated (A7) — artifact :14-18, LIMITATIONS :76 |

The fail-closed posture itself is the correct KRD-17 rung for this source: the
combinator passes no redeemer (authority :916-928 — `userFunc[ctx`tx;typedDatum]`,
two arguments), so one body serves both spending paths; the Bid fence requires
the validity range entirely **before** `auctionEndTime` while the End fence
requires it entirely **after** (verified strict/contradictory against
`Contexts.scala:253-270`, §4 H5/H6), so at most one fence can hold for any
transaction and an accepting redeemer-blind policy would necessarily admit
spends the source rejects under the other redeemer — with none of that path's
state checks verified. Both spellable-in-isolation legs (End fence, seller
signature) are disclosed as deliberately unenforced with the reason. The net
acceptance relation — "strictly stronger: rejects every transaction; accepts
nothing the source accepts and nothing it rejects" (artifact :64-66,
LIMITATIONS :67) — is **true by construction** from the constant `0b` body plus
the authority's adapter semantics ("`0b` rejects", authority :939-941) and
satisfies the KRD-17 requirement that the net relation be stated in place.
Policy-bearing literals (qty 1 NFTs, `startingBid > 0`, tag-0 datum
constructor, field order seller/highestBidder/highestBid/auctionEndTime/itemId)
all appear in the recorded obligations (artifact :73-80, :95-97).

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Every non-comment form in the artifact is sanction-traced:

- `imports:`PlutusV3`AuctionStateV1;` (:108) — fixture :2 form (symbol-vector import list), KRD-03(1).
- `auctionLogic:{[tx;datum] … 0b };` (:111-126) — fixture :3-7 lambda form; `0b` is a sanctioned Boolean atom (KRD-07/KRD-12, authority :939-941); the constant-reject lambda is the KRD-17(b) posture the style guide explicitly permits ("reject-all as a policy lambda that never admits"), with the accepted W1 sibling CU-042 carrying the identical shape (`0b` :92 + export :103).
- `compiledValidator:PlutusV3.spendingValidator[AuctionStateV1.Datum;auctionLogic];` (:130-133) — fixture :10-13 combinator form; module-qualified datum type per KRD-14 (fixture :11 `VestingDatumV1.VestingDatum`).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:136) — fixture :16, KRD-05.
- Comments: every comment line begins `/` at line start or after whitespace (q slash-comment rules, KRD-02, authority :437-438, :983-987); in-lambda comment block :112-124 is whitespace-indented. No percent comments, no pre-lock `plutus: v3`/`on Tag:` forms, no dossier-only algebra, no glyph/Unicode syntax, no invented constructs (KRD-13), no pseudo-imports, no embedded UPLC (A7).

Judged by **sanction, not route acceptance** (rubric §5): at the base commit
the route speaks the pre-lock surface and rejects the locked fixture itself
(check 10), so the artifact's nonzero exit is evidence, not a defect. The
frozen extension list (authority :1266-1273: `module`, `imports:`, namespace
resolution, `constrType`, `cast`, `spendingValidator`, `exportValidator`)
confirms KRD-15(2) — no minting combinator exists to register, so the absent
minting entry is the sanctioned disposition (CU-084/CU-201 precedent, verified
CU-084 :20-45 this session), not a missing form.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS**

The artifact models the locked fixture's four-part skeleton exactly (comment →
`imports:` → named policy lambda → combinator → explicit export — KRD-01,
KRD-03), cites its layer in the header prose, uses lowerCamelCase bindings
(`auctionLogic`, `compiledValidator` — KRD-11), a CamelCase versioned datum
module name (`AuctionStateV1`, the `VestingDatumV1`/`EscrowDatumV1` pattern),
and keeps entry selection explicit and name-blind (KRD-05). The extensive
mapping prose is the accepted campaign register for fail-closed artifacts
(CU-042/CU-084 read this session carry the same density). No non-idiomatic
construct to rewrite; no rule id to cite against it.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS**

Every testable claim in `SOURCE.md`/`LIMITATIONS.md`/the artifact header that I
could check checked out:

- **H1 (provenance):** header :3-6 repo/pin/path/sha = the ask's values = `units.jsonl` CU-006 = my own `shasum -a 256` of the pinned file (checks 1/2/18).
- **H2 (license MIT):** pinned repo `LICENSE` reads "MIT License … Copyright (c) 2025 Cardano Foundation" (check 14); matches header :7, `SOURCE.md:10`, `units.jsonl`.
- **H3 (subject/purpose shape):** `SOURCE.md:38` — `AuctionValidator` at :104-467 with spend dispatch Bid/End + Start-refused and mint dispatch Start/burn: verified line-for-line (`Auction.scala:104`, :107-160, :159-160, :367-381). Header :8 `spending/minting` matches; only the spending half is stated, no purpose swap.
- **H4 (combinator owns outRef identification + required-Just datum; passes no redeemer):** authority :905-941 (`spendingValidatorApply`: ctx cast, SpendingScript tag-1/arity-2 cast, `unwrapJust` datum, `userFunc[ctx`tx;typedDatum]` — two arguments, no redeemer) — supports artifact :30-38.
- **H5 (`isEntirelyAfter` strict, excludes equality):** `Contexts.scala:253-259` — finite lower bound, `time < fromTime` (inclusive) / `time <= fromTime` (exclusive); under the karda checked view (closed t→t, open t→t+1 ms, authority :978-981) both arms reduce to `F > time`. Artifact :50-52's "strict `>` … the helper's own semantics exclude equality" is exact. Corroborated by the source's own off-chain driver `validFrom(auctionEndTime + 1000)` (`Auction.scala:810`).
- **H6 (`isEntirelyBefore` needs the finite upper bound):** `Contexts.scala:264-270` — matches on `self.to.boundType`, requiring `Finite(toTime)`; no upper-bound checked view is documented on the locked surface (authority :978-982 documents only `tx[`validity;`from]`; KRD-06 "don't guess keys"; KRD-15(6)). Artifact :47-50 is exact.
- **H7 (fail-closed precedents):** CU-017/CU-040/CU-042 karda artifacts all exist and carry `0b` bodies (grep, check 12); CU-042 verified structurally (0b + combinator + export). CU-084 no-export disposition verified (:20-45). CU-005's distinct `AuctionDatumV1` module verified (:27) — supports the `AuctionStateV1` naming rationale (LIMITATIONS :78).
- **H8 (fence contradiction ⇒ source rejects every tx under ≥1 redeemer):** for any validity range and one `auctionEndTime`, `isEntirelyBefore` (needs upper < t) and `isEntirelyAfter` (needs lower > t) cannot both hold; Start is unconditionally refused on spend (:159-160). The artifact's :40-47 deduction is sound.
- **H9 (VERIFICATION.md data):** karda section (:32-35) records command `dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`), exit 1, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` — I reproduced exit 1 and the byte-identical diagnostic running the named binary directly (check 10a). The lane's own note that it did not run the route (LIMITATIONS :78) is consistent with VERIFICATION.md being the controller-run W2 authoring gate (its :3 dates it 2026-09-26).
- **H10 (no overstated fidelity):** nothing in the artifact or companions claims partial enforcement; the net-relation sentence is present in both artifact (:64-66) and LIMITATIONS (:67) and is true.

No fabricated verification data, no missing-limitations silence with acceptance
impact, no overstated claim found.

## 5. Class 5 — License / provenance (blocking, A1/A8): **PASS**

Header block (:1-12) carries all A1 fields: unit-id, corpus-row (CC-0006),
source-repo, source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
source-path, source-sha256 (verified), license MIT (verified against the pinned
repo `LICENSE`), purpose, base-commit `2c2700dcc…c36f` (ask's value; verified
an existing commit, check 11), date `2026-09-24`, lane `w2-cu-0006-karda`,
reviewer `queued`. The reviewer field is correct for a first review round
(KRD-19(1): lanes write `queued`, never self-fill; this is the artifact's first
senior review). Lane id follows the W2 unit-based convention, byte-identical in
shape to verified siblings (`w2-cu-0007-karda`, `w2-cu-0008-karda`,
`w2-cu-0012-karda`, check 16). MIT is not a copyleft flag; A8 needs no recorded
user decision.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

- `VERIFICATION.md:30-35` records the mechanical gate for karda: command,
  channel (`_build/install/default/bin/karda`), exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic line.
- **Reproduced by me this session** (check 10a), run from
  `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.karda`
  → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `EXIT=1`. Byte-identical to `VERIFICATION.md:35`.
- **Baseline reproduced** (check 10b): the same binary rejects the locked
  fixture `test/family/locked_fc01/family_vesting_claim.karda` with the
  byte-identical diagnostic and exit 1 — the failure stems from the locked
  surface's first character, exactly the `parse-rejected-route-prelock` state
  the style guide's verification note describes.
- **A6 determination:** (a) every locked-surface form the artifact uses is
  authority-sanctioned (§2's per-form trace), and (b) the parse failure is
  reproduced and logged. Both hold ⇒ **a6_confirmed = true**;
  accepted-pending-route is the applicable recording (verdict law).

## 7. What I did NOT check

- **`dune exec` route** (would build; `dune build`/`make` are forbidden to me).
  The pre-existing installed binary was used exactly as the ask names; its
  staleness relative to `src/karda/` was **not audited** (no rebuild permitted
  to compare). Its diagnostic matched both `VERIFICATION.md` and the
  locked-fixture baseline byte-for-byte.
- **Scalus compiler behaviour** (`derives Data.FromData/ToData` ⇒ Constr 0,
  positional fields, Option = Constr 0/1): grounded by reading the source's
  derive clauses (`Auction.scala:40-41`, :57) and the sibling lanes' consistent
  treatment; not executed (corpus code is never executed; no builds).
- **`AuctionStateV1` module resolution:** the module is a campaign datum-module
  stand-in, named-but-unresolvable at the base commit (same posture as every
  locked-surface campaign artifact — the route rejects the surface wholesale).
  The policy reads no datum field, so the module's unchecked shape is not
  load-bearing for this artifact.
- **Sibling artifacts** (`.abas`/`.cabol`/`.clog`/`.pascard`) — outside this
  ask's scope; their LIMITATIONS sections were read only as unit context.
- **Campaign ledger consistency beyond reads named above** (coverage row,
  catalogue-map): not audited; controller-owned.
- **`units.jsonl` fields beyond `unit_id`/`source_sha256`/`license`** (e.g.
  wave tags): not audited.

## 8. Non-blocking observations (controller-owned; no artifact line change required)

1. **Granularity nit:** the End path's winner ≠ seller check
   (`Auction.scala:289-292` — the source's own comment calls it "defense in
   depth", already implied by handleBid's bidder ≠ seller) has no per-line
   entry in the karda LIMITATIONS section, unlike the sibling languages'
   sections (:19, :56, :90). It is covered categorically — the
   `highestBidder` Option field it reads is recorded unspellable (:75), and
   the fail-closed entries (:66-67) record that nothing is enforced — so the
   acceptance-relation statement is unaffected. The controller may add one
   line for cross-language symmetry at the next touch; not a fidelity break.
2. **Date convention:** header `date: 2026-09-24` (lane authoring) vs
   `SOURCE.md:12` `Translation date: 2026-09-26` (controller assembly);
   uniform across the W2 siblings checked (CU-007/CU-008/CU-012). Convention,
   not a defect.
3. **Blueprint metadata license:** the source's `Blueprint` block declares
   `license = Some("Apache-2.0")` (`Auction.scala:489`) — the compiled
   contract's self-description, not the source-file license. The campaign
   correctly records the repo license (MIT, verified). No action.
4. **Scalus helper pinning:** KRD-16 pins vodka/opshin helpers only; the
   Scalus `isEntirelyAfter`→strict-`>` mapping rests on the pinned corpus
   snapshot read (`Contexts.scala:253-270`, hash `1ed25168…c40db2`) and the
   source's own off-chain driver. If a future wave pins Scalus helpers in
   KRD-16, this artifact's recorded mapping already matches it.

---

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256 <artifact>` → `d08ba0f0…502e98` = ask's value. **Pass.**
2. `shasum -a 256 <corpus Auction.scala>` → `425d6cfc…075f0bc` = ask's expected value. **Pass.**
3. Read in full: artifact (137 lines); corpus source (863 lines); `SOURCE.md`; `LIMITATIONS.md`; `VERIFICATION.md`; `REVIEW-RUBRIC.md`; `sections/karda.md`; locked fixture; `units.jsonl` CU-006 row (via python3 json parse). **Pass.**
4. `ls` unit directory — artifact + 4 sibling artifacts + 3 companions present. **Pass.**
5. `grep -n -i "karda" PHASE8-DESIGN-ACTIONS.html` + targeted reads (:186-194 region, :405-450, :865-1004, :1258-1290). **Pass.**
6. Read locked fixture `test/family/locked_fc01/family_vesting_claim.karda` in full. **Pass.**
7. `shasum -a 256 PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` = `sections/karda.md:8` claim. **Pass.**
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…0b6153` = `sections/karda.md:5` claim. **Pass.**
9. (folded into 7) Phase 8 hash verified.
10. a) `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (byte-identical to `VERIFICATION.md:35`). b) same binary on the locked fixture → exit 1, identical diagnostic (route baseline). **Pass.**
11. `git cat-file -t 2c2700dcc…c36f` → `commit`; `git log -1` shows it (2026-09-18). **Pass.**
12. Precedent greps/reads: `grep -l "0b"` on CU-017/CU-040/CU-042 karda (all match); structural grep on CU-042 (`vestingLogic` :76, `0b` :92, `spendingValidator` :97, `exportValidator` :103); CU-084 :20-45 read; CU-005 :27 read. **Pass.**
13. `grep -rn "def isEntirelyBefore|def isEntirelyAfter"` in the pinned scalus snapshot → `v1/Contexts.scala:253,264`; read :235-279. **Pass.**
14. `head -3` pinned repo `LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation". **Pass.**
15. `grep "CC-0006"` corpus catalogue tables → row exists (Scalus auction, Spending category). **Pass.**
16. Sibling header greps: CU-007/CU-008/CU-012 karda — `date: 2026-09-24`, `lane: w2-cu-NNNN-karda`, `reviewer: queued`, `purpose: spending/minting`. **Pass.**
17. `git status --porcelain <unit dir>` → empty (unmodified). **Pass.**
18. `units.jsonl` CU-006 row: `source_sha256` and `license: MIT` match the header. **Pass.**
