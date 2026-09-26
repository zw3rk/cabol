# VERDICT: REVISE — CU-205-donation × cardalog (W2 round 1)

**a6_confirmed: true.** The policy translation is faithful (class 1: every
policy-bearing element traced or recorded), every form on the surface is
authority-sanctioned (class 2: zero findings), the LD-D3 mode/determinism
declarations survive a per-predicate audit, the honesty record survives a
claim-by-claim audit of SOURCE.md / LIMITATIONS.md / VERIFICATION.md (class 4:
zero findings in the companions), and I reproduced the recorded parse rejection
byte-identically (class 6). REVISE is forced by two record-accuracy findings in
the artifact's own commentary — **F-1** (class 1, repairable: `.clog:132`
claims the four key constants are "in source order"; they are in alphabetical
order, not the source's declaration order) and **F-2** (class 1, minor:
`.clog:22` cites `helios.js:22050-22053` for the EnumStatement declaration-index
registration, whose load-bearing loop sits at 22054–22055, just outside the
cited window). Both corrections are one-line header edits; nothing semantic
changes, the sha256 changes, the controller re-runs the mechanical gate (the
module line 94 is untouched, so the recorded `:94:27-94:27 invalid character
'['` diagnostic is expected to persist). On application this artifact should be
recorded **accepted-pending-route** (rubric §5, plan A6). No class-4 REJECT
trigger: nothing is fabricated, overstated, or concealed — every substantive
claim I could test checked out against the vendored sources.

Three wave-systemic header items (date token, lane-id zero-padding,
reviewer-field annotation) are routed to the controller as **observations**
(O-1..O-3, §7), not scored as per-artifact findings, per the campaign's own
disposition of these exact item classes (see §7 evidence).

---

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), **fresh
  context**, reasoning **max** — review provider per the user's 2026-09-24
  third substitution (CLAUDE.md); dossier date token 2026-09-22 per the ask
  (workstation clock at run: **2026-09-26**); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; **W2 review round 1** (campaign
  plan T-21). I am not the authoring lane; I never saw a translator self-report
  (none is in the repo; the companions are controller-assembled and were
  audited, not credited).
