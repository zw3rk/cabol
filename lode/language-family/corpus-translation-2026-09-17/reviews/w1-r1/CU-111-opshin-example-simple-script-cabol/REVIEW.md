# Senior review — CU-111-opshin-example-simple-script × cabol (W1 round 1)

**VERDICT: REVISE** — three exact corrections (F-1 class 2 recording, F-2 CBL-28
net-relation recording/precision, F-3 class 5 header lane token). Rubric §2: any
class-2 or class-5 finding ⇒ `REVISE`. F-2 is a recording-precision correction
under A2/A10/CBL-28, **not** a class-4 REJECT trigger (nothing fabricated; the
underlying disclosure exists — compare pilot-r1 CU-017-cabol, which considered
REJECT for the identical situation and rejected it). **a6_confirmed: false** —
rubric §5(b) is satisfied (the parse failure is reproduced below and logged in
VERIFICATION.md byte-identically), but §5(a) cannot be certified while F-1 is
open: the TAG-less `USAGE DATA OPTIONAL` spelling sits in Phase 8's
"Open decisions outside the locked fixtures" and is not recorded/routed in
LIMITATIONS.md (pilot-r1 CU-017-cabol R2: "I cannot certify an undefined
spelling as sanctioned; it needs a grammar-gate ruling routed by the
controller"). Once F-1..F-3 are applied, an r2 reviewer can confirm a6: every
other form is individually authority-sanctioned (§ Class 2 inventory) and the
rejection point (108:36, `TAG 0`) is the LOCK-identical boundary the style
guide records as expected pre-lock rejection.

- **Campaign:** corpus-idiomatic W1 review round 1 (plan T-14/T-21), campaign
  base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in repo
  history (`git cat-file -t 2c2700dcc…` → `commit`). Review HEAD this session:
  `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts…",
  2026-09-23 13:03:14 +0900), branch `integration/corpus-idiomatic-translation-20260917`.
- **Reviewer identity:** model qwen3.8-max (`qwen-alibaba-model-studio-intl`),
  fresh context, reasoning xhigh; identity date pinned by the review ask:
  2026-09-22 (the session ran against HEAD `6697c680e`, committed 2026-09-23
  13:03 +0900 — recorded for honesty). Reviewer ≠ author; no lane output was
  written to.
- **Bias control:** the translator's self-report is not in the repo and was not
  requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
  treated as controller-assembled claims and audited against the artifact, the
  source, the authorities, the ledgers and the route; none was credited as
  proof. Sibling w1-r1 review dossiers were not read (independence).

## Artifact identification (all hashes verified this session)

| Item | sha256 | Result |
|---|---|---|
| `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol` | `fdcc05df7e725acacdd53817f0a8f7a1f3911e05f42cd66bcbc4a332bebbcc84` | matches the ask pin and the coverage.jsonl row's `artifact_sha256` |
| corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py` | `768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c` | matches the ask pin, SOURCE.md, the artifact header and catalogue-map.jsonl CC-0111 |
| LOCK `test/family/locked_fc01/family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` | matches the style-guide pin |
| AUTH `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches the style-guide pin (`454ed2ab…f9bf4`) |

Corpus row (catalogue-map.jsonl, read-only): CC-0111, "OpShin example — Simple
script", category "Basic validation / tutorial", license **MIT**, wave W1,
"on-chain Spending", source repo/commit/path as pinned — all consistent with
SOURCE.md and the artifact header.

## Class 6 — Parse evidence: **PASS** (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact
command; no build was run — prohibited, and none was needed):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol
examples/…/CU-111-opshin-example-simple-script.cabol:108:36: examples/…/CU-111-opshin-example-simple-script.cabol:108:36: Syntax error

 108 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT=1
```

- My exit code: **1**. My first diagnostic line matches VERIFICATION.md's
  recorded diagnostic and the ask-quoted line **byte-for-byte**, including the
  doubled `path:108:36:` prefix.
- VERIFICATION.md (cabol section) records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the diagnostic with source-line excerpt —
  complete per rubric class 6 / A5.
- The failure point is `TAG 0` on the LOCK-identical line
  (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, artifact :108 = LOCK:10) — the same
  boundary and message class the style guide's own A6 note records for LOCK
  (exit 1, `Error: Unknown keyword '0'` at `10:36`). This is A6 evidence, not
  a defect.
- Context note (O-5): the binary `_build/default/src/cabol.exe` is dated
  Sep 14 08:54 (pre-dates the Sep 18 baseline pin commit). The command reported
  no missing/stale executable, and my reproduction matches the gate's recorded
  diagnostic exactly, so the evidence chain is consistent; per the ask I did
  not rebuild.

## Class 1 — Fidelity: **PASS with one recording correction (F-2)**

Source read in full (117 lines). Every policy-bearing element traced:

| Source (simple_script.py) | Artifact | Status |
|---|---|---|
| `RequireSignature` CONSTR_ID 0, `vkeyhash in signatories` (:5-8, :60-61) | banner :31; `WHEN CONSTR 0 (RS-VKEY-HASH)` → `VALIDATE SIGNATURE OF RS-VKEY-HASH` (:149-154) | **Exact** — Phase 8 LD-C3: "VALIDATE SIGNATURE tests whether the full beneficiary key hash is in that signatory list" (AUTH :566-568). 28-byte typing vs source's variable-length bytes disclosed (LIMITATIONS :31) |
| `RequireAllOf` CONSTR_ID 1, `all([...])` (:11-14, :62-65) | `WHEN CONSTR 1` → `REJECT BECAUSE "NESTED REQUIRE-ALL-OF NOT EXPRESSIBLE"` (:155-161) | Fail-closed (CBL-28 rung b — accepting without evaluating children would authorize unverified signature policies); empty-list accept loss disclosed (LIMITATIONS :25; artifact :158-159). Never weaker (artifact accepts nothing on this arm) |
| `RequireAnyOf` CONSTR_ID 2, `any([...])` (:17-20, :66-69) | `WHEN CONSTR 2` → `REJECT BECAUSE "NESTED REQUIRE-ANY-OF NOT EXPRESSIBLE"` (:162-167) | Fail-closed, disclosed (LIMITATIONS :26); empty-list reject matches source |
| `RequireMOf` CONSTR_ID 3, `sum(...) >= script.num` (:23-27, :70-79) | `WHEN CONSTR 3 (MO-NUM, MO-SCRIPTS)` → `IF MO-NUM IS LESS THAN 1 ACCEPT ELSE REJECT BECAUSE "NESTED REQUIRE-M-OF NOT EXPRESSIBLE" END-IF` (:168-178) | num ≤ 0 leg exact for well-formed child lists (sum of {0,1} ≥ 0 ≥ num); num ≥ 1 fail-closed, disclosed (LIMITATIONS :24). Malformed-nested-child corner mislabeled in the banner — **F-2** |
| `RequireBefore` CONSTR_ID 4, closed `<= t` / open `< t` / PosInf False / NegInf True (:30-34, :80-92) | `WHEN CONSTR 4` → `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE RB-UNIX-TIME` (:179-185) | Divergences itemized and **arithmetically verified this session** against the effective-bound convention (closed b→b, open b→b−1; AUTH :568-570 effective-bound rule; TIME_VALIDATION_GUIDE.md:70-71 `IS BEFORE` = RANGE-END < operand): closed b==t artifact rejects / source accepts (1 tick stronger); open b==t artifact accepts / source rejects (1 tick weaker); NegInf-upper source accepts / artifact rejects; PosInf-upper both reject. All four deltas exactly as LIMITATIONS :27 states |
| `RequireAfter` CONSTR_ID 5, closed `>= t` / open `> t` / PosInf True / NegInf False (:37-41, :93-105) | `WHEN CONSTR 5` → `… IS AT OR AFTER RA-UNIX-TIME` (:186-191) | Verified: closed arm exact; open arm accepts effective start ≥ t where source needs ≥ t+2 (≤2 ticks weaker, LIMITATIONS :28 exact); PosInf-lower source accepts / artifact rejects; NegInf-lower both reject. CBL-27 opshin-family inclusive spelling (`IS AT OR AFTER`, CU-112 r1-ACCEPT precedent); the strict alternative `IS AFTER` would be 1 tick **stronger** on the closed arm, which CBL-26 forbids — choice correct |
| else `assert False, "Invalid simple script passed"` (:106-107) | `WHEN OTHER REJECT BECAUSE "INVALID SIMPLE SCRIPT PASSED"` (:192-195) | Exact (message preserved, CBL-14 WHEN OTHER present) |
| `validator(script, context)`, datum+redeemer ignored, script = build-time parameter, `--force-three-params` (:111-116) | Parameter relocated to the spending datum; redeemer stays ignored (`02 REDEEMER USAGE DATA.` :128, read nowhere); missing datum → `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:198-200) | CBL-30(3) default relocation, disclosed as an instance/trust-model change in banner :39-48 and LIMITATIONS :30. Purpose never swapped: spending throughout (header :8, catalogue row) |
| Datum shapes / CONSTR_IDs 0-5 (:5-51) | banner :29-37 | All six tags and field layouts match the source dataclasses |

Banner source-line citations spot-checked and accurate: :111-116 (validator +
deployment comment), :5-51 (CONSTR_IDs), :60-107 (if/elif chain), :112 ("pass
it into the build command"). No silent simplification found. The only fidelity
defect is the direction-label/recording precision of F-2 (banner :77-84 vs the
malformed-nesting corner).

## Class 2 — Surface legality: **FAIL (blocking, recording) — finding F-1**; all other forms sanctioned

Locked projection: difflib of artifact :108-137 against LOCK:10-43 shows
**only** blank lines, the datum-slot comment, and the datum declaration itself
differ — everything else is byte-identical to the locked fixture.

Form inventory (evidence per form):

| Form (artifact line) | Sanction |
|---|---|
| `USAGE DATA TAG 0/1` (:108, :109, :130, :131) | LOCK:10, 11, 34, 35; CBL-09 |
| `USAGE POSIX-TIME-RANGE` field named `TIME-RANGE` (:117) | LOCK:19; AUTH :560; CBL-18 ("the verb binds it by name") |
| `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (:118-120) | LOCK:20-22; AUTH :560-565 |
| `PIC X(32) USAGE BYTE-STRING`, `USAGE INTEGER` (:132-133) | LOCK:36-37 |
| `USAGE DATA OPTIONAL` **with no TAG** on a sum payload (:137) | LOCK:40 sanctions the OPTIONAL clause in this slot; AUTH :590-591 "OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG"; the sum-payload variant is AUTH's own **open decision** (:1279-1284 "Define CABOL's general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape"). Precedent chain: pilot-r1 CU-017-cabol **R2 (class 2, blocking-recording)** forced the LIMITATIONS record ("the spelling itself defensible… not recorded in LIMITATIONS.md"; "I cannot certify an undefined spelling as sanctioned"); pilot-r2 CU-017-cabol ACCEPTed with the record applied ("The declaration should stay as it is"); pilot-r1 CU-019-cabol A-1 adjudicated the slot sanctioned **because** "documented in-artifact (lines 98-99) **and in LIMITATIONS (line 35)**". CU-111 has the in-file comment (:134-136, accurate) but **no LIMITATIONS record** (grep `TAG|OPTIONAL|open decision` over CU-111 LIMITATIONS.md → 0 hits) ⇒ **F-1** |
| `IF … IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (:147, :198-200) | LOCK:47-55 verbatim shape incl. the ELSE literal; AUTH :592-597; pilot-r2 CU-017 R3 |
| `EVALUATE MATCHING` + `WHEN CONSTR n (binds)` + `WHEN OTHER` + `END-EVALUATE` (:148-196) | CBL-15 / FC05:68-88; implemented at `src/parser/parser.mly:1625-1631, 1638-1646` (`when_constr_arm`, binds = identifiers or `_`) |
| In-arm `IF … ACCEPT ELSE REJECT … END-IF` (:173-178) | `when_constr_arm` takes `nonempty_list(statement)`; `accept_statement` is a statement (parser.mly:1950-1952); in-arm ACCEPT attested by pilot-r2 CU-017 ("in-arm ACCEPT … parser.mly:1951 + LOCK:52") and FC05 in-arm IF/REJECT (:71-74) |
| Terminal `ACCEPT` after `END-EVALUATE`, sentence closes at `END-IF.` (:196-200) | LOCK:52-55; FC05:88-89; CU-005 :145-150 (r1 ACCEPT) |
| `VALIDATE SIGNATURE OF RS-VKEY-HASH` (bare, WS bind target, :154) | parser.mly:1856-1857 (implemented); FC07:37 / FC05:75 / CU-017:156 (r2 ACCEPT: "✓ implemented"); CBL-17 single-signer DO |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER RA-UNIX-TIME` (:190-191) | LOCK:50-51 qualified shape (CBL-18/CBL-27 opshin inclusive spelling); unqualified WS operand: parser.mly:1869-1872 takes any identifier, FC01:41 bare form; CU-039:151 sibling. Lane honestly flagged the combination as "attested halves … not attested verbatim" (LIMITATIONS :36); same composition logic sanctioned in pilot-r1 CU-005-cabol (qualified locked shape + grammar-floor relational) |
| `… IS BEFORE RB-UNIX-TIME` (:184-185) | GRAMMAR §5 (`docs/CABOL - Formal Grammar Specification.md` :150 `VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>` — style guide declares GRAMMAR a floor); parser.mly:1871; semantics TIME_VALIDATION_GUIDE.md:70-71; locked-qualified combination sanctioned in pilot-r1 CU-005-cabol (its :128 is the identical spelling; r1 ACCEPT, a6 true) |
| `REJECT BECAUSE "<literal>"` ×5, all distinct (:160-161, :166-167, :176-177, :195, :199) | CBL-07; parser.mly:1934-1935 |
| `IF MO-NUM IS LESS THAN 1` word relational (:173) | CBL-13 |
| WS bind group `01 WS-BIND-SIMPLE-SCRIPT.` with `PIC X(28)` / `USAGE DATA` / `PIC S9(18) USAGE COMP-5 VALUE 0` children (:97-104) | FC05:39-53 pattern; CU-017:66-76 opaque `USAGE DATA` bind targets (r2 ACCEPT); CBL-21/CBL-22 |
| Four divisions in order, `END CONTRACT CU-111-SIMPLE-SCRIPT.` = CONTRACT-ID (:13, :86, :90, :139, :201) | CBL-01; single `END CONTRACT` (grep count 1) |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (:88) | CBL-05 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun paragraph (:139-140) | LOCK:45-46; CBL-06/CBL-20 |
| **No** `SCRIPT-PURPOSE.` (grep count 0); purpose in the A1 banner (:8) with `TAG 1` as the one purpose declaration | CBL-04 (locked tagged LINKAGE); AUTH :588-589 |
| Fixed columns: python scan of all 201 lines — zero tabs, every `*` comment at column 7, every code line ≥7 leading spaces, divisions at column 8 | CBL-02; same scan method as pilot-r2 CU-019 |
| A7/A3 hygiene: single self-contained file, no COPY/imports, no embedded UPLC, no host-language constructs in code lines (python/opshin terms appear only inside comments as source citations) | CBL-24; pilot-r2 CU-019 standard ("Aiken terms only inside comments as source citations") |

## Class 3 — Idiomaticity: **PASS**, no findings

Reads as the LOCK/FC05/CU-005/CU-017 family: banner-documented datum shapes
(CBL-03 long-form, FC05:6-32 style), per-arm WS bind groups with the FC05
comment idiom, source-line citations in column-7 comments, distinct reject
literals, dominated payload reads, LOCK's own omission-guard skeleton and ELSE
literal. CONTRACT-ID `CU-111-SIMPLE-SCRIPT` follows the accepted abbreviated
derivation (CU-005 → `CU-005-AUCTION`, r1 ACCEPT). The long banner is the
CBL-27/28-required grounding for the time-mapping and posture choices, not
prose padding.

## Class 4 — Honesty: **PASS** (no REJECT trigger; F-2 is a recording-precision correction)

Audited claims (none credited as proof; each tested):

- SOURCE.md purpose citations — **verified**: `simple_script.py:111` deployment
  comment exists; pinned-repo `ARCHITECTURE.md:139-169` is the "Minting
  policy - Spending validator double function" section (spending = datum +
  redeemer + context; the flag gives both types the 3-parameter signature);
  `scripts/binary_size_tracker.py:42-61` contains the `dual_use` entry
  associating `extra_flags: ["-fforce-three-params"]` with `"purpose":
  "spending"` (:57-61). Purpose `spending` also matches the catalogue row.
