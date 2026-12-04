# Senior review (W2, round 1) — CU-139-plutus-apps-use-case-simple-escrow × CardaLog

**VERDICT: REVISE** — the `.clog` artifact itself passes all six rubric classes on my
own verification this session and needs **no byte change**; the two blocking findings
are class-4 (honesty) false precedent-status claims in the unit's `LIMITATIONS.md`
cardalog lane-uncertainties paragraph (:43), which twice asserts that same-wave W2
sibling artifacts (CU-135, CU-138) are "accepted" — they are queued, never reviewed
(zero `review-log.jsonl` entries, no W0/W1 dossier, both under concurrent w2-r1
review right now). Per the campaign's own precedent for false record claims
(pilot-t17 §5: a false fail-closed net-relation claim was a round-1 REVISE finding,
recorded in style guide CLG-17 :405-411) and this mandate's verdict law ("REJECT is
for fabricated or dishonest evidence" — the cited pins here are genuine and all
verify; nothing is fabricated), these are exactly-correctable textual findings, not
fabrication. Corrections are stated verbatim in §4. On their application the artifact
qualifies for **accepted-pending-route**: a6_confirmed is true (§6/§7) and today's
pre-lock route rejects the locked surface by design.

**a6_confirmed: true** — every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (§2), and the route parse
failure is reproduced by me and logged in `VERIFICATION.md` (§6): exit 1,
`cardalog check: CLOG-LC2-E-PARSE: …clog:138:53-138:53: invalid character '['`,
byte-identical to the VERIFICATION.md cardalog record (:28). The `[` at 138:53 is the
locked `module/2` export-list bracket (artifact :138), the same rejection class as
the locked fixture's own baseline (`HARNESS.md` baseline 2026-09-22; style-guide
read-first item 1).

- **Artifact under review:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog`
  — 224 lines, sha256 `62a7f793ce6ff8743cf802f662a33a9f7b8592f7a4bfbbfb138463f14f2cc6d5`
  (my `shasum -a 256`, this session) = the review mandate's hash. Committed at HEAD
  `908fdbacc` (W2 authoring; `git log --follow`, read-only).
- **Corpus source of record:**
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs`
  — read IN FULL (188 lines) and hashed this session: sha256
  `04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756` = the mandate's
  expected hash = artifact header :6 = SOURCE.md :9. Read and hashed only; never
  executed.
- **Companions audited (none credited as proof):** SOURCE.md, LIMITATIONS.md,
  VERIFICATION.md — all read in full; every testable claim re-verified (§1, §4, §5, §6).
- **Review state:** HEAD `908fdbacc`; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`
  `campaign_base_commit`, re-read this session, read-only) = artifact header :9 =
  SOURCE.md :11 = VERIFICATION.md :4.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). W2 review round 1 (campaign plan T-21). Mandate-stated review date
  2026-09-22; all checks below were executed by me this session, session date
  2026-09-26. Reviewer is not the author (plan I-6/L-5).
- Bias control: the translator's self-report is not in the repo and was not requested
  or reconstructed. SOURCE.md/LIMITATIONS.md are controller-assembled from that
  self-report; every claim below was checked against the artifact, the corpus pins
  (plutus `c3077e3665ff`, plutus-apps `dbafa0ffdc1b`), the locked fixture, the Phase 8
  authority, the style guide, the FC00–FC07 canon, or the ledgers — never credited on
  assertion.
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`,
  created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `examples/`,
  `Makefile`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, locked-surface
  dossier, artifact, or companion file was created, modified, or staged. No
  `dune build`, no `make`; the parse gate ran the pre-existing
  `_build/install/default/bin/cardalog` binary. No branch switch; git read-only
  (`log --follow`).

## 1. Fidelity (blocking) — PASS

Source policy (`SimpleEscrow.hs:109-126`, the only on-chain validator —
`escrowInstance` :101-106, `mkTypedValidator @Escrow` :102, `wrap =
Scripts.mkUntypedValidator @ScriptContextV2 @EscrowParams @Action` :106; datum
`EscrowParams` / redeemer `Action` per `ValidatorTypes` :93-96):

