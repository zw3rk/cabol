# Senior review — CU-111-opshin-example-simple-script × cabol (W1 round 2, FINAL)

**VERDICT: ACCEPT** — all three round-1 corrections (F-1, F-2, F-3 of
`reviews/w1-r1/CU-111-opshin-example-simple-script-cabol/REVIEW.md`) are
applied exactly, verified by byte-diff against the round-1 pinned artifact
(git `6697c680e` blob, sha256 `fdcc05df7e725acacdd53817f0a8f7a1f3911e05f42cd66bcbc4a332bebbcc84`
= the r1 pin), and all six rubric classes pass on my own re-scoring.
**a6_confirmed: true** — rubric §5(a): every locked-surface form is
authority-sanctioned, including the TAG-less `USAGE DATA OPTIONAL` sum payload
now recorded as the Phase-8 open decision it is (LIMITATIONS :35, :38) per the
exact prescription of r1 F-1; §5(b): the parse failure is reproduced below and
logged in VERIFICATION.md :21. Controller records **accepted-pending-route**
(route exit 1 on pre-lock `TAG 0`, the LOCK-identical boundary).

- **Campaign:** corpus-idiomatic W1 review round 2 (plan T-21 / L-5, final
  revise round after controller-applied r1 corrections), campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — `git cat-file -t` → `commit`.
  Review HEAD this session: `fccd5ef18` ("corpus-idiomatic: W1 revise round 1
  (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run",
  2026-09-23 22:47:35 +0900), branch
  `integration/corpus-idiomatic-translation-20260917`.
- **Reviewer identity:** model **GLM-5.3-Flash** (Z.AI individual coding plan,
  the session model), fresh context — interim reviewer per the user's
  2026-09-23 directive while the qwen3.8-max quota is exhausted (resets
  2026-10-04); same-family review is the corpus plan §7 original design, not a
  relaxation. Identity date pinned by the review ask: **2026-09-22** (the
  session actually ran 2026-09-24 against HEAD `fccd5ef18`; recorded for
  honesty, same tension r1 recorded). Reviewer ≠ author; no lane output
  written; never self-filled the reviewer token.
- **Bias control:** the translator's self-report is not in the repo and was
  not requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md
  were treated as controller-assembled claims and audited against the
  artifact, the pinned source, the authorities, the ledgers and the route;
  none credited as proof. Sibling w1-r2 review dossiers were not read
  (independence). The pre-existing REVIEW.md/SHA256SUMS in this dossier cell
  (dated 2026-09-24 00:58, left by the interrupted earlier round-2 run
  attempt) were **not read** — they were removed unread (rm) so this review
  could be written fresh; this verdict was fixed entirely from primary
  evidence before that.

## Round-1 correction verification (first duty — byte-diff, not self-report)

`git show 6697c680e:examples/…/CU-111-opshin-example-simple-script.cabol`
re-hashes to the r1 pin `fdcc05df…` exactly. Unified diff r1→r2 shows **only**
these three hunks — nothing else changed in the artifact:

1. **F-3 (r1 class 5) — APPLIED.** :11 `* lane: w1-cc-0111-cabol` →
   `* lane: w1-cu-111-cabol`; :15 `AUTHOR. "W1-CC-0111-CABOL".` →
   `AUTHOR. "W1-CU-111-CABOL".` Matches coverage.jsonl :122 (`"lane":
   "w1-cu-111-cabol"`), per CBL-30(2) (style-guide v1.1, commit `e7d9a30f7`
   2026-09-23 09:12 +0900 — verified to precede the W1 authoring commit
   `6697c680e` 13:03:14 +0900).
2. **F-2 (r1 class 1/4-adjacent), artifact half — APPLIED.** Banner :77-85 now
   carries the prescribed CBL-28 net-relation precision, verbatim to the r1
   prescription: "Constr 3 strictly stronger on well-formed child lists (exact
   for num <= 0); weaker where a malformed child under num <= 0 would raise in
   the source; … a missing datum rejects (relocated parameter; the source has
   no datum dependence)." The inaccurate "strictly stronger (exact for
   num <= 0)" / "missing or unknown-shape datum rejects" labels are gone.
