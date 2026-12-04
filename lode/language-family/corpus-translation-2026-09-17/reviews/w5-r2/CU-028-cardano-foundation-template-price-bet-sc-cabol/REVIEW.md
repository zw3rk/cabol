# REVIEW — CU-028-cardano-foundation-template-price-bet-sc × cabol (W5 round 2 — FINAL)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
- **a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure reproduced and logged this session)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-30
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (W5 review round 2, plan T-21/L-5)
- **Reviewed artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol` (sha256 `65077cc5b453fb66b6954ffedf31c7bca053fb8d10076eb701c2b35fc89f7dd9`, re-verified this session — the revise round did NOT touch the `.cabol` file)
- **Corpus source:** CC-0028, `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `pricebet/fullstack/scalus/PricebetValidator.scala` (sha256 `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329`, re-verified this session; read in full), MIT
- **Round-1 dossier:** `reviews/w5-r1/CU-028-cardano-foundation-template-price-bet-sc-cabol/REVIEW.md` (REVISE, one class-3 finding F-1)

---

## 0. Round-1 corrections — verified on the current bytes

Round 1 issued exactly one finding (F-1, class 3: missing CBL-28
net-acceptance-relation sentence in the `## cabol` section of the unit's
LIMITATIONS.md) with exact mandated text. Verification:

1. **F-1 → applied-exactly.** The mandated sentence is present at
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/LIMITATIONS.md:16`.
   I diffed the current line byte-for-byte against the round-1 correction text
   (`diff` of the extracted line vs the correction as written in the r1
   dossier → no differences: "IDENTICAL-to-r1-correction"). The commit-range
   diff `git diff c0069de32 b78835356 -- <unit>/` shows the cabol section
   gained exactly this one line (plus one blank line) and nothing else.
2. The `.cabol` artifact itself was mandated unchanged and IS unchanged:
   `shasum -a 256` → `65077cc5…f7dd9` (matches the ask); the artifact does not
   appear in the revise-commit diff.
3. The revision introduced no new defects in the cabol cell: the only other
   changes in the unit's commit range are the cardalog cell (`.clog` +
   cardalog LIMITATIONS section) and two VERIFICATION.md annotations —
   separate cells' round-1 findings, out of this dossier's scope; the cabol
   VERIFICATION block's exit/diagnostic are unchanged and I reproduced them.

## 1. Six rubric classes (scored afresh)

### Class 1 — Fidelity (blocking): PASS

All policy legs of `PricebetValidator.spend` traced by me this session against
the source read in full; no silent simplification found; purpose `spending`
preserved (banner line 8; LINKAGE `SPENDING-INFO USAGE DATA TAG 1`, artifact
226 ≡ LOCK:34).

| Source leg | Artifact | Verdict |
|---|---|---|
| :54 datum.getOrFail | 263/277 `IS NOT OMITTED` + REJECT "DATUM MUST BE PRESENT" (source's own message) | exact |
| :55 redeemer.to[Action] | 264-274 EVALUATE MATCHING + WHEN OTHER REJECT | exact |
| :56 param PricebetConfig | 158 `WS-ORACLE-HASH PIC X(28) VALUE SPACES` + banner 57-64 | CBL-30(3) disclosed placeholder |
| :57 findOwnInputOrFail | JOIN census==1 (293-297); WIN/TIMEOUT non-consultation disclosed (banner 65-72) | disclosed deviation |
| :62 player isEmpty | 284-289 tag==1 | exact (Some=Constr 0/None=Constr 1 verified, Option.scala:15-18 incl. the "order of cases matters" note) |
| :65-70 one continuation | 300-305 count==1 | exact modulo payment-cred-only matching (disclosed, banner 94-98) |
| :73-79 value doubled | 310-318 sums + `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2` (identical to accepted CU-008:308) | exact under census==1; multi-input stronger disclosed |
| :82-85 inline continuation datum | read-output-datum-field-* probes (324/335/342/352) | exact in mechanism — verified "matched output lacks inline datum" in the base pin (transform_v3_helpers.ml:4625, 4741) |
| :88 player isDefined | 324-330 tag==0 | exact |
| :89-90 joiner signs | 331-333 `VALIDATE SIGNATURE OF WS-JOINER` (CU-008:267 identical) | exact |
| :93 owner unchanged | 335-340 EQUALS-BYTES | exact |
| :94 deadline unchanged | 342-347 int equality | exact |
| :95-99 RationalEq.equals | 352-367 a·d == c·b | exact vs Prelude.scala:239-241 (read this session) |
| :103 player isDefined | 374-379 tag==0 | exact |
| :104-105 player signs | 380-383 | exact |
| :108 !isEntirelyAfter(deadline) | 388-391 tx-valid-from + F<=deadline | exact on finite bounds — verified end-to-end this session, both boundary cases (see below); infinite-bound corner disclosed stronger |
| :110 referenceInputs.at(index) | 398-400 negative check only | gap disclosed (banner 84-99) |
| :111-115 script credential | probe selects by script hash (405-406) | deviation disclosed; mechanism verified (credential tag==1 + hash equality, first match wins) |
| :116-126 beacon quantityOf==1 | dropped | gap disclosed (banner 73-83); inexpressibility verified — the base-pin dispatch table exposes only `read-reference-input-datum-field-{int,bytes,data}` as reference-input accessors, no value probe |
| :128-131 oracle inline datum | probe requires inline | exact in mechanism — verified "matched reference input lacks inline datum" (transform_v3_helpers.ml:2755, 2786) |
| :133-138 timestamp in window | 410-413 F > timestamp | exact (isEntirelyAfter ⇔ E > t) |
| :140-145 rate > bet rate | 419-434 cross products | exact vs Prelude.scala:208-209 (read this session) |
| :149 owner signs | 442-443 | exact |
| :152 isEntirelyAfter(deadline) | 444-445 `IS AFTER` | exact (CBL-27 pinned strict; LOCK's own form, LOCK:50-51) |

**WIN-fence boundary verification (done fresh, independent of round 1):**
scalus `isEntirelyAfter` (v1/Contexts.scala:252-259, read this session):
inclusive finite bound → `time < from`, exclusive → `time <= from`, non-finite
→ false — i.e. `isEntirelyAfter(t) ⇔ E > t` with effective start E = f
(inclusive) / f+1 (exclusive). The base-pin `valid_from_lookup` +
`bound_effective_endpoint` (transform_v3_helpers.ml:2128-2162, read at the pin)
returns exactly that E: it shifts +1 exactly when the bound's second field has
constructor tag 0, and scalus encodes `Boolean` **inverted** — "Constr(0, [])
for false, Constr(1, []) for true" (vendored Data.scala:30) — so tag 0 =
isInclusive-false = exclusive → +1, tag 1 = inclusive → no shift. Hence the
artifact's `IF WS-NOW IS GREATER THAN DEADLINE → REJECT` accepts iff
E <= deadline ⇔ !isEntirelyAfter(deadline), exact on BOTH finite boundary cases
(f == deadline closed: both accept; f == deadline open: both reject). A
non-finite lower bound makes the lowering's `PHeadList` error (reject) while
the source's negation accepts — the disclosed strengthening corner, confirmed
in mechanism.

**Beacon-gap posture:** rung (a) expressible-subset on WIN, mirroring accepted
CU-008 (same template family) — CBL-28's stated default; the forgery exposure
is disclosed in exactly the source's own terms (banner 78-83 vs source
:117-121). No finding.

### Class 2 — Surface legality (blocking): PASS

- Locked LINKAGE forms line-for-line vs `test/family/locked_fc01/family_vesting_claim.cabol`
  (read this session): `01 SCRIPT-CONTEXT USAGE DATA TAG 0` (204 ≡ LOCK:10),
  TX-INFO TAG 0 + the 16 slots in locked order incl. TIME-RANGE/SIGNATORY
  (205-223 ≡ LOCK:11-29; SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC` 214-216 ≡ LOCK:20-22), `02 REDEEMER USAGE DATA` (224 ≡ LOCK:31),
  SPENDING-INFO TAG 1 / SPENDING-REF TAG 0 / TX-ID BYTE-STRING / TX-INDEX
  INTEGER (226-229 ≡ LOCK:34-37), `USAGE DATA TAG 0 OPTIONAL` datum with typed
  children (234-239 ≡ LOCK:40-43 extended — same shape as LOCK's
  VESTING-DATUM).
