# Senior review — W7 round 1 — CU-118-smart-contracts-for-ai-inference-payments x cabol

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the base-commit route rejects the sanctioned locked surface)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution (AGENTS.md); date 2026-09-30.
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.cabol`
- Corpus source of record: unboundedmarket/Smart-Contracts-for-AI @ 85fd9d2bf2632e517fcfc701291a37e3a7c84bf0, `onchain/contract.py`.

## Hashes (run by me this session)

```
$ shasum -a 256 <artifact> <corpus source>
947bb0a89dd9e005a2ce71681e421a4a04e0be770c2df6ff4b765d9bfd3f97c2  .../CU-118-smart-contracts-for-ai-inference-payments.cabol
b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017  .../repositories/unboundedmarket/Smart-Contracts-for-AI/85fd9d2bf263/onchain/contract.py
```

Artifact sha256 matches the ask's expected value; source sha256 matches the corpus row's
expected b11f066a…e2017. Source read in full (180 lines).

## Class 1 — Fidelity (blocking): PASS

All three redeemer arms trace leg-for-leg against `contract.py` (read in full):

- **Datum/redeemer shapes.** SubscriptionDatum = Constr 0 with the eight positional fields in
  source order (contract.py:43-52; no explicit CONSTR_ID → 0), rendered as
  `03 SUBSCRIPTION-DATUM USAGE DATA TAG 0 OPTIONAL` with children `OWNER-PKH`/`MODEL-OWNER-PKH`
  `PIC X(28) USAGE PAYMENT-KEY-HASH`, `NEXT-PAYMENT USAGE DATA TAG 0` wrapping
  `NEXT-PAY-TIME USAGE POSIX-TIME` (opshin FinitePOSIXTime = Constr 0 [time]),
  `PAYMENT-INTERVALL`/`PAYMENT-AMOUNT USAGE INTEGER`, `PAYMENT-TOKEN USAGE DATA TAG 0` wrapping
  `TOKEN-POLICY PIC X(28)`/`TOKEN-NAME PIC X(32) USAGE BYTE-STRING` (Token = Constr 0
  [policy_id, token_name]), `IS-PAUSED USAGE DATA` (bool kept as Data; the code decodes the tag),
  `PAUSE-START USAGE DATA TAG 0` wrapping `PAUSE-START-TIME USAGE POSIX-TIME`. Redeemer union
  (contract.py:8-40) dispatched by `EVALUATE MATCHING REDEEMER` — Constr 0 (two int binds),
  Constr 1 (), Constr 2 (one Data bind), `WHEN OTHER REJECT "INVALID REDEEMER"` for the source's
  `assert False` (contract.py:178-179). Spending datum required: `IF SUBSCRIPTION-DATUM IS
  OMITTED REJECT` — the source's typed-datum decode posture.
- **UpdateSubscription (contract.py:68-73).** Owner signature only — `VALIDATE SIGNATURE OF
  OWNER-PKH OF SUBSCRIPTION-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact:295-297). Exact;
  no strengthening, no weakening.
