# Senior review — CU-233-julc-java-examples × cabol (W6 round 1)

VERDICT: REVISE

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md);
  date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.cabol`
  — sha256 `f60a49667664484a926cab0f01dbe4366852f92b3a65f690ccdce140f3de51ac`,
  verified by me with `shasum -a 256` (matches the pin in the ask).
- Corpus source of record:
  `repositories/bloxbean/julc/4401b1a81e67/julc-playground/src/main/resources/examples/VestingValidator.java`
  — sha256 `8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5`,
  verified by me with `shasum -a 256` (matches the expected pin), read in full
  (17 lines). Corpus code was read/hashed only, never executed.
- A6 determination: **a6_confirmed = true** — every locked-surface form in the
  artifact is authority-sanctioned (LINKAGE block is byte-identical to
  `test/family/locked_fc01/family_vesting_claim.cabol` lines 10–43 except a
  one-line instead of two-line wrap of `04 BENEFICIARY PIC X(28) USAGE
  PAYMENT-KEY-HASH.` — same tokens, same leading columns; procedure body is
  LOCK:47–55 minus exactly the TIME-RANGE leg the source does not have), and
  the pre-lock parse failure was reproduced by me and matches VERIFICATION.md
  verbatim (see class 6).

## Rubric class 1 — Fidelity (blocking): PASS with one precision defect (F-1)

Source policy, element by element (all line refs to the pinned
VestingValidator.java, read in full this session):

- `@SpendingValidator` (java:3) → purpose `spending` in banner (artifact:8)
  plus `SPENDING-INFO USAGE DATA TAG 1` (artifact:99) — the CBL-04/LD-C3 locked
  purpose declaration; no `SCRIPT-PURPOSE.` sentence, correctly.
- `validate` (java:11-16) returns `ContextsLib.signedBy(getTxInfo(ctx),
  datum.beneficiary())` (java:13-15) →
  `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF
  SCRIPT-CONTEXT` (artifact:122-123), the CBL-17 locked qualified form,
  verbatim LOCK:48-49. I verified the stdlib semantics the banner cites:
  `ContextsLib.getTxInfo` returns `ctx.txInfo()` (ContextsLib.java:39-41) and
  `signedBy` is byte-equality membership of the key in
  `txInfo.signatories()` (ContextsLib.java:107-117) — exactly what
  VALIDATE SIGNATURE expresses (CBL-17: never hand-roll the membership scan).
- Redeemer ignored (java:12) → `02 REDEEMER USAGE DATA.` declared, never read.
  No branch dropped.
- Datum `VestingDatum(beneficiary, deadline)` (java:5) → `VESTING-DATUM USAGE
  DATA TAG 0 OPTIONAL` with both fields kept (artifact:105-107); records
  compile to Constr data (julc docs getting-started.md:219-221, read this
  session), so TAG 0 with two positional fields is the right encoding and
  position is preserved (CBL-09).
- Missing spending datum: the typed entrypoint parameter (java:12) cannot bind
  `Optional.empty()` — the artifact's `IF VESTING-DATUM IS NOT OMITTED … ELSE
  REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (artifact:121-127) matches
  LOCK:47-55 verbatim minus the time leg. Sound.
- Dead helper `isPastDeadline` (java:7-9, strict `>` at java:8) is never
  invoked from `validate`; the artifact renders no deadline leg and discloses
  the drop with the CBL-25 justification (no parameterized subroutines) and
  the CBL-27 strict-family mapping had it been live (artifact:43-54,
  LIMITATIONS.md:10-11). Adding a deadline check would strengthen the source
  (A2); the artifact correctly does not.

