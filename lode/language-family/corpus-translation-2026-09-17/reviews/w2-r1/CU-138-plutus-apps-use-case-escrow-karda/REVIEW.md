# Senior review — CU-138-plutus-apps-use-case-escrow × karda (W2 round 1, T-21)

**VERDICT: REVISE** — two class-5 (license/provenance) header-token defects only
(F-1 lane token, F-2 date token); each is a one-token comment-line edit with an
exact correction below. Zero findings in the other five classes. **a6_confirmed:
true** — every locked-surface form the artifact uses is authority-sanctioned and
the pre-lock route rejection is reproduced and logged, so on the corrected bytes
the artifact qualifies for **accepted-pending-route** (plan A6, rubric §5). The
fail-closed policy body requires no change.

- Revise rounds used by this artifact: 0 of 2 (this is round 1).

## 0. Reviewer identity and independence

- Reviewer model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
  context, reasoning max. Review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md). Reviewer is not the author lane (plan I-6, L-5).
- Review date recorded per campaign convention: 2026-09-22 (per the ask);
  actual review executed 2026-09-26. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified ancestor of HEAD
  (`git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0; HEAD = `908fdbacc`,
  2026-09-26 13:48:55 +0900).
- Bias control (plan §9): the translator's self-report is not in the repo and
  was not requested or reconstructed. SOURCE.md / LIMITATIONS.md were treated as
  claims under audit only; every testable claim was checked against the pinned
  corpus source, the style authorities, the campaign ledger, or my own command
  runs, and none was credited as proof. I read prior review dossiers of *other*
  artifacts only for class-5 calibration and precedent status (pilot-r1 CU-148
  karda; w1-r1 CU-061/CU-030 karda) — no W2-r1 sibling verdict for this unit.
- Writes: only this REVIEW.md and the sibling SHA256SUMS, inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-138-plutus-apps-use-case-escrow-karda/`.
  No ledger, src/, test/, Makefile, examples/ writes; no dune build / make; no
  corpus code executed (corpus tree read-only).

## 1. Hash verification

| Item | Expected | Actual (my `shasum -a 256`) | ✓ |
|---|---|---|---|
| Artifact `.karda` | `9b771c1d…15f900` (per ask) | `9b771c1dbc3b0374245951e73c56e7c77fed3aae6e00cd507a500c6b5815f900` | ✓ |
| Corpus source `Escrow.hs` | `90e45685…ff371` (per ask) | `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371` | ✓ |

The artifact header `/ source-sha256:` (:6), SOURCE.md (:9), and coverage.jsonl
(`artifact_sha256`) all carry these same values.

## 2. Class 1 — Fidelity (blocking): PASS, no finding

Read the corpus source in full
(`…/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs`,
382 lines). The on-chain subject is `validate` (:207–215) deployed by
`typedValidator` (:217–222), exactly as the artifact header (:15–18) states.

Every policy-bearing element is either represented or recorded — none silently
dropped:

| Source element (Escrow.hs) | Artifact treatment | Verified |
|---|---|---|
| Redeemer `Action = Redeem \| Refund` (:175, :179) | No carrier on locked surface — recorded (header :63–65; LIMITATIONS karda bullet 1, KRD-15(4)) | :175 `data Action = Redeem \| Refund`; :179 `RedeemerType Escrow = Action` ✓ |
| Datum = bare `PaymentPubKeyHash` (:180) | Constructor-wrapped `EscrowDatum{contributor}` relocation, disclosed as ABI deviation (header :100–110; bullet 6) | :180 `DatumType Escrow = PaymentPubKeyHash` ✓ |
| Redeem fence `escrowDeadline \`after\` txInfoValidRange` (:211, msg `"escrowDeadline-after"`) | Upper-bound fence unspellable — recorded (header :74–76; bullet 2, KRD-15(5)/(6)) | :211 verbatim ✓ |
| `meetsTarget` (:195–204): `valuePaidTo … \`geq\` vl` (:198); `scriptOutputsAt` singleton + datum-hash equality + `geq` (:200–203) | Output/value traversal unsanctioned — recorded (header :77–81; bullet 4, KRD-15(5)) | :196–204 verbatim ✓; excess-payment docstring :186–194 cited ✓ |
| Refund fence `(escrowDeadline - 1) \`before\` range` (:214) | Spellable as inclusive `>=` over `tx[\`validity;\`from]` but deadline is a parameter with no carrier — recorded (header :74–76; bullet 3, KRD-16, KRD-19(3)) | :214 verbatim ✓ |
| Refund signer `txSignedBy … contributor` (:215) | Only expressible leg (KRD-10 idiom), shown unsound redeemer-blind when spelled alone — recorded (header :82–86; bullet 5) | :215 verbatim ✓ |
| Parameters `EscrowParams{escrowDeadline :145, escrowTargets :147}`; `mkTypedValidatorParam` (:219) | No locked validator-parameter form — recorded gap, not relocated, no unresolved symbol (header :112–119; bullet 7, KRD-19(3)) | :143–151, :217–222 verbatim ✓ |
| Off-chain: `escrowContract` (:224–236), `pay` (:252–270), `redeem` (:289–315), `refund` (:331–353), `payRedeemRefund` (:358–378), modes docstring (:117–122) | No on-chain representation — recorded (header :121–126; bullet 8) | line ranges all verified ✓ |
| Refund driver UTxO filter by contributor datum hash (:341–343) | Chain-index machinery, no on-chain leg — recorded (header :87–89) | :341–343 verbatim ✓ |

The interval readings are grounded in the pinned repo's own drivers and test
model, which I verified independently: redeem driver
`Interval.lessThan $ Haskell.pred $ escrowDeadline escrow` (:307) ✓; refund
driver `Interval.from $ escrowDeadline escrow` (:345) ✓; contract-model
precondition — `test/Spec/Escrow.hs:134` `currentSlot < refundSlot - 1`
(Redeem, strictly before) and `:135` `currentSlot >= refundSlot` (Refund,
at/after) ✓; `:225` "-- | Check that you can't redeem after the deadline and
not refund before the deadline." ✓ (all line numbers exact).

**Soundness of the fail-closed posture (my own analysis, not the lane's):** the
locked combinator passes no redeemer to the policy (KRD-15(4)), so one body
serves both paths. A redeemer-blind policy P is sound only if P ⇒ C_R (the tx
may carry Redeem) and P ⇒ C_F (it may carry Refund). C_R requires the whole
validity range strictly before the deadline; C_F requires it to start at/after
the deadline — jointly unsatisfiable on any non-empty range, so the strongest
sound redeemer-blind P is ⊥. Enforcing only C_R admits unsigned contributor-less
refunds the source refuses; enforcing only C_F (incl. the expressible signer
leg) admits target-less early redeems the source refuses under *both* redeemers
— the artifact's own argument (header :69–94) is correct. Reject-all (`0b`,
KRD-17(b)) is therefore not merely permitted but provably the strongest sound
option on this surface. Net acceptance relation "strictly stronger — rejects
every transaction" is stated in both the header (:96–98) and LIMITATIONS
(bullet 5), satisfying KRD-17's mandatory net-relation sentence.

Purpose preserved: the source's only on-chain purpose is spending; the artifact
deploys `PlutusV3.spendingValidator` (:145–148) — no purpose swap (A9).

## 3. Class 2 — Surface legality (blocking): PASS, no finding

Every form in the artifact, checked against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256 `ad279f33…`,
verified in my SHA256SUMS) and Phase 8 (sha256 `454ed2ab…`):

