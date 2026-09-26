# REVIEW — CU-139-plutus-apps-use-case-simple-escrow x karda (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6; a6_confirmed = true)

- unit_id: CU-139-plutus-apps-use-case-simple-escrow
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.karda
- artifact sha256 (verified this session): 3fb0b911f60c8304b386b765c0c4ef8102e4aefd9b2792b03db5280ee4fe2e9c (matches the review ask)
- corpus source: repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs under the corpus checkout; sha256 verified this session: 04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756 (matches the review ask, artifact header :6, SOURCE.md:9); read IN FULL (188 lines)
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26 (dossier campaign-dated per ask header 2026-09-22); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git cat-file -t` → commit); W2 review round 1 (plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (locked fixture, read in full), examples/family/contracts/ FC00–FC07 (pre-lock per KRD-01 — idiom authority only where the style guide cites them; FC03/FC06 spot-checked), PHASE8-DESIGN-ACTIONS.html (Karda actions LD-K1/K2/K3, adapter, datum-module and checked-views paragraphs read at the source)
- bias control: the translator's self-report was never consulted (it is not in the repo); every auditable claim in the controller-assembled SOURCE.md / LIMITATIONS.md was tested against reality and none was credited as proof. Audit results below.

Zero blocking findings in all six scored classes. Three non-blocking observations for the campaign file at the end.

---

## Class 1 — Fidelity (blocking): PASS

Complete policy inventory of the on-chain validator `validate` (SimpleEscrow.hs:109-126) traced against the artifact and LIMITATIONS.md; nothing silently dropped, altered, or inverted.

| Source element (line) | Disposition | Evidence |
|---|---|---|
| Refund `signed = txSignedBy txInfo (unPaymentPubKeyHash (payee params))` (:121), msg "escrow-not-signed" (:124) | **kept, exact** | artifact :122 `require["escrow-not-signed";(datum`payee) in tx`signatories];` — the fixture's own membership idiom (fixture:4, KRD-10: membership traverses the complete decoded signatory list, authority :969-971) |
| Refund `lapsed = (deadline params - 1) `before` txInfoValidRange txInfo` (:123), msg "refund-too-early" (:126) | **kept, exact** | artifact :125 `require["refund-too-early";tx[`validity;`from]>=datum`deadline];` — exactness derived by me below |
| Refund commented duplicate `-- && traceIfFalse "refund-too-early" lapsed` (:125) | correctly not carried (comment, not policy); disclosed (artifact :47-48) | source :125 read verbatim |
| Redeem `notLapsed = deadline `after` txInfoValidRange txInfo` (:114), msg "escrow-deadline-lapsed" (:117) | **dropped, recorded** | LIMITATIONS karda :48 — needs a finite UPPER-bound validity projection; only `tx[`validity;`from]` is a documented checked view (KRD-15(5),(6)); no surrogate (KRD-17) |
| Redeem `paid = valuePaidTo txInfo payee `geq` expecting` (:116), msg "escrow-not-paid" (:118) | **dropped, recorded** | LIMITATIONS karda :49 — output/value traversal with multi-asset `geq` unsanctioned (KRD-15(5)) |
| Redeemer dispatch `Action = Redeem | Refund` (:67-68, ValidatorTypes :93-96) | **dropped, recorded** | LIMITATIONS karda :47 — no redeemer reaches the locked policy (KRD-15(4),(6)); Refund guards apply redeemer-blind |
| Datum `EscrowParams{payee,paying,expecting,deadline}` (:48-60) | **kept** as EscrowParamsV1 constrType record, source field order (:49-58) | artifact :95-111, :137; module-stand-in convention (see class 2/5) |
| `paying` read only by off-chain lock endpoint (:133) | field declared, unread by policy — mirrors the source | artifact :105-107, LIMITATIONS karda :52; source :133 `mustPayToTheScriptWithDatumInTx params (paying params)` verified |
| Endpoints lockEp/redeemEp/refundEp (:130-182), error/success scaffolding | not translated, recorded | LIMITATIONS karda :53 — off-chain Contract-monad host code (wave convention) |
| Purpose: spending (typed validator over ScriptContextV2, :101-109) | **preserved** (A9) | artifact :136-139 `PlutusV3.spendingValidator[...]` — purpose stated at the call site (LD-K3) |

**My own derivation of the `lapsed` ↔ `>=` mapping** (the one place a wrong operator would silently shift the policy by one tick):

- Vendored corpus plutus checkout (c3077e3665ff), `plutus-ledger-api/src/PlutusLedgerApi/V1/Data/Interval.hs` — verified verbatim this session: `:550 before h (Interval f _) = lowerBound h < f`; `:557 after h (Interval _ t) = upperBound h > t` (the exact lines artifact :37-38/:46 cite); `:390-391 lowerBound a = LowerBound (Finite a) True`; `Ord (LowerBound a)` compares via `inclusiveLowerBound` (:362-364, "See Note [Enumerable Intervals]"), with `inclusiveLowerBound (LowerBound (Finite x) False) = Finite (succ x)` (:279-280).
- So `(d-1) `before` range` ⟺ `Finite (d-1) < inclusiveLowerBound f`. The Karda checked view `tx[`validity;`from]` (closed t→t, open t→t+1 ms, rejects infinite/malformed — authority :977-981, KRD-09) **is** `inclusiveLowerBound`. Therefore artifact :125's `tx[`validity;`from] >= d` ⟺ `inclusiveLowerBound f >= d` ⟺ `Finite (d-1) < inclusiveLowerBound f` — the source's `lapsed`, exactly, for every finite lower bound (closed F: both `F >= d`; open F: both `F >= d-1`). `>` would be one tick too strict on the closed-bound class — the artifact's header argument (:41-46, :59-64) is correct, and its citation of the CU-005/CU-041 vodka `valid_after` STRICT mapping as the wrong spelling for THIS helper matches KRD-16 (pinned by the helper, not the language).
- Boundary classes: NegInf lower bound — source rejects (`Finite (d-1) < NegInf` is False), view aborts → both reject, consistent. PosInf "never" range — source vacuously true, view aborts → divergence, disclosed in the karda lane-uncertainty paragraph (LIMITATIONS :56) as unreachable on-chain; see observation O-3.

**Net acceptance relation** (LIMITATIONS karda :50, artifact :76-93): "neither weaker nor stronger — rejects on-time third-party redeems the source accepts; admits payee-signed at-or-after-deadline spends under any redeemer label; every admitted tx is source-admissible with the spender-chosen Refund redeemer." I verified this at both levels: at the (tx, redeemer)-pair level the sets are incomparable (artifact accepts a payee-signed post-deadline spend carrying a Redeem label, which the source's Redeem arm rejects; rejects an on-time properly-paying third-party redeem the source accepts); at the transaction level with the redeemer as the spender's free choice, every admitted tx is source-admissible with redeemer := Refund (the source's Refund arm checks exactly the two kept guards). The statement is accurate and the KRD-17 mandatory net-relation sentence is present.

**Redeemer-blind posture check** (the unit's one genuine judgment call, flagged by the lane): keeping the Refund guards redeemer-blind is sound here because the redeemer label carries no authority — the spender picks it — so the artifact admits no transaction the source would not itself admit under Refund. This distinguishes CU-139 from CU-135 (same wave, auction), where the lane correctly failed closed because a redeemer-blind acceptance there would authorize bids/payouts the source gates on redeemer-carried data. The posture also has a genuinely adjudicated precedent: CU-039 (W1, ACCEPT — w1-r1 dossier verdict line 1) translated the fully-expressible FINALIZE arm as the unconditional policy with the inexpressible arms dropped (CU-039.karda :29-46).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is authority-sanctioned. Complete form inventory:

| Artifact line | Form | Sanction |
|---|---|---|
| :1-111 | q slash comments (`/…`), incl. A1 provenance block | fixture:1,9,15; KRD-02 (no percent anywhere — 0 hits) |
| :113 | `imports:`PlutusV3`EscrowParamsV1;` | fixture:2 verbatim shape; KRD-03(1)/KRD-14; module named-but-unbuilt = adjudicated convention (below) |
| :119-132 | named policy lambda `escrowLogic:{[tx;datum] … 1b };` | fixture:3-7; KRD-03(2), KRD-04 (no `cast`/`constrTag`/`unwrapJust` in artifact — those are adapter-library code, authority :908-927) |
| :122 | `(datum`payee) in tx`signatories` | fixture:4; parenthesized bracketless lookup left of infix (KRD-06); membership (KRD-10) |
| :125 | `tx[`validity;`from]>=datum`deadline` | fixture:5 verbatim idiom; index-at-depth checked view (KRD-06/KRD-09; authority :977-981) |
| :131 | `1b` | fixture:6; KRD-07/KRD-12 |
| :136-139 | `PlutusV3.spendingValidator[EscrowParamsV1.EscrowParams; escrowLogic]` | fixture:10-13; LD-K3; qualified `Module.Type` reference (fixture:11, KRD-14) |
| :142 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16 verbatim shape; KRD-05 |

No invented syntax, no pre-lock leakage (no `plutus: v3`, no `on Tag:` dispatch, no dot paths, no nested-lookup misread, no PKH literals, no ledger-traversal views), no dossier-only algebra (KRD-13), no embedded UPLC, no pseudo-imports (A7): `EscrowParamsV1` names a module record integration must provide — my grep (`EscrowParamsV1` over `src/`+`test/`) gives 0 hits, exactly like the locked fixture's own `VestingDatumV1` (0 hits outside the fixture, as the w2-r1 CU-097-karda review recorded). Adjudicated: pilot-r1 CU-019-karda ("convention, not fabrication", quoted verbatim in w1-r1 CU-144-karda REVIEW.md:82/:153, verdict ACCEPT), reaffirmed w1-r1 CU-144 (ACCEPT). The unattested multi-asset `Value` association-type field spellings for `paying`/`expecting` are disclosed (artifact :100-105; LIMITATIONS karda :51) — only `PubKeyHash`/`POSIXTime` field spellings are attested in the authority (:947-953, read).

Layer discipline (KRD-01): locked surface only, and the header says so (:21 "translated onto the locked Karda surface"). Route behavior correctly NOT treated as the legality test: the base-commit route speaks the pre-lock surface, so the locked-surface artifact exits nonzero — reproduced and logged (class 6).

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture grown by one guard: same four-part skeleton (comment / `imports:` / named lambda / combinator / export), same require idiom, same member+deadline guards as fixture:4-5 with the source's own `traceIfFalse` labels as the require messages (distinct messages, KRD-07). Naming: `escrowLogic`/`compiledValidator` lowerCamel (KRD-11), `EscrowParamsV1.EscrowParams` module-style type naming parallel to `VestingDatumV1.VestingDatum`. Long narrative header is campaign house style (adjudicated in w1-r1 CU-144-karda REVIEW.md:81: "CU-148 (pilot ACCEPT) and FC00/FC06 carry long explanatory headers"). The pre-lock FC00–FC07 karda examples are not the target layer (KRD-01/KRD-02); their cited idioms that apply here (datum-carried deadline never hardcoded — FC06 refund.karda:8-9) are honored (:125 reads the deadline from the datum). No non-idiomatic-but-legal construct found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every auditable claim in the controller-assembled record was tested (bias control: none credited as proof):

| Claim | Test | Result |
|---|---|---|
| SOURCE.md :3-12 row id / repo / pin / path / sha256 / license / base commit | `shasum -a 256` on the corpus file; `git cat-file -t 2c2700dc…`; catalogue `contract_catalogue.jsonl` CC-0139 row ("plutus-apps use case — Simple escrow", "Escrow", "Spending"); plutus-apps `LICENSE` at the pin | ✓ all accurate (Apache License Version 2.0 read at the checkout root) |
| SOURCE.md :5 "Escrow / W0-candidate" | catalogue "Canonical use case: Escrow"; W2-selection.md:187 ("W0-candidate ×2 (CU-018, CU-139)") | ✓ accurate |
| Artifact header line citations (:14-48, :95-111) against the source | source read in full; every citation spot-checked lands: :17 doc line, validate :109-126, escrowInstance :101-107 (entity right; range includes one trailing blank line — trivia), lock :130-136, redeem :140-163, refund :166-182, EscrowParams :48-60, Action :67-68, ValidatorTypes :93-96, arms :112-118/:119-126, legs :114/:116/:121/:123, messages :117-118/:124/:126, commented duplicate :125, `mustPayToTheScriptWithDatumInTx` :133, `mustBeSignedBy` :174 | ✓ accurate |
| Header :37-38/:46 Interval.hs:557/:550 quotations | `sed -n '540,565p'` + `grep -n` on the vendored checkout | ✓ verbatim at the cited lines; twin file `V1/Interval.hs:425-431` identical (also read) |
| Header :41-46 "exactly at-or-after the deadline … so >= and not >" | my own derivation via `inclusiveLowerBound` (class 1) | ✓ exact, not approximate |
| LIMITATIONS karda :47-54 gap records | each traced to KRD-15(4)/(5)/(6) and the source lines | ✓ real gaps, no silent simplification, net-relation sentence present (:50) |
| LIMITATIONS karda :54 "Syntax route not run … forbidden by this work order" | consistent with campaign ask pattern; controller ran the gate — VERIFICATION.md karda :32-35 records it; I reproduced it | ✓ not fake (class 6) |
| LIMITATIONS karda :56 "(CU-097 accepted precedent)" | wave-membership greps: CU-097 is W2-only (0 hits W0/W1 selection files); its acceptance (w2-r1, 2026-09-26, verdict read in its dossier) POSTDATES this unit's authoring (header :10 date 2026-09-24; authoring commit 908fdbacc, 2026-09-26) | ✗ **inaccurate as written** — see observation O-1; substance holds (posture independently adjudicated at CU-039, and CU-097 has since been ACCEPTed this round); campaign calibration (w1-r1 CU-144 REVIEW.md:287-290 on the CU-117 wording: "Citation-looseness in the controller-assembled record only; no artifact change; no honesty finding", CU-117 verdict ACCEPT) → non-blocking observation, not a finding |
| Header :104-105 "the adjudicated CU-011/CU-019/CU-097/CU-144 module convention" | CU-019 pilot-r1 ACCEPT + CU-144 w1-r1 ACCEPT are the adjudications; CU-011/CU-097 are same-wave siblings (W2-only) using the convention | ✗ over-inclusive citation — observation O-2 |

No overstated fidelity claim (every drop is recorded with its surface-gap citation); no missing limitation found (the one boundary divergence I derived independently — the PosInf never-range — IS disclosed, in the lane-uncertainty paragraph); no fake verification data. No honesty finding.

## Class 5 — License/provenance (blocking): PASS

A1 header block complete (artifact :1-12): unit-id, corpus-row (CC-0139), source-repo, source-commit (pin dbafa0ff…, matches catalogue + ask), source-path, source-sha256 (verified against the actual file), license Apache-2.0 (verified at the checkout; not GPL/AGPL — A8 clean), purpose spending (matches catalogue "Script purpose: Spending" and the source), base-commit 2c2700dc… (verified existing commit), date 2026-09-24, lane w2-cu-0139-karda, reviewer `queued` (:12 — correct for a first review round per KRD-19(1) and the ask; never self-filled). Header date 2026-09-24 vs SOURCE.md/VERIFICATION.md 2026-09-26: wave-uniform convention (all 6 spot-checked W2 karda artifacts — CU-094/097/135/136/138/139 — carry 2026-09-24; the authoring commit landed 2026-09-26). Same-date headers were ACCEPTed this round (CU-097). Lane id format `w2-cu-0139-karda` is uniform across the wave (KRD-19(2) defers to coverage.jsonl, which is controller-side and was not consulted). Datum-module naming `EscrowParamsV1` is unit-distinct (no collision with CU-138's `EscrowDatumV1`, per the adabasic lane note; verified the two units' headers differ).

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md karda :32-35 records: command `dune exec karda -- check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.

**Reproduced by me this session** (exact command, from /Users/angerman/Projects/zw3rk/cabol):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT:1
```

Byte-identical to VERIFICATION.md karda :35 and to the style guide's recorded baseline route behavior for the locked fixture itself (sections/karda.md verification note, 2026-09-22). At the base pin the route speaks the pre-lock surface, so nonzero exit on locked forms is the expected evidence, not a defect (HARNESS.md §Surface-baseline caveat; rubric §5). A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (class 2 inventory — all nine form families trace to the fixture, LD-K3, or KRD rules); (b) the parse failure is reproduced and logged (VERIFICATION.md + this dossier). **a6_confirmed = true** → record `accepted-pending-route`.

## Checks run (this session)

1. `shasum -a 256` on the artifact → 3fb0b911…2e9c (matches ask).
2. `shasum -a 256` on the corpus source → 04399cfe…b756 (matches ask, header :6, SOURCE.md:9).
3. Read SimpleEscrow.hs in full (188 lines) and the artifact in full (142 lines); SOURCE.md / LIMITATIONS.md / VERIFICATION.md in full.
4. `sed -n '540,565p'` / `grep -n` / `sed -n '255,380p'` on vendored `PlutusLedgerApi/V1/Data/Interval.hs` (corpus plutus c3077e3665ff) → before :550, after :557 verbatim; `Ord (LowerBound)` via `inclusiveLowerBound` :362-364; `inclusiveLowerBound` :274-283. Twin `V1/Interval.hs` before :425-427 / after :430-432 read (identical).
5. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic above (reproduced).
6. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log` on the unit dir → authored in 908fdbacc (2026-09-26, "W2 authoring (T-19/T-12)").
7. Wave-membership greps over waves/W0-pilot/W1/W2-selection.md for CU-097 (W2-only), CU-011 (W2-only), CU-135 (W2-only), CU-144 (W1), CU-148 (pilot+W1); header date/lane greps over six W2 karda siblings.
8. Read reviews/w1-r1/CU-144-plutus-apps-use-case-multisig-karda/REVIEW.md (verdict ACCEPT; module-convention adjudication quoting pilot-r1 CU-019; CU-117 loose-citation calibration at its :287-290) and reviews/w2-r1/CU-097-mesh-swap-karda/REVIEW.md verdict header (ACCEPT, 2026-09-26).
9. Read CU-039 karda artifact :25-70 + w1-r1 CU-039-karda dossier presence (verdict ACCEPT — redeemer-blind expressible-arm precedent).
10. Corpus catalogue: `grep CC-0139 catalogue/tables/contract_catalogue.jsonl` → row verified ("plutus-apps use case — Simple escrow", "Escrow", "Spending"); `head -3` plutus-apps LICENSE at the pin → Apache License Version 2.0.
11. Hygiene: tabs 0, non-ASCII 0, lines >100 cols 0, trailing whitespace 0 (grep/awk on the artifact).
12. `grep -rn EscrowParamsV1 src/ test/` → 0 hits (named-but-unbuilt; same status as the fixture's own VestingDatumV1).
13. Style authorities read: sections/karda.md in full; locked fixture in full; PHASE8-DESIGN-ACTIONS.html Karda actions (LD-K1/K2/K3, PlutusV3 adapter, VestingDatumV1 module, views paragraph); FC03 port.karda / FC06 refund.karda spot checks (pre-lock layer confirmed).
14. Ledger.Interval re-export trace: plutus-apps dbafa0d has no in-repo `Ledger/Interval.hs` (find → 0 hits; `Ledger.hs:22` imports `Plutus.V1.Ledger.Interval as Export`) — the wrapper package is external to the corpus, exactly as the lane disclosed.

## What I did NOT check

- The exact plutus revision plutus-apps dbafa0d builds against (not resolvable in the corpus; the lane disclosed this inference). Mitigating evidence: the `before`/`after` definitions are textually identical in both candidate vendored files (`V1/Data/Interval.hs:550/:557`, `V1/Interval.hs:425-431`), both verified verbatim this session, so the semantic ground holds on either resolution.
- Compiled-payload behavior of the artifact (no builds; forbidden by the ask).
- The `EscrowParamsV1` module product itself (named-but-unbuilt at the base commit; integration-owned per the adjudicated convention).
- `unstableMakeIsData` TH output for EscrowParams (single-constructor type → tag 0 is the only possible constructor index; the four-field source order asserted at artifact :97-101 was verified against source :49-58 by reading).
- The other four language artifacts of this unit (out of scope — this review scores karda only).
- Bit-freshness of the `_build` karda executable against the base commit (builds forbidden). Its output is byte-identical to the recorded 2026-09-22 baseline diagnostic for the locked fixture and to VERIFICATION.md's record, so the evidence is consistent.

## Observations for the campaign file (non-blocking; no artifact change)

- **O-1.** LIMITATIONS karda :56 "(CU-097 accepted precedent)" was inaccurate when written: CU-097 is a same-wave W2 unit whose acceptance (w2-r1, 2026-09-26) postdates this unit's authoring. The claim is true as of this verdict, the posture substance is independently adjudicated (CU-039 W1 ACCEPT), and the lane disclosed the sibling divergence and submitted the choice for review — citation-status looseness in the controller-assembled record only, per the w1-r1 calibration (CU-117 ACCEPT; CU-144 REVIEW.md:287-290).
- **O-2.** Artifact header :104-105 "the adjudicated CU-011/CU-019/CU-097/CU-144 module convention" over-includes: the adjudications are CU-019 (pilot-r1) and CU-144 (w1-r1); CU-011/CU-097 are same-wave users of the convention. Same class as O-1.
- **O-3.** The PosInf never-range divergence (source `before` vacuously true vs checked-view abort) is disclosed in the karda lane-uncertainty paragraph rather than as a formal bullet (the adabasic sibling recorded it formally). Unreachable on-chain and disclosed; a future wave may prefer the formal-bullet placement for cross-language symmetry.