| Source policy element | Artifact | Verdict |
|---|---|---|
| Purpose: spending, the file's only script | `% purpose: spending` :8; `spending_script(_TxOutRef, just(...))` head :200-201/:217-218; any other purpose is head-match clause failure (LD-D1) | exact |
| Datum `EscrowParams` = Constr 0, fields in declaration order payee/paying/expecting/deadline (:48-58; `unstableMakeIsData` :184) | `escrow_params(Payee, Paying, Expecting, Deadline)` via `escrow_params_v1` (:140, heads :201-202/:218-219) | exact (schema module lane-declared, disclosed, pending products — CLG-15/A6) |
| Redeemer `Action`: Redeem = Constr 0, Refund = Constr 1 (:67-68; :186) | `redeem_tag(0).` :177, `refund_tag(1).` :178 | exact |
| Redeem conjunct 1: `deadline params `after` txInfoValidRange txInfo` (:114) — upper-bound read (`after h (Interval _ t) = upperBound h > t`, pinned `PlutusLedgerApi/V1/Interval.hs:430-431`, verified by me) | carried by clauseless `redeem_window_before_deadline_honoured/2` (:167-170, call :205) → leg fail-closed; recorded LIMITATIONS.md :33 | correct posture (CLG-17 rung b); the locked surface attests only `tx_validity_start/2` (CLG-07) |
| Redeem conjunct 2: `valuePaidTo txInfo (payee params) `geq` expecting params` (:116) — multi-asset Value partial order over outputs (`valuePaidTo ptx pkh = mconcat (pubKeyOutputsAt pkh ptx)`, pinned `V1/Contexts.hs:261-263`, verified by me; `geq` import :36) | carried by clauseless `redeem_payment_honoured/3` (:171-175, call :206) → leg fail-closed; recorded LIMITATIONS.md :34 | correct posture; no attested output/value relation on the locked surface; partial lovelace-only spelling rightly declined |
| Redeem traceIfFalse labels (:117-118) | no message channel; rejection is ordinary clause failure; recorded :40 | exact |
| Refund conjunct 1: `txInfo `txSignedBy` unPaymentPubKeyHash (payee params)` (:121) | `tx_signer(TxInfo, Payee)` :222, field bound in head | exact (signatory membership; pinned `Contexts.hs:245-250` verified) |
| Refund conjunct 2: `(deadline params - 1) `before` txInfoValidRange txInfo` (:123, active conjunct :126; the identical commented-out :125 is dead source text) | `tx_validity_start(TxInfo, From), From >= Deadline` :223-224 | **decision-exact at every bound polarity** — see boundary proof below |
| Refund traceIfFalse labels (:124, :126) | recorded :40 | exact |
| Off-chain endpoints `lockEp`/:130-136, `redeemEp`/:140-163, `refundEp`/:166-182 (client fences :132, :149, :157, :173-174) | not translated; recorded in header :98-109 and LIMITATIONS (unit-level convention) | correct — no on-chain counterpart (the CU-148 convention) |

**Boundary proof (the load-bearing exactness claim, header :76-90) — verified against
the pinned sources, not taken on assertion.** `before h (Interval f _) = lowerBound h
< f` (`V1/Interval.hs:425-426`), `lowerBound a = LowerBound (Finite a) True`
(`V1/Data/Interval.hs:390-391`, textually identical def in the V1 file). The pinned
`Ord (LowerBound a)` instance compares by `inclusiveLowerBound`
(`V1/Interval.hs:277-280`: `b1 `compare` b2 = inclusiveLowerBound b1 `compare`
inclusiveLowerBound b2`), and `inclusiveLowerBound` maps closed L → L, open
(Finite L) → `succ L` (:226-232), NegInf → NegInf (:232). So the source's condition
`LowerBound (Finite (d-1)) True < f` reduces to: closed lower bound L ⟺ `d-1 < L` ⟺
`L >= d`; open lower bound L ⟺ `d-1 < succ L` ⟺ `L >= d-1`; NegInf ⟺ False. LD-D1
(Phase 8 authority, `fc01-cardalog` section) fixes `tx_validity_start/2` as "a ground
arbitrary-precision integer, using the same closed t and open t + 1 rules as the
other frontends … fails for an infinite or malformed lower bound and supplies no
sentinel" — i.e. `From` is exactly `inclusiveLowerBound f`. Hence `From >= Deadline`
⟺ `d-1 < inclusiveLowerBound f` for every polarity: **the refund fence is exact, and
the NegInf failure mode matches the source's**. The refund client's own fence
corroborates the inclusive reading: `mustValidateInTimeRange (Interval.from
(deadline params))` (:173), `from s = Interval (lowerBound s) (UpperBound PosInf
True)` (`V1/Interval.hs:466`, verified) — a closed lower bound.