- **Writes:** only this dossier directory
  (`…/reviews/w2-r1/CU-205-donation-cardalog/`: `REVIEW.md`, `SHA256SUMS`),
  created with `mkdir -p`. No campaign ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` — ledgers were **read
  only**, never written). No `src/`, `test/`, `examples/`, `Makefile`, or
  locked-surface-migration file modified. The artifact and its companions are
  unmodified by this review. Corpus was read and hashed only, **never
  executed**. **No `dune build`, no `make`** — the parse route was run via the
  pre-built `_build/install/default/bin/cardalog` (symlink to
  `../../../default/src/cardalog/cardalog_main.exe`, present since Sep 13).

## Material reviewed

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog`
  — 165 lines, sha256 `ac82fed8dbaa7ae4e02c56c89276a3ce7a95e668fba754e55be33aa697e4ec3e`
  (my own `shasum -a 256`) = the hash the ask names = the coverage.jsonl
  `artifact_sha256` for the CU-205-donation/cardalog row.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` in the same directory, all read in full.
- **Corpus source of record, read in full:**
  `…/repositories/lley154/helios-examples/186166e1a8df/donation/contracts/donation.hl`
  (77 lines), sha256 `51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c`
  (my own `shasum -a 256`) = the ask's expected hash.
- **Vendored compiler evidence:** `…/donation/src/helios.js` (36 081 lines,
  sha256 `8661eada61a2e6b1183a2777a9a027c8062f1af565465704737d3ac42c68330c`),
  seven line-citations spot-checked (§4); `…/donation/package-lock.json`.
- **Style authorities:** `sections/cardalog.md` (CLG-01..CLG-19), the locked
  fixture `test/family/locked_fc01/family_vesting_claim.clog` (sha256
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — my own
  recompute, matches the style guide's recorded digest), the Phase 8 authority
  (`PHASE8-DESIGN-ACTIONS.html`, sections `fc01-cardalog`, LD-D1..LD-D4, FAM-2,
  coverage — extracted and read), FC00–FC07 canonical cardalog examples
  (FC05 `dispatch.clog` read in full; FC03/FC06 greps), and
  `REVIEW-RUBRIC.md` (six classes, verdict law, §5 surface-baseline caveat).
- **Calibration (campaign records, not translator material):** sibling w2-r1
  dossiers (CU-006, CU-123, CU-139 cardalog), CU-164 w1-r1 cardalog dossier,
  `corpus-idiomatic/cardano-2026-08-29/STATUS.md` and `coverage.jsonl` (read
  only), accepted precedent artifacts CU-017/CU-025/CU-026/CU-040/CU-204 `.clog`.

---

## 1. Fidelity (blocking) — one finding (F-1); substance otherwise PASS

Source: `spending vesting` (donation.hl:1), 3-field Datum (:3-7), 2-member
Redeemer enum (:9-12), four PKH consts (:15-27), SPLIT=90 (:31), minAda=1000000
(:34), version=2 (:37), `getDonationAmt` (:39-47), Spend arm (:54-66), Refund
arm (:67-74), five `.trace` wrappers (:63-73). Every element traced:

| Source element | Artifact treatment | Verdict |
|---|---|---|
| :1 `spending vesting` | `spending_script(_TxOutRef, just(...))` in the clause head (:153-159); entry named `donation/1` with the name-independence disclosure (header :14-17, LIMITATIONS :40 — CLG-03: "Entry selection remains independent of the atom") | preserved, never swapped (A9) |
| :3-7 Datum fields in order, incl. the `adaUsdPrce` typo (:6, sic) | `donation_datum(OrderAmount, _OrderId, _AdaUsdPrce)` (:158-159) — source field order, typo preserved, unread fields named ignores (CLG-04/05) | faithful |
| :9-12 Redeemer Spend/Refund | `spend_tag(0). refund_tag(1).` (:129-130) — declaration-order tags, grounded in the vendored compiler (`this.#members[i].registerParent(this, i)`, helios.js:22054-22055; app pins @hyperionbt/helios 0.11.2, package-lock.json:3367-3368 — both verified, §4) | faithful |
| :15-27 four PKH consts (56-hex each) | `pkh/1` facts (:133-140) — **byte-exact set match** (my grep-extract diff of all four literals, source vs artifact) | faithful literals; **order claim false → F-1** |
| :31-34 SPLIT=90, minAda=1000000 | recorded in header prose (:30-31, :86-88) and LIMITATIONS :41; **no numeral `90` or `1000000` anywhere outside `%` comments** (my grep) — no fabricated use | recorded |
| :37 version=2 | dropped — never read by the source policy; disclosed (header :88-89, LIMITATIONS :42) | recorded |
| :39-47 `getDonationAmt` (`(o*(100-SPLIT))/100` floored at minAda; integer division verified at helios.js:24854 `__core__divideInteger`) | not translated; the arithmetic-construction gap recorded (header :30-39, LIMITATIONS :35); the wave census citation is accurate (CU-025.clog:39-40: "no arithmetic construction form (only ground comparisons are attested, CLG-07)"; CU-026.clog:65 — my greps) | recorded gap |
| :54-66 Spend arm (DN1 admin signature; DN2 first output to merchant == lovelace(merchantAmt); DN3 first output to donor == lovelace(donationAmt)) | **fail-closed** (CLG-17(b)): `spend_tag/1` fact kept, no selector and no clause selects it (:151-152) — every Spend redeem rejects by no-solution (LD-D1). Reasoning verified sound: the amount legs need `*`, `-`, `/`, and a `max` over the datum — none attested (CLG-07 attests only ground comparisons; `sum/3` over `tx_output/2` yields a total, never a computed target that is not a literal); the residual expressible check (admin signature alone) would accept exactly the arbitrary fund redirects the amount legs exist to prevent — the CLG-17(b) rung, and the cited CU-017 precedent is accurate (`deposit_tag(0).` kept at CU-017.clog:52, selectors exist only for cancel/complete at :56-57 — my read) | recorded, correct rung |
| :67-74 Refund arm (DN4 admin; DN5 first output to refund key == lovelace(orderAmount)) | expressible subset as the guarded clause (:153-165): `selected_refund`, `admin_key` + `tx_signer`, `refund_key` + `tx_output(Refund, OrderAmount)`; the two inherent weakenings ((i) head-of-filtered-list vs any-matching-output; (ii) whole-Value equality vs lovelace-integer amount) disclosed with vendored line evidence, all verified (§4). Superset direction verified: every source-accepted refund's head output satisfies `tx_output/2` — all source accepts pass, plus the two disclosed classes | faithful + disclosed weakenings |
| :63-73 five `.trace("DN…")` wrappers | dropped — instrumentation returning its Bool unchanged (verified: each wraps one `&&` conjunct); the CU-204 treatment, disclosed (header :89-91, LIMITATIONS :43) | recorded |
| no validity-interval constraint in source | none added (header :91-92) | faithful |
| Net acceptance relation (CLG-17 mandatory sentence) | stated per arm in header :65-70 and LIMITATIONS :38: Spend arm strictly STRONGER (all rejects), Refund arm WEAKER (superset), neither direction extends to the other — accurate against my own subset analysis above | present and true |

