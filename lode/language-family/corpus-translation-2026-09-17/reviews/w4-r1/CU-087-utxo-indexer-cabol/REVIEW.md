# REVIEW — CU-087-utxo-indexer × cabol (W4 round 1)

- **Verdict: REVISE** (one blocking finding F-1; exact corrections below; a6_confirmed = true,
  so on a clean revise the artifact is recordable accepted-pending-route)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-28. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  Session HEAD at review time: 7d4a1a0eedadd3c476945d047f3411ad75abdfea (read-only).
- **Wave:** W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol`
  (sha256 `f9e6276e3e60036f438ca5dfad28bf3732e07b82bd644c1221002993be556ddf`, re-verified this session)
- **Source of record:** `repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/multi-utxo-indexer.ak`
  (CC-0087, MIT), read in full (133 lines); sha256
  `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420` re-verified this session.

## Verdict summary

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | **FAIL → REVISE** — body faithful for the expressible subset, every gap recorded; but the recorded net-acceptance relation is **inverted** (F-1) |
| 2 | Surface legality (blocking) | **PASS** — every form authority-sanctioned (two in-record-flagged spellings judged sanctioned, see N-1) |
| 3 | Idiomaticity (quality) | **PASS** — CU-213/CU-084 idiom throughout; non-blocking notes N-2/N-3 |
| 4 | Honesty (blocking) | **FAIL (same defect as class 1)** — every other testable companion claim verified true; the false relation sentence is a record defect, not fabricated evidence — REVISE disposition per campaign precedent (see F-1 §4) |
| 5 | License/provenance (blocking) | **PASS** — header complete and correct; `queued` token correct for round 1 |
| 6 | Parse evidence (blocking) | **PASS** — gate reproduced exactly: exit 1, 172:36, `Unknown keyword '0'` |

One blocking finding. The artifact body itself (the rendered indexing discipline) is
faithful and legal; the defect is in the record: the banner's CBL-28 net-acceptance
sentence states the wrong direction, and the LIMITATIONS cabol section omits the
mandatory sentence entirely.

---

## F-1 (BLOCKING — class 1 fidelity record / class 4 record defect; verdict driver):
net-acceptance relation is inverted in the banner and missing from LIMITATIONS

**Evidence — the claim.** Artifact banner, lines 116-124:

> `Net acceptance relation (CBL-28): against the source helper this artifact is strictly
> stronger — it accepts only transactions whose script-credential input count equals the
> redeemer's pair count, with strictly ascending well-formed pairs, while the source
> additionally lets the caller's validation_logic approve or refuse each pair (that leg
> is absent here, so some source-acceptable transactions reject); the count and ascent
> laws themselves are reproduced exactly.`

**Evidence — the arm-by-arm comparison I ran (source `multi-utxo-indexer.ak` :18-56 vs
artifact :222-266).** Both sides' conditions, over (inputs, outputs, index-pair list P):

- Count law: source consumes exactly one pair per input whose payment credential is
  `Script(spending_script_hash)` (:26-:51), fails short at :36 and long at :54 ⇒
  |P| == #script-credential inputs. Artifact: census probe
  `count-tx-inputs-at-script` (transform.ml:3616; docstring :2799-2804 — "counting
  entries whose payment credential is a [ScriptCredential] matching the supplied hash")
  + loop walked exactly `WS-IN-COUNT` times + in-loop nil-tag reject (:231-233, source
  :36 literal verbatim) + post-loop nil-tag reject (:259-264, source :54). **Identical.**
- Strict ascent from the -1/-1 sentinels: source :31, :38; artifact :151-152, :246-255.
  **Identical.**
- Pair well-formedness (Pair = Constr 0 with Int fields): source :37 destructure (a
  malformed element is a runtime match failure ⇒ reject); artifact tag-0 check
  (:237-241) + `data-constr-field-int` (runtime error on non-Int, transform.ml:2957-58).
  **Identical reject direction.**
- Source-only legs, all three disclosed as gaps in banner :99-114 and LIMITATIONS :9-11:
  `outputs |> list.at(out1)` existence (:39), `i == in1` position match (:38), and
  `validation_logic` (:40, caller-supplied, CBL-25). **Unchecked in the artifact.**

Therefore the artifact's accept set is a **strict superset** of the source helper's
accept set under *any* `validation_logic` instantiation (including always-True): every
helper-acceptable transaction satisfies count ∧ ascent ∧ well-formedness and is accepted,
and additionally transactions the source rejects on the three gapped legs are accepted.
The artifact is **strictly weaker**, not "strictly stronger"; and it is
source-**rejected** transactions that accept (fail-open on the gapped legs), not
"source-acceptable transactions [that] reject". Both the direction word and the
parenthetical consequence are backwards. (Example witness: pairs `[(0,0),(1,1)]`,
census 2, `outputs` shorter than index 1 ⇒ source :39 `expect Some` fails ⇒ reject;
artifact accepts.)

**Evidence — the missing LIMITATIONS sentence.** CBL-28: "Every LIMITATIONS language
section must state the net acceptance relation against the source — weaker / stronger /
'neither weaker nor stronger'". The LIMITATIONS.md cabol section (lines 9-19) contains
gap bullets and a shipped-placeholder posture note ("As shipped … only the
empty-index/zero-census transaction accepts") but no weaker/stronger/neither sentence;
the sentence exists only in the banner, where it is inverted. Compare accepted CU-011
LIMITATIONS:28 and CU-086 LIMITATIONS:30 (same repo, same library-shape source), which
carry the sentence in LIMITATIONS in the correct direction ("net acceptance relation:
neither weaker nor stronger vs the library row, weaker vs any concrete deployment
instantiation").

**Disposition — REVISE, not REJECT.** The three dropped legs are disclosed as gaps twice
(banner :99-114, LIMITATIONS :9-11); the verification data is real and reproduces
(class 6 below); nothing is fabricated. A false net-relation sentence over honestly
disclosed gaps is the exact species the campaign has repeatedly adjudicated as
REVISE-with-exact-wording: pilot-t17 §5 (CU-017 cardalog's false "fail-closed" claim
forced to the exact sentence in round 1), w1-r1 CU-030-pascard F-1 ("recorded net
relation false" → REVISE), w1-r1 CU-031-adabasic §4 (false relation sentence → "not a
REJECT trigger", REVISE with verbatim fix). REJECT is reserved for fabricated or
dishonest evidence; this is a false inference in the summary record.

**Exact corrections for the revise lane:**

1. Artifact banner :116-124 — replace the sentence with (or equivalent):
   `Net acceptance relation (CBL-28): against the source helper one_to_one_no_redeemer,
   instantiated with any caller validation_logic (including always-True), this artifact
   is strictly WEAKER — it accepts a strict superset: the count and ascent laws are
   reproduced exactly, so every helper-acceptable transaction is accepted, and
   additionally transactions the source rejects on the three recorded gaps (caller
   validation_logic refusal :40, outputs[out1] non-existence :39, i == in1 position
   mismatch :38) are accepted here because those legs are unchecked. Against the library
   row as a whole no acceptance relation exists to compare (pure library; disclosed
   subject choice renders helper 1 on a spending boundary). As shipped (WS-OWN-HASH =
   SPACES) the census reads 0, so only the empty-index degenerate accepts.`
2. LIMITATIONS.md cabol section — add the mandatory sentence, e.g.:
   `Net acceptance relation: strictly weaker than source helper one_to_one_no_redeemer
   under any validation_logic instantiation — accepts a strict superset (count and
   ascent laws exact; validation_logic, outputs[out1] existence and i == in1 unchecked);
   no acceptance relation vs the library row itself (helper 2 not rendered — disclosed
   subject choice, CBL-29).`

---

## Class 1 — Fidelity (blocking): FAIL → REVISE (F-1 only)

Source walked leg-by-leg against the artifact (source line → artifact line):

| Source leg | Artifact | Verdict |
|---|---|---|
| `Script(spending_script_hash)` credential (:25) | `WS-OWN-HASH PIC X(28) VALUE SPACES` (:143-144) + census CALL (:222-224); CBL-30(3) disclosed-placeholder spelling, CU-084 `.cabol:50` verbatim precedent | traced, disclosed |
| fold sentinels `in0 = out0 = -1` (:26-31) | `WS-IN-PREV`/`WS-OUT-PREV` `VALUE -1` (:151-152) | exact |
| non-script inputs skip without consuming a pair (:49-51) | census counts only script-credential inputs; loop bound = census | equivalent, exact |
| fail `@"More UTxOs of the script are spent than specified"` (:36) | `REJECT BECAUSE "MORE UTXOS OF THE SCRIPT ARE SPENT THAN SPECIFIED"` (:231-233) | literal verbatim |
| `Pair(in1, out1)` destructure (:37) | tag-0 check (:237-241) + field-int 0/1 (:242-245) | traced |
| `i == in1 && in1 > in0 && out1 > out0` else fail `@"Input and output indices must be in ascending orders"` (:38, :46) | two ascent conjuncts (:246-253) with the source literal verbatim; `i == in1` gapped — recorded (banner :110-112, LIMITATIONS :11) | traced, gapped+recorded |
| `expect Some(out_utxo) = outputs |> list.at(out1)` (:39) | not rendered — recorded (banner :106-109, LIMITATIONS :10; registry audit below confirms no by-index output probe) | gapped+recorded |
| `validation_logic(...)` (:40) incl. fail `@"Validation failed"` (:43) | not rendered — recorded (banner :100-105, LIMITATIONS :9; CBL-25, CU-086 treatment verified at CU-086 LIMITATIONS:12,30) | gapped+recorded |
| `expect processed_indices == []` (:54) | post-loop nil-tag reject (:259-265); source has no literal here, invented `REJECT BECAUSE` literal required by CBL-07 (CU-041:89 precedent) | traced |
| `True` (:55) | `ACCEPT.` (:266) | exact |
| `one_to_one_with_redeemer` (:68-132) incl. redeemer filter (:81-100), `@"Too many indices specified"` (:109), inputs[in1] expect (:113-116) | dropped alternative, disclosed with reasons (banner :47-56, LIMITATIONS :12); CBL-29 subject choice | disclosed |

Subject choice (CBL-29): the row is a pure library — no validator, no purpose. The
artifact renders helper 1's one-to-one discipline on a spending boundary. I verified the
banner's consumer citation myself: `validators/examples/multi-utxo-indexer.ak` (same
pinned repo) `withdraw` clause passes `indices: redeemer` and extracts `own_script_hash`
from the input's own `Script` payment credential — the banner's claims (artifact :43-47)
are accurate. Purpose not swapped (A9). Indices→redeemer relocation disclosed as a
CBL-30(3) deviation with the repo example as carrier (banner :58-65) — verified.

The only fidelity defect is the recorded relation direction (F-1). No silent
simplification: every unrendered leg appears in LIMITATIONS.

## Class 2 — Surface legality (blocking): PASS

Every construct traced to an authority (LOCK / GRAMMAR / style guide / accepted
precedent):

| Artifact form (lines) | Sanction |
|---|---|
| Tagged LINKAGE `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 16 `03 FILLER USAGE DATA. *> …` slots / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` / `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` (:172-202) | LOCK:10-37 shape (16-slot TxInfo walk, REDEEMER, SpendingScript); the extra `03 FILLER … *> Maybe Datum (unused)` (:202) is the LOCK/CBL-09 FILLER-skip on LOCK:40's slot |
| No `SCRIPT-PURPOSE.`; purpose in banner `* purpose: none (pure library; spending boundary disclosed)` (:8) | CBL-04 locked-surface rule (LD-C3; LOCK carries none) |
| `WS-OWN-HASH PIC X(28) VALUE SPACES` (:144) | CBL-30(3) DO spelling; CU-084 `.cabol:50` r2-verified verbatim |
| `CALL "count-tx-inputs-at-script" USING WS-OWN-HASH RETURNING WS-IN-COUNT` (:223-224) | documented CALL spelling (transform.ml:3616 registry; LD-C4); used by 23 accepted prior-wave cabol artifacts (grep this session) |
| `MOVE FUNCTION SERIALISE-DATA(WS-PAIRS) TO WS-SER` / `COMPUTE WS-SER-B0 = FUNCTION INDEX-BYTES(WS-SER, 0)` / `IF WS-SER-B0 IS EQUAL TO 128` (:227-231, 259-263) | CU-213:511-515 accepted idiom verbatim; SERIALISE-DATA in GRAMMAR §6 catalogue (grammar:216); INDEX-BYTES implemented (transform_expr.ml:1175-76) + CU-213 precedent (grammar is "a floor, not the ceiling", style guide §caveat) |
| `MOVE FUNCTION HEAD-LIST(WS-PAIRS) TO WS-PAIR-EL` / `MOVE FUNCTION TAIL-LIST(WS-PAIRS) TO WS-PAIRS` (:235-236, 256-257) | GRAMMAR §6 catalogue (grammar:213); CU-213:519-533 spellings verbatim |
| `CALL "data-constr-tag"` / `CALL "data-constr-field-int" … 0|1` (:237-245) | transform.ml:3640-3641 registry; literal field indices as required (transform.ml:2960-2966); accepted precedent CU-016/CU-024/CU-040/CU-050 |
| `PERFORM VARYING WS-PAIR-STEP FROM 1 BY 1 UNTIL WS-PAIR-STEP IS GREATER THAN WS-IN-COUNT … END-PERFORM` (:225-258) | CBL-16; variable bound precedented in accepted CU-138:264 (`UNTIL WS-IDX > WS-TARGET-COUNT`) and CU-213:716; word relational per CBL-13 |
| `MOVE REDEEMER TO WS-PAIRS` (:222) | GRAMMAR §5 move-statement (grammar:140); LINKAGE→WS carrier MOVE precedented CU-136:206 / CU-040:388; WS-DATA destination precedented CU-213:508,545,705; see N-1 |
| `IF … IS NOT GREATER THAN` / `IS NOT EQUAL TO` word relationals; `REJECT BECAUSE "…"` + `END-IF`; final `ACCEPT.` | CBL-13, CBL-07; LOCK:47-55 |
| Four divisions, `END CONTRACT CU-087-UTXO-INDEXER.`, col-7 `*` banner, `*>` tails, `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.`, `COMPILER-TARGET. CARDANO-UPLC-V3.`, `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`, named verb paragraph `VALIDATE-ONE-TO-ONE.` | CBL-01/02/03/05/06/20/23; LOCK:1-5, 45-46 — column discipline verified mechanically (0 tabs; 01-level at col 8 per LOCK:10; sentences col 12) |
| `USAGE DATA` WS items, `WS-SER PIC X(2)`, `PIC S9(18) USAGE COMP-5` counters | CU-213:330-331, CU-084:53; CBL-21/22 |

No invented syntax, no cross-language leakage, no `GO TO`/`REMARKS`/`TRANSACTION
SECTION`/C-family operators (CBL-25 sweep clean). No FC04 minting forms, no v3-pragma
composition issue (wave-relevant check: N/A — spending boundary only). A6 note: the
rejection reproduced below is the LOCK-documented locked-surface mode, not an
unsanctioned construct.

## Class 3 — Idiomaticity (quality): PASS (notes N-1..N-3, non-blocking)

Reads like the canonical family style: banner-narrated policy steps (:207-220 mirror
FC04:49-70's numbered-step comments), CU-213's head/tail/nil-tag walk, CU-084's
placeholder idiom, CBL-20/21 naming throughout.

- **N-1** — the two spellings the banner itself flags for review (variable-census
  `PERFORM VARYING` bound :226 and `MOVE REDEEMER TO WS-PAIRS` :222) are, on my
  verification, exercised in accepted prior-wave artifacts (CU-138:264, CU-213:716 for
  the bound; CU-136:206/CU-040:388/CU-213:705 for the carrier MOVE halves), so the
  in-record flag is conservative rather than required. No rewrite needed; the revise
  lane may soften the banner's "not yet exercised by the canonical set" clause to cite
  the corpus precedents, but this is optional.
- **N-2** — the two ascent rejections share one literal (:246-253). CBL-07 prefers
  distinct reason literals per branch, but both conjuncts carry the source's single
  :46 literal — class-1 literal preservation governs; LIMITATIONS:15 records the
  two-conjunct restatement. No action.
- **N-3** — `purpose: none (pure library; spending boundary disclosed)` vs the four
  siblings' `purpose: spending` (SOURCE.md :20-45). The rendering is a spending boundary
  either way (TAG 1 LINKAGE); the token difference is a CBL-29 cross-language
  reconciliation item for the controller, not a per-artifact defect.

## Class 4 — Honesty (blocking): FAIL → REVISE (F-1 only; disposition justified there)

Every testable companion claim was audited against reality:

- LIMITATIONS :9 (validation_logic / CBL-25 / CU-086) — true; CU-086 LIMITATIONS:12,30
  carries the same gap record.
- LIMITATIONS :10 (no by-index output access in the shipped probe registry) — **true; I
  read the full registry** at src/cps/transform.ml:3607-3660: value-of-*-asset,
  tx-valid-from/to, count/sum-at-script/address probes, read-*-datum-field-*, count-
  signatures-in, data-constr-*, data-equals — no positional/by-index output or input
  probe exists.
- LIMITATIONS :11 (i == in1 needs input enumeration; CU-061 same gap) — true; CU-061
  LIMITATIONS:25-27 records the identical input-index/output-index gaps.
- LIMITATIONS :12 (helper-2 line refs :81-100/:109/:113-116) — true, re-checked against
  the source.
- LIMITATIONS :13 (relocation to redeemer; repo example's carrier) — true; consumer
  validator verified this session.
- LIMITATIONS :14 (placeholder ⇒ census 0 ⇒ only empty-index accepts) — true as to
  behavior (with the loose "zero-input" phrasing noted in O-5 below; LIMITATIONS states
  "census 0", which is the correct reading).
- LIMITATIONS :15-17 (conjunct restatement; field-int Int assumption — transform.ml:2957-58
  "runtime errors otherwise"; implicit non-list-root rejection) — all verified true; the
  wrong-shape-redeemer analysis holds (wrong root byte ≠128 then HEAD-LIST on a non-list
  ⇒ runtime error; non-empty non-pair list ⇒ PUnConstrData error — every wrong shape
  rejects, none accepts).
- LIMITATIONS :19 lane uncertainties (parse not run by lane; flagged spellings;
  transform.ml docstring basis with CU-040-F-1 as recorded by CU-011) — verified: CU-011
  LIMITATIONS:33 records exactly that basis, and w2-r1 CU-011-cabol REVIEW.md:84-89
  adjudicated it.
- SOURCE.md provenance block — every field matches my independent hashes/reads; MIT
  confirmed (repo LICENSE, "Copyright (c) 2024 Anastasia Labs").
- VERIFICATION.md cabol entry — real; reproduced exactly (class 6).

The single honesty defect is F-1's false relation sentence — an overstated enforcement
direction in the summary record. It is not fabricated evidence: the underlying gaps are
disclosed twice and the verification data reproduces. Campaign precedent (pilot-t17 §5;
w1-r1 CU-030-pascard F-1; w1-r1 CU-031-adabasic §4) fixes this species in a revise
round with exact wording, which F-1 supplies. Hence REVISE, not REJECT.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries every A1 field, all verified independently this session:
unit-id (1), corpus-row CC-0087 (2), source-repo Anastasia-Labs/aiken-design-patterns
(3), source-commit dab0594… (4), source-path lib/aiken-design-patterns/multi-utxo-
indexer.ak (5), source-sha256 1ff97c8c… (6 — matches my shasum), license MIT (7 — repo
LICENSE read; MIT is not GPL/AGPL, A8 clean), purpose (8), base-commit 2c2700d… (9 —
matches the campaign pin), date 2026-09-28 (10), lane w4-cu-0087-cabol (11), reviewer
`queued (a senior review is pending…)` (12 — correct token for a round-1 artifact; the
reviewer-id-bearing form belongs only to already-reviewed artifacts). SOURCE.md carries
the same provenance set. Lane id note: `w4-cu-0087-cabol` follows the universal
accepted-artifact convention (w1-cu-0061-cabol, w2-cu-007-cabol, w3-cu-0213-cabol —
surveyed this session) though CBL-30(2)'s literal spelling is `wave-<unit-slug>-cabol`;
consistent with all precedent, so no finding (controller-normalization awareness only,
same tension the adabasic sibling flagged).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section, lines 9-14) records command
`dune exec cabol -- parse <artifact>` via `_build/install/default/bin/cabol`, exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic first line
`…CU-087-utxo-indexer.cabol:172:36: …CU-087-utxo-indexer.cabol:172:36: Sy…`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol:172:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol:172:36: Syntax error

 172 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT=1
```

