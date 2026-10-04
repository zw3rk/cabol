# REVIEW — CU-236-pyscc-prototype-example × cabol (W7 r1)

- **Verdict: REVISE** (one exact correction; no REJECT-tier finding. With the banner
  correction applied and the mechanical gate re-run, the cell qualifies as
  accepted-pending-route — every locked-surface form is authority-sanctioned and the
  parse failure reproduces.)
- **a6_confirmed: true** (form-by-form sanction map below; parse failure reproduced and
  logged in VERIFICATION.md and again by me).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30; W7 review round 1 (campaign plan
  T-21).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

## Artifacts under review

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.cabol`
  — 149 lines, read in full; sha256 `6b0badd89958d47dfdfc3d2a302491a871b6449e5f66c6620fd3535c4c905d7a`
  (verified by my own `shasum -a 256`; matches the ask's pin).
- Companions audited claim-by-claim, none credited as proof: `SOURCE.md`,
  `LIMITATIONS.md`, `VERIFICATION.md`.
- Corpus source of record:
  `…/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py` — read IN FULL (15
  lines); sha256 `117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2`
  (verified by my own `shasum -a 256`; matches the ask and the artifact header).
- Corpus code never executed; corpus tree treated read-only.

Bias control: the translator's self-report was not in the repo and was not requested or
reconstructed. SOURCE.md / LIMITATIONS.md were assembled by the controller from that
self-report; every claim in them I could test was tested, and none was credited as proof.

---

## 1. Fidelity (blocking) — PASS

The source policy is exactly one leg: `any(datum.pubkeyhash == s.value for s in
context.tx_info.signatories)` (real_sc.py:14), over `CancelDatum(pubkeyhash: bytes)` and
an unread `CancelRedeemer` (real_sc.py:4-11). Leg-by-leg:

| Source element | Artifact | Status |
|---|---|---|
| `any(datum.pubkeyhash == s.value for s in …signatories)` (:14) | `VALIDATE SIGNATURE OF PUBKEY-HASH OF CANCEL-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:143-144) — LOCK:48-49's sanctioned membership form, no hand-rolled scan (CBL-17) | rendered |
| `CancelDatum` `CONSTR_ID = 0`, one bytes field (:4-6) | `CANCEL-DATUM USAGE DATA TAG 0 OPTIONAL` / `PUBKEY-HASH PIC X(28) USAGE PAYMENT-KEY-HASH` (:132-133) — TAG 0 matches CONSTR_ID 0; PIC X(28) typed strengthening disclosed with a sound non-divergence argument (banner :49-54; a non-28-byte datum rejects in both, source via any() = False) | rendered |
| `CancelRedeemer` `CONSTR_ID = 0`, never read (:9-10, :13-14) | `REDEEMER USAGE DATA` unconstrained (:123), LOCK:31 boundary spelling | recorded gap (banner :64-72, LIMITATIONS:9) — honestly framed as undetermined-from-pinned-file, not silenced |
| missing datum | `IF CANCEL-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:142-148) — LOCK:47,54 verbatim shape | rendered; both-reject reasoning recorded (banner :74-79) |
| no deadlines / amounts / mints in source (verified by my full read) | none added; validity-range position left FILLER (:107) | nothing invented |
| purpose | `purpose: spending` (header :8) + `SPENDING-INFO USAGE DATA TAG 1` (:126), no SCRIPT-PURPOSE sentence — correct locked-surface purpose declaration (CBL-04/LD-C3); inference from the datum-bearing 3-arg signature is sound and consistent across all five unit languages (SOURCE.md:21-46) | preserved (A9) |
| net acceptance relation | banner :81-88 states "neither weaker nor stronger" with the redeemer-leg caveat | CBL-28 sentence present |

No policy-bearing literal, branch, operator, or state transition is missing, altered, or
inverted. The one banner inaccuracy found is a disclosure-prose defect (finding F-1
below), not a policy translation defect.

## 2. Surface legality (blocking) — PASS (A3/A7)

Form-by-form against the authorities (LOCK =
`test/family/locked_fc01/family_vesting_claim.cabol`, read in full):

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` (:98-99) — LOCK:10-11.
- 16 TxInfo positions with SIGNATORY at position 9, `FILLER USAGE DATA. *> comment`
  skips (:100-117) — LOCK:12-29; FILLER at the validity-range position (source has no
  time policy) is CBL-09's own spelling ("type the fields you use") and the accepted W7
  precedent CU-083 `.cabol:206` (ACCEPT, this round — verified in
  `reviews/w7-r1/CU-083-…-cabol/REVIEW.md`). CU-112 (pilot, r1 ACCEPT) types TIME-RANGE
  only because its policy uses it.
- `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (:108-110) — LOCK:20-22.
- `02 REDEEMER USAGE DATA.` (:123) — LOCK:31.
- `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID
  PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (:126-129) — LOCK:34-37.
