# REVIEW — CU-210-helios-escrow x pascard

**VERDICT: REVISE** — one blocking class-1 (fidelity) finding, repairable in one
documentation correction (F-1, exact text below). **a6_confirmed = true** (parse
gate reproduced clean and every form the artifact uses is authority-sanctioned;
the artifact parses on today's route *and* passes sanction, so no
accepted-pending-route caveat is needed — it is simply parsed-clean).

- Campaign: corpus-idiomatic-translation-2026-09-17, **W2 review round 1**
  (campaign plan T-21).
- Reviewer identity: model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi
  provider), fresh context, reasoning max — review provider per the user's
  2026-09-24 third substitution (CLAUDE.md). Review date **2026-09-26** (the
  ask's identity template line carried "date 2026-09-22"; the session date and
  repo state are 2026-09-26 — recorded as actually run, not as templated).
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  present: `git cat-file -t` → `commit`). Repo HEAD at review time:
  `908fdbacc` (branch `integration/corpus-idiomatic-translation-20260917`, not
  switched).
- Artifact:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.pascard`,
  sha256 `8fb6e023da518fef1f6f19fd711435123408c8214906f37da18d8fa75d782ecc` —
  **verified with `shasum -a 256`, matches the ask exactly**.
- Source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/PiotrNap/escrow-smart-contract/e037ac7ea854/src/Escrow/helios/EscrowContract.hl`
  (135 lines, read IN FULL), sha256
  `446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65` —
  **verified with `shasum -a 256`, matches the ask, the artifact header (:7),
  and SOURCE.md (:9)**. Corpus never executed (read + hash only).
- Bias control: the translator's self-report is not in the repo and was not
  requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as
  controller-assembled claims: every testable claim was independently audited
  (below) and none was credited as proof.
- Six classes: fidelity **REVISE** (F-1), surface legality PASS, idiomaticity
  PASS (one nit, O-1), honesty PASS (no class-4 finding; F-1 is an analytical
  omission, not concealment — reasoning in §4), license/provenance PASS (one
  wave-uniform date nit, O-2), parse evidence PASS (A6 confirmed, reproduced).

---

## 1. Fidelity (blocking) — REVISE (one finding, F-1)

Method: full element-by-element trace of `EscrowContract.hl` (read in full)
against the artifact and the pascard sections of LIMITATIONS.md / the artifact
header. Every source line citation in the header and LIMITATIONS was checked
against the source at the cited lines.

### 1a. Element trace — all verified accurate

