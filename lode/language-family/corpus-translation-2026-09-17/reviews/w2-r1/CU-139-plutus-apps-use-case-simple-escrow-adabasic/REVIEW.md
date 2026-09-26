# VERDICT: REVISE — CU-139-plutus-apps-use-case-simple-escrow × adabasic (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (workspace instructions); review-round
  label per the ask: W2-r1, dossier date 2026-09-22 (campaign plan T-21); checks executed and dossier
  written 2026-09-26.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring
  (T-19/T-12) — 120 artifacts across 24 units …", 2026-09-26 13:48:55 +0900), branch
  `integration/corpus-idiomatic-translation-20260917`; no branch switch, git read-only only.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.abas`
  sha256 `78f716b4b35f42a8498e674a7d8f953a6b75d4e05aaa0be82f321b493dff7b19` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin byte-for-byte.**
- **a6_confirmed: true** (§6): every locked-surface form the artifact uses is fixture/authority
  sanctioned, and the pre-lock route rejection is reproduced byte-for-byte and logged. Once the single
  class-3 record correction (§3, F-1) lands, the cell's disposition is **accepted-pending-route**.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w2-r1/CU-139-plutus-apps-use-case-simple-escrow-adabasic/`, created with `mkdir -p`). No
  campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) was modified — `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  was read once, read-only, to test header/ledger consistency (w2-r1 CU-138 dossier precedent). No
  `src/`, `test/`, `Makefile`, `examples/` (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, or locked-surface-migration file was created, modified, or staged. The
  artifact and its unit companions were not modified. No corpus code was executed (corpus files read
  and hashed only). No `dune build` / `make` was run; the parse check used the pre-existing
  `_build/install/default/bin/adabasic` exactly as the ask prescribed.
- bias control: the translator's self-report was not requested, not reconstructed, and is not in the
  repo. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; **none was credited as proof** — every claim below was re-derived this session from the
  artifact bytes, the corpus source (read in full, 188 lines), the corpus-pinned plutus checkout
  `c3077e3665ff`, the Phase 8 authority, the locked fixture, the style guide, the campaign ledger
  (read-only), and the w2-r1 sibling dossier.

## 0. Verdict in one paragraph

**One finding in six classes: a class-3 (idiomaticity/records) violation of ABA-22** — the identical
shape as the w2-r1 CU-138-adabasic dossier's F-1, reached independently from the rule text and the
bytes. The artifact itself is a fully sanctioned locked-surface translation of the SimpleEscrow
`validate` policy (SimpleEscrow.hs:109-126): the inexpressible Redeem arm fails closed (ABA-22 rung b,
the accepted CU-017 bare-REJECT pattern), both expressible Refund legs are spelled exactly in source
order (fixture forms), every source line citation and every pinned-helper citation I tested is
accurate, the Refund fence derivation is independently re-derived below and is exact on both finite
bound classes, the no-relocation claim is true (payee and deadline are datum-carried in the source),
the datum-schema narrowing and both non-finite edge behaviors are disclosed, and the parse gate is
reproduced byte-for-byte. The single defect is in the companion record: ABA-22 mandates "Every
LIMITATIONS language section must state the net acceptance relation against the source", and the
adabasic section of `LIMITATIONS.md` (:9-15) claims "Redeem arm fails closed (ABA-22 rung b)" (:9)
**without** the net relation sentence — while all four sibling sections of the same file carry one
(cabol:21, cardalog:35, karda:50, pascard:61) and the artifact banner states it in full
(.abas:70-76). Correction is one sentence (§3). Two header tokens (`lane:` zero-padding, `date:`)
diverge from the ledger row in exactly the wave-wide way the accepted record treats as a carried,
controller-level convention matter (w2-r1 CU-138 dossier O-1/O-2) — non-blocking observations (§5).

## 1. Class 1 — fidelity (blocking): PASS, zero findings

Source read **in full** (188 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs`,
sha256 `04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756` (my `shasum -a 256`;
matches the ask's expected value, the artifact header :6, and SOURCE.md:9).

The on-chain policy is `validate` (:109-126), a two-arm spending validator over datum
`EscrowParams{payee, paying, expecting, deadline}` (:48-58; `DatumType Escrow = EscrowParams` :96)
and redeemer `Action = Redeem | Refund` (:67-68; `RedeemerType Escrow = Action` :95;
`unstableMakeIsData` :186):

| Source element (SimpleEscrow.hs) | Disposition in artifact | Evidence |
|---|---|---|
| `Redeem` fence: `deadline params \`after\` txInfoValidRange txInfo` (:114) | Not spelled — an **upper**-bound test (`after h (Interval _ t) = upperBound h > t`); locked surface exposes only `Ctx.ValidityStart` (ABA-08; LD-A3 names a full interval with no locked spelling — ABA-20 gap table). Arm fails closed: `REJECT "escrow redeem cannot be verified"` (.abas:108) | .abas:31-38 grounding; LIMITATIONS.md:9; pinned `V1/Data/Interval.hs:557` (my grep) |
| `Redeem` payment: `valuePaidTo txInfo (unPaymentPubKeyHash $ payee params) \`geq\` expecting params` (:116) | Not spelled — output enumeration, Value aggregation and Value comparison unsanctioned (ABA-13, ABA-20). Same fail-closed arm | .abas:39-47; LIMITATIONS.md:10; `valuePaidTo ptx pkh = mconcat (pubKeyOutputsAt pkh ptx)` verified verbatim at pinned `V2/Contexts.hs:238-240` |
| `Refund` signature: `txSignedBy txInfo (unPaymentPubKeyHash (payee params))` (:121) | Spelled: `REQUIRE EscrowDatum.Payee IN Ctx.Signers` (.abas:112) | `txSignedBy TxInfo {txInfoSignatories} k = case find ((==) k) txInfoSignatories of …` verified verbatim at pinned `V2/Contexts.hs:223-227` — typed membership, exactly LD-A3's `IN` semantics |
| `Refund` fence: `(deadline params - 1) \`before\` txInfoValidRange txInfo` (:123) | Spelled: `REQUIRE Ctx.ValidityStart >= EscrowDatum.Deadline` (.abas:116) | Derivation independently re-derived — §1.1 below; exact on both finite classes |
| Leg order within Refund (`signed` :121 then `lapsed` :123) | Kept in source order (signer REQUIRE .abas:112 before fence REQUIRE .abas:116), as the banner claims (:49) | my side-by-side read; ABA-10 policy order |
| Redeemer totality: any non-`Redeem`/`Refund` shape fails the source's IsData decode (:67-68, :186) | `CASE ELSE → REJECT "unsupported redeemer"` (.abas:118-121) | LD-A4 supplemental form; ABA-12 |
| Datum: `EscrowParams` 4 fields (:48-58) | Narrowed to stand-in record `{Payee, Deadline}` — the two fields the expressible policy reads; `paying`/`expecting` Values have no locked-surface type and feed only the gapped Redeem legs and the off-chain lock endpoint (:133) | .abas:78-90 schema note; LIMITATIONS.md:11; disclosed "source-shaped four-field datums narrow to the record at the DIM"; narrowing is policy-neutral for the carried fields |
| Off-chain client code: `lockEp`/`redeemEp`/`refundEp` (:130-182), schema (:62-65), error/success types (:70-91) | Untranslated; recorded as off-chain scope | .abas:25-27; LIMITATIONS.md:14; my read confirms endpoint bodies run :131-182 |
| Escrow magnitudes (`paying`/`expecting`) never read by `validate` outside the gapped Redeem leg | Recorded: "unenforceable on this surface … only the signer and fence legs are rendered" | LIMITATIONS.md:15; my read of :109-126 confirms `validate` reads only `payee`, `deadline`, and (in the gapped leg) `expecting`/`paying` via :116 |

No policy-bearing literal, branch, operator, or state transition is missing, altered, or inverted
without a limitations entry. Purpose: spending source (`V2.mkTypedValidator` + `escrowAddress`
:98-106), `SPENDING CONTEXT Ctx` artifact (.abas:97) — never swapped (A9). No silent simplification.
The banner's no-relocation claim (.abas:23-25, :88-90: "the makeLift at :185 lifts the type for the
wallet side only, so no parameter relocates (ABA-24(3) not triggered)"; "payee and deadline are
datum-carried in the source too") is accurate — unlike sibling CU-138, whose `EscrowParams` is a
makeLift **validator parameter** (Escrow.hs:143-153), here `validate` takes `EscrowParams` as the
**datum** (:96, :109). The banner's net-acceptance claim (.abas:70-76, "strictly stronger than the
source") re-derives: on source-decodable datums the artifact's acceptance set is a strict subset of
the source's (Refund legs exact modulo the disclosed PosInf/empty-range tick; every Redeem rejected),
and the datum-shape deviation is disclosed separately (.abas:74-76, :87-88).

### 1.1 Refund fence derivation — independently re-derived, exact

Claim under audit (.abas:55-68; LIMITATIONS.md:17 lane uncertainty asks the reviewer to confirm):
`(deadline - 1) \`before\` range` ⟺ the range's inclusive lower bound `>= deadline` ⟺
`Ctx.ValidityStart >= Deadline` under LD-A3 normalization — exact on both finite bound classes.

My derivation from the corpus-pinned plutus checkout `c3077e3665ff`
(`plutus-ledger-api/src/PlutusLedgerApi/V1/Data/Interval.hs`, the file the banner cites, read at the
cited lines; definitions textually identical in `V1/Interval.hs:425-431`, my side-by-side read):

- `before h (Interval f _) = lowerBound h < f` (:550 — cited ":546-551"; comment :546, sig :547-549,
  def :550; substance exact);
- `lowerBound a = LowerBound (Finite a) True` (:390-391 — cited ":388-392"; substance exact);
- `Ord (LowerBound a)` compares `inclusiveLowerBound` values (:368 — cited ":363-368"; instance
  spans :363-368, substance exact);
- `inclusiveLowerBound` (:276-283 — cited ":276-283" ✓ exact): closed `t → t`; open `Finite x →
  Finite (succ x)`; infinities unchanged.

So the fence is `inclusiveLowerBound f > Finite (deadline - 1)`, i.e. (integer POSIXTime)
`inclusiveLowerBound f >= deadline`. LD-A3 fixes `Ctx.ValidityStart` = closed `t → t`, open `t →
t+1 ms` (Phase 8 authority LD-A3 table, my extraction) = exactly `inclusiveLowerBound f`. Closed
lower `x`: source holds iff `x >= d`; artifact `ValidityStart = x`, requires `x >= d` — identical.
Open lower `x`: source holds iff `succ x >= d` i.e. `x >= d-1`; artifact `ValidityStart = x+1`,
requires `x+1 >= d` — identical. **Exact on both finite classes, as the banner claims** (derived
per-helper from the pinned Interval.hs — the ABA-21 method, not a family default). Non-finite
classes: NegInf lower bound — source `Finite (d-1) < NegInf` is False (rejects), surface evaluation
rejects infinite bounds (LD-A3) — both reject ✓. PosInf/empty — source `Finite (d-1) < PosInf` is
True (accepts), surface rejects — fail-closed tick on a class the ledger never emits, **disclosed**
at .abas:64-66 and LIMITATIONS.md:13 ✓. Corroboration the banner cites: the source's own refund
driver validates in `Interval.from (deadline params)` (:173, my read) — lower-bound `>= deadline`,
agreeing with the `>=` reading ✓.

### 1.2 Redeem-arm posture (fail-closed rung b) — sanctioned, honestly recorded

ABA-22 rung (b) applies: neither Redeem leg is expressible (upper-bound fence — ABA-20 full-interval
gap; payment — output enumeration/value comparison gap, ABA-13/ABA-20), and accepting a Redeem
without the payment leg would authorize draining the escrow without paying the payee — an unverified
state transition (.abas:44-47). The bare-`REJECT` ladder spelling is ABA-22's own DO (CU-017
pattern). The banner explains why no expressible necessary condition is kept: the lower-bound test
bounds nothing for a before-deadline requirement. Choice sanctioned; disclosure honest; no finding.

