# Senior re-review (W2, round 2 — final) — CU-139-plutus-apps-use-case-simple-escrow × CardaLog

**VERDICT: ACCEPT** — coverage to record: **accepted-pending-route** (a6_confirmed
true, §6/§7; today's pre-lock check route rejects the sanctioned locked surface by
design). Both round-1 blocking findings (F-1/F-2, class 4, false sibling
precedent-status claims in `LIMITATIONS.md` cardalog lane-uncertainties) are
corrected **verbatim as prescribed** in the revised `LIMITATIONS.md` :44 (§0). The
`.clog` artifact stands byte-identical to the round-1 PASS state, exactly as the
round-1 dossier directed ("the `.clog` artifact stands byte-identical"). Re-scored
on the revised unit: all six rubric classes pass (§1–§6). This is the final round
(mandate: revise round 1 of ≤2 consumed; this re-review is terminal).

**a6_confirmed: true** — (a) every locked-surface form the artifact uses is
authority-sanctioned (§2), and (b) the route parse failure is reproduced by me this
session and logged in `VERIFICATION.md` :23-28: exit 1,
`cardalog check: CLOG-LC2-E-PARSE: …clog:138:53-138:53: invalid character '['` —
byte-identical to the round-1 reproduction and to the regenerated VERIFICATION.md
record. Byte at :138:53 confirmed by me to be `[` (`sed -n '138p' | cut -c53` →
`[`), the locked `module/2` export-list bracket — the same rejection class as the
locked fixture's own baseline (HARNESS.md :74: exit 1, `CLOG-LC2-E-PARSE … 1:33
invalid character '['`; style-guide read-first item 1).

- **Artifact under review:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog`
  — 224 lines, sha256 `62a7f793ce6ff8743cf802f662a33a9f7b8592f7a4bfbbfb138463f14f2cc6d5`
  (my `shasum -a 256`, this session) = the mandate's recorded hash = the round-1
  dossier's pin (SHA256SUMS). Byte-identical to as-reviewed in round 1.
- **Round-1 dossier:**
  `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-139-plutus-apps-use-case-simple-escrow-cardalog/REVIEW.md`
  (sha256 `0d1ce780…`, hashed this session) — verdict REVISE, two blocking findings
  F-1/F-2 with verbatim corrections; read in full.
- **Corpus source of record:**
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs`
  — policy lines re-read this session (:48-58, :67-68, :93-96, :101-106, :109-126);
  sha256 `04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756`
  (recomputed by me) = artifact header :6 = SOURCE.md :9. Read and hashed only;
  never executed.
- **Companions audited (none credited as proof):** SOURCE.md (sha256 `28f3cad7…`,
  unchanged from round-1 pin), LIMITATIONS.md (sha256 `1393bdce…`, revised — was
  `ef955378…`), VERIFICATION.md (sha256 `8186070f…`, regenerated 2026-09-26 — was
  `d57f9f1e…`). Revise-round diff inspected (read-only): `git diff c7aa7641c
  811403f23 -- <unit>` touches only LIMITATIONS.md (cardalog uncertainties
  correction + an adabasic-section net-relation bullet belonging to that lane's own
  round-1 finding) and VERIFICATION.md (:3 date line); the `.clog` and SOURCE.md
  are untouched.
- **Review state:** HEAD `811403f23` (W2 revise round 1); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`campaign.lock.json`
  `campaign_base_commit`, re-grepped this session, read-only) = artifact header :9
  = SOURCE.md :11 = VERIFICATION.md :4.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). W2 RE-REVIEW round 2 (campaign plan L-5). Review date 2026-09-26;
  all checks below executed by me this session. Reviewer is not the author and is a
  different agent instance than the round-1 reviewer (plan I-6/L-5).
- Bias control: the translator's self-report is not in the repo and was not
  requested. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims; every
  testable claim was checked against the artifact, the corpus pins, the locked
  fixture, the style guide, the FC05/FC06 canon, the review log, or git history —
  none credited on assertion.
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`,
  created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `examples/`,
  `Makefile`, locked-surface dossier, artifact, or companion file was created,
  modified, or staged. No `dune build`, no `make`; the parse gate ran the
  pre-existing `_build/install/default/bin/cardalog` binary. No branch switch; git
  read-only (`log`, `diff`).

