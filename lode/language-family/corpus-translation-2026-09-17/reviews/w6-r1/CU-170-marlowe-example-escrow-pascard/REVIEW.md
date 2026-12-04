# VERDICT: ACCEPT — CU-170-marlowe-example-escrow × pascard (W6 review round 1)

- **unit_id:** `CU-170-marlowe-example-escrow`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.pascard` (153 lines, pure ASCII — non-ASCII sweep 0 hits)
- **artifact sha256 (recomputed by me):** `b5802124ea63c278773ad2f54ad05d5b6ddefac77dd416b4b48afb23e6b645af` — matches the ask's pin exactly.
- **verdict:** `ACCEPT` — zero blocking findings in all six rubric classes. Coverage to record:
  **`accepted`** (parse clean — exit 0 reproduced; the route accepts, so `accepted-pending-route`
  does not apply; same disposition as the accepted CU-138 pascard precedent, w2-r1).
- **a6_confirmed:** `true` — limb (a): every form the artifact uses is authority-sanctioned
  (form-by-form table in §2, each cited to a register precedent and a PAS rule). Limb (b) is
  vacuous-satisfied: there is no parse failure to reproduce — the gate exits 0 both in
  VERIFICATION.md's recorded run (:18-21) and in my independent reproduction (§6, exact match
  on exit code and first diagnostic line).
- **blocking findings:** 0
- **non-blocking observations routed to the controller:** 2 (O-1, O-2 in §7 — documentation
  precision items; neither is an artifact correction).
- **revise rounds consumed:** 0 of 2.

## Reviewer identity

- Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  `max` — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date
  2026-09-30. Every command below was run in this session.
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` —
  carried from the artifact header (:10), SOURCE.md (:11), VERIFICATION.md (:4); consistent.
- W6 review round 1 (campaign plan T-21; W6 selection `waves/W6-selection.md:34` — row 170,
  CC-0170, Apache-2.0, Marlowe model-translation track). Rubric: REVIEW-RUBRIC.md (verdict
  rules :44-53 re-read this session).
- I am not the author lane (`wave-cu-0170-pascard`, artifact :12) and have seen no translator
  self-report. SOURCE.md / LIMITATIONS.md / VERIFICATION.md (controller-assembled) were
  treated as claims under audit; none credited as proof — every testable claim was re-derived
  from the pinned source, the pinned Marlowe semantics, the style authorities, the accepted
  prior-wave artifacts, or my own command runs.

## 0. Provenance base (both hashes recomputed by me)

```
$ shasum -a 256 <corpus-source> <artifact>
5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc  .../repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/escrow.yaml
b5802124ea63c278773ad2f54ad05d5b6ddefac77dd416b4b48afb23e6b645af  .../CU-170-marlowe-example-escrow.pascard
```

Source hash matches the row pin; artifact hash matches the ask. The corpus source was read in
full (233 lines) — never executed. Locked-fixture style pin also recomputed:
`3a8ae2ce…36196` matches the style guide's §evidence-registers pin.

## 1. Class 1 — Fidelity (blocking): PASS

The pinned row is a marlowe-cli test-driver yaml whose on-chain policy content is the Marlowe
contract in the Initialize source block (escrow.yaml:41-136). Per the ask's W6 rule I judged
fidelity against the pinned Marlowe V1 semantics and the unit's declared subject selection —
the embedded escrow state machine rendered as a spending validator (declared subject per
PAS-20, disclosed in header :15-23 and SOURCE.md pascard :26; consistent with the unit's other
languages per LIMITATIONS :71). The driver operations (CreateWallet/Mint/AutoRun/
CheckBalance/Prepare/Withdraw, :3-231) are harness effects with no on-chain form — dropped,
recorded (header :17-19, LIMITATIONS :27). Correct.

**Every input arm traced (structure re-derived by me from escrow.yaml + Semantics.hs):**

