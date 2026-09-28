# REVIEW — CU-087-utxo-indexer × cabol (W4 round 2 — FINAL)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true — every locked-surface
  form authority-sanctioned, parse failure reproduced and logged). FINAL at this round
  per L-5: this second revise round does not loop again.
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-28. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  Session HEAD at review time: 0b4ac8eebe3dcb78d9a597286bd27727d044e23c (read-only).
- **Wave:** W4 review round 2 (campaign plan T-21/L-5).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol`
  (sha256 `40e09db48d34ae84d6870928221a110f3809917b3a040b4806f1d6a01cdd96c5`,
  re-verified this session, 271 lines, 0 tabs).
- **Source of record:** `repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/multi-utxo-indexer.ak`
  (CC-0087, MIT), read in full this session (133 lines); sha256
  `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420` re-verified.
- **Round-1 dossier:** `reviews/w4-r1/CU-087-utxo-indexer-cabol/REVIEW.md` (REVISE, one
  blocking finding F-1 with two exact corrections; a6_confirmed = true then too).

## Verdict summary

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | **PASS** — both F-1 corrections applied exactly; relation re-derived independently this session and found TRUE; no silent simplification |
| 2 | Surface legality (blocking) | **PASS** — every form authority-sanctioned; rejection is the documented locked-surface mode |
| 3 | Idiomaticity (quality) | **PASS** — CU-213/CU-084 idiom throughout; residual non-blocking notes below |
| 4 | Honesty (blocking) | **PASS** — every testable companion claim audited true; the round-1 false relation sentence is now correct in both directions |
| 5 | License/provenance (blocking) | **PASS** — header complete and correct; `queued`-plus-prose reviewer token correct for this round |
| 6 | Parse evidence (blocking) | **PASS** — gate reproduced exactly this session: exit 1, 175:36, `Unknown keyword '0'`; VERIFICATION.md honestly re-gated post-revise |

Zero blocking findings in all six classes → **ACCEPT**, recorded accepted-pending-route
(a6_confirmed ∧ route rejects).

---

## Round-1 corrections — verification on current bytes

Round 1 had one blocking finding (F-1) with two exact corrections, plus one optional
fold (O-5). Verified against the current artifact (sha256 40e09db4…) and the revise
commit's diff (`git diff 2059ebb15^ 2059ebb15 -- <unit>/`, run this session):

1. **F-1 correction 1 (banner net-acceptance rewrite) — applied-exactly.**
   Banner :115-131 now carries the round-1 prescribed sentence word-for-word
   ("…against the source helper one_to_one_no_redeemer, instantiated with any caller
   validation_logic (including always-True), this artifact is strictly WEAKER — it
   accepts a strict superset: … validation_logic refusal :40, outputs[out1]
   non-existence :39, i == in1 position mismatch :38 … no acceptance relation exists
   to compare (pure library; disclosed subject choice renders helper 1 on a spending
   boundary). As shipped (WS-OWN-HASH = SPACES) the census reads 0, so only the
   empty-index degenerate accepts."). Diff shows the old inverted sentence removed and
   this text added; no other banner wording touched in that hunk.
2. **F-1 correction 2 (LIMITATIONS mandatory sentence) — applied-exactly.**
   `LIMITATIONS.md:18` adds verbatim: "Net acceptance relation: strictly weaker than
   source helper one_to_one_no_redeemer under any validation_logic instantiation —
   accepts a strict superset (count and ascent laws exact; validation_logic,
   outputs[out1] existence and i == in1 unchecked); no acceptance relation vs the
   library row itself (helper 2 not rendered — disclosed subject choice, CBL-29)."
   (CBL-28's mandatory weaker/stronger/neither sentence now present in LIMITATIONS.)
3. **O-5 optional banner fold — applied.** Banner :71-72 drops the loose
   "no-script-input" token ("only the degenerate empty-index transaction accepts").
   This was optional ("if convenient"); applied cleanly.

The `.cabol` diff hunks are banner-comment-only: WORKING-STORAGE, LINKAGE and the
PROCEDURE body are byte-identical to round 1 (SCRIPT-CONTEXT moved :172→:175 solely
from the banner growth — the +3-line shift matches the two hunks). No new code was
introduced by the revision. VERIFICATION.md was honestly re-gated (diagnostic updated
172:36→175:36, state annotated "re-gated post w4-r1-revise 2026-09-28"); SOURCE.md
unchanged.

---

## Class 1 — Fidelity (blocking): PASS

Source walked leg-by-leg against the artifact, **re-derived this session** (not
carried from round 1):

| Source leg (`multi-utxo-indexer.ak`) | Artifact | Verdict |
|---|---|---|
| `Script(spending_script_hash)` credential (:25, :34) | `WS-OWN-HASH PIC X(28) VALUE SPACES` (:146-147) + census CALL (:226-227); CBL-30(3) disclosed placeholder, CU-084 `.cabol:50` spelling verbatim (re-checked) | traced, disclosed |
| fold sentinels `in0 = out0 = -1` (:29-:30) | `WS-IN-PREV`/`WS-OUT-PREV` `VALUE -1` (:154-155) | exact |
| non-script inputs skip without consuming a pair (:49-51) | census counts only ScriptCredential inputs at the hash (docstring re-read, transform.ml ~:2799-2804); loop bound = census | equivalent |
| fail `@"More UTxOs of the script are spent than specified"` (:36) | `REJECT BECAUSE "MORE UTXOS OF THE SCRIPT ARE SPENT THAN SPECIFIED"` (:234-236) | literal verbatim |
| `Pair(in1, out1)` destructure (:37) | tag-0 check (:240-243) + field-int 0/1 (:245-248); registry docstring re-read ("Assumes the field is a Data Integer; runtime errors otherwise") | traced |
| `i == in1 && in1 > in0 && out1 > out0` else fail `@"Input and output indices must be in ascending orders"` (:38, :46) | two ascent conjuncts (:249-255), source :46 literal verbatim ×2; `i == in1` gapped — recorded (banner :109-111, LIMITATIONS :11) | traced, gapped+recorded |
| `expect Some(out_utxo) = outputs |> list.at(out1)` (:39) | not rendered — recorded (banner :105-108, LIMITATIONS :10); registry re-read confirms no by-index output probe exists (transform.ml :3607-3660 full walk) | gapped+recorded |
| `validation_logic(...)` (:40) incl. `@"Validation failed"` (:43) | not rendered — recorded (banner :99-104, LIMITATIONS :9; CBL-25; CU-086 `validator_function` treatment re-checked at CU-086 LIMITATIONS :12,:30) | gapped+recorded |
| `expect processed_indices == []` (:54) | post-loop nil-tag reject (:266-268); source has no literal here — invented `REJECT BECAUSE` literal required by CBL-07 | traced |
| `True` (:55) | `ACCEPT.` (:269) | exact |
| `one_to_one_with_redeemer` (:68-132) | dropped alternative, disclosed with its distinctive legs and line refs (banner :47-56, LIMITATIONS :12); CBL-29 subject choice | disclosed |

**Net acceptance relation — independently re-derived.** I compared the two accept
sets from scratch: source accepts iff (count ∧ ascent ∧ pair-shape ∧ outputs-exist ∧
validation-logic ∧ position-match); artifact accepts iff (count ∧ ascent ∧
pair-shape). The artifact's conditions are a strict subset of the source's
conjunction, so every source-acceptable transaction (under *any* validation_logic,
including always-True, which still leaves outputs-existence and position-match live)
is accepted, plus transactions failing only the three gapped legs. **Strictly weaker,
strict superset** — the corrected sentence is TRUE in both the direction word and the
parenthetical consequence. As-shipped clause also verified: SPACES hash ⇒ census 0 ⇒
loop runs zero times ⇒ only nil redeemer passes the post-loop check. Subject choice
re-verified against the repo's own consumer (`validators/examples/multi-utxo-indexer.ak`
:46-61 read this session: `withdraw(redeemer: Pairs<Int, Int>, …)` passes
`indices: redeemer` and `expect Script(own_script_hash) = stake_cred`) — the banner's
citation (:43-47) is accurate; purpose not swapped (A9).

No silent simplification: every unrendered leg appears in LIMITATIONS.

Residual note (non-blocking, O-1 below): the source's `Pair(in1, out1)` destructure
additionally rejects a Constr-0 element with arity ≠ 2, while the artifact's tag+field
0/1 read tolerates arity > 2 — one more fail-open sub-case whose direction is already
netted by the recorded strictly-weaker/superset relation (the relation sentence makes
no exact-shape-law claim). Not blocking.

## Class 2 — Surface legality (blocking): PASS

Every construct traced to an authority, re-verified this session:

| Artifact form (lines) | Sanction |
|---|---|
| Tagged LINKAGE `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 16 `03 FILLER USAGE DATA. *> …` slots / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` / `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` + `03 FILLER … *> Maybe Datum` (:175-205) | LOCK:10-37 shape (16-slot TxInfo walk, REDEEMER, SpendingScript TxOutRef); all-FILLER walk and the datum-slot FILLER are the CBL-09 FILLER-skip |
| No `SCRIPT-PURPOSE.`; purpose in banner (:8) | CBL-04 locked-surface rule (LD-C3; LOCK carries none) |
| `WS-OWN-HASH PIC X(28) VALUE SPACES` (:147) | CBL-30(3); CU-084 `.cabol:50` re-checked verbatim this session |
| `CALL "count-tx-inputs-at-script" USING WS-OWN-HASH RETURNING WS-IN-COUNT` (:226-227) | transform.ml registry re-read (~:3616) + docstring; 22 accepted prior-wave cabol artifacts use it (grep this session, excluding CU-087) |
| `CALL "data-constr-tag"` / `CALL "data-constr-field-int" … 0\|1` (:240-248) | transform.ml registry re-read (~:3640s); literal integer field index required by the walker (`OpInteger n` match re-read) |
| `SERIALISE-DATA` / `HEAD-LIST` / `TAIL-LIST` (:230, :238-239, :259-260) | GRAMMAR §6 catalogue re-read (function list includes HEAD-LIST, TAIL-LIST, SERIALISE-DATA) |
| `COMPUTE WS-SER-B0 = FUNCTION INDEX-BYTES(WS-SER, 0)` (:232-233, :264-265) | implemented (transform_expr.ml re-read: INDEX-BYTES → PIndexByteString); CU-213:513-514 idiom verbatim |
| `WS-SER PIC X(2)` / `WS-SER-B0 PIC S9(18) COMP-5 VALUE 0` (:169-170) | byte-identical to CU-213:330-331 (re-checked) |
| `PERFORM VARYING WS-PAIR-STEP FROM 1 BY 1 UNTIL … END-PERFORM` (:228-261) | GRAMMAR §5 re-read (`PERFORM VARYING … UNTIL <condition>`); variable bound precedented in accepted CU-138:264 (`UNTIL WS-IDX > WS-TARGET-COUNT`) and CU-213:716 (`UNTIL WS-RECT-STEP > WS-MAX-RECTS`), both re-read |
| `MOVE REDEEMER TO WS-PAIRS` (:225) | GRAMMAR §5 move-statement re-read (`MOVE <operand> TO <identifier>`); LINKAGE→WS carrier MOVE precedented CU-136:206 / CU-040:388, WS-DATA destination CU-213:508, all re-read |
| `IS GREATER THAN` / `IS NOT GREATER THAN` / `IS EQUAL TO` / `IS NOT EQUAL TO` word relationals; `REJECT BECAUSE "…"` + `END-IF`; final `ACCEPT.` | CBL-13, CBL-07 |
| Four divisions, `END CONTRACT CU-087-UTXO-INDEXER.`, col-7 `*` banner, `*>` tails, `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.`, `COMPILER-TARGET. CARDANO-UPLC-V3.`, `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`, named verb paragraph `VALIDATE-ONE-TO-ONE.` | CBL-01/02/03/05/06/20/23; LOCK:1-5, 45-46 |

Mechanical layout (run this session): 0 tab characters (`tr -cd '\t' | wc -c` → 0);
01-level/division names at col 8 (indent 7), sentences at col 12 (indent 11), all
full-line comments at col 7 (awk sweep — no violations). CBL-25 sweep on code: no
`GO TO`/`GOBACK`/`STOP RUN`/`REMARKS`/`TRANSACTION SECTION`/`FILE SECTION`/
`PROGRAM-ID`/C-family operators (the only `==` hits are inside the col-7 comment
banner — :76, :109, :124, :222). No FC04 minting forms; no v3-pragma composition
(spending boundary only — wave-relevant check N/A). No cross-language leakage, no
invented syntax.

## Class 3 — Idiomaticity (quality): PASS (residual notes, non-blocking)

Reads like the canonical family style: banner-narrated policy steps (:209-223),
CU-213's serialise/nil-tag/head/tail walk (:230-260), CU-084's placeholder idiom,
CBL-20/21 naming throughout. Residual notes:

- **N-2 (carried, unchanged)** — the two ascent rejections share one literal
  (:249-255). CBL-07 prefers distinct reason literals per branch, but both conjuncts
  carry the source's single :46 literal — class-1 literal preservation governs;
  LIMITATIONS:15 records the two-conjunct restatement. No action.
- **O-4** — the banner's conservative flag ("not yet exercised by the canonical
  set", :91-96) for the variable PERFORM VARYING bound and `MOVE REDEEMER TO
  WS-PAIRS` remains; both spellings do carry accepted-corpus precedent (CU-138:264,
  CU-213:716; CU-136:206, CU-040:388, CU-213:508 — all re-read this session). The
  revise lane did not soften the flag (round-1 N-1 made that optional). A
  conservative understatement of precedent is the honest direction; no action.

## Class 4 — Honesty (blocking): PASS

Every testable companion claim re-audited against reality this session:

- Banner/LIMITATIONS net-relation sentence — TRUE (independently re-derived, class 1).
- LIMITATIONS :9 (validation_logic / CBL-25 / CU-086) — CU-086 LIMITATIONS :12,:30
  re-read; carries the same gap record.
- LIMITATIONS :10 (no by-index output probe in the shipped registry) — TRUE; full
  registry walk re-read (transform.ml :3607-3660: value-of-*-asset, tx-valid-*,
  count/sum-at-script/address, read-*-datum-field-*, count-signatures-in,
  data-constr-*, data-equals — no positional output/input-enumeration probe).
- LIMITATIONS :11 (CU-061 same gap) — TRUE; CU-061-aiken-upgradable-multisig
  LIMITATIONS :25-27 re-read ("input indexing", "output at output_index … no output
  introspection").
- LIMITATIONS :12-13 (helper-2 line refs; redeemer relocation; repo example's
  carrier) — TRUE; consumer validator re-read (class 1).
- LIMITATIONS :14 (placeholder ⇒ census 0 ⇒ only empty-index accepts) — TRUE as to
  behavior (loose "zero-input" token noted in O-2 below; the "census 0" lead is the
  correct reading).
- LIMITATIONS :15-17 (conjunct restatement; field-int Int assumption — registry
  docstring "runtime errors otherwise" re-read; implicit non-list-root rejection) —
  verified: wrong root ⇒ byte-0 ≠ 128 ⇒ in-loop HEAD-LIST runtime error (census > 0)
  or post-loop REJECT (census 0); non-pair element ⇒ PUnConstrData/tag reject; every
  wrong shape rejects, none accepts.
- LIMITATIONS :20 lane uncertainties — consistent: the lane did not run the parse
  (the controller's VERIFICATION.md is a separate record, which exists and
  reproduces); the flagged spellings and docstring-basis statements all check out.
- SOURCE.md provenance block — every field matches my independent hashes/reads; MIT
  confirmed (repo LICENSE head re-read: "MIT License / Copyright (c) 2024 Anastasia
  Labs"). (The controller-assembled "90/90 provenance_ok" count is not per-unit
  auditable by me; the per-unit fields I can test all verify.)
- VERIFICATION.md cabol entry — real; reproduced exactly (class 6), including the
  honest re-gate after the banner growth moved the diagnostic line.

The round-1 honesty defect (false relation sentence) is cured exactly; no new
overstatement was introduced by the revision.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries every A1 field, all re-verified independently:
unit-id CU-087-utxo-indexer (1), corpus-row CC-0087 (2), source-repo
Anastasia-Labs/aiken-design-patterns (3), source-commit dab0594… (4), source-path
lib/aiken-design-patterns/multi-utxo-indexer.ak (5), source-sha256 1ff97c8c… (6 —
matches my shasum), license MIT (7 — repo LICENSE re-read; MIT is not GPL/AGPL, A8
clean), purpose (8), base-commit 2c2700d… (9 — matches the campaign pin), date
2026-09-28 (10), lane w4-cu-0087-cabol (11), reviewer `queued (a senior review is
pending; you never self-accept)` (12 — the ask confirms queued-plus-prose is the
correct token for an unaccepted artifact at this round; the reviewer-id-bearing form
belongs only to accepted artifacts). SOURCE.md carries the same provenance set. Lane
id `w4-cu-0087-cabol` follows the universal convention — my grep across all 90+
corpus cabol artifacts this session: 24×w1, 24×w2, 24×w3, 18×w4, 9×pilot, 1×smoke,
all `<wave>-cu-<NNNN>-cabol`; consistent with all precedent (CBL-30(2)'s literal
`wave-<unit-slug>-cabol` tension remains a controller-normalization item, no
finding).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section :11-14) records command `dune exec cabol -- parse
<artifact>` via `_build/install/default/bin/cabol`, exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)`, diagnostic
first line `…CU-087-utxo-indexer.cabol:175:36: …CU-087-utxo-indexer.cabol:175:36: Sy`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol
error: [CABOL-SYNTAX-ERROR] examples/…/CU-087-utxo-indexer.cabol:175:36
examples/…/CU-087-utxo-indexer.cabol:175:36: examples/…/CU-087-utxo-indexer.cabol:175:36: Syntax error

 175 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT=1