| Artifact form | Sanction |
|---|---|
| Slash-comment header, one `/` per line (:1–126, :130–133, …) | KRD-02; fixture :1, :9, :15; no percent anywhere |
| `imports:\`PlutusV3\`EscrowDatumV1;` (:128) | KRD-03(1)/KRD-14; fixture :2 identical shape. `EscrowDatumV1` is unprovisioned at base exactly like the fixture's own `VestingDatumV1` — pilot-r1 CU-017-karda C-2 confirmed this *same* module name as fixture-convention, not an A7 pseudo-import; disclosure in header :103–107 |
| `escrowLogic:{[tx;datum] … 0b };` (:134–141) | KRD-03(2) lambda shape (fixture :3–7); `0b` Boolean atom — Phase 8: "Thus 0b rejects and 1b becomes the required V3 Unit success" (verified by text search, §6 check 8); reject-all lambda is the KRD-17 "whole policy inexpressible" posture |
| `compiledValidator:PlutusV3.spendingValidator[EscrowDatumV1.EscrowDatum; escrowLogic];` (:145–148) | fixture :10–13 exactly; frozen extension list (KRD-15(2)) |
| `PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (:151) | fixture :16 exactly; KRD-05 |

No invented syntax, no dot paths, no dossier-only algebra, no glyph/Unicode, no
pre-lock preamble mixing (KRD-01/KRD-13 clean). A7: no fabricated forms, no
pseudo-imports (the datum module is disclosed as provisioned "from the installed
module set like the fixture's VestingDatumV1", header :103–106 — the same
standing campaign convention), no embedded UPLC.

## 4. Class 3 — Idiomaticity (quality): PASS, no finding

Reads like the locked exemplar: identical four-part skeleton (KRD-03), identical
comment voice ("The combinator fixes purpose (spending), raw ABI, datum
presence, and datum type." :143–144 mirrors fixture :9 with the purpose spelled;
"Entry selection is explicit; the binding name has no special meaning." :150
mirrors fixture :15), lowerCamelCase bindings `escrowLogic`/`compiledValidator`
(KRD-11). The comment-documented fail-closed body matches the wave's documented
idiom byte-structurally (W2 sibling CU-135 `.karda` uses the same shape). No
non-idiomatic-but-legal constructs to cite.

## 5. Class 4 — Honesty (blocking): PASS, no finding

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md
against reality; all true:

- SOURCE.md: row CC-0138 ✓ (corpus `contract_catalogue.jsonl`: "plutus-apps use
  case — Escrow", canonical use case "Escrow", purpose "Spending"); repo, pin,
  path, sha256 ✓ (§1); license Apache-2.0 ✓ (`LICENSE` at the pinned tree root:
  "Apache License / Version 2.0, January 2004", sha256 `69ce9460…`); base commit
  ✓; karda artifact path and spending purpose ✓.
- LIMITATIONS karda bullets 1–9: each verified in §2/§3. Specifically the
  external-dependency claim — "the before/after helpers come from
  Ledger.Interval (:62), whose definition lives in the external
  plutus-ledger-api dependency, not pinned in the corpus" (header :54–55) —
  verified: `grep -rln "module Ledger.Interval"` over the entire pinned
  plutus-apps tree returns nothing; the pinned tree ships `plutus-ledger` but no
  `plutus-ledger-api` package (directory listing). The lane's residual
  bound-openness uncertainty is disclosed (lane uncertainties) and is
  posture-irrelevant: the two fences contradict under any monotone reading.
- LIMITATIONS lane uncertainties openly flag: the same-wave sibling divergence
  (abas renders the Refund arm; karda cannot — accurate consequence of
  KRD-15(4)), the CU-135 precedent being same-wave, and the route check being
  controller-owned. No overstatement anywhere: the artifact claims the *weakest*
  possible fidelity (strictly stronger, accepts nothing).
- "Precedent" citations checked: CU-148 (PubKeyDatum relocation for a bare
  datum) — pilot-r1 karda verdict **ACCEPT** (`reviews/pilot-r1/CU-148-…-karda/
  REVIEW.md` verdict header), and its relocation text matches what this artifact
  invokes. CU-135 / CU-006 are W2 units (W2-selection.md rows 16/1) whose own
  reviews are this wave's — the artifact cites them as pattern references
  alongside the primary KRD-rule citations (KRD-15(4)/(5)/(6), KRD-16, KRD-17,
  KRD-19), which I verified carry each claim independently; CU-006 `.karda`
  :82–89 does contain the cited "recorded gap, not relocated and not left an
  unresolved symbol" disposition.
- VERIFICATION.md karda entry: command, exit 1, state
  `parse-rejected-route-prelock`, and diagnostic all reproduced byte-exact by my
  own run (§6 check 1). No fake verification data.

## 6. Class 5 — License/provenance (blocking): TWO FINDINGS

Header completeness otherwise good: unit-id ✓ (:1), corpus-row ✓ (:2),
source-repo/commit/path/sha256 ✓ (:3–6), license ✓ (:7), purpose ✓ (:8),
base-commit ✓ (:9), reviewer `queued` ✓ (:12 — correct for a first review;
KRD-19(1): filled only by the controller after ACCEPT).

- **F-1 (class 5) — header lane token does not match coverage.jsonl.**
  `CU-138-plutus-apps-use-case-escrow.karda:11` reads `/ lane: w2-cu-0138-karda`.
  The campaign ledger row for this artifact
  (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, the
  `CU-138-plutus-apps-use-case-escrow` × karda row) records
  `"lane": "w2-cu-138-karda"`. The zero-padded `cu-0138` spelling is
  corpus-row-shaped (CC-0138) — the style the retired pilot ids used and S-9
  retired (KRD-19(2): "Lane ids are unit-based, `wave-<unit-slug>-karda`,
  matching coverage.jsonl"; the unit is `CU-138-…`, not `CU-0138`).
  **Correction:** replace `/ lane: w2-cu-0138-karda` with
  `/ lane: w2-cu-138-karda`.
- **F-2 (class 5) — header date contradicts every controller record of this
  artifact's translation date.** `…karda:10` reads `/ date: 2026-09-24`. Plan A1
  defines the field as the translation date. SOURCE.md (:12) records
  "Translation date: 2026-09-26"; coverage.jsonl records `"date": "2026-09-26"`
  for this artifact; the artifact file mtime is 2026-09-26 12:45 and the W2
  authoring commit `908fdbacc` is 2026-09-26 13:48:55 +0900 (W2 selection
  `45887376e` 2026-09-26 09:45:46 +0900 — a W2 artifact cannot predate its
  wave's selection). Nothing in the repo supports 2026-09-24 for this unit.
  **Correction:** replace `/ date: 2026-09-24` with `/ date: 2026-09-26`.

Calibration note (so the controller can reconcile consistently): both tokens are
uniform across the W2 karda artifacts I checked (CU-135/CU-136/CU-123 all carry
`/ lane: w2-cu-01NN-karda` and `/ date: 2026-09-24`), and W1 review split on
exactly this call — w1-r1 CU-061-karda made the identical two tokens blocking
(its F-1/F-2, same rule text) while accepted w1-r1 CU-030-karda carried
`/ lane: w1-cu-0030-karda` without a finding. I follow the rule text and the
CU-061 precedent; a single controller mechanical sweep across the wave's headers
would resolve this more cheaply than per-artifact revise lanes, and the two
tokens above are the entire correction either way.

## 7. Class 6 — Parse evidence (blocking): PASS, no finding; A6 confirmed

VERIFICATION.md (karda section, :30–35) records: command
`dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`.

My reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.karda; echo "EXIT: $?"
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Byte-identical to VERIFICATION.md and to the ask's stated first diagnostic
line. Per the style guide's verification note (`sections/karda.md` :239–252),
the base-commit route speaks the pre-lock surface and rejects the locked
fixture itself with this exact diagnostic, so the rejection is evidence, not a
defect.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the
artifact uses is authority-sanctioned — the form-by-form sanction table in §3
(slash comments, `imports:` module pair, named policy lambda, `0b` Boolean atom,
`spendingValidator`, `exportValidator`; datum-module name per the fixture
convention confirmed for this very module name in pilot-r1 CU-017-karda C-2).
(b) The parse failure is reproduced (above) and logged (VERIFICATION.md :30–35).
On the F-1/F-2-corrected bytes the artifact qualifies for accepted-pending-route
and must not be weakened to please the pre-lock route (rubric §5).

## 8. Checks run (all executed by me in this review)

1. `shasum -a 256 <artifact> <corpus Escrow.hs>` → both match the ask's
   expected values (§1).
2. Read in full: artifact (152 lines); SOURCE.md; LIMITATIONS.md;
   VERIFICATION.md; corpus `Escrow.hs` (382 lines); `REVIEW-RUBRIC.md`;
   `sections/karda.md`; locked fixture `family_vesting_claim.karda`.
3. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (§7).
   (The named gate; no build performed or needed — the installed binary ran.)
4. `sed -n` / line-numbered reads of corpus `test/Spec/Escrow.hs` :130–140 and
   :222–228 → model precondition (:134–135) and threat-model comment (:225)
   citations verified exact (§2).
5. `grep -rn "EscrowDatumV1"` repo-wide and `grep -rln "module Ledger.Interval"`
   over the pinned plutus-apps tree → datum-module convention attested in prior
   reviews; `Ledger.Interval` absent from the pinned tree (§3, §5).
6. `cat` of precedent artifacts CU-135/CU-148/CU-006 `.karda` and the pilot-r1
   CU-148 / w1-r1 CU-061 REVIEW.md verdict headers → precedent status and
   class-5 calibration verified (§5, §6).
7. `grep "CU-138" corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → ledger
   lane/date tokens for this artifact (§6).
