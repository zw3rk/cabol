# REVIEW — CU-138-plutus-apps-use-case-escrow x cabol (W2 round 1, campaign plan T-21)

**VERDICT: REVISE** (revise round 1 of max 2; **a6_confirmed: true**) — exactly one
blocking accuracy finding (F-1), in the controller-assembled `LIMITATIONS.md` cabol
lane-uncertainties paragraph: the clause "taken from CU-135's reviewed banner"
misdescribes a same-wave sibling's review state at authoring time. The substance it
transmits is true and was independently re-verified this session against the compiler
source. Disposition follows the twice-adjudicated campaign precedent for this exact
pattern (pilot-r1 CU-201-nft-mint-cabol F-2; w1-r1 CU-040 F-2a): an accuracy
correction carried by a REVISE, **not** a class-4 REJECT — no fidelity claim is
overstated, no limitation is missing, no verification datum is fake. The artifact
itself requires **no change**. Recommended coverage state after the correction lands:
**accepted-pending-route** (the pre-lock route rejects at the LOCK-identical boundary
line — reproduced and logged, §6 — and every form the artifact uses is
authority-sanctioned, §2).

Reviewer identity: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-22 (review metadata convention); campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Reviewer is not the author lane
(`w2-cu-0138-cabol`); no translator self-report was requested, reconstructed, or
consulted (bias control, plan §9) — the unit companions were audited as claims, never
credited as proof.

