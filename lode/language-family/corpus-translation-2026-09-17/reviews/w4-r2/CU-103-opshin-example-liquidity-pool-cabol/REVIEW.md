# REVIEW — CU-103-opshin-example-liquidity-pool × cabol (W4 round 2, FINAL)

- **Verdict: ACCEPT (accepted-pending-route per plan A6).** a6_confirmed:
  true — every locked-surface form the artifact uses is authority-sanctioned,
  and the pre-lock parse rejection is reproduced by me and logged in
  VERIFICATION.md. All three round-1 corrections applied exactly; the fresh
  six-class scoring below found zero new findings. FINAL at this round per L-5.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md). Date 2026-09-28; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 2 (campaign plan
  T-21/L-5).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.cabol`
  (sha256 `db3d1d2f45ee4dbb515a9e5c87718136d505d8eac203452d79bca87d15c3c33d` —
  verified by me with `shasum -a 256`, matches the ask; 369 lines, read in
  full; identical to the committed HEAD copy, sha re-verified).
- **Corpus source of record:** `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py`
  (sha256 `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9` —
  verified by me, matches the pin; read in full, 643 lines).
- Verdict formed from the artifact, the corpus source, the style authorities
  (style guide `sections/cabol.md` read in full, LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol` sha256
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  re-verified by me and read in full; FC05 and the FC03 conventions read;
  grammar spec productions checked; accepted prior-wave artifacts read) and my
  own runs — never from any translator self-report (bias control, plan §9).
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
  controller-assembled claims, audited against reality, credited as nothing else.

## Round-1 corrections — verification on the current bytes