- `USAGE DATA TAG 0 OPTIONAL` datum (:132) — LOCK:40.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / `CANCEL.` / `IS NOT OMITTED` / `ACCEPT` /
  `REJECT BECAUSE "…"` / `END-IF.` / `END CONTRACT CU-236-PYSCC-CANCEL.` (:135-149) —
  LOCK:45-56; CBL-06/07/20.
- IDENTIFICATION/ENVIRONMENT/CONFIGURATION/COMPILER-TARGET (:13-16, 90-92) — CBL-01/05,
  FC01:1-12; `AUTHOR.`/`DATE-WRITTEN.` — FC01:3-4 (CBL-03).
- No SCRIPT-PURPOSE on the tagged LINKAGE — required by CBL-04 (LD-C3).
- No invented syntax, no host-language paths (`tx_info.`-style spellings absent — CBL-12),
  no imports/COPY/embedded UPLC (CBL-24, A7).
- Mechanical column scan (my run): tabs 0, CR 0; all full-line comments exactly 6 spaces +
  `*` (col 7); division/section/CONTRACT-ID lines start col 8; procedure sentences col 12+.

## 3. Idiomaticity (quality) — PASS

Reads like LOCK (the body :136-148 is LOCK:46-55 minus the time leg the source lacks).
CONTRACT-ID derives from the unit id (`CU-236-PYSCC-CANCEL`, CBL-20); paragraph `CANCEL.`
is verb-shaped and traces to the source's Cancel* naming (cf. LOCK's `CLAIM.`); banner
documents datum shapes FC05-style (CBL-03). Header tokens, `AUTHOR. "W7-CU-0236-CABOL".`,
lane id `w7-cu-0236-cabol` and `reviewer: queued` match the accepted conventions
(CU-112 header; CU-083 header + ACCEPT). Header lines 6/12 at 87/76 cols are
byte-width-identical to accepted CU-083 lines 6/12 (my `awk` check: both 87/76) and
structurally identical to CU-112's 87-char sha256 line — disclosed (LIMITATIONS:15), not
a finding. No non-idiomatic-but-legal constructs to rewrite.

## 4. Honesty (blocking) — one repairable defect (F-1); no REJECT-tier finding

Audited every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim:

- VERIFICATION.md cabol block (exit 1, `parse-rejected-route-prelock`, diagnostic
  `error: [CABOL-SYNTAX-ERROR] …/CU-236-pyscc-prototype-example.cabol:98:36`) —
  **reproduced by me exactly** (see §6). Not fabricated.
- LIMITATIONS:15 "byte-width-identical to accepted W7 sibling CU-083 lines 6/12" —
  verified by my `awk` (CU-083 6:87 12:76; CU-236 6:87 12:76) and CU-083's ACCEPT verdict.
- LIMITATIONS:11-12 "pre-V3 11-field TxInfo (prelude.py:177-188)" and "signatories,
  prelude.py:185" — verified: TxInfo class at :177 with 11 fields through `id: TxId`
  at :188; `signatories: List[PubKeyHash]` at :185.
- Banner :43-45 "PubKeyHash.value bytes, prelude.py:14-15" — verified (`class
  PubKeyHash(PlutusData):` :14, `value: bytes` :15).
- Banner :39-40 datum/redeemer CONSTR_IDs "real_sc.py:4-11 / :9-10" and :24-26
  "real_sc.py:13-14" — verified against my full source read.
- "License recorded exactly as given (`unknown`) … corpus license record is empty" —
  verified: units.jsonl CC-0236 row carries `license: "unknown"` and the promotion note
  ("PROMOTED 2026-09-23: explicit user license decision … corpus bytes untouched"); my
  own `find` over the pinned pyscc tree for LICENSE/COPYING returned nothing. Disclosure
  judged per the ask (user settled the license question 2026-09-30): accurate, not
  invented or upgraded.
- SOURCE.md "W7 (makeup)" — verified: `waves/W7-makeup-selection.md:63` lists CU-236 as
  "promoted 2026-09-23".
- **F-1 (the finding):** artifact banner :31-32 asserts "the pyscc prelude models
  Spending = Constr 0 [tx_out_ref], prelude.py:150-151". prelude.py:150-151 defines
  `class Spending(PlutusData): tx_out_ref: TxOutRef` **with no constr index**, and
  `ScriptPurpose = Union[Minting, Spending, Rewarding, Certifying]` (prelude.py:162)
  orders Minting first — no reading of the pinned file yields index 0 for Spending, and
  the opshin lineage's explicit ids (Minting 0, Spending 1) contradict it; pycardano
  (the PlutusData source, prelude.py:1) is not installed on this host
  (`python3 -c "import pycardano"` → ModuleNotFoundError), so no runtime assignment can
  ground "Constr 0" either. The claim's payload part ("[tx_out_ref]") and the purpose
  inference it decorates are sound — the datum-bearing 3-arg signature ⇒ spending stands
  on its own, and the artifact's own wire spelling `SPENDING-INFO … TAG 1` (:126,
  LOCK:33-34) is correct — so this is neither an overstated fidelity claim nor
  fabricated verification data (no REJECT); it is an inaccurate supporting citation in
  the disclosure prose.