| # | Source case (yaml lines) | Owner (for_choice/input party) | Chosen num | Payout the source eventually makes | Artifact arm (artifact lines) |
|---|---|---|---|---|---|
| 1 | Deposit :42-50 | BuyerRoleToken :44 | — (deposit 50000000 :45) | internal credit of Seller account | `Deposit` :119-122 `SignedBy(Datum.buyer)` only |
| 2 | Everything is alright :53-61 | BuyerRoleToken :60 | 0..0 :54-56 | close → Seller account refunded (Semantics.hs:594-597) | :123-127 `SignedBy(buyer)` + `ValuePaidToAtLeast(seller, price)` |
| 3 | Report problem :62-80 | BuyerRoleToken :69 | 1..1 :63-65 | internal pay Seller→Buyer account :71-80, then close → Buyer | :128-132 `SignedBy(buyer)` + `AtLeast(buyer, price)` |
| 4 | Confirm problem (Seller) :82-90 | SellerRoleToken :89 | 1..1 :83-85 | close → Buyer account refunded | :133-137 `SignedBy(seller)` + `AtLeast(buyer, price)` |
| 5 | Dispute problem :91-98 | SellerRoleToken :98 | 0..0 :92-94 | none (pure state transition) | :138-141 `SignedBy(seller)` only |
| 6 | Dismiss claim :101-119 | MediatorRoleToken :108 | 0..0 :102-104 | pay Buyer account → Seller **party** :110-118 (same tx as the input) | :142-146 `SignedBy(mediator)` + `AtLeast(seller, price)` |
| 7 | Confirm problem (Mediator) :120-128 | MediatorRoleToken :127 | 1..1 :121-123 | close → Buyer account refunded | :147-151 `SignedBy(mediator)` + `AtLeast(buyer, price)` |

Owner-signer mapping, payout recipient, and payout floor (price 50000000 = the deposit :45 and
both pays :71/:110, as `const price` :110) are correct in all seven arms. The enum order
(:116) is source-appearance order (1..7 above), and the two same-named "Confirm problem"
choices (Seller :82-90, Mediator :120-128 — distinct Marlowe choices by owner) get distinct
constructors each keeping its own owner and payout, exactly as the header discloses (:31-36).

**Semantic grounding (pinned Semantics.hs, read by me):**
- `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:620-630` — a When's cases stay choosable
  only while `endTime < timeout` (:623); the whole validity range strictly before the timeout.
  The header's "upper-bound requirements (the whole validity range before the timeout)" (:76-78)
  is exactly right for the input arms. Only lower-bound validity views are evidenced on this
  surface (PAS-10: `StartsAfter`/`StartsAtOrAfter` only), so dropping the fences is the CU-138
  precedent applied correctly (CU-138 header :32-36, ACCEPT w2-r1) — every arm fail-open in
  time, recorded (header :74-80, LIMITATIONS :21).
- `Semantics.hs:594-597` — `Close` refunds each account balance to the account's party. This
  grounds arms 2/4/7's payout-to directions (Seller or Buyer account holder) and arm 3's
  Buyer refund after the internal pay. Verified, not taken on faith.
- `Semantics.hs:599-616` — `Pay` debits the from-account and credits/pays the payee (arm 3
  internal transfer, arm 6 external pay in the input-applying tx — the artifact's arm 6 is
  timing-faithful; arms 2/3/4/7 carry the disclosed payout-timing deviation, see §4).

**Dropped-with-record (each checked against the record):** four timeout literals
2024195625000/1992659625000/1961123625000/1929587625000 at :129/:131/:133/:135 — all verified
at exactly those lines, all recorded (header :75-76, LIMITATIONS :21), none carried as dead
datum fields (datum :111-115 holds only the three PKHs — CU-142 GameParam precedent is real:
CU-142 LIMITATIONS :38, ACCEPT w4-r2). State threading — genuinely absent from the artifact
(no discriminator, no continuation check), recorded with the CU-142 state-machine precedent
(header :81-83, LIMITATIONS :22). Deposit amount/into-account legs — no value-received-by-script
accessor on the surface (PAS-12 bars output scans; only `ValuePaidToAtLeast` exists, which
would demand an external payment the source does not make), recorded fail-open on amount
(header :85-87, LIMITATIONS :23). Role→PKH datum relocation — disclosed as a trust-model
change with no invented keys (header :41-48, LIMITATIONS :25); the source fixes no key hashes
(wallets created at test time, :5-21) — verified. ADA token identity :46-48 implicit — no
token-identity form exists (PAS-15(12)); recorded. Close-payout via the separate Marlowe
payout validator / Seller Withdraw :221-223 untranslated (no second program, PAS-01; no
script-address form) — verified the Withdraw is at :223 with the payout-script comment at
:221; recorded.