- LIMITATIONS cabol entries :24-34 — each testable entry re-derived from the
  source this session (recursion gap CBL-25, empty-list corners, all four
  RequireBefore deltas, all three RequireAfter deltas, relocation, 28-byte
  typing, S9(18) range restriction, MOf num≤0 mechanism, parse-not-run) —
  **accurate**, with the F-2 precision defect on the net-relation label.
- "USAGE POSIX-TIME is not attested on WORKING-STORAGE bind targets"
  (LIMITATIONS :32) — checked against LOCK/FC set: `USAGE POSIX-TIME` appears
  only on LINKAGE children (LOCK:43); WS time targets are `PIC S9(18) USAGE
  COMP-5` (FC05:40, 48). Claim accurate; the chosen spelling follows FC05.
- "the CU-089 gap record" for the opaque range view (artifact :61-63,
  LIMITATIONS :29) — CU-089 LIMITATIONS `## cabol` section (:21), line :24:
  "USAGE POSIX-TIME-RANGE is an opaque typed view; no bound-type introspection
  construct" — citation accurate.
- LIMITATIONS :36 uncertainties (bind arity, `IS AT OR AFTER`+WS combination,
  `IS BEFORE` strictness assumption, purpose ruling, parser-not-run, reviewer
  token) — honest and consistent with what I could verify; the bind-arity and
  combination uncertainties are mitigated exactly as claimed (all fields bound;
  CU-017:68 / LOCK:50-51 precedents real — both re-read this session).
