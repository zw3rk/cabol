# VERDICT: REVISE — CU-138-plutus-apps-use-case-escrow × adabasic (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (workspace instructions); review-round
  label per the ask: W2-r1, dossier date 2026-09-22 (campaign plan T-21); checks executed and dossier
  written 2026-09-26.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring
  (T-19/T-12) — 120 artifacts across 24 units …", 2026-09-26 13:48:55 +0900), branch
  `integration/corpus-idiomatic-translation-20260917`; no branch switch, git read-only only.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas`
  sha256 `5482b379c4e1c138620c999f7afef98017df1782d6dc358307e2d93c59f85262` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin and the `coverage.jsonl` row for this cell
  (my read-only grep).**
- **a6_confirmed: true** (§6): every locked-surface form the artifact uses is fixture/authority
  sanctioned, and the pre-lock route rejection is reproduced byte-for-byte and logged. Once the single
  class-3 record correction (§5, F-1) lands, the cell's disposition is **accepted-pending-route**.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w2-r1/CU-138-plutus-apps-use-case-escrow-adabasic/`, created with `mkdir -p`). No campaign
  ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) was modified — `coverage.jsonl` was read once, read-only, to test
  header/ledger consistency (W1/w2-r1 dossier precedent). No `src/`, `test/`, `Makefile`, `examples/`
  (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or
  locked-surface-migration file was created, modified, or staged. The artifact and its unit companions
  were not modified. No corpus code was executed (corpus files read and hashed only). No `dune build`
  / `make` was run; the parse check used the pre-existing `_build/install/default/bin/adabasic`
  exactly as the ask prescribed.
- bias control: the translator's self-report was not requested, not reconstructed, and is not in the
  repo. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; **none was credited as proof** — every claim below was re-derived this session from the
  artifact bytes, the corpus source (read in full, 381 lines), the corpus-pinned plutus checkout
  `c3077e3665ff`, the Phase 8 authority, the locked fixture, the style guide, accepted campaign
  precedent bytes/dossiers, or the ledger.

## 0. Verdict in one paragraph

**One finding in six classes: a class-3 (idiomaticity/records) violation of ABA-22.** The artifact
itself is a fully sanctioned locked-surface translation of the Escrow `validate` policy
(Escrow.hs:206-215): the inexpressible Redeem arm fails closed (ABA-22 rung b, the accepted CU-017
bare-REJECT pattern), both expressible Refund legs are spelled exactly (fixture forms), every source
line citation and every pinned-helper citation I tested is accurate, the Refund fence derivation is
independently re-derived below and is exact on both finite bound classes, all relocations and ABI
changes are disclosed, and the parse gate is reproduced byte-for-byte. The single defect is in the
companion record: ABA-22 mandates "Every LIMITATIONS language section must state the net acceptance
relation against the source", and the adabasic section of `LIMITATIONS.md` (:9-16) claims "Redeem arm
fails closed … (ABA-22 rung b)" (:9) **without** the net relation sentence — while all four sibling
sections of the same file carry one (cabol:22, cardalog:38, karda:52, pascard:69) and the artifact
banner states it in full (.abas:76-83). The campaign enforced exactly this record requirement in
CU-154-adabasic w1-r1 (C-2: "Restate the net acceptance relation"; verified fixed in w1-r2 at
LIMITATIONS.md:12). Correction is one sentence (§5). Two header tokens (`lane:` zero-padding, `date:`)
diverge from the ledger row in exactly the wave-wide way the accepted record treats as a carried,
controller-level convention matter (w2-r1 CU-006 dossier S-1/O-2; accepted W1 bytes carry identical
drift) — non-blocking observations (§5).

## 1. Class 1 — fidelity (blocking): PASS, zero findings

Source read **in full** (381 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs`,
sha256 `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371` (my `shasum -a 256`;
matches the ask's expected value, the artifact header :6, and SOURCE.md:9).

The on-chain policy is `validate` (:206-215), a two-arm spending validator:

| Source element (Escrow.hs) | Disposition in artifact | Evidence |
|---|---|---|
| `Redeem` arm fence: `escrowDeadline \`after\` txInfoValidRange` (:211) | Not spelled — needs the validity **upper** bound; locked surface exposes only `Ctx.ValidityStart` (ABA-08; LD-A3 names a full interval with no locked spelling — ABA-20 gap table). Arm fails closed: `REJECT "redeem cannot be verified"` (.abas:108) | .abas:36-53 grounding; LIMITATIONS.md:9; style-guide ABA-20 table ("Full validity interval access … Gap until spelled") |
| `Redeem` arm targets: `all (meetsTarget …) escrowTargets` (:212, :195-204) — `valuePaidTo … \`geq\` vl` (:197-198), singleton `scriptOutputsAt` + `OutputDatumHash` equality + `vl' \`geq\` vl` (:199-204) | Not spelled — output enumeration, value comparison, and list iteration all unsanctioned (ABA-13, ABA-20). Same fail-closed arm | .abas:43-49; LIMITATIONS.md:9; ABA-13 ("no loop on the locked surface"), ABA-08 DON'T (`Ctx.Tx.Outputs` invented-field prohibition) |
| `Refund` arm fence: `(escrowDeadline - 1) \`before\` txInfoValidRange` (:214) | Spelled: `REQUIRE Ctx.ValidityStart >= DepositDatum.Deadline` (.abas:113) | Derivation independently verified — §1.1 below |
| `Refund` arm signature: `txSignedBy … (unPaymentPubKeyHash contributor)` (:215) | Spelled: `REQUIRE DepositDatum.Contributor IN Ctx.Signers` (.abas:116) | txSignedBy verified verbatim at pinned `PlutusLedgerApi/V2/Contexts.hs:223-226` (`case find ((==) k) txInfoSignatories of Just _ -> True; Nothing -> False`) — typed membership, exactly LD-A3's `IN` semantics; Escrow.hs:71 imports it via `Plutus.Script.Utils.V2.Contexts`, whose module header I read (re-export module) |
| Redeemer type `Action = Redeem \| Refund` (:175), `unstableMakeIsData` (:182, tags 0/1 by declaration order) | `SELECT CASE REDEEMER` with `CASE Redeem` / `CASE Refund` / `CASE ELSE → REJECT "unsupported redeemer"` (.abas:102-122) — matches the source's IsData decode failure on any other shape | LD-A4 supplemental form (PHASE8-DESIGN-ACTIONS.html:753-760, my grep); ABA-12 |
| `DatumType Escrow = PaymentPubKeyHash` (:180) | Widened to record `{Contributor, Deadline}` under ABA-24(3) parameter relocation; source-shaped bare-key datums reject at the `DIM` — disclosed | .abas:25-34, :85-89, :97-100; LIMITATIONS.md:10, :12 |
| `EscrowParams` = `makeLift` validator parameter (deadline + target list, :143-153) | Deadline relocates into the decoded datum (per-output selection — trust-model change disclosed); target list not carried (feeds only the inexpressible Redeem legs — CU-154 pattern) | .abas:25-34; LIMITATIONS.md:10-11; CU-154 w1-r1 C-2 record ("amounts omitted … feeding only the gapped leg") confirms the cited pattern exists |
| Off-chain client code: `typedValidator`/`escrowContract`/`pay`/`redeem`/`refund`/`payRedeemRefund`/`covIdx` (:217-381) | Untranslated; recorded as off-chain scope | .abas:21-23; LIMITATIONS.md:15 (":217-378" — endpoint/driver bodies indeed run :217-:378; `covIdx` at :380-381) |

No policy-bearing literal, branch, operator, or state transition is missing, altered, or inverted
without a limitations entry. Purpose: spending source, `SPENDING CONTEXT` artifact (.abas:96) — never
swapped (A9). No silent simplification.

### 1.1 Refund fence derivation — independently re-derived, exact

Claim under audit (.abas:55-68; LIMITATIONS.md:18 lane uncertainty asks the reviewer to confirm):
`(escrowDeadline - 1) \`before\` range` ⟺ the range's inclusive lower bound `>= deadline` ⟺
`Ctx.ValidityStart >= Deadline` under LD-A3 normalization — exact on both finite bound classes.

My derivation from the corpus-pinned plutus checkout `c3077e3665ff`
(`plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`, read at the cited lines):

- `before h (Interval f _) = lowerBound h < f` (:425-426 — cited :425-426 ✓ exact);
- `lowerBound a = LowerBound (Finite a) True` (:298-299 — cited :298-299 ✓ exact);
- `Ord (LowerBound a)` compares `inclusiveLowerBound` values (:277-279 — cited ":277-280"; the
  instance spans 277-279 with the `Haskell.Ord` wrapper at 281-282; substance exact);
- `inclusiveLowerBound` (:226-232 — cited ":225-231", one-line offset both ends; substance exact):
  closed `t → t`; open `Finite x → Finite (succ x)`; infinities unchanged.

So the fence is `inclusiveLowerBound f > Finite (deadline - 1)`, i.e. (integer POSIXTime)
`inclusiveLowerBound f >= deadline`. LD-A3 fixes `Ctx.ValidityStart` = closed `t → t`, open
`t → t+1 ms` = exactly `inclusiveLowerBound f`. Closed lower `x`: source holds iff `x >= d`;
artifact `ValidityStart = x`, requires `x >= d` — identical. Open lower `x`: source holds iff
`succ x >= d` i.e. `x >= d-1`; artifact `ValidityStart = x+1`, requires `x+1 >= d` — identical.
**Exact on both finite classes, as the banner claims** (and unlike the ABA-21 vodka/opshin defaults
this is derived per-helper from the pinned Interval.hs — the ABA-21 method, here grounded in the
helper's own source). Non-finite classes: NegInf lower bound — source `Finite (d-1) < NegInf` is
False (rejects), surface evaluation rejects infinite bounds (LD-A3) — both reject ✓. PosInf/empty —
source `Finite (d-1) < PosInf` is True (accepts), surface rejects — fail-closed tick on a class the
ledger never emits, **disclosed** at .abas:66-68 and LIMITATIONS.md:14 ✓.

### 1.2 Redeem-arm posture choice (lane-flagged style question)

The lane disclosed (LIMITATIONS.md:18) choosing the CU-017 bare-`REJECT` ladder over a CU-012-style
`REQUIRE Ctx.ValidityStart < Deadline` prefix. ABA-22's DO explicitly sanctions the CU-017
bare-REJECT ladder (.abas:48,57,63,65 cited by the style guide); the banner's reason is sound — the
expressible lower-bound test bounds nothing (a range starting before the deadline may extend past
it), so the extra `REQUIRE` changes no acceptance and accepting would authorize unverified state
transitions (ABA-22 rung b). **The choice is sanctioned and the disclosure is honest; no finding.**

## 2. Class 2 — surface legality (blocking): PASS, zero findings

Full form inventory of the artifact body (.abas:91-124), each form against its sanction:

| Form | Sanction |
|---|---|
| `CONTRACT FamilyPlutusAppsEscrow` … `END CONTRACT` (:91, :124) | fixture :1/:15; ABA-01, ABA-17 (`Family<Unit><Phrase>` PascalCase) |
| `TARGET PlutusV3` (:92) | fixture :2; ABA-03 (the pre-lock route's dotted-name demand is the A6 caveat, §6) |
| `USES EscrowDatumV1` (:93) | fixture :3 form; campaign datum-module stand-in disclosed (:85-89, LIMITATIONS.md:13) — the accepted CU-148 (`USES PubKeyDatumV1`) / CU-154 (`USES VestingParamsV1`) pattern; CU-154 w1-r1 dossier: schema modules are "named locked-surface imports, not yet resolvable at the base commit … A6 applies" |
| `VALIDATOR Escrow` + `SPENDING CONTEXT Ctx` (:95-96) | fixture :5-6; ABA-04 |
| `DIM DepositDatum AS EscrowDatum = Ctx.Datum` (:100) | fixture :7; ABA-07; exported-type spelling (not the module name) — the CU-017 pilot-r1 F-1 lesson, applied correctly |
| `SELECT CASE REDEEMER` / `CASE Redeem` / `CASE Refund` / `CASE ELSE` / `END SELECT` (:102-122) | LD-A4 supplemental (PHASE8 html:753-760, verbatim shape incl. `REJECT "unsupported redeemer"`); ABA-12; explicit totality |
| `REJECT "redeem cannot be verified"` (:108), `REJECT "unsupported redeemer"` (:121) | LD-A4 supplemental `REJECT "refund is unavailable"`; ABA-06 quoted message |
| `REQUIRE Ctx.ValidityStart >= DepositDatum.Deadline` (:113) | fixture :11 form; ABA-14 |
| `REQUIRE DepositDatum.Contributor IN Ctx.Signers` (:116) | fixture :10 form; ABA-15 |
| `ACCEPT` (:117); every path terminates explicitly | fixture :13; ABA-05 |
| Apostrophe comments throughout (:1-89, :97-99, …) | LD-A3 comment law; ABA-02/ABA-18; no `*>`, `REM`, `%`, `//`, `{…}` anywhere (my full read) |

No invented syntax, no pre-lock/locked mixing (ABA-19: `TARGET PlutusV3` + only fixture/authority
forms throughout), no cross-language leakage, no pseudo-imports, no embedded UPLC (A7). Route
behavior is not the legality test (rubric §5): the exit-1 rejection is the expected pre-lock-route
response to the fixture spelling itself — see §6.

## 3. Class 3 — idiomaticity (quality): **FAIL — one finding (F-1)**

Conforming (artifact proper): naming per ABA-17 (`FamilyPlutusAppsEscrow`, `Escrow`, `Ctx`,
`DepositDatum`, fields `Contributor`/`Deadline` PascalCase, keywords UPPERCASE); layout per ABA-18
(four-space indent per level — 4/8/12 through the SELECT ladder; one statement per line; apostrophe
rationale comments); one `REQUIRE` per policy condition in source order with grounding comments
(ABA-10); long header analysis block is the campaign's accepted shape for gap records (CU-154 w1-r1
§5: "long header analysis block is the campaign's accepted shape"; accepted CU-017 carries a 46-line
comment banner, my grep -c). The body reads like the fixture plus the LD-A4 SELECT CASE — the
canonical idiom for this policy shape.

- **F-1 (ABA-22, records — REVISE, exact correction below).** ABA-22: "**Every** LIMITATIONS language
  section must state the net acceptance relation against the source — weaker / stronger / 'neither
  weaker nor stronger'"; DON'T: "claim fail-closed without the net relation sentence."
  `LIMITATIONS.md` adabasic section (:9-16) claims "Redeem arm fails closed … (ABA-22 rung b)" (:9)
  and records every gap's direction per entry, but **never states the net acceptance relation
  sentence**. All four sibling sections of the same file comply — cabol:22 ("net relation: strictly
  stronger there"), cardalog:38 ("Net acceptance relation (CLG-17): stronger than the source
  today …"), karda:52 ("net acceptance strictly stronger"), pascard:69 ("Net acceptance relation: the
  artifact is strictly weaker than the source") — and the artifact banner carries the full statement
  (.abas:76-83: "Net acceptance relation: neither weaker nor stronger in general …"), so the unit is
  internally inconsistent and the adabasic section is the outlier. Campaign precedent enforces this
  exact record content: CU-154-adabasic w1-r1 correction C-2 included "Restate the net acceptance
  relation for the new posture", and w1-r2 verified the fix at LIMITATIONS.md:12 ("the net relation —
  near-verbatim round-1's suggested sentence").
  **Exact correction (fresh revise lane):** in
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/LIMITATIONS.md`,
  adabasic section, add one sentence (e.g. after the :9 Redeem bullet or as a closing bullet):
  "Net acceptance relation: neither weaker nor stronger in general. On deposits whose datum deadline
  equals the instance deadline the artifact is strictly stronger than the source (every Redeem is
  rejected; the source's Refund runs are accepted modulo the PosInf/empty-range tick); it is weaker
  only through the disclosed relocation — a contributor self-declaring an early datum deadline can
  refund before the instance deadline." (This mirrors the banner at .abas:76-83, so the revise lane
  needs no re-derivation.) The artifact bytes require **no** change.

## 4. Class 4 — honesty (blocking): PASS, zero findings

Every testable claim in the artifact banner, SOURCE.md, LIMITATIONS.md, and VERIFICATION.md was
audited against reality:

- **Source line citations** (my full read of Escrow.hs): `validate` :206-215 ✓; `DatumType Escrow =
  PaymentPubKeyHash` :180 ✓; `Action = Redeem | Refund` :175 + `unstableMakeIsData` :182 ✓;
  `EscrowParams` + `makeLift` :143-153 ✓; `meetsTarget` :195-204 (pubkey leg :197-198, script leg
  :199-204) ✓; off-chain plumbing :217-378 ✓; on-chain Refund constraining neither destination nor
  spent set, filtering at :341-345 off-chain ✓ (:213-215 has only the two legs; `flt`/`spendUtxosFromTheScriptFilter`
  at :342-343).
- **Pinned-helper citations** (corpus checkout `plutus/c3077e3665ff`, my greps/reads): `before`
  :425-426 ✓ exact; `after` :430-431 ✓ exact; `lowerBound` :298-299 ✓ exact; `inclusiveLowerBound`
  cited ":225-231" vs actual :226-232, `Ord LowerBound` cited ":277-280" vs actual instance :277-279 —
  one-line citation offsets, substance exact (observation O-3, non-blocking); `txSignedBy` =
  `find ((==) k) txInfoSignatories` at `PlutusLedgerApi/V2/Contexts.hs:223-226` ✓ verbatim;
  re-export via `Plutus.Script.Utils.V2.Contexts` ✓ (module header read; Escrow.hs:71 imports it
  thence).
- **Derived claims**: the Refund fence equivalence — re-derived independently (§1.1), exact as
  claimed, including both non-finite edge behaviors; the banner's "Net acceptance relation"
  paragraph (.abas:76-83) — accurate: stronger on Redeem (rejects all), Refund equal modulo the
  disclosed PosInf tick and datum-deadline relocation, weaker only via self-declared early datum
  deadlines.
- **LIMITATIONS.md**: all eight adabasic entries are true of the bytes; the lane uncertainties (:18)
  are genuine and disclosed, not concealed — the fence derivation checks out (§1.1), and the
  bare-REJECT style choice is sanctioned (§1.2). No overstated fidelity, no missing limitation I
  could identify, no fake verification data.
- **SOURCE.md**: row CC-0138 ✓ (W2-selection.md:14 lists CC-0138); repo/pin/path ✓ (checkout);
  source sha256 ✓ (my hash); license Apache-2.0 ✓ (pinned `LICENSE` reads "Apache License
  Version 2.0, January 2004"); base commit ✓; "Provenance verified by lane: yes" consistent with the
  exact header hash/pin I re-verified independently.
- **VERIFICATION.md**: reproduced byte-for-byte (§6).

## 5. Class 5 — license/provenance (blocking): PASS, zero findings (two systemic observations)

Header block (.abas:1-12) carries all A1 fields: `unit-id` ✓, `corpus-row: CC-0138` ✓,
`source-repo: IntersectMBO/plutus-apps` ✓, `source-commit: dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`
✓ (checkout path), `source-path` ✓, `source-sha256` ✓ (my hash), `license: Apache-2.0` ✓ (pinned
LICENSE), `purpose: spending` ✓, `base-commit: 2c2700dcc…` ✓, `lane`/`date` ✓ (observations below),
`reviewer: queued` ✓ correct for a first review round (ABA-24(1); no earlier review round exists for
this artifact). Lowercase-hyphen key casing matches the accepted W1/pilot bytes (CU-005/CU-017
headers identical in form — campaign convention superseding the ABA-02 Camel-Case sketch). A8 clean:
Apache-2.0, no GPL/AGPL question.

- **O-1 (systemic, controller-level — NOT a cell correction):** header :11 `lane: w2-cu-0138-adabasic`
  vs the `coverage.jsonl` row for these exact bytes `"lane": "w2-cu-138-adabasic"` — zero-padding-only
  difference; wave prefix, `cu` namespace, language suffix all match ABA-24(2). Wave-uniform: sibling
  W2 headers I read pad identically (CU-135 `w2-cu-0135-…`, CU-136 `w2-cu-0136-…`), and the accepted,
  ledger-pinned record carries the identical drift (pilot CU-005 header `pilot-cu-0005-adabasic` vs
  ledger `pilot-cu-005-adabasic`; CU-017 `pilot-cu-0017-…` vs `pilot-cu-017-…`; CU-148
  `pilot-cu-0148-…` vs `pilot-cu-148-…`; w2-r1 CU-006 dossier S-1 reached the same disposition). No
  per-cell edit could converge without desynchronizing the wave.
- **O-2 (systemic, controller-level — NOT a cell correction):** header :10 `date: 2026-09-24`
  (lane authoring date, uniform across the W2 headers I read: CU-135/CU-136/CU-006 all 2026-09-24)
  vs SOURCE.md:12 "Translation date: 2026-09-26" and the `coverage.jsonl`/VERIFICATION.md gate date
  2026-09-26 (controller assembly/mechanical-gate date — SOURCE.md shows the same 2026-09-26 pattern
  for CU-135/CU-136). Both dates are recorded and consistent with their roles; same disposition as
  w2-r1 CU-006 O-2.

## 6. Class 6 — parse evidence (blocking): PASS; **a6_confirmed = true**

VERIFICATION.md:11-14 records: command `dune exec adabasic -- parse <artifact>` (executed via
`_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `…abas:92:1: [ABAS-E2101] TARGET requires a dotted target name`.

My reproduction (exact command run from `/Users/angerman/Projects/zw3rk/cabol`, pre-existing binary,
no build):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas:92:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1, diagnostic byte-identical to VERIFICATION.md:14 and to the `coverage.jsonl` row for these
bytes (my read-only grep). A6 determination (rubric §5): (a) every locked-surface form the artifact
uses is fixture/authority-sanctioned (§2 inventory — the rejecting line :92 `TARGET PlutusV3` is the
fixture's own spelling, fixture :2); (b) the parse failure is reproduced and logged. The rejection
stems from the pre-lock route's dotted-name demand, not from any unsanctioned construct.
**a6_confirmed: true.** Once F-1 lands, recommended recording: **accepted-pending-route** — never
weaken the artifact to satisfy the pre-lock route.

## 7. Checks run (all this session; each passed unless stated)

1. `shasum -a 256` artifact → `5482b379…f85262` = ask pin = `coverage.jsonl` row ✓
2. `shasum -a 256` + `wc -l` corpus source → `90e45685…ff371`, 381 lines = ask/SOURCE.md/header ✓
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic reproduced ✓ (§6)
4. Full reads: artifact (124 lines), Escrow.hs (381), REVIEW-RUBRIC.md, sections/adabasic.md,
   locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 `964b9604…f649d9`,
   matches the style-guide pin :9), SOURCE.md, LIMITATIONS.md, VERIFICATION.md
5. Pinned-helper verification at corpus checkout `plutus/c3077e3665ff` (`grep -n`/`sed -n`):
   Interval.hs `before` :425-426, `after` :430-431, `lowerBound` :298-299, `inclusiveLowerBound`
   :226-232, `Ord LowerBound` :277-279; V2/Contexts.hs `txSignedBy` :223-226; Script.Utils.V2.Contexts
   module header (re-export) ✓
6. License: `head` pinned plutus-apps `LICENSE` → Apache License 2.0 ✓
7. Phase 8 authority: `grep -n "SELECT CASE REDEEMER" -A 12 PHASE8-DESIGN-ACTIONS.html` → LD-A4
   supplemental form at html:753-760 ✓
8. Refund-fence derivation re-derived from first principles (§1.1) ✓
9. Convention census (read-only greps/reads): accepted headers CU-005/CU-017; W2 sibling headers
   CU-135/CU-136/CU-148/CU-154 (USES stand-in pattern, lane/date casing); `coverage.jsonl` rows for
   this unit (sha/lane/date/diagnostic) and all adabasic lane ids; `waves/W2-selection.md:14`
   (CC-0138 membership) ✓
10. Precedent dossiers read: w2-r1 CU-006-adabasic (systemic header-token treatment S-1/O-2);
    w1-r1 + w1-r2 CU-154-adabasic (ABA-22 net-relation enforcement, C-2) ✓
11. `git log -1` → HEAD `908fdbacc` (read-only; no branch switch, no staging) ✓

## 8. Not checked / not done

- No `dune build` / `make` (forbidden by the ask); the parse used the pre-existing installed binary
  exactly as prescribed. Had it been missing/stale I would have recorded that instead of building.
- No corpus code executed (read/hash only); the corpus checkout is a directory snapshot — git-object
  provenance of the pin dirs not independently confirmed (same scope as the lane's disclosed
  uncertainty and the w2-r1 CU-006 dossier).
- Sibling-language artifacts of this unit (cabol/cardalog/karda/pascard) are out of scope for this
  per-artifact review; their LIMITATIONS.md sections were read only to calibrate the net-relation
  convention (and to confirm the unit's cross-language consistency, which holds: same subject, same
  relocations disclosed, per-surface postures differ by capability as their sections state).
- The corpus catalogue table row CC-0138 file itself was not hashed; row id/repo/path/license were
  cross-verified via SOURCE.md against the pinned checkout + LICENSE + W2-selection.md membership.
- L-5 authorship-process provenance (which lane instance authored the bytes) is not recorded in the
  repo — bias control honored by construction.

## 9. Verdict law application

REVISE — one class-3 finding (F-1, ABA-22 net-relation sentence missing from the LIMITATIONS.md
adabasic section), exact correction stated in §3; the artifact bytes need no change. Classes 1, 2, 4,
5, 6 pass with zero findings; a6_confirmed true (§6). This is round 1 of at most 2 revise rounds
(plan L-5); the correction goes to a fresh lane with these notes. No class-4 trigger, so REJECT is
not on the table; nothing here is fabricated or dishonest — to the contrary, the lane's grounding
citations and disclosed uncertainties all checked out under independent re-derivation.
