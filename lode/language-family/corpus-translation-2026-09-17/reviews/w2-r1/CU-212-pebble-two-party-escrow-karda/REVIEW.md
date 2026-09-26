# Senior review (W2 round 1) — CU-212-pebble-two-party-escrow × karda

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking class-5
(license/provenance) finding: the header lane id `/ lane: w2-cu-0212-karda`
(artifact :11) does not match the campaign ledger lane `w2-cu-212-karda`
(`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-212 karda row), which
KRD-19(2) requires it to match (`sections/karda.md:326-328`). The exact
one-line correction is in §5/F-1. **Zero findings in classes 1 (fidelity), 2
(surface legality), 3 (idiomaticity), 4 (honesty), 6 (parse evidence).** The
route rejection is the sanctioned pre-lock baseline: I reproduced it
byte-identical (§6, check C3), the locked fixture itself rejects identically
(check C4), and every locked form the artifact uses is authority-sanctioned
(§2) — so once the header line is corrected, this artifact stands as
**accepted-pending-route** per rubric §5.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.karda` — 143 lines, sha256 `b69eb6a9750fe6af5db05ec8d2c21cf2e257f0b6463c7272726ca7439f927817` = the hash the ask names (my `shasum -a 256`, check C1). Landed in commit `908fdbacc` (W2 authoring, 2026-09-26); `git status --porcelain` on the unit directory is empty (check C5) — unmodified by me.
- **Corpus source of record (read in full, 96 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble` — sha256 `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` = the expected value in the ask, in artifact header :6 and in `SOURCE.md:9` (check C2). Read and hashed only; **no corpus code executed**.
- **Corroboration read (companion of the source of record, not itself the source):** `…/examples/two-party-escrow/offchain/escrow.ts` (175 lines, read in full) — the pinned off-chain driver whose header comment (:4-18) pins the parameter application order, datum shape, and redeemer ABI the artifact's mapping comments cite; and `…/HarmonicLabs/pebble/9f1ee2edb7d8/LICENSE` (Apache-2.0 text, head verified).
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines; karda section :35-39), `LIMITATIONS.md` (74 lines; karda section :48-61), `VERIFICATION.md` (43 lines; karda section :30-35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, read in full); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines; sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check C11); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check C11; regions :185-200, :220-240, :360-450, :860-990, :1200-1220, :1265-1290 read this session); `REVIEW-RUBRIC.md` read in full; canonical example `examples/family/contracts/FC01-vesting/karda/claim.karda` read in full (pre-lock layer reference, KRD-01/KRD-02 calibration). Precedent artifacts/records read: `CU-138-…/CU-138-plutus-apps-use-case-escrow.karda` (:1-60 and redeemer-rule comments :63-92) and its `LIMITATIONS.md`; `CU-018-…/CU-018-cardano-foundation-template-escrow-scalu.karda` (:30-70 region) and its `LIMITATIONS.md`; `CU-211-pebble-linear-vesting/LIMITATIONS.md`.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**. Review provider per the user's 2026-09-24 third substitution (CLAUDE.md). **W2 review round 1** (campaign plan T-21). Reviewer is not the author (plan I-6, L-5).
- **Date:** the ask pins reviewer date **2026-09-22**; the host clock reads **2026-09-26** and every check in this dossier was executed 2026-09-26. I record both rather than misstate when the checks ran; the 2026-09-22 label appears to be a template carry-over from the W1 review round.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — given by the ask, = artifact header :9 = `SOURCE.md:11` = `VERIFICATION.md:4`; resolves in this repo (`git show -s` → 2026-09-18, "review(stage0): accept finite R4 exit correction", check C5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §4 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-212-pebble-two-party-escrow-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged — ledgers were **read only**. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is (§6 note). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source (`index.pebble`, 96 lines) is a **single-purpose spending** contract:
`contract TwoPartyEscrow` (:31) with three parameters (`param buyer/seller/price`,
:33-35), one state `Escrow { deadline: int }` (:37-38) carrying three `spend`
endpoints — `accept` (:41-70), `refund` (:73-82), `settle` (:85-89) — plus a
bare contract-level `spend recover() {}` fallback (:95). No minting or other
purpose exists, so no purpose-gap recording is owed; the artifact's entry is
built with `PlutusV3.spendingValidator[…]` (artifact :137-140), whose call site
states the Spending purpose (KRD-03; authority :899-901). **Purpose never
swapped (A9).**

**Traceability table** — every policy-bearing source element → artifact or
record (all source/driver citations re-verified against my full reads):

| Source element | Where it lands | Verified |
|---|---|---|
| `param buyer/seller/price` (:33-35), applied as plain UPLC constants in declaration order (driver `escrow.ts:6-8`, `:37-38`) | datum relocation: header :87-97, `LIMITATIONS.md:57`; `EscrowDatumV1` record `deadline, buyer, seller, price` — deadline kept at position 0, params appended in source param order (header :88-90); disclosed as an instance/trust-model change against the source's address-as-proof model (:17-19) | ✓ KRD-19(3) default relocation (`sections/karda.md:328-337`); no identity-literal spelling exists to do otherwise (KRD-12, authority :190-192, :1280-1281) |
| `state Escrow { deadline }` = `Constr 0 [deadline]` (:37-38; driver :10, :42-43) | datum field 0 of `EscrowDatumV1` (header :27-28, :107-117); **read by no stated leg — disclosed** (header :96-97, `LIMITATIONS.md:58`) | ✓ driver :42-43 `new DataConstr(0, [new DataI(deadlineMs)])` matches exactly |
| accept: `tx.requiredSigners.includes(sellerPkh)` (:45) | **expressible but unstated** — header :47-49 ("stated alone it admits seller-signed spends the source refuses under every arm") | ✓ reasoning correct: alone it is unsound redeemer-blind (the CU-138 rule, `CU-138….karda:63-92`). See observation O-2 |
| accept: `Finite{ n: txLatest } = tx.validityInterval.to.boundary; assert txLatest <= deadline` (:49-50; driver :83-85 pins it on `invalidAfter`, "reads the UPPER bound") | **inexpressible, recorded** — header :64-66, :69-72; `LIMITATIONS.md:51` | ✓ the only documented checked validity view is the finite LOWER bound `tx[`validity;`from]` (authority :978-981); no upper-bound view is sanctioned (KRD-15(5)/(6), `sections/karda.md:220-230`) |
| accept: exactly-one-escrow-input by payment credential (:54-56) | **inexpressible, recorded** — header :73-74; `LIMITATIONS.md:52` | ✓ no input-filter/count view on the locked surface (KRD-15(5)) |
| accept: seller payment `>= price` found over outputs (:61-64) | **inexpressible, recorded** — header :74-76; `LIMITATIONS.md:53` | ✓ no output/value/lovelace view (KRD-15(5)) |
| accept: inline-datum `TxOutRef` tag == spent ref (:66-69; driver :104 pins it) | **inexpressible, recorded** — header :76-77; `LIMITATIONS.md:54` | ✓ no output-datum inspection sanctioned |
| refund: `tx.requiredSigners.includes(this.buyer)` (:76) | **expressible but unstated** — header :50-51; `LIMITATIONS.md:55` | ✓ mirror of the accept seller leg; conjoining only one signer leg would admit spends the source refuses under every arm |
| refund: `Finite{ n: txEarliest } = tx.validityInterval.from.boundary; assert txEarliest > deadline` (:80-81; driver :121-123 "strictly past the deadline") | **expressible in form but unstated** — header :52-66; `LIMITATIONS.md:55` | ✓ the raw-vs-effective open-bound tick (open `t` → `t+1` ms, authority :978-981) is recorded at header :57-64 as the CU-211 deviation class — verified at `CU-211…/LIMITATIONS.md:58`. Stating it beside both signer legs would fabricate a guard no source arm makes for settle (the CU-018 objection — verified at `CU-018…/LIMITATIONS.md:55`) |
| settle: `includes(this.buyer)` (:87); `includes(this.seller)` (:88) | **STATED** — artifact :129 `require["buyer signature required";(datum`buyer) in tx`signatories];` and :131 `require["seller signature required";(datum`seller) in tx`signatories];` | ✓ source assert order (buyer then seller) preserved, as header :125 claims |
| recover: unconditional `spend recover() {}` (:95), redeemer `Constr(0,[])` reached only when the datum does not parse as a state (driver :16-17) | **no carrier, recorded** — header :79-85; `LIMITATIONS.md:56`; artifact rejects that class where the source accepts (stronger) | ✓ required-Just datum decode is combinator-owned (authority :921, :934-937; KRD-15(3)); an unconditional accept is the unattested constant-Boolean combination (KRD-15(8), `sections/karda.md:234-237`) |
| redeemer ABI accept=0/refund=1/settle=2, recover shares 0 (driver :12-17, :45-47) | dispatch **inexpressible** — header :28-31, :37-38; `LIMITATIONS.md:50`; KRD-15(4) | ✓ adapter calls `userFunc[ctx`tx;typedDatum]` — two arguments, no redeemer (authority :922) |

**Soundness of the settle-subset judgment (the lane's main call, `LIMITATIONS.md:61`
lane note):** the artifact admits exactly {well-formed 4-field datum ∧
datum-buyer signs ∧ datum-seller signs}. The source's settle arm accepts any
both-param-signed spend carrying a well-formed state datum, "any split, any
time" (:85-89, :12-15). Every artifact-admitted tx is therefore settle-valid in
the source modulo the disclosed relocation decode (header :99-105) — nothing is
admitted that the source refuses under every arm, satisfying the CU-138
redeemer-blind soundness rule. Adding either time fence would over-reject
settle-valid txs (settle carries no fence), i.e. fabricate a guard — the CU-018
objection — so the two-signer body is the **maximal sound redeemer-blind
subset**, and KRD-17 rung (a) (`sections/karda.md:292-308`) is the highest
viable rung. The fail-closed alternative (CU-138/CU-211 posture) would have
been sound but needlessly less useful; the choice is documented and grounded.

**Net acceptance relation:** "strictly stronger" (header :99-105;
`LIMITATIONS.md:59`) — **true**: the body is a conjunction of the two signer
legs behind a required-Just typed decode, so the artifact refuses accept-valid
seller-only txs, refund-valid buyer-only txs, and all recover-class
malformed/missing-datum spends, and accepts only settle-shaped spends. The
KRD-17-required net-relation sentence is present in `LIMITATIONS.md`.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Every non-comment line of the artifact is fixture/authority-sanctioned:

| Line(s) | Form | Sanction |
|---|---|---|
| :119 | `` ` ``imports:`PlutusV3`EscrowDatumV1;`` `` `` | fixture :2; KRD-03(1), KRD-14. Module-resolution posture identical to the fixture's own: no `VestingDatumV1` or `EscrowDatumV1` module file exists anywhere in the repo (`find` for `*.q`, `*VestingDatum*`, `*EscrowDatum*` → none, check C12); the datum modules are the authority's "public implementation contract" (authority :895-896, :944-954) and the artifact discloses the integer-field-spelling gap (header :113-117; the CU-018 module-note convention, verified `CU-018…/LIMITATIONS.md:60`) |
| :126-133 | `escrowLogic:{[tx;datum] … 1b };` | fixture :3-7; LD-K3 (authority :892-903) |
| :129, :131 | `require["msg";(datum`key) in tx`signatories];` | fixture :4 shape verbatim; distinct messages (KRD-07); parenthesized bracketless symbol-key lookup left of an infix operator (authority :966-967); membership traverses the complete checked signatory list (authority :970-972; KRD-10) |
| :132 | `1b` | fixture :6; authority :938-941 (Boolean atom → V3 Unit success) |
| :137-140 | `compiledValidator:PlutusV3.spendingValidator[EscrowDatumV1.EscrowDatum; escrowLogic];` | fixture :10-13; qualified module reference per KRD-14 (authority :959-964); purpose stated at the call site (KRD-03, LD-K3) |
| :143 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture :16; KRD-05 (explicit, name-blind entry selection) |
| :1-117, :121-125, :127-128, :130, :135-136, :142 | slash comments, one `/` at line start | KRD-02; authority :983-987 (q slash-comment rules) |

No invented syntax, no dossier-only or retired forms (KRD-13), no glyph/Unicode
syntax (LC_ALL=C non-ASCII/tab scan clean — check C10), no pre-lock leakage
(KRD-01: no `plutus: v3` preamble, no percent comments, no `on Tag:` dispatch),
no embedded UPLC, no pseudo-imports, no fabricated key-hash literals (KRD-12).
Route behavior was **not** used as the legality test, per the ask and rubric §5.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS**

The artifact reads like the locked fixture: the same five-part skeleton
(provenance comment block → `imports:` → named policy lambda → combinator →
explicit export), lowerCamelCase bindings `escrowLogic`/`compiledValidator`
(KRD-11), guard-clause `require`s with distinct messages ending in `1b`
(KRD-07), and source assert order preserved (buyer :87 → :129, seller :88 →
:131). The ~118 comment lines for a 6-line policy are the campaign's recorded
mapping-documentation idiom (the accepted W1 karda artifacts carry comparable
banners); no style rule caps it. **No class-3 finding.**

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS**

Every testable claim in the artifact, `SOURCE.md`, `LIMITATIONS.md` and
`VERIFICATION.md` was audited against primary evidence:

- **H1 — hashes.** Artifact sha256 = the ask's pin (check C1); source sha256 = the ask's pin = artifact :6 = `SOURCE.md:9` (check C2).
- **H2 — source line citations.** All verified against my full read of `index.pebble`: :31 (contract), :33-35 (params), :37-39 (state), :41-70/:73-82/:85-89/:92-95 (endpoint spans), :17-19 (address-as-proof comment), :45, :49-50, :54-56, :61-64, :66-69, :76, :80-81, :87-88.
- **H3 — driver citations.** All verified against my full read of the pinned `escrow.ts`: :6-8 (params applied as plain UPLC constants in declaration order), :10 (datum `Constr(0, [deadline:I])`), :12-17 (redeemer numbering; recover shares `Constr(0,[])` reached only when the datum does not parse as a state), :42-43 (`escrowDatum`), :45-47 (redeemer constructors), :83-85 (`invalidAfter` / "reads the UPPER bound" — the doc comment spans :79-85), :121-123 ("invalidBefore must be strictly past the deadline" — the sentence sits at :121-122).
- **H4 — precedent citations.** CU-138 soundness rule (verified `CU-138….karda:63-92`: "No redeemer reaches the locked policy … redeemer-blind policy is sound only if it holds for every redeemer"); CU-018 fabrication objection (verified `CU-018…/LIMITATIONS.md:55` and `CU-018….karda:37`: "conjoining it would fabricate a both-parties guard no source arm makes"); CU-211 open-bound deviation class (verified `CU-211…/LIMITATIONS.md:58`); CU-011/CU-008 integer-spelling gap + CU-018 module note (verified `CU-018…/LIMITATIONS.md:60`).
- **H5 — rule citations.** KRD-15(3)/(4)/(5)/(6)/(8) (`sections/karda.md:213-237`), KRD-17(a) (:292-308), KRD-19(1)/(3) (:323-337) — all read; each cited rule says what the artifact claims it says.
- **H6 — net-relation claim.** "Strictly stronger" is mechanically derivable from the body (conjunction of two membership legs behind a required-Just decode) and the source arms; no overstated fidelity anywhere. The header is candid that deadline/price are decoded but unread (:96-97) and that the artifact is stronger than the source on the recover class (:84-85).
- **H7 — verification data.** `VERIFICATION.md:30-35` reproduced byte-identical by me (§6) — not fabricated.
- **H8 — purpose claim.** `SOURCE.md:38` "all four source endpoints are spend" — verified (:41, :73, :85, :95 are all `spend`).
- **H9 — sibling claim.** `LIMITATIONS.md:61` "the sibling pascard artifact likewise kept per-arm expressible legs" — consistent with the pascard section of the same file (:63-74: ValuePaidToAtLeast, StartsAfter kept).

No overstated fidelity, no missing limitation of substance, no fake
verification data. **No class-4 finding.**

## 5. Class 5 — License/provenance (blocking, A1/A8): **FINDING F-1 → REVISE**

Verified-present and correct header fields (artifact :1-12): unit-id
`CU-212-pebble-two-party-escrow` (:1); corpus-row `CC-0212` (:2 — catalogue row
confirmed: `catalogue/tables/contract_catalogue.jsonl:212`, "Pebble two-party
escrow", Escrow, Spending, HarmonicLabs/pebble, check C6); source-repo :3;
source-commit :4 (= the pinned checkout directory `9f1ee2edb7d8`);
source-path :5; source-sha256 :6 (re-verified); license `Apache-2.0` :7
(pinned checkout `LICENSE` head: "Apache License, Version 2.0, January 2004" —
check C7; no GPL/AGPL issue, A8); purpose `spending` :8; base-commit :9
(resolves, check C5); reviewer :12 `queued (a senior review is pending; you
never self-accept)` — correct for a round-1 artifact per the ask and KRD-19(1).

**F-1 (class 5, blocking) — header lane id does not match the campaign ledger.**
Artifact :11 reads `/ lane: w2-cu-0212-karda`, but the CU-212 karda row of
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` records
`"lane": "w2-cu-212-karda"` (check C8). KRD-19(2) (`sections/karda.md:326-328`):
"Lane ids are unit-based, `wave-<unit-slug>-karda`, matching coverage.jsonl."
The header carries a zero-padded unit number (`cu-0212`) that matches neither
the ledger nor the unit slug (`CU-212-pebble-two-party-escrow`).
**Exact correction for the revise lane:** change artifact :11 to
`/ lane: w2-cu-212-karda`.
*Systemic note (controller-owned, not this artifact's burden):* all four
sibling artifacts of this unit carry the same drift (`w2-cu-0212-adabasic`,
`-cabol`, `-cardalog`, `-pascard` vs ledger `w2-cu-212-<lang>`), and CU-138's
W2 karda header shows the same pattern (`w2-cu-0138-karda` vs ledger
`w2-cu-138-karda`), while W1's CU-211 header matches its ledger row
(`w1-cu-211-karda`) — a W2-wide zero-padding drift worth a controller sweep
(check C9).

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS**

`VERIFICATION.md:30-35` records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`.

**My reproduction (check C3):** from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1          (stdout empty; diagnostic on stderr)
```

Byte-identical to `VERIFICATION.md:35`. **Baseline confirmation (check C4):**
the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` also exits 1 with the
identical diagnostic — the pre-lock route rejects the locked surface itself
(the `sections/karda.md:239-252` verification note), so the artifact's
rejection is the expected baseline evidence, not a defect (rubric §5). The
CU-212 karda row of `coverage.jsonl` agrees (`parse_exit: 1`,
`parse-rejected-route-prelock`, same diagnostic, artifact sha256 = check C1's
value).

*Binary note for transparency:* `_build/install/default/bin/karda` is a symlink
to `../../../default/src/karda/karda_main.exe` (link mtime 2026-09-13 23:43,
pre-existing install). The ask forbids builds; the executable ran and its
behavior matches the recorded base-commit baseline exactly, so no
missing/stale-executable finding arises.

**A6 determination (a6_confirmed = true):** (a) every locked-surface form the
artifact uses is authority-sanctioned (§2 table); (b) the parse failure is
reproduced and logged both in `VERIFICATION.md` and here. The artifact
qualifies as **accepted-pending-route** on A6 grounds — blocked from ACCEPT
solely by F-1.

## 7. Checks run (all executed this session, 2026-09-26, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

- **C1** `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.karda` → `b69eb6a9750fe6af5db05ec8d2c21cf2e257f0b6463c7272726ca7439f927817` ✓ = ask pin.
- **C2** `shasum -a 256 …/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble` → `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` ✓ = ask pin = artifact :6 = `SOURCE.md:9`.
- **C3** `_build/install/default/bin/karda check examples/…/CU-212-pebble-two-party-escrow.karda` → exit 1, stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`, stdout empty ✓ (run twice; second run with streams split).
- **C4** `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic ✓.
- **C5** `git show -s --format='%h %ad %s' --date=short 908fdbacc 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → both resolve (2026-09-26 W2 authoring; 2026-09-18 base) ✓; `git log --format=… -- examples/…/CU-212-pebble-two-party-escrow/` → single commit `908fdbacc`; `git status --porcelain examples/…/CU-212-pebble-two-party-escrow/` → empty ✓ (read-only git only).
- **C6** `grep -n "CC-0212" …/catalogue/tables/contract_catalogue.jsonl` → row :212, "Pebble two-party escrow", Escrow, Spending, HarmonicLabs/pebble ✓.
- **C7** `head -5 …/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/LICENSE` → "Apache License Version 2.0, January 2004" ✓.
- **C8** `grep "CU-212" corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → five rows; karda row: `"lane": "w2-cu-212-karda"`, `artifact_sha256` = C1, `parse_exit: 1`, same diagnostic ✓ (ledger read only).
- **C9** header field grep across the four sibling artifacts (`date:`/`lane:`/`reviewer:`) → all carry `date: 2026-09-24`, `w2-cu-0212-<lang>`, `queued`; CU-138 karda header `w2-cu-0138-karda` vs ledger `w2-cu-138-karda`; CU-211 karda header = ledger (`w1-cu-211-karda`).
- **C10** `LC_ALL=C grep -n '[^ -~]' <artifact>` → no output (ASCII-clean, no tabs) ✓; line count 143.
- **C11** `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` ✓ = `sections/karda.md:5` claim; `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` ✓ = `sections/karda.md:8` claim.
- **C12** `find . -name "*.q"` / `find . -iname "*VestingDatum*"` / `find . -iname "*EscrowDatum*"` → no module files in the repo ✓ (datum modules are the authority's implementation-contract posture, shared by the locked fixture itself).
- **C13** precedent greps: `CU-138….karda` redeemer-rule comments (:63-92), `CU-018…/LIMITATIONS.md:55` + `.karda:37` (fabrication objection), `CU-211…/LIMITATIONS.md:58` (open-bound class), `CU-018…/LIMITATIONS.md:60` (module-note convention) ✓.

## 8. What I did NOT check

- No corpus code executed or compiled (forbidden); `index.pebble` and `escrow.ts` were read as text only. The redeemer-ABI and parameter-application claims rest on the pinned driver's own header comment (`escrow.ts:4-18`), which I verified textually; I did not compile the pebble source to UPLC to confirm.
- No `dune build` / `make` (forbidden); the pre-existing installed `karda` binary was used as-is (§6 note).
- I did not verify `EscrowDatumV1` module resolution against a real module set — no datum-module products exist in the repo at all (check C12), the same posture the locked fixture itself occupies; the artifact discloses the integer-field-spelling gap (header :113-117).
- I did not review the four sibling artifacts' bodies (separate reviews); only their header `date`/`lane`/`reviewer` lines were read (check C9, for the systemic-drift note).
- I did not run the other four languages' parse routes, and did not re-verify non-karda sections of `VERIFICATION.md` beyond reading them.
- I did not verify the unit's W2-selection membership (`waves/W2-selection.md` not read; immaterial to the six classes).
- The reviewer-date line in the ask (2026-09-22) conflicts with the host clock (2026-09-26); recorded, not resolved (see Reviewer identity).

## 9. Non-blocking observations (no artifact change required)

- **O-1 — date fields.** Header `date: 2026-09-24` (artifact :10) vs `VERIFICATION.md:3`/`coverage.jsonl` `2026-09-26`. All five siblings carry 2026-09-24 (check C9), so this reads as lane-authoring date vs controller gate date; no rule requires them to agree. Noted for the record only.
- **O-2 — LIMITATIONS naming polish (optional).** `LIMITATIONS.md:55` names refund's buyer-signature leg (:76) among the expressible-but-unstated legs but does not name accept's seller-signature leg (`index.pebble:45`); the artifact header :47-49 records it explicitly, so the leg is traceable and not silenced — no class-1/4 finding. If the revise lane touches the file anyway, mirroring the :55 bullet for `index.pebble:45` would make the record self-contained.

---

## Findings summary

| # | Class | Severity | Finding | Evidence |
|---|---|---|---|---|
| F-1 | 5 License/provenance | blocking → REVISE | Header lane id `w2-cu-0212-karda` ≠ ledger `w2-cu-212-karda`; KRD-19(2) requires matching coverage.jsonl. **Correction:** artifact :11 → `/ lane: w2-cu-212-karda` | artifact :11; `coverage.jsonl` CU-212 karda row (check C8); `sections/karda.md:326-328` |
| O-1 | 5 | non-blocking | header date 2026-09-24 vs companions/ledger 2026-09-26 (uniform across unit) | artifact :10; `VERIFICATION.md:3`; check C9 |
| O-2 | 1 | non-blocking | accept seller-signature leg (:45) not named in `LIMITATIONS.md` (recorded in artifact header :47-49) | `LIMITATIONS.md:50-55`; artifact :47-49 |