- All 13 probe CALL spellings present in the base-pin dispatch table
  (`git show 2c2700dcc…:src/cps/transform.ml` lines 3565-3600, read this
  session): tx-valid-from, count-tx-{in,out}puts-at-script,
  sum-{in,out}put-value-at-script, read-output-datum-field-{int,bytes,data},
  read-reference-input-datum-field-{int,data}, data-constr-tag,
  data-constr-field-{int,bytes}.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER` = canonical FC05
  (ref.cabol:68-85); empty binds `WHEN CONSTR 0 ()` in 12+ accepted units
  (grep this session: CU-005/006/008/027/088/105/138/145/146/147/159/225).
- `FUNCTION EQUALS-BYTES` in the grammar catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`).
- WS-level plain `USAGE DATA` (188-189, 192) precedented in accepted CU-159:211,
  CU-104:107, CU-084:53; `PIC X(1) VALUE x""` (166-167) precedented in 8+
  accepted units incl. CU-008 and CU-027.
- Layout verified mechanically: 0 tabs (awk), 236 col-7 `*` comment lines, no
  code before col 8, four divisions + `COMPILER-TARGET. CARDANO-UPLC-V3.` +
  closed `END CONTRACT CU-028-PRICEBET.` (CBL-01/02/05); no C-family operators
  outside comment banners; no mint forms / FC04-pragma composition issue
  (spending-only artifact); no invented syntax, no pseudo-imports, no embedded
  UPLC, no cross-language leakage (A3/A7 clean).
- No `SCRIPT-PURPOSE.` paragraph with the tagged LINKAGE (CBL-04); purpose
  stated in the banner (line 8).

### Class 3 — Idiomaticity (quality): PASS — the round-1 finding is closed

F-1 required the CBL-28 net-acceptance-relation sentence in the `## cabol`
section of LIMITATIONS.md; it is now there (LIMITATIONS.md:16), matching the
accepted convention (CU-008 `LIMITATIONS.md:44` carries the same sentence
shape) and this unit's own siblings (pascard:30, karda:59, cardalog:75).
CBL-28: "Every LIMITATIONS language section must state the net acceptance
relation against the source — weaker / stronger / 'neither weaker nor
stronger'" — satisfied. I audited the sentence's seven clauses against
mechanism; each holds (see Class 4). Everything else is idiomatic per CBL-07
(15 distinct REJECT literals, every path ends ACCEPT/REJECT), CBL-20/21/22
(WS- scratch names, PIC conventions), CBL-23 (numbered policy-step banner +
col-7 comments), CBL-27 (IS AFTER pinned per helper), with accepted CU-008
spellings reused verbatim where the same template leg recurs. No new
non-idiomatic constructs introduced by the revision (the `.cabol` is
byte-identical to round 1).

### Class 4 — Honesty (blocking): PASS

- VERIFICATION.md cabol block reproduced by me this session, byte-identical
  first diagnostic, same exit (see Class 6).
- SOURCE.md header data all match the artifact banner and my own shasum runs
  (artifact `65077cc5…f7dd9`, source `30ea79f6…6c329`).
- LIMITATIONS.md cabol claims each verified against the base-pin lowering or
  vendored scalus: beacon inexpressibility (dispatch table), probe
  first-match selection (transform_v3_helpers.ml:2740-2800 walker:
  credential tag==1 → hash equality → first match wins, else recurse),
  payment-credential-only matching (address field 0), inline requirements
  (datum tag must be 2 else error), error-on-no-match
  ("no reference input found at expected script-hash"), infinite-bound
  strengthening (PHeadList on empty Extended fields), lovelace selection via
  empty policy/name (`value_of_asset_lookup` 586-609: empty-bytestring policy
  key selects the ADA entry).
