# Senior review (W2 round 1) — CU-205-donation × karda

**VERDICT: ACCEPT** — record coverage as **`accepted-pending-route`** (parse not clean:
the pre-lock route exits 1 on the locked surface at 1:1; **`a6_confirmed: true`** — every
locked-surface form the artifact uses is locked-fixture/Phase-8/style-guide sanctioned, and
the parse failure is reproduced by me and logged in VERIFICATION.md). Zero blocking
findings in all six rubric classes; three non-blocking observations, all controller-owned,
below.

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), reasoning max, fresh context.
  Review provider per the user's 2026-09-24 third review-provider substitution (CLAUDE.md).
  Review run date 2026-09-26 (the ask's provenance block cites date 2026-09-22).
- W2 review round 1 (campaign plan T-21). Reviewer is not the author lane
  (`w2-cu-0205-karda` per artifact header :11). `review-log.jsonl` holds no prior entry for
  this artifact (`grep -c 'CU-205-donation.*karda' review-log.jsonl` → 0), so the header's
  `reviewer: queued` (:12) is correct for a round-1 artifact (KRD-19(1)).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` verified this session:
  `git cat-file -t` → `commit`; `campaign.lock.json:campaign_base_commit` → same value;
  artifact header `base-commit` (:9) → same value.
- Bias control (plan §9): the translator's self-report is not in the repo and was not
  requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as
  claims; none credited as proof.

## Class 1 — Fidelity: **PASS**

Source of record read IN FULL: `…/repositories/lley154/helios-examples/186166e1a8df/donation/contracts/donation.hl`
(77 lines; sha256 `51c0f129…4f5f0c` verified by my own `shasum -a 256`, matching the header
:6 and units.jsonl CC-0205 row). Every policy-bearing element traced:

| Source element (donation.hl) | Disposition in artifact / record | ✓ |
|---|---|---|
| `spending vesting` (:1) — spending purpose, script name | Purpose preserved: stated at the `PlutusV3.spendingValidator` call site (:106-109) per LD-K3/KRD-03; name `vesting` disclosed as not carried in header comment (:14-16); binding names are semantics-free (KRD-05, authority :441-443, :900-902) | ✓ |
| Datum `orderAmount:Int, orderId:ByteArray, adaUsdPrce:ByteArray` (:3-7) | Carried in the relocated nine-field `DonationDatumV1` constrType, source field order last, upstream typo `adaUsdPrce` preserved (header :72-88; LIM :58) | ✓ |
| Redeemer enum `Spend\|Refund` (:9-12) and `redeemer.switch` dispatch (:53-75) | Inexpressible (KRD-15(4) — in-policy constructor dispatch is pre-lock only); recorded LIM :51; the arms' shared conjunct stated redeemer-blind (the CU-061 disposition, header :36-41) | ✓ |
| Four PKH constants MERCHANT/DONOR/REFUND/ADMIN (:15-28) | No identity-literal spelling exists (KRD-12/KRD-15(1), authority :190-192 verified: "constant-literal spellings remain open decisions"); relocated to datum PubKeyHash fields per KRD-19(3) — trust-model change disclosed (header :47-54; LIM :54) | ✓ |
| `SPLIT = 90` (:31), `minAda = 1000000` (:34) | Values recorded verbatim in header (:21-23); relocated to datum integer fields with no in-policy consumer (LIM :55) | ✓ |
| `version = 2` (:37) | Verified dead myself: never referenced in `getDonationAmt`/`main` (:39-76). Recorded as dead metadata, not relocated (header :59-60; LIM :57); lane flagged this as a reviewer-discretion call (LIM :64) — I accept: relocating an unread constant would add a decode constraint the source lacks | ✓ |
| `getDonationAmt` `(orderAmt*(100-SPLIT))/100` floored at minAda (:39-47) | `*`/`-`/`/` are not on the KRD-15 sanction list (verified against the list at karda.md:197-205); result feeds only the dropped payment legs; kept as comment (header :55-58; LIM :56) — no silent simplification | ✓ |
| Spend arm conjuncts: admin signature `is_signed_by(adminPkh).trace("DN1: ")` (:63); `merchOutTxs.head.value == merchantAmtVal` ("DN2: ", :64); `donorOutTxs.head.value == donationAmtVal` ("DN3: ", :65) | Shared conjunct translated: `require["DN1: ";(datum`admin) in tx`signatories];` (:100) — fixture:4 form; the two output-value legs are KRD-15(5) ledger traversals, dropped and recorded, no surrogate fabricated (header :41-45; LIM :52-53) | ✓ |
| Refund arm conjuncts: admin signature ("DN4: ", :72); `refundOutTxs.head.value == returnAmtVal` ("DN5: ", :73) | Admin conjunct is the same shared conjunct ("DN4: " aliases "DN1: ", recorded header :38-41, LIM :59); refund leg dropped and recorded | ✓ |
| `outputs_sent_to(...).head` semantics (first matching output; empty-list behavior) | Recorded unrenderable, subsumed by the dropped legs (LIM :53); lane honestly flags the Helios `.head` empty-list behavior as not pinned against a Helios library (LIM :64) — no render depends on it | ✓ |

Purpose never swapped: the source defines only a spending handler; the artifact registers
exactly one spending validator. Net acceptance relation stated and correct (LIM :60,
header :62-70): **neither weaker nor stronger** — weaker: admin-signed spends paying
neither the split nor the refund are admitted here (dropped legs) and the signing
authority is datum-nominated; stronger: a spend carrying only the source's three-field
datum rejects at the required-Just nine-field decode, and non-Spending purposes reject at
the combinator boundary. Both directions are real and honestly disclosed.

## Class 2 — Surface legality: **PASS**

Every form in the artifact body (:90-112) checked against the locked fixture
(`family_vesting_claim.karda:1-16`, sha256 `ad279f33…b6153` verified — matches the style
guide citation and `campaign.lock.json:locked_fixture_digests`), the Phase 8 authority
(spot-checked lines below), and karda.md:

- `imports:`PlutusV3`DonationDatumV1;` (:90) — fixture:2 form; `imports:` is a frozen
  extension (authority :959-964 verified).
- `donationLogic:{[tx;datum] … 1b };` (:95-102) — fixture:3-7 policy-lambda shape; the
  policy returns a Boolean atom `1b` (:101), never a vector (KRD-04/KRD-07; authority
  :936-940 verified).
- `require["DN1: ";(datum`admin) in tx`signatories];` (:100) — fixture:4 verbatim modulo
  message and key: `require` with one scalar Boolean; parenthesized bracketless symbol-key
  lookup left of infix `in` (KRD-06; authority :965-968 verified); membership over the
  complete decoded signatory list (KRD-10; authority :969-971 verified).
- `compiledValidator:PlutusV3.spendingValidator[DonationDatumV1.DonationDatum; donationLogic];`
  (:106-109) — fixture:10-13 form; qualified `Module.Type` namespace path is the sanctioned
  reference form (KRD-14; authority :435-437, :947-953 verified).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:112) — fixture:16
  verbatim (KRD-05).
- Comments are all slash-led, one `/` per line, including the in-lambda block (:96-99)
  with whitespace left of each slash (KRD-02; authority :437-438, :983-985 — percent is
  not a comment, authority :1208, and none is used).
- No pre-lock forms anywhere: no `plutus: v3`, no percent comments, no `on Tag:`, no
  `ctx: ScriptContext`, no dossier-only algebra, no glyph/Unicode syntax (KRD-01, KRD-13).
- Route behavior cross-check: the current route rejects the **locked fixture itself** with
  the identical diagnostic (my run: `karda check test/family/locked_fc01/…` → exit 1,
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`), so the
  artifact's rejection is the pre-lock route's rejection of the locked surface, not
  evidence of an unsanctioned construct (A6 framing; rubric §5).

The imported `DonationDatumV1` module does not resolve in this repo (no datum-module
product exists at the base pin); per the adjudicated CU-011/CU-019/CU-144 module
convention the module record owns the bare-integer/byte-array field spellings, and the gap
is recorded (header :80-84; LIM :61). Nothing in the artifact depends on resolution at the
base commit.

## Class 3 — Idiomaticity: **PASS** (quality; no findings)

The file reads as the locked fixture's shape: provenance/documentation slash comments →
`imports:` → named pure policy lambda with guard-clause `require` ending `1b` → combinator
→ explicit export (KRD-01..KRD-05). Naming is lowerCamelCase (`donationLogic`,
`compiledValidator`, KRD-11). The `require` message carries the source's trace label
`"DN1: "` — the CU-204 helios-family mapping, accepted W1 (w1-r1/CU-204-vesting-karda
dossier, trace label `VS4:` as message). Single guard ⇒ KRD-07's distinct-messages rule is
vacuous. No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty: **PASS**

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality:

| Claim | Audit | Result |
|---|---|---|
| Header/LIM line citations into donation.hl (:1, :3-7, :9-12, :15-28, :31, :34, :37, :39-47, :54-66, :67-74, :63/:64-65/:72/:73, field spelling :6) | Re-read each line in the pinned source | **All accurate** |
| "both arms share exactly one conjunct — the admin signature (donation.hl:63,72)" | Source :63 and :72 both open with `tx.is_signed_by(adminPkh).trace(…) &&`; no other shared conjunct | **True** |
| `version = 2` has no consumer | `version` appears nowhere in :39-76 | **True** |
| `*`/`-`/`/` not on the locked sanction list | karda.md:197-205 list contains no arithmetic operators | **True** |
| Only PubKeyHash/POSIXTime field spellings attested on the locked contract | Authority :947-953 constrType example uses exactly those two | **True** |
| Artifact carries no surrogate payment condition | Read the whole artifact; the only guard is :100 | **True** |
| VERIFICATION.md karda exit/diagnostic | Reproduced byte-identical by me (class 6) | **True** |
| "Parse route not run (by the lane)" (LIM :62) | Lane-behavior claim, untestable from the repo; consistent with the L-4 interlock and the controller-dated VERIFICATION.md (2026-09-26 W2 authoring gate) | Consistent |
| SOURCE.md "Provenance verified by lane: yes" | Lane-behavior claim, untestable; all provenance values independently confirmed by me (hashes, repo, commit, path, license) | Consistent |
| Cross-unit precedent tokens (CU-061, CU-094, CU-148, CU-011, CU-019, CU-144, CU-026, CU-204) | Each cited unit exists in `units.jsonl`/the unit tree; the conventions cited match karda.md rules (KRD-17/KRD-19) and the accepted W1 dossier practice I sampled | **Plausible, spot-verified** |

No overstated fidelity (the header's own net-relation sentence concedes every weakening),
no missing limitation I could identify, no fake verification data.

## Class 5 — License/provenance: **PASS** (three non-blocking observations)

Header :1-12 carries all twelve A1 tokens: `unit-id: CU-205-donation` ✓, `corpus-row:
CC-0205` ✓ (units.jsonl row 205), `source-repo` ✓, `source-commit` ✓ (units.jsonl),
`source-path` ✓, `source-sha256` ✓ (my shasum), `license: MIT` ✓ (pinned checkout `LICENSE`
read: "MIT License / Copyright (c) 2023 Context Solutions Inc."; A8 clean — no GPL/AGPL),
`purpose: spending` ✓ (source :1), `base-commit` ✓ (git cat-file + campaign.lock.json),
`date` ✓ present, `lane` ✓ present, `reviewer: queued` ✓ correct for round 1 (KRD-19(1);
no prior review-log entry).

- **O-1 (advisory, controller-owned).** Header lane `w2-cu-0205-karda` is zero-padded
  while `coverage.jsonl` records `w2-cu-205-karda`. My census of all 24 W2 `.karda`
  headers shows the zero-padded form is uniform wave-wide (`w2-cu-0006…w2-cu-0212`), so
  the token came from the work order, not from this lane's deviation. W1 adjudicated the
  same pattern non-blocking (w1-r1/CU-204-vesting-karda O-1: header `w1-cc-0204-karda` vs
  coverage `w1-cu-204-karda`, ACCEPT). The id is unit-based per KRD-19(2); controller may
  normalize ledger/header spelling at the integration gate.
- **O-2 (advisory, controller-owned).** Header `date: 2026-09-24` (uniform across all 24
  W2 karda headers — lane authoring date) vs SOURCE.md "Translation date: 2026-09-26",
  VERIFICATION.md gate date 2026-09-26, coverage row date 2026-09-26, and the W2 authoring
  commit `908fdbacc` (2026-09-26). Same pattern as W1 O-2 (header 2026-09-22 vs gate
  2026-09-23), adjudicated non-blocking; the date field is present and plausible either
  way. Convention normalization is controller-owned.
- **O-3 (advisory).** The four compiled PKH byte values (donation.hl:15-28) are not
  transcribed into the artifact or unit docs; they are disclosed by exact pinned-source
  line cites under the recorded source sha256 ("the source's four compiled key hashes do
  not survive", header :53-54; LIM :54). This matches the adjudicated KRD-19(3) relocation
  record (CU-094/CU-148 pattern); the pinned source, not prose, is the value's durable
  home. Non-blocking.

## Class 6 — Parse evidence: **PASS** (a6_confirmed: true)

VERIFICATION.md (:30-35) records for karda: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character`, at the surface-baseline pin. My own reproduction this session:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the recorded diagnostic and exit. A6 determination: (a) every
locked-surface form the artifact uses is authority-sanctioned (class 2 enumeration); (b)
the parse failure is reproduced and logged — and is the same failure the route gives the
locked fixture itself (my cross-check above). The artifact may be recorded
**accepted-pending-route**; it must NOT be weakened into pre-lock spelling to please the
route (rubric §5, karda.md "Two surface layers").

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `e9e11096…3def79` — matches the ask and coverage.jsonl ✓
2. `shasum -a 256` corpus source `…/186166e1a8df/donation/contracts/donation.hl` →
   `51c0f129…4f5f0c` — matches header :6, SOURCE.md, units.jsonl ✓ (source read IN FULL)
3. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic above ✓
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (baseline cross-check) ✓
5. `shasum -a 256` locked fixture → `ad279f33…b6153` — matches karda.md citation and
   campaign.lock.json ✓
6. `git cat-file -t 2c2700dcc…` → `commit`; campaign.lock.json `campaign_base_commit`
   matches ✓
7. Read in full: artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; karda.md style
   guide; REVIEW-RUBRIC.md; locked fixture; the ask's corpus row in units.jsonl; the
   CU-205 rows in coverage.jsonl; W2-selection.md :87
8. Phase 8 authority spot-check: `sed -n` lines 190-192, 432-443, 893-902, 936-940,
   947-971 — every style-guide quotation verified verbatim; file sha256
   `454ed2ab…f9bf4` matches the style guide's citation ✓
9. License: pinned checkout `LICENSE` read — MIT ✓
10. Ledgers (read-only): coverage.jsonl karda row `lane: w2-cu-205-karda`,
    `review: queued (W2 round 1)`, `parse_state: parse-rejected-route-prelock`,
    `gate_verdict: OK`; review-log.jsonl `grep -c` → 0 prior reviews for this artifact ✓
11. Wave census: all 24 W2 `.karda` headers carry `date: 2026-09-24` and zero-padded
    `w2-cu-0NNN-karda` lane ids (O-1/O-2 uniformity) ✓
12. Precedent consultation: w1-r1/CU-204-vesting-karda/REVIEW.md (O-1/O-2 adjudications;
    trace-label-as-message mapping) ✓

## What I did NOT check

- The translator's self-report (absent from the repo by design; not requested, not
  reconstructed). Lane-behavior claims ("provenance verified by lane", "route not run by
  the lane") are untestable from the repo and were not credited.
- The `DonationDatumV1` module's implementation (no datum-module product exists at the
  base pin; module-record convention per the adjudicated CU-011/CU-019/CU-144 practice).
- Helios `.head` empty-list semantics against a vendored Helios library (none in the
  corpus snapshot path; the leg is dropped, so no render depends on it — lane-flagged,
  LIM :64).
- The other four languages' artifacts in this unit (per-artifact review law).
- The remaining 23 W2 karda artifacts beyond the header-field census (per-artifact law).
- No `dune build`/`make` run (ask law); no corpus code executed; no campaign ledger
  written; no file under examples/corpus-idiomatic/ modified.