- **F1 (false "no locked spelling (CBL-25: integers only)" claim): applied-exactly.**
  Banner bullet re-grounded at .cabol:121-129 in exactly the prescribed reword
  ("decimals/floating point are banned (CBL-25); integer arithmetic incl.
  division is grammatical but has no reachable operands here"), and
  LIMITATIONS.md:11 carries the same corrected grounding. Residue grep for
  `no locked spelling|integers only|floor/ceil (137-149)` over both files:
  zero hits. I re-verified the corrected claim's two legs myself: CBL-25's
  bullet bans "Floating point / decimals" only (sections/cabol.md:264-265),
  and division is grammatical — `<compute-statement> ::= COMPUTE …` and
  `<term> ::= <factor> { ( * | / ) <factor> }` at docs/CABOL - Formal Grammar
  Specification.md:143,196 (sed-printed by me). The unreachable-operands and
  absent-whole-Value-algebra grounds verified below (checks 6-7).
- **F2 (citation drift against the pin): applied-exactly.** Banner :111 now
  cites `transform.ml 2645-2648` and LIMITATIONS.md:9 `transform.ml:2645-2648`;
  banner :38 now cites `std/fractions.py 31-34`. Residue grep for
  `2686|fractions.py 22-25`: zero hits. Both citations verified against the
  pin by me: `git show 2c2700dcc…:src/cps/transform.ml` sed-print 2640-2655
  shows the `OpInteger`-only match with `Error.raise … "value-of-input-asset N
  must be an integer literal"` at pin lines 2645-2648 (outputs twin at
  2611-2614); the pinned `opshin/std/fractions.py:31-34` is the `Fraction`
  class with `CONSTR_ID = 1` at :32 (:23-25 is the import block).
- **F3 (precedent attributed to same-wave sibling CU-010): applied-exactly.**
  Banner :152-154 and LIMITATIONS.md:19 now cite CBL-22 only. Grep for
  `CU-010` over both files: the single hit is .cabol:15
  `AUTHOR. "W4-CU-0103-CABOL"` — the unit-id substring, not a CU-010 reference.
- **Revision scope check:** `git diff 7d4a1a0ee HEAD -- <unit dir>` shows the
  .cabol changes are exactly the three corrections above (banner comment lines
  only); DATA DIVISION and PROCEDURE DIVISION are byte-unchanged, so the
  revision could not and did not introduce code-level defects. (The same diff
  shows the pascard :593-595 wording corrected per round-1's cross-language
  observation — out of my lane, noted only.)

## Six rubric classes, scored afresh

### 1. Fidelity (blocking) — PASS

Source read in full (643 lines). Every policy-bearing element traced or
recorded; the total-rejection posture is the recorded CBL-28(b) rung, not a
silent simplification:

- **Purpose: spending** — source asserts `isinstance(purpose, Spending)`
  (:604-607, called :615); artifact header `* purpose: spending` (:8) +
  `02 SPENDING-INFO USAGE DATA TAG 1.` (:246) as the one purpose declaration
  (LD-C3); grep `SCRIPT-PURPOSE` → only the explaining comment :29 (CBL-04
  locked-surface rule). Dead `get_minting_purpose` (:598-601, never called)
  recorded at :26-28.
- **Datum required** — `own_datum_unsafe` (:618) → `IF POOL-DATUM IS NOT
  OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:281, :334-335),
  the LOCK:47 form.
- **Redeemer dispatch** — PoolAction (:287-323) with opshin CONSTR_IDs
  Swap=1/Add=2/Remove=3/Upgrade=4; `EVALUATE MATCHING REDEEMER` (:282) with
  `WHEN CONSTR 2/3/1/4` in the matching field arities (4/4/5/3 binds at
  :283-322, verified against :288-320 field lists) and `WHEN OTHER REJECT
  "UNKNOWN REDEEMER"` (:330-332) for `assert False` (:642-643).
- **Sign guards, correctly oriented** — Add `delta_token_a > 0` (:364) →
  `IF AD-DEPOSIT-A IS NOT GREATER THAN 0 REJECT` (:290-293); Remove
  `delta_liquidity_token < 0` (:383) → `IS NOT LESS THAN 0` (:301-304); Swap
  `delta_token > 0` (:454) → `IS NOT GREATER THAN 0` (:314-317).
- **License gate (:333-345) — recorded gap, each step verified by me at the
  pin:** literal-index requirement (transform.ml:2645-2648, my extraction);
  no probe enumerates an input Value's asset names (I printed the pin's full
  probe dispatch table ~3566-3609: value-of-{output,input,mint}-asset,
  value-spent-of-asset, tx-valid-{from,to}, count-/sum-*, read-*-datum-field-*,
  count-signatures-in, data-constr-*, data-equals — no such probe); no slice
  byte-op (pin table 3552-3561: and/or/xor/complement/shift/rotate/test-bit/
  write-bit/replicate/cons — no take/drop/slice); `bytestring-to-integer`
  EXISTS (pin 3564) and the artifact says "stays unreachable" (:114-115), not
  "absent" — accurate; `before_ext` spellable (CBL-27) but operand-less
  (:116-117) — accurate, `tx-valid-to` is in the probe table but the expiry
  operand is unreachable per the above.
- **x-y-k / fee math (:362-398, :462-489) — recorded gap, now correctly
  grounded post-F1:** reserves are the own input's token amounts (:156-160)
  at a redeemer-driven index (unreachable per the literal-index limit);
  whole-Value add/subtract/compare (:24-134) has no surface form. Banner
  :121-129, LIMITATIONS.md:11.
- **LP mint checks** — `check_mint_exactly_n_with_name` (:35-43) KeyError
  aspect restated as the top-level presence census (CHECK-LP-MINT-PRESENT
  :338-353; the accepted CU-084 spending-side form — I read CU-084 .cabol:8
  `purpose: spending`, :67 the identical `03 MINT-VALUE USAGE DATA MAP-OF
  BYTESTRING TO DATA.`, :98 the identical census), exact-n/arity/inner-map
  gaps recorded (:130-133, LIMITATIONS.md:12); `check_mint_exactly_nothing`
  (:46-55) → CHECK-LP-NOT-MINTED via `CALL "value-of-mint-asset" USING
  LP-POLICY LP-NAME RETURNING WS-LP-MINTED` (:362-367, the CU-012:277-279
  form — I read those lines), with the zero-quantity-entry corner disclosed
  as diagnostic-only (:155-160, LIMITATIONS.md:16) — the disclosure's
  analysis is correct: the source is a name-presence test (:52-55), the probe
  reads 0 either way, every affected leg still rejects.
- **Output restatement / upgrade (:427-437, :513-524, :527-595) — recorded
  gaps** (:134-145, LIMITATIONS.md:13-14); the tally is the source's own dummy
  (:203-221 returns an all-Nothing PoolUpgradeParams, CONSTR 106 at :194,
  proposal_id = last_applied + 1) and the banner records it as pinned
  (:75-78); the :593-595 value-non-decrease quirk is read correctly (:80-83)
  — I verified the source text: :593-595 is a tuple expression (missing
  `assert`) so the message is inert, but the call executes and the helper's
  internal asserts (:30-32) enforce the check.
- **check_integrity (:617, :619, :553)** — recorded as structural self-checks
  subsumed by the tagged boundary decode (:52-54, LIMITATIONS.md:18); does not
  overclaim equivalence.
- **No signer gate / no validator parameters** in the source (:610) → no
  VALIDATE SIGNATURE, no CBL-30(3) placeholder (:55-57) — consistent.
- **Net acceptance relation** — "accepts nothing — strictly stronger than the
  source" (:167-175, LIMITATIONS.md:20): verified — grep `ACCEPT` over the
  artifact hits only banner prose (:174, :278), no ACCEPT statement exists;
  every EVALUATE arm ends in REJECT (11 REJECT literals, all distinct —
  CBL-07); the CBL-28 net-relation sentence is present. Rejection-precedence
  deviation disclosed as diagnostic-only (:161-165, LIMITATIONS.md:17) —
  correct, acceptance is empty either way.

### 2. Surface legality (blocking) — PASS

Every form attested; nothing invented; no cross-language leakage in code:

- LOCK-verbatim tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:219 =
  LOCK:10), `02 TX-INFO USAGE DATA TAG 0.`, `03 FILLER USAGE DATA. *> …`
  inline tails, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA
  TAG 1.`, `03 SPENDING-REF USAGE DATA TAG 0.`, `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.`, `04 TX-INDEX USAGE INTEGER.`, `03 … USAGE DATA TAG 0
  OPTIONAL.`, `IF … IS NOT OMITTED` — I read LOCK in full; the 16-slot TxInfo
  positional layout with LOCK's exact per-slot comments (:221-240) matches
  LOCK:12-29 with the mint slot typed instead of FILLER (CBL-09 "type the
  fields you use"). Indentation matches LOCK's 3-space-per-level convention
  (01@col 8, 02@11, 03@14, 04@17; the 05/06 depths extend it uniformly).
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (:229) + census
  `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE` (:346,
  exactly 73 columns — awk-verified) — accepted CU-084 spending-side form
  (see above) and CU-104. Lane uncertainty (2) stays resolved by CU-084;
  unchanged by the revision, as it should be.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` on
  REDEEMER — FC05:68-88 (read by me) + CU-012:255 (matching on REDEEMER
  specifically). Per-arm WS-BIND groups — FC05:44-56. `USAGE DATA` bind leaf
  among COMP-5s — CU-012:184 (`05 WD-DON-INDICES USAGE DATA.`). Word
  relationals — CU-012:273 (`IS NOT GREATER THAN`). `ADD 1 TO` + `PIC 9(2)`
  counters — FC03 convention (CBL-21 DO quote) + CU-084:98 census. `CALL
  "value-of-mint-asset" … RETURNING` with bare datum-leaf operands —
  CU-012:277-279; the level-06 bare-reference depth is disclosed as lane
  uncertainty (1), follows CU-012's bare level-04 idiom, names are unique,
  and no authority contains a counter-rule. `PIC X(28)` policy ids, `PIC
  X(32)` tx-id, `S9(18) COMP-5` amounts — CBL-22.
- WS-POLICY-HITS `PIC 9(2)` cannot overflow: map keys are unique so the LP
  policy appears at most once (hits ∈ {0,1}); the census runs at most once
  per invocation (one arm, then reject) — the banner's "no reset needed"
  (:209-210) is sound.
- Layout: zero tabs (awk); all full-line comments `*` exactly at col 7 (awk);
  divisions/paragraphs/01-items at col 8 (Area A), sentences col 12+
  (awk listing); longest line 87 cols at :6 (the sha256 line) — the accepted
  CU-012/CU-104 convention.
- No FC04 minting forms, no `MINTING-POLICY-OF`/`MintsExactlyOne`/
  `AuthoritySpent` (grep 0); no host-language paths or C-family operators in
  code (the sole grep hits at :62-63 are the banner quoting the source's
  Python, which is the documentation idiom, not leakage); no imports, no
  embedded UPLC (A7 clean).
- **Parse rejection is A6 evidence, not a defect** — my reproduction (below)
  fails at :219:36 on the LOCK-attested `USAGE DATA TAG 0` form with
  `Error: Unknown keyword '0'`, the same text/column the style guide
  documents for LOCK itself at 10:36 (sections/cabol.md §Surface-baseline
  caveat).

### 3. Idiomaticity (quality) — PASS

Reads like the canonical set: FC05-style long banner documenting datum and
redeemer shapes (:32-57), numbered policy steps (:272-280), CU-012 banner
conventions, verb-noun paragraphs (VALIDATE-POOL-ACTION, CHECK-LP-MINT-PRESENT,
CHECK-LP-NOT-MINTED), WS- scratch prefixes (CBL-21), distinct REJECT literals
per branch (CBL-07). All precedent citations now sit inside the accepted set —
I verified each verdict header myself: CU-040 cabol ACCEPT (w1-r2, "final
round", a6 true), CU-012 cabol ACCEPT (w2-r1, a6 true), CU-084 cabol ACCEPT
(pilot-r2), CU-104/CU-107 cabol reviewed in w3-r1 with no w3-r2 cabol dossier
(round-1 confirmed both ACCEPT; the w3-r2 listing shows cabol absent, i.e. no
revise was needed). The banner's "Expressibility basis (CU-040 round-1 F-1
form)" cites an accepted W1 artifact's review-prescribed form — legitimate
precedent. No non-idiomatic-but-legal constructs remain to flag.

### 4. Honesty (blocking) — PASS

The three round-1 documentation defects are fixed exactly (see corrections
section — each re-audited against reality, not against the round-1 text).
Beyond them: no overstated fidelity (the net acceptance sentence is exact and
I verified no ACCEPT statement exists); no missing limitation (every source
leg I inventoried — license gate, math, exact-n mint, output restatement,
upgrade tally, index plumbing, surface bounding, zero-entry corner,
precedence, integrity — has an entry); no fake verification data
(VERIFICATION.md's cabol section was re-gated post-revise, line 13 "re-gated
post w4-r1-revise 2026-09-28", and my reproduction matches its recorded
diagnostic on exit code and first diagnostic line). LIMITATIONS.md:21 ("not
run for this lane") is consistent with the controller having run the gate.

### 5. License/provenance (blocking) — PASS

Header (:1-12) carries unit id, corpus row CC-0103, repo OpShin/opshin, pin
870817746fec…, path, source sha256 (re-verified by me), license MIT
(permissive — A8 clean), purpose, base commit 2c2700dcc…, date 2026-09-28,
lane w4-cu-0103-cabol, reviewer `queued` + prose — correct for an unaccepted
artifact per this round's law (CBL-30(1): the controller fills it only after
ACCEPT). CONTRACT-ID CU-103-LIQUIDITY-POOL derives from the unit id (CBL-20);
AUTHOR/DATE-WRITTEN present (CBL-03). SOURCE.md's cabol section matches the
artifact header.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol §) records command, exit 1, mechanical state
`parse-rejected-route-prelock` (re-gated post-revise), and the first
diagnostic line. I reproduced it:
`_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.cabol`
from the repo root → **exit 1**, first line
`…CU-103-opshin-example-liquidity-pool.cabol:219:36: …CU-103-opshin-example-liquidity-pool.cabol:219:36: Syntax error`,
then `Error: Unknown keyword '0'` with the caret under the `0` of
`USAGE DATA TAG 0` — matching the recorded diagnostic (its truncated field is
a prefix of this line) and the ask's expected first diagnostic tail
`examples/corpus-idiomatic/c`. Mechanical state agrees with the pre-lock law.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is sanctioned by
LOCK, the FC canonical set, the grammar, or an accepted prior-wave artifact
(class 2 above); (b) the parse failure is reproduced by me and logged in
VERIFICATION.md (class 6). Per the verdict law, the artifact records
**accepted-pending-route**.

## Findings

None. Zero findings across all six classes on the current bytes; the three
round-1 findings are all applied-exactly with no residue and no
revision-introduced defects (revision confirmed banner-only by git diff).

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact (`db3d1d2f…c33d`, matches ask and HEAD
   commit via `git show HEAD:… | shasum`) and the corpus source
   (`5cb8cace…be8a9`, matches pin).
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1, first
   diagnostic `…cabol:219:36: …cabol:219:36: Syntax error` then `Error:
   Unknown keyword '0'` (full text quoted in §6).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` →
   `e04afa5e…79e3c`, matches the style-guide pin; LOCK read in full.
4. `git show 2c2700dcc…:src/cps/transform.ml | sed -n '2605,2620p;2640,2655p'`
   → literal-index requirements at pin 2611-2614 (outputs) and 2645-2648
   (inputs); `sed -n '3540,3610p'` probe/byte-op listing → no slice op, no
   input asset-name enumeration probe, `bytestring-to-integer` present,
   `tx-valid-to` present.
5. Pinned `opshin/std/fractions.py` read (1-40): Fraction at :31-34,
   CONSTR_ID = 1 at :32; import block at :23-25.
6. Read in full: the artifact, the corpus source, the style guide
   (sections/cabol.md), the rubric, LOCK, round-1 REVIEW.md; targeted reads:
   LIMITATIONS.md, SOURCE.md, VERIFICATION.md, FC05 ref.cabol (40-90),
   CU-012 .cabol (180-186, 253-258, 271-280), CU-084 .cabol (1-10, 65-70,
   95-100), pinned fractions.py.
7. Residue/correction greps over artifact + LIMITATIONS.md: old-F1 wording,
   `2686|fractions.py 22-25`, `CU-010` (all zero residue; corrected strings
   present at the cited lines); forbidden-form greps: `SCRIPT-PURPOSE`
   (comment only), `MINTING-POLICY-OF|MintsExactlyOne|AuthoritySpent` (0),
   host-language paths and C-family ops (banner quotes only), `ACCEPT`
   (banner prose only), REJECT count 11.
8. `git diff 7d4a1a0ee HEAD -- <unit dir>` → the .cabol revision is exactly
   the three corrections, DATA/PROCEDURE byte-unchanged.
9. Layout (awk): zero tabs; every full-line comment `*` at col 7; Area A at
   col 8 / sentences col 12+; census line 346 = 73 cols; longest line 87
   (:6, sha256 line).
10. Precedent verdict headers read: w1-r2 CU-040-cabol ACCEPT (final),
    w2-r1 CU-012-cabol ACCEPT (a6 true), pilot-r2 CU-084-cabol ACCEPT;
    w3-r1 CU-104/CU-107-cabol dossiers present with no w3-r2 cabol dossier.
11. Grammar productions sed-printed: docs/CABOL - Formal Grammar
    Specification.md:143 (`COMPUTE`), :196 (`<term> ::= <factor> { ( * | / )
    <factor> }`).

## What I did NOT check

- No dune build / make (forbidden by the ask). The parse used the prebuilt
  `_build/install/default/bin/cabol`; I did not verify which source commit
  that binary was built from — VERIFICATION.md calls it a "snapshot copy", my
  reproduction matches its record, and the failure mode matches the style
  guide's documented LOCK behaviour at the same base, so the A6 evidence
  stands with this binary-provenance caveat recorded (same caveat as round 1).
- Did not execute any corpus code; the corpus tree was used read-only
  (sha256 + file reads).
- Did not review the unit's pascard/adabasic/karda/cardalog artifacts or score
  their LIMITATIONS sections (per-artifact review; cabol lane only). The
  pascard :593-595 wording round-1 flagged was corrected in the revise commit
  (observed in the diff, out of my lane, not scored).
- Did not verify SOURCE.md's controller-level "90/90 provenance_ok" sentence
  (no per-lane evidence in reach); the cabol row's provenance was re-verified
  directly instead.
- CU-104/CU-107 round-1 verdicts are taken from their dossier headers plus
  round-1's recorded checks; I confirmed dossier presence/absence in w3-r1/
  w3-r2 rather than re-reading those REVIEW.md bodies in full.