- **UnlockPayment (contract.py:75-116), in source order.** Selection (78-79) → stand-in census;
  (1) model-owner signature (82-85) → artifact:321-323; (1.5) `assert not datum.is_paused` (88)
  → `data-constr-tag` on IS-PAUSED, reject unless tag = 0 = false (artifact:328-334); (2)
  `after_ext(valid_range, next_payment_date)` (91-92) → `VALIDATE TIME-RANGE … IS AFTER
  WS-NEXT-PAY-TIME` (artifact:340-344) — **strictness verified by me against the corpus's own
  helper**: `onchain/utils.py:3-22` — `compare_upper_lower_bound` returns 1 (True) for
  payment_time < lower.limit, and on equal limits only when the lower bound is open, i.e. exactly
  "payment_time < effective lower bound"; the compiler's `ValidateTimeAfter` implements "accepts
  iff deadline < effective start" with closed→b / open→b+1
  (src/cps/transform_validate.ml:55 and the bound-closure decoding comment at :38-62). The two
  agree on every finite arm, including the equal-and-closed reject and the open-bound accept.
  (3) `output_amount > input_amount - payment_amount` (95-100) → COMPUTE WS-MIN-AMT = WS-IN-AMT
  − WS-PAYMENT-AMOUNT, reject when WS-OUT-AMT ≤ WS-MIN-AMT (artifact:350-368) — strict `>`
  preserved. (4)/(5) the source's dead computation: contract.py:103-116 computes
  new_payment_date and a full expected SubscriptionDatum and resolves output_datum but **never
  asserts their equality** — the artifact runs exactly the resolution probe
  (`read-output-datum-field-data`, artifact:377-379) and no comparison follows. Preserved as
  written, disclosed in banner (artifact:95-103) and LIMITATIONS line 14. This is the most
  fidelity-sensitive spot in this source and it is handled correctly (A2 no-strengthening).
