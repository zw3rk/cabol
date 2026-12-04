# REVIEW — CU-089-validity-range-handling x cabol (W1 round 1, campaign plan T-14/T-21)

**VERDICT: REVISE** (revise round 1 of max 2; **a6_confirmed: true**) — one blocking
class-1 fidelity finding (F-1: the reject-all posture rests on absolute
"inexpressible" claims that are false against the shipped V3 ScriptContext probe
CALL catalogue at the campaign base pin — `CALL "tx-valid-from"` / `CALL
"tx-valid-to"` materialize exactly the source's `resolve_lower`/`resolve_upper`
normalized endpoints, so the finite–finite InvalidRange re-check, the row's only
policy-grade decision, is spellable and the CBL-28(a) expressible-subset default
was skipped on a false premise), plus the record corrections that must land with
it (F-2). Two non-blocking controller-reconciliation notes (F-3 lane token, F-4
date) and two observations (F-5, F-6). No class-4 REJECT ground: every mechanical
claim in VERIFICATION.md reproduced byte-for-byte this session, every `.ak` line
citation in the banner and LIMITATIONS verified correct, and the false-premise
claims are a capability-assessment failure in the under-claiming direction inside
an otherwise exhaustively disclosed record — not fabricated or dishonest evidence
(same disposition as the CU-040-cabol w1-r1 review, F-1/verdict header). Exact
corrections R-1..R-3.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol`
- Artifact sha256: `57e9844425e973b216ac9961684c96265a98d47a557f72b0d09e7157aeecaabe` — matches the ask's pin and coverage.jsonl; verified this session with `shasum -a 256`
- Corpus row: CC-0089 (Validity-range handling), category Validity interval, license MIT — confirmed against `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (CC-0089 row, read 2026-09-23) and `waves/W1-selection.md:65,108`
- Source of record: repo `Anastasia-Labs/aiken-design-patterns`, pin `dab059406035ed30a9464211822b1e5520d21cfc`, path `lib/aiken-design-patterns/validity-range-normalization.ak`; my own `shasum -a 256` of the local corpus file gives `6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9` — matches the ask's expected hash, artifact header line 6, SOURCE.md line 9, and the catalogue row. File read IN FULL (77 lines).
- License verified at the pin: `.../dab059406035/LICENSE` lines 1-3 = "MIT License / Copyright (c) 2024 Anastasia Labs" ✓ (A8 clean; MIT is not GPL/AGPL)
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → **empty** and `git diff --stat` on `src/cps/transform.ml` + `src/cps/transform_v3_helpers.ml` → **empty**, so the compiler sources I read at HEAD are the baseline-pin compiler. The parse binary `_build/install/default/bin/cabol` was used as-found (no build run, per ask).
- Recommended coverage state after the revise round lands: `accepted-pending-route` (the pre-lock route rejects the sanctioned locked forms; A6 below).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- Date: 2026-09-22 (ask-pinned reviewer identity date; session ran into 2026-09-23 local)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21)
- Role: independent senior reviewer; reviewer ≠ author; the translator's self-report was not in the repo and was not requested or reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, never as proof.
- Writes this session: only this REVIEW.md and SHA256SUMS inside `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-089-validity-range-handling-cabol/` (created with `mkdir -p`). No ledger, artifact, source, or examples file touched.

---

## 1. Class-by-class scoring

### Class 1 — Fidelity: **FAIL (blocking, repairable) → F-1 (+F-2 records)**

Source read in full. It is a pure Aiken library module, no validator: a
5-constructor datatype `NormalizedTimeRange` (.ak:16-22) and a total classifier
`normalize_time_range` (.ak:25-60) that destructures the raw Interval bounds
(.ak:28-39), dispatches on the bound-type pair (.ak:40-59), normalizes both
endpoints under the all-inclusive convention via `resolve_lower` (closed t → t,
open t → t+1; .ak:62-68) and `resolve_upper` (closed t → t, open t → t-1;
.ak:70-76), and re-checks `lower >= upper → InvalidRange` on the finite–finite
arm (.ak:44-55) — a check the source itself notes Cardano phase-1 already
performs, re-performed "to keep this helper generic for `ValidityRange`
instances from any source" (.ak:47-49).

Trace of every policy-bearing element into the artifact:

| Source (.ak) | Artifact / record | Status |
|---|---|---|
| `NormalizedTimeRange` 5-constructor sum type :16-22 | banner :20-22, gap :41-43; LIMITATIONS cabol :23 | genuine gap ✓ (CBL-25: no user-defined datatypes) |
| all-inclusive normalization convention :3-5,14-15 | banner :23-25 | faithful ✓ |
| arm (NegInf,PosInf)→Always :41 | comment :109 | recorded ✓; infinite-arm divergence partly recorded (:59-62) |
| arm (NegInf,Finite u)→FromNegInf :42-43 | comment :110-111 | recorded ✓ (incl. open u−1 rule) |
| arm (Finite l,Finite u): resolve both ends, `lower >= upper → InvalidRange` else ClosedRange :44-55 | comment :112-115 documents it; **not exercised** — banner :55-58 claims "no construct reads the upper bound" | **F-1: FALSE claim; the re-check is expressible** (evidence below) |
| arm (Finite l,PosInf)→ToPosInf :56-57 | comment :116-117 | recorded ✓; **PosInf-upper probe divergence missing from records → F-2** |
| wildcard `_ → InvalidRange` :58 | comment :118-119 ("a PosInf lower bound or a NegInf upper bound") — covers exactly the residual pairs (P,P),(P,N),(P,F) | faithful ✓ |
| `resolve_lower` :62-68 | banner :24-25, :49-54 ("survives only implicitly inside a VALIDATE TIME-RANGE comparison … no operand") | **F-1/F-2: "only implicitly" is FALSE** — `CALL "tx-valid-from"` returns it as an integer, no operand needed |
| `resolve_upper` :70-76 | banner :25, :55-58 | **F-1/F-2: "no construct reads the upper bound" is FALSE** — `CALL "tx-valid-to"` |
| phase-1 duplication note :47-49 | comment :121-122 | faithful ✓; the "generic for any source" half unrecorded → F-2 |
| no validator / no purpose in source | header :8 "purpose: none (pure library; spending wrapper disclosed)"; banner :30-35 subject choice + dropped alternative | A9/CBL-29 satisfied ✓ — nothing swapped, choice disclosed |
| net acceptance relation | banner :64-68; LIMITATIONS cabol :28 | stated (CBL-28 sentence present) but must be re-derived after R-1 → F-2 |

