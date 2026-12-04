# Senior review (W3 round 1) — CU-048-nebula × cardalog

**VERDICT: ACCEPT** — zero findings in all six rubric classes. Fidelity trace complete:
every policy-bearing element of `nebula.ak` is either expressed (Cancel leg, key-credential
arm, both datum variants) or recorded as a gap with source-level grounds (Sell/Buy legs
fail-closed, script-credential Cancel arm, PaymentDatum tagging, both validator
parameters). Every surface form is authority-sanctioned; idiomaticity follows the accepted
CU-007/CU-017/CU-041/CU-047/CU-149 line exactly; every testable claim in SOURCE.md /
LIMITATIONS.md / VERIFICATION.md re-derived true; provenance byte-verified; the parse
rejection reproduced byte-for-byte. **a6_confirmed: true** (both limbs, §6) — the correct
coverage state is **accepted-pending-route** (A6): the pre-lock `check` route rejects the
locked-surface module form exactly as it rejects the locked fixture itself.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.clog`
  — 186 lines; sha256 `9816f9708f13365fcc2cbed0330a121dc4704c5e7bdfa693190134671c7272dd`
  (my `shasum -a 256` run, this session) = the hash the ask pins.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/spacebudz/nebula/4226eae252f3/contract/src/nebula/validators/nebula.ak`
  — read **in full** (57 lines); sha256 `090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae`
  (my run) = artifact header :6 = `SOURCE.md`:9 = the hash the ask pins. Also read in full
  from the same pinned snapshot: `lib/nebula/types.ak` (85 lines), `lib/nebula/utils.ak`
  (224 lines), `lib/nebula/validation.ak` (392 lines), `lib/nebula/constants.ak` (26 lines),
  and the repo `LICENSE` (MIT).
