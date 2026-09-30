# Senior review — CU-169-marlowe-example-zero-coupon-bond × pascard (W6 round 2, FINAL)

**Verdict: ACCEPT** — recorded accepted (not accepted-pending-route: the
artifact parses clean). Round 2 of 2 (plan L-5); this verdict is FINAL.

**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(verified against the locked fixture, the 12 FC00–FC07 examples, the style
guide's PAS rules, and the Phase 8 authority's PasCard actions), and there is
no parse failure to reproduce: I reproduced the clean parse myself with the
ask's exact command (exit 0, first diagnostic `name:
MarloweExampleZeroCouponBond`), matching VERIFICATION.md's record. Legality
was judged by sanction, not route acceptance, per the ask.

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction after the Kimi allowance was exhausted (CLAUDE.md);
date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1fb2b9c91c36f;
W6 review round 2 (campaign plan T-21/L-5).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.pascard`
(sha256 `d51123323ae843cf2e4c6a69670cc563a4284f024405effcab51f412f79d1ed6`,
re-hashed by me — matches the ask).

---

## Round-1 corrections verified on the current bytes

Round-1 dossier: `reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-pascard/REVIEW.md`
(verdict REVISE, findings F1 + F2, both documentation-recording).

- **F2 (net-relation sentence in LIMITATIONS.md pascard section): applied-exactly.**
  Round 1 requested a sentence of the form "Net acceptance relation (PAS-19):
  neither weaker nor stronger — strictly weaker in time and in arm sequencing
  (BorrowerRepay reachable without a preceding LenderDeposit), incommensurable
  on authorization and settlement." `LIMITATIONS.md:31` now carries exactly
  that sentence (as a bullet).
- **F1 (continuation-advance entry + header fourth axis): applied-exactly in
  substance, one typographical deviation.** `LIMITATIONS.md:28` carries the
  full requested entry — "Continuation advance (outer When -> repayment When)
  unenforceable: no datum-carried contract/state hash on this surface (umbrella
  'Marlowe state machinery' clause), so both redeemer arms are independently
  reachable — the artifact accepts a BorrowerRepay spend with no preceding
  LenderDeposit, which the source rejects (no matching case at the outer
  When); strictly weaker on this axis" — with the round-1 correction's Unicode
  arrow "→" rendered as ASCII "->". That deviation matches the file's own house
  style (the adabasic section :41 uses the same ASCII arrow), so I score it
  applied-exactly in substance; noting the glyph for the record. The header
  mirror is present: `.pascard:98-105` now enumerates arm sequencing as the
  second of four axes ("strictly weaker in arm sequencing … the When-tree
  nesting makes BorrowerRepay unreachable until a LenderDeposit input has
  fired … a BorrowerRepay spend with no preceding LenderDeposit is accepted
  here and rejected by the source, which finds no matching case at the outer
  When"), expanded beyond the requested mirror, accurately.

Both corrections landed; the code body (`.pascard:115-141`) is form-identical
to what round 1 sanctioned (the artifact hash changed from round 1's
`d94a3a8a…` to `d5112332…` solely through the header's mirrored axis; the
record's line citations shifted accordingly, e.g. the pay leg from :125/:130
to :132/:137).

---

## Afresh scoring by rubric class

### 1. Fidelity — PASS

Every policy-bearing literal, branch, operator, and state transition of the
source's on-chain content (the Initialize contract, yaml:33-83, read in full
by me) is carried in the artifact or recorded in LIMITATIONS.md:

- Lender deposit 50000000 (yaml:38) + onward pay to borrower role (yaml:44-54)
  → `Datum.loanAmount` + `Context.Tx.ValuePaidToAtLeast(Datum.borrower,
  Datum.loanAmount)` (`.pascard:121,131-132`), same-tx coupling preserved
  (deposit case and pay leg reduce in one Marlowe transaction; the artifact
  checks the payment in the spending tx).
- Repay add(50000000, 3000000) (yaml:60-61,69-70) → folded `Datum.repaymentDue`
  53000000 (`.pascard:123`) + `ValuePaidToAtLeast(Datum.lender,
  Datum.repaymentDue)` (`.pascard:137`); fold recorded (LIMITATIONS.md:25,
  PAS-15(11)). I grep-verified no arithmetic operator exists in any of the 12
  examples + fixture (grep for arithmetic in require lines exited 1 — no
  matches).