| Source element (EscrowContract.hl) | Artifact treatment | Evidence (verified) |
|---|---|---|
| `spending escrow_contract` (:1) | `purpose spending` (:82); header `purpose: spending` (:9) | source :1; A9 preserved, never swapped |
| `enum Redeemer { Cancel{txId,utxoIdx}; Complete{txOutIds}; Recycle }` (:21-30) → Cancel=0, Complete=1, Recycle=2 (declaration order) | `type EscrowAction = (Cancel, Complete, Recycle);` (:93) — source order kept, PAS-18 ABI preserved; constructor payloads and the `TxOutId` struct (:16-19) dropped, recorded | artifact :93; header :19-24; LIMITATIONS pascard entry 1; PAS-15(3)/(9) cited correctly |
| `Datum` 8 fields (:5-14): beneficiaryPkh, benefactorPkh, releaseDate, cancelFee, cancelWindowStart, cancelWindowEnd, createdAt, paymentTokens | `EscrowDatum` record (:84-92) keeps fields 0-6 **in source order** as PaymentKeyHash/PaymentKeyHash/Integer×5; tail field paymentTokens (String, :13, position 7) dropped — recorded ("no String field type", PAS-15(10)); positions 0-6 intact because the drop is the tail | artifact :84-92; header :60-68; LIMITATIONS entry 2; source :5-14. paymentTokens unread by policy — verified: the identifier appears only at :13 in the whole source |
| Time fields `Time` → POSIX ms in `Integer`; no unit conversion | recorded, PAS-15(10) | header :61-63; LIMITATIONS entry 3 |
| `TREASURY_PKH = #acae15d3719c18dc69683f3b4ffe7d83df06303a30ea3ebfaca434f5` (:32) | `const treasury: PaymentKeyHash = "acae15d3719c18dc69683f3b4ffe7d83df06303a30ea3ebfaca434f5";` (:83) — **byte-identical real source value**, 56 lowercase hex (measured) | artifact :83 vs source :32; mechanical check (below) |
| `BETA_TESTER_MPH` (:35), `checkInputForBetaTesterToken` (:51-53), `tx.inputs.any(...)` (:71), fee waiver arm (:42-43) | dropped, recorded (no policy-membership predicate, no Value ops, no iteration) | header :56-57; LIMITATIONS entry 4; PAS-15(6)/(12) |
| `getServiceFeeAmnt` (:41-49) + `minServiceFeePercent=3`/`minServiceFeeLovelace=3000000` (:38-39) | dropped, recorded (no arithmetic beyond `>=`, no if/else, no functions) | header :48-51; LIMITATIONS entry 5; PAS-15(5)/(7)/(11) |
| `now = tx.time_range.start` (:70) | mapped to `Context.Validity.*` lower-bound fences | header :25-26 — **see F-1** |
| Cancel (:77-106): `cancelWindowEnd > now` (:84) outer conjunct | dropped, recorded — "no upper-bound Validity predicate is evidenced on this surface" | header :36-40; LIMITATIONS entry 7; **precedent verified**: CU-138 pascard header :33-35 and CU-139 header :26 record the identical disposition |
| Cancel: `cancelWindow.contains(now)` (:86), lower half `cancelWindowStart <= now` | kept as `require Context.Validity.StartsAtOrAfter(Datum.cancelWindowStart);` (:99) — inclusive, matching the pinned compiler: `TimeRange::new` sets closed=`true` at both ends (`__helios__bool____to_data(true)` twice) and `contains` uses `lessThanEqualsInteger` on closed bounds | artifact :99; **grounding citation verified locally**: HeliosLang/compiler `35440c890c12` `src/codegen/makeRawFuncs.js:10695-10708` (timerange__new closed-bounds construction) and `:10845-10903` (timerange__contains inclusive-on-closed). PAS-16 inclusive family correctly chosen |
| Cancel: contains **upper half** | dropped with the :84 conjunct, recorded; cancel time gate fail-open above window start | header :36-40; LIMITATIONS entry 7 — accurate |
| Cancel signer dispatch: benefactor-signed → refund+cancel-fee (:87-97); beneficiary-signed → full refund (:98-99); else `false` (:100-101) | flattened to `require SignedBy(Datum.benefactor); require SignedBy(Datum.beneficiary);` (:97-98) — fail-closed both-signatures; no-disjunction and no-reject-form recorded | artifact :97-98; header :26-31; LIMITATIONS entry 6; **idiom precedent verified**: CU-017 pascard header :11-14 ("source accepts either signature alone; with no disjunction on this surface it is translated fail-closed as both") |
| Cancel out-of-window else: `value_sent_to(benefactor) >= redeemerTxOutValue` (:103-105, i.e. pre-window refund-only accept, no signer) | refund leg dropped (recorded); pre-window cancels rejected by the kept StartsAtOrAfter fence — disclosed on the "stronger" side of the net relation | header :41-45, :70-73; LIMITATIONS entry 8; net-relation claim **verified accurate** (§1b) |
| Cancel: input lookup `tx.inputs.find(... txId/utxoIdx ...)` (:79-82), `get_lovelace`, cancel-fee computation + 2_000_000 lovelace floor (:88-97) | dropped, recorded ("no input lookup by txId/index (PAS-15(6)/(8)), no Value operations (PAS-15(12)), no arithmetic beyond >= (PAS-15(11)), no if/else (PAS-15(5))") — the "2 ada floor" = 2_000_000 lovelace at :93-94, verified | header :40-45; LIMITATIONS entries 5, 8 |
| Complete (:107-127): `tx.is_signed_by(beneficiaryPkh)` (:118) | kept: `require Context.Tx.SignedBy(Datum.beneficiary);` (:103) | artifact :103; source :118 |
| Complete: `now > datum.releaseDate` (:120) — strict | kept strict: `require Context.Validity.StartsAfter(Datum.releaseDate);` (:104) — PAS-10 strictness preservation, FC06:23 form | artifact :104; header :46-47 — **boundary corner: see F-1** |
| Complete: filter/fold input sum (:108-115), payout `value_sent_to(beneficiary) >= sum` (:122), exact treasury fee equality `value_sent_to(treasuryPkh) == serviceFee` (:125) | dropped, recorded (no input filter/fold, no computed-amount or exact-equality payment form) | header :48-51; LIMITATIONS entry 9; PAS-12/PAS-15(11)/(12) cited |
| Recycle (:128-132): `tx.is_signed_by(treasuryPkh)` (:129) | kept: `require Context.Tx.SignedBy(treasury);` (:108) with the real source PKH const | artifact :108, :83; source :129, :32 |
| Recycle: `now > datum.createdAt + oneYearTime` (:131), `oneYearTime = Duration::new(1000*60*60*24*365)` (:72) | dropped, recorded (no time arithmetic); constant **31,536,000,000 ms verified** (1000·60·60·24·365) | header :53-55; LIMITATIONS entry 10; PAS-15(11), PAS-10 |
| `.trace("1")` … `.trace("12")` (:84,:91,:94,:96,:99,:104,:118,:120,:123,:126,:129,:131) | dropped, recorded (no trace form; failed require aborts silently) — **label count verified: exactly "1".."12" in source order** (mechanical check below) | header :57-58; LIMITATIONS entry 11 |