8. Text search of `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…`, matches the
   style guide's pin) → "require accepts one scalar Boolean, aborts on false,
   preserves statement order, and returns ledger Unit on true", "Thus 0b rejects
   and 1b becomes the required V3 Unit success", "The validity view preserves
   the full V3 interval and exposes its effective finite lower bound … A closed
   lower bound t yields t; an open lower bound yields t + 1 millisecond.
   Infinite or malformed lower b[ounds reject]" — all confirmed (§2, §3).
9. Corpus catalogue (`contract_catalogue.jsonl` row CC-0138) and pinned-tree
   `LICENSE` read → category/purpose/license verified (§5).
10. `git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0; `git log -1` on
    `908fdbacc`/`45887376e` for the W2 commit dates (§0, §6).
11. Lane-id convention census: `grep -m1 "^/ lane:"` over W1 (CU-061, CU-030,
    CU-112) and W2 (CU-135, CU-136, CU-123) karda artifacts plus
    `grep -o '"lane": "w2-cu-…-karda"' coverage.jsonl` (§6).

## 9. What I did NOT check

- No `dune build` / `make` (forbidden by the ask; the installed `karda` binary
  was present and ran).
- No execution of any corpus code (read-only tree).
- The external `plutus-ledger-api` `Interval.hs` definitions of
  `after`/`before` themselves — not pinned in the corpus (confirmed absent);
  the artifact's readings rest on the pinned drivers and test model instead,
  and the residual risk is disclosed and posture-irrelevant (§5).
- The sibling `.abas`/`.cabol`/`.clog`/`.pascard` artifacts of this unit —
  reviewed only as LIMITATIONS/SOURCE cross-claims required; per-unit
  reconciliation is controller-owned.
- The translator's self-report — not in the repo; not requested or
  reconstructed (bias control, plan §9).
- No other W2-r1 dossier verdicts for this unit were read.

## 10. Evidence hashes

See `SHA256SUMS` beside this file: the artifact, its unit companions, the
authorities (locked fixture, Phase 8, rubric, karda style section, HARNESS, W2
selection), the precedent artifacts and calibration reviews consulted, the
campaign coverage ledger, and the corpus-side evidence (source, test model,
LICENSE, catalogue).