```

Exit 1, position 175:36, `Unknown keyword '0'` — reproduces VERIFICATION.md exactly.
(The ask's quoted 172:36 is the round-1 line number; the banner rewrite grew the file
by 3 lines, and VERIFICATION.md was honestly re-gated to 175:36 — which is what I
reproduce.) Line 175 col 36 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
form — the identical rejection mode the style guide documents for LOCK itself
(`exit 1, Error: Unknown keyword '0'` at 10:36, A6 caveat). Expected pre-lock
rejection of a sanctioned locked-surface form, not a defect.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class-2 table). (b) The parse failure is reproduced and logged
(this section + VERIFICATION.md). a6_confirmed = true → recordable
**accepted-pending-route**.

---

## Non-blocking observations

- **O-1** — pair-arity tolerance: a Constr-0 element with >2 fields fails the source's
  `Pair(in1, out1)` destructure but passes the artifact's tag+field-0/1 read — one
  more fail-open sub-case already netted by the recorded strictly-weaker/superset
  relation (which makes no exact-shape-law claim). No record change required for
  ACCEPT; noted for completeness.
- **O-2** — LIMITATIONS :14 retains "only empty-index/zero-input tx accepts" after the
  correct "census 0" lead; as shipped, a tx spending the real script's UTxOs with an
  empty-list redeemer also accepts (census reads 0 regardless). Under the census-0
  lead this reads as census-counted-zero and the F-1-mandated records (banner
  :115-131, LIMITATIONS :18) are exact; residual looseness only.
- **O-6 (updated)** — VERIFICATION.md's "(snapshot copy)" binary provenance is not
  independently verifiable; the binary I ran hashes
  `5b285fbf6d38eede59b548f343b54eae2d6cd9ed614ffe068ef77aea494eb724` (the tree moved
  past round-1's `330574cd…` snapshot), and its exit + diagnostic match the record —
  which is the evidence that matters.
- **Cosmetic** — the revise added a stray extra blank line to LIMITATIONS.md before
  `## pascard`; no content effect.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact (40e09db4… — matches the ask's pin) and corpus source
   (1ff97c8c… — matches the corpus pin).