Artifact reviewed (pinned bytes, sha256
`874e3009c8684ad7ef84ce217e9a068a113f2d3e0fa845e83622054e332c7352` — verified this
session, matches the review ask's pin):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.cabol`
(347 lines).

Source of record (sha256 `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371`
— re-verified this session against the corpus checkout):
`…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs`,
read in full (382 lines).

---

## 1. Fidelity (blocking) — PASS

Every policy-bearing element of the on-chain validator (`validate`, Escrow.hs:206-215;
`meetsTarget`, :195-204) was traced to the artifact or to a recorded limitations entry.
Nothing policy-bearing is silently missing, altered, or inverted.

- **Redeemer dispatch.** `data Action = Redeem | Refund` (:175) via
  `unstableMakeIsData` (:182) → declaration order gives Redeem = Constr 0, Refund =
  Constr 1 — exactly the artifact's `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` dispatch
  (artifact :233-243) with `WHEN OTHER → REJECT BECAUSE "ESCROW ACTION NOT RECOGNISED"`
  (source: any other Constr fails the redeemer decode → error; equivalent verdict).
  Banner :35-37 states the tag mapping correctly.
- **Datum ABI.** `DatumType Escrow = PaymentPubKeyHash` (:180). The banner's claim that
  its Data encoding is bare `B <pkh>` (artifact :33-34) is **correct at the pin**, which
  I verified: `PaymentPubKeyHash` newtype-derives `PlutusTx.ToData` over `PubKeyHash`
  (plutus-apps dbafa0ff `plutus-ledger/src/Ledger/Address.hs:121-125`), and `PubKeyHash`
  newtype-derives `ToData` over `BuiltinByteString` (plutus c3077e3665ff
  `plutus-ledger-api/src/PlutusLedgerApi/V1/Crypto.hs:36-44`) → B encoding. The artifact
  types the datum as a bare `PIC X(28) USAGE PAYMENT-KEY-HASH OPTIONAL` leaf
  (artifact :221-222) — faithful; a `TAG 0` group would have asserted a Constr wrapper
  the source does not have. Missing datum rejects on the boundary in both
  (`mkUntypedValidator` decode failure; artifact :232/:246 `ELSE REJECT BECAUSE
  "SPENDING DATUM IS REQUIRED"`); the decode precedes the action dispatch on both sides.
- **Redeem fence — decision-exact, verified from first principles.** Source:
  `escrowDeadline `after` range` (:211). Pinned helper (plutus c3077e3665ff,
  `plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` — the banner's own pin, cited
  as 425-432): `after h (Interval _ t) = upperBound h > t` (:430-431) with
  `upperBound d = UpperBound (Finite d) True` (:304-305), and `Ord (UpperBound a)`
  compares **inclusive** endpoints (:261-263 via :174-180: closed u→u, open u→pred u,
  PosInf→PosInf). So accept ⟺ `Finite d > inclusiveUpper(range upper)` ⟺ effective
  upper ≤ d−1 — closed u ≤ d−1, open u ≤ d, PosInf rejects. That is verbatim the
  banner's mapping (:61-65). The artifact spells it with the CU-089 idiom:
  `CALL "tx-valid-to" RETURNING WS-VALID-TO` then `IS NOT LESS THAN WS-ESCROW-DEADLINE →
  REJECT` (:259-262). Probe semantics verified in the compiler
  (`src/cps/transform_v3_helpers.ml:2099-2117` doc comment: TX-VALID-TO yields the last
  POSIX ms the range can contain — closed u→u, strict u→u−1; PosInf errors the
  PUnConstrData navigation = runtime reject, matching "infinite upper rejects").
  Reject ⟺ effective upper ≥ d ⟺ accept ⟺ effective upper ≤ d−1. **Exact under both
  bound moods**, as claimed.
- **Refund fence — decision-exact, same derivation.** Source: `(escrowDeadline - 1)
  `before` range` (:214); `before h (Interval f _) = lowerBound h < f` (:425-426),
  `lowerBound (d−1) = LowerBound (Finite (d−1)) True` (:298-299), `Ord (LowerBound a)`
  compares inclusive endpoints (:277-280 via :226-232: closed lb→lb, open lb→succ lb).
  Accept ⟺ `Finite (d−1) < inclusiveLower(range lower)` ⟺ effective lower ≥ d — closed
  lb ≥ d, open lb ≥ d−1, NegInf rejects. Verbatim the banner's mapping (:65-69). The
  artifact's spelling `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER
  WS-ESCROW-DEADLINE` (:342-343) is the locked inclusive lower fence (LOCK:50-51;
  CBL-18); the effective-lower view (open reads lb+1) is the Phase 8 rule the compiler
  implements for the same family (transform_v3_helpers.ml:2099-2117, dir=+1). **Exact.**
- **meetsTarget / all-targets loop.** Source `all (meetsTarget tx) escrowTargets`
  (:212) → artifact `PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > WS-TARGET-COUNT`
  with per-kind dispatch (:263-266, :275-284); first failing target rejects — same net
  verdict as `all`.
  - **PaymentPubKeyTarget** (:197-198, `valuePaidTo tx pkh `geq` vl`): artifact
    `CALL "value-paid-to-pubkey" USING pkh pol name RETURNING amt` + `IS LESS THAN →
    REJECT` (:295-302). The probe is compiler-registered
    (`src/cps/transform.ml:3570`) and documented to sum `(policy,name)` over outputs
    whose PubKeyCredential matches (`transform_v3_helpers.ml:993-1012`) — the artifact's
    3-operand call matches the documented signature. Value geq against a single-asset
    target reduces to the one asset-quantity comparison, so the leg is exact under the
    disclosed single-asset narrowing; the exceed-is-allowed policy (source comment
    :187-194: change to a target address cannot poison) is preserved by the `≥`
    comparison (no equality anywhere). ✓
  - **ScriptTarget** (:199-204): singleton `scriptOutputsAt` → `count-tx-outputs-at-script
    = 1` (:313-319); `vl' `geq` vl` → `sum-output-value-at-script ≥ amt` (:320-327).
    Both probes are compiler-registered with the exact documented arities
    (`transform.ml:3575,3582`; `transform_v3_helpers.ml:2810-2811`). The datum-hash
    equality leg (`dataValue' == OutputDatumHash dataValue`, :202) is **genuinely
    inexpressible**: I audited the full V3 probe registry (`transform.ml:3568-3596`) —
    no probe returns an output's datum hash (`read-output-datum-field-*` read inline
    datum fields, not hashes). The arm therefore fails closed with a keyed
    `REJECT BECAUSE "TARGET DATUM-HASH EQUALITY NOT EXPRESSIBLE"` (:328-329) **after**
    the expressible prefix — CBL-28(b), disclosed in the banner (:109-118),
    LIMITATIONS (:22), and the net-acceptance statement (:120-132): strictly stronger
    than the source exactly where a script target is present, neither weaker nor
    stronger otherwise. That statement is logically correct given the keyed reject.