- **PauseResumeSubscription (contract.py:118-175), in source order.** Model-owner signature
  (121-124) → artifact:388-390; inputs[0]/outputs[0] (127-128) → census stand-in (disclosed);
  current_time = raw validity lower bound (131) → `CALL "tx-valid-from"` (artifact:435) with the
  one-tick normalization corner disclosed (banner:87-94, LIMITATIONS line 10 — verified the
  corner is real: the compiler normalizes the effective endpoint closed→b / open→b+1,
  transform_validate.ml:41-43); pause fork decodes the redeemer bool by tag with an explicit
  non-bool reject (artifact:439-457; disclosed LIMITATIONS line 15 — same accept set as the
  source's typed decode, different failure path); pause arm: not-already-paused (135), next
  unchanged, paused tag 1, start = now (137-146) → artifact:448-453; resume arm: must-be-paused
  (149), duration = now − start, next += duration, tag 0, start = 0 (147-166) →
  artifact:463-471; whole-record output-datum equality (169-170) decomposed into the same eight
  per-field comparisons (artifact:478-549) — CBL-25 bars whole-record equality, CBL-07 the
  per-leg reason split, both cited in LIMITATIONS line 13; funds-unchanged equality (173-175) →
  artifact:554-562. Every source line citation in the banner and LIMITATIONS was checked against
  the source read and is accurate.
- **Purpose.** `assert isinstance(purpose, Spending)` (contract.py:66) → TAG 1 on SPENDING-INFO
  as the one purpose declaration, no SCRIPT-PURPOSE emitted (the only occurrence of the string
  "SCRIPT-PURPOSE" in the artifact is the banner comment at artifact:46 saying it is *not*
  emitted) — LD-C3/CBL-04 compliant; purpose never swapped (A9).

Stand-ins are all in the stronger direction and all recorded (LIMITATIONS lines 9-12): ==1
census for redeemer-indexed / positional selection; inline-only output-datum reads
(hash-witnessed datums reject — CU-128 note verified to exist: CU-128 LIMITATIONS cabol section,
"the artifact reads INLINE only (fail-closed)"); PosInf-lower-bound corner of the time fence
(the helper passes, the locked view's finite-endpoint decode errors — mechanism verified in
transform_validate.ml:38-62; the analogous PosInf-upper corner is recorded at CU-089
LIMITATIONS:27 / CU-089 .cabol:65-68). The net acceptance relation sentence required by CBL-28
is present and correct (banner:114-124), including the honest "neither weaker nor stronger"
corner on open lower bounds.

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned; nothing invented; no cross-language leakage.

- Locked LINKAGE skeleton is byte-pattern identical to LOCK
  (test/family/locked_fc01/family_vesting_claim.cabol:10-37): `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.`, sixteen TxInfo slots as `FILLER USAGE DATA. *>`
  comments, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `03 SIGNATORY PIC X(28) USAGE
  PAYMENT-KEY-HASH OCCURS DYNAMIC.`, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA
  TAG 1.` with `SPENDING-REF USAGE DATA TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` /
  `TX-INDEX USAGE INTEGER`, `… USAGE DATA TAG 0 OPTIONAL` datum. CBL-09/FAM-2/LD-C3.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER` — CBL-15 (FC05:68-88); empty bind
  list `WHEN CONSTR 1 ()` has prior-artifact precedent (grep across the corpus tree).
- `VALIDATE SIGNATURE OF x OF <datum> USING TX-INFO OF SCRIPT-CONTEXT` — LOCK:48-49, CBL-17.
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER <ws>` — CBL-18/CBL-27 strict
  family; accepted precedent CU-005 .cabol:143, CU-041 .cabol:85, CU-057 .cabol:284 (all
  verified by grep this session).
- All 11 CALL spellings exist in the compiler's builtin table
  (src/cps/transform.ml:3614,3616-3618,3625-3628,3640-3643): tx-valid-from,
  count-tx-inputs-at-script, count-tx-outputs-at-script, sum-input-value-at-script,
  sum-output-value-at-script, read-output-datum-field-{int,bytes,data},
  data-constr-{tag,field-int,field-bytes}. The banner's citation "documented for Data fields of
  LINKAGE records, src/cps/transform.ml 3636-3643" is accurate — I read those lines; the
  comment there says exactly that.
- `FUNCTION EQUALS-BYTES` is in the grammar catalogue (docs/CABOL - Formal Grammar
  Specification.md:210) and implemented (src/blaster_operand_internal.ml:301,
  src/cps/transform_expr.ml:1150); `IF NOT FUNCTION EQUALS-BYTES(` multi-line shape has
  multiple prior-artifact precedents.
- `05 WS-… USAGE DATA.` working-storage Data scratch: precedent CU-013 .cabol:151.
- `CALL "data-constr-field-int" USING <qualified OF datum> 0 RETURNING …`: precedent CU-027
  (`USING EXCHANGE-RATE OF PRICEBET-DATUM 0`), the exact pattern the banner cites.
- `PIC X(28) VALUE SPACES` deferred-initialization parameter: CBL-30(3) verbatim (CU-084
  precedent).
- Layout: no tabs (grep count 0), no trailing whitespace (grep count 0), every full-line
  comment has `*` at column 7, every non-comment line starts at column 8+ (awk column audit) —
  CBL-02. Four divisions in order, closed by `END CONTRACT CU-118-AI-INFERENCE-PAYMENTS.`
  (artifact:564) — CBL-01.

**Route behavior is not the legality test (per the ask):** my parse run rejects at artifact:199:36
— `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — with `Error: Unknown keyword '0'`, the *same*
sanctioned locked form whose identical rejection of LOCK at 10:36 the style guide itself
documents (sections/cabol.md "Surface-baseline caveat", checks-run section). Evidence, not a
defect.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like the campaign's accepted corpus artifacts and the FC canonical set: banner with
numbered policy-step comments (CBL-23; the (1)/(1.5)/(2)/(3)/(4)(5) numbering mirrors the
source's own step comments contract.py:81-105), distinct REJECT reason literals per leg (CBL-07),
WS- prefixed scratch (CBL-21), PIC conventions X(28)/X(32)/S9(18) COMP-5 (CBL-22), verb-shaped
paragraph names VALIDATE-SUBSCRIPTION / VALIDATE-UNLOCK-PAYMENT / VALIDATE-PAUSE-RESUME /
VALIDATE-UPDATE-SUBSCRIPTION (CBL-20), CONTRACT-ID derived from the unit id (CBL-20),
PERFORM-paragraph sub-checks (CBL-16). Every convention the banner cites as precedent exists:
census idiom (CU-007/008/011/013/023/024/027/028), bind pattern (CU-013/043), strict IS AFTER
family (CU-005/041/057), EQUALS-BYTES (CU-007/008/013/023/027). No deviation from accepted
precedent without justification.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md was audited; none overstated, none missing:

- Provenance: source sha256 re-verified by me (match). Lane's "provenance verified: yes" holds.
- after_ext strictness claim: verified against utils.py:3-22 (exact lines cited by the banner).
- transform.ml 3636-3643 citation: verified by reading those lines.
- All 11 CALL spellings: verified present in the builtin table.
- CU-089 note (infinite-bound corners) and CU-128 note (inline-only datum reads): both exist in
  those units' records as cited.
- The lane honestly recorded that it ran no parse/build (LIMITATIONS cabol uncertainties) and
  lists its actual static checks; the controller's VERIFICATION.md records the mechanical gate
  instead — consistent division of labor, no fabricated data.
- LIMITATIONS.md cabol section records every stand-in with its direction (stronger /
  one-tick-corner / inline-only), the preserved source defect, and the CBL-28 net-acceptance
  sentence. No missing limitation found: the four deviations I could independently identify
  (census, tx-valid-from normalization, inline-only datum reads, byte widths) are all present.
- The PosInf-lower corner is disclosed conservatively as a forced tightening; the mechanism
  (finite-endpoint decode of an infinite Extended errors) is the same one CU-089 recorded for
  the PosInf-upper corner, and the compiler comment I read supports it. Not overstated.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:1-12) carries every A1 field: unit-id, corpus-row CC-0118, source-repo,
source-commit, source-path, source-sha256, license GPL-3.0 (verbatim, as the ask gives it —
this is a user-ruling W7 promotion row and the ruling is disclosed, not judged here),
purpose spending, base-commit, date 2026-09-30, lane `w7-cu-0118-cabol` (matches the accepted
wave convention — w1-cu-0089-cabol, w2-cu-011-cabol verified by grep), reviewer `queued` —
correct for a first-round artifact per the ask (this unit's cabol cell has not been through an
 earlier review round). SOURCE.md repeats the fields and adds the license-exception disclosure.
IDENTIFICATION carries CONTRACT-ID / AUTHOR / DATE-WRITTEN per CBL-03.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`dune exec cabol -- parse <artifact>` via
_build/install/default/bin/cabol), exit 1, mechanical state parse-rejected-route-prelock, and
the first diagnostic line (truncated). **Reproduced by me**, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse <artifact>
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.cabol:199:36
… 01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
  Error: Unknown keyword '0'
EXIT=1
```

Exit matches (1); the recorded diagnostic matches the reproduced first line (truncated form);
the rejection point is the sanctioned locked form (A6(a)) and the failure is reproduced and
logged (A6(b)).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned by LOCK,
the style guide (CBL-09/12/15/17/18/22/27/30), the FC canonical set, or accepted prior-wave
artifacts (each verified above); the only rejected construct class is the tagged-LINKAGE family
whose pre-lock rejection the style guide itself documents for the locked fixture. (b) The parse
failure is reproduced by me this session and is logged in VERIFICATION.md.

## What I did NOT check

- Route behavior beyond `parse` (no compile/deploy; the ask forbids builds and I ran none —
  `dune`/`make` never invoked).
- The sibling-language cells of this unit (.abas/.clog/.karda/.pascard are other lanes' cells,
  out of scope for this per-artifact verdict; the unit's cross-language posture split — cabol
  expressible-subset faithful vs siblings fail-closed — is the expected per-surface
  expressibility outcome and a controller reconciliation item per the ask, not a per-cell defect).
- The opshin runtime semantics beyond what the pinned repo's own files state (contract.py,
  utils.py read in full; onchain/ directory otherwise unread except utils.py).
- Whether the campaign ledgers (coverage.jsonl etc.) already carry this row — ledger state is
  the controller's record, explicitly out of my write scope.
- The style-guide pin shasums for LOCK/AUTH HTML (the guide's own checks-run section records
  them; I did not re-hash the HTML authority — LOCK itself I read and compared form-by-form).

## Reviewer identity

GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — fourth
review-provider substitution per the user's 2026-09-28 direction recorded in AGENTS.md.