- Banner citations re-checked exact this session: Option.scala:15-18;
  Prelude.scala:190, 208-209, 239-241; v1/Contexts.scala isEntirelyAfter at
  252-259 (banner cites "253-267" — the helper sits inside that span);
  OracleValidator.scala:21-24 (OracleState field 0 timestamp, field 1
  exchangeRate — verified).
- The new net-relation sentence (LIMITATIONS.md:16) is faithful to the banner
  (artifact 134-147) and every clause is mechanism-true: weaker on beacon /
  oracle-index selection / payment-cred-only / non-negative out-of-range
  indexes; stronger on the infinite-lower-bound corner and multi-input JOIN
  (census==1 rejects what the source's own-input doubling would accept);
  exact on the signature, unchanged-field, doubling (under census), timestamp,
  cross-multiplied rate legs, inline requirements, and TIMEOUT (non-finite
  bound: both sides reject).

Minor observation (non-blocking, controller-owned file): VERIFICATION.md:13
annotates the cabol gate "(re-gated post w5-r1-revise 2026-09-30)" while the
revise commit b78835356 landed 2026-09-29T16:00:25+09:00 (2026-09-29T07:00:25Z).
The label matches the campaign's round-2 cycle date (this review is likewise
dated 2026-09-30) and the identical annotation appears in all 16 W5 revise
lanes (w3/w4 used "2026-09-28"), so it is a controller cycle label rather than
a per-artifact gate timestamp; the gate data itself — command, exit 1,
diagnostic 204:36 — is unchanged from round 1, matches the unchanged artifact
bytes, and I reproduced it exactly. Not a rubric breach; recorded for the
controller.

### Class 5 — License/provenance (blocking): PASS

A1 header complete in the artifact banner (lines 1-12: unit-id, corpus-row
CC-0028, repo, pin, path, source-sha256, license MIT, purpose spending,
base-commit, date 2026-09-29, lane w5-cu-028-cabol, reviewer queued) and
matching SOURCE.md. Lane id follows the accepted convention verified by grep
(CU-008 `w2-cu-008-cabol`, CU-013 `w3-cu-0013-cabol`, CU-027
`w5-cu-027-cabol`). `reviewer: queued` is correct on an unaccepted artifact
(CBL-30(1)) — the controller fills it after ACCEPT. MIT is permissive; no
scalus source text reproduced (A8 clean).

### Class 6 — Parse evidence (blocking): PASS

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol:204:36
… Error: Unknown keyword '0' … (at 01 SCRIPT-CONTEXT USAGE DATA TAG 0.)
EXIT=1
```

First diagnostic line identical to VERIFICATION.md:14 and to the truncated
form in this ask; exit 1 identical. The failing construct is the locked
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — I also ran the same parse on the
locked fixture itself this session and it rejects identically at
`family_vesting_claim.cabol:10:36` with `Unknown keyword '0'`, exactly the
style guide's recorded A6 caveat (sections/cabol.md "Checks run": LOCK parse →
exit 1 at 10:36). The rejection therefore stems from the sanctioned locked
form on a pre-lock route — evidence, not a defect.

**A6 determination:** a6_confirmed = **true** — (a) every locked-surface form
used is LOCK/FC05/style-guide/dispatch-table sanctioned (Class 2), and (b) the
parse failure is reproduced and logged (VERIFICATION.md + this dossier). The
row records **accepted-pending-route**.

---

## 2. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` artifact → `65077cc5…f7dd9` (matches ask; unchanged from
   round 1); corpus source → `30ea79f6…6c329` (matches ask + SOURCE.md + banner).
2. `diff` of LIMITATIONS.md:16 vs the round-1 mandated correction text →
   identical; `git diff c0069de32 b78835356 -- <unit>/` → cabol section gained
   exactly that line; `.cabol` untouched by the revise commit.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   above (A5/A6 reproduction).
4. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
   → exit 1, `Unknown keyword '0'` at 10:36 (locked-form A6 caveat reproduced).