- **Companions audited as claims, credited as none:** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` in the unit directory — every testable claim re-derived below; the
  translator's self-report was not requested or seen (bias control, plan §9).
- **Reviewer:** model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
  W3 review round 1 (plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Review executed 2026-09-27. This reviewer is
  not the author lane and reviewed no other CU-048 artifact.

---

## 1. Fidelity (blocking) — PASS

The source (read in full) is a single spending validator `spend(protocol_key,
royalty_token)` over `datum: TradeDatum, action: TradeAction, ctx` (nebula.ak:10-14) with a
three-way `when action is` dispatch: Sell (21-31), Buy (32-47), Cancel (48-54). Element
trace — every citation verified against the corpus files I read:

| Source element | Artifact / record | Verified |
|---|---|---|
| `TradeAction { Sell, Buy, Cancel }` declaration order = Constr 0/1/2 (types.ak:76-80) | `sell_tag(0). buy_tag(1). cancel_tag(2).` (.clog:146-148); Aiken declaration-order tagging honestly flagged "read, not compiler-verified" (LIMITATIONS.md:88) | ✓ types.ak:76-80 |
| `TradeDatum { Listing(ListingDetails), Bid(BiddingDetails) }` = Constr 0/1 (types.ak:71-74) | two entry clauses, heads `just(trade_datum_listing(...))` / `just(trade_datum_bid(...))` (.clog:166-168, 182) | ✓ types.ak:71-74 |
| `ListingDetails{owner: Address, requested_lovelace: Int, private_listing: Option<Address>}` (types.ak:16-20) | `trade_datum_listing(Owner, _RequestedLovelace, _PrivateListing)` — source field order (.clog:166-168) | ✓ types.ak:16-20 |
| `BiddingDetails{owner: Address, requested_option: BidOption}` (types.ak:22-25) | `trade_datum_bid(Owner, _RequestedOption)` (.clog:182) | ✓ types.ak:22-25 |
| Cancel: owner read from either variant, then `tx_signed_by_address(tx, owner)` (nebula.ak:48-54) | two clauses, one per variant owner position, each `selected_cancel(Action), tx_signer(TxInfo, Owner)` (.clog:161-171, 177-185); the wrong-variant datum fails the head match = the source's expect-decode (LD-D1) | ✓ nebula.ak:48-54 |
| `tx_signed_by_address` key arm: `VerificationKeyCredential(keyhash) -> list.has(tx.extra_signatories, keyhash)` (utils.ak:43-46) | `tx_signer/2` imported relation — the CU-041/CU-047 pinned reading (CU-041 .clog:34-36; CU-047 .clog:23-26) | ✓ utils.ak:43-46 |
| `tx_signed_by_address` script arm: `ScriptCredential -> signed_with_input` same-script-hash input scan (utils.ak:47-66) | dropped, recorded: Cancel covers exactly the key-credential arm; script-credential owners reject (header .clog:71-73; LIMITATIONS.md:80) | ✓ utils.ak:47-66 |
| Sell leg: `expect Bid`, own-input lovelace, `paid_fee`, `paid_protocol && paid_buyer` (nebula.ak:21-31) | fail-closed: tag fact kept, no clause selects it; every conjunct shown inexpressible (header .clog:33-61; LIMITATIONS.md:72-76) | ✓ nebula.ak:21-31 |
| `paid_fee`: reference-input royalty-token scan (quantity == 1), `RoyaltyInfo` decode, per-recipient recursion `accepted * 10 / fee` with min/max clamps, unique inline-`PaymentDatum` output scan per recipient (validation.ak:76-102, 18-55, 28; utils.ak:153-199, 91-107) | wholly untranslated, recorded with the exact mechanism list (LIMITATIONS.md:74) | ✓ validation.ak:18-102, utils.ak:91-107/153-199 |
| `paid_protocol`: `Option<PublicKeyHash>` output scan (validation.ak:57-74) | untranslated, recorded (LIMITATIONS.md:75) | ✓ validation.ak:57-74 |
| `paid_buyer`: `without_lovelace` value equality or same-policy asset under label/type/trait constraints vs a metadata reference input — bytearray take/drop, `dict.get`, `list.any/all` over `Included/Excluded` (validation.ak:168-258; constants.ak:1-25) | untranslated, recorded (LIMITATIONS.md:76) | ✓ validation.ak:168-258, constants.ak:1-25 |
| Buy leg: `expect Listing`, `requested_lovelace`, fee trail, `checked_private_listing`, `paid_protocol && ... && paid_seller` (nebula.ak:32-47) | fail-closed with the declined-partial justification: `paid_seller`'s `remaining_lovelace = accepted − fees` is uncomputable, so no partial Buy spelling (header .clog:50-57; LIMITATIONS.md:77 — the CU-047 declined-partial precedent, CU-047 .clog:53-57) | ✓ nebula.ak:32-47, validation.ak:332-341 |
| `paid_seller`: lovelace paid to owner `>= remaining_lovelace` (validation.ak:332-341) | untranslated, recorded (LIMITATIONS.md:77) | ✓ validation.ak:332-341 |
| `PaymentDatum{output_reference}` own-input payment tagging, unique per address (nebula.ak:16-18; utils.ak:91-107) | dropped, recorded (header .clog:58-61; LIMITATIONS.md:78) | ✓ nebula.ak:16-18, utils.ak:91-107 |
| Validator parameters `protocol_key: Option<PublicKeyHash>`, `royalty_token: RoyaltyToken` (nebula.ak:11-12) | recorded in header, not relocated, not instantiated, no literals fabricated — the CU-149 no-call-site convention (.clog:89-94; LIMITATIONS.md:82; CU-149 .clog:115-116). CLG-19.3's relocation default is rightly declined: both parameters' only consumers live in the fail-closed legs | ✓ nebula.ak:11-12 |
| `owner: Address` typed as payment key hash | coarsening disclosed: full-address policy becomes payment-credential matching; acceptance stated on the lane-declared ABI (.clog:78-82; LIMITATIONS.md:81 — the CU-041/CU-047 precedent) | ✓ types.ak:17,23 |
| No validity-interval constraint in the source | none added; no `tx_validity_start/2` goal exists (.clog:103-105; LIMITATIONS.md:86) | ✓ nebula.ak full read |
| Purpose: spending (Aiken spend handler over datum+redeemer+ctx) | `spending_script(_TxOutRef, just(...))` heads; `purpose: spending` in the provenance block. Single-purpose source — no purpose swap possible | ✓ nebula.ak:14 |
| Aiken test blocks (utils.ak:68-87; validation.ak:104-166/260-330/343-391), `fixture.ak`, sibling `oneshot.ak` | recorded off-scope (header .clog:113-115; LIMITATIONS.md:86); the W3-selection row note ("split names nebula.ak main", W3-selection.md:95) confirms the pinned source-path scope | ✓ |

**Posture-ladder check (CLG-17).** Sell/Buy fail-closed is the correct rung: every payment
conjunct of both legs is inexpressible (reference-input/output/value/dict/recursion/
arithmetic gaps, all real — verified in the source), and accepting on tag+head would
authorize unverified payment transitions — CLG-17(b) forbids exactly that. The mandatory
net-acceptance sentence is present and its direction is **correct**: "stronger than the
source" (.clog:107-113). I re-derived it: anything this artifact accepts (Cancel tag +
owner-key-signed + well-formed Listing|Bid datum) the source also accepts (nebula.ak:53,
utils.ak:45-46); source-accepted script-credential Cancels (utils.ak:47-66) and
correctly-paying Sells/Buys reject here. "No transaction is accepted here that the source
would reject" — true.

**No silent simplification found.** Every dropped element appears in LIMITATIONS.md's
cardalog section (15 entries, LIMITATIONS.md:72-86) with mechanism-level grounds.

## 2. Surface legality (blocking) — PASS

Every form in the artifact, inventoried (.clog:121-186 — the only code lines):

| Form | Sanction |
|---|---|
| `:- module(cu048_nebula, [nebula_spend/1]).` + `use_module(cardano_plutus_v3).` + `use_module(trade_datum_v1).` + `plutus(v3).` + `export_validator(nebula_spend/1).` + `traversal_bound(tx_signer/2, signatories_of(1)).` (.clog:121-127) | fixture:1-7 exactly, same order (CLG-02/CLG-03/CLG-13). Bound retained because `tx_signer/2` has call sites — LD-D2's unused-bound error avoided (inverse of CU-149 .clog:122-125, which omits it when no signer goal exists) |
| `:- predicate/argument/determinism` blocks for `sell_tag/1`, `buy_tag/1`, `cancel_tag/1` (in/semidet), `selected_cancel/1` (out/semidet) (.clog:133-144) | Phase 8 LD-D3 directive forms verbatim ("Use Prolog-shaped directives. Do not import Mercury declaration syntax"); CLG-12 — supplemental, not fixture-attested, and disclosed as such (.clog:101-102; LIMITATIONS.md:84) |
| Tag facts + `selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).` (.clog:146-152) | FC05 dispatch.clog:17-21 / FC06 dispatch.clog:18-21 idiom (CLG-08/CLG-09); `tx_redeemer_constr/1` is pre-lock-attested, pending-route, disclosed (.clog:99-100; LIMITATIONS.md:83) |
| Nested schema-checked heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...)))` (.clog:161-168, 177-182) | fixture:10-17 (CLG-04); purpose structurally in the head |
| Named ignores `_Redeemer`, `_TxOutRef`, `_RequestedLovelace`, `_PrivateListing`, `_RequestedOption` | CLG-05/LD-D1; no `_Foo` reused with a second meaning; no policy-bearing datum the expressed leg reads is bound to an underscore (Cancel reads only `owner` in the source — nebula.ak:49-53) |
| `tx_signer(TxInfo, Owner)` (.clog:171, 185) | fixture:18 imported relation (CLG-06/LD-D3: not re-declared locally) |
| Lane-declared datum module `trade_datum_v1` with type-prefixed variant constructors | CLG-15 product-schema-modules row — A6 accepted-pending-route applies; CU-149's `auction_state_ongoing/1`-style constructor convention (.clog:75-87; CU-149 .clog:127-138) |