**F-1 (class 1, record accuracy; repairable).** `.clog:132`:
`% The four source key constants in source order (source lines 15-27).` —
**false**. The source declares them MERCHANT (:15), DONOR (:19), REFUND (:23),
ADMIN (:27); the artifact lists `admin_key` (:133), `donor_key` (:135),
`merchant_key` (:137), `refund_key` (:139) — alphabetical order, not source
declaration order (and not the order of first use in `main`, which is
merchant :60, donor :61, admin :63, refund :70). All four literals are
byte-exact, so the fidelity substance is intact; the artifact's documented
source mapping is not. The campaign scores false record claims at REVISE
(pilot-t17 §5 false fail-closed claim; w2-r1 CU-139 false precedent-status
claims). **Correction (either):** reword `.clog:132` to drop the order claim
(e.g. `% The four source key constants (source lines 15-27), listed
alphabetically.`), or reorder the facts to merchant/donor/refund/admin so the
comment becomes true. One line; no semantic effect (fact order is
insignificant in a Horn program).

**F-2 (class 1, minor; citation precision).** `.clog:21-22` grounds the
Spend=0/Refund=1 tag assignment in "vendored compiler EnumStatement registers
members with their declaration index, donation/src/helios.js:22050-22053".
Verified: the EnumStatement constructor spans 22049-22057; the registration
loop `for (let i = 0; …) { this.#members[i].registerParent(this, i); }` sits
at **22054-22055**, just past the cited window (which covers the constructor's
field assignments). The claim is substantively true; the window omits the
load-bearing lines. **Correction:** `.clog:22` → `helios.js:22049-22056` (or
`22054-22055`). Six of the seven vendored citations in this header are
line-exact (§4); fix the seventh while the header is open.

## 2. Surface legality (blocking) — PASS (zero findings)

Every form in the artifact is sanctioned; nothing invented, nothing foreign:

- **Directive skeleton** (:94-100) — `module/2`, `use_module/1` ×2 (schema +
  datum modules), `plutus(v3)`, `export_validator/1`,
  `traversal_bound(tx_signer/2, signatories_of(1))` — fixture-exact
  (locked fixture :1-7; CLG-02). The datum module `donation_datum_v1` and the
  `donation_datum/3` constructor follow the fixture's `vesting_datum_v1` /
  `vesting_datum/2` pattern; product-schema pending-route status disclosed
  (header :77-80, LIMITATIONS :39; CLG-15 row "product schema modules" → A6).