### 1b. Net acceptance relations (PAS-19) — stated and verified accurate

The header's net-relation sentence (:70-77, restated in LIMITATIONS pascard
entry 13) was re-derived independently against the source:

- **Cancel — neither weaker nor stronger.** Verified. Stronger: single-signature
  in-window cancels the source accepts (:87-99 accept paths need only one party)
  are rejected (both signatures required); neither-signed in-window cancels
  (source rejects at :100-101 — here the artifact's rejection matches the
  source, neither stronger nor weaker) and pre-window refund-only cancels the
  source accepts via the else branch (:103-105, gated only by the refund leg
  and :84) are rejected by the kept StartsAtOrAfter fence. Weaker:
  both-signature cancels with no refund/fee legs, or at/past `cancelWindowEnd`,
  are accepted where the source requires :84 and the value legs. Both
  directions are enumerated in the header — accurate.
- **Complete — strictly weaker** (beneficiary signature + strict release-date
  bound only; payout and fee legs lost). Verified — subject to F-1's boundary
  corner, which lies inside this stated direction.
- **Recycle — strictly weaker** (treasury-signed recycle of a UTxO younger than
  one year accepted). Verified.

Posture: PAS-19 rung (a) expressible-subset faithful translation is the default
rung and was taken, with the choice recorded and the net relation stated per
PAS-19's mandatory sentence. The either/or→both flattening follows the verified
CU-017 recorded idiom. The posture call the lane uncertainty left to review
("both-signatures vs single arm") is settled: the both-signatures flattening is
the recorded campaign idiom and is honestly disclosed — accepted.

### 1c. F-1 (BLOCKING, class 1, repairable) — unrecorded raw-vs-effective validity lower-bound corner on both kept fences

**What the source does.** `now = tx.time_range.start` (:70) reads the **raw**
finite lower-bound value: in the pinned Helios compiler the artifact itself
cites, `__helios__timerange__start` (makeRawFuncs.js:10906-10911, read this
session) unwraps `enum_field_0(enum_field_0(enum_field_0(self)))` — the time
value — and **discards the open/closed flag**; `__helios__tx__time_range`
(makeRawFuncs.js:8122-8124) is raw field 7 of the TxInfo. So both kept source
fences compare the raw bound `b`: `cancelWindowStart <= b` (contains lower
half, :86) and `b > releaseDate` (:120).

**What the artifact's forms mean.** On this surface the validity view is the
**effective** finite lower bound F — closed `b` → `b`, open `b` → `b+1` ms —
per the Phase 8 authority ("ValidityStart returns the finite effective lower
bound … closed t becomes t, and open t becomes t + 1 millisecond", extracted
from PHASE8-DESIGN-ACTIONS.html) and PAS-16's pinned semantics. There is no
raw-bound accessor on this surface, so no respelling can do better; the corner
is a surface capability boundary.

**The divergence.** Exact on the closed-bound class (which is what this repo's
own off-chain emits — `validFromSlot(...)` at
tests/helios/escrow.test.ts:256-257, 382-383, 487-488, 599-600). On the
**open-bound class** both kept fences are one tick fail-open at the boundary:

- Cancel: `StartsAtOrAfter(cancelWindowStart)` ⟺ `b+1 >= cancelWindowStart`
  admits open `b == cancelWindowStart - 1`, where the source's contains lower
  half rejects (sending the tx to the :103-105 else branch). For Cancel this
  stays within the header's already-enumerated net directions (the pre-window
  handling is disclosed as reshaped), so the stated relation remains true.
