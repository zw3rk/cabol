# Senior review (W2 round 1) — CU-012-cardano-foundation-template-crowdfund-sc × pascard

**VERDICT: REVISE** — **a6_confirmed: true** (every locked-surface form the artifact
uses is authority-sanctioned — including the disclosed `Datum.total_sum >= Datum.goal`
composition, for the reasons in §2/O-1 — and the pre-lock parse failure is reproduced
and logged). The revision is required on fidelity-recording grounds: the datum record
breaks the source datum's Constr-0 arity, the donation-UTxO spend class is unrecorded,
and the banner's net-acceptance sentence is false under this surface's own decode law
(F-1); plus one naming correction (F-2) and two provenance alignment items (F-3).

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); reviewer never the author (this artifact's lane: w2-cu-012-pascard)
- date: 2026-09-26 (actual review session date; the dispatch template line read
  "date 2026-09-22", a stale field — recorded here for provenance honesty)
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified ancestor of HEAD; `git diff HEAD..base -- src/pascard/` is empty, so the
  parser I ran is the parser at the pin)
- review round: W2 r1 (campaign plan T-21; rubric:
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`)
- artifact reviewed:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard`
  sha256 `a37f809f4c0b837d5f7bc107735b092e73b7403bed1dc40b616b0d784a885e53`
  (re-hashed by me, matches the pinned bytes)
- source of record: `crowdfund/fullstack/scalus/Crowdfunding.scala` @
  cardano-foundation/cardano-templates `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  sha256 `b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1`
  (re-hashed by me from the local corpus pin, matches; read IN FULL, 817 lines)

## 1. Verdict summary against the six rubric classes

| Class | Result | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **REVISE (F-1)** | Datum-ABI arity break + unrecorded donation-UTxO spend class + false net-relation sentence; all other source legs traced or recorded (§3) |
| 2 Surface legality (blocking) | pass, with one recorded sanction judgment | All forms sanctioned; the `>=` two-datum-field composition is disclosed and confirmed sanctioned (§2, O-1) |
| 3 Idiomaticity (quality) | **REVISE (F-2)** | `total_sum` snake_case against PAS-14 and the accepted camelCase convention |
| 4 Honesty (blocking) | no fabrication; one misstatement repaired via F-1 | The "strictly weaker on every branch" claim is wrong (see F-1) — judged a recording defect, not deceit: the lane disclosed the field omission itself and every other gap exhaustively; pilot precedent for a misstated net relation is round-1 REVISE (CU-017 cardalog, pilot-t17 §5) |
| 5 License/provenance (blocking) | **REVISE (F-3, minor)** | Header lane id `w2-cu-0012-pascard` ≠ coverage.jsonl `w2-cu-012-pascard`; header date 2026-09-24 ≠ SOURCE.md/ledger 2026-09-26; all other A1 fields verified correct |
| 6 Parse evidence (blocking) | pass | VERIFICATION.md accurate; reproduced independently (§4) |

## 2. Surface legality and the A6 determination (a6_confirmed: true)

Forms inventory of the artifact body (`….pascard:89-119`) against sanction:

- `(** … *)` provenance header with all A1 fields — PAS-02 ✓.
- Shell: `program …;` / `params Context` / `purpose spending` / two `type` decls /
  `begin … end.` — exactly PAS-17 shell 2 (params-before-purpose, no era clause) ✓.
- `type CampaignDatum record … end;` (Integer/PaymentKeyHash fields only) — PAS-04,
  FC01-claim:3-6 ✓. `type CrowdfundAction = (Create, Donate, Withdraw, Reclaim);` —
  PAS-04, FC05:13/FC06:14 ✓; constructor order = source order = wire positions
  Constr 0/1/2/3 (PAS-18) ✓.
- `case Context.Redeemer of` with bare labels, `end;` non-final / bare `end` final /
  bare `end` closing — PAS-06, FC05:15-26/FC06:16-27 exactly ✓.
- `require Context.Validity.StartsAfter(Datum.deadline);` — verbatim FC06:23 ✓.
  The Scalus `isEntirelyAfter` → `StartsAfter` mapping is **verified by me**, not just
  inherited from CU-006: corpus-vendored Scalus (`scalus3/scalus/ea3f939bdc3b`,
  v1 `Contexts.scala:253-259`) defines it as finite-closed `t < b`, finite-open
  `t <= b`, non-finite → false — i.e. effective lower bound strictly past `t`, the
  PAS-16 strict family, agreeing with the source in every bound class (the surface's
  validity view likewise fails closed on non-finite bounds). Corroborated in the
  pinned stack by the unit's own off-chain driver, which schedules withdraw at
  `validFrom(deadline + 1000)` (`crowdfund/fullstack/scalus/test/CrowdfundingEmulatorTest.scala:462`).
  Caveat recorded: the vendored Scalus is newer than the template's pin
  (`build.sbt:6` `scalusVersion = "0.18.2"`); the driver corroboration covers the pin.
- `require Context.Tx.SignedBy(Datum.recipient);` — FC01-claim:8 form ✓.
- `require Datum.total_sum >= Datum.goal;` (`….pascard:110`) — **the one novel
  composition**, disclosed in the header (`:37-41`) and LIMITATIONS lane-uncertainty 1.
  My sanction judgment (this confirmation is the A6 act the rubric assigns the senior
  reviewer): **sanctioned.** (i) `>=` is expressly carved OUT of the never-write list —
  PAS-15(11) lists `+ - * div mod and or xor not in` as gaps and states "only
  comparison `>=` is evidenced (FC03:6)", with no operand restriction; (ii) Integer
  datum-field operands are evidenced inside require guards (FC01:9, FC05:19, FC06:23),
  and the surface's own resolver recognises `Datum.<field>` as an integer-operand
  category (`src/pascard/surface_resolve.ml:1330-1338`; error text at `:1347`
  "expected an integer literal, integer const, or Datum.<field>"); (iii) the
  composition adds no keyword, no foreign form, no dossier-only construct — it is the
  smallest composition that preserves the source's defining policy check
  (`Crowdfunding.scala:450`). The pre-lock route has no production for it
  (`src/pascard/surface_bridge.ml:292` fallthrough → `PASC-P5-E010`), which is exactly
  the pending-route situation A6 exists for; rubric §5 forbids demanding the artifact
  be weakened to satisfy the pre-lock route. My grep of every campaign pascard body
  (`require .*>=`) confirms no accepted artifact uses infix `>=` outside FC03's
  CountUnique shape — so this confirmation is on-record as a reviewer judgment, and
  the disclosure stays in the header on revision. Do NOT drop the line (that degrades
  to the CU-011 shape and loses the unit's defining goal gate; the cardalog and karda
  siblings of this unit both keep the datum-datum goal guard under the same
  disclosure, so dropping it here would also split the unit's policy story).
- No `reject`, no `if`, no loops, no invented modules, no pseudo-imports, no embedded
  UPLC — A7 clean (read in full).

Parse reproduction (A5/A6 mechanical half) — run by me from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard:110:13: error: [PASC-P5-E010] unknown v2 requirement "Datum"
EXIT=1
```

Byte-identical to VERIFICATION.md's pascard record (exit 1,
`parse-rejected-route-prelock`, same first diagnostic). Note the parser accepted the
shell, both type declarations, the case dispatch, and the StartsAfter/SignedBy lines
(lines 89-109) and failed only on the disclosed line 110 — consistent with the
sanction analysis above. Binary vintage note: the installed symlink's target predates
the base commit window (Sep-13 build; pin is Sep-18), but `src/pascard/` is identical
between base commit and HEAD (`git diff --stat HEAD 2c2700dcc… -- src/pascard/`
empty), and the reproduction matches the recorded gate exactly; no build performed,
per instruction.

