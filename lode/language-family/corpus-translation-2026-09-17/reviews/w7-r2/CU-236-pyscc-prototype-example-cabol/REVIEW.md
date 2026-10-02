# REVIEW — CU-236-pyscc-prototype-example × cabol (W7 r2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route
  rejects the locked surface — verdict law for this round; FINAL at r2 per L-5).
- **a6_confirmed: true** (form-by-form sanction map in §2; parse failure reproduced by me
  and logged in VERIFICATION.md — state matches, line number shifted by the comment-only
  revision exactly as the round-2 instruction anticipates).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30; W7 review round 2 (campaign plan
  T-21/L-5).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

## Artifacts under review

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.cabol`
  — 152 lines, read in full; sha256 `bd8965f5c383ce2a884928ec24f40ab5e96af90d90c5053b9e49bfdb3c71614b`
  (verified by my own `shasum -a 256`; matches the ask's pin; differs from the r1 hash
  `6b0badd8…c905d7a` recorded in the r1 REVIEW.md — a revision occurred).
- Companions audited claim-by-claim, none credited as proof: `SOURCE.md`,
  `LIMITATIONS.md`, `VERIFICATION.md`.
- Corpus source of record:
  `…/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py` — read IN FULL (15
  lines); sha256 `117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2`
  (verified by my own `shasum -a 256`; matches the ask, the artifact header :6, and the
  units.jsonl row).
- Corpus code never executed; corpus tree treated read-only. No dune/make invoked.

Bias control: SOURCE.md / LIMITATIONS.md are controller-assembled; every testable claim
in them was tested against reality, none credited as proof. The r1 verdict was not
carried — the artifact was scored afresh under all six classes.

---

## 0. Round-1 corrections verification

r1 had exactly one finding (F-1): banner :31-32 (r1 bytes) asserted "the pyscc prelude
models Spending = Constr 0 [tx_out_ref], prelude.py:150-151" — an unsupported
constructor-index claim (the pinned class carries no index; the union orders Minting
first). The r1 review offered two exact replacements; option A was:

> (the pyscc prelude models a Spending purpose carrying the spent TxOutRef,
> prelude.py:150-151; ScriptPurpose union at prelude.py:162 assigns the pinned file's
> classes no explicit constructor index)

**corrections_verified:**

- F-1 — **applied-exactly.** Current banner :31-35 carries option A verbatim (wrapped
  only by the col-7 comment margin): "the pyscc prelude models a / Spending purpose
  carrying the spent TxOutRef, / prelude.py:150-151; ScriptPurpose union at /
  prelude.py:162 assigns the pinned file's classes no / explicit constructor index)."
  I verified the corrected claim against the pinned file by `grep -n`:
  `150:class Spending(PlutusData):` / `151:    tx_out_ref: TxOutRef`;
  `162:ScriptPurpose = Union[Minting, Spending, Rewarding, Certifying]`; and my read of
  prelude.py:145-162 confirms none of Minting/Spending/Rewarding/Certifying carries a
  `CONSTR_ID` (unlike PubKeyCredential :18-20 etc.), so "assigns … no explicit
  constructor index" is accurate and grounded in the pinned file. No new unverified
  index claim was introduced.
- F-1 follow-through ("re-run the mechanical gate and update VERIFICATION.md's
  sha256/diagnostic if the artifact hash changes") — **applied-with-deviation**: the
  artifact hash changed (6b0badd8… → bd8965f5…) and the gate outcome is unchanged (exit
  1, same locked-form rejection), but VERIFICATION.md:14 still records the r1
  diagnostic at `:98:36` while the current bytes fail at `:101:36` (+3-line comment-only
  shift; artifact 149 → 152 lines, parenthetical 2 → 5 lines, every structural anchor
  the r1 review cited uniformly shifted +3). The round-2 instruction anticipates
  exactly this ("comment-only revisions may shift a recorded diagnostic's line number;
  that is expected — record your own diagnostic and judge the state, not the stale line
  number"), so the deviation is sanctioned as non-blocking; my own reproduction and the
  state judgment are in §6.

No other r1 finding existed to verify.

## 1. Fidelity (blocking) — PASS

The source policy is exactly one leg: `any(datum.pubkeyhash == s.value for s in
context.tx_info.signatories)` (real_sc.py:14), over `CancelDatum(pubkeyhash: bytes)`
with `CONSTR_ID = 0` (real_sc.py:4-6) and an unread `CancelRedeemer` (`CONSTR_ID = 0`,
real_sc.py:9-10; the validator body never touches it). My full read of the 15-line file
confirms there is nothing else — no deadlines, amounts, mints, or second branch.
Leg-by-leg:

| Source element | Artifact | Status |
|---|---|---|
| `any(datum.pubkeyhash == s.value for s in …signatories)` (:14) | `VALIDATE SIGNATURE OF PUBKEY-HASH OF CANCEL-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:146-147) — LOCK:48-49's sanctioned membership form; no hand-rolled scan (CBL-17) | rendered |
| `CancelDatum` CONSTR_ID 0, one bytes field (:4-6) | `CANCEL-DATUM USAGE DATA TAG 0 OPTIONAL` / `PUBKEY-HASH PIC X(28) USAGE PAYMENT-KEY-HASH` (:135-136) — TAG 0 matches CONSTR_ID 0; PIC X(28) typed strengthening disclosed with a sound non-divergence argument (banner :51-57: a non-28-byte datum field compares unequal to every 28-byte signatory hash in the source, any() = False → False; the artifact fails the decode — both reject) | rendered |
| `CancelRedeemer` CONSTR_ID 0, never read (:9-10, :13-14) | `REDEEMER USAGE DATA` unconstrained (:126) — LOCK:31 boundary spelling | recorded gap (banner :67-75, LIMITATIONS:9), honestly framed as undetermined-from-pinned-file |
| missing datum (decode failure in source) | `IF CANCEL-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:145-151) — LOCK:47,54 shape; both-reject reasoning in banner :77-82 | rendered |
| no time/value/mint policy (verified by full read) | none added; validity-range TxInfo position left FILLER (:110) | nothing invented |
| purpose | `purpose: spending` (header :8) + `SPENDING-INFO USAGE DATA TAG 1` (:129), no SCRIPT-PURPOSE sentence — the locked-surface purpose declaration (CBL-04/LD-C3); datum-bearing 3-arg signature inference stated in banner :28-38; consistent across all five unit languages (SOURCE.md:21-46) | preserved (A9) |
| net acceptance relation | banner :84-91: "neither weaker nor stronger" on the signer policy, redeemer-leg caveat disclosed | CBL-28 sentence present |

No policy-bearing literal, branch, operator, or state transition is missing, altered,
or inverted. (A2)

## 2. Surface legality (blocking) — PASS (A3/A7)

Form-by-form against LOCK (read in full; its sha256 re-verified by me this session:
`e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`, matching the
style-guide §"Checks run" pin):

- `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` / `02 TX-INFO           USAGE DATA TAG 0.` (:101-102) — LOCK:10-11 verbatim.
- 16 `03` TxInfo positions (:103-120, counted by my grep) in LOCK:12-29's exact order,
  SIGNATORY at position 9 in both. The one intentional deviation — FILLER + `*> validity
  range` at position 8 (:110) where LOCK:19 types TIME-RANGE — is CBL-09's own spelling
  ("type the fields you use"; the source has no time policy) and the same-round ACCEPTed
  precedent CU-083 `.cabol:206` (`03 FILLER         USAGE DATA. *> validity range`,
  verified by my sed of that file; CU-083 cabol w7-r1 verdict ACCEPT,
  `reviews/w7-r1/CU-083-withdraw-zero-stake-validator-cabol/REVIEW.md`).
- `03 SIGNATORY / PIC X(28) USAGE PAYMENT-KEY-HASH / OCCURS DYNAMIC.` (:111-113) — LOCK:20-22 verbatim.
- `02 REDEEMER          USAGE DATA.` (:126) — LOCK:31 verbatim.
- `02 SPENDING-INFO     USAGE DATA TAG 1.` / `03 SPENDING-REF   USAGE DATA TAG 0.` / `04 TX-ID       PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX    USAGE INTEGER.` (:129-132) — LOCK:34-37 verbatim.
- `03 CANCEL-DATUM   USAGE DATA TAG 0 OPTIONAL.` + `04 PUBKEY-HASH PIC X(28) USAGE PAYMENT-KEY-HASH.` (:135-136) — LOCK:40-42 shape (one field, as the source's datum has one).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / `CANCEL.` / `IS NOT OMITTED` / `ACCEPT` / `REJECT BECAUSE "…"` / `END-IF.` / `END CONTRACT CU-236-PYSCC-CANCEL.` (:138-152) — LOCK:45-56 minus the TIME-RANGE leg the source lacks; CBL-06/07/20.
- IDENTIFICATION/ENVIRONMENT/CONFIGURATION/COMPILER-TARGET (:13-16, 93-95) — CBL-01/05;
  `AUTHOR.`/`DATE-WRITTEN.` (:15-16) — FC01 `ref.cabol:2-4`, verified by my read.
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE — required on this boundary (CBL-04,
  LD-C3; LOCK:1-5 carries none; FC01:5's SCRIPT-PURPOSE is the pre-lock canonical
  shape, not this boundary).
- No invented syntax; no host-language paths (`tx_info.`-style spellings absent —
  CBL-12); no `COPY`/pseudo-import/embedded UPLC/host code (CBL-24, A7); none of the
  CBL-25 banned constructs appears.
- Mechanical scans (my runs): tabs 0 (`awk '/\t/'` count 0), CR 0 (`grep -cU '\r'` → 0);
  101 full-line comments all exactly 6 spaces + `*` (col 7; my awk for any comment line
  NOT in that form returned nothing); divisions/sections/CONTRACT-ID at col 8
  (Area A); procedure sentences at col 12+ (Area B; verified on :139-152 by cat -A).

## 3. Idiomaticity (quality) — PASS

The procedure body (:140-151) is LOCK:46-55 minus the time leg the source lacks — it
reads like the locked exemplar. `CONTRACT-ID. CU-236-PYSCC-CANCEL.` derives from the
unit id (CBL-20); paragraph `CANCEL.` is verb-shaped and traces the source's Cancel*
naming (cf. LOCK's `CLAIM.`); the banner documents datum shapes FC05-style (CBL-03).
Header token block, `AUTHOR. "W7-CU-0236-CABOL".`, lane `w7-cu-0236-cabol` and
`reviewer: queued (…)` are byte-convention-identical to the ACCEPTed same-round CU-083
header (my sed of CU-083 `.cabol:1-13`); header lines 6/12 measure 87/76 columns on
both files (my `awk 'FNR==6||FNR==12'` on each), so the >72-column token lines are the
campaign's own convention (disclosed, LIMITATIONS:15) — A1 one-line-per-token governs.
No non-idiomatic-but-legal constructs to rewrite.

## 4. Honesty (blocking) — PASS (no REJECT-tier finding)

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim was audited:

- Corrected banner citation (the r1 F-1 fix) — verified accurate against the pinned
  file (grep-pinned :150-151, :162; no CONSTR_ID in the union's classes — §0 above).
- LIMITATIONS:17 / banner :59-62, :45 citations "PubKeyHash.value bytes,
  prelude.py:14-15" (grep: `14:class PubKeyHash(PlutusData):` / `15:    value: bytes`),
  "11-field TxInfo, prelude.py:177-188" (grep: `177:class TxInfo(PlutusData):` …
  `188:    id: TxId` — 11 fields), "signatories, prelude.py:185" (grep:
  `185:    signatories: List[PubKeyHash]`) — all exact.
- VERIFICATION.md cabol block (exit 1, `parse-rejected-route-prelock`, diagnostic) —
  reproduced by me this session (§6); exit and state match; the recorded line number
  is stale by the comment-only revision and is judged by state per the round-2
  instruction. Not fabricated.
- LIMITATIONS:15 "byte-width-identical to accepted W7 sibling CU-083 lines 6/12" —
  verified: CU-236 6:87 12:76; CU-083 6:87 12:76 (my awk); CU-083 cabol r1 ACCEPT
  verified in its dossier.
- "License recorded exactly as given (`unknown`) … corpus license record is empty" —
  verified: units.jsonl CC-0236 row carries `license: "unknown"` and the promotion note
  ("PROMOTED 2026-09-23: explicit user license decision … corpus bytes untouched"); my
  `find` over the pinned 252a1e09 tree for LICENSE*/COPYING* returned 0 hits. Judged as
  disclosure per the round-2 instruction (user license-ruling promotion): accurate, not
  invented or upgraded.
- SOURCE.md "W7 (makeup)" — verified: `waves/W7-makeup-selection.md` line for 236 lists
  CU-236 / `examples/real_sc.py` / "promoted 2026-09-23".
- Banner :40-43 datum/redeemer CONSTR_IDs and :24-26 signer citation — verified against
  my full source read (real_sc.py:4-11, :9-10, :13-14).
- LIMITATIONS:14 "no expressibility gaps (CBL-26) beyond the disclosed redeemer leg" —
  consistent with my §1 leg map.

No overstated fidelity claim, no missing limitation, no fake verification data. The r1
inaccuracy is fixed; the revision introduced no new one.

## 5. License/provenance (blocking) — PASS (A1/A8)

Header (:1-12) carries the twelve tokens in campaign order — unit-id, corpus-row
CC-0236, source-repo OpShin/pyscc, source-commit 252a1e091b03…, source-path
examples/real_sc.py, source-sha256 (matches my hash of the pinned file and units.jsonl),
license `unknown` (verbatim per the user's ruling framing; empty corpus record
disclosed), purpose spending, base-commit 2c2700dcc…, date 2026-09-30, lane
w7-cu-0236-cabol, reviewer `queued` + prose — which the round-2 instruction states is
correct for an artifact not yet accepted (r1 was REVISE, so the controller has not
filled it; CBL-30(1)). SOURCE.md mirrors the same data and matches the units.jsonl row
exactly. No GPL/AGPL hygiene issue arises (A8: unknown license carried verbatim under a
recorded user decision).

## 6. Parse evidence (blocking) — PASS (A5/A6)

My reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ ./_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.cabol:101:36
… Error: Unknown keyword '0' … 101 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
exit=1
```