**F-1 (REVISE, one exact correction).** The CBL-28 net-acceptance-relation
claim is over-broad. Artifact banner (artifact:56-66) and LIMITATIONS.md:12
assert "decision-exact, neither weaker nor stronger" and argue two of the
three narrowing deltas between the artifact's decode and the source's decode —
the 28-byte beneficiary pin (argument verified sound: any pkh passing
`signedBy` equals a 28-byte signatory hash, so equal length; CU-112 r1-accept
precedent used the same rationale) and the OPTIONAL envelope (verified sound:
typed entrypoint rejects a missing datum, docs getting-started.md:210-213) —
but are silent on the third: `04 DEADLINE USAGE POSIX-TIME.` (artifact:107)
types a field the source declares as raw `PlutusData` and never reads, so on a
datum whose deadline field is not integer data (e.g. a Constr), the source
accepts (decode of PlutusData always succeeds; deadline unread) while the
artifact rejects at decode. The artifact is therefore *stronger* on that input
class and "neither weaker nor stronger" holds only on datums conforming to the
intended field types. The strictness itself is disclosed in substance — the
same sentences state the true accept condition "decodes as Constr 0 [28-byte
payment-key hash, POSIX time]" (artifact:57-59) — so this is an imprecise
equivalence gloss over a disclosed condition, not a hidden gap; the typed
POSIX-TIME shape is also forced by the locked fixture (LOCK:43). But CBL-28
requires the net relation to be accurate by direction, the campaign has
already adjudicated this class of defect at pilot round 1 (pilot-t17: CU-017
cardalog's false "fail-closed" replaced by the scoped net-relation sentence),
the accepted W5 precedent scopes such corners explicitly (CU-229 LIMITATIONS
cabol: "neither weaker nor stronger on well-shaped proofs within the declared
bounds; stronger at the bound corners"), and the adabasic sibling of this very
unit scopes it correctly ("on data whose deadline field fails PosixTime
decoding the artifact is stronger", LIMITATIONS.md:30). Exact correction for
the revise lane: in LIMITATIONS.md cabol section (bullet at LIMITATIONS.md:12)
and in the artifact banner gloss (artifact:56), scope the claim to the
adabasic-sibling/CU-229 form — e.g. "neither weaker nor stronger on datums
whose fields conform to the intended types (28-byte beneficiary bytestring,
integer deadline); stronger — rejects at decode — on datums whose unread
deadline field is not integer data". No change to any code form is required;
the .cabol surface stands.

## Rubric class 2 — Surface legality (blocking): PASS

- LINKAGE diff vs LOCK: `diff <(sed -n '9,43p' LOCK) <(sed -n '74,107p'
  artifact)` → only the BENEFICIARY one-line/two-line wrap differs; every
  token and form identical to the byte-locked fixture (CBL-09 locked surface:
  `USAGE DATA TAG n`, `FILLER USAGE DATA` + `*>` tails, `TIME-RANGE USAGE
  POSIX-TIME-RANGE`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC`, `OPTIONAL`, `PIC X(32) USAGE BYTE-STRING`, `USAGE INTEGER`,
  `USAGE POSIX-TIME`).
- Procedure forms: `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (CBL-06,
  LOCK:45), named paragraph `VALIDATE-VESTING` (CBL-20 cites exactly this
  name from FC01:35), `IF … IS NOT OMITTED` (CBL-13, LOCK:47), `VALIDATE
  SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT` (CBL-17, LOCK:48-49),
  `ACCEPT` / `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (CBL-07; literal
  LOCK-verbatim), `END-IF.`, `END CONTRACT CU-233-JULC-VESTING.` (CBL-01).
- No invented syntax, no `SCRIPT-PURPOSE.` on the tagged LINKAGE (CBL-04),
  no `REMARKS.`/`PROGRAM-ID`/`TRANSACTION SECTION` (CBL-25), no imports, no
  embedded UPLC, no host-language paths in code (the Java spellings
  `datum.beneficiary`/`signedBy` appear only inside banner comments citing
  the source, the campaign's normal citation practice — CU-041's banner cites
  Aiken's `valid_after` the same way). No cross-language leakage.
- Route behavior is not the legality test: the parse failure reproduced below
  is at the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line (75:36) — the
  same `Error: Unknown keyword '0'` rejection the style guide documents for
  LOCK itself at 10:36 (cabol.md A6 caveat, verified 2026-09-22). Evidence,
  not a defect.

## Rubric class 3 — Ididiomaticity (quality): PASS

- CONTRACT-ID `CU-233-JULC-VESTING` = unit prefix + subject (CBL-20; accepted
  precedents CU-041-VESTING, CU-154-VESTING, CU-229-SCALUS-MERKLE-…).
- AUTHOR `"W6-CU-0233-CABOL"` and lane token `w6-cu-0233-cabol` match the
  accepted W4/W5 majority convention exactly (W5-CU-229-CABOL /
  w5-cu-0229-cabol; w4-cu-NNNN-cabol forms surveyed across the corpus tree).
- Banner: column-7 `*` comment block with all A1 fields single-line in order,
  then source-mapping prose and numbered policy steps before the body
  (artifact:111-119) — FC04:49-70 / FC05:6-32 / CU-229 pattern. Banner lines
  over 72 columns (max 87, all in the `*` comment banner) have direct
  accepted precedent (CU-041 max 92, CU-229 max 125); code lines are within
  columns.
- Fixed columns verified mechanically: division/section headers at col 8,
  sentences at col 12+, `*` at col 7, zero tab bytes.
- The artifact is the locked fixture specialized to this source — the most
  idiomatic locked-surface shape available; paragraph name VALIDATE-VESTING
  vs CU-041's CLAIM is a CBL-30-sidestepping stylistic choice both sanctioned
  by CBL-20 (no finding; consistent with the unit's one-policy-story posture).
- Deviation-from-precedent check (ask requirement): none found — header shape,
  lane id form, AUTHOR form, net-relation placement, accepted-pending-route
  posture all match prior accepted artifacts.

## Rubric class 4 — Honesty (blocking): PASS (F-1 is a precision defect, not dishonesty)

Every testable claim audited:

- All source-line citations in the banner verified against the pinned file:
  java:3-4, java:5, java:7-9, java:11-16, java:12, java:13, java:14, java:15
  all point at exactly what the banner says.
- All cross-file citations verified at the pin: ContextsLib.java:39-41
  (getTxInfo = ctx.txInfo(), grep: line 39), ContextsLib.java:107-118
  (signedBy loop with `Builtins.equalsByteString`, lines 107-117),
  ScriptContext.java:10-19 (record + `ConstrData(0, …)`), ScriptInfo.java:21-31
  (SpendingScript `ConstrData(1, [txOutRef, optional datum])` — fact at
  21-27; the 21-31 range overshoots by a blank line and the next record's
  opening, immaterial), TxInfo.java:14-30 (sixteen V3 fields; validRange at
  position 7 and signatories at position 8 — confirmed both in the record
  order and in `fromPlutusData` at TxInfo.java:75-76).
- "The pinned file is the row's whole subject" (artifact:19-20): the corpus
  row pins exactly this one file as source of record; the playground examples
  dir also holds 9 other files (HTLC.jrl, MintingPolicy.java, …) but they are
  outside the row's path of record, and LIMITATIONS.md:15 correctly says no
  CBL-29 selection was needed. All five siblings of the unit translate the
  same file (one policy story, CBL-29's cross-language consistency).
- "isPastDeadline is never invoked from the entrypoint" — verified: validate
  (java:12-16) references only getTxInfo/datum.beneficiary/signedBy.
- Dead-code CBL-25 justification (no parameterized subroutines) and CBL-27
  strict-family note — both match the style guide.
- LIMITATIONS.md cabol section exists and is substantive (A10), states the
  parser was not run by the lane and why, and leaves the reviewer token
  `queued` (CBL-30(1)) — correct for round 1.
- F-1 is the single honesty-adjacent defect: the "decision-exact, neither
  weaker nor stronger" gloss is broader than what the artifact's own
  disclosed decode condition supports (see class 1). Because the true accept
  condition is stated in the same sentences and nothing is concealed or
  fabricated, this is an overstated-equivalence imprecision repairable by
  scoping — REVISE, not the fabricated/dishonest-evidence REJECT bar.

## Rubric class 5 — License/provenance (blocking): PASS

- Artifact header (artifact:1-12) carries all A1 fields: unit-id, corpus-row
  CC-0233, source-repo bloxbean/julc, source-commit
  4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6, source-path, source-sha256
  (matches my hash), license MIT, purpose spending, base-commit
  2c2700dcc… (matches campaign base), date 2026-09-30, lane
  w6-cu-0233-cabol, reviewer `queued` — correct for a first-round artifact
  (the queued-plus-reviewer-id form is only for artifacts already through an
  earlier round).
- LICENSE at the pin read: "MIT License / Copyright (c) 2026 Bloxbean
  Project" — MIT confirmed; no GPL/AGPL hygiene issue (A8).
- SOURCE.md fields independently re-verified (repo/pin/path/sha/license/base)
  — all match. SOURCE.md's process claims ("controller pre-resolved and
  hash-verified", "5/5 provenance_ok") are controller-process assertions I
  cannot verify from the repo; I credit none of them as proof and did not
  need to — the underlying fields check out directly.

## Rubric class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md (cabol section) records command via
  `_build/install/default/bin/cabol` snapshot copy, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic
  `error: [CABOL-SYNTAX-ERROR] …/CU-233-julc-java-examples.cabol:75:36`.
- Reproduced by me from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, first
  diagnostic line identical to the recorded one, caret under the `0` of
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` at 75:36, follow-on
  `Error: Unknown keyword '0'` — the same locked-form rejection the style
  guide documents for LOCK (A6). The recorded evidence is genuine, at the
  named scale, and matches the pre-lock-route law. accepted-pending-route is
  the correct mechanical disposition once the revise correction lands.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact + corpus source → both match the ask's pins.
2. Full read of VestingValidator.java (17 lines) and of the artifact (128
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   above (the exact check the ask named; no build was run).
4. Reads at the pin: ContextsLib.java (getTxInfo/signedBy),
   ScriptContext.java, TxInfo.java, ScriptInfo.java, LICENSE,
   docs getting-started.md (datum binding, intended field typings),
   examples dir listing.
5. `diff` of artifact LINKAGE (74-107) vs LOCK (9-43) and of the procedure
   body against LOCK:47-55 — byte-identical modulo the BENEFICIARY wrap and
   the source-absent TIME-RANGE leg.
6. Mechanical layout: no tab bytes (`od -c`), division headers at col 8
   (grep), sentences col 12+, `*` col 7; long lines only in the banner with
   accepted precedent (max line lengths surveyed: CU-041 92, CU-112 87,
   CU-229 125, CU-230 123).
7. Precedent survey: lane tokens (`w4/w5-cu-NNNN-cabol` majority), AUTHOR and
   CONTRACT-ID forms, net-relation phrasing (CU-229, CU-112 LIMITATIONS
   cabol sections) across accepted prior-wave artifacts.
8. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md for
   SHA256SUMS.

## What I did NOT check

- The pascard/adabasic/karda/cardalog sections of SOURCE.md, LIMITATIONS.md,
  VERIFICATION.md and the sibling artifacts in this unit — separate dossiers
  per language; referenced only where the cabol sections cite them.
- Controller-process claims (provenance pre-resolution, "5/5 provenance_ok")
  — not verifiable from the repo; credited as nothing.
- Runtime semantics of the locked surface (what `USAGE POSIX-TIME` decode
  does in a post-lock compiler): no such compiler exists at this base commit;
  judged from the locked fixture's shape, CBL-18 (POSIX = integer ms), and
  the julc docs' intended typing (`BigInteger` deadline). This is the basis,
  and the limit, of the F-1 deadline-corner judgment.
- No dune/make builds (prohibited by the ask); only the prebuilt
  `_build/install/default/bin/cabol` binary was used, exactly as directed.
- Whether sibling W6 dossiers (CU-231/232/234, CU-169-183) deviate from this
  one — outside this dossier's scope.

## Verdict

REVISE — one finding (F-1): scope the CBL-28 net-acceptance-relation claim in
LIMITATIONS.md (cabol bullet, LIMITATIONS.md:12) and the artifact banner gloss
(artifact:56) to disclose the deadline-decode strengthening corner, in the
adabasic-sibling/CU-229 form given in class 1. Everything else — the signer
leg, the datum encoding, the dead-helper disclosure, the surface forms, the
header, the parse evidence — stands as-is; with that one correction applied,
the artifact is acceptable as accepted-pending-route (a6_confirmed).
