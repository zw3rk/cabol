# VERDICT: ACCEPT — CU-175-marlowe-example-guaranteed-coupon-bond × pascard (W6 review round 1)

- **verdict:** **ACCEPT** — zero blocking findings in all six rubric classes. Every
  load-bearing claim I could test in the artifact header, SOURCE.md, LIMITATIONS.md
  and VERIFICATION.md was verified true against the pinned corpus source and the
  pinned Marlowe V1 semantics; every surface form is sanctioned; the parse gate
  reproduces clean. Three non-blocking observations are recorded below (OBS-1..3),
  none of which I score inside the six classes; reasons stated per observation.
- **a6_confirmed:** true — every form the artifact uses is authority-sanctioned
  (route register: PAS-17 shell 2 + FC01/FC02/FC05/FC06 forms + accepted corpus
  precedents CU-139/CU-205), and the parse run was reproduced by me this session
  (exit 0 — route accepts; no failure to reproduce, so the accepted-pending-route
  path is not needed; this is a plain `accepted` cell).
- **reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max; review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t` → commit, "review(stage0): accept finite R4 exit correction");
  W6 review round 1 (campaign plan T-21).

Artifact under review:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.pascard`
(sha256 `707ed9aae5eda8c2c5ce2c7ea61e593825ae6fbd5d18821dc83ca18aac559c73`, verified
this session — matches the ask's pin).

---

## 1. Fidelity (blocking) — PASS

W6 model-translation track: the pinned file is a marlowe-cli CLI test driver whose
only on-chain content is the Marlowe contract embedded in the `Initialize` `source`
(yaml:30-177). Per the ask, fidelity is judged against the pinned Marlowe V1
semantics the artifact cites plus the declared subject selection (PAS-20). The
subject selection is disclosed at length in the header (artifact :15-50) and is
consistent with the unit's sibling languages' SOURCE.md blurbs (same embedded
contract as subject).

Every policy-bearing element traced:

- **Literals.** `principal = 50000000` (yaml:32 `be: 50000000`), `interest = 4000000`
  (yaml:35), `finalRepayment = 54000000` = add(Principal, Interest) (yaml:128-131;
  driver's Prepare `that_deposits: 54000000` yaml:303). All carried as typed consts
  the policy reads (artifact :188-190). The guarantee sum 62000000 =
  add(Principal, MulValue(Interest, 3)) (yaml:41-47; Prepare `that_deposits:
  62000000` yaml:203) is quoted in the header but deliberately NOT declared,
  because no expressible leg reads it (deposit arm fail-open on amount; escrow
  refund untranslated) — the accepted CU-205 precedent (W2-r2 ACCEPT) dropped
  exactly such consts (`SPLIT = 90`, `merchantPkh`, "only use is the dropped
  leg"). Not a silent simplification: header :87-95 devotes a paragraph to it and
  LIMITATIONS pascard records the fail-open arm.
- **Branches.** Five source `when` case arms (yaml:38-52, :55-64, :78-87, :100-110,
  :124-136 — census verified: exactly 5 `case:` lines, 0 `choose`/`notify`) map
  one-to-one to five enum constructors in source-appearance order (artifact :196,
  :199-222), PAS-18 order preserved; the two structurally identical interest legs
  keep distinct constructors so each keeps its own arm — disclosed (header :59-61).
- **Time fences.** All five timeouts (1929587625000 yaml:176, 1961123625000 yaml:158,
  1992659625000 yaml:156, 2024195625000 yaml:154, 2055731625000) are upper bounds;
  the artifact's reading of `When` appliability was verified verbatim at the pin —
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:620-630`: `endTime < timeout`
  → NotReduced (:623-624), `timeout <= startTime` → continuation (:627-628),
  straddling → `AmbiguousTimeIntervalReductionError` (:629-630). Only lower-bound
  validity views are evidenced on this surface (PAS-10/PAS-16: `StartsAfter` /
  `StartsAtOrAfter` only), so spelling either would invert the fence; dropping is
  the correct move and matches the ACCEPTED precedent CU-139 pascard (W2-r1), which
  dropped an upper-bound deadline leg for exactly this reason ("fail-open in time").
- **Deposit exactness.** Header claim verified verbatim: Semantics.hs:683-694
  `applyAction` IDeposit requires `accId1 == accId2 && party1 == party2 && tok1 ==
  tok2 && amount == evalValue ...` (:685) — exact, not at-least; the arm's
  amount/into-account legs fail open (no value-received-by-script accessor;
  PAS-12 bars output scans) — recorded, LIMITATIONS pascard :23.
- **Partial pay.** Header claim verified verbatim: Semantics.hs:599-616 `Pay` case,
  `paidAmount = min balance amountToPay` (:607), `ReducePartialPay` (:612) — the
  source is balance-capped and exact; the artifact's `AtLeast` is a disclosed
  widening, never a silent tighten (header :134-138; PAS-12).
- **Payout realization / authorization.** Both `Transaction.hs` citations verified
  at the pin in `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs`:
  :145-156 `makePayment`/`makePaymentDatum` pay Party(Role) at `payoutAddress`
  with datum `(rolesCurrency, role)`; :167-175 `findRole`/`roles`/`inRoles`/
  `outRoles` — role-token presentation authorization. The disclosed deviations
  (payout at party key in the input-applying tx; datum key signatures replacing
  role tokens, incommensurable) are therefore grounded in real semantics, and the
  net-relation paragraph (header :167-182, weaker/stronger/incommensurable) is
  accurate to my independent trace of the contract's accounts (62M escrow in
  lender account; pass-throughs 4M+4M+54M to guarantor; 62M back to lender at
  close — matching the driver's balance trajectory quoted correctly from
  yaml:185/243/251/334/342).
- **Untranslated matter.** Driver operations, wallet funding, balance assertions,
  Withdraw operations, the role-token Mint, the escrow-refund continuation
  (yaml:159-175) and close distributions — all explicitly recorded as gaps
  (header :140-165; LIMITATIONS pascard :27-28). The Marlowe datum is declared a
  campaign stand-in ABI `[Constr 0 [guarantor, lender, borrower]]`, not the
  Marlowe datum (header :163-165). No silent simplification found.

## 2. Surface legality (blocking) — PASS

Pure route register; judged by sanction, not by route acceptance (the route accepts
it — see class 6). Form-by-form against the canonical examples (both read this
session):

- Shell = PAS-17(2) exactly: `program MarloweExampleGuaranteedCouponBond;` /
  `params Context` / `purpose spending` / consts / `type … record … end;` /
  `type … = (…);` / `begin … end.` — the CU-205 (ACCEPT) arrangement; FC05
  vault.pascard read token-for-token confirms the record-then-action-type order,
  the `case Context.Redeemer of` dispatch, bare-label branches, `end;` on
  non-final branches / bare `end` on final and on case, `require …;` guards,
  final bare `accept`, `end.` — CU-175 :198-224 matches exactly.
- `const principal: Integer = 50000000;` — typed const: PaymentKeyHash form in
  FC02:3/FC01-refund:3 and pilot CU-019; **Integer** typed const in accepted
  CU-205 (`const minAda: Integer = 1000000;`).
- `require Context.Tx.SignedBy(Datum.f);` — FC01-claim:8. `require
  Context.Tx.ValuePaidToAtLeast(Datum.f, const);` — FC05:19 form with const
  argument per accepted CU-205.
- Forbidden-construct scan on the code section (artifact :185-224) for
  `reject|if |then |else|for |while|function|procedure|uses |plutus|PosixTime|
  Option|and |or |div|mod|data variant|data record|unit |target` → **zero hits**
  (command below). No invented syntax, no cross-language leakage, no era clause
  (shell 2 carries none), no `uses`.

## 3. Idiomaticity (quality) — PASS

The body reads exactly like FC05 with the shell-2 preamble; naming per PAS-14
(PascalCase program/type, lowercase fields `guarantor/lender/borrower`, lowercase
camelCase const `finalRepayment` — camelCase lowercase-first precedent: accepted
CU-205 `orderAmount`/`minAda`); 9 `require` lines one condition each, `accept`
bare (verified by count: 1+2+2+2+2 = 9). No non-idiomatic-but-legal construct
found in the artifact code. Two companion-document observations are recorded
under OBS-2/OBS-3 below and judged below the REVISE threshold, with reasons.

## 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md (pascard sections) and
the artifact header:

- Hashes: source sha256 `4ee19fab…b05d7` verified by my own `shasum -a 256`;
  artifact sha256 verified. VERIFICATION.md's pascard record (exit 0,
  parsed-clean, first diagnostic `name: MarloweExampleGuaranteedCouponBond`)
  reproduced exactly by my own run.
- LIMITATIONS pascard's "mechanical textual checks … all executed and passing"
  claim: I independently re-ran the substance (shell-2 clause order, branch
  punctuation, 9 requires, forbidden-construct scan, header fields) — all pass.
- Semantics/Transaction citations: all three Semantics.hs ranges and both
  Transaction.hs ranges verified verbatim at the pin (see class 1). Note the
  Transaction.hs citations are file-name-abbreviated (five `Transaction.hs`
  files exist at the pin); the cited line ranges match exactly one of them
  (Safety/Transaction.hs) by content, so the abbreviation is loose but the
  citations are true.
- yaml line-citations spot-audited in full read: all load-bearing ones accurate
  (lets :31-32/:34-35; arms :38-52/:55-64/:78-87/:100-110/:124-136; pass-throughs
  :89-98/:112-121/:138-150; refund :159-175; timeouts :152/:154/:156/:158/:176;
  Mint :17-24; wallets :5-15; balance trajectory :185/:243/:251/:334/:342;
  Prepare folds :203/:303). **One erratum found** — OBS-1 below; it sits inside a
  substantively true claim and overstates nothing.
- No overstated fidelity, no missing limitation I could find (I actively looked
  for an unrecorded gap: ordering/state threading, deposit exactness, time
  fences, escrow refund, Mint, payout realization, authorization model, datum
  stand-in — every one is recorded), no fabricated verification data.

## 5. License / provenance (blocking) — PASS

Header (artifact :1-13) carries all A1 fields, each on its own unwrapped line:
unit-id, corpus-row CC-0175, source-repo, pinned commit, source-path, source-sha256
(verified), license Apache-2.0 (matches corpus row; permissive — no A8 issue),
purpose spending, base-commit (verified present in git), date 2026-09-30, lane
`w6-cu-175-pascard`, reviewer `queued` — correct for a round-1 artifact (never
through an earlier review round). Lane id is in the campaign's accepted `wN-cu-NNN-pascard`
family (w1-cu-0204, w2-cu-0205, w3-cu-0213, w4-cu-0225, w5-cu-0162 all use it;
PAS-21(2)'s `wave-…` spelling is the alternative in same-wave use — mixed
campaign convention, consistent with accepted precedent, no finding).

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate for pascard (command via
`_build/install/default/bin/pascard`, exit 0, mechanical state parsed-clean, first
diagnostic line). I reproduced it myself this session — exact command and output:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.pascard
name: MarloweExampleGuaranteedCouponBond
params: [Context]
body: [case]
EXIT=0
```

Matches the recorded data. Since the route accepts, A6's failure-reproduction
prong is vacuous; A3 was judged by sanction (class 2). a6_confirmed = true.

---

## Non-blocking observations (recorded, NOT scored in the six classes)

- **OBS-1 (citation erratum, class-4-adjacent but not a honesty break).** Header
  :70-72 says the datum fields follow contract appearance order "(first mention
  GuarantorRoleToken yaml:40, then **LenderRoleToken yaml:42**, BorrowerRoleToken
  yaml:64)". yaml:42 is the `add:` leg of the guarantor's deposit amount; the
  first LenderRoleToken mention is **yaml:52** (`into_account: role_token:
  LenderRoleToken`). The substantive claim (appearance order guarantor < lender <
  borrower, i.e. :40 < :52 < :64, and hence the datum field order) is true under
  the corrected pointer, and nothing about the policy or its strength is
  overstated. I do not score a wrong line pointer inside a true claim as an
  overstated-fidelity/missing-limitation/fake-data finding; recorded for a future
  touch to correct if the unit is ever revised.
- **OBS-2 (documentation placement).** LIMITATIONS.md's pascard section states
  every leg's direction (fail-open fences, fail-open deposit legs, at-least
  widening, incommensurable authorization) but does not carry a consolidated
  PAS-19 net-relation sentence; that sentence lives in the artifact header
  (:167-182, tagged PAS-19, "neither weaker nor stronger in general" with the
  weaker/stronger/incommensurable breakdown). PAS-19's DON'T ("leave a leg's
  direction implicit") is not violated — no direction is implicit — and both
  accepted precedents I checked put a one-line net-relation statement inside
  LIMITATIONS (CU-139: "Net acceptance relation (PAS-19): artifact is strictly
  weaker…"; CU-205: "net acceptance relation strictly weaker (stated in header,
  PAS-19)"). Judgment: substance fully present in the pinned artifact header;
  scored as a convention note for the controller (one cross-reference line could
  be copied into LIMITATIONS.md), not as a class-3 REVISE on an otherwise
  canonical artifact.
- **OBS-3 (precedent provenance inside the header).** Several framing citations
  point at same-wave W6 siblings (CU-169/170/171/172/174) that are under review
  in this same round — not accepted precedent. I therefore independently
  re-grounded every load-bearing convention on accepted prior-wave precedent:
  fail-open-in-time upper-bound fences → CU-139 pascard (W2-r1 ACCEPT); typed
  Integer consts, shell 2 with `purpose`, const-argument `ValuePaidToAtLeast`,
  and dropping consts whose only use is a dropped leg → CU-205 pascard (W2-r2
  ACCEPT). No convention unique to an unaccepted sibling was found. No action.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `707ed9aa…ac559c73` (matches ask pin); on
   the corpus source yaml → `4ee19fab…eb3b05d7` (matches ask pin).
2. Full read of the corpus source
   `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml`
   (342 content lines).
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0, first
   diagnostic `name: MarloweExampleGuaranteedCouponBond` (output above).
4. Read Semantics.hs :590-704 at the pin; verified :599-616, :620-630, :683-694.
5. Located and read `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs`
   :143-180; verified :145-156 and :167-175 claims; ruled out the other four
   `Transaction.hs` files at the pin (import list / CLI record / OTel rendering).
6. Forbidden-construct grep over artifact :185-224 (pattern list in class 2) →
   zero hits; arm/require/accept census by read (5/9/5); PAS-06 punctuation check.
7. yaml census: `grep -c "case:"` → 5; `grep -c "choose\|notify\|Case:"` → 0.
8. Read FC05 `vault.pascard` and FC01 `claim.pascard` (form match, token level);
   read accepted precedents CU-139 pascard (W2-r1 ACCEPT per
   `reviews/w2-r1/CU-139-…-pascard/REVIEW.md` header) and CU-205 pascard (W2-r2
   ACCEPT per `reviews/w2-r2/CU-205-…-pascard/REVIEW.md` header), including
   their LIMITATIONS net-relation lines.
9. Lane-id survey across all pascard artifacts (both `wN-cu-NNN-pascard` and
   `wave-cu-0NNN-pascard` families in prior-wave artifacts).
10. `git cat-file -t 2c2700dcc…` → commit; `git log --oneline -1` → "review(stage0):
    accept finite R4 exit correction".
11. Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/
    PHASE8-DESIGN-ACTIONS.html`) grepped for register/shell statements — no
    occurrences; no contradiction with the two-register law, which lives in the
    style guide.

## What I did NOT check

- No dune/make (forbidden by the ask); I used the ask's exact prebuilt binary path.
- W6 sibling artifacts (CU-169/170/171/172/174 pascard) were not reviewed beyond
  their header lane/reviewer lines — same-wave cells, each has its own reviewer.
- The cabol/adabasic/karda/cardalog sections of SOURCE.md/LIMITATIONS.md/
  VERIFICATION.md were not audited (other reviewers' cells); I used only the
  shared subject-selection story for cross-language consistency of PAS-20.
- The Marlowe Isabelle semantics and the runtime's payout machinery beyond the
  cited Core V1 / Safety-Transaction anchors were not re-derived.
- Corpus code (the scenario driver) was not executed — forbidden.
- Campaign ledgers were not locatable non-empty in the campaign tree
  (`review-log.jsonl`/`coverage.jsonl` at the campaign root are 0 lines); accepted
  status of precedents was therefore established from the review dossiers'
  verdict headers instead. Reported as-is, not guessed.
- The driver's intermediate wallet-funding arithmetic (mint minLovelace
  distribution, Initialize fees) was not re-simulated; only the balance
  trajectory values quoted in the header were checked against the yaml. These are
  not policy-bearing for the translated contract.

## Coverage suggestion (controller, A11)

`accepted` — parse clean, route accepts, all six classes pass.