Exit 1; the failure sits on the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line
(:101) — the same locked-form rejection the LOCK exemplar itself takes at its own
10:36 (style-guide A6 caveat, checks-run note of 2026-09-22). Evidence, not a defect.
VERIFICATION.md's mechanical state `parse-rejected-route-prelock` (exit 1) matches my
reproduction. The recorded diagnostic's `:98:36` is the pre-revision line number; the
comment-only correction shifted the locked line 98 → 101 (+3), which the round-2
instruction explicitly anticipates and directs me to judge by state, not by the stale
line number — recorded here as a non-blocking observation, not a REVISE trigger.

**A6 determination:** every locked-surface form the artifact uses is
authority-sanctioned (§2) AND the parse failure is reproduced and logged →
**a6_confirmed = true**.

---

## Verdict

**ACCEPT — accepted-pending-route, FINAL at this round.** Zero blocking findings
across the six classes; the single r1 correction is applied exactly and verifies
against the pinned corpus file; the artifact scored afresh passes fidelity, surface
legality, idiomaticity, honesty, license/provenance and parse evidence. The controller
records the verdict (A11/A12) and fills the reviewer token.

## Checks run (all executed this session)

1. `shasum -a 256` artifact → `bd8965f5…71614b` (matches ask; differs from r1's
   `6b0badd8…`, confirming the revision); source real_sc.py → `117a7bbd…686b2` (matches
   ask, header :6, units.jsonl); LOCK → `e04afa5e…79e3c` (matches style-guide pin).