## 3. Fidelity audit (class 1) — source legs traced

Read in full: `Crowdfunding.scala` (817 lines). Spend entry (`spend`, :255-364) mapped
against the artifact; every kept/dropped leg checked:

- Create-as-spend fails unconditionally in the source (`:363-364`); artifact keeps the
  branch for its wire position and accepts — recorded deviation (header `:44-46`,
  LIMITATIONS pascard bullet 1), the only available posture on a surface with no
  reject statement (PAS-15(4)/PAS-19). ✓ recorded.
- Donate legs (`:262-283`, `:367-431`): all dropped, bare accept — recorded
  (LIMITATIONS :72-73, with the `isEntirelyBefore` upper-bound gap :377 named and the
  MintsExactlyOne non-approximation correctly argued :76). ✓ recorded.
- Withdraw kept legs: fence :444 → StartsAfter ✓, goal gate :450 ✓ (kept, disclosed),
  recipient signature :456 ✓. Dropped legs :461/:464-467/:470-478/:481/:484-505
  recorded (LIMITATIONS :75). ✓ — except the input-side NFT guards, see F-1 scope.
- Reclaim kept fence :518 ✓; dropped `<` gate :524 recorded with the correct reason
  (only `>=` evidenced, PAS-15(11)) ✓.
- Mint entry (:674-776), DonationMintingPolicy (:143-245), blake2b_256 (:714),
  off-chain scaffolding (:784-817) — recorded as scope/capability gaps (header
  :76-86, LIMITATIONS :81-85); one program per file (PAS-01), purpose never swapped
  (A9: header purpose spending + mint entries recorded as gaps). ✓.