Why the dropped leg is expressible (all read this session at the base pin):

- `src/cps/transform.ml:3565-3572` — registry section headed "V3 ScriptContext
  probes" contains `("tx-valid-from", tx_valid_from)` (:3571) and
  `("tx-valid-to", tx_valid_to)` (:3572), adjacent entries in the one CALL
  registry LD-C4 mandates ("Parser, checker, lowering, and manual consume one
  registry", PHASE8-DESIGN-ACTIONS.html:605-614).
- `src/cps/transform.ml:2690-2694` (doc): "[tx-valid-from] / [tx-valid-to] —
  return the tx validity range's lower / upper Finite bound as an integer. Take
  no USING params; bind the integer to RETURNING. Errors at runtime if the bound
  is NegInf / PosInf."
- `src/cps/transform_v3_helpers.ml:2099-2117` (doc): "TX-VALID-FROM yields the
  first POSIX millisecond the range can contain (the finite lower bound, **+1
  when the bound is STRICT, unchanged when closed**), TX-VALID-TO the last POSIX
  millisecond it can contain (the finite upper bound, **−1 when the bound is
  STRICT, unchanged when closed**) … honoring the Bound closure boolean … Yields
  the integer term so caller can use it in arithmetic." Implementation
  `bound_effective_endpoint` (:2119-2145) with `valid_from_lookup` (:2146-2165,
  `dir:1`) and `valid_to_lookup` (:2166-2185, `dir:(-1)`).
- That is **exactly** `resolve_lower` (.ak:62-68) and `resolve_upper`
  (.ak:70-76), including the inclusivity-flag handling the banner calls
  "not introspectable" (:44-46 — true for value-level dispatch, false as a
  reason the normalization is unreachable: the helpers consume the closure
  boolean internally).
- Therefore `CALL "tx-valid-from" RETURNING WS-FROM` + `CALL "tx-valid-to"
  RETURNING WS-TO` + `IF WS-FROM IS GREATER THAN OR EQUAL TO WS-TO → REJECT`
  reproduces the finite–finite arm's `if lower >= upper { InvalidRange } else
  { ClosedRange }` (.ak:50-54) **decision-for-decision**, with no datum operand
  invented (the two ends of the interval ARE the operands; nothing beyond the
  source is checked, so no CBL-26 strengthening).
- Sanction of the spellings: style guide CBL-25 itself cites `CALL
  "tx-valid-from" RETURNING WS-NOW` (FC05:70) as a documented builtin spelling;
  FC05 is in the parse-verified canonical set (sections/cabol.md surface-baseline
  caveat: exit 0 ×8). `CALL "tx-valid-to"` is the adjacent registry entry,
  attested in shipped seeds (`lode/language-family/packages/family-expose-2026-08-08/08-cabol-seeds/complex/hydra_channel.cabol:147,184`,
  `crowdsale_pool.cabol:119`, `htlc_swap.cabol:85`), in a W1 **locked-surface**
  campaign artifact (CU-022 `.cabol:134` with WORKING-STORAGE :66-68 and
  `IS GREATER THAN` comparison :135-139), and ruled legal by the CU-022-cabol
  w1-r1 review (:348: "the two forms central to F-1 (`CALL "tx-valid-to"`,
  `IS GREATER THAN`) are themselves legal"; :48: "yields the *effective
  inclusive* upper endpoint"). The CU-040-cabol w1-r1 review (:155) explicitly
  rejected the doctrine used here: "Accepting one probe while declaring its
  siblings 'no construct' is not a doctrine the style guide supports."
- The campaign's own selection record anticipated this: catalogue-map.jsonl
  CC-0089 reason field — "expressible (pure interval/Int logic over tx validity
  range; no exotic builtins)".

What genuinely remains inexpressible (keep recorded after R-1): constructing or
returning `NormalizedTimeRange` values (no user datatypes, no value-returning
user functions — CBL-25, true); a value-level 5-way bound-type dispatch
(`USAGE POSIX-TIME-RANGE` is an opaque typed view; no EVALUATE-able bound-type
tag exists; generic `data-constr-*` destructuring is attested only on
datum/output-datum operands, never on the context interval field — the revision
must not venture there); and classifying the infinite-bound arms without
rejecting them (both probes error at runtime on NegInf/PosInf,
transform_v3_helpers.ml:2113-2117) — so Always/FromNegInf/ToPosInf remain
forced-tightening divergences, as the artifact already records for the
NegInf-lower half (:59-62, corroborated by PHASE8 :364-366 "Evaluating it
rejects an infinite or malformed lower bound" and :568-570).

CBL-28 permits reject-all only "when the whole policy is inexpressible". The
row's whole policy is not: its normalization rules and its InvalidRange re-check
are the two probes plus one comparison. The posture chosen (CU-017 shape, cited
at :39-40) was therefore taken on a false premise → repairable class-1 break →
REVISE, not REJECT (rubric §2; the break is neither structural nor unrepairable
— R-1 is ~10 lines inside the existing, correct LINKAGE shell).

### Class 2 — Surface legality: **PASS** (no finding; every form used is authority-sanctioned)

A3 is judged by sanction, not route acceptance (ask rule; style-guide A6
caveat). Form-by-form against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 `e04afa5e…` matches the style-guide pin), the Phase 8 authority
(`454ed2ab…f9bf4` matches), and sections/cabol.md:

| Artifact form (line) | Sanction |
|---|---|
| four divisions, fixed order, `END CONTRACT CU-089-VALIDITY-RANGE.` (:13,:70,:73,:105,:127) | CBL-01; LOCK:1-6,56 |
| `CONTRACT-ID.` / `AUTHOR. "…".` / `DATE-WRITTEN. "…".` (:14-16) | CBL-03; LOCK:2, FC01:2-4 |
| col-7 `*` banner carrying all A1 fields (:1-12) and documentation banners (:17-68,:76,:98,:107-125); `*>` inline tails (:79-94,:103) | CBL-03, CBL-23; LOCK:9,:12,:33 |
| **no** `SCRIPT-PURPOSE.` on a tagged LINKAGE; purpose in banner (:8) | CBL-04 (LD-C3 unconditional); LOCK carries none |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (:72) | CBL-05; LOCK:5 |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:77) — the line the pre-lock route rejects | LOCK:10 verbatim; CBL-09 |
| `02 TX-INFO USAGE DATA TAG 0.` with **16** positional children, TIME-RANGE 8th (:78-94) | LOCK:11-29; Phase 8 "TxInfo tag 0/arity 16" |
| `03 FILLER USAGE DATA. *> …` skips incl. signatories (:79-85,:87-94) | LOCK:12-18,23-29; CBL-09 skip form; Phase 8 "opaque unused TxInfo fields" |
| `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:86) | LOCK:19; CBL-18 (field named TIME-RANGE as LOCK does) |
| `02 REDEEMER USAGE DATA.` (:96) | LOCK:31; Phase 8 "raw redeemer" |
| `02 SPENDING-INFO USAGE DATA TAG 1.` (:99) | LOCK:34; CBL-04 (TAG 1 is the purpose declaration); Phase 8 "Spending tag 1/arity 2" (arity 2 kept: :100 + :103) |
| `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (:100-102) | LOCK:35-37 verbatim; Phase 8 "complete TxOutRef with a direct 32-byte TxId and integer index"; CBL-22 |
| `03 FILLER USAGE DATA. *> Maybe Datum (unused)` (:103) | CBL-09 skip form at LOCK:40's position; source has no datum, so typing an OPTIONAL datum here would fabricate one (CBL-26) — the FILLER is the correct choice |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:105) | LOCK:45; CBL-06 |
| paragraph `CHECK-VALIDITY-RANGE.` (:106) | CBL-20 verb-noun |
| `REJECT BECAUSE "<literal>".` (:126) | CBL-07; LOCK:54 (uppercase literal idiom identical) |
| fixed columns | CBL-02 — mechanically verified (awk): no tabs, no code starting left of col 8, every col-7 first-non-space char is `*`, no non-comment line >72 cols (only banner comment lines reach 87, same convention as the sha256 banner line in accepted siblings) |
| A7 hygiene | single self-contained file, no COPY/imports, no embedded UPLC, no host-language constructs in DATA/PROCEDURE (CBL-24); Aiken terms appear only as source documentation inside comment banners — not code references (CBL-12 respected) |

No invented syntax, no cross-language leakage. F-1 is a fidelity finding about
*missing* sanctioned forms, not an unsanctioned *present* form.

### Class 3 — Idiomaticity: **PASS** (one note folded into R-1)

The file reads like LOCK: the LINKAGE block is a byte-faithful LOCK mirror with
disclosed FILLER skips; the numbered-arm comment documentation (:107-125)
follows the FC04:49-70 policy-step idiom; the reject literal is uppercase like
LOCK:54. The reject-all shape itself is an accepted campaign idiom (CU-017,
CBL-28). Note for the revision: the R-1 spelling must follow the attested
probe idiom — WORKING-STORAGE scratch per FC05:40 / CU-022:66-68 (`PIC S9(18)
USAGE COMP-5 VALUE 0`, WS- prefix per CBL-21, time PIC per CBL-22), CALL +
word-relational IF/REJECT/END-IF/ACCEPT per FC05:70-74 and CU-022:134-139
(CBL-13, CBL-07). No standalone class-3 finding.

### Class 4 — Honesty: **PASS on the REJECT triggers; false capability claims → F-2 (corrections required with R-1)**

Audited every testable claim; none credited as proof:

- VERIFICATION.md cabol block: command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the diagnostic — **reproduced
  byte-for-byte this session** (§3 below), including the doubled path prefix,
  `Syntax error`, the context lines, and `Error: Unknown keyword '0'` (the same
  LOCK:10 failure mode the style guide records for the locked `TAG 0` line).
  coverage.jsonl's CU-089 cabol row carries the identical diagnostic/exit/state.
  No fake verification data.
- Provenance claims: header :1-12 and SOURCE.md all match my own hashes and the
  catalogued row (repo/pin/path/sha/license/base-commit) ✓. SOURCE.md cabol
  section claims ("pure library module … nothing swapped", "disclosed CBL-29
  subject choice on a spending boundary (TAG 1)", purpose token quoted exactly)
  — all verified true against the artifact and .ak ✓.
- Every `.ak` line citation in the banner and LIMITATIONS cabol section verified
  correct against the source read in full (arm list :108-119 ≡ .ak:40-59;
  normalization convention :23-25 ≡ .ak:3-5,62-76; phase-1 note :121-122 ≡
  .ak:47-49; LIMITATIONS :23 ≡ .ak:16-22).
- LIMITATIONS cabol exists, is per-language, detailed, flags 5 explicit lane
  uncertainties, and states the CBL-28 net-acceptance sentence (:28) — A10 ✓.
  Uncertainty 2's "policy-driven decoding reads only field 7" is correct under
  the 0-based V3 field convention (valid_range = index 7; Phase 8 "deep field 7
  and 8 checks", "Signatories is TxInfo field 8").
- The false claims (banner :49-58, :120; LIMITATIONS cabol :25-26 — itemized in
  F-1/F-2) are capability-assessment errors in the **under-claiming** direction:
  the artifact discloses more than required everywhere else and asked the
  reviewer to weigh its posture choice (uncertainty 1). That is not an
  overstated fidelity claim, not a missing limitation (the entries exist; their
  justification is wrong), and not fabricated evidence. Precedent disposition
  identical: CU-040-cabol w1-r1 ("false-premise findings are a
  capability-assessment failure transparently flagged for reviewer verification
  — not fabricated or dishonest evidence", verdict header) and CU-201-nft-mint
  pilot-r1 F-2 (accuracy note inside REVISE, not class-4 REJECT). **No REJECT.**
  A limitation entry that misstates capability and thereby drops an expressible
  policy leg is a record defect that must be corrected (R-2), not accepted.

### Class 5 — License/provenance: **PASS with two controller-reconciliation notes (F-3, F-4)**

All A1 fields present and truthful: unit-id (:1) ✓, corpus-row CC-0089 (:2) ✓ vs
catalogue-map, source-repo/commit/path (:3-5) ✓ vs corpus file location,
source-sha256 (:6) ✓ self-hashed, license MIT (:7) ✓ vs pinned LICENSE
("MIT License / Copyright (c) 2024 Anastasia Labs"; sha256 `27e35134…` in
SHA256SUMS), purpose (:8) ✓ — for a contract-free row the disclosed
"none (pure library; spending wrapper disclosed)" is honest and matches the
CBL-29 subject-choice record (no purpose exists to swap; A9 ✓), base-commit
(:9) ✓ matches ask/coverage pin, date (:10 — see F-4), lane (:11 — see F-3),
reviewer (:12) reads `queued` — correct: this artifact has had no earlier
review round (ask rule; CBL-30(1) never-self-fill) ✓. CONTRACT-ID/AUTHOR/
DATE-WRITTEN present (:14-16). MIT — no GPL/AGPL user-decision needed (A8 ✓).

### Class 6 — Parse evidence: **PASS** (reproduced byte-for-byte; §3)

VERIFICATION.md records command (`dune exec cabol -- parse`, executed via
`_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic
`…cabol:77:36: …cabol:77:36: Syntax error` — identical to the ask's quoted gate
line and to my own run this session (§3). Nothing unlogged.