## 2. Class 2 — surface legality (blocking): PASS, zero findings

Full form inventory of the artifact body (.abas:92-124), each form against its sanction:

| Form | Sanction |
|---|---|
| `CONTRACT FamilyPlutusAppsSimpleEscrow` … `END CONTRACT` (:92, :124) | fixture :1/:15; ABA-01, ABA-17 (`Family<Unit><Phrase>` PascalCase; sibling CU-138's `FamilyPlutusAppsEscrow` pattern) |
| `TARGET PlutusV3` (:93) | fixture :2; ABA-03 (the pre-lock route's dotted-name demand is the A6 caveat, §6) |
| `USES EscrowParamsV1` (:94) | fixture :3 form (`USES VestingDatumV1`); campaign datum-module stand-in disclosed (:78-90, LIMITATIONS.md:12) — no schema products resolve at the base commit; named for the source data type, deliberately distinct from CU-138's `EscrowDatumV1` |
| `VALIDATOR Escrow` + `SPENDING CONTEXT Ctx` (:96-97) | fixture :5-6; ABA-04 |
| `DIM EscrowDatum AS EscrowParams = Ctx.Datum` (:100) | fixture :7; ABA-07; exported-type spelling distinct from module name, mirroring fixture `DIM ClaimDatum AS VestingDatum` under `USES VestingDatumV1` |
| `SELECT CASE REDEEMER` / `CASE Redeem` / `CASE Refund` / `CASE ELSE` / `END SELECT` (:102-122) | LD-A4 supplemental verbatim shape (PHASE8-DESIGN-ACTIONS.html, my extraction: "SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT \"refund is unavailable\" / CASE ELSE / REJECT \"unsupported redeemer\" / END SELECT"); ABA-12 explicit totality |
| `REJECT "escrow redeem cannot be verified"` (:108), `REJECT "unsupported redeemer"` (:121) | LD-A4 supplemental; ABA-06 quoted message (the :121 string is even the authority's own) |
| `REQUIRE EscrowDatum.Payee IN Ctx.Signers` (:112) | fixture :10 form; ABA-15; identity read from the decoded datum, no literal embedded (ABA-16, FAM-2) |
| `REQUIRE Ctx.ValidityStart >= EscrowDatum.Deadline` (:116) | fixture :11 form; ABA-14 |
| `ACCEPT` (:117); every path terminates explicitly | fixture :13; ABA-05 |
| Apostrophe comments throughout (:1-90, :98-99, …) | LD-A3 comment law; ABA-02/ABA-18; no `*>`, `REM`, `%`, `//`, `{…}` anywhere (my full read) |

No invented syntax, no pre-lock/locked mixing (ABA-19: `TARGET PlutusV3` + only fixture/authority
forms throughout), no cross-language leakage, no pseudo-imports, no embedded UPLC (A7). Route
behavior is not the legality test (rubric §5): the exit-1 rejection is the expected pre-lock-route
response to the fixture spelling itself — see §6.

## 3. Class 3 — idiomaticity (quality): **FAIL — one finding (F-1)**

Conforming (artifact proper): naming per ABA-17 (`FamilyPlutusAppsSimpleEscrow`, `Escrow`, `Ctx`,
`EscrowDatum`, fields `Payee`/`Deadline` PascalCase, keywords UPPERCASE); layout per ABA-18
(four-space indent per level — 4/8/12 through the SELECT ladder; one statement per line; apostrophe
rationale comments); one `REQUIRE` per policy condition in source order with grounding comments
(ABA-10); the long header analysis block is the campaign's accepted shape for gap records (sibling
CU-138 .abas carries the same 90-line banner shape through its w2-r1 review). The body reads like
the fixture plus the LD-A4 SELECT CASE — the canonical idiom for this policy shape.

- **F-1 (ABA-22, records — REVISE, exact correction below).** ABA-22 (sections/adabasic.md:380-384):
  "**Every** LIMITATIONS language section must state the net acceptance relation against the source —
  weaker / stronger / 'neither weaker nor stronger'"; DON'T: "claim fail-closed without the net
  relation sentence." `LIMITATIONS.md` adabasic section (:7-17) claims "Redeem arm fails closed
  (ABA-22 rung b)" (:9) and records every gap's direction per entry (:10 "artifact rejects every
  Redeem the source accepts"; :13 PosInf/NegInf directions; :15 "only the signer and fence legs are
  rendered"), but **never states the net acceptance relation sentence**. All four sibling sections of
  the same file comply — cabol:21 ("net acceptance: redeem strictly stronger (rejects all), refund
  neither weaker nor stronger (decision-exact)"), cardalog:35 ("Net acceptance relation (recorded in
  header per CLG-17): weaker than the source …"), karda:50 ("Net acceptance relation vs source:
  neither weaker nor stronger — …"), pascard:61 ("Net acceptance relation (PAS-19): artifact is
  strictly weaker than the source") — and the artifact banner carries the full statement
  (.abas:70-76: "Net acceptance relation: strictly stronger than the source. …"), so the unit is
  internally inconsistent and the adabasic section is the outlier. Campaign precedent enforces this
  exact record content: w2-r1 CU-138-adabasic F-1 (same shape, same disposition — its dossier §3
  records the w1-r1 CU-154 C-2 "restate the net acceptance relation" enforcement, verified fixed in
  w1-r2).
  **Exact correction (fresh revise lane):** in
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/LIMITATIONS.md`,
  adabasic section, add one sentence (e.g. after the :10 Redeem bullet or as a closing bullet):
  "Net acceptance relation: strictly stronger than the source — the artifact rejects every Redeem the
  source accepts, and on source-decodable datums the Refund legs are decision-exact on finite
  validity classes, modulo the disclosed PosInf/empty-range tick and the datum-schema narrowing at
  the DIM." (This mirrors the banner at .abas:70-76, so the revise lane needs no re-derivation.)
  The artifact bytes require **no** change.

## 4. Class 4 — honesty (blocking): PASS, zero findings

Every testable claim in the artifact banner, SOURCE.md, LIMITATIONS.md, and VERIFICATION.md was
audited against reality:

- **Source line citations** (my full read of SimpleEscrow.hs): `validate` :109-126 ✓;
  `EscrowParams` record :48-58 ✓; `DatumType Escrow = EscrowParams` :96 ✓; `RedeemerType Escrow =
  Action` :95 + `Action = Redeem | Refund` :67-68 + `unstableMakeIsData ''Action` :186 ✓;
  `makeLift ''EscrowParams` :185 ✓ (wallet-side lifting only — `validate` is compiled at :103);
  typed-validator/wrap reading the datum at validation :102-106 ✓; Redeem fence :114 ✓, payment :116
  ✓; Refund signature :121 ✓, fence :123 ✓; refund driver `Interval.from (deadline params)` :173 ✓;
  lock endpoint `paying params` :133 ✓; endpoints :131-182 ✓; dead commented-out duplicate fence at
  :125 exists (a comment; the adabasic lane did not carry it — correct, it is not policy; the cabol
  sibling disclosed it explicitly).
- **Pinned-helper citations** (corpus checkout `plutus/c3077e3665ff`, my greps/reads):
  `V1/Data/Interval.hs` — `before` :550 (cited ":546-551"), `after` :557 (cited ":553-558"),
  `lowerBound` :390-391 (cited ":388-392"), `upperBound` :396-397 (cited ":394-398"), `Ord
  UpperBound` compare :340 (cited ":335-340"), `Ord LowerBound` compare :368 (cited ":363-368"),
  `inclusiveLowerBound` :276-283 (cited exact) — all citation ranges contain the cited definitions,
  substance verbatim; `V2/Contexts.hs` — `txSignedBy` :223-227 ✓ verbatim, `valuePaidTo` :238-240 ✓
  verbatim. The banner's disclosed inference (LIMITATIONS.md:17): the pinned plutus checkout contains
  **no** `Plutus/V1/Ledger/Interval*` shim (my `find` returned nothing), so plutus-apps'
  `Ledger.hs:22` re-export (`import Plutus.V1.Ledger.Interval as Export` — my grep) cannot be
  chain-resolved in-corpus; the relied-on definitions are textually identical across
  `V1/Interval.hs:425-431` and `V1/Data/Interval.hs:546-558` (my side-by-side read). The uncertainty
  is disclosed, accurate, and the residual risk is honestly bounded.
- **Derived claims**: the Refund fence equivalence — re-derived independently (§1.1), exact as
  claimed, including both non-finite edge behaviors; the net-acceptance paragraph (.abas:70-76) —
  accurate for the recorded posture (strictly stronger on source-decodable inputs; datum-shape
  deviation disclosed at :74-76 and :87-88); the no-relocation claim — true (§1).
- **LIMITATIONS.md**: all seven adabasic entries (:9-15) are true of the bytes; the lane uncertainties
  (:17) are genuine and disclosed, not concealed — the fence derivation checks out (§1.1), the DIM
  narrow-vs-reject implementation question is disclosed both ways ("implementation-defined by the
  stand-in schema … disclosed both ways"), and "Parse route not run (interlock: no builds/parsers) —
  controller verifies" is consistent with VERIFICATION.md being the controller-run gate (dated
  2026-09-26; reproduced §6). One record defect: the missing net-relation sentence — recorded as the
  class-3 finding F-1 (§3), not an honesty break: the relation is stated in the banner and entailed
  by the section's own bullets; nothing is overstated and no limitation is missing.
- **traceIfFalse labels** ("escrow-deadline-lapsed"/"escrow-not-paid" :117-118,
  "escrow-not-signed"/"refund-too-early" :124-126): diagnostic-only wrappers (acceptance unchanged);
  the surface has no trace channel and `REJECT "…"` is the sanctioned failure signal (ABA-06). The
  adabasic section does not itemize the dropped labels; the cardalog sibling does (:40). Audited and
  dismissed as non-policy-bearing; consistent with the CU-138-adabasic treatment (not flagged there
  either).
- **SOURCE.md**: row CC-0139 ✓ (corpus manifest `contract-source-map.jsonl`: `"contract_id":
  "CC-0139", "contract": "plutus-apps use case — Simple escrow", "canonical_use_case": "Escrow"`, my
  grep; W2-selection.md:84 lists CU-139 with category Escrow, license Apache-2.0); repo/pin/path ✓
  (checkout); source sha256 ✓ (my hash); license Apache-2.0 ✓ (pinned `LICENSE` reads "Apache License
  Version 2.0, January 2004"); base commit ✓; "Provenance verified by lane: yes" consistent with the
  exact header hash/pin I re-verified independently.
- **VERIFICATION.md**: reproduced byte-for-byte (§6).

## 5. Class 5 — license/provenance (blocking): PASS, zero findings (three observations)

Header block (.abas:1-12) carries all A1 fields: `unit-id` ✓, `corpus-row: CC-0139` ✓,
`source-repo: IntersectMBO/plutus-apps` ✓, `source-commit: dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`
✓ (checkout path), `source-path` ✓, `source-sha256` ✓ (my hash), `license: Apache-2.0` ✓ (pinned
LICENSE), `purpose: spending` ✓, `base-commit: 2c2700dcc…` ✓, `lane`/`date` ✓ (observations below),
`reviewer: queued` ✓ correct for a first review round (ABA-24(1); verified no CU-139-adabasic dossier
exists in any earlier round directory — `reviews/{pilot-*,t17-r3,stage0-*,smoke-*,w1-r1,w1-r2}` carry
no CU-139 cell, my `ls`). Lowercase-hyphen key casing matches the accepted W1/W2 bytes (sibling
CU-138 header identical in form — campaign convention superseding the ABA-02 Camel-Case sketch, per
the w2-r1 CU-138 dossier §5). A8 clean: Apache-2.0, no GPL/AGPL question.

- **O-1 (systemic, controller-level — NOT a cell correction):** header :11 `lane: w2-cu-0139-adabasic`
  vs the `coverage.jsonl` row for this cell `"lane": "w2-cu-139-adabasic"` (my read-only grep) —
  zero-padding-only difference; wave prefix, `cu` namespace, language suffix all match ABA-24(2).
  Wave-uniform: sibling W2 headers pad identically (CU-138 header `w2-cu-0138-adabasic` vs its ledger
  `w2-cu-138-adabasic`, per the w2-r1 CU-138 dossier O-1). No per-cell edit could converge without
  desynchronizing the wave.
- **O-2 (systemic, controller-level — NOT a cell correction):** header :10 `date: 2026-09-24` (lane
  authoring date; sibling CU-138 header carries the same 2026-09-24) vs SOURCE.md:12 "Translation
  date: 2026-09-26", VERIFICATION.md:3 "2026-09-26 (W2 authoring gate)" and the ledger row date
  2026-09-26 (controller assembly/mechanical-gate date). Both dates are recorded and consistent with
  their roles; same disposition as w2-r1 CU-138 O-2.
- **O-3 (cross-language consistency note — NOT a cell correction):** the source is Plutus **V2**-era
  (`ScriptContextV2` :33, :106) while the artifact declares the fixed `TARGET PlutusV3` spelling — the
  only sanctioned spelling (ABA-03; fixture :2), so no alternative existed. The pascard sibling
  section discloses the era point explicitly (LIMITATIONS.md:66); the adabasic section/banner does
  not. The legs rendered (`Ctx.Signers` membership, validity lower bound) are semantically identical
  across the V2/V3 contexts for this contract, and the CU-138-adabasic artifact (same repo, same V2
  era) likewise did not disclose it and was not flagged on it. Controller may want a uniform wave
  note; no per-cell correction requested.

## 6. Class 6 — parse evidence (blocking): PASS; **a6_confirmed = true**

VERIFICATION.md:11-14 records: command `dune exec adabasic -- parse <artifact>` (executed via
`_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `…abas:93:1: [ABAS-E2101] TARGET requires a dotted target name`.

My reproduction (exact command run from `/Users/angerman/Projects/zw3rk/cabol`, pre-existing binary,
no build):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.abas:93:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1, diagnostic byte-identical to VERIFICATION.md:14 and to the mechanical gate named in the ask.
A6 determination (rubric §5): (a) every locked-surface form the artifact uses is
fixture/authority-sanctioned (§2 inventory — the rejecting line :93 `TARGET PlutusV3` is the
fixture's own spelling, fixture :2); (b) the parse failure is reproduced and logged. The rejection
stems from the pre-lock route's dotted-name demand, not from any unsanctioned construct.
**a6_confirmed: true.** Once F-1 lands, recommended recording: **accepted-pending-route** — never
weaken the artifact to satisfy the pre-lock route.

## 7. Checks run (all this session; each passed unless stated)

1. `shasum -a 256` artifact → `78f716b4…dff7b19` = ask pin ✓
2. `shasum -a 256` corpus source → `04399cfe…c0b756` = ask/SOURCE.md/header ✓
3. `shasum -a 256` locked fixture → `964b9604…f649d9` = style-guide pin (sections/adabasic.md:9) ✓
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic reproduced
   byte-for-byte ✓ (§6)
5. Full reads: artifact (124 lines), SimpleEscrow.hs (188), REVIEW-RUBRIC.md, sections/adabasic.md,
   locked fixture, SOURCE.md, LIMITATIONS.md, VERIFICATION.md
6. Pinned-helper verification at corpus checkout `plutus/c3077e3665ff` (`grep -n`/`sed -n`):
   `V1/Data/Interval.hs` `before` :550, `after` :557, `lowerBound` :390-391, `upperBound` :396-397,
   `inclusiveLowerBound` :276-283, `Ord LowerBound` compare :368, `Ord UpperBound` compare :340;
   `V1/Interval.hs` `before`/`after` :425-431 (identical substance, side-by-side read);
   `V2/Contexts.hs` `txSignedBy` :223-227, `valuePaidTo` :238-240 ✓
7. Re-export chain: `grep -n Interval plutus-apps/.../plutus-ledger/src/Ledger.hs` → :22
   `import Plutus.V1.Ledger.Interval as Export` ✓; `find` for `Plutus/V1/Ledger/Interval*` shim in
   the pinned plutus checkout → absent (lane's disclosed uncertainty confirmed accurate) ✓
8. License: `head` pinned plutus-apps `LICENSE` → Apache License 2.0 ✓
9. Phase 8 authority: HTML text extraction → LD-A3 checked-meaning table (`TARGET PlutusV3`, `USES`,
   `VALIDATOR`, `SPENDING CONTEXT`, `DIM`, `Ctx.ValidityStart` normalization "closed t → t, open t →
   t + 1 millisecond", full-interval note, comment law), LD-A4 supplemental `SELECT CASE REDEEMER`
   example verbatim, FAM-1/FAM-2 ✓
10. Refund-fence derivation re-derived from first principles (§1.1) ✓
11. Corpus manifest: `grep CC-0139 contract-source-map.jsonl` → row confirms contract name, category
    Escrow, repo GH-0059 IntersectMBO/plutus-apps ✓; `grep CU-139 waves/W2-selection.md` → :84 W2
    membership, license Apache-2.0 ✓
12. Ledger (read-only): `grep CU-139 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → five rows,
    adabasic lane `w2-cu-139-adabasic`, date 2026-09-26 (sha256/mechanical_state/diagnostic fields
    null at review time — recorded as seen) ✓
13. Sibling calibration (read-only): CU-138 .abas (124 lines) and CU-138 LIMITATIONS.md; w2-r1
    CU-138-adabasic dossier REVIEW.md (F-1 precedent, O-1/O-2 dispositions, dossier format) ✓
14. `git log -1` → HEAD `908fdbacc` (read-only; no branch switch, no staging) ✓

## 8. Not checked / not done

- No `dune build` / `make` (forbidden by the ask); the parse used the pre-existing installed binary
  exactly as prescribed. Had it been missing/stale I would have recorded that instead of building.
- No corpus code executed (read/hash only); the corpus checkout is a directory snapshot — git-object
  provenance of the pin dirs not independently confirmed (same scope as the lane's disclosed
  uncertainty and the w2-r1 CU-138 dossier).
- Sibling-language artifacts of this unit (cabol/cardalog/karda/pascard) are out of scope for this
  per-artifact review; their LIMITATIONS.md sections were read only to calibrate the ABA-22
  net-relation convention (all four comply) and cross-language consistency (same subject, same
  expressible-subset core; per-surface postures differ by capability as their sections state).
- The w1-r1/w1-r2 CU-154 dossiers (ABA-22 enforcement lineage) were not independently re-read this
  session; that lineage is cited via the w2-r1 CU-138-adabasic dossier's record (§3).
- L-5 authorship-process provenance (which lane instance authored the bytes) is not recorded in the
  repo — bias control honored by construction.

## 9. Verdict law application

REVISE — one class-3 finding (F-1, ABA-22 net-relation sentence missing from the LIMITATIONS.md
adabasic section), exact correction stated in §3; the artifact bytes need no change. Classes 1, 2, 4,
5, 6 pass with zero findings; a6_confirmed true (§6). This is round 1 of at most 2 revise rounds
(plan L-5); the correction goes to a fresh lane with these notes. No class-4 trigger, so REJECT is
not on the table; nothing here is fabricated or dishonest — to the contrary, the lane's grounding
citations, edge-case disclosures, and flagged uncertainties all checked out under independent
re-derivation.