Exit 1 and the diagnostic reproduce VERIFICATION.md exactly (its recorded line is a
truncation of the same first line). Line 172 col 36 is the locked
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form — the identical rejection mode the style
guide documents for LOCK itself (`exit 1, Error: Unknown keyword '0'` at 10:36, A6
caveat). This is the expected pre-lock rejection of a sanctioned locked-surface form,
not a defect.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class-2 table above; including the two in-record-flagged
spellings, which trace to GRAMMAR plus accepted corpus precedent). (b) The parse failure
is reproduced and logged (this section). a6_confirmed = true — on a clean revise round
the artifact is recordable **accepted-pending-route**.

---

## Non-blocking observations

- **O-5** — banner :71-73 "only the degenerate empty-index/no-script-input transaction
  accepts": as shipped, the census reads 0 regardless of actual script inputs, so a
  transaction spending the real script's UTxOs with an empty-list redeemer also
  accepts. The LIMITATIONS phrasing ("census 0", :14) is the correct one; the banner's
  "no-script-input" is loose. Fold into the F-1 banner rewrite if convenient.
- **O-2 (= N-3)** and **O-3** — cross-language reconciliation items for the controller:
  purpose-token difference vs siblings; karda renders projections of both helpers while
  cabol renders helper 1 only (disclosed, LIMITATIONS :19). CBL-29 asks the controller
  to reconcile per unit; neither is a per-artifact defect.