- **LD-D3 directive declarations** (:106-126) for the eight local relations —
  the authority-sanctioned Prolog-shaped forms (LD-D3; CLG-12), with the
  CLG-12-required LIMITATIONS note present (:39). **Per-predicate mode audit
  (the w2-r1 CU-123 F-1 class of check):** `spend_tag/1`, `refund_tag/1`
  declared `integer, in, semidet` — `refund_tag(Action)` (:144) is called with
  `Action` ground (bound by `tx_redeemer_constr` :143); `spend_tag` uncalled
  (disclosed). `admin_key/donor_key/merchant_key/refund_key` declared
  `payment_key_hash, out, semidet` — facts producing values; the two call
  sites (:162, :164) bind fresh variables, `out` satisfied.
  `selected_refund/1` declared `integer, out, semidet` — produced by
  `tx_redeemer_constr` (out per the FC05 declaration), tested by `refund_tag`
  (in); conjunction `semidet` ∘ `semidet` → `semidet`, coherent. No `in`
  argument is ever unbound at a call (LD-D3's reject list), no negation, no
  false determinism. No repetition of imported relations (LD-D3 honored).
- **Tag-dispatch idiom** (:129-130, :142-144) — FC05 `dispatch.clog:17-21`
  pattern, correctly modernized from Mercury `pred` declarations to LD-D3
  directives (CLG-12). `tx_redeemer_constr/1` is pre-lock attested (FC05
  dispatch :6, :20) and disclosed pending-route.
- **`pkh/1` constant facts** (:133-140) — LD-D4 typed constructor in typed
  predicate positions; all four exactly 56 hex chars (verified). No free-atom
  identities (FAM-2's rejected form absent).
- **Clause head** (:153-159) — `script_context/3`, `spending_script/2`,
  `just/1`, `donation_datum/3` deep pattern — the locked boundary form
  (CLG-03/04; Phase 8 LD-D1 "Head mismatch is ordinary clause failure").
  Named ignores `_Redeemer`, `_TxOutRef`, `_OrderId`, `_AdaUsdPrce` each occur
  exactly once — no shared-variable rebinding (CLG-05/LD-D1).
- **`tx_signer(TxInfo, Admin)`** (:163) — fixture spelling (CLG-06), both
  arguments ground at the call (TxInfo from the head, Admin from `admin_key`
  :162).
- **`tx_output(Refund, OrderAmount)`** (:165) — pre-lock attested relation
  (FC05 `dispatch.clog:11,22`), disclosed pending-route (header :52-53,
  LIMITATIONS :39). Called with both arguments ground — an existence test;
  LD-D3's reject list ("unbound input, unsafe negation, false determinism, an
  enumeration without an explicit bound") targets **user declarations** and
  unbound **in**-mode arguments; imported relations carry their own checked
  signatures. No `traversal_bound` functor for output enumeration is attested
  anywhere (my repo-wide grep: `signatories_of(1)` is the only bound form in
  every `.clog`); every corpus artifact using `tx_output/2` (CU-018, CU-117,
  CU-040, CU-024, CU-212) declares only the signer bound — the artifact
  matches the attested convention; inventing an `outputs_of` form would
  violate CLG-15.
- **Comments** — percent comments only, one `%` per line (CLG-01); no
  `/* */`, no `#`, no q-slash.
- **Absent forms** — no cut, `->`, `;`, `once/1`, `findall/3`, negation,
  aggregates, comprehensions, dossier draft forms, Mercury syntax, embedded
  UPLC, pseudo-imports (A7). Repo-grep clean per CLG-15's attestation method.

The route's rejection of the artifact is therefore A6 evidence, not a legality
defect (§6): every rejected form is fixture/authority/pre-lock sanctioned.

## 3. Idiomaticity (quality) — PASS (zero findings)

Reads like the locked fixture plus the FC05 dispatch idiom: lowercase
snake_case predicates and module (`cu205_donation`), `name/arity` indicators,
uppercase variables carrying meaning (`TxInfo`, `OrderAmount`, `Admin`,
`Refund`), policy-descriptive predicate names (`spend_tag`, `selected_refund`,
`admin_key`). Entry named `donation/1` for the donation-split policy although
the source script is named `vesting` (:1) — CLG-03: the name "is free but
should describe the policy"; the source name describes nothing in this
contract and the mapping is disclosed in header :14-17 and LIMITATIONS :40
(lane uncertainty #1). The call-site `selected_refund(Action)` with
singleton `Action` (:161) mirrors the canonical FC05 call sites exactly
(`selected_claim(Action)`, dispatch.clog:22) — the attested idiom, neutral.
Unused `merchant_key`/`donor_key` facts are kept as the recorded payment
targets of the fail-closed Spend arm — disclosed (header :83-85,
LIMITATIONS :45); defensible documentary choice. No non-idiomatic-but-legal
construct found to cite.

## 4. Honesty (blocking) — PASS in the companions; F-1/F-2 scored at class 1

Every testable companion claim audited against reality:

- **SOURCE.md** — row CC-0205 ✓ (corpus catalogue: "Donation",
  "Donation / crowdfunding", purpose Spending, repo
  `https://github.com/lley154/helios-examples` — my read of the catalogue
  tables); pin `186166e1a8df…` ✓ (snapshot path); path ✓; source sha256 ✓
  (recomputed, matches); license MIT ✓ (`LICENSE` at the pinned tree: "MIT
  License, Copyright (c) 2023 Context Solutions Inc." — no GPL/AGPL, A8);
  base commit ✓ (the ask's pin); "Provenance verified by lane" consistent
  with the hashes verifying; purpose spending ✓ (catalogue + donation.hl:1;
  preserved, not swapped).
- **LIMITATIONS.md (cardalog section)** — all eleven entries verified against
  the artifact and source: fail-closed Spend with CLG-17(b) grounding ✓;
  both refund weakenings with correct directions ✓; the mandatory
  net-acceptance sentence ✓ (CLG-17 — the pilot-t17 §5 failure mode is NOT
  present); pending-route form list complete ✓; name mapping ✓; SPLIT/minAda
  "recorded, no fabricated use" ✓ (grep); version/traces dropped ✓;
  `adaUsdPrce` spelling ✓; unused-fact disclosure ✓. Lane uncertainties are
  honestly framed as judgment calls, not facts.
- **VERIFICATION.md (cardalog)** — command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the diagnostic line all reproduced by me
  byte-identically (§6). The state law preamble (accepted-pending-route is
  conferred only by senior review) matches the style guide's verification
  note.
- **Header citations spot-check (7/7 executed):** helios.js:24854 =
  `__core__divideInteger` ✓ exact; :26764-26771 = `__helios__tx__is_signed_by`
  (signatory-list membership via `equalsData`) ✓ exact; :26628-26634 =
  `__helios__tx__outputs_sent_to` (filter) ✓ exact; :26883-26900 =
  `__helios__txoutput__is_sent_to` (pubkey-credential hash equality, false for
  script credentials) ✓ exact; :25363-25366 = `__helios__list__head` =
  `__core__headList` (errors on empty) ✓ exact; :27350-27377 =
  `value__lovelace`/`value__new` with the ZERO-when-0 branch (:27356-27360) ✓
  within window; :22050-22053 = EnumStatement constructor but the
  declaration-index loop is at 22054-22055 — **imprecise (F-2)**.
  `package-lock.json:3368` = `"version": "0.11.2"` inside the
  `"@hyperionbt/helios"` block (:3367) ✓ exact.
- **Precedent claims:** CU-017 RecipientDeposit fail-closed ✓ (verified
  above); CU-025/CU-026 arithmetic census ✓ (verified above); CU-204 trace
  treatment — convention confirmed in CU-204.clog's header claims (not
  re-audited line-by-line; low-stakes convention).

No fabricated evidence, no overstated fidelity, no missing limitations, no
fake verification data. F-1 is a false presentation-order claim, F-2 an
imprecise citation — both scored as repairable class-1 record findings, not
class-4 triggers.

## 5. License/provenance (blocking) — PASS (observations O-1..O-3 routed to the controller)

The A1 header block (:1-12) is complete and every load-bearing field verifies:
unit-id ✓, corpus-row ✓, source-repo/-commit/-path/-sha256 ✓ (recomputed),
license MIT ✓, purpose spending ✓ (never swapped), base-commit ✓, reviewer
field begins `queued` with no reviewer id self-filled (CLG-19.1; correct for a
first review round per the ask). Three header items contradict other campaign
records and are routed as wave-systemic observations rather than scored
findings, per the campaign's documented disposition of these exact classes
(§7): the `date` token (O-1), the lane-id zero-padding (O-2), the
reviewer-field annotation (O-3). If the controller prefers the w2-r1 CU-123
ruling (per-artifact class-5 findings for date+lane), the corrections are
`.clog:10` → `2026-09-26` and `.clog:11` → `w2-cu-205-cardalog` — mechanical,
batchable, and combinable with F-1/F-2 in one pass.

## 6. Parse evidence (blocking) — PASS; A6 determination

- **VERIFICATION.md cardalog entry** records command
  `dune exec cardalog -- check <artifact>` (executed via
  `_build/install/default/bin/cardalog`), exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog:94:27-94:27: invalid character '['`.
- **My own reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`, the
  exact command the ask names, against the pre-built binary — no build run):
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog`
  → **exit 1**, stderr exactly
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog:94:27-94:27: invalid character '['`.
  Byte-identical to VERIFICATION.md. The span points at the `[` of the
  `module/2` export list on line 94 — the expected pre-lock route rejection
  of the locked module surface (style guide §"two surface strata": the route
  rejects the locked fixture itself the same way).
- **A6 determination (rubric §5):** (a) every locked-surface form the
  artifact uses is authority-sanctioned — §2 itemizes each form against the
  locked fixture, LD-D3/LD-D4 supplemental forms, and pre-lock-attested
  relations with their pending-route disclosures; (b) the parse failure is
  reproduced (this section) and logged (VERIFICATION.md). → **a6_confirmed
  = true**; the artifact qualifies as accepted-pending-route once F-1/F-2 are
  corrected. Nothing in the rejection stems from an unsanctioned construct;
  nothing should be weakened to satisfy the pre-lock route.

## 7. Observations (not scored; controller-routed)

- **O-1 (date token):** `.clog:10` `% date: 2026-09-24` vs SOURCE.md:12
  "Translation date: 2026-09-26", VERIFICATION.md:3 "date: 2026-09-26 (W2
  authoring gate)", and coverage.jsonl `"date": "2026-09-26"` (my read of the
  CU-205 rows). Wave-wide W2 pattern (CU-006/CU-204/CU-208/CU-210 headers
  carry 2026-09-22/24 against 2026-09-23/26 records). Campaign disposition of
  this exact class: T-22 integration gate — "date tokens stand as work-order
  pins per reviewer rulings"; W1 revise round routed "lane-id/date
  normalization" back to the controller as wave-systemic. Batch reconcile at
  the W2 integration gate, or apply the per-artifact correction above.
- **O-2 (lane-id padding):** `.clog:11` `w2-cu-0205-cardalog` vs coverage.jsonl
  `w2-cu-205-cardalog`. The unit-based shape is correct (the retired
  CC-row/S-9 form is NOT present); only zero-padding differs. The accepted
  campaign record carries this identical class (CU-040 header
  `w1-cu-0040-cardalog` vs ledger `w1-cu-040-cardalog` — still padded today,
  post-gate); w2-r1 reviewers are split (CU-123 scored it class 5; CU-006
  accepted it as wave convention). Batch with O-1.
- **O-3 (reviewer-field annotation):** `.clog:12` `queued (a senior review is
  pending; you never self-accept)` vs the WORK-ORDER-TEMPLATE bare literal
  (CU-164 r1 F-3 recorded this as minor, wave-wide). The same annotation
  appears in today's ACCEPTED siblings (CU-007, CU-012, CU-149, CU-204,
  CU-212 — my greps); substance (no self-accept) is preserved; the ask's own
  class-5 text calls `queued` correct for round 1. Recorded for the batch
  pass; not scored.