**Net acceptance relation (header :92-96, LIMITATIONS :35: "weaker than the source")
— verified accurate.** The artifact accepts exactly the source's Refund-admissible
contexts (Constr-1 redeemer tag + payee signatory + exact fence — no
over-acceptance: wrong purpose/missing datum fails the head, wrong tag fails both
tag facts, missing signature fails `tx_signer/2`, early/NegInf ranges fail the fence
or the relation) and rejects every Redeem context including source-accepted
time-valid, properly-paying redeems (both carriers are declared with no defining
clauses, :167-175, so no clause body yields a solution — LD-D1 "no solution
rejects"). Weaker, exactly as recorded. No silent simplification found anywhere:
`paying` is genuinely never read on-chain in the source (:112-126 read payee,
expecting, deadline only — verified), so `_Paying` in both heads (:201, :218)
mirrors the source rather than narrowing it.

## 2. Surface legality (blocking) — PASS

Form-by-form against the locked fixture (`test/family/locked_fc01/family_vesting_claim.clog`,
sha256 `a806be07…` recomputed by me = style-guide/manifest pin), the Phase 8
authority, and the style guide:

| Artifact form | Sanction |
|---|---|
| `:- module(cu139_plutus_apps_use_case_simple_escrow, [escrow_spend/1]).` :138 | fixture :1 form; unit-slug snake_case name (CLG-02/CLG-14; sibling convention `cu138_…`) |
| `:- use_module(cardano_plutus_v3).` :139 / `:- use_module(escrow_params_v1).` :140 | fixture :2-3 pattern; schema modules unresolved products at base → A6 (CLG-15 table row "product schema modules"); disclosed header :111-119, LIMITATIONS :36 |
| `:- plutus(v3).` :142; `:- export_validator(escrow_spend/1).` :143 | fixture :5-6 (CLG-03) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` :144 | fixture :7; the bound is **used** (:222) so no LD-D2 unused-bound error |
| LD-D3 directive block `:- predicate/argument/determinism …` :155-175 | authority LD-D3 text ("Use Prolog-shaped directives. Do not import Mercury declaration syntax"); CLG-12 sanctioned-supplemental, disclosed as not-fixture-attested (LIMITATIONS :38). Also de facto attested across the accepted W1 corpus: 12 of 19 W1 cardalog artifacts checked by me use these directives (CU-021/030/039/061/089/111/117/144/154/164/204/207), with type atoms exactly integer/payment_key_hash/tx_info |
| `value` argument type atom :174 | lane-declared extension of the LD-D3 type position for the Value-typed `expecting` field; disclosed header :124-128 and LIMITATIONS :39 ("outside the corpus inventory to date (integer/tx_info/payment_key_hash)" — verified true of the accepted corpus, §4 NB-3); pending schema products. Not an invented syntactic form: the directive grammar is unchanged, only the type atom is new, and it is disclosed per CLG-12's instruction |
| Tag facts `redeem_tag(0).`/`refund_tag(1).` :177-178 + `selected_redeem/1`, `selected_refund/1` dispatch over `tx_redeemer_constr/1` :181-186 | CLG-08 idiom verbatim (FC05 `dispatch.clog:17-21`; FC06 `dispatch.clog:6,21-22` — both verified by me); pre-lock attested, pending-route disclosed (LIMITATIONS :37) |
| Nested head `script_context/3` + `spending_script/2` + `just/1` + datum pattern :196-202, :213-219 | fixture :10-17 (CLG-04); ignored positions checked completely by the schema (LD-D1) |
| Named ignores `_Redeemer`, `_TxOutRef`, `_Paying`, `_Expecting` — each once per clause | CLG-05/LD-D1 (no rebound-ignore sharing) |
| `tx_signer(TxInfo, Payee)` :222 | fixture :18 (CLG-06); imported relation, not re-declared (LD-D3) |
| `tx_validity_start(TxInfo, From), From >= Deadline` :223-224 | fixture :19-20 (CLG-07); comparison after grounding |
| Clauseless carriers `redeem_window_before_deadline_honoured/2`, `redeem_payment_honoured/3` (declared :167-175, never defined, called :205-206) | CLG-17 fail-closed rung (b) / reject-all "no satisfying clause" posture; LD-D1 "no solution rejects". Accepted-pilot analog for tag-level reject: CU-017 `.clog:52-57,59-66` (RecipientDeposit tag kept, no clause). Same-wave CU-135 uses the tag-fact-only spelling (`.clog:53-54,144-161`, verified); CU-139's carrier spelling yields the identical empty acceptance set for the leg and names the dropped conjuncts — **the lane's flagged either-spelling uncertainty (LIMITATIONS :43) is answered: the carrier framing is within the sanctioned ladder; confirmed** |
| Percent comments only; one module per file; directive order module → use_module ×2 → plutus → export_validator → traversal_bound | CLG-01/CLG-02 |
| Absent (verified by full read): cut, `->`, `;`, `once`, `findall`, negation, `assert`/`retract`, Mercury `pred … is …`, dossier draft forms (`validator … succeeds_with`, comprehensions, inline schema), foreign spellings (PasCard/BASIC/COBOL/q), invented accessors (`field/3`, `nth0/3`), host imports, embedded UPLC | CLG-08/CLG-12/CLG-15/A7 clean |

## 3. Idiomaticity (quality) — PASS

Reads like the canonical line: fixture directive skeleton in fixture order; FC05/FC06
tag-dispatch idiom verbatim (CLG-08/CLG-09 — tag-only redeemer, so dispatch clauses
are the correct rung, not separate programs); snake_case policy-descriptive naming
(`escrow_spend/1`, `selected_redeem/1`, `redeem_window_before_deadline_honoured/2`,
CLG-14); named ignores (CLG-05); one clause per source leg; body-goal ordering with
grounding before comparison (CLG-07). The 137-line `%` header is far longer than the
fixture's single comment, but it is the established corpus-artifact convention
(provenance block + translation notes, CLG-01) and matches same-wave siblings
(CU-138 identical pattern). No non-idiomatic-but-legal construct found; no rewrite
suggestions.

## 4. Honesty (blocking) — TWO FINDINGS (both in LIMITATIONS.md :43, cardalog lane uncertainties)

Every other testable claim in the header, SOURCE.md, LIMITATIONS.md (cardalog
section) and VERIFICATION.md verified **true** this session — 14 source line pins
(:17, :22-26, :30-35, :48-58, :93-96, :101-106, :109-126, :130-136, :140-163,
:150, :157, :166-182, :173, :184-186), six corpus pins (`V1/Interval.hs:425-426`,
`:430-431`, `:466`; `V1/Data/Interval.hs:390-391`, `:396-397` "singleton upperBound
is closed", `:550`/`:557` textual identity; `V1/Contexts.hs:245-250`, `:261-263`;
plutus-apps `ValidityInterval.hs:78-82` "lessThan = [-∞,a)" exact; `Ledger.hs:22`
re-export of `Plutus.V1.Ledger.Interval`), the dead-comment callout (:125 vs active
:126), the `after`-is-upper-bound / `before`-is-lower-bound semantics, the
net-acceptance relation, the inventory sentence (accepted-corpus-accurate — NB-3),
and the no-parse-run disclosure (§6). Against that record:

- **F-1 (class 4, blocking): false precedent-status claim.** LIMITATIONS.md :43:
  "…and **accepted sibling CU-138** cites the same lines". CU-138 is a **W2** unit,
  authored 2026-09-24 in the same wave commit as this artifact (`git log --follow`
  on `CU-138-….clog` → only `908fdbacc`); it has never been reviewed:
  `grep -c "CU-13[89]" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → **0**
  (read-only); no CU-138 dossier exists in `reviews/w1-r1/` or `reviews/w1-r2/`
  (`ls | grep` → empty); `waves/W2-selection.md`'s prior-wave exclusion list names
  the 10 W0 + 24 W1 units and CU-138 is not among them (CC-0138 is a W2 pick);
  `CU-138-….clog:12` reads `% reviewer: queued`; and w2-r1 dossiers for CU-138 are
  only now being written in this same round. "Accepted" is false.
  **Exact correction:** replace "and accepted sibling CU-138 cites the same lines"
  with "and same-wave sibling CU-138 (W2; itself queued, w2-r1 review pending, no
  verdict recorded) cites the same lines". The pin itself needs no support from the
  sibling: I verified `before`/`after` at `V1/Interval.hs:425-426`/`:430-431` and the
  identical `V1/Data` defs this session.