## 0. Round-1 correction verification (the mandate's step 1)

Round-1 blocking findings and their prescribed corrections, diffed against the
revised `LIMITATIONS.md` (:44, cardalog lane-uncertainties paragraph) via the
revise commit `811403f23`:

| Finding | Prescribed correction (round-1 dossier §4) | Revised text (:44) | Verdict |
|---|---|---|---|
| F-1 (class 4): "and **accepted sibling CU-138** cites the same lines" — false; CU-138 was same-wave, queued, never reviewed | replace with "and same-wave sibling CU-138 (W2; itself queued, w2-r1 review pending, no verdict recorded) cites the same lines" | "and same-wave sibling CU-138 (W2; itself queued, w2-r1 review pending, no verdict recorded) cites the same lines" | **applied verbatim** (diff hunk 2, `-`/`+` lines compared token-by-token) |
| F-2 (class 4): "follows the reading **accepted at CU-135/CU-138**" — false; same evidence class | replace with "follows the reading used at same-wave CU-135/CU-138 (W2; themselves queued, w2-r1 review pending)" | "follows the reading used at same-wave CU-135/CU-138 (W2; themselves queued, w2-r1 review pending), not re-derived from TH output." | **applied verbatim** |

The `.clog` artifact required no byte change (round-1 verdict: the artifact passes
all six classes as-is) and received none — sha256 unchanged. VERIFICATION.md was
regenerated (:3 now "2026-09-26 (regenerated after W2 revise round 1)"); its
cardalog record (:23-28) is substantively unchanged and re-verified by my own run
(§6). **Both corrections applied exactly; nothing omitted.**

**Weighed non-blocking observations (recorded for controller visibility; no
correction required of this lane):**