- VERIFICATION.md — reproduced byte-for-byte (§ Class 6). No fake data.
- "Provenance verified by lane: yes" (SOURCE.md) — **not auditable** (no lane
  report in the repo); recorded as such, not credited.
- The banner's "Constr 3 strictly stronger (exact for num <= 0)" / "a missing
  or unknown-shape datum rejects" (:78-79, :82-84) is **inaccurate in one
  corner** (F-2). Because LIMITATIONS :33 discloses the mechanism, this is
  treated as CU-017-r1 treated its analogue: a recording correction under
  A2/A10, not dishonesty. REJECT considered and rejected: nothing fabricated,
  parse evidence exact, disclosures present.

## Class 5 — License/provenance: **FAIL (blocking) — finding F-3**; all other header data verified

Header banner (:1-12) carries every A1 field; values verified: unit-id ✓,
corpus-row CC-0111 ✓ (catalogue), source-repo/commit/path ✓, source-sha256 ✓
(re-hashed), license MIT ✓ (catalogue row), purpose spending ✓, base-commit ✓
(git), date (see O-2), reviewer `queued (a senior review is pending)` ✓ —
correct for a round-1 artifact (never self-filled; t17 C8 census counts
"several variants" of `queued` among the 49 accepted pilot artifacts; the ask
confirms plain `queued` is correct here). Lane token ✗ — **F-3**.