Negative scans I ran on the artifact (this session): the only `[` occurrence is the module
export list at :121 (fixture form); no `#`, `//`, or `/* */` comment markers; no Mercury
`pred … is …` declarations; no `->`, `;`, cut, `once`, `findall`, `forall`, `bagof`,
`setof`, `assert`, `retract`, `\+`, or `not(` in any code line (grep hits are all inside
`%` prose); no `pkh/1` or hex literals invented; no pseudo-imports; no embedded UPLC; no
cross-language spellings (CLG-15's foreign-marker list). The W3 minting-shell caveat from
the ask is not applicable: this is a spending-only artifact with no mint forms and no
v3-pragma-plus-mint composition.

## 3. Idiomaticity (quality) — PASS

Reads as a member of the accepted line, not a deviation from it:

- File layout mirrors CU-047 (.clog:89-129) and CU-149 (.clog:168-290): provenance block →
  directive skeleton → LD-D3 helper declarations → tag facts → selector → per-clause
  commented policy clauses. Naming is policy-descriptive snake_case (`nebula_spend`,
  `selected_cancel`, `sell_tag/buy_tag/cancel_tag`), module name `cu048_nebula` matches the
  `cu047_jpg_store_contracts_v3` / `cu149_plutus_apps_use_case_sealed_bid_auction`
  convention (CLG-02/CLG-14).
- The singleton `Action` in both clause bodies is the canonical FC05 spelling
  (`fc05_cancel(Pkh) :- selected_cancel(Action), …`, dispatch.clog:23) — not a defect.
- Header density is proportional to the unit's difficulty (119 header lines for a
  three-leg marketplace with two fail-closed legs; CU-047: 87, CU-149: 166 — same wave
  register).
