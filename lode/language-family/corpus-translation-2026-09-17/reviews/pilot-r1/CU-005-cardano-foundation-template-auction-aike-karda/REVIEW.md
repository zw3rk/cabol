# Senior review (pilot round 1) — CU-005-cardano-foundation-template-auction-aike × karda

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking finding, and it is
documentation-only: a source branch (`else(_) { fail }`, `auction.ak:243-247`) has no
trace in the artifact and **no entry in the karda section of `LIMITATIONS.md`**
(rubric class 1: "missing … without a limitations entry → `REVISE`"). The artifact
itself is clean in all six classes — surface legality, idiomaticity, honesty,
license/provenance and parse evidence all PASS, and every locked-surface form it uses
is authority-sanctioned with the route rejection reproduced and logged (A6 (a) and (b)
both hold). **The correction must not touch the artifact**: it stays byte-identical at
sha256 `aa392aa9b275d59bfec2a8312f533f44e9973e74af6204a5bc0563575e620908`.

Because the rubric's ACCEPT bar is "zero findings in all six classes" (§2), I cannot
return ACCEPT with F-1 open. For the controller's calibration: F-1 is the same class of
omission the prior smoke review logged as **minor** (`review-log.jsonl`
`smoke-cu041-qwen38-2026-09-22` F-2, "recommended LIMITATIONS entry for vesting.ak
else(_) fail mapping"), and it was implemented there — so the campaign's own bar expects
the entry. If the controller judges F-1 minor and prefers to absorb it as a
controller-side LIMITATIONS edit, the artifact is otherwise ACCEPT-quality and
`a6_confirmed: true` supports `accepted-pending-route` once the bullet lands. That is the
controller's call, not mine; my verdict under the rubric as written is REVISE.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.karda` — 47 lines / 2190 bytes (`wc -lc`), sha256 `aa392aa9b275d59bfec2a8312f533f44e9973e74af6204a5bc0563575e620908` = the hash the ask names (my `shasum -a 256`, §8 check 4). Landed in commit `be17e1b92`; `git status --porcelain` on the unit directory is empty (clean, §8 check 1).
- **Corpus source of record (read in full, 406 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak` — sha256 `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` = the expected value in the ask, in the artifact header (line 6), in `SOURCE.md:9`, and in the campaign registry row (§8 checks 2, 10, 13). Read and hashed only; **no corpus code executed** (I-5).
- **Companions audited, none credited as proof:** `SOURCE.md` (44 lines), `LIMITATIONS.md` (89 lines; karda section = lines 57-71), `VERIFICATION.md` (43 lines; karda section = lines 30-35) — all read in full this session.
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-15 + verification note, 252 lines), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, §8 check 5), FC00–FC07 karda examples (FC01 `claim.karda`, FC05 `port.karda`, FC06 `port.karda`/`refund.karda` read in full), Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, §8 check 9), `REVIEW-RUBRIC.md`, `HARNESS.md`, `WORK-ORDER-TEMPLATE.md` §6-§8, plan §2.3 interlocks.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Date 2026-09-22 (dossier written across the 2026-09-22/23 boundary). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, re-read this session from `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit` (= artifact header line 9).
- Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §5 lists each testable claim and what I ran against it.
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-005-cardano-foundation-template-auction-aike-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or staged — those were read only. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified (`git status --porcelain` on the unit dir: empty). **No `dune build`, no `make`.** Corpus read + hashed, never executed. One ephemeral capture outside the repo: `/tmp/sg_karda.txt` (STYLE-GUIDE karda extract for the diff in §8 check 21).

---

## 1. Class 1 — Fidelity: **PASS on the artifact, one blocking documentation gap (F-1)**

The source is a dual-purpose Aiken validator: `mint(_redeemer, policy_id, transaction)`
= START (`auction.ak:43-83`) and `spend(input_datum, redeemer, spent_output_ref,
transaction)` = BID / WITHDRAW / END (`auction.ak:85-241`), plus `else(_) { fail }`
(`auction.ak:245-247`). The artifact translates the spending settlement path only.

**Purpose was not swapped (A9 ✓).** Header line 8 reads `purpose: spending/minting`,
which states both source purposes; `LIMITATIONS.md:59` records "header purpose preserves
spending/minting", and the registry row's own reason field says "on-chain
spending+minting" (§8 check 10). The dual-purpose→expressible-purpose reduction is
recorded, which is exactly what the ask allows.

**What the artifact expresses is faithful, not invented.** Two guards, both traceable:

| artifact | source | judgement |
|---|---|---|
| `:33` `require["auction not expired";tx[`validity;`from]>datum`expiration];` | `valid_after(validity_range, expiration)` in **both** END sub-branches (`auction.ak:210`, `:231`), whose own comment states "`valid_after(range, point) <=> range.lower_bound > point` … forced to be valid only AFTER expiration" (`auction.ak:208-209`) | faithful, including **strictness** — see §1.1 |
| `:34` `require["seller must sign settlement";(datum`seller) in tx`signatories];` | `key_signed(extra_signatories, seller)` (`auction.ak:214`, no-bid reclaim branch) | faithful for that branch; unconditional application is a **recorded** narrowing — see §1.2 |

Both datum fields used (`seller`, `expiration`) are real `AuctionDatum` fields
(`auction.ak:22`, `:27`); no invented field, no invented literal, no hardcoded deadline
(the artifact comment `:29-31` states the deadline is read from the datum, matching the
KRD-09 canonical idiom).

### 1.1 The strict `>` is the *more* faithful mapping, and it is sanctioned

The locked fixture attests only `>=` (`family_vesting_claim.karda:5`). KRD-09 nonetheless
sanctions keeping the source's direction: "for a refunded-after deadline keep the source's
comparison direction (`>` strictly after: `ctx`tx`validity`from > d`deadline` in
`examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:19`)" — I verified that
citation is accurate (`FC06-htlc-hashlock/karda/port.karda:19` reads exactly
`unlocked: ctx`tx`validity`from > d`deadline`, §8 check 18). KRD-15's sanctioned list also
includes "comparisons" generally. So `>` is a sanctioned locked-surface form here, chosen
because the source's rule is strict. Not a finding — a strength.

The lane also disclosed the residual off-by-one rather than hiding it
(`LIMITATIONS.md:71`: "for an open lower bound `t` the locked view's documented `t+1`
normalization accepts `t==expiration` where the source's raw-bound `>` rejects; closed
bounds match exactly"). I checked that disclosure against the authority: `tx[`validity;`from]`
"returns the effective finite lower bound: closed `t` becomes `t`, open `t` becomes `t + 1`
millisecond, and an infinite or malformed bound rejects when accessed" (Phase 8, extracted
at §8 check 9). The disclosure is **accurate**. What I could *not* check is Aiken/vodka's
own treatment of an `Open` bound inside `valid_after`, because the helper is not vendored
(§7, not-checked item 1).

### 1.2 Ruling the lane asked for: **keep** the unconditional seller-signature guard

`LIMITATIONS.md:71` invites a ruling ("Reviewer may prefer dropping the seller-signature
guard … kept as the spend handler's only expressible authorization"). **Ruling: keep it —
do not drop it in the revise round.** Reasoning from the source: the with-bids settlement
branch requires *no* signature at all (`auction.ak:216-238` — its `and{…}` list is
`valid_after`, `check_no_continuing`, `check_asset_count`, `check_item_to_winner`,
`check_seller_count`, `check_seller_payment`), so settlement there is permissionless.
Under the locked surface neither the traversal guards nor the redeemer dispatch exist
(KRD-15 items 4 and 5), so dropping the signature would leave a policy of "any spend
strictly after expiration" — a **fail-open drain** of the NFT plus the highest bid by
anyone. Keeping it is fail-closed and carries a real source requirement
(`auction.ak:214`). The cost is genuine and already recorded (`LIMITATIONS.md:61`, `:69`):
the artifact rejects source-valid seller-unsigned with-bids settlements, i.e. it hands the
seller a post-expiration veto over a won auction (a liveness/griefing hazard the source
does not have). That consequence is worth stating explicitly in the bullet — see
correction C-2 (advisory).

### 1.3 F-1 (blocking, class 1) — `else(_) { fail }` has no karda limitations entry

- **Source:** `auction.ak:243-247`, with its own rationale comment: "Reject any other
  purpose (e.g. stake withdrawals) to prevent the script hash from authorising unintended
  actions."
- **Artifact:** no counterpart. Structurally the locked surface discharges it — purpose is
  fixed at the `spendingValidator` call site and exactly one entry is registered
  (`:41-44`, `:47`; KRD-03/KRD-05; Phase 8: "The imported combinator states Spending
  purpose at the call site", "`exportValidator` selects that value as the UPLC entry. No
  entry is selected from the spelling `compiledValidator`"). So no policy is actually lost.
- **The gap is the record, not the code.** `LIMITATIONS.md` karda section (lines 57-71)
  never mentions `else(_)` or other-purpose rejection. I grepped the whole file:
  `awk '/^## /{s=$2} /else\(_\)/{print s": line "NR}'` returns **only** `pascard: line 87`
  (§8 check 19) — i.e. the same unit's pascard section records it
  ("`auction.ak:245-247` is only implicit here: a single-purpose spending program never
  runs at other purposes on this surface"), and the same unit's cabol provenance note
  records it (`SOURCE.md:24`). The campaign's precedent is the same: CU-041's
  `LIMITATIONS.md` carries such entries in its adabasic (`:11`) and pascard (`:52`)
  sections, added after the prior review recommended exactly this (review-log F-2).
- **Why blocking:** rubric class 1 names "any … **branch** … in the source that is missing
  … without a limitations entry → `REVISE`", and class 4/A2 forbids silent
  simplification. This branch is missing and unrecorded for karda.
- **Why it is not a honesty (class 4) finding → not REJECT:** the artifact header does
  *not* claim this clause is recorded. Its claim (`:24-26`) enumerates three specific
  categories — "The mint purpose, the redeemer dispatch, and the output- and value-
  traversal guards (continuing output, refunds, asset movement)" — and each of those *is*
  recorded (`LIMITATIONS.md:59`, `:60`, `:63`, `:64`). No overstatement, no fabrication.
- **Exact correction (C-1):** add one bullet to the **karda** section of
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/LIMITATIONS.md`
  (lane-owned file per `WORK-ORDER-TEMPLATE.md:79`, §6), of this substance:
  *"Source `else(_) { fail }` rejection of every other script purpose
  (`auction.ak:243-247`) has no artifact counterpart: the locked surface fixes purpose at
  the `spendingValidator` call site (KRD-03) and registers exactly one entry via
  `exportValidator` (KRD-05), so a non-spending invocation cannot reach this program; no
  other-purpose policy is expressible or needed."* **Change nothing else; the artifact
  must remain byte-identical** (sha256 `aa392aa9…0908`), so no re-parse is required.

### 1.4 A-1 (advisory, class 1) — three BID guards are covered only blanket-wise

`LIMITATIONS.md:62` opens "BID guards untranslated:" and then names five
(`valid_before`; `new_bid > highest_bid`; new-bidder signature; seller/asset/expiration
unchanged). Three further BID guards are not named anywhere in the karda section:

1. exactly one continuing output — `auction.ak:115-121` (`list.length(continuing_outputs) == 1`);
2. auction asset present in the input **and** the continuing output value — `auction.ak:131-141`, `:166-167`;
3. lovelace non-decreasing — `auction.ak:172` (`lovelace_of(out_value) >= lovelace_of(input_value)`).

They are covered in substance by the blanket "BID guards untranslated" plus `:63`'s named
gap ("outputs/policies/lovelace_of traversal has no locked-surface form (KRD-15 item 5)"),
which is why I score this advisory and not blocking. For parity with the pascard section's
granularity (`LIMITATIONS.md:76-79` enumerates each BID guard with its `auction.ak` line),
correction C-2 (advisory) recommends naming the three in the same revise round.

### 1.5 Full fidelity trace (every policy-bearing source element)

| source (`auction.ak`) | element | artifact / record | status |
|---|---|---|---|
| 21-30 | `AuctionDatum` six fields | type imported as `AuctionDatumV1.AuctionDatum` (`:27`, `:42`); fields `seller`, `expiration` read (`:33`, `:34`) | recorded — module absent (`LIMITATIONS.md:66`), KRD-14 forbids inline declaration |
| 32-36 | `Action` = BID/WITHDRAW/END | no dispatch | recorded `:60` (KRD-15 item 4) |
| 43-83 | whole `mint` arm (one script output `:53`; `InlineDatum` `:57`; seller signed `:74`; `highest_bidder == ""` `:75`; `highest_bid >= 0` `:76`; `valid_before` `:80`; asset present `:67-71`,`:81`) | not translated | recorded `:59` (arm + five named guards); sentinel covered by `:65`; no minting combinator exists (KRD-15 item 2, Phase 8 frozen list) |
| 85-90, 94 | `spend` signature; `find_input(inputs, spent_output_ref)` → `input_value`, `script_address` | combinator owns the boundary (`:38-40`) | adequate — Phase 8: the adapter's `cast[SpendingScript;...]` "checks tag 1, exact arity 2, and **the ignored output reference**", so the input lookup is structurally unavailable; every consumer of `input_value`/`script_address` is recorded at `:62-64` |
| 98 | `expect Some(datum_data) = input_datum` | combinator's required-Just datum | faithful + stated in artifact `:38-40`; KRD-15 item 3 |
| 115-121 | exactly one continuing output | — | **A-1 item 1** (blanket-covered) |
| 126-129 | new datum extraction from continuing output | — | recorded `:62` |
| 131-141, 166-167 | asset present in input and output value | — | **A-1 item 2** (blanket-covered by `:63`) |
| 145-157 | conditional refund of previous bidder (exact lovelace equality) | — | recorded `:64` |
| 160 | `valid_before(range, expiration)` on BID | — | recorded `:62` (no upper-bound view; only `tx[`validity;`from]` documented) |
| 161-165, 169 | `new_bid > highest_bid`; `key_signed(new_highest)`; seller/asset_policy/asset_name/expiration invariance | — | recorded `:62` |
| 172 | lovelace non-decreasing | — | **A-1 item 3** (blanket-covered by `:63`) |
| 179 | `WITHDRAW -> fail` | — | recorded `:69` |
| 185-201 | END: `outputs_with_asset` filter, `addresses_mapped`, `item_out`, `check_no_continuing`, `check_asset_count` | — | recorded `:63` |
| 203 | no-bid sentinel test `highest_bidder == ""` | — | recorded `:65` (KRD-12 open literal decision, KRD-15 item 1) |
| 204-205 | item to seller (no-bid) | — | recorded `:63` |
| **210, 231** | **`valid_after(range, expiration)` (both END branches)** | **`:33`** | **translated, strictness preserved (§1.1)** |
| **214** | **`key_signed(extra_signatories, seller)` (no-bid branch)** | **`:34`** | **translated; unconditional application recorded `:61`, ruled on §1.2** |
| 216-238 | with-bid branch: item to winner, seller output count ≥ 1, seller payment ≥ `highest_bid`, no signature required | — | recorded `:63` (traversal) + `:61` (signature narrowing) + `:69` (net effect) |
| **243-247** | **`else(_) { fail }`** | **—** | **F-1 — no karda entry (blocking)** |
| 253-406 | three in-source Aiken tests | — | recorded `:68` (host-side test code, no locked karda test form) |
| 1-13 | non-vendored `cocktail/vodka_*`, `mocktail/*` imports | semantics read inline | recorded `:67` — **verified true**: `find` over the whole corpus for `*vodka*`/`*cocktail*`/`*mocktail*` returns nothing; `auction/onchain/aiken/aiken.toml` and `aiken.lock` declare `sidan-lab/vodka 0.1.23` as a github dep (§8 check 14). Registry notes corroborate ("Uses sidan-lab/vodka helpers (declared dep, not vendored)") |

Net fidelity judgement: no policy-bearing literal, operator or comparison is altered or
inverted; every inexpressible guard is recorded except the one branch in F-1 (and the
granularity item A-1). The artifact's net effect is honestly summarised at
`LIMITATIONS.md:69` (accepts post-expiration spends that violate END's traversal guards;
rejects seller-unsigned with-bids settlements the source accepts) — I verified both halves
against `auction.ak:184-238`.

---

## 2. Class 2 — Surface legality: **PASS** (A3 by sanction, A7 clean; A6 (a) holds)

Route behaviour is not the legality test (ask; HARNESS.md §Surface-baseline caveat), so I
judged every form against sanction. Form-by-form:

| artifact | form | sanction |
|---|---|---|
| `:1-12` | `/`-prefixed comment lines | KRD-02; Phase 8 "A slash starts a comment at the beginning of a line or after whitespace"; "Karda applies q slash-comment rules and does not treat percent as a comment". `grep -c '%'` → **0** (§8 check 16) |
| `:27` | `imports:`PlutusV3`AuctionDatumV1;` | KRD-03(1)/KRD-14; byte-identical shape to fixture `:2`; `imports:` is in the Phase 8 frozen extension list ("Freeze `module`, top-level `imports:`, namespace resolution, `constrType`, `cast`, `spendingValidator`, and `exportValidator` contracts") |
| `:32-36` | `settleLogic:{[tx;datum] … 1b };` | KRD-03(2)/KRD-04; fixture `:3-7` shape; Phase 8: `spendingValidator` "takes a statically resolved datum type and a function of type `[TxInfo; T] -> Bool`" |
| `:33` | `tx[`validity;`from]` index-at-depth | KRD-06/KRD-09; fixture `:5`; Phase 8 "`tx[`validity;`from]` is a documented checked view, not raw V3 field 7" |
| `:33` | `datum`expiration` bracketless single key, right of infix | KRD-06; Phase 8 "A single key can omit brackets, as in `datum`beneficiary`"; same position as fixture `:5` |
| `:33` | `>` comparison of two PosixTime projections | KRD-09 (keep source direction) + KRD-15 ("comparisons"); FC06 `port.karda:19` attestation verified; same-unit rule respected (no cross-unit comparison, KRD-09 DON'T) |
| `:34` | `(datum`seller) in tx`signatories` | KRD-06/KRD-10; fixture `:4` verbatim modulo field name; parentheses required left of an infix operator (Phase 8: "parentheses disambiguate a bracketless lookup on the left of an infix operator") |
| `:33`,`:34` | `require["msg";cond];` scalars, distinct messages | KRD-07; Phase 8 "`require` accepts one scalar Boolean, aborts on false, preserves statement order"; no vector handed to `require` (KRD-08 n/a — no masks in this policy) |
| `:35` | `1b` terminator | KRD-07/KRD-12; fixture `:6`; Phase 8 "`0b` rejects and `1b` becomes the required V3 Unit success"; policy result is Boolean, not a vector |
| `:41-44` | `PlutusV3.spendingValidator[AuctionDatumV1.AuctionDatum; settleLogic]` | KRD-03(3)/KRD-14; fixture `:10-13` shape incl. the qualified datum reference; frozen extension list |
| `:47` | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | KRD-05; **byte-identical** to fixture `:16`; Phase 8 "explicit entry selection without a schema dictionary or name inference" |

**No unsanctioned construct appears.** Specifically absent (each checked by reading plus
the marker grep at §8 check 16): no `on Tag:` / `other: reject` dispatch (KRD-15 item 4 —
the pre-lock idiom in `FC05-vault-claim-cancel/karda/port.karda:13-27`, correctly not
copied); no traversal views `outputs`/`where`/`credential'`/`lovelace'`/`int'`/`sha256'`
(KRD-15 item 5); no mint/redeemer inspection `tx`mint``/`script_info`current_policy``
(KRD-15 item 6); no dossier algebra `select`/`join`/`align`/`lookup`/`covers`/`0v`
(KRD-13); no glyph/Unicode syntax; no 28-byte identity literal (KRD-12 open decision);
no `require_always_accept[…]` (KRD-15 item 8); no pre-lock `plutus: v3` / `ctx:
ScriptContext` preamble and no percent-comment header (KRD-01 — one layer only, and the
chosen layer is cited in the header prose at `:18`, "The locked Karda surface admits one
spending entry…", matching the convention in the already-accepted CU-041 karda artifact
`:15`, "translated onto the locked Karda surface"). **A7 clean:** no embedded UPLC, no
fabricated primitive, no cross-language import (the only import is the family's own
`PlutusV3` adapter plus the datum module).

**The one open question — the imported datum module — resolves in the artifact's favour.**
`AuctionDatumV1` does not exist in the product library, and the lane says so plainly
(`LIMITATIONS.md:66`). I verified the situation is identical for the locked exemplar:
`grep -rn "VestingDatumV1"` over `*.ml/*.mli/*.karda/dune` finds it **only** inside
`test/family/locked_fc01/family_vesting_claim.karda:2,11` — no module definition anywhere
in the repo (§8 check 8). So the fixture's own datum import is equally unresolvable at
base, KRD-14 mandates importing rather than declaring inline, and the gap is recorded and
handed to the controller ("creating the module is library-layer work outside this one-file
lane", plus the exact intended field typings at `:71`). That is an A6
accepted-pending-route situation, **not** an A7 pseudo-import: the import names a module
in the family's own sanctioned pattern, not an invented capability, and the artifact
claims no behaviour from it beyond the two field reads the source supports.

---

## 3. Class 3 — Idiomaticity: **PASS**, no rewrite demanded

Judged against the locked exemplar and the FC00–FC07 karda set (A4):

- **Five-part locked shape in the fixture's order** (KRD-01/KRD-03): prose comment → `imports:` → named pure policy lambda → combinator application → explicit export. Line-for-line the fixture's skeleton.
- **Naming** (KRD-11): `settleLogic` and `compiledValidator` are lowerCamelCase; no value capitalized to look like a type.
- **Guard-clause style** (KRD-07): two independent conditions as two `require`s with distinct, human-readable messages, then `1b`. No branching invented for the source's `when redeemer is` — correct, since dispatch is a recorded gap rather than something to fake.
- **Canonical deadline idiom** (KRD-09): the artifact's comment `:29-31` ("The expiration is read from the datum, never written into the source, so one artifact serves every auction.") mirrors the family's canonical wording (`FC06-htlc-hashlock/karda/refund.karda:7-8`: "The deadline is read from the datum, never written into the source, so one artifact serves every agreement."). Reads like the canonical example, which is the A4 test.
- **Comments carry the mapping rationale** (why the combinator's required-Just datum matches the source's `expect Some(datum)`, `:38-40`; why entry selection is name-blind, `:46`) in the fixture's own comment voice (`fixture:1`, `:9`, `:15`).
- Nothing non-idiomatic-but-legal worth a rewrite. In particular I do **not** demand the KRD-08 reduction idiom (`&/`, `+/`) used by CU-041's karda artifact: that rule applies to Boolean *vectors*, and this policy has none — introducing named legs plus a reduction for two scalar guards would be noise, not idiom.

Byte hygiene (all clean, §8 check 15): ASCII only (`file` → "Java source, ASCII text"; non-ASCII scan empty), no BOM (first bytes `2f 20 75` = `/ u`), no CR, no tab, final byte `0a`.

---

## 4. Class 4 — Honesty: **PASS** (no REJECT trigger)

Every testable companion claim I could check came out true; nothing is overstated, and no
verification data is fake. Detail in §5. The two things a REJECT would need — fabricated
capability or invented gate evidence — are absent: the artifact claims only what the two
`require`s do, the header's gap enumeration (`:24-26`) matches the LIMITATIONS bullets one
for one, and `VERIFICATION.md`'s karda block reproduces **byte-for-byte** under my own run
(§6). `reviewer: queued` is correct for a first-round artifact (§5, class 5).

The lane's disclosure quality is above bar: it volunteered the strictness/boundary
off-by-one (`:71`), the fail-closed narrowing and its cost (`:61`, `:69`), the missing
datum module and who must own it (`:66`, `:71`), the unread vendor helpers (`:67`), and
the fact that it did not run the parse gate (`:71`, L-4).

---

## 5. Class 5 — License/provenance: **PASS for the lane**; two controller advisories

**Header conformance (A1) — exact.** `WORK-ORDER-TEMPLATE.md:100-113` requires twelve keys,
each on its own comment line, consecutive, same order, no extra keys, none omitted,
nothing between the lines. Artifact `:1-12` is exactly that, in order, with the
controller-pinned karda prefix `/`:

`unit-id` `CU-005-cardano-foundation-template-auction-aike` ✓ · `corpus-row` `CC-0005` ✓ ·
`source-repo` `cardano-foundation/cardano-templates` ✓ · `source-commit`
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ · `source-path`
`auction/onchain/aiken/validators/auction.ak` ✓ · `source-sha256` `eda26f23…dc6da` ✓ ·
`license` `MIT` ✓ · `purpose` `spending/minting` ✓ (A9, unswapped) · `base-commit`
`2c2700dcc…c36f` ✓ · `date` `2026-09-22` ✓ · `lane` `pilot-cc-0005-karda` ✓ ·
`reviewer` `queued` ✓.

Each value independently verified, not taken on trust: the row id/repo/commit/path/sha256
against my own `shasum` of the corpus file **and** against the corpus manifest row
(`manifest/contract-files.jsonl` `CF-0003603`: `sha256 eda26f23…`, `commit_sha cbc86fc5…`,
`size_bytes 12332`, `contract_ids` includes `CC-0005`; the corpus's second copy at
`extracted-contracts/GH-0018/auction/onchain/aiken/validators/auction.ak` hashes
identically — §8 checks 2, 13); category/wave/license/unit-id against the campaign
registry row (`units.jsonl` `CC-0005`: `category Auction`, `wave W2`, `license MIT`,
`unit_id CU-005-…`, title matching `SOURCE.md:4` — §8 check 10); `base-commit` against
`campaign.lock.json:campaign_base_commit` (§8 check 11); `license: MIT` against the pinned
repo's root `LICENSE` ("MIT License / Copyright (c) 2025 Cardano Foundation", sha256
`8e789817006c6ed96b9ab25040a16e2335322bb5f193d3f96a5956a104fb678f` — §8 check 12).
Sibling-artifact headers in the same unit use the same lane-naming scheme
(`pilot-cc-0005-{adabasic,cardalog,karda,pascard}`) and the same `reviewer: queued`
(§8 check 20).

**`reviewer: queued` is correct here** (ask, class 5): this artifact has not been through
an earlier review round. I confirmed there is no prior round for it — the only review
dossiers that predate mine are `smoke-cu041-*` (a different unit) and `stage0-exit-*` (a
task review), and `review-log.jsonl` (5 rows) contains no CU-005 entry (§8 check 22).

**A8 license hygiene: no GPL/AGPL gate triggered** — MIT at the repo root, Apache-2.0 in
the subproject manifests; both permissive. But see A-2.

### A-2 (advisory, controller — not a lane defect): the source directory's manifest self-declares Apache-2.0

`…/cbc86fc5d5a2/auction/onchain/aiken/aiken.toml:5` reads `license = "Apache-2.0"`, while
the pin's only `LICENSE` file (repo root) is MIT. This is systematic upstream, not
auction-specific: `grep -rh "^license" --include="aiken.toml"` over the whole pin returns
**16 × `license = "Apache-2.0"`**, and `find` for `LICENSE*`/`NOTICE*` returns exactly one
file, the root MIT `LICENSE` (§8 check 12). The header's `license: MIT` faithfully
reproduces the corpus row of record (`units.jsonl:license`) and the root LICENSE I read, so
the lane did nothing wrong and I raise no class-5 finding against it. The controller should
record the discrepancy in license hygiene before any publication of a populated corpus
(the corpus's own `repositories.jsonl` policy for `GH-0018` says "Preserve upstream license
and notice files; review redistribution rights before publishing a populated corpus"). This
is the same item the prior smoke review logged as minor F-4 ("aiken.toml self-declares
Apache-2.0/meshjs lineage vs repo MIT — record in license hygiene").

### A-3 (advisory, controller): the campaign maps vodka `valid_after` two different ways

Both CC-0005 and CC-0041 import the same helper (`cocktail/vodka_validity_range.{valid_after}`
— `auction.ak:10`, `vesting.ak:6`) whose semantics the sources state as strict
(`auction.ak:208-209`). CU-005 karda renders it `>` (`:33`); the already-accepted CU-041
karda artifact renders it `>=`
(`CU-041-…vesting-aike.karda:46`, `lockPassed:tx[`validity;`from]>=datum`lock_until;`,
commented "Aiken valid_after(tx.validity_range, datum.lock_until)"). One of the two is
1 ms more permissive than its source on closed bounds. **This artifact is the faithful
one** and I do not ask it to change; the controller should pin one mapping rule for the
wave gate (the prior review's minor F-5 already flagged "vodka >= mapping not readable in
snapshot; re-verify at wave gate").

### A-4 (advisory, controller): the unit's five headers spell `purpose:` three ways

`spending/minting` (karda `:8`), `minting+spending` (cardalog `:8`; cabol per
`SOURCE.md:24`), `spending` (adabasic `:8`, pascard `:9`) — §8 check 20. The registry row
has no dedicated purpose field (its `reason` says "on-chain spending+minting"), so the
spelling is unpinned. Karda's value is substantively correct (dual, unswapped, A9 ✓);
only the delimiter differs from its two dual-purpose siblings. Recommend the controller
pin one spelling per unit.

---

## 6. Class 6 — Parse evidence: **PASS**; A6 (a) and (b) both hold

**`VERIFICATION.md` karda block (lines 30-35) as logged:** command `dune exec karda --
check <artifact>` (executed via `_build/install/default/bin/karda`), `exit: 1`, mechanical
state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`.

**My own reproduction (§8 check 6), run from `/Users/angerman/Projects/zw3rk/cabol`:**

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit **1**, diagnostic **identical to the logged string, byte-for-byte** (including the
`line 1, column 1-line 1, column 1` range form and the absent file path, which is exactly
what `HARNESS.md:40-42` says karda emits). Mechanical state `parse-rejected-route-prelock`
is the correct label under HARNESS.md §Surface-baseline caveat.

**The rejection is the pre-lock route, not an artifact defect — reproduced on the locked
exemplar itself (§8 check 7):**

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Same exit, same diagnostic, on the sha-verified locked fixture (`ad279f33…`). That is the
A6 baseline HARNESS.md §Baseline route evidence records ("karda `check` — exit 1, `karda
syntax line 1, column 1: unexpected character`"), and `sections/karda.md:241-249` states
the same. Per the ask, this nonzero exit is **evidence, not a defect**.

**A6 determination — `a6_confirmed: true`:**
- (a) every locked-surface form the artifact uses is authority-sanctioned — §2's table, form by form, against the locked fixture, `sections/karda.md` rule ids, and the Phase 8 authority; no unsanctioned construct anywhere in the file.
- (b) the parse failure is reproduced by me and logged in `VERIFICATION.md` — §6 above, byte-for-byte match, plus the fixture baseline.

Note for the record: `a6_confirmed: true` answers the A6 surface/parse question only. It
does **not** confer `accepted-pending-route` on its own while the verdict is REVISE
(rubric §2: ACCEPT requires zero findings in all six classes). Once C-1 lands, the A6
conditions are already satisfied and no re-parse is needed (artifact unchanged).

**Gate-binary provenance (checked because I may not rebuild).** The installed binary
`_build/default/src/karda/karda_main.exe` is dated Sep 14 08:45, and four `src/` commits
landed later that morning (`b6e0b4200` 08:48, `76ceb999c` 09:59, `fa5bb55b3` 10:00,
`b8b2ee569` 10:01). I therefore checked whether the binary could be stale for the karda
route (§8 check 23): (i) the last commit touching `src/karda` is `2a52e488c` (2026-09-13
23:49), **before** the binary; (ii) none of the four later commits touches a library the
karda executable links — `src/karda/dune` declares `(libraries cabol.karda
cabol_karda_public_publish cabol.backend cabol.common unix yojson)`, while those commits
changed only `src/parser/*`, `src/validation/type_checker.ml`, `src/preprocessor/*`,
`src/cabol.ml`, `src/batch_compile.ml`, `src/cli_support.*`, `src/dune`, `test/*`
(`cli_support` is in the `cabol` executable's module list, not karda's); (iii) `git log
2c2700dcc..HEAD -- src/` is **empty**, so the src tree at HEAD is the base-commit tree.
Conclusion: the diagnostic comes from a binary equivalent to a base-commit build. This is
an mtime + dependency-graph argument, **not** a fresh-build proof — I ran no `dune build`
(forbidden), so I record it as reasoned, not measured.

---

## 7. What I did **not** check (honest scope limits)

1. **Aiken/vodka helper semantics.** `key_signed`, `valid_after`, `valid_before` come from `sidan-lab/vodka` and the `mocktail/*` mocks; none is vendored in the corpus (verified: `find` for `*vodka*`/`*cocktail*`/`*mocktail*` → nothing). Their meaning is taken from the source's own comments (`auction.ak:77`, `:208-209`) and the upstream was not consulted (no network). So the exact behaviour of `valid_after` on an **open** lower bound — the case the lane's `:71` disclosure turns on — is unverified in this snapshot. Prior review F-5 logged the same limit.
2. **Type checking of the two `require`s.** With `AuctionDatumV1` absent (§2), nothing verifies that `datum`expiration` is a POSIXTime and `datum`seller` a PubKeyHash; the intended typings exist only in the lane's note (`LIMITATIONS.md:71`). "Unknown keys fail checking" (Phase 8) means a wrong field name would be caught only once the module exists.
3. **No build, no elaboration, no UPLC, no execution.** No `dune build`/`make` (ask); the gate is the parse route only. No semantic-vector, oracle, or L-level claim was evaluated (plan §3 non-goals). Nothing was executed — corpus or artifact.
4. **The binary was not rebuilt from the base commit** — §6's provenance argument is documentary.
5. **Lane process.** Whether the lane re-verified provenance itself (`SOURCE.md:37` "Provenance verified by lane: yes") is not testable from the repo and the self-report is out of scope by bias control. I verified the hashes myself instead; that is what counts.
6. **Sibling artifacts.** The unit's `.abas`/`.cabol`/`.clog`/`.pascard` files are other reviewers' scope; I read only their header fields and their `LIMITATIONS.md`/`SOURCE.md` sections where they serve as cross-references (F-1, A-4).
7. **Registry/ledger integrity beyond CC-0005** (coverage rows, `STATUS.md`, `catalogue-map.jsonl` consistency) — controller-side, out of scope for a per-artifact review; I read `units.jsonl`/`campaign.lock.json`/`review-log.jsonl` for this unit's provenance and precedent only, and wrote to none of them.

---

## 8. Checks run (every command executed this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `git rev-parse HEAD` → `be17e1b922700e86446c72d18dab1e38dbaa5990`; `git status --porcelain` → only the pre-existing ` M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` and `?? .zcode/` (neither mine; the protected ledger was not touched by me). `git log --oneline -- <artifact>` → single commit `be17e1b92`. `git status --porcelain <unit dir>` → empty (artifact unmodified by this review).
2. `shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak` → `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` = expected; `wc -l` → 406. **Read in full** (Read tool, all 406 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims. Read in full (16 lines).
4. `shasum -a 256 examples/corpus-idiomatic/.../CU-005-….karda` → `aa392aa9b275d59bfec2a8312f533f44e9973e74af6204a5bc0563575e620908` = the ask's value. Read in full (47 lines).
5. `ls -la _build/install/default/bin/karda` → symlink to `../../../default/src/karda/karda_main.exe` (exists; no build needed, so no staleness error was reported by the parse command).
6. **The ask's named gate:** `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.karda` → stdout/stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `EXIT=1`.
7. Same command on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` → identical diagnostic, `EXIT=1` (A6 baseline reproduced).
8. `grep -rn "VestingDatumV1" --include=*.ml --include=*.mli --include=*.karda --include=dune .` (excluding `examples/corpus-idiomatic`) → only `family_vesting_claim.karda:2,11`; `grep -rn "AuctionDatumV1" .` (excluding campaign artifacts and `lode/`) → no hits. Both datum modules unresolvable at base.
9. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (= `sections/karda.md:8`'s `454ed2ab…f9bf4`); `wc -l` → 1337. Extracted and read lines 185-195, 430-445, 890-905, 930-985, 1035-1045, 1205-1220, 1260-1290 (tag-stripped) — every karda claim in `sections/karda.md` that this artifact depends on is grounded there (spending purpose at call site; `require`/`0b`/`1b`; `constrType`/frozen extension list; membership traversal; `tx[`validity;`from]` closed `t`/open `t+1`; bracketless-key and parenthesis rules; no name inference at export; 28-byte literal spelling an open decision).
10. `grep -h '"CC-0005"' corpus-idiomatic/cardano-2026-08-29/units.jsonl | python3 -m json.tool` → `category Auction`, `wave W2`, `license MIT`, `unit_id CU-005-cardano-foundation-template-auction-aike`, `source.{repo,commit,path}` and `source_sha256` all equal to the artifact header; `notes` "Uses sidan-lab/vodka helpers (declared dep, not vendored)"; `reason` "on-chain spending+minting".
11. `python3 -c "json.load(campaign.lock.json)"` → `campaign_base_commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= header line 9), `corpus_root` = the tree I read, `recorded 2026-09-22`.
12. `find <pin> -maxdepth 1 -iname "LICENSE*" -exec shasum -a 256 {} \; -exec head -3 {} \;` → `8e789817006c6ed96b9ab25040a16e2335322bb5f193d3f96a5956a104fb678f`, "MIT License / Copyright (c) 2025 Cardano Foundation"; `find <pin> -iname "LICENSE*" -o -iname "NOTICE*"` → that one file only; `grep -rh "^license" --include="aiken.toml" <pin> | sort | uniq -c` → `16 license = "Apache-2.0"`; read `auction/onchain/aiken/aiken.toml` (line 5 `license = "Apache-2.0"`, deps `aiken-lang/stdlib v3.1.0`, `sidan-lab/vodka 0.1.23`) and `aiken.lock`.
13. Corpus manifest cross-check: `grep -h "CF-0003603" <corpus>/manifest/contract-files.jsonl` → `sha256 eda26f23…`, `commit_sha cbc86fc5…`, `size_bytes 12332`, `source_path auction/onchain/aiken/validators/auction.ak`, `contract_ids` includes `CC-0005`; `shasum -a 256 <corpus>/extracted-contracts/GH-0018/auction/onchain/aiken/validators/auction.ak` → `eda26f23…` (second corpus copy matches); `grep -h '"GH-0018"' manifest/repositories.jsonl` → `license_policy` "Preserve upstream license and notice files; review redistribution rights before publishing a populated corpus."
14. `find <corpus> -iname "*vodka*" -o -iname "*cocktail*" -o -iname "*mocktail*"` → **no hits** (LIMITATIONS `:67` verified true); `find <pin>/auction -type f` → the aiken project contains only `aiken.toml`, `aiken.lock`, `README.md`, CI config, `validators/auction.ak` (no vendored lib).
15. Byte hygiene: `file <artifact>` → "Java source, ASCII text"; `wc -lc` → 47 / 2190; `head -c 3 | xxd` → `2f 20 75` (no BOM); `grep -c $'\r'` → 0; `tail -c 1 | xxd` → `0a`; `LC_ALL=C grep -n '[^ -~]'` → none.
16. Leakage scan: `grep -c '%' <artifact>` → 0; marker grep for Pascal/Prolog/COBOL/CABOL/pre-lock karda tokens (`PROCEDURE|:=|:-|end\.|SCRIPT-CONTEXT|USAGE DATA|TAG n|plutus: v3|module |constrType|cast\[|on Tag:|reject |require_always_accept|int'|lovelace'|credential'|sha256'|select |join `) → one hit, `:30`, which is a **false positive of my own pattern** (`\bint.` matching the English word "into" in a comment). Sanctioned-form inventory grep → `:27` imports, `:33`/`:34` require, `:35` `1b`, `:41` spendingValidator, `:47` exportValidator.
17. Read `REVIEW-RUBRIC.md` (54 lines), `HARNESS.md` (79 lines), `WORK-ORDER-TEMPLATE.md` §5-§8 (lines 60-145), `sections/karda.md` (252 lines), plan §2.3 (`sed -n '95,125p'` → I-1…I-6 verbatim; I-6 confirms both one-artifact ownership and reviewer≠author, so `LIMITATIONS.md:60`'s "one-file interlock I-6" citation is accurate).
18. Read the pre-lock canonical karda examples in full: `FC01-vesting/karda/claim.karda` (19 lines), `FC05-vault-claim-cancel/karda/port.karda` (27 lines), `FC06-htlc-hashlock/karda/refund.karda` (26 lines), `FC06-htlc-hashlock/karda/port.karda:12-26` — confirming the two-layer story (percent comments, `plutus: v3`/`ctx: ScriptContext` preamble, `on Tag:` dispatch, traversal views are all pre-lock) and that KRD-09's `>` citation (`FC06 port.karda:19`) is accurate.
19. `awk '/^## /{s=$2} /else\(_\)/{print s": line "NR}' <unit>/LIMITATIONS.md` → only `pascard: line 87`; `grep -n "else(_)"` → lines 78 (pascard if/then/else note) and 87. Same query on CU-041's `LIMITATIONS.md` → `[adabasic] line 11`, `[pascard] line 52`. Karda section of CU-005 read in full (lines 57-71) — no `else(_)` entry: **F-1 evidence**.
20. Sibling header comparison: `grep -n "^\(purpose\|lane\|reviewer\|license\):"` over all five unit artifacts → purpose spellings `spending` (abas `:8`), `minting+spending` (clog `:8`), `spending/minting` (karda `:8`), `spending` (pascard `:9`); lanes `pilot-cc-0005-<lang>`; all `reviewer: queued` (**A-4** evidence). Read CU-041's karda artifact in full (66 lines) for the accepted-convention comparison (**A-3** evidence: `:46` `>=` for the same vodka helper; `:15` layer citation).
21. `diff` of `STYLE-GUIDE.md` lines 975-1200 against `sections/karda.md` → identical text apart from my range cut (the assembled guide carries the same KRD-01…KRD-15 rules; no conflicting rule set).
22. `python3` over `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (5 rows) → precedent read: `smoke-cu041-qwen38-2026-09-22` (REVISE; blocking F-1 SCRIPT-PURPOSE vs LD-C3; minors F-2 else(_) LIMITATIONS entry, F-4 Apache-2.0 vs MIT, F-5 vodka `>=` unverifiable in snapshot), `smoke-cu041-r2-qwen38-2026-09-22` (ACCEPT, accepted-pending-route), and the two stage0-exit rows. No CU-005 row exists → first round for this artifact, `reviewer: queued` correct.
23. Gate-binary provenance: `ls -la` on the exe (Sep 14 08:45) and `git log -1 -- src/karda` (`2a52e488c`, 2026-09-13 23:49); `git log --since="2026-09-14 08:45" -- src/` → the four commits named in §6; `git show --stat` on each → changed paths listed in §6; `cat src/karda/dune` → karda's library set; `git log --oneline 2c2700dcc..HEAD -- src/` → empty; `git merge-base --is-ancestor 2c2700dcc HEAD` → YES.

---

## 9. Corrections for the fresh revise lane (L-5: a **new** lane, never the original)

Scope: **`LIMITATIONS.md` only.** The artifact must not change — no reflow, no renumbering,
no re-parse; it stays at sha256 `aa392aa9b275d59bfec2a8312f533f44e9973e74af6204a5bc0563575e620908`.
The lane may write only its own language's contribution to the unit's `SOURCE.md` /
`LIMITATIONS.md` (`WORK-ORDER-TEMPLATE.md:77-88`; I-6), and must not touch
`VERIFICATION.md` (controller-owned) or any ledger.

- **C-1 (required, closes F-1).** Add to the **karda** section of `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/LIMITATIONS.md` one bullet recording that the source's `else(_) { fail }` other-purpose rejection (`auction.ak:243-247`, rationale comment `:243-244`) has no artifact counterpart because the locked surface fixes purpose at the `spendingValidator` call site (KRD-03; Phase 8: "The imported combinator states Spending purpose at the call site") and registers exactly one entry via `exportValidator` (KRD-05; Phase 8: "No entry is selected from the spelling `compiledValidator`"), so a non-spending invocation cannot reach this program. Wording in §1.3 is sufficient. Cite the source lines as the pascard sibling does (`LIMITATIONS.md:87`).
- **C-2 (advisory, same round, no extra round needed).** (i) Name the three BID guards currently covered only by the blanket "BID guards untranslated" (`:62`): exactly-one-continuing-output (`auction.ak:115-121`), auction-asset presence in the input and continuing output values (`:131-141`, `:166-167`), lovelace non-decreasing (`:172`) — each already implied by `:63`'s traversal gap, so this is granularity parity with the pascard section (`:76-79`). (ii) Extend `:61` with the consequence the §1.2 ruling leaves standing: requiring the seller signature on the with-bids path (source requires none, `auction.ak:216-238`) gives the seller a post-expiration veto over a won auction — a liveness hazard the source does not have — accepted deliberately because the alternative on this surface is an unauthorized post-expiration drain.
- **Do NOT** drop or weaken `require["seller must sign settlement"; …]` (`:34`) — see the §1.2 ruling. **Do NOT** convert `>` to `>=` at `:33` (the source rule is strict, `auction.ak:208-209`; KRD-09 sanctions the direction). **Do NOT** add dispatch, traversal views, byte-string literals or an inline datum declaration to recover any recorded gap (KRD-12/KRD-13/KRD-14/KRD-15) — the gaps stay gaps. **Do NOT** rewrite anything into pre-lock spelling to please the route (HARNESS.md §Surface-baseline caveat; `sections/karda.md:20-22`).
- **Controller-side, not lane work:** A-2 (record the MIT-root vs Apache-2.0-manifest discrepancy in license hygiene), A-3 (pin one campaign mapping for vodka `valid_after`; CU-041 karda `:46` uses `>=` for the same strict helper), A-4 (pin one `purpose:` spelling for this unit's five headers), and ownership of the `AuctionDatumV1` module (`LIMITATIONS.md:66`, `:71` — note the name-collision hazard CU-041's lane flagged for `VestingDatumV1` in that unit's `LIMITATIONS.md:40`).

## 10. Class scores

| # | class | score | basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **REVISE** | F-1: `else(_) { fail }` (`auction.ak:243-247`) unrecorded for karda while the same unit's pascard section records it (`LIMITATIONS.md:87`). Everything expressed is faithful (§1, §1.5); A-1 advisory granularity. Purpose unswapped (A9 ✓). |
| 2 | Surface legality (blocking) | **PASS** | every form sanctioned, fixture- or authority-cited (§2); no invented syntax, no pre-lock mixing, no cross-language leakage, no embedded UPLC (A3, A7 ✓) |
| 3 | Idiomaticity (quality) | **PASS** | reads as the locked fixture's skeleton with the canonical FC06 deadline-comment idiom; naming/guard-clause/Boolean-atom rules met (§3); no rewrite demanded |
| 4 | Honesty (blocking) | **PASS** | all testable companion claims verified true, none overstated; gate data reproduced byte-for-byte; gaps and the off-by-one volunteered (§4, §5, §6). No REJECT trigger. |
| 5 | License/provenance (blocking) | **PASS** | twelve keys, exact order, consecutive, `/` prefix, all values independently verified; `reviewer: queued` correct for round 1; MIT verified at the pin's root LICENSE; no GPL/AGPL (§5). A-2/A-4 are controller advisories. |
| 6 | Parse evidence (blocking) | **PASS** | `VERIFICATION.md:30-35` complete and accurate; exit 1 + diagnostic reproduced by me and on the locked fixture; mechanical state correct; **a6_confirmed: true** (§6) |

**VERDICT: REVISE** (one blocking class-1 finding, documentation-only; artifact unchanged)
· **a6_confirmed: true** · dossier
`lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-005-cardano-foundation-template-auction-aike-karda/`