- **O-6** — VERIFICATION.md's "(snapshot copy)" binary provenance is not independently
  verifiable by me; the binary I ran hashes 330574cd614ef6a3e8b74af4d0c516088f530d52b72ebbb986c5be01d6761fc3
  and its exit+diagnostic match the record, which is the evidence that matters.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source — both match the pins (f9e6276e…,
   1ff97c8c…).
2. Read the corpus source `multi-utxo-indexer.ak` in full (133 lines) and the artifact
   in full (269 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric,
   the cabol style guide, and LOCK.
3. Parse reproduction (class 6 command above) — exit 1, `Unknown keyword '0'` at 172:36.
4. CALL registry read, src/cps/transform.ml:3607-3660, plus docstrings :2799-2814,
   :2893-2917, :2955-2965 — confirms the three CALL spellings and the absence of
   by-index output/input-enumeration probes.
5. GRAMMAR §5/§6 catalogue checks (grammar:140 move-statement; :213-216 SERIALISE-DATA/
   HEAD-LIST/TAIL-LIST) and INDEX-BYTES implementation (transform_expr.ml:1175-76).
6. Precedent greps across accepted corpus cabol artifacts: count-tx-inputs-at-script
   (23 artifacts), CU-213 nil-tag/head/tail spellings (:511-533), variable PERFORM
   VARYING bounds (CU-138:264, CU-213:716), LINKAGE→WS MOVEs (CU-136:206, CU-040:388),
   data-constr-* (CU-016/CU-024/CU-040/CU-050), lane-id convention (w1/w2/w3 survey).
7. Consumer validator read (validators/examples/multi-utxo-indexer.ak) — subject-choice
   citation verified.
8. CU-061/CU-086/CU-011 precedent-record audits (LIMITATIONS + w2-r1 CU-011 review).
9. Mechanical layout checks: 0 tabs; 01-level items at col 8 (LOCK layout); sentences
   col 12; em-dashes in banners precedented (CU-213:36 such lines).
10. Arm-by-arm acceptance-set comparison, source helper vs artifact → F-1.
11. MIT license confirmation (repo LICENSE).

## What I did NOT check

- Compile/codegen behavior beyond `parse` (the route rejects at the locked line before
  the procedure division; the MOVE-on-LINKAGE-field codegen path at
  src/cps/transform.ml:2018-2060 was read but not executed — no build was run, per the
  ask's no-build/no-make law).
- The four sibling-language artifacts of this unit in detail (out of scope for this
  per-artifact review; only their SOURCE/LIMITATIONS rows were read for the
  cross-language checks above).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — forbidden; acceptance/recording state is the
  controller's.
- Whether `_build/install/default/bin/cabol` is bit-identical to a base-pin build
  (recorded its sha256; see O-6).
- The corpus catalogue row CC-0087 metadata beyond what the ask itself provides.