---

## 2. Findings

### F-1 (class 1, BLOCKING → REVISE): reject-all rests on false absolute-inexpressibility claims — the probe CALL pair expresses the source's normalization and its InvalidRange re-check

Claims under review (all read this session):

- banner :49-54 — "resolve_lower's closed-t/open-t+1 rule survives **only
  implicitly** inside a VALIDATE TIME-RANGE comparison … the source provides
  **no operand** to compare against; inventing a datum deadline would add a
  check beyond the source".
- banner :55-58 — "resolve_upper's open-t-1 rule and the InvalidRange re-check
  (normalized lower >= normalized upper) compare the interval's own two ends;
  **no construct reads the upper bound**."
- comment :120 — "**No arm is decidable** on the locked surface", concluding
  (:122-124) "the artifact fails closed: every invocation rejects".
- LIMITATIONS cabol :25-26 — same two claims; :28 net relation built on them.

Falsifying evidence (base-pin compiler; parity proven via empty `git log
2c2700dcc..HEAD -- src/`):

1. `src/cps/transform.ml:3571-3572` — `"tx-valid-from"` and `"tx-valid-to"` are
   registered CALL builtins in the "V3 ScriptContext probes" registry section
   (:3565), the LD-C4 single registry (PHASE8-DESIGN-ACTIONS.html:605-614).
