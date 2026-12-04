# Senior review — CU-169-marlowe-example-zero-coupon-bond × pascard (W6 round 1)

**Verdict: REVISE** (two exact corrections, both documentation-recording; the
artifact `.pascard` itself needs no code change). Round 1 of the ≤2 revise
rounds (plan L-5).

**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(verified against the locked fixture, the 12 FC00–FC07 examples, the style
guide's PAS rules, and the Phase 8 authority), and there is no parse failure to
reproduce: the route accepts the artifact and I reproduced the clean parse
myself (exit 0). This artifact is **not** accepted-pending-route; it is a
sanctioned route-register (PAS-17 shell 2) artifact that parses clean, and its
A3 legality was judged by sanction, not by route acceptance, per the ask.

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction after the Kimi allowance was exhausted (CLAUDE.md);
date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
W6 review round 1 (campaign plan T-21).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.pascard`

---

## Verdict rationale by rubric class

### 1. Fidelity — one repairable finding (F1) → REVISE

Everything policy-bearing in the source's on-chain content (the Initialize
contract, yaml:33-83) is either carried in the artifact or recorded:

- 50000000 loan deposit and onward pay → `Datum.loanAmount` +
  `ValuePaidToAtLeast(Datum.borrower, Datum.loanAmount)` (artifact:125).
- add(50000000, 3000000) repay deposit and pay → folded `Datum.repaymentDue`
  53000000 (artifact:116) + `ValuePaidToAtLeast(Datum.lender, Datum.repaymentDue)`
  (artifact:130); the fold is recorded (PAS-15(11), no arithmetic operator is
  evidenced — I grep-verified none exists in any of the 12 examples or the
  fixture).
- 1929587625000 / 1961123625000 fences → carried unread as
  `depositDeadline`/`repaymentDeadline`; the dropped upper-bound time guard is
  recorded, and the grounding is correct: I read
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:620-630` at the pin —
  `endTime < timeout` → NotReduced (arm applicable), `timeout <= startTime` →
  continuation, else ambiguity error — an upper-bound requirement, and only
  lower-bound `Starts*` predicates are evidenced on this surface (I enumerated
  the complete sanctioned predicate inventory). Same posture as the accepted
  CU-139 notLapsed precedent.
- Role-party authorization → datum-key `SignedBy` substitution, disclosed as
  incommensurable; grounded in
  `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs:167-175`
  (findRole → one `rolesCurrency` token per role input) — verified at the pin.
- Settlement incommensurability (direct at-least pubkey payment vs exact
  balance-capped role payout) — recorded, grounded in Semantics.hs:600-616
  (`paidAmount = min balance amountToPay`, ReducePartialPay) and
  Transaction.hs:147-156 (payout address, `(rolesCurrency, role)` datum) —
  both verified at the pin.
- All yaml line citations in the header (19-25, 33, 34-43, 44-54, 60-61,
  67-70, 67-79, 80-83) verified exact by grep -n.
- Subject selection (PAS-20): the Initialize contract is the only on-chain
  content; driver/Mint/Withdraw/CheckBalance machinery dropped and disclosed;
  consistent with all four sibling languages in the unit.

**F1 (class 1, repairable) — the continuation-advance / arm-sequencing
consequence is recorded only implicitly, and the net-relation enumeration
omits the axis where the artifact is weaker on sequencing.** In the source, the
inner When (BorrowerRepay arm) is reachable only after the outer LenderDeposit
case fires; in the artifact the redeemer dispatch makes both arms independently
reachable, so a BorrowerRepay spend on the initial UTxO (signed by borrower,
paying lender ≥ 53000000) is accepted where the source rejects it (no matching
case at the outer When). The LIMITATIONS.md pascard section
(`LIMITATIONS.md:27`) records only the umbrella clause "Marlowe state machinery
(datum-carried contract/state hash, accounts, role-payout outputs,
merkleization) untranslated" — the mechanism, not the arm-reachability
consequence — and the header's net-relation paragraph (`.pascard:94-105`)
enumerates only time / authorization / settlement. Four sibling sections in
the same LIMITATIONS.md spell the continuation gap out explicitly (cabol :10
"continuation state tag is unreadable"; adabasic :39 "Continuation advance
(outer When -> repayment When; merkleized continuation): inexpressible";
cardalog :65 "continuation relock"; karda :51 "three-way arm semantics
collapse"). The pascard section alone does not. Not a silence in the REJECT
sense (the umbrella clause exists; the whole-relation verdict "neither weaker
nor stronger" remains true), but under the ask's class-1 test ("every … state
transition … recorded in LIMITATIONS.md") and PAS-19's DON'T ("leave a leg's
direction implicit") this is a repairable recording gap.

### 2. Surface legality — PASS

Every form traces to a sanctioned source (verified by direct comparison and a
complete predicate/construct inventory over the 12 examples + locked fixture):

| Artifact form | Sanction |
|---|---|
| `(** … *)` provenance header | PAS-02; FC05:1-4, FC06:1-4 |
| `program MarloweExampleZeroCouponBond;` | PAS-01/14; name = unit slug in PascalCase |
| `params Context` + `purpose spending`, no era clause | PAS-17 shell 2 (CU-019/029/041/112) |
| multi-line `type … record … end;`, PaymentKeyHash/Integer fields | PAS-04; FC01:3-6, FC05:8-13 |
| `type ZeroCouponBondAction = (LenderDeposit, BorrowerRepay);` | PAS-04; FC05:13, FC06:14 |
| `case Context.Redeemer of` with bare labels, `end;`/bare `end`/`end`/`end.` punctuation | PAS-06; FC05:15-26 — exact |
| `Context.Tx.SignedBy(Datum.lender)` | PAS-08; FC01:8 |
| `Context.Tx.ValuePaidToAtLeast(Datum.borrower, Datum.loanAmount)` | PAS-12; FC05:19 |
| final bare `accept` per branch | PAS-07 |

No invented syntax, no cross-language leakage, no era-clause hybridization
(shell 2 carries no era clause by design), no `uses`, no `otherwise`, no
compound conditions, no `reject`. Phase 8 authority (PHASE8-DESIGN-ACTIONS
PasCard actions) reviewed: the artifact uses none of the supplemental LD-P2/
P3/P4 forms and nothing in it contradicts the authority. The clean parse is
consistent with route-register forms, and legality was judged by sanction.

### 3. Idiomaticity — PASS (no findings)

Reads exactly like the FC05 vault idiom (datum record + action enum + case
dispatch with SignedBy + ValuePaidToAtLeast) in the CU-112 shell-2 arrangement.
Redeemer constructor order preserves the when-tree arm order with the PAS-18
reasoning disclosed in the header. Compound camelCase field names
(loanAmount, interestAmount, …) match the accepted campaign convention
(CU-012/017/018/027/040/041/042/063/131 all use them; PAS-14's "lowercase"
governs the initial letter, not compound form). No non-idiomatic-but-legal
constructs found.

### 4. Honesty — PASS (no REJECT-class finding)

- VERIFICATION.md pascard entry (exit 0, parsed-clean, diagnostic
  `name: MarloweExampleZeroCouponBond`) reproduced exactly by me — the data is
  real, not fabricated.
- LIMITATIONS pascard claims audited: no-role-construct claim confirmed
  against the complete surface inventory; PAS-15(10)/(11) citations correct;
  CU-139/CU-112/CU-092/CU-017/CU-005 precedent references all verified to
  exist and to say what the header claims.
- All five Marlowe-semantics/analysis citations verified at the pin (see
  checks); the header's descriptions of those lines are accurate.
- SOURCE.md pascard "Purpose (header)" is a controller paraphrase, not a
  verbatim quote — but that convention holds unit-wide (cabol/adabasic/cardalog
  entries are likewise non-verbatim; only karda quotes the literal field), and
  the paraphrase is substantively accurate. Not a finding.
- Net-acceptance relation exists and is accurate on its named axes (see F1/F2
  for the completeness gap).

### 5. License/provenance — PASS

Header (`.pascard:1-13`) carries all required fields, each verified: unit-id,
corpus-row CC-0169, repo marlowe-lang/marlowe-cardano, pin
99f432d8ef9dbd1b52b7fa089254de15913b490f, path, source-sha256 f8056448…a7d6a
(re-hashed by me — match), license Apache-2.0 (matches corpus row), purpose
spending, base-commit 2c2700dd… (matches campaign base), date 2026-09-30, lane
`w6-cu-169-pascard` (matches the w2-cu-139-pascard wave-prefix convention,
PAS-21(2)), reviewer `queued` — correct for a round-1 artifact (PAS-21(1)).
No license-hygiene issue (Apache-2.0).

### 6. Parse evidence — PASS

VERIFICATION.md records the mechanical gate; I reproduced it with the exact
command the ask names (see checks). First diagnostic line and exit code match
the record.

---

## Findings (exact corrections for the revise lane)

**F2 (class 1 / PAS-19 convention, repairable) — LIMITATIONS.md pascard section
lacks the net-acceptance-relation sentence.** PAS-19: "Every LIMITATIONS
language section must state the net acceptance relation against the source —
weaker / stronger / 'neither weaker nor stronger'". The sentence exists only
in the artifact header (`.pascard:94-105`); the LIMITATIONS.md pascard section
(lines 20-32) does not carry it, while the accepted same-language precedent
CU-139 does (`CU-139…/LIMITATIONS.md`, pascard section: "Net acceptance
relation (PAS-19): artifact is strictly weaker than the source — …").
Correction: add to LIMITATIONS.md's pascard section a sentence of the form
"Net acceptance relation (PAS-19): neither weaker nor stronger — strictly
weaker in time and in arm sequencing (BorrowerRepay reachable without a
preceding LenderDeposit), incommensurable on authorization and settlement."

**F1 (class 1, repairable) — add the explicit continuation-advance entry to
LIMITATIONS.md's pascard section** (and mirror the fourth axis in the header's
net-relation paragraph): "Continuation advance (outer When → repayment When)
unenforceable: no datum-carried contract/state hash on this surface (umbrella
'Marlowe state machinery' clause), so both redeemer arms are independently
reachable — the artifact accepts a BorrowerRepay spend with no preceding
LenderDeposit, which the source rejects (no matching case at the outer When);
strictly weaker on this axis." Evidence for the omission: LIMITATIONS.md:20-32
(no such entry), the sibling sections cited above, `.pascard:94-105`
(three-axis enumeration).

No artifact-code change is requested; both corrections are recording
completeness fixes. After they land, this artifact is ACCEPT-ready on re-review
of the amended records.

---

## Checks run (all executed 2026-09-30 from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `d94a3a8a6f33d6da43ba8eb59b70c0b12951af734b141c9233bcf53d8b1dc79f` (matches ask).
2. `shasum -a 256 <corpus zero-coupon-bond.yaml>` → `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` (matches row of record).
3. `_build/install/default/bin/pascard parse <artifact>` → stdout first line `name: MarloweExampleZeroCouponBond`, `params: [Context]`, `body: [case]`; **EXIT=0** — reproduces VERIFICATION.md exactly.
4. Read in full: the corpus yaml; Semantics.hs:595-709 (deposit EQUAL match at :684-694; When fence at :620-630; Pay exact/balance-capped at :600-616) and Safety/Transaction.hs:140-184 (one-token-per-role-input at :167-175; payout address + (rolesCurrency, role) datum at :147-156) at the pin — all five header citations accurate.
5. grep -n over the yaml verifying every line citation in the header (19-25, 33, 34-43, 44-54, 60-61, 67-70, 80-83).
6. Complete sanctioned-predicate inventory over the 12 FC examples + locked fixture (grep): `SignedBy, ValuePaidToAtLeast, StartsAfter, StartsAtOrAfter, AuthoritySpent, MintsExactlyOne, Redeemer.Message, Redeemer.Sha256, CountUnique` — artifact uses only SignedBy + ValuePaidToAtLeast; no upper-bound Validity predicate exists (confirms the dropped-fence record); no arithmetic operator exists (confirms the fold record).
7. Direct comparison of the artifact against FC00/FC01/FC05/FC06/FC07 and the locked fixture for shell, punctuation, and register.
8. Precedent verification: read CU-139 and CU-112 pascard in full; grep-verified CU-017's case dispatch and CU-092's one-program-per-file LIMITATIONS precedent; grep-verified camelCase field convention across accepted artifacts; read CU-139's LIMITATIONS pascard section (net-relation sentence present — the precedent F2 appeals to).
9. Phase 8 authority (PHASE8-DESIGN-ACTIONS.html, PasCard actions section) extracted and reviewed for surface sanction.

## What I did NOT check

- The four sibling-language artifacts (cabol/adabasic/karda/cardalog) of this
  unit and their VERIFICATION entries — out of scope for this pascard review;
  their parse gates were not reproduced by me.
- sha256 of the sibling artifacts; their internal fidelity.
- The corpus catalogue/coverage/ledger files (campaign-lock, catalogue-map,
  units, coverage, review-log, STATUS) — not read, not modified, per the hard
  laws.
- No dune build or make was run (ask forbids); the prebuilt
  `_build/install/default/bin/pascard` was present and used as-is.
- `dune exec pascard -- parse` itself was not run; I ran the underlying binary
  `_build/install/default/bin/pascard parse` directly — the same executable
  VERIFICATION.md names, and the ask's named command.
- Marlowe semantics beyond the cited line ranges (no re-derivation of the
  ambiguity-error band or merkleization machinery; the artifact's citations
  were verified at the ranges given).