- `withdrawn` declared-but-unread, `PosixTime → Integer`, `PubKeyHash →
  PaymentKeyHash` coarsening, inline-datum absorption, dropped error strings — all
  recorded (header :64-75, LIMITATIONS :77-80). ✓.

All cited source line numbers in the header and the pascard LIMITATIONS section were
spot-verified against the source (:33-39, :143-245, :153, :363-364, :377, :444, :450,
:456, :461, :464-467, :470-478, :481, :484-505, :518, :524, :674-776, :714,
:784-817) — all accurate.

## 4. Findings

### F-1 (class 1, blocking — REVISE): datum ABI arity broken; donation-UTxO spend class unrecorded; net-relation sentence false

The artifact declares a **5-field** `CampaignDatum` record (`….pascard:92-98`),
omitting the source's 6th field `donationPolicyId` (source `Crowdfunding.scala:33-40`).
The omission itself is disclosed (header `:67-69`, "no byte-string field type is
evidenced (PAS-04)") — but its consequence is not, and it is decisive:

- This surface guards the spending datum's constructor **and exact arity once, before
  redeemer dispatch**: `src/pascard/canonical_v2.ml:1432-1441`
  (`F.guard_spending_datum_constr ~constr_tag:0 ~constr_arity:(List.length record.P.fields)`
  → "datum constructor shape mismatch"), identically in the FC-family path
  (`src/pascard/family_fc_residual.ml:7-9` "Datum constructor/arity is guarded once",
  `:185-189`, `:303-307`). The Phase 8 authority states the locked law:
  "Missing, extra, wrong-tag, and wrong-type shapes reject" (PHASE8-DESIGN-ACTIONS.html,
  Spending-datum-envelope paragraph; CABOL analogue: "Any constructor, arity, field,
  or leaf mismatch rejects the validator atomically").
- Consequence A: a **real** campaign UTxO datum is always 6 fields (the source's own
  create path fixes it, `Crowdfunding.scala:752-759`). Against the 5-field record it
  fails the arity guard **on every branch, before dispatch** — so Withdraw/Reclaim
  (and even the bare-accept Create/Donate arms) reject every real campaign spend.
  The banner's net-relation sentence — "the artifact is strictly weaker on every
  branch as written (fail-open on the dropped legs; no branch is stronger)"
  (`….pascard:59-62`; LIMITATIONS :86) — is therefore false: it holds only for a
  synthetic 5-field datum shape the source's deployments never produce.
- Consequence B: donation-UTxO spends carry a 2-field `DonationDatum`
  (`Crowdfunding.scala:60-64`) and the source **accepts** them when the spent input is
  listed in `donationInputIndices` (`:317-322`, `:356-361`). Against the 5-field
  record they fail the same guard → reject. The artifact is **strictly stronger than
  the source on the donation-UTxO spend class** — unrecorded anywhere in the pascard
  header/LIMITATIONS, while all four sibling language sections of this very unit
  record it explicitly (LIMITATIONS adabasic :16, cabol :27, cardalog :43, karda :63
  "stronger than source on that class"). This also contradicts the banner's "no branch
  is stronger".

The adjudicated W1 pattern for a field with no evidenced type is to **keep the field
and preserve arity** under a disclosed accommodation, not to omit it: CU-040 (w1-r2
ACCEPT) declared the enum-typed `status: Integer` unread precisely "to preserve the
field positions" (CU-040 pascard `:80-87` + header). The same move is available here
and is byte-faithful: `PolicyId` is a 28-byte script hash, so
`donation_policy_id: PaymentKeyHash;` is exactly the nominal coarsening the header
already records for `PubKeyHash → PaymentKeyHash`; the field is never dereferenced,
and per-field reads happen only inside the selected branch (branch noninterference,
`family_fc_residual.ml:7-9`), so an unread field's payload never rejects.

Exact corrections for the fresh revise lane:

1. Restore the sixth datum field after `withdrawn` (`….pascard:97`):
   `donation_policy_id: PaymentKeyHash;` — disclosed in the header as a nominal
   byte-hash coarsening (PolicyId = 28-byte hash), never dereferenced; source field
   order then fully preserved, Constr-0 arity 6 matches the real datum. (The
   CU-040-style `Integer`-unread spelling is an acceptable fallback; omission is not,
   unless the lane instead chooses to record the full fail-closed posture — see 3.)
2. Add the donation-UTxO spend-class limitation: spends of donation UTxOs
   (2-field DonationDatum) carrying Withdraw/Reclaim redeemers fail the CampaignDatum
   decode and reject, where the source accepts membership-listed runs
   (`Crowdfunding.scala:317-322`, `:356-361`) — artifact strictly stronger on that
   class. The karda section's wording (LIMITATIONS :63) is the model.
3. Restate the net acceptance relation in header AND LIMITATIONS per PAS-19. After
   correction 1 the accurate statement is: weaker (fail-open) on the campaign-UTxO
   Create/Donate/Withdraw/Reclaim classes; stronger (decode fail-closed) on the
   donation-UTxO spend class; **neither weaker nor stronger** overall. (If the lane
   instead keeps the omission, the honest statement is fail-closed on every real
   spend class — a strictly-stronger artifact — and the banner must say so.)
4. While editing the records, cite the input-side campaign-NFT presence guards
   (`Crowdfunding.scala:304`, `:343`, helper `:612-618`) explicitly next to the
   already-cited continuation-side ones (`:505`, `:605`) — currently covered only by
   the header's categorical enumeration.

### F-2 (class 3 — REVISE): snake_case datum field `total_sum`

`total_sum` (`….pascard:93`, `:110`) is snake_case, against PAS-14's DON'T
("snake_case or kebab-case identifiers"). The accepted convention preserves the
source's camelCase for multi-word fields: CU-040 `:82,85,86` (`recoveryKey`,
`waitTime`, `finalizationDeadline`), CU-154 `:78-81` (`tranche1Date`, …).
Correction: rename to `totalSum` at the declaration and both use sites (`:110`).

### F-3 (class 5, minor — REVISE): lane id and translation date

1. Header `lane: w2-cu-0012-pascard` (`….pascard:12`) does not match the coverage
   ledger's `"lane": "w2-cu-012-pascard"` (coverage.jsonl, CU-012 pascard row) —
   PAS-21(2) requires the header lane id to match coverage.jsonl. The zero-padding is
   systematic across W2 headers (CU-006 `w2-cu-0006-…`, CU-011 `w2-cu-0011-…` vs
   ledger `w2-cu-006-…`, `w2-cu-011-…`), so the controller may reconcile globally;
   for this artifact, spell `w2-cu-012-pascard`.
2. Header `date: 2026-09-24` (`….pascard:11`) vs SOURCE.md "Translation date:
   2026-09-26", VERIFICATION.md gate date 2026-09-26, and coverage.jsonl row date
   2026-09-26 (authoring commit 908fdbacc, 2026-09-26). One translation date should
   appear consistently; align on revision (ledger value: 2026-09-26).

All other A1 fields verified correct: corpus-row CC-0012 (catalogue jsonl: "Cardano
Foundation template — Crowdfund (Scalus)"), repo + pin + path (verified against the
local corpus pin), source sha256 (re-hashed by me, matches), license MIT (pinned
repo `LICENSE` file: "MIT License, Copyright (c) 2025 Cardano Foundation" — note the
source's blueprint metadata strings `license = Some("Apache-2.0")` at
`Crowdfunding.scala:794,811` are the compiled-contract blueprint fields, not the repo
license; no action), purpose spending (never swapped; mint entries recorded as gaps),
base commit (verified), `reviewer: queued` (correct — review-log.jsonl has zero
CU-012 entries, so no earlier review round exists; PAS-21(1)).

## 5. Non-blocking observations

- O-1 (recorded judgment, §2): the `>=` two-datum-field composition at `….pascard:110`
  is confirmed sanctioned; keep it, with the header disclosure intact, through the
  revision. If the controller's post-lock grammar ultimately rejects field-vs-field
  comparison, that is a surface-definition event, not this artifact's defect.
- O-2: the header sentence "Donate and Reclaim carry only the fences named above"
  (`….pascard:47`) reads oddly for Donate (which keeps no fence — its only fence is
  the unexpressible `isEntirelyBefore`); the intent is clear from context, polish
  optional on revision.
- O-3: sibling-citation hygiene — the header's "CU-006/CU-008 precedent" citations
  point to same-wave (W2) artifacts still under review, not accepted precedents; the
  load-bearing sanctions cited (PAS-04 field types, PAS-16 strict family, PAS-17
  shell 2, FC06:23) stand independently, so this is informational only.

## 6. Checks run (all executed in this session)

1. `shasum -a 256 <artifact>` → `a37f809f…885e53` — matches the pinned digest.
2. `shasum -a 256 …/cardano-templates/cbc86fc5d5a2/crowdfund/fullstack/scalus/Crowdfunding.scala`
   → `b5e1b0d1…d5155b1` — matches header/SOURCE.md.
3. `_build/install/default/bin/pascard parse <artifact>` (cwd `…/cabol`) → exit 1,
   diagnostic `…pascard:110:13: error: [PASC-P5-E010] unknown v2 requirement "Datum"`
   — byte-identical to VERIFICATION.md.
4. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
   `git diff --stat HEAD 2c2700dcc… -- src/pascard/` → empty (parser at pin = HEAD).
5. Corpus catalogue `contract_catalogue.jsonl` CC-0012 row read (name, toolchain,
   canonical use case Crowdfunding, script purpose Spending); pinned repo `LICENSE`
   read (MIT).
6. Vendored Scalus `Contexts.scala` (ea3f939bdc3b) v1 `:230-290` read —
   `isEntirelyAfter`/`isEntirelyBefore` semantics as cited in §2.
7. `crowdfund/fullstack/scalus/build.sbt:6` → `scalusVersion = "0.18.2"`;
   `test/CrowdfundingEmulatorTest.scala:462` → `validFrom(deadline + 1000)`.
8. `grep "^\s*require.*>="` over all campaign `*.pascard` → only CU-012:110 in a body.
9. Compiler sources read (sanction/decode evidence): `src/pascard/surface_bridge.ml:255-292`
   (requirement grammar), `src/pascard/surface_resolve.ml:1330-1420` (Datum integer
   operands), `src/pascard/canonical_v2.ml:945-960,1425-1445` (generic exact-arity
   datum guard), `src/pascard/family_fc_residual.ml` (full file).
10. Style authorities read: `sections/pascard.md` (full), locked fixture
    `test/family/locked_fc01/family_vesting_claim.pascard` (full), FC00/FC01-port/
    FC01-claim/FC03/FC05-vault/FC06/FC07 pascard examples (full), Phase 8 authority
    `PHASE8-DESIGN-ACTIONS.html` (keyword-targeted extraction around datum envelope,
    boundary forms, requirement forms).
11. Sibling/precedent artifacts read: CU-006, CU-011 (W2 siblings), CU-040 (w1-r2
    ACCEPTED), CU-030/CU-154/CU-204 (W1 accepted naming conventions).
12. coverage.jsonl CU-006/CU-011/CU-012 rows read (lane ids, dates, gate rows);
    review-log.jsonl CU-012 count = 0 (no earlier round; `reviewer: queued` correct).

## 7. What I did NOT check

- The other four language artifacts of this unit (out of scope — one artifact per
  review; their LIMITATIONS sections were read only as assembled claims and credited
  as proof of nothing).
- The Aiken sibling source (`crowdfund.ak`); the header's CU-011 enum-shift note is
  informational and consistent with the CU-011 artifact's own record.
- Post-lock route behavior (no such route exists; the artifact is pending-route per
  A6). No compilation, no evaluation, no corpus code executed (corpus is read-only).
- The translator's self-report (not in the repo; per bias control, never requested).
- Whether the revise lane's corrected artifact parses on a post-lock route — that
  gate belongs to the controller at integration.

## 8. Verdict

**REVISE** — one revise round (this is round 1 of at most 2). Exact corrections: F-1
(restore datum arity 6 with a disclosed coarsened `donation_policy_id` field — or
record the fail-closed posture honestly; add the donation-UTxO spend-class limitation;
restate the net acceptance relation), F-2 (`total_sum` → `totalSum`), F-3 (lane id
`w2-cu-012-pascard`; align the translation date). Keep the disclosed
`Datum.total_sum >= Datum.goal` goal gate (sanction confirmed, O-1) and the
StartsAfter mapping (verified, §2). a6_confirmed: **true** — on correction, the
artifact is eligible for accepted-pending-route: every form it uses is
authority-sanctioned and the pre-lock parse failure is reproduced and logged above.