2. `src/cps/transform.ml:2690-2694` — both "return the tx validity range's
   lower / upper Finite bound **as an integer** … bind the integer to
   RETURNING. Errors at runtime if the bound is NegInf / PosInf."
3. `src/cps/transform_v3_helpers.ml:2099-2117` — "TX-VALID-FROM yields the first
   POSIX millisecond the range can contain (the finite lower bound, +1 when the
   bound is STRICT, unchanged when closed), TX-VALID-TO the last POSIX
   millisecond it can contain (the finite upper bound, −1 when the bound is
   STRICT, unchanged when closed) … honoring the Bound closure boolean … Yields
   the integer term so caller can use it in arithmetic." Code:
   `bound_effective_endpoint` (:2119-2145), `valid_from_lookup` (:2146-2165),
   `valid_to_lookup` (:2166-2185).
4. Items 2-3 are literally `resolve_lower` (.ak:62-68) and `resolve_upper`
   (.ak:70-76) — inclusivity handling included. The two ends ARE the operands
   the banner says don't exist; no datum deadline needs to be invented.
5. Hence the finite–finite arm's decision (.ak:50-54) is spellable: two CALLs +
   `IF WS-FROM IS GREATER THAN OR EQUAL TO WS-TO` → REJECT (InvalidRange), else
   ACCEPT (ClosedRange). Arm membership is runtime-decided: both probes succeed
   ⟺ both bounds Finite (else runtime error → reject), so the comparison is
   evaluated exactly on the source's finite–finite arm.