- **NB-R2-1 (stale status clause by campaign sequencing).** The prescribed
  parentheticals "queued, w2-r1 review pending, no verdict recorded" were true when
  the round-1 reviewer wrote them (siblings under concurrent w2-r1 review) and were
  applied verbatim — but the campaign integrated the w2-r1 verdicts
  (`c7aa7641c`, review-log entries dated 2026-09-26) **before** the revise commit
  (`811403f23`). `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (grepped by
  me this session, 15 CU-135/138/139 w2-r1 entries) now records: CU-135 cardalog
  **REVISE**, CU-138 cardalog **REVISE** (CU-135 adabasic/cabol/karda/pascard
  ACCEPT; CU-138 adabasic/cabol/karda REVISE, pascard ACCEPT). So the descriptive
  clause is stale as of integration. Weighed and found **non-blocking**: (i) the
  mandated correction text was applied exactly — the mandate's step-1 test passes;
  (ii) the cured defect was the false "accepted" attribution, and no acceptance is
  asserted anywhere in the revised text — the substance ("not accepted") is true,
  indeed truer than the text suggests (both cardalog siblings were REVISEd);
  (iii) the staleness is a campaign-sequencing artifact, not fabricated evidence —
  no class-4 trigger (no overstated fidelity, no missing limitation, no fake
  verification data; rubric §2). The pin itself needs no sibling support (I
  re-verified `before`/`after` at `V1/Interval.hs:425-426`/`:430-431` this
  session). Controller may refresh the parenthetical at integration to "w2-r1
  verdicts recorded 2026-09-26 (CU-135/CU-138 cardalog REVISE)"; the artifact does
  not depend on it.
- **NB-R2-2 (carried from round-1 NB-1).** The adabasic section of the shared
  LIMITATIONS.md (:18) still reads "sibling CU-138's **accepted** pin". Round-1
  recorded this as NB-1, explicitly non-blocking for the cardalog lane ("the
  adabasic reviewer owns their section"). The CU-139 × adabasic w2-r1 dossier found
  class 4 clean (its §4: "PASS, zero findings") and prescribed only a class-3
  net-relation bullet — which the revise did add (:16, seen in the diff). The
  adabasic lane's own w2-r2 re-review (dossier directory exists, written by its
  reviewer) owns that section; recorded here only so reconciliation does not depend
  on that review. No cardalog-lane correction.

## 1. Fidelity (blocking) — PASS

Artifact byte-identical to the round-1 PASS state; I independently re-verified the
load-bearing pins against the pinned corpus this session (read-only `sed`/`shasum`):

- Purpose spending, the file's only script: `escrowInstance` (:101-106),
  `V2.mkTypedValidator @Escrow`, `wrap = Scripts.mkUntypedValidator @ScriptContextV2
  @EscrowParams @Action` — matches `% purpose: spending` :8 and the
  `spending_script(_TxOutRef, just(...))` heads :200-201/:217-218 (any other purpose
  is head-match clause failure, LD-D1/CLG-03).
- Datum `EscrowParams` fields in declaration order payee/paying/expecting/deadline
  (:48-58, re-read) → `escrow_params(Payee, Paying, Expecting, Deadline)` via
  `escrow_params_v1` (:140, heads :201-202/:218-219). Redeemer `Action = Redeem |
  Refund` (:67-68) → `redeem_tag(0).` :177 / `refund_tag(1).` :178 (Constr
  declaration order; `unstableMakeIsData` :184/:186 per header; not TH-re-derived,
  disclosed LIMITATIONS :44).
- Redeem conjuncts (:109-118, re-read): `notLapsed = deadline params `after`
  txInfoValidRange txInfo` (:114) and `paid = valuePaidTo txInfo
  (unPaymentPubKeyHash $ payee params) `geq` expecting params` (:116) — both
  carried by clauseless carriers `redeem_window_before_deadline_honoured/2`
  (:167-170) / `redeem_payment_honoured/3` (:171-175), called :205-206 → leg
  fail-closed (CLG-17 rung b; LD-D1 no-solution rejects). `after` is an upper-bound
  read (`after h (Interval _ t) = upperBound h > t`, `V1/Interval.hs:430-431`,
  re-verified); `valuePaidTo ptx pkh = mconcat (pubKeyOutputsAt pkh ptx)`
  (`V1/Contexts.hs:261-263`, re-verified) — neither has an attested locked
  relation; fail-closed posture correct, recorded LIMITATIONS :34-35.
- Refund conjuncts (:119-126, re-read): `signed = txInfo `txSignedBy`
  unPaymentPubKeyHash (payee params)` (:121) → `tx_signer(TxInfo, Payee)` :222
  (`txSignedBy` = signatory membership, `V1/Contexts.hs:245-250`, re-verified);
  `lapsed = (deadline params - 1) `before` txInfoValidRange txInfo` (:123, active
  conjunct :126; the commented-out duplicate :125 is dead source text, confirmed in
  my read) → `tx_validity_start(TxInfo, From), From >= Deadline` :223-224.
  `before h (Interval f _) = lowerBound h < f` (`V1/Interval.hs:425-426`,
  re-verified); with LD-D1's closed-t/open-t+1 `tx_validity_start` normalization
  this is the inclusive `From >= Deadline` family at both finite polarities, and
  NegInf fails both sides — the round-1 boundary proof's load-bearing definitions
  all re-verified by me.
- Net acceptance relation (header :92-96; LIMITATIONS :36 "weaker than the
  source"): accepts exactly the source's Refund-admissible contexts (tag + signer +
  exact fence), rejects every Redeem — accurate against the re-read source. No
  silent simplification: `paying` is never read by `validate` (:109-126 read payee,
  expecting, deadline only — confirmed), so `_Paying` in both heads mirrors the
  source.
- Off-chain endpoints (lockEp/redeemEp/refundEp) not translated — recorded header
  :98-109, LIMITATIONS (unit-level convention); no on-chain counterpart.

Zero class-1 findings.

## 2. Surface legality (blocking) — PASS

Re-scored form-by-form against the locked fixture (re-hashed: `a806be07…` = pin),
the FC05/FC06 canon (re-hashed: `192c3b9f…`/`be6e0bd4…` = pins), and the style
guide (`f1a90c6b…` = pin), all re-read this session:

- Directive skeleton :138-144 = fixture :1-7 form-for-form (`module/2` with
  unit-slug snake_case name; `use_module(cardano_plutus_v3)` + datum module;
  `plutus(v3)`; `export_validator(escrow_spend/1)`; `traversal_bound(tx_signer/2,
  signatories_of(1))`, bound used :222 — no LD-D2 unused-bound issue). CLG-02/03/13.
- LD-D3 directive block :155-175 — CLG-12-sanctioned supplemental Prolog-shaped
  forms ("Use Prolog-shaped directives. Do not import Mercury declaration syntax"),
  disclosed as not-fixture-attested (LIMITATIONS :39). The `value` argument type
  atom (:174) is lane-declared for the Value-typed `expecting` field, disclosed
  header :124-128 and LIMITATIONS :40; directive grammar unchanged.
- Tag facts :177-178 + `selected_redeem/1`/`selected_refund/1` dispatch over
  `tx_redeemer_constr/1` :181-186 — the FC05 (`dispatch.clog:17-21`) / FC06
  (`dispatch.clog:18-22`) idiom verbatim (both re-read); CLG-08/CLG-09; pre-lock
  attested, pending-route disclosed (LIMITATIONS :38).
- Nested heads :196-202/:213-219 = fixture :10-17 shape (CLG-04); named ignores
  `_Redeemer`/`_TxOutRef`/`_Paying`/`_Expecting` each once per clause (CLG-05);
  `tx_signer(TxInfo, Payee)` :222 (CLG-06, fixture :18); `tx_validity_start(TxInfo,
  From), From >= Deadline` :223-224 (CLG-07, fixture :19-20 — comparison after
  grounding).
- Clauseless carriers :167-175 called :205-206 — within CLG-17's sanctioned ladder
  (rung b fail-closed; LD-D1 "a solution accepts, no solution rejects").
- `escrow_params_v1` schema module — CLG-15 table row "product schema modules … not
  yet resolvable product libraries at the campaign base commit → A6
  accepted-pending-route applies"; disclosed header :111-119, LIMITATIONS :37.
- Absence cross-check (my grep this session, comments excluded): no cut, `->`, `;`,
  `once`, `findall`/`bagof`/`setof`, negation, `assert`/`retract`, meta-call,
  Mercury `pred … is …` declaration syntax, dossier draft forms (`validator …
  succeeds_with`), invented accessors (`field/3`, `nth0/3`), host imports, `include`,
  `uses`, `purpose/1` — zero matches (grep exit 1). Percent comments only; one
  module per file; directive order per fixture (CLG-01/02).

Zero class-2 findings. A3 judged by sanction, not by route behavior (rubric §5).

## 3. Idiomaticity (quality) — PASS

Fixture directive skeleton in fixture order; FC05/FC06 tag-dispatch idiom verbatim
(correct rung for a tag-only redeemer, CLG-09); snake_case policy-descriptive
naming (`escrow_spend/1`, `selected_redeem/1`,
`redeem_window_before_deadline_honoured/2` — CLG-14); named ignores; one clause per
source leg; body-goal ordering with grounding before comparison. The 137-line `%`
provenance/translation-notes header is the established corpus-artifact convention
(CLG-01), matching same-wave siblings. No non-idiomatic-but-legal construct found;
no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Both round-1 class-4 findings corrected verbatim (§0). Re-audited the revised
companions as claims: every testable claim in the cardalog section of
LIMITATIONS.md (:34-42, :44) and the header verified true this session — the
`after`/`before` semantics pins (`V1/Interval.hs:425-431`, re-verified), the
`txSignedBy`/`valuePaidTo` pins (`V1/Contexts.hs:245-250`/`:261-263`, re-verified),
the `Ledger.hs:22` re-export (`import Plutus.V1.Ledger.Interval as Export`,
re-verified), the dead-comment callout (:125 vs active :126, confirmed), the
net-acceptance relation (§1), the corpus-inventory sentence (:40 — consistent with
the round-1 measured inventory integer/tx_info/payment_key_hash over the accepted
corpus; the `value` atom is disclosed as the lane-declared extension), the
fail-closed posture and CLG-17 net-relation sentence (present, :36 — CLG-17's
mandatory sentence), and the no-parse-run disclosure (:42, consistent with the
controller-run gate record and my reproduction). The residual status-clause
staleness (NB-R2-1) and the adabasic-section residue (NB-R2-2) are recorded as
weighed non-blocking observations, not findings: neither is an overstated fidelity
claim, a missing limitation, or fake verification data (rubric §2 class-4 REJECT
triggers), and NB-R2-1's text is the verbatim prescribed correction.

Zero class-4 findings.

## 5. License/provenance (blocking) — PASS

Header block (:1-12) complete and correct, re-verified: unit-id
`CU-139-plutus-apps-use-case-simple-escrow`; corpus-row `CC-0139` (= mandate);
source-repo `IntersectMBO/plutus-apps`; pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`;
path `plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs`; source sha256
`04399cfe…` (recomputed by me = header :6 = SOURCE.md :9); license `Apache-2.0`
(A8 clean); `purpose: spending` (matches the source's only script); base-commit
`2c2700dcc…` (= `campaign.lock.json` `campaign_base_commit`, re-grepped read-only);
date `2026-09-24` (W2 lane-authoring convention, round-1 NB-2); lane
`w2-cu-0139-cardalog` (CLG-19.2 unit-based form); `reviewer: queued` — correct
(CLG-19.1: lanes write `queued`; the controller fills only after ACCEPT; the w2-r1
REVISE is recorded in the review log and this w2-r2 ACCEPT is not yet integrated).

## 6. Parse evidence (blocking) — PASS (reproduced by me)

VERIFICATION.md (regenerated 2026-09-26) cardalog record :23-28: command `dune exec
cardalog -- check <artifact>` (executed via `_build/install/default/bin/cardalog`),
exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `cardalog
check: CLOG-LC2-E-PARSE: …clog:138:53-138:53: invalid character '['`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.clog:138:53-138:53: invalid character '['
EXIT=1
```

Byte-identical diagnostic, exit 1. Byte at :138:53 is `[` (confirmed by
`sed -n '138p' … | cut -c53` → `[`) — the locked `module/2` export-list bracket,
the same pre-lock rejection class as the locked fixture itself (HARNESS.md :74
baseline; style-guide read-first item 1). This matches the mandate's recorded
mechanical state exactly.

## 7. A6 determination — confirmed (a6_confirmed: true)

(a) Every locked-surface form the artifact uses is authority-sanctioned — §2:
fixture forms (module/export list, use_module ×2, plutus(v3), export_validator,
traversal_bound, nested schema head, tx_signer, tx_validity_start + ground `>=`,
named ignores, percent comments), authority-sanctioned supplemental forms (LD-D3
directives per CLG-12, disclosed; the lane-declared `value` type atom and
`escrow_params_v1` schema module disclosed pending schema products, CLG-15/A6), and
pre-lock-attested pending-route forms (tag dispatch over `tx_redeemer_constr/1`,
FC05/FC06, disclosed). The clauseless-carrier fail-closed posture is within
CLG-17's sanctioned ladder. No unsanctioned construct is responsible for the route
rejection — the rejection is the module directive's `[`, which the locked fixture
itself also trips (HARNESS.md :74). (b) The parse failure is reproduced by me and
logged (§6; VERIFICATION.md :23-28). Both A6 limbs hold; coverage:
**accepted-pending-route**.

## 8. What I did NOT check

- No `dune build`, no `make` (mandate law); the gate ran the pre-existing installed
  `cardalog` binary.
- Did not prove which exact plutus commit plutus-apps `dbafa0ff` builds against
  (the lane's disclosed uncertainty, LIMITATIONS :44, stands); I verified every
  load-bearing definition in the corpus-pinned plutus checkout `c3077e3665ff` and
  the `Ledger.hs:22` re-export.
- Did not re-derive `unstableMakeIsData` TH output (corpus code is never executed);
  the Constr-indexing reading is consistent with the source's declaration order
  (:67-68, :48-58, re-read); the lane disclosed it was not re-derived (:44).
- Did not execute the artifact or any corpus code; corpus tree treated read-only.
- Did not audit the adabasic/cabol/karda/pascard sections of the companions
  line-by-line (other lanes' mandates); NB-R2-2 records the one analogous residual
  claim I could not avoid noticing in the shared file.
- Read sibling review-log entries and the CU-139 × adabasic w2-r1 dossier only to
  weigh NB-R2-1/NB-R2-2; I did not re-review those artifacts. (Sibling artifacts
  CU-135/CU-138 were themselves revised in the same revise commit — their current
  hashes `c2ce79c5…`/`99f56252…` differ from the round-1 pins, as expected after
  their own REVISE rounds; not this unit's concern.)
- Ledger access was read-only greps (`campaign.lock.json`, `review-log.jsonl`);
  nothing written.

## 9. Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `62a7f793…` = mandate hash = round-1 pin
   (byte-identical, as prescribed).
2. `shasum -a 256` companions: SOURCE.md `28f3cad7…` (unchanged = round-1 pin),
   LIMITATIONS.md `1393bdce…` (revised), VERIFICATION.md `8186070f…` (regenerated).
3. `shasum -a 256` corpus source → `04399cfe…` = header :6 = SOURCE.md :9.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md :28 and the mandate's recorded state (§6);
   `sed -n '138p' | cut -c53` → `[`.
5. `git diff c7aa7641c 811403f23 -- <unit>` (read-only) → revise touched only
   LIMITATIONS.md (F-1/F-2 corrections verbatim + adabasic net-relation bullet) and
   VERIFICATION.md (:3 date line); `.clog`/SOURCE.md untouched.
6. Full reads: artifact (224 lines), round-1 dossier, rubric, style guide
   (CLG-01..CLG-19), locked fixture, FC05/FC06 dispatch.clog, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md.
7. Pinned-corpus re-verifications (read-only `sed`): `SimpleEscrow.hs` :48-58,
   :67-68, :93-96, :101-106, :109-126; `V1/Interval.hs` `before` :425-426 / `after`
   :430-431; `V1/Contexts.hs` `txSignedBy` :245-250 / `valuePaidTo` :261-263;
   plutus-apps `Ledger.hs:22` re-export.
8. Unsanctioned-form grep over the artifact (comments excluded: cut, `->`, `;`,
   `once`, `findall`/`bagof`/`setof`, negation, `assert`/`retract`, meta-call,
   Mercury `pred … is …`, dossier `validator`/`succeeds_with`, `field/3`, `nth0/3`,
   host `import`/`include`/`uses`, `purpose/1`) → zero matches (grep exit 1).
9. `grep "CU-13[589]" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
   (read-only) → 15 w2-r1 entries dated 2026-09-26: CU-135 cardalog REVISE, CU-138
   cardalog REVISE (others per §0 NB-R2-1); CU-139 cardalog w2-r1 REVISE recorded.
10. `grep -o '"campaign_base_commit": …"' campaign.lock.json` → `2c2700dcc…`
    (read-only) = header :9.
11. Fixture/canon/authority re-hashes: fixture `a806be07…`, FC05 `192c3b9f…`, FC06
    `be6e0bd4…`, style guide `f1a90c6b…`, rubric `cf881b7a…`, HARNESS.md
    `2bed4901…` (baseline :74 re-grepped), Phase 8 authority `454ed2ab…` — all
    equal to the round-1 dossier pins.
12. CU-139 × adabasic w2-r1 dossier findings grepped (class-4 PASS; class-3 F-1
    net-relation bullet prescribed and applied at LIMITATIONS.md :16) — NB-R2-2
    context only.