**No silent simplification found.** Every source policy leg is either rendered with the
correct owner/recipient/floor or named in LIMITATIONS with accurate line citations. (Two
precision observations on the record's edges — O-1/O-2 in §7 — are non-blocking.)

## 2. Class 2 — Surface legality (blocking): PASS

PAS-17 shell 2 (params / purpose / const / datum record / action enum / begin), exactly the
ACCEPTed CU-205 clause order (CU-205:72-81, ACCEPT w2-r2; also CU-041:42-49, CU-019, CU-029,
CU-112 per style guide PAS-17(2)). Form-by-form sanction:

| Form (artifact line) | Sanction |
|---|---|
| `program MarloweExampleEscrow;` :107 | PAS-01 (FC00:1); name from unit slug, PAS-14 |
| `params Context` :108 | PAS-01/PAS-05 route register (FC00:2) |
| `purpose spending` :109 | PAS-17 shell 2 (CU-041:44, CU-205:73); PAS-03 |
| `const price: Integer = 50000000;` :110 | typed const, PAS-08; Integer const CU-205:77 (ACCEPT) |
| `type EscrowDatum record … end;` :111-115 | PAS-04 (FC01-claim:3-6, CU-041:45-49); fields PaymentKeyHash only |
| `type EscrowInput = (…7 ctors…);` :116 | PAS-04 action enum (FC05:13, FC06:14, CU-142:127 `GameInput` — ACCEPT) |
| `case Context.Redeemer of` + bare labels + `begin…end` arms :118-151 | PAS-06 (FC05:15-26), exhaustive over the declared enum, no default |
| `require Context.Tx.SignedBy(Datum.f);` :120 etc. | PAS-05/PAS-08 (FC01-claim:8) — every signer via a datum field |
| `require Context.Tx.ValuePaidToAtLeast(Datum.f, price);` :125 etc. | PAS-12 (FC05:19); const second arg CU-205:86 (ACCEPT) |
| bare `accept`, no semicolon :121 etc. | PAS-07 (FC01-claim:10) |
| punctuation: non-final `end;`, final bare `end`, case bare `end`, `end.` :151-153 | PAS-06 (FC05:21-27 exact) |

No era clause (shell 2 has none — no hybridization, the PAS-17 systematic-failure mode), no
invented syntax, no `reject`/`if`/loops/arithmetic/`and`/`or` (PAS-15 sweep clean), no
cross-language leakage, no pseudo-imports, no embedded UPLC. Purpose `spending` preserved and
declared. Route behavior was not used as the legality test (per the ask); sanction judged
against fixture + Phase-8-locked style guide + accepted precedents.

## 3. Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC05 vault shape (record + action enum + per-arm require/accept)
scaled to seven arms, with CU-205's typed-const clause — the two most recent accepted
same-shell precedents. Naming per PAS-14 throughout (PascalCase program/types, lowercase
`buyer/seller/mediator/price`, lowercase keywords). The `*Input` enum suffix (vs the more
common `*Action`) is precedented in ACCEPTed artifacts for input-list redeemers (CU-142
`GameInput`, CU-143 `GovInput`, CU-145 `MultiSigInput`, CU-146 `PingPongInput`, CU-149
`AuctionInput` — survey run this session) and is more faithful to the Marlowe domain
(MarloweInput); the header says why (:25-31). Guard order signer-then-payment matches
FC05/CU-205. Lane id `wave-cu-0170-pascard` matches both the PAS-21(2) literal template
(`wave-<unit-slug>-pascard`) and the majority W6 convention (6 of 8 W6 pascard artifacts;
CU-169/175 are the `w6-` outliers, not this one). No non-idiomatic-but-legal construct to
cite.

## 4. Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

- "Provenance verified by lane: yes" (SOURCE.md :27) — I re-verified the source sha256 myself
  (§0): match.
- The header's per-arm analysis (§1 table) — re-derived independently from escrow.yaml +
  Semantics.hs: all seven directions correct.
- All six choice ranges are singletons (:54-56, :63-65, :83-85, :92-94, :102-104, :121-123) —
  the header's "(choice, chosen number) is fixed per input… the constructor fixes the chosen
  number" (:30, :38-39) is true; out-of-range choice values are unrepresentable in the
  artifact's ABI, matching the source's rejection of them.
- Timeout values/lines :129/:131/:133/:135 — verified at those exact lines.
- Payout-timing deviation (at-least payment demanded in the input-applying tx where the source
  pays at close/withdraw) — disclosed in header (:60-66, :101-104) AND LIMITATIONS (:24), and
  explicitly flagged to the reviewer as a judgment call (LIMITATIONS :31). **Adjudicated
  here: keep the AtLeast legs.** PAS-19(a) makes the expressible-subset faithful translation
  the default rung; the payout leg (recipient + amount floor + at-least semantics, PAS-12's
  no-tightening honored) is policy-bearing and expressible, while the timing is not (no second
  program PAS-01, no script-address form). The SignedBy-only alternative would discard strictly
  more fidelity. CU-205 (ACCEPT) rendered source exact-amount legs the same way (== → disclosed
  >=); the same-wave CU-169 pascard sibling independently made the same choice (verified by
  reading its body :115-135). No finding.
- Net-acceptance sentence ("neither weaker nor stronger in general", scoped "on the artifact's
  redeemer ABI", header :95-104) — the scoping is honest, and every stated per-arm direction
  checks out: Deposit strictly weaker (no amount check §1, no time fence); choice arms weaker
  in time and state (verified — no guards beyond signer/payment), stronger on tx-shape via the
  payout timing (verified — arms 2/3/4/7 demand a payment the source's input tx does not
  make).
- Parse claim — reproduced exactly (§6).
- Precedent citations — all real: CU-205 clause order + minAda const (CU-205:72-81,77;
  ACCEPT w2-r2), CU-138 Redeem timeout precedent (CU-138 header :32-36; ACCEPT w2-r1), CU-142
  GameParam no-dead-fields precedent (CU-142 LIMITATIONS :38; ACCEPT w4-r2).
- LIMITATIONS pascard section :29 says "accepted-pending-route pending controller
  verification" for a route-register shell-2 artifact that parses clean — see O-2 (§7); the
  authoritative gate record (VERIFICATION.md :20) states `parsed-clean` correctly, so no data
  is misrepresented.

## 5. Class 5 — License/provenance (blocking): PASS

Header :2-13 carries all twelve A1 fields; each verified: unit-id/CU-170 (dir + ask), corpus
row CC-0170 (W6-selection.md:34), repo/pin/path/sha256 (recomputed §0), license Apache-2.0
(corpus row + W6 selection), purpose spending (source subject + siblings), base commit
(campaign pin), date 2026-09-30 (W6), lane `wave-cu-0170-pascard` (PAS-21(2) template +
majority W6 convention), reviewer `queued` — correct for a round-1 artifact (PAS-21(1);
filled only by the controller after ACCEPT). SOURCE.md mirrors the same fields (:3-12).

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md :17-21 records the gate for pascard: command, exit 0, mechanical state
`parsed-clean`, first diagnostic `name: MarloweExampleEscrow`. Reproduced by me, from the
repo root, exactly as the ask names it:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.pascard
name: MarloweExampleEscrow
params: [Context]
body: [case]
EXIT:0
```

Exit and diagnostic match VERIFICATION.md exactly. This is a route-register artifact (shell 2,
no era clause), so a clean parse is the expected outcome per the style-guide parse-gate note
(pascard.md:382-384) — no accepted-pending-route caveat applies. A5 recorded; A6 limbs
confirmed (§ header).

## 7. Non-blocking observations (routed to the controller; no artifact correction required)

- **O-1 (record precision):** the timeout-close tx class — zero-input closes at/after each
  timeout (source-accepting txs that trigger the `timeout_continuation: close` refunds; e.g.
  post-deposit close at :133 refunds the Seller) — lies outside the seven-constructor ABI and
  is therefore rejected by the artifact, but no sentence states that direction explicitly. It
  is substantively covered: the header scopes the net-relation claim "on the artifact's
  redeemer ABI" (:95-96), the ABI disclosure says the redeemer is the input list (:25-31), and
  close-payout distribution is recorded untranslated (:87-89, LIMITATIONS :24). A one-line
  addition ("timeout-close txs apply no input, bind no constructor, and are rejected —
  strictly stronger on that tx class") would make the record complete; not required for
  ACCEPT.
- **O-2 (record wording):** LIMITATIONS pascard :29 describes the artifact as
  "accepted-pending-route pending controller verification" — that caveat belongs to
  locked-register artifacts rejected by the pre-lock route (rubric §5); a parsed-clean
  route-register artifact is recorded parsed-clean, as VERIFICATION.md's own law line (:5-8)
  says and as its pascard entry (:20) correctly does. Wording conflation only; no gate data
  affected.

## 8. Checks run this session

1. `shasum -a 256` on corpus source and artifact (§0) — both match pins; also on the three
   companions, style guide, rubric, locked fixture (SHA256SUMS).
2. Full reads: escrow.yaml (233 lines), artifact (153 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md, locked fixture, FC01-claim,
   FC05-vault, FC06-port, CU-041/CU-138/CU-142/CU-205 pascard, W6-selection.md.
3. Pinned Marlowe V1 semantics read at the row pin:
   `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:585-644` (When-timeout :620-630, Close
   refund :594-597, Pay :599-616).
4. Parse gate reproduction (§6) — exit 0, diagnostic match.
5. Enum-naming survey across all 60 corpus pascard artifacts (`grep 'type … = ('`) — `*Input`
   precedent established.
6. Lane-id survey across the eight W6 Marlowe pascard artifacts — majority `wave-cu-0NNN`.
7. Prior-verdict verification from reviews/ dossiers: CU-205 pascard ACCEPT (w2-r2 REVIEW.md
   :7), CU-138 pascard ACCEPT (w2-r1 REVIEW.md :3), CU-142 pascard ACCEPT (w4-r2 REVIEW.md
   :3).
8. CU-142 GameParam citation grep (artifact :81, LIMITATIONS :38; source
   GameStateMachine.hs:72-77) — citation real.
9. CU-169 pascard sibling body read (:95-135) for cross-sibling Marlowe conventions —
   consistent (role→PKH datum, SignedBy + AtLeast arms, shell 2).
10. Non-ASCII sweep of the artifact — 0 hits; `wc -l` 153.

## 9. What I did NOT check

- **Semantic route behavior** (compile/eval of the artifact): not run — the ask names the
  parse gate as the mechanical evidence; builds are forbidden. The acceptance-relation
  analysis in §1/§4 is at the policy level, grounded in the source and the pinned semantics.
- **Campaign ledgers** (review-log.jsonl, coverage.jsonl, units.jsonl, catalogue-map.jsonl,
  STATUS.md): not present in this working copy (`find` across the campaign tree and
  corpus-idiomatic root returned none) — prior-wave ACCEPT status was instead established
  from the reviews/ dossiers themselves (§8.7). Nothing was written to any ledger.
- **The unit's four other language artifacts** (cabol/adabasic/karda/cardalog): out of scope
  for this per-language review; their LIMITATIONS sections were read only as context for the
  controller's subject-selection reconciliation.
- **Byte-identity of `_build/install/default/bin/pascard` to a base-commit build**: the
  binary is a Sep 29 snapshot symlink; I ran it as the ask instructs and recorded its actual
  behavior (§6), but cannot attest it is bit-identical to a fresh base-commit build.
- **The CU-169/CU-175 lane-id outliers** (`w6-` form): noted for the controller's wave-wide
  convention check; CU-170 itself is majority-conformant, so no action for this dossier.