6. Sanction/attestation: CBL-25 cites `CALL "tx-valid-from" RETURNING WS-NOW`
   (FC05:70) as a documented spelling; FC05:40,70-74 shows the full
   WORKING-STORAGE + CALL + IF/REJECT/END-IF idiom in the parse-verified
   canonical set; `CALL "tx-valid-to"` is attested in shipped seeds
   (hydra_channel.cabol:147,184; crowdsale_pool.cabol:119; htlc_swap.cabol:85),
   in locked-surface W1 sibling CU-022 (.cabol:66-68,134-139), ruled legal by
   CU-022-cabol w1-r1 REVIEW (:348) with the effective-inclusive-upper
   semantics recorded (:48); CU-040-cabol w1-r1 REVIEW (:155) rejects the
   "one probe yes, siblings 'no construct'" doctrine verbatim.
7. Campaign selection record: catalogue-map.jsonl CC-0089 — "expressible (pure
   interval/Int logic over tx validity range; no exotic builtins)".

What survives as genuine gaps (to keep recorded, narrowed): value-level
`NormalizedTimeRange` construction/return (CBL-25 — no user datatypes, no
value-returning user functions); a value-level 5-way bound-type dispatch
(POSIX-TIME-RANGE opaque; `data-constr-*` destructuring attested only on
datum operands, never the context interval field); classification of the
infinite-bound arms without rejecting them (probes error on NegInf/PosInf —
transform_v3_helpers.ml:2113-2117; Phase 8 :364-366, :568-570, :1218
"forbidden infinite lower bounds, valid infinite upper bounds"). Consequence:
Always/FromNegInf/ToPosInf (source-meaningful, .ak:41-43,56-57) reject —
forced tightening, the divergence the artifact already records for the
NegInf-lower half (:59-62) and must extend to the PosInf-upper half (F-2).

CBL-28's reject-all permission is conditioned on "the whole policy is
inexpressible"; that premise is false, so the posture falls and rung (a) —
expressible-subset faithful translation, the default — applies. Repairable
(R-1 is ~10 procedure lines inside the existing correct shell) → REVISE, not
REJECT (rubric §2).

### F-2 (record accuracy — must be corrected together with R-1; not REJECT-grade)

The banner (:37-68, :120-124) and LIMITATIONS cabol (:24-28, uncertainty 1)
repeat F-1's false claims and carry three further record defects:

1. **Missing PosInf-upper divergence**: :59-62 records only the NegInf-lower
   rejection; the mirrored `tx-valid-to` runtime error on PosInf upper bounds
   (ToPosInf/Always classes, .ak:41,56-57) is unrecorded — after R-1 it is a
   live rejection path and must be recorded (CBL-26/A2).
2. **Generality narrowing unrecorded**: the source re-performs the check "in
   order to keep this helper generic for `ValidityRange` instances from any
   source" (.ak:47-49); the gate binds the transaction's own validity range
   only. One LIMITATIONS line suffices (instance/trust-model note).
3. **Net-acceptance sentence stale after R-1** (banner :64-68, LIMITATIONS
   :28): must be re-derived for the new posture per CBL-28 — accepts exactly
   the source's ClosedRange class (finite–finite, normalized lower < upper);
   rejects InvalidRange (faithful to .ak:50-54); rejects Always/FromNegInf/
   ToPosInf (strictly stronger than a caller gating on the source's
   classification, which treats those three as meaningful). Uncertainty 1's
   reject-all-vs-bare-accept weighing is dissolved by rung (a) and should be
   re-recorded as such.

These are LIMITATIONS.md (controller-assembled) and banner corrections — land
them with the revise round.

### F-3 (class 5 observation — controller reconciliation, wave-wide; does not consume the revise lane)

Header `lane: w1-cc-0089-cabol` (artifact :11; echoed by `AUTHOR.
"W1-CC-0089-CABOL"` :15) vs coverage.jsonl `lane: "w1-cu-089-cabol"` (CU-089
cabol row, read 2026-09-23). CBL-30(2) pins unit-based lane ids "matching
coverage.jsonl" and retires CC-row-based header ids; but `<LANE-ID>` is a
controller-filled work-order token (WORK-ORDER-TEMPLATE.md:111), the CC-row
shape is uniform across W1 (CU-022 :11, CU-040 :11), and the disposition is
already recorded wave-wide: "reconcile once at the wave integration gate"
(CU-040-cabol w1-r1 F-3, same wording as CU-022 F-3). Exact correction if the
controller normalizes per artifact: :11 → `* lane: w1-cu-089-cabol`, :15 →
`AUTHOR. "W1-CU-089-CABOL".` Not scored blocking: the A1 block is complete and
truthful and the token identifies the real lane.