2. Read real_sc.py IN FULL (15 lines); read the artifact IN FULL (152 lines).
3. `./_build/install/default/bin/cabol parse <artifact>` (exact
   command in §6) from repo root → exit 1, first diagnostic
   `error: [CABOL-SYNTAX-ERROR] <abs>:101:36`, `Error: Unknown keyword '0'` on the
   locked TAG 0 line. No dune/make invoked.
4. Read LOCK exemplar in full; §2 form-by-form sanction map built from it; FC01
   `ref.cabol:1-12` read (header form; SCRIPT-PURPOSE contrast).
5. Read `sections/cabol.md` in full (CBL-01..CBL-30) and the REVIEW-RUBRIC.md.
6. `grep -n` on pinned `pyscc/prelude.py`: PubKeyHash :14-15, Spending :150-151,
   ScriptPurpose union :162, TxInfo :177-188 (fields :178-188 = 11), signatories :185 —
   all citations exact.
7. units.jsonl (at `corpus-idiomatic/cardano-2026-08-29/units.jsonl`) CC-0236 row read:
   license `unknown`, PROMOTED 2026-09-23 note, provenance fields — all match header
   and SOURCE.md.
8. `waves/W7-makeup-selection.md` — CU-236 listed as promoted 2026-09-23.
9. `find` over pinned pyscc 252a1e09 tree for LICENSE*/COPYING* → 0 hits.
10. CU-083 precedent: r1 dossier verdict ACCEPT read; `.cabol:206` FILLER-at-validity-
    range verified by sed; header :1-13 read; line widths 6:87/12:76 on both files
    (awk FNR).