- Timeout fences 1929587625000 / 1961123625000 (yaml:80,82) → carried unread
  as `depositDeadline`/`repaymentDeadline` (`.pascard:124-125`); the dropped
  upper-bound guard recorded (LIMITATIONS.md:23; header :72-78). I verified
  the grounding at the pin myself: `Semantics.hs:620-630` — `endTime <
  timeout` → NotReduced (arm applicable), `timeout <= startTime` →
  continuation, else ambiguity error — an upper-bound requirement; and I
  grep-inventoried the complete sanctioned Validity predicate set over the 12
  examples + fixture (`StartsAfter` ×1, `StartsAtOrAfter` ×5 — both
  lower-bound): no upper-bound predicate exists, so no time guard is
  spellable. Rendering `StartsAtOrAfter`/`StartsAfter` would invert the fence
  direction — correctly not rendered.
- Role-party authorization (source: deposit from party holding
  LenderRoleToken/BorrowerRoleToken) → datum-key `SignedBy` substitution,
  disclosed as incommensurable (LIMITATIONS.md:22; header :58-66). Grounding
  verified at the pin: `Safety/Transaction.hs:167-175` — `findRole`
  (:167-170) collects one role name per role-party input, `roles = fmap (flip
  (P.singleton rolesCurrency) 1) …` (:171) mints one token per input.
- Exact EQUAL deposit match + exact balance-capped pay → at-least widening
  recorded (LIMITATIONS.md:24; header :66-70). Verified at the pin:
  `Semantics.hs:684-685` — `applyAction … (IDeposit … amount) (Deposit … val)
  = if … && amount == evalValue env state val` (EQUAL, not at-least);
  `Semantics.hs:600-612` — `paidAmount = min balance amountToPay`,
  `ReducePartialPay` (exact, balance-capped).
- Settlement incommensurability (direct at-least pubkey payment vs
  role-payout output) recorded (header :110-112). Grounding verified:
  `Transaction.hs:147-156` — role payments settle at `payoutAddress` carrying
  the `(rolesCurrency, role)` datum.
- Continuation advance / arm sequencing — the round-1 gap — now recorded
  (LIMITATIONS.md:28; header :98-105).
- Net acceptance relation — the round-1 gap — now recorded (LIMITATIONS.md:31;
  header :94-112). The four-axis enumeration (weaker in time, weaker in arm
  sequencing, incommensurable on authorization, incommensurable on
  settlement) is accurate against my own reading of the source and the pinned
  semantics.
