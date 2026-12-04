# REVIEW — CU-028-cardano-foundation-template-price-bet-sc × cabol (W5 round 1)

- **Verdict: REVISE** (one class-3 finding; exact correction below)
- **a6_confirmed: true** (all locked-surface forms authority-sanctioned; parse failure reproduced and logged)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-29
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (W5 review round 1, plan T-21)
- **Reviewed artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol` (sha256 `65077cc5b453fb66b6954ffedf31c7bca053fb8d10076eb701c2b35fc89f7dd9`, re-verified this session)
- **Corpus source:** CC-0028, `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `pricebet/fullstack/scalus/PricebetValidator.scala` (sha256 `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329`, re-verified this session), MIT

---

## 1. Six rubric classes

### Class 1 — Fidelity (blocking): PASS

All 24 policy legs of `PricebetValidator.spend` traced; 21 exact, 3 gaps honestly
recorded, plus disclosed strengthenings. No silent simplification found; purpose
`spending` preserved (A9).

Leg-by-leg (source line → artifact line):

| Source leg | Artifact | Verdict |
|---|---|---|
| :54 datum.getOrFail | 263/277 `IS NOT OMITTED` + REJECT "DATUM MUST BE PRESENT" | exact |
| :55 redeemer decode | 264-274 `EVALUATE MATCHING REDEEMER` + WHEN OTHER | exact |
| :56 param PricebetConfig | WS-ORACLE-HASH `PIC X(28) VALUE SPACES` (158), banner 57-64 | CBL-30(3) disclosure |
| :57 findOwnInputOrFail | JOIN census==1 (293-297); WIN/TIMEOUT not consulting disclosed (banner 65-72) | disclosed |
| :62 player isEmpty | 284-289 tag==1 (None=Constr 1) | exact |
| :65-70 one continuation output | 300-305 count-tx-outputs-at-script==1 | exact (payment-cred-only, disclosed) |
| :73-79 value doubled | 310-318 sum probes + `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2` (identical to accepted CU-008:308) | exact; multi-input stronger disclosed (banner 141-143) |
| :82-85 inline continuation datum | probe inline requirement — verified in base-pin lowering | exact |
| :88 player isDefined | 324-330 tag==0 (Some=Constr 0) | exact |
| :89-90 joiner signs | 331-333 + `VALIDATE SIGNATURE OF WS-JOINER` (CU-008:267 identical) | exact |
| :93 owner unchanged | 335-340 EQUALS-BYTES | exact |
| :94 deadline unchanged | 342-347 int equality | exact |
| :95-99 RationalEq.equals | 352-367 cross products a·d==c·b | exact (verified vs Prelude.scala:239-241) |
| :103 player isDefined | 374-379 tag==0 | exact |
| :104-105 player signs | 380-383 | exact |
| :108 !isEntirelyAfter(deadline) | 388-391 tx-valid-from + F<=deadline | exact on finite bounds; infinite-bound corner disclosed (banner 103-110) |
| :110 referenceInputs.at(index) | 398-400 negative check only | gap disclosed (banner 84-99) |
| :111-115 oracle script credential | probe selects by script hash (405-406) | deviation disclosed |
| :116-126 beacon quantityOf==1 | dropped | gap disclosed (banner 73-83; inexpressibility verified — see checks) |
| :128-131 oracle inline datum | probe inline requirement (405-406) | exact |
| :133-138 timestamp in window | 410-413 F > timestamp | exact (verified vs Contexts.scala) |
| :140-145 rate > bet rate | 419-434 cross-product ordering | exact (verified vs Prelude.scala:208-209) |
| :149 owner signs | 442-443 | exact |
| :152 isEntirelyAfter(deadline) | 444-445 `IS AFTER` strict | exact (CU-008:375/CU-027:399 same helper spelling) |