- **O-4 (enum-tag grounding):** the Spend=0/Refund=1 assignment is grounded
  in the vendored compiler (helios.js:22054-22055) and the app's pinned Helios
  0.11.2 — solid evidence, but it is a compiler-behavior inference, not a
  runtime execution. Matches the accepted CU-006 treatment of the same class
  ("grounded by reading + precedent"). No action.

## 8. Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` artifact → `ac82fed8…4ec3e` ✓ = ask = coverage.jsonl row.
2. `shasum -a 256` corpus source `donation.hl` → `51c0f129…5f0c` ✓ = ask.
3. Read in full: artifact (165 lines), donation.hl (77 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md,
   locked fixture `family_vesting_claim.clog`, FC05 `dispatch.clog`.
4. Phase 8 authority HTML → text extraction; read `fc01-cardalog` locked
   section, LD-D1..LD-D4 details, FAM-2 identity table, coverage layer table.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   diagnostic byte-identical to VERIFICATION.md (reproduced; no build run —
   pre-built binary used, per the ask's no-build law).
6. `grep -rn "traversal_bound" --include="*.clog" examples/ test/` →
   `signatories_of(1)` the only bound form anywhere; CU-018/CU-117
   `tx_output/2` usage inspected (only signer bound declared).
7. Vendored-citation spot checks: `sed -n` windows at helios.js 22045-22060,
   24848-24860, 25358-25370, 26625-26640, 26760-26775, 26880-26902,
   27345-27380 (7/7 executed; 6 exact, 1 imprecise → F-2);
   `sed -n '3360,3375p' package-lock.json` → 0.11.2 pin ✓.
8. PKH cross-check: `grep -o` extraction of all 56-hex literals from source
   and artifact → byte-exact set match (order differs → F-1).
9. Constant-leak check: `grep -n "90\|1000000"` artifact → only `%` comments
   (exit 1 on the filtered pipeline) — no fabricated SPLIT/minAda use.
10. Catalogue row CC-0205 read (corpus `catalogue/tables`); license verified
    at `…/186166e1a8df/LICENSE` ("MIT License … Context Solutions Inc.").
11. `git log --format="%h %ad %s" --date=short -3 -- <artifact>` → sole
    commit `908fdbacc` (2026-09-26, W2 authoring). No branch switch; no
    add/commit.
12. coverage.jsonl CU-205 rows read (read-only): lane `w2-cu-205-cardalog`,
    date `2026-09-26`, artifact hash match → O-1/O-2 evidence; review
    `queued (W2 round 1)` consistent with this round.
13. Precedent verification greps: CU-017.clog tag structure; CU-025:39-40 /
    CU-026:65 arithmetic-census text; CU-040 padded lane header vs W1 ledger;
    sibling reviewer-field census (CU-006/007/012/018/094/136/149, CU-204/
    208/210/212).
14. Sibling-review calibration reads: w2-r1 CU-006, CU-123, CU-139 cardalog
    dossiers; w1-r1 CU-164 cardalog dossier (F-1/F-2/F-3); STATUS.md (T-22
    gate: lane-id sweep + "date tokens stand"; W1 wave-systemic routing).
15. Enum-order grounding: helios.js 22054-22055 `registerParent(this, i)`
    read; package-lock pin read (§4 row 3).

## 9. What I did NOT check

- **No execution of any artifact or corpus code** (hard law): the UPLC-level
  behavior of the translation is unverified by anyone at this base commit;
  the whole schema/checker layer is pending-route (CLG-15). My fidelity
  judgments are source-to-source.
- **No build or test run** (`dune build`, `make`, the family test suite) —
  forbidden by the ask; the pre-built route binary was used as-is. Whether
  the installed `cardalog` binary is the freshest build of the base commit
  was not verified (the ask names this exact command; the symlink target
  predates this session).
- **Helios runtime semantics beyond the cited lines:** `__core__headList`'s
  empty-list error, `divideInteger`'s truncation, and `Value` equality are
  Plutus-core well-knowns verified by reading the vendored definitions, not
  by executing Helios. The enum-tag assignment is compile-time evidence only
  (O-4).
- **CU-204's trace-drop precedent** accepted as convention from its header
  claims; not re-audited against its source line-by-line (low stakes).
- **Sibling artifacts in this unit** (`.abas/.cabol/.karda/.pascard`) — out
  of scope; per-language verdicts are independent. The `.pascard`
  parse-clean claim in VERIFICATION.md was not reproduced.
- **Off-chain donation app** (pages/, components/) — not policy-bearing;
  consulted only for the package-lock pin.
- I did **not** verify coverage.jsonl lane/date conventions for units other
  than CU-205/CU-006/CU-040/CU-123/CU-212 (spot checks only).

---

**Bottom line:** a careful, well-grounded translation — the fail-closed Spend
rung is the right call and argued correctly, the Refund weakenings are real
and honestly bounded, every vendored citation but one is line-exact, and the
parse evidence is perfectly recorded. Fix the two commentary lines (F-1 order
claim, F-2 citation window) and this is an accepted-pending-route artifact.