- **Refund signature.** `txSignedBy tx (unPaymentPubKeyHash contributor)` (:215) →
  `VALIDATE SIGNATURE OF ESCROW-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:344-345) —
  the datum IS the contributor key; signatories-membership check; exact.
- **Parameters.** `typedValidator` is per-instance parameterized
  (`mkTypedValidatorParam`, :217-222); the source fixes no concrete EscrowParams value
  anywhere (params are function arguments — I read the whole file). The artifact
  relocates deadline + targets to WORKING-STORAGE deployment placeholders with
  `VALUE 0`/`VALUE SPACES` (:163-186) — CBL-30(3), no fabricated literals — and
  discloses the instance/trust-model change (banner :76-107; LIMITATIONS :25). The
  as-shipped behavior claims are **arithmetically accurate**: deadline 0 →
  `WS-VALID-TO IS NOT LESS THAN 0` rejects every real transaction (validity upper ≥
  0); count 0 → vacuous scan; refund admits any range with effective lower ≥ 0 subject
  to the contributor signature (source zero-deadline reading: `(0−1) `before` range`
  ⟺ effective lower ≥ 0 — identical). The capacity-4 table narrowing and the
  fail-closed kind-0 slot (:281-282) are disclosed (banner :84-91; LIMITATIONS :23).
- **Off-chain scope.** Endpoint schema (:81-84), escrowContract (:224-236), payEp/pay
  (:240-270), redeemEp/redeem (:276-315), refundEp/refund (:322-353), payRedeemRefund
  (:358-378), targetTotal (:157-158), mkTx (:167-173), covIdx (:380-381) are
  wallet-client/tooling code — untranslated and disclosed (banner :150-154;
  LIMITATIONS :28). No on-chain policy lives in them.
- **Purpose.** Spending preserved (A9): banner `* purpose: spending` (:8) + `TAG 1`
  SPENDING-INFO (:213) per CBL-04's locked-surface rule; no `SCRIPT-PURPOSE.` emitted
  (correct — CBL-04/LD-C3 forbids it with tagged linkage).
- **Banner line citations audited** against the pinned source: :143-153 (EscrowParams),
  :175/:179/:180/:182 (Action/ValidatorTypes), :185-204 (meetsTarget), :198, :199-204,
  :202 ("dataValue" trace — banner paraphrases "data-Value", non-policy comment text),
  :203 ("value"), :206-215 (validate), :210-212, :213-215, :217-222
  (mkTypedValidatorParam), :187-194 (poisoning comment). All accurate.

**Findings: none.**

## 2. Surface legality (blocking) — PASS

Every form the artifact uses is sanctioned by the locked fixture (LOCK), the
parse-verified FC set, the style guide, the Phase-8-era compiler registry, or the
implemented grammar (`src/parser/parser.mly`). No invented syntax; no cross-language
leakage; no pseudo-imports or embedded UPLC (A7).

- **Locked LINKAGE/procedure forms** — all LOCK-verbatim or LOCK-sanctioned:
  `USAGE DATA TAG 0/1` groups (:190-191, :213-214; LOCK:10-11,34-35), `FILLER USAGE
  DATA.` with `*>` tails (:192-197, :203-209; LOCK:12-18,23-29), `USAGE
  POSIX-TIME-RANGE` (:199; LOCK:19), `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`
  (:200-202; LOCK:20-22), `PIC X(32) USAGE BYTE-STRING` + `USAGE INTEGER` (:215-216;
  LOCK:36-37), `PROCEDURE DIVISION USING SCRIPT-CONTEXT` (:224; LOCK:45), `IS NOT
  OMITTED` guard (:232; LOCK:47), `VALIDATE SIGNATURE OF … USING TX-INFO OF
  SCRIPT-CONTEXT` (:344-345; LOCK:48-49), `VALIDATE TIME-RANGE OF TX-INFO OF
  SCRIPT-CONTEXT IS AT OR AFTER …` (:342-343; LOCK:50-51), `OPTIONAL` (:221-222;
  LOCK:40). TxInfo field order (16 fields, valid range 8th, signatories 9th) matches
  LOCK:12-29 exactly. ✓
- **EVALUATE MATCHING / WHEN CONSTR n ()** (:233-243): FC05:68-88 sanctions the verb;
  the **empty bind list** is grammar-legal in the implemented parser
  (`parser.mly:1638-1646`, `separated_list(COMMA_DELIM, constr_bind)`) and attested in
  accepted artifacts (pilot-r2-accepted CU-017 `WHEN CONSTR 1 ()`/`2 ()`; w1-accepted
  CU-021/CU-022/CU-031/CU-037; CU-005 r1-accepted). `WHEN OTHER` + `REJECT BECAUSE`
  (FC05:85-87). ✓
- **CALL probe spellings** — all four are LD-C4-documented builtins, registered in the
  compiler: `tx-valid-to` (:259; `transform.ml:3572`), `value-paid-to-pubkey` (:295;
  :3570), `count-tx-outputs-at-script` (:313; :3575), `sum-output-value-at-script`
  (:320; :3582). Campaign precedent: `tx-valid-to` in w1-r2-ACCEPTED CU-089 (:164) and
  CU-040; `value-paid-to-pubkey` in w1-r2-ACCEPTED CU-040 (9 uses). The two
  output-census probes' first campaign use is in same-wave siblings, but their sanction
  rests on the compiler registry (LD-C4 "documented builtin spellings"), not on
  campaign precedence. ✓
- **Subscripted references** `WS-TGT-KIND (WS-IDX)` etc. inside IF conditions and CALL
  USING operand lists (:275-300, :313-325): subscripts are full `operand`s in the
  implemented grammar (`parser.mly:2171` `OpArrayAccess`; `call_using_clause` =
  `nonempty_list(operand)` at :2059); FC03:54 attests a subscript in an IF condition.
  The space before `(` is token-level cosmetic (the lexer emits IDENTIFIER LPAREN
  IDENTIFIER RPAREN either way). ✓
- **`PERFORM CHECK-TARGET` inside `PERFORM VARYING … END-PERFORM`** (:263-266): the
  implemented grammar's loop body is `nonempty_list(statement)` and `PERFORM
  <paragraph>` is a `statement` (`parser.mly:1681-1693`); CBL-16 sanctions
  "PERFORM paragraph for sub-checks". ✓
- **WS-level `OCCURS 4 TIMES` tables with `VALUE 0`/`VALUE SPACES`** (:169-180): the
  grammar floor's `data-description-entry` admits `occurs-clause` + `value-clause` at
  any level (Formal Grammar §4); `VALUE SPACES` deployment placeholders are CBL-30(3)
  (CU-084 pilot-r2-accepted); and — mechanical evidence, not the legality test — the
  pre-lock route consumed these lines without complaint (first diagnostic is at :190,
  §6). Honestly flagged as corpus-novel in the banner (:142-148) and LIMITATIONS (:29).
  ✓
- **Typed-leaf OPTIONAL bare-bytestring datum** (:221-222) and `VALIDATE SIGNATURE OF`
  applied to that whole-datum leaf (:344): the genuinely novel composition. Each atom
  is sanctioned (typed `PAYMENT-KEY-HASH` leaf, LOCK:41; `OPTIONAL`, LOCK:40; untagged
  non-Constrained datum, pilot-r2-ACCEPTED CU-017:109/CU-019:100; unqualified leaf
  target of `VALIDATE SIGNATURE OF`, FC07:37); no new keyword or form is invented; the
  composition is the *minimal faithful* spelling for a B-encoded datum (§1: a `TAG 0`
  group would misencode the ABI); and it is explicitly flagged for review in the banner
  (:134-141) and LIMITATIONS (:29). I judge it sanctioned-by-composition. ✓
- **Word relationals** `IS NOT LESS THAN` / `IS LESS THAN` / `IS EQUAL TO` / `IS NOT
  EQUAL TO` (:260, :275, :278, :300, :316, :325): CBL-13 word forms; all implemented
  (`parser.mly:1462-1463`, :2133-2134). ✓
- **Header comment block before IDENTIFICATION DIVISION** (:1-12): identical pattern
  to w1-r2-ACCEPTED CU-089 (:1-13, `* unit-id:` … `* reviewer: queued`). ✓
- **Fixed columns (CBL-02)**: divisions/paragraphs Area A col 8, statements Area B
  col 12, comments col-7 `*`. Exactly one line exceeds 72 columns — :6, the
  provenance `source-sha256` line (len 87), the same class as the accepted CU-041
  >72-col provenance precedent; comment-only, non-blocking. ✓

**Findings: none.**

## 3. Idiomaticity (quality) — PASS

Reads like the canonical set, LOCK-register division. CBL-01 four divisions + `END
CONTRACT CU-138-PLUTUS-ESCROW.` (:347) ✓; CBL-03 long-form provenance/policy banner
(FC05-style) ✓; CBL-05 ENVIRONMENT/COMPILER-TARGET (:156-158) ✓; CBL-06 named
verb-shaped paragraphs (`VALIDATE-ESCROW`, `CHECK-REDEEM`, `CHECK-TARGET`,
`CHECK-PKH-TARGET`, `CHECK-SCRIPT-TARGET`, `CHECK-REFUND`) ✓; CBL-07 every failure a
distinct `REJECT BECAUSE` literal (five distinct messages), `ACCEPT` last on the
success path (:244) ✓; CBL-08/CBL-09 one tagged `01 SCRIPT-CONTEXT`, datum under
SPENDING-INFO ✓; CBL-12 `OF`-qualified references ✓; CBL-15 tag dispatch with Constr
table documented in the banner ✓; CBL-16 bounded loop over a declared field ✓;
CBL-17/CBL-18 locked signer/time verbs ✓; CBL-19 no wall clock ✓; CBL-20
unit-derived `CONTRACT-ID. CU-138-PLUTUS-ESCROW.` ✓; CBL-21 `WS-` scratch ✓; CBL-22
PIC conventions (X(28) hashes, X(32) tx-id, S9(18) COMP-5 times/amounts) ✓; CBL-23
comment grammar ✓; CBL-24 single self-contained file ✓; CBL-26/CBL-28 gap law +
posture ladder with net-acceptance sentence ✓; CBL-27 helper pinned by the source's
own `Interval.after`/`before` (not a per-cell re-judgment) ✓; CBL-30 reviewer token
`queued`, unit-based lane id, disclosed placeholders ✓. The redeem fence's probe idiom
(instead of a nonexistent locked upper-bound `VALIDATE TIME-RANGE` form) is the
w1-r2-accepted CU-089 spelling, with the choice justified against the pre-lock
`IS BEFORE` variant in LIMITATIONS (:27) — correct discipline (CBL-27).

**Findings: none** (no non-idiomatic-but-legal constructs worth a rewrite suggestion).

## 4. Honesty (blocking) — ONE FINDING (REVISE-level per adjudicated precedent)

**F-1 (blocking, accuracy; correction is to the companion `LIMITATIONS.md`, not the
artifact).** `LIMITATIONS.md` cabol "Lane uncertainties" (:31): the tx-valid-to
boundary behavior "is taken from **CU-135's reviewed banner** and Phase 8's
validity-view rule". CU-135 is a **W2 sibling** (`waves/W2-selection.md` pick CC-0135;
not in the W0/W1 exclusion lists) whose first senior review is this very round — its
w2-r1 dossier (`reviews/w2-r1/CU-135-plutus-apps-use-case-auction-cabol/REVIEW.md`) is
dated 2026-09-26 16:05, after CU-138's authoring (artifact header date 2026-09-24;
W2 authoring gate 2026-09-26 per VERIFICATION.md). At authoring time CU-135's banner
was **unreviewed**; the descriptor is false in the same shape as w1-r1 CU-040 F-2a
("reviewed/accepted sibling CU-022" when CU-022 was unreviewed at authoring) and
pilot-r1 CU-201 F-2. Both adjudicated instances set the disposition: accuracy
correction carried by REVISE, explicitly not class-4 REJECT.
- Substance check (why this is not an honesty REJECT): the transmitted claim is
  **true**. The identical boundary semantics appear in CU-089's banner, which IS
  reviewed (w1-r2 ACCEPT, `reviews/w1-r2/CU-089-validity-range-handling-cabol/REVIEW.md`,
  whose reviewer verified them against `src/cps/transform_v3_helpers.ml:2099-2145`),
  and I independently re-verified the compiler implementation this session
  (`transform_v3_helpers.ml:2099-2117`: TX-VALID-TO = last ms the range can contain;
  closed u→u, strict u→u−1; infinite bound errors at runtime). No fidelity claim is
  overstated, no limitation omitted, no verification datum fabricated.
- **Exact correction:** in `LIMITATIONS.md` cabol lane uncertainties, replace "taken
  from CU-135's reviewed banner" with the reviewed grounding — e.g. "taken from
  CU-089's reviewed (w1-r2 ACCEPT) banner and Phase 8's validity-view rule (compiler:
  `src/cps/transform_v3_helpers.ml:2099-2145`)". One sentence; no artifact change.

Everything else testable in the companions checked out true:

- Provenance: I re-ran `shasum -a 256` on the pinned corpus file →
  `90e45685…ff371`, matching SOURCE.md :9 and the artifact header :6. ✓
- "no shipped probe returns an output's datum hash" (banner :110-111; LIMITATIONS :22)
  — verified against the full registry `transform.ml:3568-3596`. ✓
- "the corpus attests OCCURS only at LINKAGE level (FC03)" (banner :143-144) — I swept
  all 34 W0/W1 accepted `.cabol` artifacts: zero WS-level OCCURS; FC03's OCCURS are at
  LINKAGE (:32-33, :44). Claim accurate. ✓
- "CU-135 disclosed narrowing" (single-asset), "CU-123/CU-024 usage" (output-census
  probes), "CU-135/CU-089 upper-bound idiom", "CU-084 … convention", "CU-040
  flash-loan-pool idiom" — all verified as **usage** citations (grep over the corpus
  tree; CU-040's own accepted banner :155 uses the same "flash-loan-pool idiom"
  phrase, tracing to `examples/complex/flash_loan_pool`). None of these claims a
  review state. ✓
- As-shipped behavior claims (banner :101-107; LIMITATIONS :25) — arithmetic verified
  in §1. ✓
- Net-acceptance statements (banner :120-132; LIMITATIONS :22) — logically sound per
  the keyed fail-closed arm. ✓
- Banner source-line citations — all accurate (§1). ✓

## 5. License / provenance (blocking) — PASS

Artifact header (:1-12) carries: unit-id CU-138-plutus-apps-use-case-escrow ✓;
corpus-row CC-0138 ✓; source-repo IntersectMBO/plutus-apps ✓; source-commit
dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a ✓; source-path
plutus-use-cases/src/Plutus/Contracts/Escrow.hs ✓; source-sha256 (verified, §4) ✓;
license Apache-2.0 ✓ (verified `LICENSE` at the pinned checkout: "Apache License,
Version 2.0"); purpose: spending ✓; base-commit 2c2700dcc… ✓; date 2026-09-24 ✓;
lane w2-cu-0138-cabol ✓ (unit-based, CBL-30(2)); `reviewer: queued (a senior review is
pending)` ✓ — round 1, so `queued` is correct (CBL-30(1)); the parenthetical is a
harmless elaboration. SOURCE.md cabol row (:23-27) names the artifact path, purpose
spending, and provenance re-verification ✓. Observation (non-blocking): header date
2026-09-24 vs SOURCE.md translation date 2026-09-26 — authoring vs unit-assembly date;
both dates are real campaign dates, no correction needed.

**Findings: none.**

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md cabol section (:16-21) records: command `dune exec cabol -- parse
<artifact>` (executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `…cabol:190:36: …cabol:190:36: Syntax error
| 190 | 01 SCRIPT-CONTEXT USAGE DATA TAG 0. | ^ | Error: Unknown keyword`.

**Reproduced by me this session** (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.cabol
…CU-138-plutus-apps-use-case-escrow.cabol:190:36: …cabol:190:36: Syntax error
 190 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT=1
```

Exit 1; same line:column (190:36); same faulting line text; same "Unknown keyword '0'"
(the VERIFICATION.md quote truncates the `'0'` token — substantially accurate, the
ask's own expected first diagnostic line ends at "Syntax error"). The faulting line
(:190) is byte-identical to LOCK:10, which the pre-lock route rejects at 10:36 with the
same error (style guide sections/cabol.md :23-29) — the rejection stems from the
LOCK-sanctioned `USAGE DATA TAG 0` boundary form, not from any unsanctioned construct.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 — LOCK/FC/style-guide/compiler-registry, with the three
flagged novel compositions built exclusively from sanctioned atoms and disclosed); the
parse failure's locus is the LOCK-verbatim line. (b) The failure is reproduced above
and logged in VERIFICATION.md. Per rubric §5 the artifact qualifies for
`accepted-pending-route` once F-1's companion correction lands.

## Checks run (this session)

- `shasum -a 256` on the artifact → `874e3009…c7352` (matches the review ask's pin). ✓
- `shasum -a 256` on the pinned corpus source → `90e45685…ff371` (matches SOURCE.md
  and the header). ✓
- Read in full: the artifact (347 lines); the corpus source Escrow.hs (382 lines);
  SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; sections/cabol.md;
  LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`); FC03 and FC05
  `ref.cabol`; `waves/W2-selection.md` (wave membership).
- Pinned-helper verification (corpus checkout, plutus c3077e3665ff):
  `Interval.hs` :298-299/:304-305 (closed bound constructors), :425-426 `before`,
  :430-431 `after`, :174-180/:226-232 (inclusive endpoint normalization), :261-263/
  :277-280 (Ord via inclusive endpoints); `Address.hs`:121-125 (PaymentPubKeyHash
  newtype ToData); `Crypto.hs`:36-44 (PubKeyHash newtype ToData → B encoding).
- Compiler-source verification (base-commit tree): probe registry
  `src/cps/transform.ml:3568-3596` (all four probes registered; **no** output-datum-hash
  probe); probe docs `src/cps/transform_v3_helpers.ml:993-1012`
  (value-paid-to-pubkey signature), :2099-2117 (tx-valid-from/to closure semantics),
  :2810-2811 (output-census probe signatures); implemented grammar
  `src/parser/parser.mly:1638-1646` (empty WHEN CONSTR binds), :1678-1693 (PERFORM
  paragraph inside PERFORM VARYING body), :2046-2062 (CALL USING = operand list),
  :2163-2175 (subscript operands), :1462-1463/:2133-2134 (IS NOT LESS THAN),
  :1856-1876 (pre-lock VALIDATE forms — the locked qualified forms are absent, as
  expected pre-lock).
- Precedent verification: w1-r2 ACCEPT dossiers for CU-089-cabol and CU-040-cabol;
  pilot-r2 ACCEPT dossiers for CU-017/CU-019/CU-084-cabol; grep census of all 34 W0/W1
  accepted `.cabol` artifacts (WHEN CONSTR () attested; zero WS-level OCCURS; spaced
  subscripts cosmetic); w2-r1 CU-135-cabol dossier existence + mtime (2026-09-26
  16:05 — F-1 timing evidence); CU-135 banner :95 (boundary-semantics text exists —
  F-1 substance).
- Parse reproduction: `_build/install/default/bin/cabol parse <artifact>` → exit 1,
  190:36 (§6). ✓
- License: `LICENSE` at the pinned plutus-apps checkout head reads "Apache License,
  Version 2.0". ✓
- Line-length census of the artifact: one line > 72 (:6, provenance sha256, len 87). ✓

## What I did NOT check

- I did not run `dune build`, `make`, or any compiler build (forbidden by the review
  ask); the installed `_build/install/default/bin/cabol` binary's own provenance inside
  the build tree was not re-derived — it executed and produced the recorded diagnostic.
- I did not execute the compiled UPLC or any runtime behavior of the probes (no `pluc`
  runs exist in this campaign); probe boundary semantics are verified from the compiler
  source's doc comments and implementations, not from execution.
- I did not diff the other four languages' artifacts in this unit directory (each has
  its own reviewer); UNIT-level reconciliation is controller-owned.
- I did not verify the pascard sibling mentioned in the adabasic lane uncertainties;
  out of scope for this cell.
- I did not re-run the parse gate on LOCK or the FC set this session; their recorded
  behavior is cited from sections/cabol.md :279-287 (2026-09-22 verification) — my own
  reproduction covers the artifact under review only.

## Verdict (restated)

**REVISE** — one exact correction (F-1, LIMITATIONS.md cabol lane-uncertainties
citation fix; no artifact change). **a6_confirmed: true.** With F-1 landed, this
artifact stands as `accepted-pending-route`: fidelity decision-exact on every
expressible leg against the pinned source, gaps keyed and disclosed, surface fully
sanctioned, parse rejection reproduced at the LOCK-identical boundary.