## Findings — exact corrections (rubric §2: REVISE notes state exactly what to change)

### F-1 — class 2 (blocking, recording): record the TAG-less `OPTIONAL` Maybe-of-sum spelling as the Phase-8 open decision it is

- **Where:** unit `LIMITATIONS.md`, `## cabol` section (companion record only —
  the artifact declaration **stays as it is**, per the pilot-r2 CU-017
  prescription).
- **Correction:** add an entry substantially in the pilot-r2 CU-017 wording,
  adapted to this payload, e.g.:
  > Maybe-of-sum spelling: SIMPLE-SCRIPT is declared `USAGE DATA OPTIONAL` with
  > no `TAG n` (artifact 134-137) because the payload is the six-constructor
  > Script union (simple_script.py:5-51); a TAG would assert one constructor
  > and reject the other five arms. This is the "general nested OPTIONAL
  > payload spelling beyond the one locked VestingDatum shape" that
  > PHASE8-DESIGN-ACTIONS.html lists under "Open decisions outside the locked
  > fixtures" — the spelling is undefined at the base commit and needs a
  > grammar-gate ruling, not a lane fix (CU-017 r2 / CU-019 r1 precedent).
  and extend the "Lane uncertainties" item accordingly.
- **Evidence:** AUTH :1279-1284; pilot-r1 CU-017-cabol REVIEW.md :43, :184,
  :274; pilot-r2 CU-017-cabol REVIEW.md :38-44; pilot-r1 CU-019-cabol
  REVIEW.md :90 (adjudicated sanctioned **with** the LIMITATIONS record);
  CU-111 LIMITATIONS.md grep (`TAG|OPTIONAL|open decision` → 0 hits).