2. Read in full: the artifact (271 lines), the corpus source (133 lines), round-1
   REVIEW.md, the rubric, the cabol style guide, LOCK, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md.
3. Parse reproduction (class 6 command above) — exit 1, `Unknown keyword '0'` at
   175:36.
4. `git log`/`git diff 2059ebb15^ 2059ebb15 -- <unit>/` — enumerate every
   revise-round byte change on the artifact and its companions (corrections
   verification section).
5. CALL registry walk, src/cps/transform.ml :3607-3660, plus the count-probe
   docstring (~:2799-2804) and data-constr-field-int docstring (~:2955-2965) —
   confirms the three CALL spellings, the literal-field-index requirement, and the
   absence of by-index output/input-enumeration probes.
6. GRAMMAR §5/§6 re-reads (move-statement; PERFORM VARYING … UNTIL; HEAD-LIST/
   TAIL-LIST/SERIALISE-DATA) and INDEX-BYTES implementation
   (src/cps/transform_expr.ml, PIndexByteString).
7. Precedent re-reads: CU-213:330-331, :505-535, :714-718; CU-138:262-266;
   CU-136:204-208; CU-040:386-390; CU-084:48-52; CU-086 LIMITATIONS :10-14,:28-32;
   CU-061 LIMITATIONS :23-29; grep count-tx-inputs-at-script across accepted corpus
   cabol artifacts (22 excluding CU-087).
8. Consumer validator read (`validators/examples/multi-utxo-indexer.ak` :40-65) and
   repo LICENSE head — subject-choice citation and MIT confirmed.
9. Mechanical layout: `tr -cd '\t'` (0 tabs); awk indent checks (01/divisions at
   col 8, sentences at col 12, comments at col 7); CBL-25 banned-construct sweep.
10. Lane-id convention grep across all corpus cabol artifacts (24/24/24/18/9/1 waves).
11. Arm-by-arm acceptance-set comparison, source helper vs artifact — corrected
    relation re-derived and confirmed TRUE.
12. Parse binary hashed (see O-6).

## What I did NOT check

- Compile/codegen behavior beyond `parse` (the route rejects at the locked line
  before the procedure division; no build was run, per the ask's no-build/no-make
  law — no missing/stale executable was encountered).
- The four sibling-language artifacts of this unit in detail (out of scope; only
  their SOURCE/LIMITATIONS rows were read for cross-language context).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — forbidden; recording the acceptance
  is the controller's.
- Whether `_build/install/default/bin/cabol` is bit-identical to a base-pin build
  (hashed it; see O-6).
- The corpus catalogue row CC-0087 metadata beyond what the ask itself provides.