- `reviewer: queued (a senior review is pending; you never self-accept)` matches the W2/W3
  convention verbatim (CU-149 .clog:12, CU-007 .clog:12, and W3 siblings CU-203/204/205/
  207/211/212/213/227 — repo grep this session).
- Lane id `w3-cu-0048-cardalog` follows the accepted W2 pattern (`w2-cu-047-cardalog`,
  `w2-cu-149-cardalog`); the pascard sibling records the token was ask-pinned
  (LIMITATIONS.md:36).

No CLG-rule violations; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Audited every testable claim in the three companions and the header against reality:

- **Line citations:** all ~30 verified against the pinned corpus files — nebula.ak
  11-12/16-18/21-31/22/23/24-25/26-30/32-47/33/34/37-40/41-46/48-54/49-52/53;
  types.ak 16-20/17/22-25/23/57-64/71-74/76-80; utils.ak 14-22/43-49/46/47-66/91-107/
  153-199/68-87; validation.ak 18-55/28/57-74/76-102/168-258/332-341/104-166/260-330/
  343-391; constants.ak:1-25. Every one resolves to the claimed construct.
- **Precedent citations** all real and accurately characterized: CU-017 RecipientDeposit
  tag-fact-kept-no-clause (CU-017 .clog:52,59-64), CU-041 key-signed/extra-signatories
  reading and Address→pkh coarsening (CU-041 .clog:34-36,49-50), CU-047 WithdrawOrUpdate
  spelling and declined-partial Buy (CU-047 .clog:53-57,121-129), CU-149 opaque positions
  and no-call-site parameters (CU-149 .clog:115-116,139-141), CU-007 join_tag (CU-007
  .clog:100-113).
- **Verification data:** reproduced byte-for-byte (§6) — no fabrication.
- **Net-acceptance claim** re-derived true (§1) — not overstated; the fail-closed drops
  are stated in the banner, the header, and LIMITATIONS.md consistently.
- **Lane uncertainties disclosed** (LIMITATIONS.md:88): sibling-posture divergence
  (pascard fail-open Sell) flagged for controller reconciliation; `tx_signer/2` reading
  flagged as an assumption; Constr tags flagged as read-not-compiler-verified; constructor
  naming flagged as unpinned. This is the honesty the rubric exists to reward.
- **Observation (not a finding):** the header (.clog:46) and LIMITATIONS.md:76 call the
  label constants "CIP-68" where `constants.ak:1` marks `label_100/500/600` as CIP-0067
  (the CIP-68 part is the metadata-datum pattern, constants.ak:10-22). Prose imprecision
  about a wholly dropped leg — no policy-bearing literal or branch altered; the karda
  sibling states CIP-0067 correctly (LIMITATIONS.md:64). Recorded for the controller's
  information only.

## 5. License/provenance (blocking) — PASS

- Artifact header (.clog:1-12) carries every A1 field: unit-id, corpus-row CC-0048,
  source-repo spacebudz/nebula, pinned commit `4226eae252f35288e2f082ebff72e1573f72f7e1`
  (matches the ask), source path, source sha256 (my own hash run matches), license MIT,
  purpose spending, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches the
  ask), date 2026-09-27, lane, reviewer `queued` + note — correct for a first review round
  (the "queued-plus-reviewer-id" form belongs to later rounds only, per the ask).