3. **F-2, LIMITATIONS half — APPLIED** (see below), plus r1 O-4's permitted
   ride-along (:31 "odd-length bytes" → "any non-28-byte vkey hash rejects at
   the PIC-driven boundary bind").

`git show 6697c680e:…/LIMITATIONS.md` diff vs current (cabol section only):

- **F-1 (r1 class 2, recording) — APPLIED.** New :35 records the Maybe-of-sum
  spelling in the prescribed wording: `USAGE DATA OPTIONAL` with no `TAG n`
  (artifact :135-138) "is the 'general nested OPTIONAL payload spelling beyond
  the one locked VestingDatum shape' that PHASE8-DESIGN-ACTIONS.html lists
  under 'Open decisions outside the locked fixtures' — … needs a grammar-gate
  ruling, not a lane fix (CU-017 r2 / CU-019 r1 precedent)." The "Lane
  uncertainties" paragraph (:38) extends with the matching TAG-less-OPTIONAL
  sentence. I re-read AUTH :1279-1284 this session: the quoted open-decision
  bullet exists verbatim.
- **F-2 — APPLIED.** New :34 is the CBL-28 net acceptance relation sentence,
  matching the r1 prescription (Constr 0 exact; 1/2 strictly stronger; 3
  stronger on well-formed lists, weaker in the malformed-nested-content
  num ≤ 0 corner; 4/5 neither overall; datum-absent rejects). :33 is extended
  to "a malformed element inside a well-formed list raises there too
  (sum([...]) is strict) while it is accepted here".
- Nothing outside the `## cabol` section changed (other languages' sections
  untouched).

SOURCE.md is byte-unchanged (sha256 `5955df3e…` = the r1 pin). VERIFICATION.md
changed only in its date note (:3 "… (regenerated after W1 revise round 1)" —
honest) and the cabol diagnostic line number (:21, 108:36 → 109:36 — correct,
since the one-line banner growth moved the LOCK-identical `TAG 0` line from
:108 to :109).

## Class 6 — Parse evidence: **PASS** (reproduced)

The ask's named check, run from `/Users/angerman/Projects/zw3rk/cabol`
(no build run — prohibited, none needed; the shipped binary was used as-is):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol:109:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol:109:36: Syntax error

 109 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

 109 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

EXIT=1
```

- My exit code: **1**. My first diagnostic line is **byte-identical** to the
  ask's quoted line and to VERIFICATION.md :21, including the doubled
  `path:109:36:` prefix. The rejection point is the `TAG 0` on the
  LOCK-identical LINKAGE line (artifact :109 = LOCK:10) — the same boundary
  and message class the style guide's A6 note records for LOCK itself
  (exit 1, `Error: Unknown keyword '0'` at `10:36`). Cosmetic difference from
  the r1 transcript: my terminal printed an additional "Did you mean 'IF'?"
  hint line; the first diagnostic line and exit code are identical, so the
  evidence chain is unaffected.
- VERIFICATION.md cabol section records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the diagnostic with source excerpt —
  complete per A5/class 6, honestly regenerated post-revise.

## Class 1 — Fidelity: **PASS**

Source read in full this session
(`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py`,
117 lines, sha256 re-verified `768babf1…` = ask/SOURCE/header/catalogue pin).
Every policy-bearing element traced:

| Source | Artifact | Status |
|---|---|---|
| `RequireSignature` CONSTR_ID 0, `vkeyhash in signatories` (:5-8, :60-61) | banner :31; `WHEN CONSTR 0 (RS-VKEY-HASH)` → `VALIDATE SIGNATURE OF RS-VKEY-HASH` (:150-155) | Exact membership check — AUTH :561-563 "VALIDATE SIGNATURE tests whether the full beneficiary key hash is in that signatory list"; 28-byte typing disclosed (LIMITATIONS :31) |
| `RequireAllOf` 1, `all([...])` (:11-14, :62-65) | `WHEN CONSTR 1` → REJECT (:156-162) | Fail-closed (CBL-28 rung b); empty-list accept loss disclosed (LIMITATIONS :25, artifact :160) |
| `RequireAnyOf` 2, `any([...])` (:17-20, :66-69) | `WHEN CONSTR 2` → REJECT (:163-168) | Fail-closed, disclosed (:26); empty-list reject matches source |
| `RequireMOf` 3, `sum(...) >= num` (:23-27, :70-79) | `WHEN CONSTR 3 (MO-NUM, MO-SCRIPTS)` → `IF MO-NUM IS LESS THAN 1 ACCEPT ELSE REJECT` (:169-179) | num ≤ 0 exact for well-formed lists; num ≥ 1 fail-closed; malformed-child corner now labeled correctly in banner (:79-81) and LIMITATIONS (:33-34) — re-derived from the strict `sum([...])` comprehension myself |
| `RequireBefore` 4, closed `<= t` / open `< t` / PosInf False / NegInf True (:30-34, :80-92) | `WHEN CONSTR 4` → `VALIDATE TIME-RANGE … IS BEFORE RB-UNIX-TIME` (:180-186) | Deltas re-derived: IS BEFORE = RANGE-END < operand (TIME_VALIDATION_GUIDE.md:70-71, read this session); closed upper == t → artifact 1 tick stronger; open upper == t → 1 tick weaker; NegInf-upper source accepts / artifact rejects; PosInf both reject — exactly LIMITATIONS :27 |
| `RequireAfter` 5, closed `>= t` / open `> t` / PosInf True / NegInf False (:37-41, :93-105) | `WHEN CONSTR 5` → `… IS AT OR AFTER RA-UNIX-TIME` (:187-192) | Closed arm exact; open arm up to 2 ticks weaker (LIMITATIONS :28, internally consistent with the effective-bound convention); PosInf-lower source accepts / artifact rejects; NegInf both reject. CBL-27 pins opshin as the INCLUSIVE family (`IS AT OR AFTER`, CU-112 r1-ACCEPT precedent); the strict alternative would be stronger on the closed arm, which CBL-26 forbids |
| else `assert False, "Invalid simple script passed"` (:106-107) | `WHEN OTHER REJECT BECAUSE "INVALID SIMPLE SCRIPT PASSED"` (:193-196) | Exact (CBL-14 WHEN OTHER present, message preserved) |
| `validator(script, context)` (:113-116), `--force-three-params` (:111), script = build parameter (:112) | parameter → spending datum; redeemer declared :129, read nowhere; missing datum → REJECT (:199-201) | CBL-30(3) default relocation, disclosed banner :39-48 + LIMITATIONS :30. Purpose spending throughout — never swapped |
| Datum shapes / CONSTR_IDs 0-5 (:5-51) | banner :29-37 | All six tags/layouts match |

Banner source-line citations spot-checked accurate (:111-116, :112, :5-51,
:60-107). No silent simplification.

## Class 2 — Surface legality: **PASS**

Mechanical checks this session:

- **Column discipline** (python scan, all 202 lines): zero tabs, `*` comments
  at column 7, all code lines ≥ 7 leading spaces — CBL-02 clean.
- **LOCK projection** (difflib, artifact :109-138 vs LOCK:9-43): the ONLY
  differences are the ScriptContext banner comment, two blank lines, and the
  datum slot itself (LOCK's `VESTING-DATUM … TAG 0 OPTIONAL.` block →
  `SIMPLE-SCRIPT USAGE DATA OPTIONAL.` + its Maybe-of-sum comment). Everything
  else — tagged LINKAGE skeleton, FILLER tails, `TIME-RANGE USAGE
  POSIX-TIME-RANGE`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC`, `TX-ID PIC X(32) USAGE BYTE-STRING`, `TX-INDEX USAGE INTEGER` —
  byte-identical to the locked fixture (CBL-09; LOCK:10-43).
- **Form inventory with sanctions** (each re-verified this session):
  - `USAGE DATA TAG 0/1`, OPTIONAL clause in the Maybe slot: LOCK:10,11,34,35,40;
    AUTH :583-585 ("OPTIONAL is an independent CABOL data clause; it does not
    replace USAGE or TAG"). The TAG-less sum payload is AUTH's own open
    decision (AUTH :1279-1284, re-read), now recorded in LIMITATIONS :35/:38 —
    the CU-019-r1 adjudication standard (sanctioned **with** the LIMITATIONS
    record), exactly what r1 F-1 demanded.
  - `EVALUATE MATCHING` / `WHEN CONSTR n (binds)` / `WHEN OTHER` /
    `END-EVALUATE`: parser.mly :1625-1631 + `when_constr_arm` :1638-1646
    (binds = identifiers or `_`, `nonempty_list(statement)`); FC05:58-77
    (read this session); CBL-15.
  - In-arm `IF … ACCEPT ELSE REJECT … END-IF`: `accept_statement: ACCEPT`
    parser.mly :1949-1952; FC05 in-arm IF/REJECT :61-67.
  - Bare `VALIDATE SIGNATURE OF <ws-id>`: parser.mly :1856-1857; FC07:37 /
    FC05:66,76; CBL-17.
  - `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER RA-UNIX-TIME`:
    qualified locked shape LOCK:50-51 (CBL-18); CBL-27 pins the opshin
    inclusive spelling; bare `IS AFTER` implemented parser.mly :1869-1870;
    qualified shape + bare WS operand attested CU-039:150-151 (read this
    session) and flagged honestly as "attested halves … not attested
    verbatim" (LIMITATIONS :38).
  - `… IS BEFORE RB-UNIX-TIME`: bare `IS BEFORE` implemented parser.mly
    :1871-1872; semantics TIME_VALIDATION_GUIDE.md:70-71 ("RANGE-END <
    EXPIRY"); the identical qualified composition
    `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE <operand>` is
    the r1-ACCEPTed CU-005:127-128 spelling (read this session). Note: the
    qualified form itself is beyond the pre-lock route's reachable grammar
    (LOCK exits 1 at its LINKAGE before its own :50-51 is parsed), so sanction
    is by LOCK/CBL-18/CBL-27 + CU-005 precedent — the A6 regime; the route
    never reaches this line either way.
  - `REJECT BECAUSE "<literal>"` ×5 distinct: parser.mly :1934-1935
    (`reject_statement: REJECT reason = option(because_clause)`); CBL-07;
    LOCK:54 ELSE literal `"SPENDING DATUM IS REQUIRED"` reproduced verbatim
    (:200).
  - `IF MO-NUM IS LESS THAN 1`: CBL-13 word relational (FC03:64 pattern).
  - WS bind group `01 WS-BIND-SIMPLE-SCRIPT.` with `PIC X(28)` /
    `USAGE DATA` / `PIC S9(18) USAGE COMP-5 VALUE 0` children (:98-105):
    FC05:39-53 pattern (read this session); CBL-21/22; `USAGE POSIX-TIME`
    appears only on LINKAGE children in the authorities (LOCK:43 — verified
    by grep), so the COMP-5 WS time targets follow FC05 (LIMITATIONS :32
    accurate).
  - Four divisions, single `END CONTRACT` (grep count 1): CBL-01;
    `COMPILER-TARGET. CARDANO-UPLC-V3.`: CBL-05; `PROCEDURE DIVISION USING
    SCRIPT-CONTEXT.` + named verb-noun paragraph: CBL-06, LOCK:45-46.
  - **No** `SCRIPT-PURPOSE.` (grep count 0): CBL-04 locked-tagged-LINKAGE
    exception; `TAG 1` on SPENDING-INFO is the one purpose declaration
    (AUTH :581-582).
  - A7/A3 hygiene: grep `COPY |IMPORT|uplc` over the artifact → only
    `COMPILER-TARGET. CARDANO-UPLC-V3.` (:89); single self-contained file; no
    embedded UPLC; host-language terms only inside comments as source
    citations.

## Class 3 — Idiomaticity: **PASS**, no findings

Reads as the LOCK/FC05 family: long-form banner datum-shape documentation
(CBL-03, FC05:6-32 style), per-arm WS bind groups with the FC05 comment idiom
(artifact :93-97 ↔ FC05:42-44), column-7 source-line citations, distinct
reject literals, dominated payload reads, LOCK's own omission-guard skeleton
and ELSE literal. CONTRACT-ID `CU-111-SIMPLE-SCRIPT` follows the accepted
CU-005 derivation pattern (CBL-20). The CBL-27/CBL-28-required banner
grounding is dense but is the rule-mandated record, not padding.

## Class 4 — Honesty: **PASS**

Audited claims (each tested this session; none credited as proof):

- SOURCE.md cabol purpose citations: simple_script.py:111 deployment comment
  exists (read); pinned-repo ARCHITECTURE.md:139-169 is the "Minting policy -
  Spending validator double function" section naming `--force-three-params`
  (read); scripts/binary_size_tracker.py:42-61 contains the `dual_use` entry
  with `"extra_flags": ["-fforce-three-params"]` and `"purpose": "spending"`
  (read). Purpose `spending` matches the catalogue row (on-chain Spending).
- Revised LIMITATIONS cabol entries :24-36: every entry re-derived from the
  source — recursion gap (CBL-25), empty-list corners, all four RequireBefore
  deltas, all three RequireAfter deltas, malformed-element strictness of
  `sum([...])`, relocation, 28-byte typing, S9(18) range restriction, opaque
  POSIX-TIME-RANGE (CU-089 gap record — CU-089 LIMITATIONS cabol :24 re-read,
  citation accurate), parse-not-run. **All accurate.** The CBL-28
  net-relation sentence (:34) and the banner (:77-85) now carry the exact
  direction labels I independently re-derived.
- New :35 open-decision record: AUTH :1279-1284 quote verified verbatim.
- :38 uncertainties: bind-arity mitigation real (all fields bound; CU-017:66-70
  read — opaque `USAGE DATA` list bind targets attested); IS AT OR AFTER +
  bare WS operand halves real (LOCK:50-51; CU-039:150-151 read); IS BEFORE
  strictness assumption consistent with TIME_VALIDATION_GUIDE:70-71; reviewer
  token note honest.
- VERIFICATION.md: reproduced byte-for-byte (§ Class 6); regeneration honestly
  dated. No fake data.
- SOURCE.md "Provenance verified by lane: yes" — not auditable (no lane report
  in the repo); recorded as such, not credited.
- The three r1 findings were recording-level; nothing fabricated surfaced in
  round 2. No class-4 trigger.

## Class 5 — License/provenance: **PASS**

Header banner (:1-12) carries every A1 field; values verified this session:
unit-id ✓; corpus-row CC-0111 ✓ (catalogue-map.jsonl :111 — MIT, "Basic
validation / tutorial", on-chain, source repo/commit/path/sha all match);
source-sha256 ✓ (re-hashed); license MIT ✓; purpose spending ✓; base-commit ✓
(`git cat-file -t 2c2700dcc…` → commit); date 2026-09-22 (r1 O-2 sibling-wide
reconciliation note stands — header vs SOURCE/coverage 2026-09-23 —
unverifiable from the repo, controller-owned, not a lane finding); **lane
`w1-cu-111-cabol` ✓ = coverage.jsonl :122** (F-3 fixed); reviewer
`queued (a senior review is pending)` ✓ — correct: CBL-30(1) fills the token
ONLY by the controller after ACCEPT, never self-filled; the coverage row for
this artifact correctly carries **no** reviewer field yet (unlike its four
w1-r1-ACCEPTed siblings, which carry `qwen3.8-max/w1-r1/…`), and no revised
sibling artifact carries a filled id (CU-089/CU-164/CU-207 checked). The ask's
"queued-plus-reviewer-id only on artifacts already through an earlier review
round" is satisfied the only lawful way: the r1 round ended REVISE, so no
reviewer id was conferred and `queued` remains correct.

## Findings

**None.** No blocking findings in any class; no new corrections required.

## Observations (non-blocking, no action required for this verdict)

- **O-1** coverage.jsonl :122 pins the revised artifact hash `3dfcbae9…`, lane
  `w1-cu-111-cabol`, diagnostic `:109:36` — all matching my session's
  verifications; its `review` field reads "REVISE (W1 round 1) — corrections
  applied; round-2 re-review queued" and `state: mechanical-gate-passed`.
  On ACCEPT the controller records accepted-pending-route (A11/A12).
- **O-2** Reviewer-token wording varies across revised siblings (plain
  `queued`, `queued (a senior review is pending)`, `queued (…; you never
  self-accept)`); all are lane-written and never self-filled — inside the
  tolerance r1's O-1 recorded; no change required.
- **O-3** The effective-bound tick arithmetic for open bounds (open b →
  effective b+1 vs b) is convention-dependent at the base commit; the
  *direction* classifications (weaker/stronger per arm) are robust, and
  LIMITATIONS :28 hedges ("up to two ticks weaker"). Same boundary r1
  recorded; post-lock runtime semantics remain the open frontier.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` — artifact (`3dfcbae9…` = ask pin), corpus source
   (`768babf1…` = pin), SOURCE.md/LIMITATIONS.md/VERIFICATION.md, LOCK
   (`e04afa5e…` = style-guide pin), PHASE8-DESIGN-ACTIONS.html (`454ed2ab…` =
   pin), REVIEW-RUBRIC.md, sections/cabol.md, FC05 ref.cabol, CU-005/CU-017
   artifacts, r1 REVIEW.md (`462bfb6f…` = r1 pin).
2. Round-1 pinned bytes: `git show 6697c680e:…cabol | shasum -a 256` →
   `fdcc05df…` (= r1 pin); unified diff r1→r2 = exactly the three corrections;
   same for LIMITATIONS.md and VERIFICATION.md (prescribed changes only);
   SOURCE.md unchanged.
3. The ask's named parse gate: `_build/install/default/bin/cabol parse
   examples/…/CU-111-opshin-example-simple-script.cabol` → **exit 1**, first
   diagnostic line byte-identical to the ask's quote and VERIFICATION.md :21
   (`:109:36 … Syntax error`, source excerpt, `Error: Unknown keyword '0'`).
4. Full reads: artifact (202 lines), simple_script.py (117 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, LOCK (56 lines), sections/cabol.md
   (CBL-01..CBL-30), REVIEW-RUBRIC.md, PHASE8 HTML :555-600 and :1275-1300,
   TIME_VALIDATION_GUIDE.md :53-75, parser.mly :1620-1650 and :1855-1955,
   FC05 ref.cabol :39-90, CU-005 :127-129, CU-017 :66-70, CU-039 :150-152.
5. Pinned opshin repo (read-only): ARCHITECTURE.md :139-169,
   scripts/binary_size_tracker.py :42-61.
6. Ledgers (read-only): coverage.jsonl :121-125 (all five CU-111 rows),
   catalogue-map.jsonl :111.
7. Mechanical (python): column scan (0 violations / 202 lines); difflib
   LOCK:9-43 vs artifact :109-138 (only datum slot + comments + blanks
   differ).
8. Greps: `SCRIPT-PURPOSE` → 0; `END CONTRACT` → 1; `COPY |IMPORT|uplc` →
   only :89 COMPILER-TARGET; `USAGE POSIX-TIME` across FC set + LOCK (LINKAGE
   only); sibling reviewer/lane tokens (CU-089/CU-164/CU-207 cabol headers).
9. Git: `git cat-file -t 2c2700dcc…` → commit; `git log -1` for `e7d9a30f7`
   (2026-09-23 09:12 +0900, STYLE-GUIDE v1.1) and `6697c680e` (13:03:14
   +0900) — ordering verified for the F-3 rule; `git log -1 HEAD` →
   `fccd5ef18`.

## Not checked / not auditable

- No `dune build` / `make` (prohibited by the ask); shipped binary used
  as-is. No corpus code executed (prohibited); the source was read only.
- Post-lock **runtime** semantics (qualified VALIDATE verbs, `WHEN CONSTR`
  bind arity, OPTIONAL-envelope decoding, malformed-Maybe boundary): no
  implementation exists at the base commit — sanction and documented
  semantics verified only.
- The translator's self-report (not in the repo; not requested — bias
  control). SOURCE.md's "Provenance verified by lane: yes" — not auditable.
- The exact effective-bound arithmetic for open bounds at runtime (O-3).
- The unit's four sibling-language artifacts and all other w1-r2 dossiers —
  out of scope; sibling review dossiers not read (independence).
- The pre-existing REVIEW.md/SHA256SUMS left in this dossier cell by the
  interrupted earlier round-2 run attempt (2026-09-24 00:58) — not read;
  removed unread and replaced by this review.
- campaign.lock.json — not opened; base pin verified via git, SOURCE.md,
  VERIFICATION.md and the coverage row instead.
- Header `date: 2026-09-22` vs actual drafting time — unverifiable from the
  repo (r1 O-2; controller reconciliation).