11. Mechanical scans on the artifact: tabs 0, CR 0, 101 col-7 comment lines exact,
    Area A col 8, Area B col 12+, 16 `03` TxInfo positions counted.

## Not checked

- The unit's other four language artifacts (pascard/adabasic/karda/cardalog) — out of
  scope for this cell; unit-level posture reconciliation is the controller's. Their r1
  dossiers exist under `reviews/w7-r1/CU-236-…-{pascard,adabasic,karda,cardalog}/`.
- SOURCE.md's "5/5 provenance_ok" controller process claim — not independently
  testable here; consistent with the five artifacts present and my own hash check of
  the cabol cell's source pin.
- pyscc runtime behavior (corpus code never executed; whether its runtime enforces the
  annotated CancelRedeemer constructor is undetermined from the pinned file — exactly
  as the artifact discloses; I did not attempt to install pycardano).
- No byte-level diff against the r1 artifact (the r1 bytes were not preserved; the
  r1 hash is). The comment-only nature of the revision is inferred from the uniform +3
  anchor shift (r1 citations vs current lines) and the identical failing form/column —
  and the current bytes were in any case scored afresh on their own.
- No build was run (`dune`/`make` forbidden to this review); the prebuilt
  `_build/install/default/bin/cabol` was used as-is and worked.