- License verified independently: the pinned snapshot's `LICENSE` reads "MIT License /
  Copyright (c) 2026 Rightstuff Innovations" — MIT is correct; no GPL/AGPL question (A8).
- SOURCE.md:3-12 fields all match what I verified; the cardalog section (SOURCE.md:41-46)
  names the right artifact and purpose.

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md:39-42 records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. My own reproduction, run from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.clog:121:25-121:25: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:42 and to the mechanical gate stated in the ask.
`.clog:121:25` is the `[` of `[nebula_spend/1]` in the module directive — the same
locked-form rejection mode as the locked fixture at `1:33` (HARNESS.md:74; style guide
read-first item 1): the pre-lock route cannot read the locked module surface, which is
evidence, not defect.

**A6 determination (rubric §5):** (a) every locked-surface form the artifact uses is
authority-sanctioned — fixture skeleton and heads (fixture:1-20), LD-D3 directives (Phase
8 LD-D3 verbatim), the pre-lock-attested `tx_redeemer_constr/1` dispatch (FC05:20/FC06:21,
disclosed pending-route), and the lane-declared schema module (CLG-15 product-schema row
anticipates exactly this); and (b) the parse failure is reproduced and logged (above).
Both limbs hold → **a6_confirmed: true** → coverage state **accepted-pending-route**.

## Checks run (all this session)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.clog`
   → `9816f9708f13365fcc2cbed0330a121dc4704c5e7bdfa693190134671c7272dd` = the ask's pin.
2. `shasum -a 256 …/spacebudz/nebula/4226eae252f3/contract/src/nebula/validators/nebula.ak`
   → `090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae` = artifact
   header:6 = SOURCE.md:9 = the ask's pin.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above
   (reproduces VERIFICATION.md byte-for-byte). The named binary existed; no build run.
4. Full reads: rubric; sections/cardalog.md; locked fixture `family_vesting_claim.clog`;
   the artifact (186 lines); `nebula.ak` (57); `types.ak` (85); `utils.ak` (224);
   `validation.ak` (392); `constants.ak` (26); SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md; CU-007/CU-017/CU-041/CU-047/CU-149 `.clog`; FC05/FC06
   `dispatch.clog`; Phase 8 authority extracts (design ledger, FAM-2, LD-D1 summary, LD-D3
   full text, LD-D4 full text); HARNESS.md:23-79; W3-selection.md:95.
5. Greps on the artifact: `[` occurrences (module export list only); foreign comment
   markers (none); Mercury `pred … is …` (none); prohibited Prolog forms in code lines
   (none — hits only in `%` prose); tag-predicate call sites (`sell_tag`/`buy_tag`
   never selected; `cancel_tag` selected via `selected_cancel`; `selected_cancel` called
   by both clauses); `reviewer:` field convention across all corpus `.clog` files.
6. License: read the pinned snapshot's `LICENSE` (MIT).

## Not checked

- The `tx_signer/2` and schema-module product semantics — `cardano_plutus_v3` /
  `trade_datum_v1` are not resolvable products at the base commit (that unresolvability is
  the A6 premise itself); the extra-signatories reading rests on the CU-041/CU-047 pinned
  precedent, which I verified as precedent, not as product code.
- Aiken Constr-tag numbering by compiler — read off declaration order; the lane disclosed
  the same limitation (LIMITATIONS.md:88).
- The sibling `.cabol/.pascard/.abas/.karda` artifacts (out of scope — this review covers
  the cardalog artifact only; their shared LIMITATIONS.md sections were read for
  cross-lane consistency, where no contradiction with the cardalog record was found).
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not consulted; the hard law forbids
  touching them, so provenance was verified against the ask's pins and the corpus snapshot
  directly, and precedent acceptance status rests on the style guide's own citations of
  CU-017/CU-041 (CLG-16/CLG-17) plus the committed artifacts.

## Verdict

**ACCEPT** — record as **accepted-pending-route** (A6; a6_confirmed: true). Zero findings
in fidelity, surface legality, idiomaticity, honesty, license/provenance, and parse
evidence.