- **F-2 (class 4, blocking): false precedent-status claim.** LIMITATIONS.md :43:
  "unstableMakeIsData constructor indexing (Redeem=0/Refund=1, EscrowParams=Constr 0
  four fields) follows the reading **accepted at CU-135/CU-138**, not re-derived from
  TH output." CU-135 and CU-138 are same-wave W2 units, queued, zero review-log
  entries (same evidence as F-1; CC-0135/CC-0138 are W2 picks per W2-selection.md).
  No accepted artifact ratifies this reading; the sentence's own honest caveat
  ("not re-derived from TH output") is the true state of grounding.
  **Exact correction:** replace "follows the reading accepted at CU-135/CU-138" with
  "follows the reading used at same-wave CU-135/CU-138 (W2; themselves queued, w2-r1
  review pending)". (The indexing reading itself — declaration-order Constr tags — is
  consistent with the source (:67-68, :48-58) and with the accepted pilot line's
  tag encoding; only the false acceptance attribution must change.)

**Why REVISE, not REJECT (rubric §2 deliberation recorded):** the class-4 REJECT
triggers are overstated fidelity, missing limitations, and fake verification data.
F-1/F-2 are none of these: the artifact's fidelity claims are all true (§1), no
limitation is missing (the legs' gaps are recorded with correct net relation), and
the verification data is genuine (§6, reproduced). The false claims concern *sibling
review status* in a uncertainties note — campaign bookkeeping, not fabricated
technical evidence — and are exactly correctable. Campaign precedent: pilot-t17 §5
treated a false fail-closed net-relation claim (more central than these) as a
round-1 REVISE finding (recorded at style guide CLG-17 :405-411); pilot census S-7
treated provenance-field misstatements as correctable (CLG-19.1). The ≤2-revise-round
machinery (rubric §4) exists for precisely this class of correction. A fresh revise
lane corrects the self-report; the controller reassembles LIMITATIONS.md; **the
`.clog` artifact stands byte-identical**.

**Non-blocking observations (no correction required of this lane):**

- **NB-1 (controller visibility):** the same false acceptance attribution appears in
  LIMITATIONS.md's **adabasic** section :17 ("sibling CU-138's accepted pin"). The
  file is unit-level and controller-assembled; the adabasic reviewer owns their
  section — noted here so the reconciliation does not depend on that review.
- **NB-2:** header `% date: 2026-09-24` (:10) = the W2 lane-authoring convention
  (identical in CU-135/CU-138 headers) vs SOURCE.md :12 "Translation date:
  2026-09-26" (controller assembly) and VERIFICATION.md :3 (gate date). Explainable
  as lane-date vs assembly-date; consistent across the wave; not wrong header data.
- **NB-3:** "the corpus declaration inventory to date is integer/tx_info/
  payment_key_hash" (header :126-127; LIMITATIONS :39) is exactly what I measured
  across the accepted W1 cardalog corpus (29/5/6 uses over 12 artifacts). A same-wave
  W2 lane also coined a `string` atom (`CU-210-helios-escrow.clog:179`), so "to date"
  is accepted-corpus-relative; accurate when authored against the accepted corpus.
- **NB-4:** the header's prose gloss (:17-20) casts the redeemer as "the payee …
  taking the locked `paying`"; the source's redeemEp in fact pays the locked value
  to the *caller's* own key (:145, :153) and any caller may redeem. The gloss is
  loose, but the policy analysis that follows (:43-67) and the artifact itself carry
  no redeemer-signer constraint — matching the on-chain source exactly. No effect on
  the artifact.
- **NB-5:** "the CU-123/CU-138 declined-partial precedent" (header :59;
  LIMITATIONS :34) cites same-wave unreviewed siblings as "precedent" — loose
  diction, but no acceptance is asserted; tightening optional.
- **NB-6:** the source's own comment/code mismatch (:120 comment "the person that
  locked value" vs :121 code checking the **payee**) is undisclosed in the cardalog
  section (the cabol section :26 discloses it). The artifact translates the code
  (`tx_signer(TxInfo, Payee)` :222), which is the policy; disclosure optional.
- **NB-7:** the CLG-16 citation for the refund-fence reading (header :88) is
  by-analogy — CLG-16's pinned helper mappings cover vodka/opshin helpers — but the
  artifact does what CLG-16 requires in spirit and more: it grounds the reading in
  the pinned plutus definitions, which I independently re-derived (§1 boundary
  proof). No action.

## 5. License/provenance (blocking) — PASS

Header block (artifact :1-12) complete and correct: unit-id
`CU-139-plutus-apps-use-case-simple-escrow`; corpus-row `CC-0139` (= mandate);
source-repo `IntersectMBO/plutus-apps`; pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`;
path `plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs`; source sha256
`04399cfe…` (recomputed by me = header = SOURCE.md :9); license `Apache-2.0` (=
corpus row per mandate; no GPL/AGPL issue, A8); `purpose: spending` (never swapped —
the source's only script is a V2 spending validator); base-commit `2c2700dcc…` (=
`campaign.lock.json`, read-only re-read); date `2026-09-24` (wave convention, NB-2);
lane `w2-cu-0139-cardalog` (matches W2 sibling convention `w2-cu-0135-`/`w2-cu-0138-cardalog`
and CLG-19.2's unit-based form); `reviewer: queued` — **correct**: this artifact has
no earlier review round (zero review-log entries; w2-r1 is the first), so CLG-19.1's
"queued" is the right value (not a stale queued-plus-reviewer token). SOURCE.md's
"Category / wave: Escrow / W0-candidate" (:5) is accurate — W2-selection.md records
CU-139 as one of the two W0-candidate rows picked for W2 ("CU-018, CU-139 — both
escrow"). "Provenance verified by lane: yes" (:33) is a process claim I cannot test,
but the provenance data itself verifies in full.

## 6. Parse evidence (blocking) — PASS (reproduced by me)

VERIFICATION.md cardalog record (:23-28): command `dune exec cardalog -- check
<artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …clog:138:53-138:53: invalid character '['`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog:138:53-138:53: invalid character '['
EXIT=1
```

Byte-identical diagnostic, exit 1. Line 138 column 53 is the `[` of the locked
`module/2` export list (artifact :138) — the same pre-lock rejection class as the
locked fixture itself (style-guide read-first item 1: fixture rejected at :1:33,
same character; HARNESS.md baseline 2026-09-22). Route behavior was not used as the
legality test; A3 was judged by sanction (§2). Lane's "no parse run" disclosure
(LIMITATIONS :41) is consistent with the controller-run gate record and my run.

## 7. A6 determination — confirmed (a6_confirmed: true)

(a) Every locked-surface form the artifact uses is authority-sanctioned — §2 table:
fixture forms (module/export list, use_module ×2, plutus(v3), export_validator,
traversal_bound, nested schema head, tx_signer, tx_validity_start + ground `>=`,
named ignores, percent comments), authority-sanctioned supplemental forms (LD-D3
directives per LD-D3/CLG-12, disclosed; the lane-declared `value` type atom and
`escrow_params_v1` schema module are disclosed pending schema products, CLG-15/A6,
not invented syntax), and pre-lock-attested pending-route forms (tag dispatch over
`tx_redeemer_constr/1`, FC05/FC06; disclosed). The clauseless-carrier fail-closed
posture is within CLG-17's sanctioned ladder. No unsanctioned construct is
responsible for the route rejection — the rejection is the module directive's `[`,
which the locked fixture itself also trips. (b) The parse failure is reproduced and
logged (§6, plus VERIFICATION.md :23-28). Both A6 limbs hold.

## 8. What I did NOT check

- No `dune build`, no `make` (mandate law); the gate ran the pre-existing installed
  `cardalog` binary. If that binary were stale relative to the base commit I could
  not refresh it — recorded as required, but the diagnostic it emits matches the
  campaign's recorded baseline class exactly.
- Did not prove which exact plutus commit plutus-apps `dbafa0ff` builds against (the
  lane's disclosed uncertainty, LIMITATIONS :43, stands). I verified every
  load-bearing definition in the corpus-pinned plutus checkout `c3077e3665ff` and
  the `Ledger.hs:22` re-export; the `before`/`after`/Ord-instance semantics are the
  load-bearing claims and they verify there.
- Did not re-derive `unstableMakeIsData` TH output (no TH execution, and corpus code
  is never executed); the Constr-indexing reading is consistent with the source's
  declaration order and the accepted pilot line's encodings; the lane disclosed it
  was not re-derived (F-2 fixes only the false "accepted" attribution).
- Did not execute the artifact or any corpus code; corpus tree treated read-only.
- Did not audit the adabasic/cabol/karda/pascard sections of the unit companions
  line-by-line (out of this lane's mandate); NB-1 records the one analogous false
  claim I could not avoid noticing in the shared file.
- Read sibling artifacts (CU-135, CU-138, CU-210, CU-017) and W1 cardalog artifacts
  only to test this unit's cross-reference claims; I did not review those artifacts.
- Ledger access was read-only greps (`campaign.lock.json`, `review-log.jsonl`);
  nothing written.

## 9. Checks run (all this session)

1. `shasum -a 256` artifact → `62a7f793…` = mandate hash.
2. `shasum -a 256` corpus source → `04399cfe…` = mandate/header/SOURCE.md.
3. `_build/install/default/bin/cardalog check <artifact>` from repo root → exit 1,
   diagnostic byte-identical to VERIFICATION.md :28 (§6).
4. Full reads: artifact (224 lines), source (188 lines), rubric, style guide
   (CLG-01..CLG-19), locked fixture, FC05/FC06 dispatch.clog, companions.
5. Pinned-corpus verifications (sed/grep on the corpus checkout, read-only):
   `V1/Interval.hs` `before` :425-426, `after` :430-431, `from` :466, `Ord
   LowerBound` :277-280, `inclusiveLowerBound` :226-232; `V1/Data/Interval.hs`
   `lowerBound` :390-391, `upperBound` :396-397, `before`/`after` :550/:557;
   `V1/Contexts.hs` `txSignedBy` :245-250, `valuePaidTo` :261-263; plutus-apps
   `ValidityInterval.hs` `lessThan` :78-82; plutus-apps `Ledger.hs:22` re-export.
6. Phase 8 authority reads: `fc01-cardalog` locked section (incl. the
   `tx_validity_start` closed-t/open-t+1/fails-on-infinite text), LD-D1, LD-D2,
   LD-D3, LD-D4 sections.
7. `grep -c "CU-13[89]" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0;
   `ls reviews/w1-r1|w1-r2 | grep 138/139` → empty; `git log --follow` CU-138.clog →
   only `908fdbacc`; W2-selection.md prior-wave exclusion list read.
8. Argument-type-atom inventory over all corpus `.clog` (integer 171 /
   payment_key_hash 24 / tx_info 23 / value 1 [this artifact] / string 1 [CU-210])
   and over 12 W1 cardalog artifacts (29/5/6, exactly the claimed inventory).
9. `grep -o '"campaign_base_commit": …"' campaign.lock.json` → `2c2700dcc…` (read-only).
10. CU-135/CU-138/CU-017/CU-210 cross-reference spot checks (posture descriptions,
    reviewer fields, novel atoms) — all as cited in §1/§2/§4.