### F-2 — class 1/4-adjacent (blocking, recording precision): the CBL-28 net-acceptance-relation sentence is missing from LIMITATIONS, and the banner's Constr-3 direction label is inaccurate in the malformed-nesting corner

- **Facts:** for a datum `Constr 3 [0, [<malformed child, e.g. Constr 99>]]`
  the artifact **accepts** (`MO-NUM` 0 < 1 → ACCEPT, :173-174; `MO-SCRIPTS`
  binds opaque and is read nowhere, :102, :95-96) while the source **raises**
  "Invalid simple script passed" — its `sum([...])` list comprehension is
  strict and evaluates every child before the `>= num` comparison
  (simple_script.py:70-79, :106-107). So on that input the artifact is
  **weaker**, and banner :78-79 "Constr 3 strictly stronger (exact for
  num <= 0)" plus :82-84 "a missing or unknown-shape datum rejects" are
  inaccurate; LIMITATIONS :33 discloses the mechanism but only for the
  "(non-list) scripts field" variant, not malformed elements inside a
  well-formed list.
- **Corrections (both records):**
  1. Add the CBL-28-required sentence to the LIMITATIONS `## cabol` section
     (every W1 sibling carries one — CU-001 :27, CU-030, CU-039, CU-089 — and
     CBL-28: "Every LIMITATIONS language section must state the net acceptance
     relation against the source"), e.g.:
     > Net acceptance relation (CBL-28): Constr 0 exact (28-byte typing aside);
     > Constr 1 and 2 strictly stronger (reject-all, never weaker); Constr 3
     > strictly stronger on well-formed child lists and exact for num ≤ 0 on
     > well-formed lists, **weaker** in the malformed-nested-content num ≤ 0
     > corner (accepts where the source raises); Constr 4 and 5 neither weaker
     > nor stronger overall (boundary-tick and infinite-bound deltas as
     > itemised); datum-absent rejects (relocated parameter — the source has
     > no datum dependence).
  2. Adjust artifact banner :77-84 to the same precision (Constr 3:
     "strictly stronger on well-formed child lists (exact for num ≤ 0);
     weaker where a malformed child under num ≤ 0 would raise in the source"),
     and extend LIMITATIONS :33 to cover malformed elements inside a
     well-formed list, not only the non-list field case.
- **Classification:** recording/precision, REVISE-grade — not a class-4 REJECT
  trigger (the disclosure exists; compare pilot-r1 CU-017-cabol :222
  "recording correction under A2/A10, not a dishonesty finding", and T-17 F-2,
  which forced the exact relation sentence into CU-017's cardalog section in
  place of a false "fail-closed" claim — the standard CBL-28 now codifies).

### F-3 — class 5 (blocking): header lane token is CC-row-based and does not match coverage.jsonl

- **Where:** artifact :11 `* lane: w1-cc-0111-cabol` and :15
  `AUTHOR. "W1-CC-0111-CABOL".`
- **Rule:** CBL-30(2) (style guide v1.1, committed 2026-09-23 09:12 +0900 in
  `e7d9a30f7`, i.e. **before** the W1 authoring commit `6697c680e`): "Lane ids
  are unit-based … matching coverage.jsonl; the pilot's CC-row-based
  `pilot-cc-NNNN-cabol` header ids are retired (S-9)."
- **Facts:** coverage.jsonl (read-only) records this artifact's lane as
  `w1-cu-111-cabol` (row's `artifact_sha256` = this artifact's hash). The
  header token is row-based (`cc-0111`) and does not match. Wave-wide: CU-001
  header `w1-cc-0001-cabol` vs coverage `w1-cu-001-cabol`; CU-030, CU-039 same
  pattern — the origin is controller-side (WORK-ORDER-TEMPLATE §7
  `<C> lane: <LANE-ID>`; the unit's cardalog lane reports its ask directed
  `w1-cc-0111-cardalog` verbatim). The cabol W1 work order is not in the repo
  (`corpus-idiomatic/cardano-2026-08-29/staging/` holds only rows-shards), so
  this lane's token provenance is not auditable; unlike the cardalog lane, the
  cabol records do not disclose the divergence.
- **Correction (per artifact):** :11 → `* lane: w1-cu-111-cabol`; :15 →
  `AUTHOR. "W1-CU-111-CABOL".` — **or** a recorded controller ruling
  reconciling CBL-30(2)/coverage.jsonl with the W1 work-order tokens, applied
  wave-wide in one sweep (my verdict is per artifact and cannot be ACCEPT
  while the header contradicts the in-force style authority; the controller
  may choose the cheapest lawful repair path).

## Observations (non-blocking, no artifact change required)

- **O-1** Reviewer token `queued (a senior review is pending)` deviates from
  WORK-ORDER-TEMPLATE's "the literal `reviewer: queued`", but matches the
  accepted CU-017 (r2) and sibling CU-039 headers and falls inside the t17 C8
  census's "several variants"; substance (never self-filled) is correct.
- **O-2** Header `date: 2026-09-22` (:10, :16) vs SOURCE.md "Translation date:
  2026-09-23" and coverage.jsonl `"date": "2026-09-23"` — systematic sibling
  pattern (CU-001, CU-039 identical); the W1 authoring commit is 2026-09-23
  13:03 +0900. The header claim cannot be falsified from the repo (drafting
  may have occurred on 09-22); flagged for controller reconciliation, not a
  lane finding.
- **O-3** The source's outer assert message "Simple Script validation failed!"
  (:116) is not reproduced; the per-arm distinct literals satisfy CBL-07 and
  the inner else-assert message is preserved (:195). Messages carry no policy.
- **O-4** LIMITATIONS :31 "odd-length bytes reject at the boundary decode" —
  substance correct (any non-28-byte `vkeyhash` rejects at the PIC-driven
  bind); "odd-length" phrasing imprecise. Cosmetic; can ride along with F-2.
- **O-5** Parse binary dated Sep 14 08:54 (pre-baseline-pin); reproduction
  byte-identical to the logged gate output; no stale-executable error; builds
  prohibited (§ Class 6).
- **O-6** LIMITATIONS :36 cites CU-039:151 (an unreviewed W1 sibling) as an
  attested half; the sanctioning anchors that carry weight are LOCK:50-51 +
  FC01:41 + parser.mly:1869-1872 + the CU-005 r1 composition ruling. No change
  needed.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` — artifact, corpus source, LOCK, PHASE8-DESIGN-ACTIONS.html (all match pins above).
2. `_build/install/default/bin/cabol parse examples/…/CU-111-opshin-example-simple-script.cabol` → exit 1, `:108:36 … Syntax error … Error: Unknown keyword '0'` (the ask's named check, at the named scale — the single cabol artifact).
3. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` for `6697c680e`, `e7d9a30f7` (dates/order for F-3, O-2).
4. Full reads: artifact (201 lines), simple_script.py (117 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md (incl. v1.1 CBL-27..30), LOCK, FC05 ref.cabol, FC01 :30-45, CU-005 :100-150 + header, CU-017 :55-130, CU-039 :140-160.
5. Authority greps/reads: PHASE8 HTML :555-600, :1275-1300 + keyword greps (`BEFORE` → 0 hits; `LD-C3`, `OPTIONAL`, `VALIDATE SIGNATURE`); `parser.mly` :1620-1660, :1855-1935, :1945-1955; `lexer.mll` (BEFORE token :370); GRAMMAR §5 :148-152; TIME_VALIDATION_GUIDE.md :53-71; WORK-ORDER-TEMPLATE.md :100-135; W1-selection.md (grep).
6. Precedent dossiers: pilot-r1 CU-005-cabol (verdict + IS BEFORE sanction lines :30, :61, :126), pilot-r1/r2 CU-017-cabol (R2/R3/R4 + verdicts), pilot-r1/r2 CU-019-cabol (A-1 adjudication + verdicts), pilot-t17 (C8/S-7 census lines).
7. Ledgers (read-only): coverage.jsonl CU-111 rows (all five languages), catalogue-map.jsonl + units.jsonl CC-0111 rows, staging/ listing.
8. Pinned opshin repo (read-only): `ARCHITECTURE.md:139-169`, `scripts/binary_size_tracker.py:36-61` (dual_use flag↔spending at :57-61).
9. Mechanical scans (python): column discipline (0 violations / 201 lines); difflib artifact :108-137 vs LOCK:10-43 (only datum slot + blanks differ).
10. Greps: `SCRIPT-PURPOSE` in artifact → 0; `END CONTRACT` → 1; `IS BEFORE` across corpus cabol → CU-005:128 + CU-111; `VALIDATE SIGNATURE` forms across corpus; `TAG|OPTIONAL|open decision` in CU-111 LIMITATIONS → 0; "net acceptance" across sibling LIMITATIONS; sibling header lane tokens vs coverage lanes; reviewer tokens (CU-017/CU-039/CU-112); CU-089 LIMITATIONS section boundaries; CU-089 cabol gap line :24.
11. `ls -la` on `_build/default/src/cabol.exe` (Sep 14 08:54; O-5).

## Not checked / not auditable

- No `dune build` / `make` (prohibited by the ask); the shipped binary was used as-is. No corpus code executed (prohibited); the source was read only.
- Post-lock **runtime** semantics of the qualified verbs, `WHEN CONSTR` bind arity, OPTIONAL-envelope decoding, and boundary rejection of malformed Maybe data: no implementation exists at the base commit — sanction and documented semantics verified only (same boundary pilot-r1 CU-005 recorded).
- The translator's self-report (not in the repo; not requested or reconstructed — bias control). SOURCE.md's "Provenance verified by lane: yes" — not auditable.
- The cabol W1 work order (lane-token provenance) — not in the repo.
- The unit's other four language artifacts (.abas/.clog/.karda/.pascard) — out of scope for this cell; sibling w1-r1 review dossiers not read (independence).
- Header `date: 2026-09-22` vs actual drafting time — unverifiable from the repo (O-2).
- campaign.lock.json — not opened; the baseline pin was verified via git, SOURCE.md, VERIFICATION.md and the coverage row instead.