- Complete: `StartsAfter(releaseDate)` ⟺ `b+1 > releaseDate` ⟺ `b >= releaseDate`
  admits open `b == releaseDate`, where the source's `now > datum.releaseDate`
  (:120) rejects. This is a weaker instance **not** covered by the header's
  "signer + release-date bound only" parenthetical, which enumerates only the
  lost payout/fee legs — the release-date fence itself is altered at the
  boundary.

(Infinite/malformed lower bounds reject on both sides — the source errors
evaluating `.start` on a `-inf` bound (fieldless constr, makeRawFuncs.js
:10906-10911 against the `-inf` tag-0 shape at :10921-10928), the surface
rejects at evaluation per Phase 8 — so no fail-closed corner exists; verified.)

**Why this is blocking.** Rubric class 1: a policy-bearing operator "altered …
without a limitations entry → REVISE/REJECT". The pascard header asserts the
mapping without the corner ("now is tx.time_range.start (source :70), this
surface's validity lower bound", :25-26), and no pascard LIMITATIONS entry
records it. The lane-uncertainty's adjacent sentence ("a different build pin
could shift the window-start reading by one millisecond", LIMITATIONS pascard,
uncertainties paragraph) attributes the one-millisecond sensitivity to the
Helios build pin — I verified the pin's mechanics are exactly as grounded
(TimeRange::new closed/closed, contains inclusive-on-closed), so that sentence
misattributes the mechanism: the real corner is pin-independent raw-vs-effective
normalization. The campaign's own standard treats one-tick boundary fidelity as
blocking-level (T-17 F-1/F-2 forced the PAS-16 helper pins over exactly this
class of issue). And within this very unit's dossier, the cabol section records
the corner explicitly ("one tick weaker exactly at an open validity lower bound
… effective b+1 ms vs raw .start b; equal on closed bounds", LIMITATIONS :29)
and the cardalog section likewise ("tx_validity_start normalization diverges by
<=1 ms from Helios raw .start on the open-lower-bound class", LIMITATIONS :48)
— the pascard cell is the outlier, and it is precisely the cell whose **live
accept paths** are gated on these fences (adabasic fail-closes all three arms,
LIMITATIONS :9; karda is redeemer-blind reject-all, :60).

Not structural, not dishonest — a one-paragraph documentation correction.

**Exact corrections for the revise lane:**

1. LIMITATIONS.md, pascard section — add an entry of the form:
   > Validity lower-bound mapping corner (PAS-16 surface semantics; Phase 8
   > ValidityStart): the source reads the raw finite lower-bound value via
   > `tx.time_range.start` (:70; `__helios__timerange__start` discards the
   > open/closed flag — pinned compiler makeRawFuncs.js:10906-10911), while
   > `Context.Validity.StartsAtOrAfter/StartsAfter` compare against the
   > effective lower bound F (closed b → b; open b → b+1 ms). Exact on the
   > closed-bound class the repo's own off-chain emits (validFromSlot,
   > tests/helios/escrow.test.ts:256-257). On the open-bound class both kept
   > fences are one tick fail-open at the boundary: Cancel admits open
   > b == cancelWindowStart − 1 (within the header's stated net directions);
   > Complete admits open b == releaseDate where the source's strict
   > `now > datum.releaseDate` (:120) rejects — a weaker instance beyond the
   > enumerated payout/fee leg losses. Both sides reject infinite/malformed
   > lower bounds, so no fail-closed corner. Cf. this unit's cabol/cardalog
   > LIMITATIONS entries.
2. Artifact header (:25-26) — amend the mapping sentence to disclose the
   corner, e.g. append: "— exact on closed bounds; one tick fail-open at the
   fence boundary on the open-bound class (raw b vs effective b+1 ms; recorded
   in LIMITATIONS)".
3. LIMITATIONS.md pascard lane-uncertainty — replace the build-pin sentence:
   the pinned-compiler grounding was verified accurate; the one-millisecond
   sensitivity is the pin-independent raw-vs-effective corner of correction 1.

## 2. Surface legality (blocking) — PASS

Every form in the artifact checked against the two sanctioned registers
(sections/pascard.md :6-16), the locked fixture
(`test/family/locked_fc01/family_vesting_claim.pascard`, sha256 `3a8ae2ce…`
re-verified — matches the style-guide pin at sections/pascard.md:10), the
FC00-FC07 examples (all 12 pascard files read), and the Phase 8 authority
(sha256 `454ed2ab…`, extracted and read):

- **File shell** (:80-82, :94, :111-112): `program HeliosEscrow;` /
  `params Context` (no semicolon, the dominant FC00/FC01-claim/FC05/FC06 form)
  / `purpose spending` (no semicolon, FC04:3/FC07:3 form) / `const` + `type`
  declarations / `begin … end.` — exactly **PAS-17 shell 2** ("params-before-
  purpose, no era clause"), the shell the header (:17-18) claims. PAS-17's DO
  citations verified real: CU-019 pascard (:37-44: `params Context` / `purpose
  spending` / `const owner: PaymentKeyHash = "000…000";`), and the header's own
  cited precedents CU-021 (`program … params Context / purpose spending /
  const secret … / type HtlcDatum record`, verified) and CU-039 (`params
  Context` / `purpose spending` / `const owner` / `type WithdrawDatum record` /
  `type VaultAction = (Withdraw, Finalize, Cancel);` + case, verified). No
  hybrid splicing; single shell throughout.
- **Case dispatch** (:95-111): `case Context.Redeemer of` with bare
  constructor labels, `begin … end` per branch, exhaustive over the declared
  enum, and the exact PAS-06 punctuation (non-final `end;`, final branch bare
  `end`, case bare `end`, program `end.`) — byte-pattern identical to
  FC05:15-26 and FC06:16-27. No `otherwise`, no equality dispatch, no
  `match`/`switch`.
- **Guards** (:97-99, :103-104, :108): `require Context.Tx.SignedBy(Datum.‹field›);`
  (FC01:8, FC05:17), `require Context.Tx.SignedBy(treasury);` against a typed
  const (FC02:6 `SignedBy(owner)`), `require Context.Validity.StartsAtOrAfter(…)`
  (FC01:9, FC05:18), `require Context.Validity.StartsAfter(…)` (FC06:23),
  final bare `accept` with no semicolon (PAS-07). One condition per line; no
  `and`/`or` (PAS-07 DON'T honoured).
- **Types** (:84-93): `type EscrowDatum record … end;` with only
  `PaymentKeyHash`/`Integer` fields (PAS-04; FC01:3-6) and
  `type EscrowAction = (Cancel, Complete, Recycle);` (FC05:13, FC06:14; a
  three-constructor enum is evidenced at CU-039's `VaultAction`, verified).
- **Typed const** (:83): `const treasury: PaymentKeyHash = "‹56 lowercase hex›";`
  — FC02:3 / FC01-refund:3 form, bare-hex literal convention per PAS-14
  (no `0x`, no bech32); consistent with the Phase 8 typed-identity design
  (LD-P3: "The constructor validates all 56 hexadecimal digits").
- **Header** (:1-78): `(** … *)` provenance block per PAS-02 carrying all A1
  fields (see §5).
- **No unsanctioned construct**: no `reject` (PAS-15(4)), no `if/else`
  (PAS-15(5)), no loops (PAS-15(6)), no functions (PAS-15(7)), no Option/lists
  (PAS-15(8)/(9)), no PosixTime/String field types (PAS-15(10)), no infix
  arithmetic/boolean operators (PAS-15(11)), no Value ops (PAS-15(12)), no
  `uses`/`plutus v3`/typed-params locked-register forms mixed in (PAS-17
  no-hybrids), no dossier-only forms (`unit`/`validator`/`data variant`).
  Mechanical foreign-token scan over the live (non-comment) lines: zero hits
  for `--`, `#`, `{`, `}`, `->`, `==`, `!=`, `&&`, `||`, `::`, `reject`,
  `if `, `else`, `for `, `while`, `txInfo`, `ctx.`, `0x` — no cross-language
  leakage (A7). No pseudo-imports, no embedded UPLC.
- Route acceptance was **not** used as the legality test (per the ask); the
  artifact parses clean (§6) and independently every form is sanctioned.

## 3. Idiomaticity (quality) — PASS (one nit, O-1)

Reads like the canonical register: the FC05 case skeleton on the PAS-17 shell-2
preamble, FC02-style typed const, PAS-07 guard discipline. Naming per PAS-14:
PascalCase program/type names (`HeliosEscrow` derived from the unit slug;
`EscrowDatum`, `EscrowAction`), lowercase typed scalar const (`treasury`, the
FC02 `owner` / FC01-refund `cust` pattern), camelCase datum fields — the CU-208
`lockUntil` precedent the header cites (:60-61) verified real (CU-208
`.pascard:58` `lockUntil: Integer;`). Carried-unread datum fields
(`cancelFee`, `cancelWindowEnd`, `createdAt`) follow the CU-139 `paying`
precedent the header cites (:66-68) — verified (CU-139 header :35, field at
:50). The strict/inclusive fence distinction is exactly the PAS-10/FC06
discipline.

- **O-1 (nit, non-blocking).** Datum fields `beneficiary`/`benefactor`
  (artifact :85-86) drop the source identifiers' `Pkh` suffix
  (`beneficiaryPkh`/`benefactorPkh`, source :6-7). Wire-irrelevant (positional
  Constr ABI; the order — the wire-bearing part — is kept exactly) and
  idiomatic (FC01's `beneficiary`), but the header phrase "keeps the source
  field order and camelCase names" (:60-61) is loose: it keeps the order and
  the camelCase *style*, not the exact identifiers. The rename is fully visible
  in the artifact, so no reader is misled; the revise lane may tighten the
  phrase in passing. Not a finding driver.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section), and the
artifact header was audited against reality:

- **All source line citations verified** (14 distinct ranges checked at the
  cited lines): :21-30 (redeemer enum), :70 (now), :87-97, :98-99, :100-101,
  :84, :91/:99/:104, :88-97, :118, :120, :108-122, :125 + :41-49 + :51-53,
  :32, :131 + :72, :35, :13 — every one accurate.
- **Compiler grounding citations verified locally** (not credited on faith):
  makeRawFuncs.js:10695-10708 and :10845-10903 say exactly what the header
  claims (closed-bounds construction; inclusive contains on closed bounds).
- **Constant values verified**: treasury hex byte-identical to source :32
  (56 hex, measured); oneYearTime arithmetic (31,536,000,000 ms) recomputed;
  "2 ada floor" = 2_000_000 lovelace at :93-94 verified; the "3-ada floor"
  (minServiceFeeLovelace 3_000_000, :39/:44-45) verified; trace labels are
  exactly "1".."12" (measured, 12 labels).
- **Net acceptance relations** independently re-derived and found accurate in
  both directions (§1b); the fail-closed flattening claim matches the code
  (two `SignedBy` requires, :97-98); the "carried unread" claim matches
  (cancelFee/cancelWindowEnd/createdAt appear only in the type declaration,
  never in a guard — verified by reading the whole artifact).
- **No overstated fidelity**: every dropped leg has a LIMITATIONS entry with a
  rule citation; LIMITATIONS exists and is substantive (A10); the lane
  uncertainty paragraph openly discloses residual doubts.
- **F-1 classified class 1, not class 4**: the open-bound corner is an
  analytical omission under a disclosed uncertainty, not concealment — the
  lane grounded and disclosed everything it relied on, the stated net relations
  are true, and the misattributed build-pin sentence is an error in an
  uncertainty note, not a fabricated claim. REJECT is not engaged.
- Verification data is genuine (§6 — reproduced byte-for-byte).

## 5. License/provenance (blocking) — PASS

- A1 header block complete (artifact :1-13): unit-id `CU-210-helios-escrow`,
  corpus-row `CC-0210`, source-repo `PiotrNap/escrow-smart-contract`,
  source-commit `e037ac7ea8543eae147bdcb7aedf35d3350062a7`, source-path
  `src/Escrow/helios/EscrowContract.hl`, source-sha256 (byte-identical to my
  own `shasum` of the corpus file), license `BSD-3-Clause`, purpose
  `spending`, base-commit `2c2700dcc…` (matches the ask; commit exists),
  date, lane, reviewer.
- **License verified against the corpus repo**, not just the row:
  `…/e037ac7ea854/LICENSE` is BSD-3-Clause — copyright Piotr Napierala 2023,
  clauses 1/2/3 all present (clause 3 "Neither the name of the copyright
  holder …" read verbatim). No GPL/AGPL; A8 hygiene clean.
- **Catalogue row verified**: `catalogue/tables/contract_catalogue.jsonl`
  CC-0210 = "Helios escrow", Canonical use case "Escrow", Script purpose
  "Spending", Primary URL github.com/PiotrNap/escrow-smart-contract —
  consistent with SOURCE.md and the ask.
- **SOURCE.md pascard claims verified**: artifact path correct; "Purpose
  (source): spending" correct (source :1); "Provenance verified by lane: yes"
  is a process claim — the underlying hashes all verify.
- **Reviewer field** (:13): `queued (a senior review is pending; you never
  self-accept)` — correct for an artifact not through any earlier review round
  (the ask's rule; PAS-21(1)); the identical string appears on W1 round-1
  artifacts (e.g. CU-039 header), so the convention is uniform.
- **Lane/date tokens**: `lane: w2-cu-0210-pascard` (:12) and `date:
  2026-09-24` (:11) match the W2 wave convention exactly — verified against
  W2 sibling CU-006 pascard (`lane: w2-cu-0006-pascard`, `date: 2026-09-24`)
  and W1 accepted artifacts (`w1-cu-0021-pascard` etc.).
- **O-2 (nit, non-blocking)**: SOURCE.md (:12) says "Translation date:
  2026-09-26" while the artifact header says `date: 2026-09-24`. The W2
  authoring commit `908fdbacc` (2026-09-26 13:48:55 +0900, "unit docs
  assembled, mechanical gates run") is the assembly/gate date; the header date
  is the lane authoring date; the pattern is wave-uniform (CU-006 identical).
  No misstatement of substance; controller may normalize at the integration
  gate.

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

- VERIFICATION.md (pascard section, :37-42) records: command `dune exec
  pascard -- parse <artifact>` (executed via `_build/install/default/bin/
  pascard`), **exit 0**, mechanical state `parsed-clean`, diagnostic
  `name: HeliosEscrow | params: [Context] | body: [case]`.
- **Reproduced myself** from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.pascard`
  → **exit 0**, output three lines:
  `name: HeliosEscrow` / `params: [Context]` / `body: [case]` — byte-identical
  to VERIFICATION.md, and the first diagnostic line is exactly the
  `name: HeliosEscrow` the ask names.
- Executable provenance: `_build/install/default/bin/pascard` →
  `../../../default/src/pascard/pascard_main.exe` (symlink dated Sep 13 23:07)
  — present and ran; no build was run (forbidden), none was needed.
- **A6 determination: a6_confirmed = true.** (a) Every form the artifact uses
  is authority-sanctioned (§2: PAS-17 shell 2, PAS-04/06/07/08/10/14 forms
  with FC01/FC02/FC05/FC06 exemplars and verified pilot-accepted DO citations);
  (b) there is no parse failure — the gate exits 0, reproduced and logged
  (VERIFICATION.md :37-42). The artifact is route-register, so the
  pending-route caveat does not apply; its cleanliness was judged by sanction,
  not by route acceptance (per the ask), and it passes both.

---

## Findings

- **F-1 (BLOCKING, class 1 fidelity, repairable)** — unrecorded raw-vs-effective
  validity lower-bound corner on the two kept fences (Cancel window-start,
  Complete release-date): one tick fail-open at the fence boundary on the
  open-lower-bound class; exact on the closed-bound class. No pascard
  LIMITATIONS entry; the lane uncertainty misattributes the one-millisecond
  sensitivity to the Helios build pin (pin mechanics verified accurate).
  Evidence and the three exact corrections are in §1c. Directions of the
  stated net relations remain true; nothing is concealed — hence REVISE, not
  REJECT.
- **O-1 (nit, class 3)** — datum field renames drop the source's `Pkh` suffix;
  header phrase "keeps the source field order and camelCase names" is loose
  about it. Wire-irrelevant; visible in the artifact. §3.
- **O-2 (nit, class 5)** — header `date: 2026-09-24` vs SOURCE.md "Translation
  date: 2026-09-26" (lane-authoring vs assembly/gate date; wave-uniform). §5.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `8fb6e023da518fef1f6f19fd711435123408c8214906f37da18d8fa75d782ecc` — matches the ask.
2. `shasum -a 256 <corpus EscrowContract.hl>` → `446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65` — matches the ask/header/SOURCE.md; file read IN FULL (135 lines).
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.pascard` → **exit 0**; output `name: HeliosEscrow` / `params: [Context]` / `body: [case]` — byte-identical to VERIFICATION.md (§6).
4. `ls -la _build/install/default/bin/pascard` → symlink to `pascard_main.exe` (Sep 13 23:07); binary present, ran; no build executed.
5. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log --format='%h %ci %s' -3 -- <artifact>` → sole commit `908fdbacc` (2026-09-26 13:48:55 +0900, W2 authoring); `git rev-parse --short HEAD` → `908fdbacc`; branch unchanged.
6. `shasum -a 256` of authorities: locked fixture pascard `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (= style-guide pin), sections/pascard.md `4f06c16d…`, REVIEW-RUBRIC.md `cf881b7a…`, PHASE8-DESIGN-ACTIONS.html `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`.
7. Read IN FULL: REVIEW-RUBRIC.md; sections/pascard.md (PAS-01..PAS-21); locked fixture `family_vesting_claim.pascard`; all 12 FC00-FC07 pascard examples; the artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; corpus `EscrowContract.hl`; corpus `LICENSE` (BSD-3-Clause, 3 clauses).
8. Pinned-compiler verification (corpus tree `repositories/HeliosLang/compiler/35440c890c12/src/codegen/makeRawFuncs.js`): `timerange__new` :10695-10708 (closed bounds both ends), `timerange__contains` :10845-10903 (inclusive on closed), `timerange__start` :10906-10911 (raw value, flag discarded), `tx__time_range` :8122-8124 (TxInfo field 7).
9. Precedent verification reads/greps: CU-021 pascard (shell 2 + header), CU-039 pascard (shell 2 + 3-constructor enum + case), CU-019 pascard (shell-2 typed-const DO), CU-017 pascard (either/or→both idiom, header :11-14; body), CU-138/CU-139 pascard (upper-bound "no Validity predicate evidenced" precedent; carried-unread `paying`), CU-208 pascard (`lockUntil` camelCase :58; Helios helper grounding pattern), CU-207 pascard (no validity fence in source — not a raw-bound precedent), W2 sibling CU-006 pascard header (date/lane convention), W1 CU-039 reviewer-field string.
10. Phase 8 authority extraction (python html-to-text): locked-register `SignedBy`/`StartsAtOrAfter` forms; LD-P3 typed-identity 56-hex validation; ValidityStart effective-lower-bound semantics ("closed t becomes t, and open t becomes t + 1 millisecond"; rejects infinite/malformed); validity interval design passages.
11. Catalogue check (python over `catalogue/tables/contract_catalogue.jsonl`): CC-0210 = Helios escrow / Escrow / Spending / PiotrNap repo URL.
12. Mechanical artifact scans (python): treasury const is 56 lowercase hex and byte-identical to source `TREASURY_PKH`; foreign-token scan over live lines → NONE; source trace labels enumerated → exactly "1".."12".
13. Off-chain bound-shape check: `grep validFromSlot` in the corpus repo's tests → tests/helios/escrow.test.ts:256-257, 382-383, 487-488, 599-600 (lucid `validFromSlot`/`validToSlot` — closed-bound usage; F-1 severity context).

## What I did NOT check

- No build/compile/make/dune of any kind (forbidden by the ask); only the
  pre-existing `_build/install/default/bin/pascard` binary was executed. No
  other language route (adabasic/cabol/cardalog/karda) was run — this review
  covers the pascard cell only. The sibling artifacts in the unit directory
  were not reviewed; their LIMITATIONS sections were read solely to audit the
  unit dossier's internal consistency for F-1.
- Corpus code was never executed (law); the corpus tree was read and hashed
  only. No upstream GitHub fetch — the local pinned corpus tree at the
  recorded commit path is the source of record and its hash matches.
- The translator's self-report: not in the repo, not requested, not
  reconstructed (bias control). SOURCE.md/LIMITATIONS.md were audited as
  claims only; "Provenance verified by lane: yes" (SOURCE.md :45) is a process
  claim I could not test beyond re-verifying the underlying hashes myself.
- Whether production wallets emit open lower bounds was not independently
  verified (the cardalog lane noted the same limit); F-1 is a fidelity-
  recording finding and does not depend on that likelihood.
- The corpus's pinned Helios compiler was used only to verify the artifact's
  own cited grounding (makeRawFuncs.js line ranges); the escrow repo pins no
  Helios version itself (the cabol lane's note that package.json/yarn.lock
  lack `@hyperionbt/helios` was not re-verified by me — not load-bearing for
  this verdict either way).
- I did not read other reviewers' W2 dossiers (independence); the w1-r1
  dossier listing was used only for the REVIEW.md/SHA256SUMS format
  convention.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were never touched; my only
  writes are this REVIEW.md and the sibling SHA256SUMS in this dossier
  directory.

## Verdict

**REVISE** — one blocking class-1 finding (F-1), repairable with the three
exact documentation corrections in §1c (one LIMITATIONS entry, one header
clause, one uncertainty-sentence replacement). Everything else stands:
surface legality clean (every form sanctioned, parse reproduced clean),
honesty clean (all audited claims verified; F-1 is omission, not concealment),
provenance clean (hashes, license, catalogue row, wave conventions all
verified). **a6_confirmed = true** — sanction-verified and parsed-clean, so no
pending-route caveat is needed once F-1 is corrected. This is the artifact's
first revise round (of at most two, plan L-5); the corrections are small,
exactly specified, and confined to documentation — no code form changes.