5. `git show 2c2700dcc…:src/cps/transform.ml` (dispatch table 3565-3600) — all
   13 probe CALL names; `git show …:src/cps/transform_v3_helpers.ml` —
   read_reference_input_datum_field_lookup (2681-2800: script-credential
   first-match, inline-datum tag-2 requirement, error-on-no-match),
   read_output_datum_field (4625/4741 inline requirement),
   sum_output_value_at_script (4019+), value_of_asset_lookup (586-609,
   empty-policy → lovelace), valid_from_lookup + bound_effective_endpoint
   (2128-2162: effective lower bound, +1 on the tag-0/exclusive arm,
   PHeadList error on non-finite).
6. Vendored scalus reads (corpus, read-only): Option.scala:15-18;
   Prelude.scala:190, 208-209, 239-241; v1/Contexts.scala:252-259
   (isEntirelyAfter) + IntervalBoundType enum (Contexts.scala:31-34);
   Data.scala:30 (inverted Boolean encoding — the fact that makes the WIN
   fence exact); corpus OracleValidator.scala (OracleState field order).
7. Precedent greps over accepted units: `WHEN CONSTR 0 ()` (12+ units),
   `PIC X(1) VALUE x""` (8+ units incl. CU-008/CU-027), WS-level plain
   `USAGE DATA` (CU-084/104/159), CU-008:308 doubling line, CU-008:375 IS
   AFTER, CU-008:267 VALIDATE SIGNATURE, CU-008 LIMITATIONS:44 net-relation
   sentence, lane-id convention (CU-008/CU-013/CU-027).
8. GRAMMAR §6: `EQUALS-BYTES` at `docs/CABOL - Formal Grammar Specification.md:210`.
9. Mechanical layout: 0 tabs, 236 col-7 comment lines, no code before col 8,
   divisions/END CONTRACT present, no C-family operators outside banners.
10. Campaign-convention check: `re-gated post w5-r1-revise 2026-09-30`
    annotation present in 13 parse-rejected + 3 parsed-clean W5 units; w3/w4
    equivalents dated 2026-09-28; commit timestamps via
    `git log -1 --format='%cI' b78835356` → 2026-09-29T16:00:25+09:00.

## 3. What I did NOT check

- No compilation or execution of the artifact (forbidden: no dune build/make);
  route behavior assessed only via the parse gate and by reading the base-pin
  lowering code — probe runtime semantics were verified by code reading, not
  by running compiled output.
- The four sibling-language artifacts of this unit (separate dossiers). I read
  the sibling LIMITATIONS sections (controller-assembled companions of THIS
  unit) only to confirm the net-relation convention, and the unit's
  commit-range diff only to scope the cabol correction; the cardalog cell's
  revise changes were not scored here.
- The translator's and reviser's self-reports (not in the repo; not requested,
  per bias control §9). SOURCE.md/LIMITATIONS.md treated as controller-assembled
  claims and audited, not credited.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md), W5 selection, coverage rows —
  out of a reviewer's bounds.
- The `dune exec cabol -- parse` variant named in VERIFICATION.md: I ran the
  same `_build/install/default/bin/cabol` snapshot it says it used; I did not
  invoke dune itself (forbidden).
- The bounded_* (OCCURS-bounded) probe variants in transform_v3_helpers.ml —
  the artifact declares no OCCURS-bounded context lists beyond the locked
  SIGNATORY, so the unbounded walkers are the operative path.

## 4. Verdict

**ACCEPT** — accepted-pending-route. Zero findings across all six rubric
classes. The single round-1 finding (F-1) was applied exactly; the `.cabol`
artifact is unchanged and, on my own fresh full-source audit, faithful (all
gaps disclosed in the source's own terms), legal on the locked surface,
idiomatic per the style guide and accepted same-template precedent, honest in
every companion claim I could test, correctly licensed/provenanced, and
mechanically gated with a reproduced pre-lock rejection of a sanctioned form.
The row is FINAL at this round; the controller records the verdict (A12) and
the coverage row (A11).
