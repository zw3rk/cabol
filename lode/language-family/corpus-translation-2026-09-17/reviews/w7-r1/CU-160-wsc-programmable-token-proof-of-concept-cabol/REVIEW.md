# REVIEW — CU-160-wsc-programmable-token-proof-of-concept × cabol (W7 r1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.cabol`
  (305 lines, sha256 `ab5142ad4aa7fa2dda520e92c5118ea4ebdb0b866db7d9c543e51e78f736db3f` —
  verified by my own `shasum -a 256`, matches the ask's pin).
- **Corpus source of record:** `repositories/input-output-hk/wsc-poc/2e815a1c034b/src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs`
  — read IN FULL (1948 lines); sha256 verified `99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e`,
  matching the ask, the artifact header (:6), and units.jsonl row CC-0160.

Bias control: the translator's self-report was not in the repo and was not requested or
reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited claim-by-claim
against reality; no companion claim was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Subject: the pinned module hosts three validators — `mkProgrammableLogicBase`
(:793-821, SPENDING), `mkProgrammableLogicGlobal` (:1283-1389, REWARDING/TransferAct),
`mkProgrammableSeize` (:1405-1446, REWARDING/SeizeAct). The lane declared the base spend
validator as the rendered subject (LD-C3: one ScriptInfo constructor per LINKAGE), header
`:8` `purpose: spending+rewarding` + banner :34-43, with both rewarding validators recorded
as dropped alternatives in the banner AND LIMITATIONS (:9-10 of the cabol section) and
SOURCE.md (:21) — a complete CBL-29 subject disclosure; per the ask this is the judged
dimension for multi-validator sources, and the unit-level posture divergence across the
five languages (pascard spending-only vs cabol/karda/cardalog dual-purpose disclosures) is
a controller reconciliation item, not a per-cell defect.

Leg-by-leg trace of the chosen subject (`mkProgrammableLogicBase`, source :793-821):

| Source leg | Artifact | Status |
|---|---|---|
| Redeemer `BaseSpendRedeemer = SpendViaGlobal i \| SpendViaSeize i`, tags 0/1 (:786-791) | `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 (WS-WITNESSED-INDEX)` / `WHEN CONSTR 1 (WS-WITNESSED-INDEX)` (:248-254) | rendered |
| tag outside 0..1 errors (`punsafeCase`, :818 + note :812-817) | `WHEN OTHER REJECT BECAUSE "DELEGATION REDEEMER TAG NOT RECOGNISED"` (:255-257) — same fail outcome | rendered |
| claimed = globalCred / seizeCred by arm (:818) | `MOVE WS-GLOBAL-SCRIPT-HASH TO WS-CLAIMED-HASH` / `MOVE WS-SEIZE-SCRIPT-HASH` (:250, :253); parameters as disclosed `PIC X(28) VALUE SPACES` placeholders (:172-174) | rendered (relocated params, below) |
| wdrls = TxInfo field 6 as Map (:810) | `03 WITHDRAWALS USAGE DATA MAP-OF DATA TO INTEGER` at LINKAGE position 7 (0-based 6), 16-field TxInfo layout (:204-224) — matches LOCK's layout and `src/common/plutus_v3.ml:27` (`let wdrl = 6`) / `:171` (`6 wdrl — Map StakingCredential Lovelace`), both read by me | rendered |
| witnessed = KEY of the map entry at the redeemer's index, lovelace unread (:819) | step-counted `PERFORM VARYING WS-W-CRED, WS-W-AMOUNT IN WITHDRAWALS`, target step = index+1, only the key consumed (`WS-W-AMOUNT` bound but unused) (:282-299) | rendered |
| witnessed == claimed (Data equality of credentials, :820-821) | `data-constr-tag` = 1 pin + `data-constr-field-bytes` field 0 = claimed hash (:286-297) — exact for `Credential Script = Constr 1 [hash]`, whose encoding I verified at `src/cps/transform_v3_helpers.ml:138-147` (`construct_script_credential` builds `ConstrData 1 [hash]`) | rendered |
| DropList n ≤ 0 → list unchanged → first entry (Haskell drop; :819 via `pdropList`) | `COMPUTE WS-W-TARGET = WS-WITNESSED-INDEX + 1` clamped to ≥ 1 (:278-281) — exact, negative case included. `pdropList` verified at the pinned corpus commit: `SmartTokens/Core/Builtins.hs:50-53` = `pforce $ punsafeBuiltin PLC.DropList`, whose doc note reads "A negative count is treated as zero -- the list comes back unchanged, matching Haskell's 'drop'" | rendered |
| index out of bounds → `phead` on `[]` errors (tx fails) | walk exhausts with `WS-W-FOUND = 0` → `REJECT BECAUSE "NO WITHDRAWAL ENTRY AT THE WITNESSED INDEX"` (:300-303) — same fail outcome | rendered |
| parameters are the two designated stake validators' credentials (:761-763) | fail-closed placeholders as shipped; exact on script-credential deployments; stronger on the degenerate payment-key-parameter corner (tag-1 pin) — recorded in banner :121-125 and LIMITATIONS :11-12 | rendered + recorded deviation |

Dropped material, all recorded (banner :91-125, LIMITATIONS :9-17): both rewarding
validators with their full leg inventories (params decode :883-926, input aggregation
:374-519, transfer proofs :947-1039, mint proofs :1073-1123, output containment :597-752,
seize pairing/delta :1555-1689 + :1832-1947, issuer witness :1441-1443); the exported
helper library; the host-side redeemer constructors :1186-1237. I spot-checked every one of
those line ranges against the source — all accurate (one tail imprecision, §3 below).
Purpose never swapped: the declared subject IS the module's spending validator, and the
dual purpose is disclosed, not hidden.

Net acceptance relation stated per CBL-28 (banner :127-141): as shipped accepts nothing
(fail-closed); deployed with real hashes exact against the base validator on
script-credential deployments (the protocol's only deployments per :761-763) and stronger
on the degenerate parameter corner; weaker than the module's end-to-end spend authorization
because the delegated stake validator's own invariants (:764-766) are not rendered. All
three directions are correct on my reading of the source.

No silent simplification found: every unrendered leg appears in both the banner and
LIMITATIONS.md.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned; I checked each against LOCK
(`test/family/locked_fc01/family_vesting_claim.cabol`), the FC set, the formal grammar
(read in `src/parser/`), and prior-wave accepted artifacts:

- Locked tagged LINKAGE (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO … TAG 0.` /
  `03 FILLER USAGE DATA. *> …` / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA
  TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.`
  / `04 TX-INDEX USAGE INTEGER.` / `03 FILLER USAGE DATA. *> Maybe Datum`) — byte-pattern
  identical to LOCK:10-37 (datum sub-record honestly reduced to FILLER; the base spend
  reads no datum, source :793).
- `USAGE DATA MAP-OF DATA TO INTEGER` — grammar-sanctioned: `map_of_clause: MAP_OF
  map_type TO map_type` with `map_type: BYTESTRING | INTEGER | DATA`
  (`src/parser/parser.mly:464-470`, read by me); MAP-OF surface precedented at CU-084
  `.cabol:67` (pilot, accepted) with BYTESTRING keys.
- `PERFORM VARYING k, v IN <map> … END-PERFORM` — CU-084 `.cabol:98-102` (accepted).
- `EVALUATE MATCHING … WHEN CONSTR 0 (bind) … WHEN CONSTR 1 (bind) … WHEN OTHER …
  END-EVALUATE.` — CBL-15, FC05:68-88; per-arm single-Int bind reuse precedented at
  CU-052 `.cabol:169-170` (w3), COMP-5 bind targets per FC05:48.
- `CALL "data-constr-tag" USING v RETURNING w` and `CALL "data-constr-field-bytes"
  USING v 0 RETURNING w` — real builtins (`src/cps/transform.ml:3640-3642`, registry read
  by me; arity errors at :2910/:2952 confirm the (data-var, field-index)+RETURNING shape).
- `COMPUTE`/`ADD`/`MOVE`/word relationals (`IS LESS THAN`, `IS NOT EQUAL TO`)/
  `REJECT BECAUSE`/`ACCEPT.`/`END CONTRACT` — FC set (FC03:52-67, FC05) and grammar.
- `PIC X(28) VALUE SPACES` placeholder — CBL-30(3), CU-084 `.cabol:50` accepted spelling.
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE — correct per CBL-04 (TAG 1 on
  SPENDING-INFO is the one purpose declaration; purpose stated in the banner).
- No invented syntax, no host-language paths (CBL-12 clean), no imports/embedded UPLC
  (A7 clean). Fixed-column discipline verified mechanically: 0 tab lines; leading-space
  census = 6 (215 comment lines, `*` at col 7), 7 (18 lines: divisions/sections/01s/
  paragraphs, Area A col 8), 10 (14 lines: 02/05-level col 11), 11 (10 lines: sentences
  col 12+), 13+ (deeper Area-B continuations) — LOCK/FC-shaped. All 13 non-ASCII lines
  are em-dash comment-banner lines (established convention: CU-084 ×1, CU-213 ×36,
  CU-229 ×25).
- `EXIT PERFORM` correctly not relied upon; the GAP-L9 no-op citation is accurate
  (`lode/GAPS.md` GAP-L9 item 1: "CPS lowers to VUnit (no-op)") — hence the run-to-
  exhaustion walk with a target-step guard.
- Route behavior is not the legality test: the parse failure at the locked `TAG 0` form
  (§6) is the same rejection LOCK itself suffers at 10:36 — pre-lock evidence per A6, not
  a defect.

## 3. Idiomaticity (quality) — PASS (two non-blocking observations)

Reads like the FC03/CU-083 family: verb-noun paragraphs tracing the source validator
(`VALIDATE-BASE-SPEND.` / `CHECK-WITNESSED-DELEGATION.`), `WS-` scratch groups with
banner-documented roles, numbered policy-step comments (CBL-23), four distinct REJECT
literals (CBL-07 — finer-grained than the sibling CU-083, which shared one), REJECT
inside a PERFORMed sub-paragraph per FC03 CHECK-THRESHOLD, lane id `w7-cu-0160-cabol`
matching the wave convention (`w3-cu-0052-cabol`, `w7-cu-0083-cabol` observed).
Observations, neither requiring revise:

1. The banner's "library internals consumed by the dropped validators" (:109-115)
   includes `pisScriptInvokedEntries` (:346-358), which the source itself says no
   validator calls anymore (retained benchmark scan baseline, source :339-344). The
   banner's own label "the retained withdrawal-scan baseline" already discloses this, and
   the item has zero policy content either way — a precision nicety, not an overstatement
   of fidelity.
2. The helper range "sorted-merge value unions 194-319" ends one statement early —
   `pvalueUnionFast` spans :319-324. Trivial; the cited material is all gap-recorded.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the banner / VERIFICATION.md audited;
none overstated, none fabricated:

- Both sha256 pins verified by my own `shasum -a 256`.
- Parse claim reproduced byte-for-byte, same path:line:col and message (§6).
- "pdropList is the forced DropList builtin (Builtins.hs 50-53, read at the pinned
  commit)" and "DropList … returns the list unchanged for n <= 0" — verified verbatim at
  the pinned corpus commit (definition :50-53; doc note quoted in §1). The LIMITATIONS
  uncertainty note ("pinned outside the mirror; no mirror test pins the negative case")
  is accurate — the pin is the builtin's doc note, and the lane says so.
- "TxInfo field 6 = wdrl … V3 wire serves a Map (plutus_v3.ml)" — verified
  (`src/common/plutus_v3.ml:27,171`).
- "Credential Script = Constr 1 [hash], transform_v3_helpers.ml 140-147" — verified
  (`construct_script_credential` at :138-147 builds Constr 1 [hash]).
- Source line citations spot-checked throughout (§1 table + gap ranges) — accurate except
  the trivial :194-324/:194-319 tail noted in §3.
- "as shipped the artifact accepts nothing (fail closed)" — consistent with the accepted
  CU-084 placeholder spelling (28 SPACES bytes vs a real 28-byte script hash); direction
  correct and disclosed in three places (banner :87-89, :168-171; LIMITATIONS :11).
- Static self-check claims in LIMITATIONS (:20): "CU-052:12=76, CU-052:6=87, CU-053:5=83"
  — I measured all three myself; exact. CU-160's own header lines 6/12 measure 87/76,
  matching the claimed accepted shapes.
- units.jsonl row CC-0160 read by me: repo/pin/path/sha256/category all match the header;
  `license: unknown` recorded verbatim per the empty corpus license record — the
  disclosure is the judged dimension (the user settled the promotion on 2026-09-30), and
  it is honest.
- VERIFICATION.md's cabol section (command, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic line) matches my own run exactly; the
  pascard controller-fix note matches the observed file state (pascard mtime 14:59, after
  the other siblings).
- CU-083's key-shape caveat (plutus_v3.ml naming the key StakingCredential) is not
  repeated here and does not need to be: this source's own parameter typing
  (`PAsData PCredential`, compared directly at :818-821) pins the bare-Credential
  reading, and the artifact fails identically to the source on any wrapper-wrapped key
  (equality fails both ways). No missing limitation.
- Not credited as proof: "Provenance verified by lane: yes (5/5)" and the lane's
  self-described static checks — I re-verified the substance myself instead.

## 5. License / provenance (blocking) — PASS

Header (:1-12) carries all twelve A1 fields in canonical order: unit id, corpus row
CC-0160, repo, pinned commit, source path, source sha256, license `unknown` (verbatim
from units.jsonl), purpose, base commit, date 2026-09-30, lane `w7-cu-0160-cabol`,
reviewer `queued` — correct for a first review round (the queued-plus-reviewer-id rule
applies only to artifacts already through an earlier round). CONTRACT-ID derived from the
unit id per CBL-20; AUTHOR/DATE-WRITTEN present; SOURCE.md repeats the full block. No
GPL/AGPL hygiene issue: the corpus license record is empty and the row is a disclosed
user-ruling promotion — judged as disclosure, which is correct.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced it myself,
from `/Users/angerman/Projects/zw3rk/cabol`, using the exact binary the ask names:

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.cabol:202:36
… Error: Unknown keyword '0'
EXIT=1
```

Identical first diagnostic line (prefix-truncated identically in VERIFICATION.md:14 and
the ask) and identical exit 1. Line 202 is the locked `01 SCRIPT-CONTEXT USAGE DATA
TAG 0.` declaration — the very form LOCK itself is rejected on at 10:36 by the same
pre-lock route (style-guide A6 caveat, verified 2026-09-22). Expected locked-surface
rejection: evidence, not a defect.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by
the locked fixture, the formal grammar, the style guide, or prior-wave accepted precedent
(enumerated in §2 — including the one composition the lane itself flagged for review, the
non-positive-index clamp, which is a plain IF/MOVE over attested forms whose semantic pin
I verified independently in the pinned corpus source); and (b) the parse failure is
reproduced by me and logged in VERIFICATION.md.

## Checks run

1. `shasum -a 256` on the artifact and the corpus source — both match the ask's pins,
   the artifact header, and units.jsonl CC-0160.
2. Read the corpus source `ProgrammableLogicBase.hs` in full (1948 lines) + the pinned
   dependency `SmartTokens/Core/Builtins.hs:40-60` (pdropList) at the pinned commit.
3. Read the artifact in full; mechanical layout checks (leading-space census, 0 tabs,
   non-ASCII confinement to comment banners).
4. `_build/install/default/bin/cabol parse <artifact>` from the repo root — exit 1,
   diagnostic reproduced (§6). No dune/make invoked.
5. Read LOCK, FC03, FC05 in full; precedent reads CU-084 (pilot, accepted), CU-052 (w3),
   CU-083 (same-wave sibling, convention context only — not credited as accepted
   precedent; its own review dossier was read after my form-sanction analysis was done,
   for convention cross-check only).
6. Compiler-source verifications: `src/parser/parser.mly:440-470` (map_of_clause /
   map_type: DATA keys sanctioned); `src/cps/transform.ml:2910-3010, 3640-3643`
   (data-constr builtin registry + arity); `src/cps/transform_v3_helpers.ml:138-147`
   (script credential = Constr 1 [hash]); `src/common/plutus_v3.ml:27,171` (wdrl = field
   6, Map).
7. units.jsonl CC-0160 row read; GAPS.md GAP-L9 EXIT-PERFORM no-op entry read.
8. Line-length verification of the LIMITATIONS static-check claims (CU-052:12=76,
   CU-052:6=87, CU-053:5=83) and of CU-160's own header lines (6→87, 12→76).

## What I did NOT check

- I did not compile or execute the artifact (forbidden by the ask). Route-time semantics
  — MAP-OF DATA walk ordering at runtime, redeemer integer binds beyond int64 width
  (S9(18) COMP-5), the VALUE SPACES comparison at runtime — remain controller-owned
  route-gate territory. Width note for the controller, not a defect: even under a
  hypothetical wrap-to-negative reading of an out-of-range redeemer index, the clamp
  would only ever make the walk examine entry 1, which accepts exactly what a legitimate
  index-0 witness accepts (the designated stake credential present in withdrawals), so
  the delegation invariant is not weakenable through that corner; and the bind may
  equally fail closed at decode time.
- I did not verify the "#151 VALUE-width check" claim (compiler rejecting a VALUE
  literal narrower than PIC X(28)) by experiment; inherited verbatim from the accepted
  CU-084 banner and immaterial to any verdict here.
- I did not review the sibling-language artifacts (.pascard/.abas/.karda/.clog) as cells;
  their companion rows were read only for the unit-level posture picture. The disclosed
  postures diverge by design (karda: no entry; cardalog: reject-all with tag facts;
  pascard: fail-open documented) — per the ask a controller reconciliation item
  (CBL-29/KRD-18), not a per-cell defect; the cabol cell's own disclosure is complete
  and internally consistent.
- I did not open the upstream wsc-poc license material; units.jsonl records the empty
  license record and the ask directs judging the disclosure (which matches, verbatim
  `unknown`) rather than the settled license question.
- I did not credit any lane self-report (provenance_ok 5/5, static self-checks) as
  proof; the verifiable substance was re-checked by me instead.

## Findings

None blocking. Two non-blocking observations recorded for the controller:

1. (§3.1) The banner's blanket "library internals consumed by the dropped validators"
   includes the benchmark-retained `pisScriptInvokedEntries`, which the source says no
   validator calls; the banner's own "retained … baseline" label discloses it. Zero
   policy content; no action needed.
2. (§3.2) Helper range "194-319" should end at 324 (`pvalueUnionFast`); trivial citation
   imprecision in a gap record, no fidelity impact.

Verdict: **ACCEPT** — the artifact may be recorded accepted-pending-route (a6_confirmed
true, route rejects on the locked surface exactly as LOCK does).