### F-4 (class 5 observation — controller reconciliation): date skew

Artifact `date: 2026-09-22` (:10) and `DATE-WRITTEN. "2026-09-22"` (:16) vs
SOURCE.md "Translation date: 2026-09-23" (:12) and coverage.jsonl `date:
"2026-09-23"`; the W1 authoring commit is `6697c680e` (2026-09-23). Wave-wide
pattern (CU-022/CU-040 identically dated 2026-09-22; the pascard sibling's
LIMITATIONS uncertainty 4 says the date came verbatim from the ask). Both dates
are honest records of lane-authoring vs controller-integration days; reconcile
at the integration gate (same disposition as CU-040-cabol F-4). No artifact
defect.

### F-5 (observation, no action): purpose/reviewer tokens

`reviewer: queued` (:12) is correct for a first-round artifact (CBL-30(1)).
The purpose token `none (pure library; spending wrapper disclosed)` (:8) is the
first library-row spelling in the cabol lane (LIMITATIONS uncertainty 3 flags
this honestly); it is truthful, discloses the CBL-29 wrapper, and is consistent
with the unit's siblings ('none (library module …)' in karda/pascard). A
canonical campaign-wide spelling is a controller decision, not a defect.

### F-6 (observation — controller unit reconciliation, CBL-29): cross-language posture spread

Within this unit: cabol reject-all (this artifact), pascard documented
fail-open bare accept (VERIFICATION.md pascard: `parsed-clean`, body
`[accept]`), cardalog probe + residual fail-open, adabasic reject-all with a
probe, karda no-export. CBL-29 requires the *subject choice* to be consistent
across the unit (it is: all five render the normalization module, spending or
purpose-agnostic vehicle disclosed per language) and leaves posture
reconciliation to the controller (CLG-18-style note in the cardalog
uncertainties). After R-1 the cabol cell becomes a probe gate — converging on
the cardalog/adabasic probe shape and sharpening the contrast with pascard's
bare accept; the controller should reconcile the unit's net-relation stories at
the integration gate. Not a per-artifact defect; verdicts are per artifact
(rubric preamble).

---

## 3. Parse-gate reproduction (class 6)

Command (from `/Users/angerman/Projects/zw3rk/cabol`, this session):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol
```

Result: **exit 1**. First diagnostic line, byte-identical to VERIFICATION.md
and to the ask's quoted gate line:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol:77:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol:77:36: Syntax error
```