- Role-token Mint (yaml:19-25) unmapped — recorded with the one-program-per-
  file justification (LIMITATIONS.md:29; I verified the CU-092 precedent
  exists: `CU-092…/LIMITATIONS.md:21` "a second purpose would be a second
  program (PAS-01, CU-050 precedent)"); driver/Withdraw/CheckBalance
  off-chain machinery dropped and disclosed (header :19-35; LIMITATIONS.md:29).
- `close` continuations (yaml:81,83) — the timeout_continuation close
  consequences recorded unenforceable (LIMITATIONS.md:23, header :77-78).
- PAS-20 subject selection: the Initialize contract is the yaml's only
  on-chain content (verified from my full read), and the choice is consistent
  with all four sibling sections in the same LIMITATIONS.md.
- Redeemer stand-in: the source has no redeemer enum (Marlowe inputs are
  IDeposit records); the two-arm enum in when-tree arm order is disclosed in
  the header (:54-57) — no source ABI exists to preserve, so PAS-18 is
  satisfied by construction; no IChoice/INotify arm exists in the source to
  keep (verified: the yaml contract contains only two `deposits` cases).

No unrecorded policy-bearing element remains; no silent simplification; the
purpose (spending) is never swapped.

### 2. Surface legality — PASS

Every form traces to a sanctioned source, re-verified by direct comparison
this session:

| Artifact form | Sanction |
|---|---|
| `(** … *)` provenance header | PAS-02; FC05:1-3, FC06:1-4 |
| `program MarloweExampleZeroCouponBond;` | PAS-01/14; name = unit slug in PascalCase |
| `params Context` / `purpose spending` / type decls / `begin … end.` | PAS-17 shell 2 — clause order verified identical to accepted CU-112 (`CU-112…pascard:45-52`) |
| multi-line `type … record … end;`, PaymentKeyHash/Integer fields | PAS-04; FC01:3-6, FC05:7-12 |
| `type ZeroCouponBondAction = (LenderDeposit, BorrowerRepay);` | PAS-04; FC05:13, FC06:14 |
| `case Context.Redeemer of` bare labels; `end;` / bare `end` / bare `end` / `end.` | PAS-06; FC05:15-27 — exact |
| `Context.Tx.SignedBy(Datum.lender)` | PAS-08; FC01:8, FC05:17 |
| `Context.Tx.ValuePaidToAtLeast(Datum.borrower, Datum.loanAmount)` | PAS-12; FC05:19 |
| final bare `accept` per branch | PAS-07; FC05:20,24 |

The complete sanctioned predicate inventory over the 12 examples + fixture
(grep, this session): `SignedBy, ValuePaidToAtLeast, StartsAfter,
StartsAtOrAfter, AuthoritySpent, MintsExactlyOne, Redeemer.Message,
Redeemer.Sha256, CountUnique, Signatories (FC03)`. The artifact uses only
`SignedBy` + `ValuePaidToAtLeast`. No invented syntax, no cross-language
leakage, no era clause (shell 2 carries none by design), no `uses`, no
`otherwise`, no compound conditions, no `reject`, no loops, no arithmetic.
Phase 8 authority PasCard actions (LD-P2 one type section / declarations
never select a route, LD-P3 typed PaymentKeyHash constructors, LD-P4
subranges) reviewed: the artifact uses none of the supplemental forms and
contradicts nothing. A clean parse is consistent with route-register forms;
legality was judged by sanction per the ask.

### 3. Idiomaticity — PASS (no findings)

Reads exactly like the FC05 vault idiom (datum record + action enum + case
dispatch with SignedBy + ValuePaidToAtLeast) in the CU-112 shell-2
arrangement. Compound camelCase fields (loanAmount, interestAmount,
repaymentDue, depositDeadline, repaymentDeadline) match the accepted campaign
convention — grep-verified this session in accepted artifacts CU-041, CU-132,
CU-183, CU-208, CU-210. No non-idiomatic-but-legal constructs found; nothing
to rewrite.

### 4. Honesty — PASS (no REJECT-class finding)

Every testable claim audited against reality:

- VERIFICATION.md pascard entry (exit 0, parsed-clean, first diagnostic
  `name: MarloweExampleZeroCouponBond`) reproduced exactly by me with the
  ask's command — the data is real, not fabricated.
- All five pinned-semantics citations in the header re-verified by me at the
  pin this session (Semantics.hs:600-612, 620-630, 684-697;
  Transaction.hs:147-156, 167-175 — line-accurate for what each claims).
- LIMITATIONS pascard inventory claims confirmed by my own greps: no
  upper-bound Validity predicate (only StartsAfter/StartsAtOrAfter exist);
  no arithmetic operator (grep exit 1); evidenced field types
  PaymentKeyHash/Integer only.
- Precedent references verified to exist and say what is claimed: CU-139
  LIMITATIONS:62 (net-relation sentence precedent), CU-092 LIMITATIONS:21
  (one-program-per-file), CU-112:45-52 (shell 2 with datum record).
- SOURCE.md pascard "Purpose (header)" is a controller paraphrase, not a
  verbatim quote — unit-wide convention, substantively accurate against the
  artifact. Not a finding.
- Both round-1 recording gaps are genuinely closed on the current bytes (see
  corrections section) — the revision did not introduce overstatement
  elsewhere.

### 5. License/provenance — PASS

Header (`.pascard:1-13`) carries every required field, each verified: unit-id,
corpus-row CC-0169, repo marlowe-lang/marlowe-cardano, pin
99f432d8ef9dbd1b52b7fa089254de15913b490f, path, source-sha256 f8056448…a7d6a
(re-hashed by me — match), license Apache-2.0 (matches the corpus row),
purpose spending, base-commit 2c2700dd… (matches the campaign base), date
2026-09-30, lane `w6-cu-169-pascard` (wave-prefix convention, PAS-21(2)),
reviewer `queued` — correct for a not-yet-accepted artifact per PAS-21(1);
the controller fills it after ACCEPT. SOURCE.md carries the same row data
(CC-0169, pin, path, sha256, license, base commit, date). Apache-2.0 — no
license-hygiene issue.

### 6. Parse evidence — PASS

VERIFICATION.md records the mechanical gate for pascard: command
`dune exec pascard -- parse <artifact>` (executed via
`_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean,
diagnostic `name: MarloweExampleZeroCouponBond`. I reproduced it with the
ask's exact command from the repo root:
`_build/install/default/bin/pascard parse <artifact>` → stdout
`name: MarloweExampleZeroCouponBond / params: [Context] / body: [case]`,
EXIT=0 — matches the record. No failure to log; A6 satisfied (sanction +
reproduced gate).

---

## Findings

None. Both round-1 corrections landed (F2 exactly; F1 exactly in substance
with a house-style ASCII arrow); no new defect was introduced by the
revision; the afresh pass over all six classes is clean.

## Checks run (all executed 2026-09-30 from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `d51123323ae843cf2e4c6a69670cc563a4284f024405effcab51f412f79d1ed6` (matches ask); on the corpus yaml → `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` (matches row of record).
2. `_build/install/default/bin/pascard parse <artifact>` → `name: MarloweExampleZeroCouponBond`, `params: [Context]`, `body: [case]`; EXIT=0 — reproduces VERIFICATION.md exactly.
3. Read in full: the corpus yaml (216 lines), the round-1 REVIEW.md, the artifact, LIMITATIONS.md, SOURCE.md, VERIFICATION.md, the rubric, the pascard style guide, the locked fixture, FC01-claim, FC05-vault, FC06-port, FC07-port.
4. Read at the pin: `Semantics.hs:595-635` (When fence :620-630; Pay :599-616), `Semantics.hs:660-700` (applyAction EQUAL deposit match :684-685), `Safety/Transaction.hs:140-180` (payout address + (rolesCurrency, role) datum :147-156; findRole/one-token-per-role-input :167-175) — all five header citations line-accurate.
5. `grep -n` over the yaml verifying every header line citation (19-25 Mint, 33 source, 34-43 lender case, 44-54 onward pay, 60-61 and 69-70 add/and, 67-79 repay pay, 80-83 timeouts) — all exact.
6. Predicate inventory grep over all 12 FC examples + fixture (`SignedBy` 11, `ValuePaidToAtLeast` 2, `StartsAtOrAfter` 5, `StartsAfter` 1, `AuthoritySpent`/`MintsExactlyOne`/`Message`/`Sha256`/`CountUnique`/`Signatories` 1 each) — artifact uses only sanctioned forms; no upper-bound validity predicate exists.
7. Arithmetic-operator grep over the 12 examples + fixture → no matches (exit 1) — confirms the fold record (PAS-15(11)).
8. Precedent verification: CU-112 shell-2 clause order (grep), CU-139 LIMITATIONS:16/36/51/62 net-relation sentences, CU-092 LIMITATIONS:21 one-program-per-file, camelCase convention across CU-041/132/183/208/210.
9. Phase 8 authority PasCard actions (LD-P2/P3/P4) extracted and reviewed — no supplemental form used or needed.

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
- `dune exec pascard -- parse` itself was not run; I ran the underlying
  binary `_build/install/default/bin/pascard parse` directly — the same
  executable VERIFICATION.md names, and the ask's named command.
- Marlowe semantics beyond the cited line ranges (no re-derivation of the
  ambiguity-error band, merkleization, or the close/refund value flows; the
  artifact's citations were verified at the ranges given).
- The round-1 artifact bytes are not in my possession; the claim that the
  code body is form-identical to what round 1 sanctioned rests on round-1's
  recorded form inventory (its own citations :125/:130/:116/:131) matching the
  current bytes at shifted line numbers, not on a byte diff.
