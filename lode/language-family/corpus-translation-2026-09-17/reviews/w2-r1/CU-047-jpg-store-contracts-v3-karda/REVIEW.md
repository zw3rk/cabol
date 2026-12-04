# Senior review (W2 round 1) — CU-047-jpg-store-contracts-v3 × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The route rejects the artifact at the campaign base commit
(`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` **and** to the locked fixture's own baseline rejection), so
the controller-side recording is **accepted-pending-route** per rubric §5 and
the ask's verdict law. The artifact translates the one expressible leg of the
JPG Store `ask.ak` spending validator — the WithdrawOrUpdate owner-signature
gate (ask.ak:91-93) — as the locked fixture's own membership idiom, and records
the wholly untranslatable Buy leg (redeemer dispatch, payout-output selection,
datum tag, per-output payout matching, fee arithmetic, authorizer discount,
marketplace address) in its own header comments and in `LIMITATIONS.md` with
source citations I re-verified line-by-line against a full read of the pinned
source and its `lib/jpg/` dependencies. The net-relation claim ("neither weaker
nor stronger") is **true**, with both witness classes named in the artifact
header. Four non-blocking observations (§8) are controller-owned; **none
requires an artifact line change**.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.karda` — 66 lines, sha256 `0588d38a1f1f4ff3b4400200068127331e6f250cb42b58731b43523f6e7f432e` = the hash the ask names (my `shasum -a 256`, check 1). `git status --porcelain` on the unit directory is empty (check 13) — unmodified by me.
- **Corpus source of record (read in full, 96 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/jpg-store/contracts-v3/de7365cb3f06/validators/ask.ak` — sha256 `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3` = the expected value in the ask, in the artifact header (:6) and in `SOURCE.md:9` (check 2). Read and hashed only; **no corpus code executed**.
- **Corroboration reads (dependency files the source's policy calls into):** `lib/jpg/constants.ak` (26 lines — marketplace script hashes :4-8, `marketplace_addr()` :10-15, two `authorizers()` key hashes :17-22, `marketplace_pct`/`min_payout` :24-26), `lib/jpg/utils.ak` (698 lines — `find_payout_outputs` :23-44, `check_marketplace_payout` :81-108, `check_payouts`/`check_payouts_aux` :198-280, plus test blocks), `lib/jpg/types.ak` (13 lines — `Payout{address, amount_lovelace}` :10-13), and the pinned `LICENSE` (Apache-2.0). All read this session.
- **Companions audited, none credited as proof:** `SOURCE.md` (45 lines), `LIMITATIONS.md` (84 lines; karda section = :52-65), `VERIFICATION.md` (43 lines; karda section = :30-35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 5); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 5; cited regions 405-450 locked fixture, 865-988 Karda actions LD-K1/K2/K3, 186-194 literal-decision table, 1204-1217 conformance gates read this session); `REVIEW-RUBRIC.md` read in full; `HARNESS.md:20-80` (route table, baseline route evidence :73); canonical example `FC06-htlc-hashlock/karda/refund.karda` read in full (per-decision-path idiom, pre-lock route); precedent artifact `CU-005-…-auction-aiken.karda` and its dossier `reviews/pilot-r1/CU-005-…-karda/REVIEW.md` read (the rung-(a) precedent the lane cites).
- **Corpus catalogue:** row CC-0047 in `catalogue/tables/contract_catalogue.jsonl` — "JPG Store contracts v3", Category "Marketplace / NFT", Primary URL `https://github.com/jpg-store/contracts-v3` — matches the ask and `SOURCE.md:3-5`. The row's "Script purpose: Spending + minting" is the row-level classification; the pinned source of record `validators/ask.ak` (the repo's only validator file — `ls` of the pinned checkout, check 3) is a single spending validator, and the artifact's `purpose: spending` matches it.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**. Date **2026-09-22** (ask-pinned reviewer date; host clock reads 2026-09-26). Review provider per the user's 2026-09-24 third substitution (CLAUDE.md: Kimi K3 in place of Qwen's return; GLM-5.3 remains fallback). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header :9; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true, check 11). **W2 review round 1** (campaign plan T-21). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §4 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-047-jpg-store-contracts-v3-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged — and none read either (I did not need them; review-round existence was established from the `reviews/` tree, check 14). No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is (staleness checked, §6). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source (`ask.ak`, 96 lines) is a **single-purpose spending** Aiken
validator: `validator { fn spend(datum: Datum, redeemer: Redeemer, ctx:
ScriptContext) -> Bool` (:32-35) with a two-variant redeemer — `Buy {
payout_outputs_offset: Int }` (:27) and `WithdrawOrUpdate` (:29) — dispatched
at :41-94. The datum carries `payouts: List<Payout>` and `owner:
VerificationKeyHash` (:13-20).

**Purpose never swapped (A9):** artifact header :8 `/ purpose: spending`; the
entry is built with `PlutusV3.spendingValidator[…]` (artifact :60-63), whose
call site states Spending purpose (KRD-03; authority :899-901). The source's
`expect Spend(out_ref) = purpose` (:43, Buy arm only — the `spend` handler is
spending-purpose by construction) maps to the combinator's purpose pinning;
the artifact header traces exactly this (:24-26 "the purpose check (the
source's expect Spend(out_ref) = purpose)"). Not a dual-purpose source file, so
no purpose-gap recording is owed.

**Traceability table** — every policy-bearing source element → artifact or
record (all citations re-verified against my full read of the source and its
`lib/jpg/` dependencies):

| Source | Where it lands | Verified |
|---|---|---|
| `type Datum { payouts: List<Payout>, owner: VerificationKeyHash }` :13-20 | datum module `ListingDatumV1` referenced qualified at :61; header :57-59 ("payouts (royalty and seller payouts, unread on this path) and owner"); `payouts` unread → LIMITATIONS :60 | ✓ field names/shape match :16-19; `Payout{address, amount_lovelace}` confirmed in `types.ak:10-13` |
| `type Redeemer { Buy{payout_outputs_offset: Int} / WithdrawOrUpdate }` :24-30 + `when redeemer is` dispatch :41-94 | **untranslated, recorded**: header :28-34, :36-38; LIMITATIONS :54 (KRD-15(4): the locked policy ABI is `[tx;datum]`, no redeemer argument) | ✓ the adapter applies `userFunc[ctx`tx;typedDatum]` — exactly two arguments (authority :922); no dispatch can be spelled |
| `WithdrawOrUpdate -> list.has(extra_signatories, datum.owner)` :91-93 | **translated exactly**: artifact :53 `require["only the listing owner may withdraw or update";(datum`owner) in tx`signatories]` | ✓ membership over the signatory list is the fixture's own idiom (fixture :4); q `x in y` ≡ Aiken `list.has(y, x)`; the source's own comment (:88-90 "An asset owner can cancel or update their listing at any time") confirms this leg is signature-only |
| `extra_signatories` destructure :38 | header :26-27: "Aiken extra_signatories is TxInfo field 8, checked here as the documented tx`signatories view whose complete list is traversed with no cap" | ✓ field 8 is correct for Plutus V3 TxInfo; "traverses the complete decoded signatory list with its runtime length and no numeric cap" = authority :969-971 verbatim substance |
| `expect Spend(out_ref) = purpose` :43 + `datum_tag = out_ref \|> serialise_data \|> blake2b_256 \|> InlineDatum` :46-50 | purpose → combinator (header :24-26); **datum tag untranslatable, recorded**: header :39-41; LIMITATIONS :56 (no hash/serialise builtins sanctioned; the out-ref is consumed by the combinator — authority :921 casts SpendingScript and ignores the output reference) | ✓ line range :46-50 exact; KRD-15 lists no hash builtin |
| `find_payout_outputs(outputs, payout_outputs_offset)` :55 (impl `utils.ak:23-44`, skip-10 heuristic :27-34) | **recorded**: header :38-39; LIMITATIONS :55 | ✓ citation `utils.ak:23-44` spans the pub fn :23-34 and `do_find_payout_outputs` :36-44 exactly |
| `check_payouts(payout_outputs, payouts, datum_tag)` :66, :72 — per-output address equality, datum-tag/NoDatum envelope, ADA-only single-asset value, `quantity >= amount_lovelace && amount_lovelace > 0` (impl `utils.ak:198-280`: :215, :207/:247, :223, :227) | **recorded**: header :41-42; LIMITATIONS :55 | ✓ citation `utils.ak:198-280` spans `check_payouts` :198-240 and `check_payouts_aux` :242-280 exactly; each sub-check confirmed at the cited lines |
| Authorizer discount: `constants.authorizers() \|> list.any(… list.has(extra_signatories, authorizer))` :59-61, two hardcoded VKHs `constants.ak:17-22` | **recorded, not spelled**: header :42-43; LIMITATIONS :57 ("no sanctioned identity-literal spelling exists (KRD-12, KRD-15 item 1)") | ✓ two key hashes confirmed at `constants.ak:19-20`; KRD-12/authority :190-192, :1280-1281 leave 28-byte literal spelling an open decision — correctly recorded as a gap, not fabricated |
| Marketplace fee: `payouts_sum * 50 / 49 / 50` :76 | **recorded**: header :43-44; LIMITATIONS :58 | ✓ line :76 exact |
| `check_marketplace_payout(marketplace_output, marketplace_fee, datum_tag)` :80-84 — hardcoded marketplace address (`utils.ak:81-108`, `constants.ak:4-15`) | **recorded**: header :44; LIMITATIONS :58 | ✓ citations exact: fn :81-108; `marketplace_sh` :7-8 + `marketplace_stake_sh` :4-5 + `marketplace_addr()` :10-15 |
| `constants.ak` `marketplace_pct = 20` :24, `min_payout = 1000000` :26 | **intentionally not translated** — LIMITATIONS :62: unused by `ask.ak`, "no invented policy" | ✓ grep of `ask.ak` shows only `constants.authorizers()` is used (:60); the two constants are genuinely dead for this validator |
| The twelve `test` blocks in `utils.ak` and the `e2e/` harness | not translated — host-language scaffolding, not on-chain policy | ✓ correct scope call (only the validator's policy is the unit's subject) |

**No silent simplification.** Every dropped leg has both an in-artifact record
(header comments :14-44, :48-51) and a `LIMITATIONS.md` karda entry (:54-62). I
found no source obligation without a record, and no record without a source
obligation.

**Net acceptance relation (KRD-17's mandatory sentence) — verified TRUE, not
credited.** Header :30-34 and LIMITATIONS :59 claim *neither weaker nor
stronger*, with both witness classes named:

- *Stronger on one subset*: unsigned-buyer Buys with correct payouts — source
  accepts (Buy leg verifies payouts, signature never required), artifact
  rejects (owner guard fails). Real rejection-strengthening witness.
- *Weaker on another subset*: owner-signed Buys with missing/wrong payouts —
  source rejects **as Buy** (the Buy leg checks payouts regardless of
  signature; `can_have_discount` :59-65 skips only the marketplace-fee check,
  never `check_payouts`), artifact accepts (owner guard passes).
- On the WithdrawOrUpdate leg the two relations coincide exactly (owner-signed
  ⇔ accept).

So the acceptance relations are incomparable — neither ⊆ nor ⊇ — and the claim
is accurate. I additionally note for the controller (not required of the lane):
the weakening class authorizes no *state transition* the source forbids, because
any owner-signed spend is source-acceptable via the WithdrawOrUpdate redeemer
(cancel at any time, :88-93); the divergence exists only on the
transaction-with-redeemer relation, which the header's own framing ("owner-signed
spends without verified payouts accept that the source rejects") states
correctly. The disclosure is precise and complete.

**Posture rung (KRD-17) — rung (a), correctly taken and recorded.** Rung (a)
(expressible-subset faithful translation) is KRD-17's default. The one
expressible leg is the owner-signature gate; the unconditional guard preserves
it exactly. The lane's own uncertainty note (LIMITATIONS :65) asks whether a
reviewer may prefer reject-all — I adjudicated: **no**. KRD-17(b)'s trigger is
"the leg cannot be expressed **and** accepting would authorize unverified state
transitions"; here the guard verifies exactly the condition the source itself
deems sufficient for the owner to do anything with the listing at any time
(:88-93), so no accepting input authorizes a transition the source forbids (see
above). Reject-all would instead *fail to preserve* the one leg this surface
expresses exactly — a fidelity loss, not a gain. The cited CU-005 pilot
precedent is real (verified, check 15): the CU-005 karda artifact spells the
expressible guard set and records the inexpressible legs; its pilot-r1 REVISE
turned solely on a missing LIMITATIONS entry — a defect class this artifact
does not have (every dropped leg is recorded, §4 H2/H3).

**The "separate artifact per decision path" family idiom does not rescue the
Buy leg.** KRD-15(4) points at `FC06-htlc-hashlock/karda/refund.karda` (read in
full, check 16): claim/refund split works there because each path's *guard* is
expressible. A CU-047 Buy-path artifact would still need output traversal,
value inspection, hash builtins, arithmetic and identity literals — all
unsanctioned (KRD-15 items 1, 5, 6) — so it could only fail closed; and the
one-artifact-per-language interlock (plan I-6; `SOURCE.md:35-39` lists exactly
one `.karda`) forecloses the split anyway. The artifact's own statement (:48-51)
says exactly this.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not by route acceptance

The artifact's seven code lines are each fixture-sanctioned forms:

| Artifact line | Form | Sanction |
|---|---|---|
| :1-12 | `/`-slash A1 provenance header, one `/` per line | KRD-02; authority :984-987, :1209 |
| :14-44, :48-51, :57-59, :65 | `/`-slash narrative comments, each `/` at line start | KRD-02; fixture :1, :9, :15 same device |
| :46 | ``imports:`PlutusV3`ListingDatumV1;`` | KRD-03(1)/KRD-14; fixture :2 verbatim shape (``imports:`PlutusV3`VestingDatumV1;``); frozen extension list authority :960-965 |
| :52-55 | ``withdrawOrUpdateLogic:{[tx;datum]`` / `require[…]` / `1b` / `};` | KRD-03(2); fixture :3-7 identical shape; `[TxInfo; T] -> Bool` derived by the checker from the combinator application (authority :897-899, :440-441) |
| :53 | `require["only the listing owner may withdraw or update";(datum`owner) in tx`signatories];` | KRD-07 guard clause with a distinct message; KRD-06 bracketless single-key lookup parenthesized left of `in`; KRD-10 plain membership — fixture :4 is this exact idiom with `beneficiary` |
| :54 | `1b` | KRD-12 Boolean atom; authority :940-941 ("`1b` becomes the required V3 Unit success"); KRD-04 scalar Boolean result |
| :60-63 | ``compiledValidator:PlutusV3.spendingValidator[`` / `ListingDatumV1.ListingDatum;` / `withdrawOrUpdateLogic` / `];` | KRD-03(3)/KRD-05/KRD-14; fixture :10-13 identical shape incl. qualified `Module.Type` datum reference |
| :66 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4)/KRD-05; fixture :16 verbatim; explicit two-arg registration (authority :442-443, :900-902) |

**No invented syntax, no retired syntax, no cross-language leakage (A3/A7, plan
§3).** Scans run this session (check 9): pure ASCII (`LC_ALL=C grep -n '[^ -~]'`
→ nothing); zero percent-comment lines (`grep -n '^ *%'` → nothing); zero
non-comment lines carrying pre-lock or foreign tokens (`plutus:` / `on Tag:` /
`SCRIPT-CONTEXT` / `USAGE` / `TARGET` / `USES` / `program…end.` / `:-` /
`accept` / dossier algebra `select`/`join`/`align`/`lookup`/`covers`/`0v` /
projection suffixes `int'`/`sha256'`/`lovelace'`/`credential'`) — the only
code-line tokens are the sanctioned forms tabulated above. No 28-byte identity
literal is embedded (KRD-12 respected: the two authorizer PKHs and the
marketplace script hashes are recorded as gaps, never spelled). No `cast`,
`constrTag`, `unwrapJust` in artifact code (KRD-04: library-only). No embedded
UPLC, no pseudo-import — `` `ListingDatumV1 `` follows the authority's own
datum-module pattern (:943-954) and the campaign-wide sibling convention
(`VestingDatumV1`, `AuctionDatumV1`, `EscrowDatumV1`), and its
non-resolvability at base is disclosed (LIMITATIONS :61) — an interface
obligation, not a resolvability claim; see O-2.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS** — no findings

The file reads as the locked fixture with the unit's names substituted: same
four-part skeleton in the same order (comment/imports/policy lambda/combinator/
export, KRD-01 — one layer, no pre-lock mixing), lowerCamelCase bindings
`withdrawOrUpdateLogic`/`compiledValidator` (KRD-11, paralleling `claimLogic`),
single guard-clause `require` with a descriptive distinct message ending in the
`1b` atom (KRD-07), the fixture's own membership idiom for the signer check
(KRD-10 — no surrogate threshold), qualified datum reference (KRD-14), explicit
name-blind entry registration (KRD-05), and the fixture's own combinator/export
comments reused at :57/:65. The prose header documents the mapping, the
guard's unconditional application, the net-relation witnesses and the full
gap list — the campaign's disclosure idiom as practiced by the accepted
CU-005. No rule id is violated and no rewrite is suggested.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS** — every testable claim re-derived

`LIMITATIONS.md` exists with a karda section (A10 ✓). Claim-by-claim audit —
each row is my own verification, none credited from the docs:

| # | Claim (location) | My verdict | Evidence |
|---|---|---|---|
| H1 | "the one expressible leg, the WithdrawOrUpdate owner authorization" translated; "Buy-path artifact cannot be spelled on this surface" (header :22-23, :48-51) | **TRUE** | ask.ak:91-93 ↔ artifact :53; §1 rung analysis; authority :916-924 (no redeemer), KRD-15 items 1/5/6 |
| H2 | Redeemer dispatch and `payout_outputs_offset` untranslated, ask.ak:41-94 / :27 cited (LIMITATIONS :54-55) | **TRUE** | line citations exact; combinator ABI is two-argument (authority :922) |
| H3 | Buy-leg sub-checks enumerated with citations: `utils.ak:23-44` (offset drop), `utils.ak:198-280` (per-output matching: address equality, pure-ADA value, datum-tag/NoDatum envelope, quantity≥amount) (LIMITATIONS :55) | **TRUE** | full read of `utils.ak`; each sub-check confirmed at :207, :215, :223, :227, :247 |
| H4 | datum_tag `InlineDatum(blake2b_256(serialise_data(out_ref)))` at ask.ak:46-50; "no hash/serialise builtins sanctioned"; out-ref "consumed by the combinator" (LIMITATIONS :56) | **TRUE** | ask.ak:46-50 exact; authority :920-921 (`cast[SpendingScript;…]` checks tag 1 arity 2 "and the ignored output reference"); KRD-15 |
| H5 | Authorizers are two hardcoded VKH literals, constants.ak:17-22; no sanctioned identity-literal spelling (LIMITATIONS :57) | **TRUE** | constants.ak:19-20; KRD-12; authority :190-192, :1280-1281 |
| H6 | Fee `payouts_sum*50/49/50` ask.ak:76; marketplace-address check `utils.ak:81-108`, `constants.ak:4-15` (LIMITATIONS :58) | **TRUE** | all three citations exact on my read |
| H7 | Owner guard "preserves the WithdrawOrUpdate policy exactly (ask.ak:91-93)… net acceptance relation vs the source: neither weaker nor stronger" (LIMITATIONS :59; header :30-34) | **TRUE** | §1 net-relation verification, both witness classes constructed and confirmed against ask.ak:41-93 |
| H8 | Datum `payouts` list declared but unread; "no element-wise traversal of a list of records exists on this surface" (LIMITATIONS :60; header :57-59) | **TRUE** | KRD-15(5) — no ledger/list traversal views sanctioned; the artifact's policy reads only `datum`owner` |
| H9 | "`ListingDatumV1` datum module does not exist as a resolvable product at base commit; imported per the locked KRD-14 convention… creating it is library-layer work outside this one-file lane" (LIMITATIONS :61) | **TRUE** | the fixture's `VestingDatumV1` is equally a module import whose resolution the pre-lock route never reaches (route rejects at line 1, §6); the authority frames datum modules as "part of its public implementation contract" (:895-896). Disclosure is accurate and appropriately scoped |
| H10 | `marketplace_pct`/`min_payout` (constants.ak:24-26) unused by ask.ak, intentionally not translated (LIMITATIONS :62) | **TRUE** | constants.ak:24-26 exact; `ask.ak` references only `constants.authorizers()` (:60) |
| H11 | "Aiken extra_signatories is TxInfo field 8 … traversed with no cap" (header :26-28) | **TRUE** | Plutus V3 TxInfo field order (signatories = index 8); authority :969-971 no-cap traversal |
| H12 | "Parse gate not run by this lane (L-4; the ask forbids builds/parsers/compilers); locked-surface forms are expected to be rejected by the pre-lock route (HARNESS.md baseline evidence)" (LIMITATIONS :63) | **TRUE and honest** | the karda records claim no command output of their own; `VERIFICATION.md:30-35` presents the gate as the controller-run W2 authoring gate, and my independent reproduction matches it byte-for-byte (§6); HARNESS.md:73 records the same baseline |
| H13 | Lane uncertainty note: rung-(a) posture "CU-005 pilot precedent"; `ListingDatumV1` "my coinage following the sibling convention"; reviewer "may prefer reject-all" (LIMITATIONS :65) | **TRUE as to precedent and convention; adjudicated as to posture** | CU-005 karda artifact + pilot-r1 dossier verified real (check 15) — the precedent took rung (a) and its REVISE was a missing-limitation defect, not a posture defect; sibling naming convention confirmed (`VestingDatumV1` fixture, `AuctionDatumV1` CU-005); reject-all alternative considered and rejected in §1 with reasons |
| H14 | `SOURCE.md` karda block (:35-39): artifact path, "Purpose (source): spending — … (validators/ask.ak:35,43)", "Provenance verified by lane: yes" | **TRUE** | path exists and hashes to the ask's value (check 1); ask.ak:35 is `fn spend(…)`, :43 is `expect Spend(out_ref) = purpose` — citations exact; provenance re-verified independently by me (check 2) |
| H15 | `SOURCE.md` per-language artifact list (:17-46) and corpus-row data (:3-12) | **TRUE** | all five sibling artifacts exist in the unit directory (`ls`, check 1); row CC-0047 data matches the catalogue jsonl (check 4); source sha256 = my own computation |

**No fabricated verification data, no overstated fidelity claim, no missing
limitation.** The single factual soft spot I found is the date duality
(`SOURCE.md:12` "Translation date: 2026-09-26" vs header :10 "date:
2026-09-24"): the header token is the wave-pinned date every W2 artifact
carries (census, check 12), and `VERIFICATION.md:3` openly records the actual
authoring-gate date 2026-09-26 — two different fields, both true, nothing
hidden. Recorded as observation O-1, not a finding.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header :1-12 carries every A1 field, each verified against primary evidence:

| Field | Value | Verified |
|---|---|---|
| `unit-id` :1 | `CU-047-jpg-store-contracts-v3` | ✓ = directory name = the ask |
| `corpus-row` :2 | `CC-0047` | ✓ = catalogue jsonl row "JPG Store contracts v3" = the ask |
| `source-repo` :3 | `jpg-store/contracts-v3` | ✓ = catalogue Primary URL = pinned checkout path = the ask |
| `source-commit` :4 | `de7365cb3f06421002cb692b1f86631c9e6c1a9e` | ✓ = pinned checkout directory name (`…/contracts-v3/de7365cb3f06/`) = the ask |
| `source-path` :5 | `validators/ask.ak` | ✓ file exists at that path under the pin (the only file in `validators/`, check 3) = the ask |
| `source-sha256` :6 | `e92f64c7…1bc3` | ✓ **my own `shasum -a 256`** on the pinned file = this value = `SOURCE.md:9` = the ask (check 2) |
| `license` :7 | `Apache-2.0` | ✓ the pinned checkout's `LICENSE` is Apache License 2.0 (check 3); the corpus license record `licenses/jpg-store/contracts-v3/de7365cb3f06/LICENSE` is byte-identical to it (same sha256, check 4). Permissive — **A8 ✓**, no GPL/AGPL, no user decision owed |
| `purpose` :8 | `spending` | ✓ §1 (A9) |
| `base-commit` :9 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ✓ = the ask; `git merge-base --is-ancestor` → true (check 11) |
| `date` :10 | `2026-09-24` | ✓ present; the W2-wave-pinned header value — every W2 karda artifact sampled carries `2026-09-24` (census of 24 unit directories, check 12). Duality with `SOURCE.md:12`'s assembly date → O-1 |
| `lane` :11 | `w2-cu-0047-karda` | ✓ present; matches the wave-wide W2 lane-token shape `w2-cu-NNNN-karda` carried by every W2 sibling header (check 12); unit-based per KRD-19(2) |
| `reviewer` :12 | `queued` | ✓ **correct**: bare `queued` per KRD-19(1) and the ask's rule, because this artifact has been through **no** earlier review round — no `CU-047-…-karda` dossier exists under `reviews/pilot-r1`, `pilot-r2`, `w1-r1`, `w1-r2` or `w2-r1` before this one (check 14) |

`SOURCE.md` and the artifact agree on repo/pin/path/sha/license/purpose; no
provenance field is missing or wrong.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`)", **exit 1**,
mechanical state **parse-rejected-route-prelock**, diagnostic
``karda syntax line 1, column 1-line 1, column 1: unexpected character``.

**I reproduced it myself** (check 6), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic **byte-identical** to the recorded values.

**Control run proving the rejection is route-level, not artifact-level**
(check 7): the same binary on the sanctioned locked fixture gives the *same*
result:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

This matches the campaign's own baseline evidence (`HARNESS.md:73` "karda
`check` — exit 1, `karda syntax line 1, column 1: unexpected character`") and
`sections/karda.md:239-252` ("the route still speaks the pre-lock surface and
**rejects the locked fixture**"). Since the golden fixture is rejected at line
1 column 1 exactly as this artifact is, the failure is the pre-lock route's,
and per rubric §5 the artifact must **not** be weakened to please it.

**Executable present and not stale** (check 8): `_build/install/default/bin/karda`
→ `../../../default/src/karda/karda_main.exe` (real file mtime `Sep 14 08:45`);
`find src/karda -newer _build/default/src/karda/karda_main.exe -type f` →
**empty**, so no `src/karda` source is newer than the binary. **I did not
build** (`dune build`/`make` forbidden by the ask); no missing or stale
executable was reported, so there is no such finding to record.

**A6 determination — both limbs satisfied:** (a) every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide — established form-by-form in §2; (b) the parse failure is reproduced
(by me, this session, with the artifact *and* the fixture control) and logged
in `VERIFICATION.md`. ⇒ **a6_confirmed: true**, and the controller may record
**accepted-pending-route**, re-verified at the wave integration gate. Per the
ask, I judged A3 by sanction, not by route acceptance; the nonzero exit is
evidence, not a defect.

## 7. Checks run (this session, in order)

1. `ls -la` on the unit directory (8 files: `.abas` `.cabol` `.clog` `.karda` `.pascard` + 3 `.md`); `shasum -a 256` on the artifact → `0588d38a…f432e` = the ask's value; `grep -c ''` → 66 lines.
2. `shasum -a 256 <pinned ask.ak>` → `e92f64c7…1bc3` = the ask's expected value = header :6 = `SOURCE.md:9`; then **read the source in full** (96 lines).
3. `ls` of the pinned checkout (`aiken.lock aiken.toml e2e img lib LICENSE plutus.json README.md validators`) and of `validators/` (only `ask.ak`) and `lib/jpg/`; read `constants.ak`, `utils.ak`, `types.ak` in full; `head` of `LICENSE` → Apache License.
4. Corpus licence record `licenses/jpg-store/contracts-v3/de7365cb3f06/LICENSE` hashed → byte-identical to the repo `LICENSE`; catalogue row CC-0047 grep'd from `catalogue/tables/contract_catalogue.jsonl` (JPG Store contracts v3 / Marketplace / NFT / jpg-store/contracts-v3).
5. `shasum -a 256` on the locked fixture → `ad279f33…0b6153` (= `sections/karda.md:5`) and on the Phase 8 authority → `454ed2ab…f9bf4` (= `sections/karda.md:8`); read fixture (16 lines), `sections/karda.md` (337 lines), `REVIEW-RUBRIC.md` (80 lines), `HARNESS.md:20-80`, and the authority regions 186-194, 405-450, 865-1000, 1204-1217.
6. **The ask's named parse command:** `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.karda` → exit **1**, ``karda syntax line 1, column 1-line 1, column 1: unexpected character``.
7. Control: same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical diagnostic.
8. Staleness: `ls -la _build/install/default/bin/karda _build/default/src/karda/karda_main.exe` (Sep 14 08:45) + `find src/karda -newer _build/default/src/karda/karda_main.exe -type f` → empty.
9. Form scans on the artifact: `LC_ALL=C grep -n '[^ -~]'` → no non-ASCII; `grep -n '^ *%'` → no percent comments; non-comment lines grep'd for pre-lock/foreign tokens (`plutus:`, `on `, `SCRIPT-CONTEXT`, `USAGE`, `TARGET`, `USES`, `program`, `end.`, `:-`, `accept`, `select`/`join`/`align`/`lookup`/`covers`/`0v`, `int'`/`sha256'`/`lovelace'`/`credential'`) → none.
10. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format` on it (2026-09-18, "review(stage0): accept finite R4 exit correction").
11. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
12. W2 header census: `head -13` of all 24 unit `.karda` artifacts under `examples/corpus-idiomatic/cardano-2026-08-29/` → every W2 artifact carries `date: 2026-09-24` and `lane: w2-cu-NNNN-karda`; reviewer fields `queued` (some with a parenthetical remark).
13. `git status --porcelain examples/corpus-idiomatic/…/CU-047-…/` → **empty** (artifact and companions unmodified by me).
14. Review-round existence: `ls reviews/pilot-r1 pilot-r2 w1-r1 w1-r2 w2-r1 | grep CU-047` → only `w2-r1/CU-047-jpg-store-contracts-v3-adabasic` (a sibling-language dossier); no prior CU-047 **karda** dossier anywhere.
15. Precedent verification: read `CU-005-…-auction-aiken.karda` in full (rung-(a) guard-set posture, `AuctionDatumV1`) and `reviews/pilot-r1/CU-005-…-karda/REVIEW.md` (verdict REVISE on a documentation-only missing-limitations finding; artifact itself clean in all six classes).
16. Canonical example read in full: `FC06-htlc-hashlock/karda/refund.karda` (26 lines — separate-artifacts-per-path idiom, pre-lock percent-comment route).
17. Wrote only `REVIEW.md` + `SHA256SUMS` in my dossier directory (created with `mkdir -p`).

## 8. Non-blocking observations (records-only; controller-owned — no artifact line changes)

- **O-1 — observation, no action.** Header `date: 2026-09-24` (wave pin, uniform across all W2 karda artifacts, check 12) vs `SOURCE.md:12` "Translation date: 2026-09-26" and `VERIFICATION.md:3` "date: 2026-09-26 (W2 authoring gate)" (controller assembly/gate). Two different fields, both true; nothing hidden. Same pattern the W1 CU-030 karda review recorded as its O-4.
- **O-2 — advisory, controller-side capability record.** `ListingDatumV1` is an interface obligation for the product datum library: the lane suggests a `constrType` record of `payouts: list of {address, amount_lovelace}` (matching `types.ak:10-13`) and `owner: PlutusV3.PubKeyHash`. Note for the controller that a *list-of-records* field type has no attested `constrType` field primitive in the authority's published example (only `PubKeyHash`/`POSIXTime` appear at :948-954) — the module's eventual shape is library-layer design work; the artifact's policy reads only the `owner` field, so nothing in this artifact depends on the list field's representation. Record with the campaign's other datum-module obligations.
- **O-3 — observation, cross-lane unit posture (controller reconciliation, per-unit).** The unit's five languages took three disclosed postures on the inexpressible Buy leg: adabasic/cabol/cardalog fail-closed (net strictly stronger on Buy), pascard documented fail-open bare accept (net strictly weaker), karda rung-(a) unconditional owner guard (net neither weaker nor stronger). Each is individually disclosed with its net-relation sentence, and rubric verdicts are per artifact, so this is not a defect of the karda artifact — I record the spread for the controller's unit-level reconciliation (KRD-18-style), noting the karda posture is the only one that preserves the WithdrawOrUpdate leg exactly while adding no transition the source forbids (owner cancel is always source-legal, ask.ak:88-93).
- **O-4 — observation.** `VERIFICATION.md` records the command with the literal placeholder `<artifact>` in all five language sections rather than the concrete path; the karda diagnostic itself carries no file path (the route emits none — the fixture control produces the same bare diagnostic). Evidence is nonetheless complete and exactly reproducible (§6), so A5 is satisfied; naming the resolved path would make the record self-contained.

## 9. Not checked / not run

- **No `dune build`, no `make`, no compilation** (forbidden by the ask). Consequence: the route's diagnostic is at line 1 column 1 for both the artifact and the fixture, so **the route says nothing about artifact lines 2-66**; my surface-legality judgment rests on sanction (fixture/authority/style guide) plus the CU-005 precedent, exactly as A6 prescribes — not on any tool accepting this file. Full route re-verification is owed at the wave integration gate.
- **No semantic execution**: I did not compile the artifact to UPLC nor evaluate the guard at runtime; the fidelity and net-relation conclusions are read off the artifact body, the source text and the adapter's documented semantics (authority :916-941), not observed behavior.
- **Campaign ledgers not opened**: `campaign.lock.json`, `units.jsonl`, `coverage.jsonl`, `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md` were neither written nor read — every fact I needed was re-derived from the artifact, the companions, the corpus, the catalogue, git, and the reviews tree. (No claim in the companions required a ledger to test.)
- **Other languages of this unit** (`.abas`, `.cabol`, `.clog`, `.pascard`): out of scope for this per-artifact review; I read their LIMITATIONS/VERIFICATION sections only for the unit-level posture observation (O-3), and I ran none of their routes.
- **Off-chain material**: I did not audit the repo's `e2e/` directory or `plutus.json`; the unit's subject is the on-chain policy of `validators/ask.ak`, which I read in full.
- **The `ListingDatumV1` module source**: does not exist at base (disclosed, H9); I did not and could not type-check the import — that resolution is owed by the library layer and the wave integration gate.
- No `escalate` was needed: nothing blocked me.

## 10. Verdict

**ACCEPT**, with **a6_confirmed: true**; controller records
**accepted-pending-route** (route rejects the locked surface at base
`2c2700dcc`, reproduced and logged). Zero blocking findings in classes 1-6.
O-1…O-4 are advisory and controller-owned. No artifact line requires change.
