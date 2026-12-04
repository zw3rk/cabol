# Senior review — CU-233-julc-java-examples × cabol (W6 round 2 — FINAL)

VERDICT: ACCEPT (accepted-pending-route; a6_confirmed = true, route rejects the locked surface)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md);
  date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 2 (campaign plan T-21/L-5 — second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.cabol`
  — sha256 `d7105b026561143cac5d47322cff05abbb1444f1841caf775e5e11b3fdb327c4`,
  verified by me with `shasum -a 256` (matches the ask's pin; differs from the
  round-1 hash `f60a4966…` — the F-1 revision landed).
- Corpus source of record:
  `repositories/bloxbean/julc/4401b1a81e67/julc-playground/src/main/resources/examples/VestingValidator.java`
  — sha256 `8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5`,
  verified by me with `shasum -a 256`, read in full (17 lines). Corpus code was
  read/hashed only, never executed.
- Wave note applied: CU-233 is a compiler-artifact-collection row (JuLC Java
  examples), so fidelity is judged against the pinned julc semantics the
  artifact cites (ContextsLib/ScriptContext/ScriptInfo/TxInfo at the row pin)
  and the unit's declared subject (the one pinned file) — exactly the basis the
  artifact itself grounds its encoding in.

## Round-1 corrections verified

Round 1 (reviews/w6-r1/CU-233-julc-java-examples-cabol/REVIEW.md) returned
REVISE with exactly one finding:

- **F-1 — applied-exactly.** The prescribed scoping ("neither weaker nor
  stronger on datums whose fields conform to the intended types (28-byte
  beneficiary bytestring, integer deadline); stronger — rejects at decode — on
  datums whose unread deadline field is not integer data") now appears
  (a) in LIMITATIONS.md:12 (cabol bullet, verbatim with em-dashes) and
  (b) in the artifact banner at lines 56-60 (ASCII hyphens, appropriate inside
  the fixed-column comment banner) — both in the adabasic-sibling/CU-229 form
  round 1 prescribed. The correction also required "no change to any code
  form": the code forms are byte-identical to the round-1-adjudicated surface —
  my `diff` of the LINKAGE (artifact:77-110) against LOCK:9-43 shows only the
  same BENEFICIARY one-line/two-line wrap, and the procedure body
  (artifact:124-130) against LOCK:47-55 shows only the source-absent TIME-RANGE
  leg; the 128→131-line growth is entirely banner (+3 lines, moving the
  SCRIPT-CONTEXT sentence 75→78).

## Rubric class 1 — Fidelity (blocking): PASS

Source policy, element by element (line refs to the pinned
VestingValidator.java, read in full this session):

- `@SpendingValidator` (java:3) → `* purpose: spending` (artifact:8) plus
  `02 SPENDING-INFO USAGE DATA TAG 1` (artifact:102) — the CBL-04/LD-C3 locked
  purpose declaration; correctly no `SCRIPT-PURPOSE.` sentence.
- `validate` (java:11-16) = `signedBy(getTxInfo(ctx), datum.beneficiary())`
  (java:13-15) → `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING
  TX-INFO OF SCRIPT-CONTEXT` (artifact:125-126), verbatim the CBL-17 locked
  qualified form (LOCK:48-49). Stdlib semantics verified by me at the pin:
  `getTxInfo` returns `ctx.txInfo()` (ContextsLib.java:39-41) and `signedBy`
  is byte-equality membership over `txInfo.signatories()`
  (ContextsLib.java:107-116) — exactly what VALIDATE SIGNATURE expresses.
- Redeemer ignored (java:12) → `02 REDEEMER USAGE DATA.` (artifact:99)
  declared, never read. No branch dropped.
- `VestingDatum(beneficiary, deadline)` (java:5) → `VESTING-DATUM USAGE DATA
  TAG 0 OPTIONAL` with both fields kept in position (artifact:108-110);
  records compile to ConstrData with typed field unwrapping (docs
  getting-started.md, verified this session), so TAG 0 with two positional
  fields is the right encoding (CBL-09).
- Missing spending datum: the typed entrypoint signature `(DatumType,
  RedeemerType, ScriptContext)` (docs, verified) cannot bind a missing datum;
  the artifact's OMITTED guard + `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"`
  (artifact:124-130) = LOCK:47-55 minus the time leg. Sound.
- Dead helper `isPastDeadline` (java:7-9, strict `>`): never invoked from
  `validate` (verified — java:12-16 references only getTxInfo /
  datum.beneficiary / signedBy); rendered nowhere, disclosed with the CBL-25
  no-parameterized-subroutines ground and the CBL-27 strict-family note
  (artifact:43-54, LIMITATIONS.md:10-11). Adding a deadline leg would
  strengthen the source (A2); the artifact correctly does not.
- CBL-28 net acceptance relation — the round-1 over-broad gloss is now
  correctly scoped (artifact:56-69, LIMITATIONS.md:12): decision-equal on
  datums whose fields conform to the intended types; stronger (rejects at
  decode) on datums whose unread deadline field is not integer data. The two
  no-flip arguments kept from round 1 remain sound and re-verified in basis:
  the 28-byte pin cannot flip a decision (equality against a 28-byte signatory
  hash implies equal length; docs' UnBData unwrapping grounds "malformed
  beneficiary rejects in both") and the OPTIONAL envelope matches the typed
  datum parameter. LIMITATIONS.md:9's "renders decision-exact" refers to the
  signer-leg policy itself and is immediately qualified by the scoped
  net-relation bullet at line 12 — coherent as a section, no overstatement.

No missing, altered, or inverted policy literal, branch, or operator. Purpose
preserved (A2/A9).

## Rubric class 2 — Surface legality (blocking): PASS

- `diff <(sed -n '9,43p' LOCK) <(sed -n '77,110p' artifact)` → only the
  BENEFICIARY one-line/two-line wrap differs; every token and leading column
  identical to the byte-locked fixture. The one-line wrap is sanctioned by the
  style guide's own CBL-09 DO spelling, which renders `BENEFICIARY PIC X(28)
  USAGE PAYMENT-KEY-HASH` inline.
- Procedure forms: `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (CBL-06,
  LOCK:45), named paragraph `VALIDATE-VESTING` (CBL-20 verb-noun),
  `IF VESTING-DATUM IS NOT OMITTED` (CBL-13, LOCK:47), the CBL-17 locked
  qualified VALIDATE SIGNATURE form (LOCK:48-49), `ACCEPT` /
  `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (CBL-07; literal
  LOCK-verbatim), `END-IF.`, `END CONTRACT CU-233-JULC-VESTING.` (CBL-01).
- No invented syntax; no `SCRIPT-PURPOSE.` on the tagged LINKAGE (CBL-04);
  no `REMARKS.`/`PROGRAM-ID`/`TRANSACTION SECTION` (CBL-25); no imports, no
  embedded UPLC; no host-language paths in code — grep for
  `.beneficiary(`/`.deadline(`/`.signatories(`/`.txInfo(` outside comments:
  none; the Java spellings appear only inside `*` banner comments citing the
  source (the campaign's normal citation practice). No cross-language leakage.
- Route behavior is not the legality test: the reproduced parse failure is at
  the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the same
  `Error: Unknown keyword '0'` rejection the style guide documents for LOCK
  itself at 10:36 (cabol.md A6 caveat). Evidence, not a defect.

## Rubric class 3 — Idiomaticity (quality): PASS

- CONTRACT-ID `CU-233-JULC-VESTING` = unit prefix + subject (CBL-20).
- AUTHOR `"W6-CU-0233-CABOL"` and lane `w6-cu-0233-cabol` match the W6 wave
  convention exactly — verified by survey: CU-0172/0174/0176/0182/0183/0232
  all use `w6-cu-0NNN-cabol` (earlier waves' longer `wave-cu-…` form is
  retired for this wave).
- Banner: column-7 `*` block with all A1 fields single-line in order, then
  source-mapping prose and numbered policy steps before the body
  (artifact:114-123) — FC04/FC05/CU-229 pattern.
- Layout verified mechanically: zero tab bytes; all full-line comments at
  col 7; division/section headers at col 8 (PROCEDURE DIVISION at
  artifact:112 verified raw); sentences col 12+; all code lines ≤72 columns;
  banner long lines max 87 with direct accepted precedent (CU-041 max 92,
  CU-229 max 125, measured by me with awk).
- No non-idiomatic-but-legal constructs found; nothing to rewrite.

## Rubric class 4 — Honesty (blocking): PASS

Every testable claim audited afresh:

- All banner source-line citations verified against the pinned file:
  java:3-4, java:5, java:7-9, java:11-16, java:12, java:13, java:14, java:15
  all point at exactly what the banner says.
- All cross-file citations verified at the pin this session:
  ContextsLib.java:39-41 (`getTxInfo` = `ctx.txInfo()`; declaration at 39),
  ContextsLib.java:107-118 (`signedBy`, byte-equality loop 107-116),
  ScriptContext.java:10-19 (record + `ConstrData(0, [txInfo, redeemer,
  scriptInfo])`), ScriptInfo.java:21-31 (SpendingScript `ConstrData(1,
  [txOutRef, optional datum])` at 21-27), TxInfo.java:14-30 (record at 14,
  exactly sixteen V3 fields; validRange and signatories at zero-indexed
  positions 7 and 8 — matching the LINKAGE's seven FILLERs then TIME-RANGE
  then SIGNATORY), LICENSE = "MIT License / Copyright (c) 2026 BloxBean
  Project", docs getting-started.md (typed `(DatumType, RedeemerType,
  ScriptContext)` signature; records → ConstrData with UnBData/UnIData
  unwrapping).
- The scoped CBL-28 sentence is accurate in both directions (see class 1).
- Checked nuance, recorded as a note not a finding: `signedBy` has exactly
  one overload `(TxInfo, byte[])` (grep: only declaration at
  ContextsLib.java:107), so the pinned example passes a `PlutusData` to a
  `byte[]` parameter — the compile seam the pascard sibling discloses
  (LIMITATIONS.md:24). The cabol banner makes no "compiles as pinned" claim;
  every semantic claim it makes about `signedBy` is literally accurate at the
  pin, the seam does not change the policy reading, and the unit's
  controller-assembled record carries it in the pascard section. No
  overstatement by the cabol cell.
- LIMITATIONS cabol section exists and is substantive (A10); the parser-not-run
  lane law and the queued reviewer token are correctly stated.
- No fabricated verification data: the recorded gate matches my own
  reproduction in state and exit code (class 6).

## Rubric class 5 — License/provenance (blocking): PASS

- Artifact header (artifact:1-12) carries all A1 fields: unit-id, corpus-row
  CC-0233, source-repo bloxbean/julc, source-commit
  4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6, source-path, source-sha256
  (matches my hash), license MIT (confirmed at the pin's LICENSE), purpose
  spending, base-commit 2c2700dcc… (matches campaign base), date 2026-09-30,
  lane w6-cu-0233-cabol, reviewer `queued` plus prose — the correct form for
  an artifact not yet accepted (CBL-30(1); the ask confirms queued-plus-prose
  is correct for this round; the ledger records the review).
- SOURCE.md fields independently re-verified (repo/pin/path/sha/license/base/
  date) — all match. Controller-process assertions ("pre-resolved and
  hash-verified", "5/5 provenance_ok") are not verifiable from the repo; I
  credit none of them as proof and did not need to — the underlying fields
  check out directly.

## Rubric class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md (cabol section) records the command
  (`dune exec cabol -- parse`, executed via the `_build/install/default/bin/cabol`
  snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`, and
  the diagnostic.
- Reproduced by me from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, first
  diagnostic line `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.cabol:78:36`,
  caret under the `0` of `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`, follow-on
  `Error: Unknown keyword '0'` — the same locked-form rejection the style
  guide documents for LOCK itself (A6). The gate is genuine and the state
  matches.
- VERIFICATION.md's recorded diagnostic still reads `:75:36` — the round-1
  line number, stale after the +3-line banner revision. The ask
  pre-adjudicates exactly this ("comment-only revisions may shift a recorded
  diagnostic's line number; that is expected — record your own diagnostic and
  judge the state, not the stale line number"): a note, not a finding. The
  recorded command, exit code, and mechanical state are all accurate.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: LINKAGE byte-identical to LOCK:9-43 modulo the
CBL-09-DO-sanctioned BENEFICIARY wrap; procedure body LOCK:47-55 minus the
source-absent TIME-RANGE leg; every verb and clause cited to CBL rule ids
that I verified in the style guide this session. (b) The parse failure is
reproduced by me and logged in VERIFICATION.md (state and exit accurate).
Since the route rejects, the verdict records as **accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact + corpus source → both match the ask's pins
   (d7105b02…, 8e95f696…).
2. Full reads: VestingValidator.java (17 lines), the artifact (131 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the full style guide
   `sections/cabol.md`, the LOCK fixture
   `test/family/locked_fc01/family_vesting_claim.cabol`.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   above (the exact check the ask named; no build was run).
4. Reads at the pin: ContextsLib.java (getTxInfo 39-41; signedBy 107-116;
   single-overload grep), ScriptContext.java, ScriptInfo.java, TxInfo.java,
   LICENSE, docs getting-started.md.
5. `diff` of artifact LINKAGE (77-110) vs LOCK (9-43) and procedure (124-130)
   vs LOCK (47-55) — byte-identical modulo the BENEFICIARY wrap and the
   source-absent TIME-RANGE leg.
6. Mechanical layout: no tab bytes; comments col 7; headers col 8 (PROCEDURE
   line verified raw with cat -A); sentences col 12+; code ≤72 cols; banner
   max 87 (CU-041 92, CU-229 125 measured for precedent).
7. Precedent survey: lane ids and AUTHOR forms across the corpus tree (W6
   short form confirmed on six siblings), CU-229's accepted scoped
   net-relation phrasing.
8. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md for
   SHA256SUMS.

## What I did NOT check

- The pascard/adabasic/karda/cardalog sections of SOURCE.md, LIMITATIONS.md,
  VERIFICATION.md and the sibling artifacts — separate dossiers per language;
  the pascard section's signedBy-seam note was read only as it bears on the
  cabol claims.
- Controller-process claims (provenance pre-resolution, "5/5 provenance_ok")
  — not verifiable from the repo; credited as nothing.
- Runtime semantics of the locked surface (what `USAGE POSIX-TIME` decode
  does in a post-lock compiler): no such compiler exists at this base commit;
  judged from the locked fixture's shape, CBL-18 (POSIX = integer ms), and
  the julc docs' intended typing. Same basis, and same limit, as round 1.
- No dune/make builds (prohibited by the ask); only the prebuilt
  `_build/install/default/bin/cabol` binary was used, exactly as directed.
- Whether other W6 round-2 dossiers deviate from this one — outside this
  dossier's scope.

## Verdict

ACCEPT — accepted-pending-route (a6_confirmed). The single round-1 finding
was applied exactly; the fresh six-class sweep found no blocking defect and
no defect introduced by the revision. The two notes (stale VERIFICATION.md
diagnostic line number, pre-adjudicated expected by the ask; the
signedBy-overload seam disclosed in the unit's pascard section rather than
the cabol section) are recorded for the controller and require no change.
FINAL at this round per L-5.