Datum/redeemer/oracle encodings verified against the vendored scalus at
`repositories/scalus3/scalus/ea3f939bdc3b`: Option `Some`=Constr 0 / `None`=Constr 1
(Option.scala:15-18, "order of cases matters" note — banner citation exact);
`Rational` = Constr 0 [num, den] (Prelude.scala:190 + ToData.derived); Action
Join=0/Win=1(field 0 index)/Timeout=2 by declaration order; OracleState field 0
timestamp, field 1 exchangeRate (OracleValidator.scala:21-24 — banner citation exact).

**Beacon-gap posture adjudication (flagged for me in LIMITATIONS.md line 17):**
rung (a) expressible-subset on WIN is retained. I verified the gap is genuine —
the base-pin dispatch table (transform.ml:3571-3600 at `2c2700dcc`) exposes only
`read-reference-input-datum-field-{int,bytes,data}` as reference-input accessors;
no reference-input value probe exists, so `quantityOf` is inexpressible. The
posture matches accepted precedent (CU-008 AnnounceWinner, W2 r2) and CBL-28's
rung-(a) default, and the forgery exposure is disclosed in exactly the terms the
source's own comment states it (banner 78-83). No finding.

### Class 2 — Surface legality (blocking): PASS

- Locked LINKAGE forms are LOCK-attested line-for-line: `01 SCRIPT-CONTEXT USAGE
  DATA TAG 0` (204 ≡ LOCK:10), TX-INFO TAG 0 + 16 FILLER slots (205-223 ≡
  LOCK:11-29), `TIME-RANGE USAGE POSIX-TIME-RANGE` (213 ≡ LOCK:19), `SIGNATORY
  PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (214-216 ≡ LOCK:20-22),
  `REDEEMER USAGE DATA` (224 ≡ LOCK:31), SPENDING-INFO TAG 1 / SPENDING-REF
  TAG 0 / TX-ID BYTE-STRING / TX-INDEX INTEGER (226-229 ≡ LOCK:34-37),
  `PRICEBET-DATUM USAGE DATA TAG 0 OPTIONAL` with typed children (234-239 ≡
  LOCK:40-43 extended; named `USAGE DATA` datum children read via probes =
  accepted CU-110:277-280 shape).
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE (CBL-04); purpose stated in the
  banner (line 8). No mint forms / v3-pragma+FC04 composition issue (spending-only).
- All 13 probe CALL spellings present in the base-pin dispatch table
  (transform.ml:3571-3600): tx-valid-from, count-tx-{in,out}puts-at-script,
  sum-{in,out}put-value-at-script, read-output-datum-field-{int,bytes,data},
  read-reference-input-datum-field-{int,data}, data-constr-tag,
  data-constr-field-{int,bytes}. `FUNCTION EQUALS-BYTES` is GRAMMAR §6
  (Formal Grammar Specification line 210).
- `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 (bind)` /
  WHEN OTHER (264-274) = FC05:68-88 pattern + accepted CU-008:241-242 (empty
  bind parens precedent in 8 accepted units: CU-005/006/008/138/146/147/159/225).
- Fixed columns verified mechanically (236 col-7 comment lines, Area A at col 8,
  no tabs, no C-family operators outside comment banners). Four divisions, closed
  `END CONTRACT CU-028-PRICEBET.` (CBL-01).
- No invented syntax, no pseudo-imports, no embedded UPLC, no cross-language
  leakage (A7 clean).

### Class 3 — Idiomaticity (quality): ONE FINDING → REVISE

**F-1 (CBL-28; precedent CU-008 LIMITATIONS:44).** The cabol section of the
unit's `LIMITATIONS.md` (lines 7-17) carries the gap bullets and lane
uncertainties but **no explicit net-acceptance-relation sentence** ("weaker /
stronger / neither weaker nor stronger"). CBL-28 requires exactly that sentence
in *every* LIMITATIONS language section; accepted precedent CU-028's own family
anchor has it (CU-008 `LIMITATIONS.md:44`: "Net acceptance relation (CBL-28,
restated after the w2-r1 re-expression): weaker than the source on the token
legs, … exact on the … signature and fence legs …"), and three of the four
sibling sections in this very unit state one (pascard:28, karda:57, cardalog:73).
The content itself is not missing — the artifact banner states the full net
relation at `CU-028…cabol:134-147` — but the W5 artifact deviates from the
accepted LIMITATIONS convention without recorded justification (the ask's
precedent-consistency rule). No artifact-file change required.

**Exact correction (revise lane):** append to the `## cabol` section of
`examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/LIMITATIONS.md` the banner's net-relation sentence, e.g.:

> - Net acceptance relation (CBL-28): weaker than the source on the beacon leg,
>   the oracle-index selection leg, payment-credential-only address matching
>   (bounding JOIN's doubling when a second input shares the payment credential
>   under a different staking credential), and non-negative out-of-range oracle
>   indexes; stronger on the infinite-lower-bound corner of WIN's deadline fence
>   and on multi-input JOIN spends (census == 1); exact on the signature,
>   unchanged-field, doubling, timestamp and cross-multiplied rate legs, the
>   continuation and oracle inline requirements, and TIMEOUT (artifact banner
>   lines 134-147).

Everything else is idiomatic: numbered policy-step comments (CBL-23, FC04
style), verb-shaped paragraphs (CBL-20), WS- scratch naming and PIC conventions
(CBL-21/22), distinct REJECT reason literals per guard (CBL-07 — 15 distinct
literals), IS AFTER pinned per CBL-27 (CU-008:375 same-helper precedent).

### Class 4 — Honesty (blocking): PASS

Every testable companion claim audited true:

- VERIFICATION.md cabol block (exit 1, state parse-rejected-route-prelock,
  first diagnostic `error: [CABOL-SYNTAX-ERROR] …CU-028…cabol:204:36`) —
  reproduced this session byte-for-byte on the first diagnostic line.
- SOURCE.md header data all match the artifact banner and my own shasum runs.
- LIMITATIONS.md cabol claims 1-7 each verified against the base-pin
  implementation or vendored scalus (see checks): beacon inexpressibility, probe
  first-match selection, payment-credential-only matching, inline requirements,
  error-on-no-match, infinite-bound strengthening, lovelace selection via empty
  policy/name. The "no parse run by the lane" statement is consistent with the
  controller-owned VERIFICATION.md gate.
- Banner citations spot-checked exact: Option.scala:15-18, Prelude.scala:190,
  208-209, 239-241, Contexts.scala 253-267 (isEntirelyAfter at ~253-261),
  OracleValidator.scala:21-24.

No overstated fidelity, no missing limitation, no fabricated verification data.

### Class 5 — License/provenance (blocking): PASS

A1 header complete and correct in both the artifact banner (lines 1-12:
unit-id, corpus-row CC-0028, repo, pin, path, source-sha256, license MIT,
purpose spending, base-commit, date 2026-09-29, lane w5-cu-028-cabol, reviewer
queued) and SOURCE.md. Lane id matches the accepted `wN-cu-NNN-cabol`
convention (CU-008 `w2-cu-008-cabol`, CU-056 `w4-cu-0056-cabol`, CU-013
`w3-cu-0013-cabol`). `reviewer: queued` is correct for a first review round
(CBL-30(1)). MIT is permissive — A8 clean; no scalus source text reproduced.

### Class 6 — Parse evidence (blocking): PASS

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol:204:36
… Error: Unknown keyword '0' … (at 01 SCRIPT-CONTEXT USAGE DATA TAG 0.)
EXIT=1
```

First diagnostic line identical to VERIFICATION.md:14; exit 1 identical. The
failing construct is the locked `TAG 0` form (LOCK itself rejects the same way
at 10:36 per the style guide's A6 caveat) — evidence, not a defect.

**A6 determination:** a6_confirmed = **true**: every locked-surface form used is
LOCK/FC/style-guide/dispatch-table sanctioned, and the parse failure is
reproduced and logged. On ACCEPT after revision the row is
*accepted-pending-route*.

---

## 2. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` artifact → `65077cc5…f7dd9` (matches ask); corpus source →
   `30ea79f6…6c329` (matches ask + SOURCE.md + banner).
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   above (A5/A6 reproduction).
3. `git show 2c2700dcc…:src/cps/transform.ml` — all 13 probe CALL names in the
   dispatch table (lines 3571-3600); read wrappers for the datum-field probes at
   3236-3330.
4. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` —
   `read_reference_input_datum_field_lookup` (2681-2800): walks referenceInputs,
   matches address **field 0** (payment credential) ScriptCredential hash
   equality, **first match wins**, datum tag must be 2 (inline) else
   `mk_error "matched reference input lacks inline datum"`, empty walk →
   `mk_error "no reference input found at expected script-hash"`;
   `sum_output_value_at_script_lookup` (4019-4100): same credential match,
   sums `value_of_asset_lookup`; `value_of_asset_lookup` (586-609): policy-key
   lookup → empty bytestrings select lovelace; `valid_from_lookup` +
   `bound_effective_endpoint` (2128-2162): effective lower bound (closed b→b,
   open b→b+1), `PHeadList` on the Extended fields errors on a non-finite bound
   — the banner's infinite-bound claim holds in mechanism.
5. Vendored scalus reads (corpus, read-only): Option.scala:15-18;
   Prelude.scala:190, 208-209, 239-241; v1/Contexts.scala ~253-261
   (isEntirelyAfter: finite inclusive → t<from, exclusive → t<=from, non-finite
   → false); OracleValidator.scala:21-24.
6. Precedent greps over accepted units (CU-005/006/007/008/013/040/050/056/084/
   110/138/146/147/159/213/225): `WHEN CONSTR 0 ()`, `PIC X(1) VALUE x""`,
   WS-level `USAGE DATA`, `COMPUTE … * …` (CU-008:308 identical line),
   `IF NOT FUNCTION EQUALS-BYTES(`, `CALL … USING X OF Y` (CU-027/CU-110),
   `VALIDATE SIGNATURE OF WS-…`, `IS AFTER` for isEntirelyAfter
   (CU-008:375/382, CU-027:399), AUTHOR/lane-id conventions, and CU-008's
   IF-datum-guard → EVALUATE MATCHING REDEEMER dispatch (CU-008:239-242).
7. GRAMMAR §6 catalogue: `EQUALS-BYTES` at Formal Grammar Specification:210.
8. Mechanical layout check: col-7 comments / Area A col 8 / no tabs / no
   C-family operators outside comment banners.
9. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` →
   `e04afa5e…e379e3c` (style-guide pin re-verified).

## 3. What I did NOT check

- No compilation or execution of the artifact (forbidden: no dune build/make);
  route behavior assessed only via the parse gate and by reading the base-pin
  lowering code — the probes' runtime semantics were verified by code reading,
  not by running compiled output.
- The four sibling-language artifacts of this unit (separate dossiers).
- The translator self-report (not in the repo; not requested, per bias control).
- Campaign ledgers, W5-selection, coverage rows (out of bounds for a reviewer).
- `dune exec cabol -- parse` variant: VERIFICATION.md names it but executes via
  the same `_build/install/default/bin/cabol` snapshot I ran; I did not invoke
  dune itself (forbidden).

## 4. Verdict

**REVISE** — single class-3 finding F-1: add the CBL-28 net-acceptance-relation
sentence to the cabol section of the unit's LIMITATIONS.md (exact text
supplied above). The `.cabol` artifact itself requires no change: fidelity,
surface legality, honesty, provenance and parse evidence all pass, and every
deviation from the source is recorded in the terms the rubric demands. After
F-1 is applied in a fresh revise lane, the artifact is ACCEPT /
accepted-pending-route material on this reviewer's evidence.