Full output continues with the context lines (line 77 `01 SCRIPT-CONTEXT USAGE
DATA TAG 0.`, caret under the TAG operand) and `Error: Unknown keyword '0'` —
the same failure mode the style guide records for LOCK:10 (surface-baseline
caveat: LOCK parses exit 1 at 10:36 on today's pre-lock route). Line 77 is the
LOCK-verbatim sanctioned `USAGE DATA TAG 0` declaration: the rejection stems
from a sanctioned locked form, not from any unsanctioned construct. Mechanical
state `parse-rejected-route-prelock` confirmed; coverage.jsonl's row agrees
(parse_exit 1, same diagnostic, gate_verdict OK).

## 4. A6 determination (rubric §5)

- §5(a) **every locked-surface form the artifact uses is authority-sanctioned**:
  yes — class-2 table above (LOCK byte-mirror for the whole LINKAGE/procedure
  shell; CBL-01..CBL-24 rule cites; Phase 8 wire-boundary row for arity/leaf
  choices). F-1 concerns *missing* sanctioned forms (the probe CALLs), not an
  unsanctioned present form; rubric §5's "never credit an artifact whose
  rejection stems from an unsanctioned construct" is satisfied — the rejection
  stems from the sanctioned `USAGE DATA TAG 0` line (:77 ≡ LOCK:10).
- §5(b) **parse failure reproduced and logged**: yes — §3 (byte-identical to
  VERIFICATION.md's cabol block).
- **a6_confirmed: true.** (Verdict remains REVISE on F-1/F-2; CU-040-cabol w1-r1
  shows the same combination is coherent. After R-1/R-2 land and the controller
  re-runs the gate — the revision keeps the locked LINKAGE, so exit 1 at the
  TAG line is still expected — the recommended coverage state is
  `accepted-pending-route`.)

## 5. Exact corrections for the revise lane (fresh lane, notes attached; original lane never resumed — L-5)

**R-1 (fixes F-1, blocking).** Rewrite the PROCEDURE DIVISION to translate the
expressible subset per CBL-28(a), keeping the locked LINKAGE block (:76-103)
and the A1 header block exactly as they are (they are correct):

1. Add a `WORKING-STORAGE SECTION.` to the DATA DIVISION with WS-prefixed
   scratch (CBL-21), times as `PIC S9(18) USAGE COMP-5 VALUE 0` (CBL-22;
   attested FC05:40, CU-022:68): e.g. `01 WS-RANGE.` / `05 WS-FROM PIC S9(18)
   USAGE COMP-5 VALUE 0.` / `05 WS-TO PIC S9(18) USAGE COMP-5 VALUE 0.`
   (POSIX milliseconds; no unit shift — CBL-18.)
2. In `CHECK-VALIDITY-RANGE.`: `CALL "tx-valid-from" RETURNING WS-FROM` then
   `CALL "tx-valid-to" RETURNING WS-TO` (exact registry spellings,
   transform.ml:3571-3572; LD-C4 "CALL strings are exact values"; idiom per
   FC05:70, CU-022:134). Do NOT add USING params — both builtins take none
   (transform.ml:2695-2714 raise InvalidCallUsage otherwise).
3. Then the faithful re-check of .ak:50-54: `IF WS-FROM IS GREATER THAN OR
   EQUAL TO WS-TO` → `REJECT BECAUSE "<distinct literal naming the source's
   InvalidRange class, e.g. NORMALIZED RANGE LOWER BOUND NOT BEFORE UPPER>"` /
   `END-IF.` / `ACCEPT.` (word relational per CBL-13; `GREATER THAN OR EQUAL
   TO` is GRAMMAR §6-sanctioned and the `IS GREATER THAN` family is
   campaign-attested, CU-022:135-136 ruled legal by its w1-r1 review :348. The
   helpers' closure-honoring ±1 normalization makes WS-FROM/WS-TO exactly the
   source's resolved `lower`/`upper`, so `>=` reproduces `if lower >= upper →
   InvalidRange` with no strengthening, CBL-26 respected.) The current :126
   literal "VALIDITY-RANGE NORMALIZATION INEXPRESSIBLE" must go — it is false.
4. Update the numbered-arm comment (:107-125): keep the 5-arm source
   documentation; replace "No arm is decidable" (:120) with the true division —
   the finite–finite arm is decided by the two probes + comparison; the
   infinite-bound arms (Always/FromNegInf/ToPosInf) reject on the probes'
   runtime error (NegInf/PosInf bounds), a recorded forced tightening, not a
   classification; value-level class construction remains a gap.
5. Rewrite banner :37-68 to the true gap set: NormalizedTimeRange undeclarable
   (CBL-25) ✓ keep; 5-way value-level bound-type dispatch inexpressible ✓ keep
   (narrowed: no EVALUATE-able bound-type tag; `data-constr-*` destructuring is
   attested only on datum operands — do not attempt it on the context interval
   field); resolve_lower/resolve_upper are **explicitly materialized** by the
   two probe CALLs (transform_v3_helpers.ml:2099-2117) — delete "only
   implicitly"/"no construct reads the upper bound"/"no operand"; divergence
   record extended to BOTH infinite-bound directions (NegInf lower and PosInf
   upper reject; Phase 8 :364-366, :1218); generality narrowing recorded
   (source helper generic "for ValidityRange instances from any source",
   .ak:47-49; the gate binds the tx's own range).
6. Re-derive the net-acceptance sentence (banner :64-68) per CBL-28 for the new
   posture: accepts exactly the source's ClosedRange class; rejects InvalidRange
   faithfully; rejects Always/FromNegInf/ToPosInf → strictly stronger than a
   caller gating on the source's classification (whose three infinite classes
   are meaningful), and no longer "accepts nothing".

**R-2 (fixes F-2, blocking-as-record).** Correct the LIMITATIONS.md cabol
section (controller-assembled file; land with the revise round): :24 narrowed
(value-level classification inexpressible; runtime arm separation via probe
error semantics expressible); :25-26 replaced (resolve rules explicit via
`CALL "tx-valid-from"`/`CALL "tx-valid-to"`; re-check expressed by R-1); :27
extended to the PosInf-upper rejection; new entry for the generality narrowing
(.ak:47-49); :28 net relation re-derived per R-1.6; uncertainty 1 re-recorded
(rung (a) dissolves the reject-all-vs-bare-accept dilemma); uncertainty 2's
field-7 statement stays (verified correct, 0-based convention).

**R-3 (controller-owned, wave-wide; apply only if the integration gate normalizes per artifact):** :11 `lane: w1-cu-089-cabol`; :15 `AUTHOR. "W1-CU-089-CABOL".`; align :10/:16 date with the ledger convention chosen at the gate (F-3/F-4). Do not spend revise-lane effort here.

## 6. What passes and must NOT be regressed by the revision

- The locked LINKAGE block (:76-103) — LOCK byte-mirror; TxInfo tag 0/arity 16
  with TIME-RANGE at the 8th position; sanctioned FILLER skips including
  signatories and the Maybe-Datum slot (source has no datum; typing an OPTIONAL
  datum here would fabricate one); raw redeemer; Spending TAG 1/arity 2 with
  the 32-byte TxId + integer index TxOutRef (Phase 8 wire-boundary row).
- The A1 header block content (modulo F-3/F-4 tokens), the CBL-29 subject-choice
  disclosure with its dropped alternative (:30-35), and the banner's
  line-citation discipline — every `.ak` citation verified correct.
- The 5-arm source documentation in the procedure comment (:108-119) — accurate
  as it stands; only the decidability conclusion (:120-124) changes.
- Fixed-column discipline (CBL-02) — mechanically verified clean.
- VERIFICATION.md cabol block (exact reproduction) — the revision keeps the
  locked LINKAGE, so the controller's fresh gate run should again show exit 1
  at the TAG line; any different diagnostic must be re-logged.

## 7. Checks run this session (exact commands)

1. `shasum -a 256` — corpus source `.ak` → `6d8e3379…` ✓ matches ask/header/SOURCE.md/catalogue; artifact → `57e98444…` ✓ matches ask/coverage; LOCK → `e04afa5e…` ✓ matches style-guide pin; PHASE8 HTML → `454ed2ab…f9bf4` ✓ matches style-guide pin.
2. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol` → exit 1; first diagnostic byte-identical to VERIFICATION.md (§3). No build run (forbidden); binary used as-found.
3. `git merge-base --is-ancestor 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → empty; `git diff --stat 2c2700dcc..HEAD -- src/cps/transform.ml src/cps/transform_v3_helpers.ml` → empty (base-pin compiler parity).
4. Corpus source read IN FULL (`…/dab059406035/lib/aiken-design-patterns/validity-range-normalization.ak`, 77 lines); pinned `LICENSE` read (MIT, Copyright (c) 2024 Anastasia Labs; sha256 recorded in SHA256SUMS).
5. Compiler reads: `sed -n '2680,2760p' src/cps/transform.ml` (tx-valid-from/to doc + arity enforcement), `sed -n '3540,3585p' src/cps/transform.ml` (V3 ScriptContext probe registry, :3571-3572), `sed -n '2090,2185p' src/cps/transform_v3_helpers.ml` (closure-honoring ±1 effective-endpoint semantics; NegInf/PosInf runtime-error note; both lookups).
6. Authority reads: PHASE8-DESIGN-ACTIONS.html lines 355-375 (effective lower bound, infinite-lower rejection), 560-580 (FC01 shared effective-lower-bound rule), 598-620 (LD-C4 canonical builtin registry), 1210-1225 (FC01 wire boundary: TxInfo arity 16, opaque unused fields, raw redeemer, Spending tag 1/arity 2, 32-byte TxId + integer index; FC01 parity: +1 normalization, forbidden infinite lower bounds, valid infinite upper bounds). LOCK read in full (56 lines). `docs/CABOL - Formal Grammar Specification.md` §5-§6 read (:102-230: VALIDATE TIME-RANGE grammar :150; relational operators incl. GREATER THAN OR EQUAL TO; FUNCTION catalogue :205-215 — no interval-upper read there; CALL registry is the route per CBL-25/LD-C4).
7. Ledger reads (read-only): `grep -h "CU-089" corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (5 rows; cabol row: sha/lane/date/exit/state/diagnostic as cited); `grep -h "CC-0089" corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (category/license/expressible note); `waves/W1-selection.md:65,108` (row selection + "pure library module, not a spend validator").
8. Mechanical column check (awk) on the artifact: no tabs; no non-comment code starting left of column 8; every column-7 first-non-space character is `*`; no non-comment line longer than 72 columns (max 87 is the sha256 banner line 6, comment-only, sibling convention).
9. Precedent/idiom reads: FC05 `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:40,70-74`; CU-022 artifact `.cabol:60-75,125-145` (WORKING-STORAGE + locked LINKAGE + `CALL "tx-valid-to"` + word-relational reject); w1-r1 reviews CU-022-cabol (:38,48,348) and CU-040-cabol (verdict header, F-1 :120-155, F-3/F-4 :192-198, R-1..R-3 :221-238, A6 :250-256); seed attestations `hydra_channel.cabol:147,184`, `crowdsale_pool.cabol:119`, `htlc_swap.cabol:85` (grep).
10. Style authorities read in full: `REVIEW-RUBRIC.md`, `sections/cabol.md` (CBL-01..CBL-30 incl. v1.1).

## 8. What I did NOT check

- **No execution of the probe CALLs.** The pre-lock route rejects the locked LINKAGE at parse, so no compile/eval of `tx-valid-from`/`tx-valid-to` was possible in this session; their semantics are established from the base-pin-parity compiler source and doc comments (checks 3, 5), not from a run — the same caveat CU-022's lane recorded (uncertainty 5). The controller's post-revision gate remains parse-level; semantic parity rides on the shipped registry + the FC01-parity test record (Phase 8 :1218).
- No `dune build` / `make` (forbidden by the ask); `_build/install/default/bin/cabol` used as-found, and it ran.
- The other four language cells of CU-089 (.abas/.clog/.karda/.pascard) — out of scope; verdicts are per artifact. F-6 notes the posture spread for controller reconciliation only.
- The compiler's positional-plan goldens for the 16 TxInfo wire positions (Phase 8 "CABOL wire shape" tests) — I verified arity, order, and the LOCK mirror statically, not by executing the wire-shape suite.
- Translator provenance/bias control: the translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims only.
- Ledger integrity beyond the rows cited (no writes to any ledger; campaign.lock.json/units.jsonl/review-log.jsonl/STATUS.md untouched).
- catalogue completeness fields ("complete-source", test file existence at the pin) beyond the CC-0089 row itself.

## 9. Findings → class map (summary)

| Finding | Class | Blocking | Disposition |
|---|---|---|---|
| F-1 false inexpressibility claims → expressible InvalidRange re-check dropped; CBL-28(a) skipped on a false premise | 1 Fidelity | yes (repairable) | R-1 |
| F-2 record defects: false gap entries, missing PosInf-upper divergence, missing generality narrowing, stale net relation | 1/4 records | yes (lands with R-1) | R-2 |
| F-3 lane token `w1-cc-0089-cabol` vs coverage `w1-cu-089-cabol` | 5 Provenance | no | R-3 controller, wave-wide |
| F-4 date skew 2026-09-22 vs 2026-09-23 | 5 Provenance | no | R-3 controller, wave-wide |
| F-5 purpose/reviewer tokens | 5 observation | no | none |
| F-6 cross-language posture spread in the unit | observation | no | controller CBL-29 reconciliation |

Class scores: 1 Fidelity **FAIL→REVISE** · 2 Surface legality **PASS** · 3 Idiomaticity **PASS** · 4 Honesty **PASS (no REJECT ground; F-2 corrections)** · 5 License/provenance **PASS (F-3/F-4 notes)** · 6 Parse evidence **PASS**.

**VERDICT: REVISE — a6_confirmed: true.**