## 5. License/provenance (blocking) — PASS (A1/A8)

Header (:1-12) carries all twelve tokens in campaign order: unit-id, corpus-row CC-0236,
source-repo OpShin/pyscc, source-commit 252a1e091b03…, source-path examples/real_sc.py,
source-sha256 (matches my hash of the pinned file), license `unknown` (verbatim per the
user's 2026-09-30 ruling framing — disclosure accurate), purpose spending, base-commit
2c2700dcc…, date 2026-09-30, lane w7-cu-0236-cabol, reviewer `queued`. `queued` is the
correct reviewer token: this cell has not been through an earlier review round.
SOURCE.md mirrors the same data and matches units.jsonl's CC-0236 row exactly.

## 6. Parse evidence (blocking) — PASS (A5/A6)

My reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ ./_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.cabol:98:36
… Error: Unknown keyword '0' … 98 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
exit=1
```

Exit 1, first diagnostic byte-identical to VERIFICATION.md:14. The failure sits on the
locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line (:98) — the same locked-form rejection
LOCK itself takes at 10:36 (style-guide A6 caveat, verified 2026-09-22). Evidence, not a
defect. VERIFICATION.md's mechanical state `parse-rejected-route-prelock` is correct.

**A6 determination:** every locked-surface form in the artifact is sanctioned (§2) AND
the parse failure is reproduced and logged → **a6_confirmed = true**.

---

## The one correction (REVISE)

**F-1 — banner :31-32, `Spending = Constr 0` citation.** Correct the parenthetical to
drop or accurately ground the index. Exact replacement text (suggested):

- `(the pyscc prelude models a Spending purpose carrying the spent TxOutRef,
  prelude.py:150-151; ScriptPurpose union at prelude.py:162 assigns the pinned file's
  classes no explicit constructor index)` — safe, verifiable from the pinned file; **or**
- if an index is wanted, ground it in the artifact's own wire: `(… the V3 wire this
  artifact binds spells the spending script-info Constr 1 with its TxOutRef payload
  Constr 0 — LOCK:33-35, artifact :126-127)` — note the likely conflation: Constr 0 is
  the **TxOutRef inside** SpendingScript, never Spending itself.

Do not introduce a new unverified index claim for pyscc's runtime (pycardano is absent
from this host; the pinned file assigns none). Everything else stands as-is; after the
edit, re-run the mechanical gate and update VERIFICATION.md's sha256/diagnostic if the
artifact hash changes.

## Checks run (all executed this session)

1. `shasum -a 256` artifact → `6b0badd8…c905d7a` (matches ask); source → `117a7bbd…686b2`
   (matches expected pin, artifact header, units.jsonl).
2. Read real_sc.py IN FULL (15 lines).
3. `./_build/install/default/bin/cabol parse <artifact>` from repo root → exit 1,
   diagnostic `…:98:36` (matches VERIFICATION.md verbatim). No dune/make invoked.
4. Read LOCK exemplar in full; §2 form-by-form sanction map built from it.
5. Read `sections/cabol.md` (CBL-01..30) and FC01 `ref.cabol:1-12`.
6. Read CU-112 (pilot r1 ACCEPT) header + LINKAGE; CU-083 header, `:206` FILLER,
   line-width `awk` (6:87, 12:76 both files), and CU-083's w7-r1 REVIEW.md (ACCEPT).
7. Verified prelude.py citations :14-15, :150-151, :162, :177-188 (11 fields), :185 by
   reading the pinned corpus file.
8. `find` over pinned pyscc tree for LICENSE/COPYING → none.
9. Read units.jsonl CC-0236 row (license `unknown`, promotion 2026-09-23, provenance
   fields) and `waves/W7-makeup-selection.md:63`.
10. Mechanical scans: tabs 0, CR 0, comment col-7 placement, Area A/B columns.
11. `python3 -c "import pycardano"` → ModuleNotFoundError (pycardano unavailable; pyscc
    runtime constr assignment not checkable here).

## Not checked

- The unit's other four language artifacts (out of scope for this cell); SOURCE.md's
  "5/5 provenance_ok" controller process claim is not independently testable here — it
  is consistent with the five artifacts present and with my own hash verification.
- pyscc runtime behavior (corpus code never executed; pycardano absent anyway) — hence
  F-1 is framed as unsupported-by-citation, not as a specific wrong integer.
- No build was run (`dune`/`make` forbidden to this review); the prebuilt
  `_build/install/default/bin/cabol` was used as-is and worked.
