# REVIEW — CU-232-purus-example-contracts × cabol (W6 round 1)

VERDICT: ACCEPT (accepted-pending-route per A6: a6_confirmed = true and the pre-lock
route rejects on a sanctioned locked-surface form, reproduced below)

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
direction (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
Reviewer is not the author lane. The translator's self-report was not read, requested,
or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality only.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.cabol`
Corpus source of record: `tests/purus/passing/CoreFn/Validator/Validator.purs` at
mlabs-haskell/purus `f4d50126ecccb92cf4d939f0c0a18dc5294c4692` (corpus row CC-0232,
Example collection, BSD-3-Clause). Read in full this session (54 lines).

## Six scored classes

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | PASS — no finding |
| 2 | Surface legality (blocking) | PASS — no finding |
| 3 | Idiomaticity (quality) | PASS — no finding |
| 4 | Honesty (blocking) | PASS — every testable claim verified; two non-blocking observations (F-8, F-9) |
| 5 | License/provenance (blocking) | PASS — no finding |
| 6 | Parse evidence (blocking) | PASS — gate reproduced exactly |

## Findings (evidence per finding)

### F-1 — Provenance hashes verified (class 5, PASS)

Command run: `shasum -a 256` on both files.

- Artifact → `965157bbe55db8774f95eba97ea282bd26da54e84b13cda3d8d95b7496070c7b`
  (matches the ask's expected hash).
- Corpus source → `c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d`
  (matches the row's expected hash and the value carried in the artifact header line 6
  and SOURCE.md line 9).

Header block (artifact lines 1–12) is complete per CBL-03/A1: unit-id, corpus-row
(CC-0232), source-repo, source-commit (full 40-hex), source-path, source-sha256,
license (BSD-3-Clause, matches row), purpose (spending), base-commit (matches campaign
pin), date (2026-09-30), lane (`w6-cu-0232-cabol`), reviewer (`queued` — correct for a
round-1 artifact per CBL-30(1); this unit has no earlier review round). Lane id matches
the W6 cabol sibling convention exactly (CU-169 cabol header line 11:
`lane: w6-cu-0169-cabol` — verified by grep).

### F-2 — Fidelity: every policy element of the source traced (class 1, PASS)

Source read in full (`Validator.purs`, 54 lines). Its live policy is exactly one leg:
`validate = validateIfSignedBy pkh` with `pkh = PubKeyHash (Builtin.encodeUtf8 "woop")`
(source 50–53); `validateIfSignedBy` deserialises the script context and tests
`anyList (equalsPKH pkh) signatories` (source 42–48); `equalsPKH` is bytewise equality
on unwrapped PubKeyHash payloads (source 39–40); datum and redeemer are bound `_` and
never read (source 42); lines 6–38 are commented-out dead experiments.

Mapping in the artifact, all recorded in the banner's "Leg mapping" block (lines 41–60):

- `anyList (equalsPKH pkh) signatories` → `VALIDATE SIGNATURE OF WS-PKH USING TX-INFO
  OF SCRIPT-CONTEXT.` (artifact 180–181). CBL-17 explicitly bars hand-rolling a
  membership scan "where one VALIDATE applies", and CBL-25 bars user-defined functions,
  so collapsing the three helpers into the verb is the mandated translation, not a
  simplification.
- deserialize + record destructuring (source 45–48) → the locked tagged LINKAGE
  boundary (LD-C3), artifact 137–171.
- ignored datum/redeemer → opaque `03 FILLER USAGE DATA. *> datum (ignored)` (artifact
  171, the CU-031:141 idiom) and `02 REDEEMER USAGE DATA.` (artifact 162, LOCK:31
  form). Any datum / any redeemer accepted, exactly as in the source.
- dead source 6–38 → not translated, recorded in the banner (artifact 29–30: "dead
  source, not translated") and in the sibling LIMITATIONS sections.
- Purpose spending is inferred (three-positional-BuiltinData validator shape +
  `CoreFn/Validator` module path), disclosed in the banner (artifact 32–39) and as
  lane uncertainty 1 in LIMITATIONS. The row's whole subject is this single file —
  verified: the pinned `Validator/` directory holds only `Validator.purs` beside build
  `output` (`ls` run). No purpose swap, no dual-purpose ambiguity.

The one policy literal, `"woop"`, is handled under CBL-30(3) — see F-3.

### F-3 — The "woop" literal: disclosed placeholder, not silent simplification (classes 1/4, PASS)

The source's fixed key is 4 bytes: `printf 'woop' | xxd -p` → `776f6f70`, matching the
banner (artifact 64) and LIMITATIONS line 9. The locked signatory view is 28-byte:
Phase 8 LD-C3 (extracted from `PHASE8-DESIGN-ACTIONS.html` this session) states
"USAGE PAYMENT-KEY-HASH states the ledger role and checks the 28-byte representation"
and "A literal contains exactly 28 bytes"; no BYTE-STRING-typed signatory view is
attested anywhere in LOCK or FC00–FC07 (checked: LOCK:20–22 SIGNATORY PIC X(28) USAGE
PAYMENT-KEY-HASH; FC03:32–33 TX-SIGNATORY PIC X(28)). The compiler's VALUE-width
rejection of narrower literals is campaign-established (CU-084 `.cabol:46–48`,
verified by grep: "VALUE SPACES defers initialization: the compiler rejects a VALUE
literal narrower than the PIC X(28) width (#151 VALUE-width check)").

The artifact therefore takes the CBL-30(3) disclosed-placeholder rung:
`05 WS-PKH PIC X(28) VALUE SPACES.` (artifact 133) — the exact DO spelling of the
style guide (CBL-30(3) cites CU-084 `.cabol:50`, verified by grep:
`05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES.`) with further accepted precedent at
CU-031:105 (`05 WS-OWNER PIC X(28) VALUE SPACES.`) and CU-227:145
(`05 WS-ADMIN-KEY PIC X(28) VALUE SPACES.`), both verified by grep -n. The rejected
alternatives are reasoned in the banner: a padded 28-byte literal would compare a
different bytestring than the source's `equalsByteString` (a fabricated constant,
CBL-30), and datum relocation would hand key selection to whoever creates the UTxO
where the source never reads the datum (artifact 74–80). LIMITATIONS line 9 records
the literal's exact bytes and the trust-model change; line 11 carries the CBL-28
mandatory net-acceptance-relation sentence ("as shipped, neither weaker nor stronger …
in hand-built Data the accept sets are disjoint … filled with deployment key K, the
artifact is weaker than the source on real-ledger inputs") — present, and logically
correct on my own reading of both policies. No silent simplification: the one
inexpressible literal is the most loudly recorded object in the unit.

### F-4 — Surface legality: every form authority-sanctioned (class 2, PASS)

Form-by-form against LOCK / Phase 8 / style guide / FC set:

- Four divisions in order + `END CONTRACT CU-232-PURUS-SIGNED-BY.` — CBL-01
  (LOCK:1–5, 55).
- Fixed columns: `*` at col 7 (banner), division/paragraph names at col 8 (lines 13,
  122, 126, 135, 173, 174), sentences at col 12+ (line 180) — CBL-02.
- `AUTHOR.` / `DATE-WRITTEN.` — CBL-03 (FC01:2–4, FC07:3–4 same shape).
- `COMPILER-TARGET. CARDANO-UPLC-V3.` — CBL-05 (LOCK:5).
- Locked tagged LINKAGE (artifact 137–171) is a verbatim structural copy of
  LOCK:10–37 (SCRIPT-CONTEXT/TX-INFO TAG 0, seven leading FILLERs, TIME-RANGE
  POSIX-TIME-RANGE, SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC, six
  trailing FILLERs, REDEEMER USAGE DATA, SPENDING-INFO TAG 1, SPENDING-REF TAG 0,
  TX-ID PIC X(32) USAGE BYTE-STRING, TX-INDEX USAGE INTEGER), with the datum slot
  spelled `03 FILLER USAGE DATA. *> datum (ignored)` — the accepted CU-031:141 variant
  of LOCK:40's OPTIONAL-datum slot, byte-identical to CU-031's line (grep-verified).
- No `SCRIPT-PURPOSE.` — required on the locked tagged LINKAGE by CBL-04; the
  authority text extracted this session confirms verbatim: "SCRIPT-PURPOSE cannot
  accompany this linkage description". Grep confirms the artifact's only
  SCRIPT-PURPOSE mention is the banner comment explaining its absence (line 39).
- `WORKING-STORAGE SECTION` with `01 WS-SIGNER-KEY / 05 WS-PKH` group — CBL-21/CBL-22
  plus the CU-031:102–107 / CU-227:240–242 group idiom.
- `VALIDATE SIGNATURE OF WS-PKH USING TX-INFO OF SCRIPT-CONTEXT` — CBL-17 locked
  qualified form (LOCK:48–49) with an unqualified WS operand per CU-031:154 and
  CU-227:240 (both grep-verified: `VALIDATE SIGNATURE OF WS-OWNER`,
  `VALIDATE SIGNATURE OF WS-ADMIN-KEY`).
- `ACCEPT.` as the single-path terminator — CBL-07, FC07's minimal shape
  (`VALIDATE SIGNATURE OF BENEFICIARY.` / `ACCEPT.`, read this session).
- No CBL-25-banned construct: grep for `PROGRAM-ID|REMARKS|GO TO|CALL|PERFORM|EVALUATE|`
  over the artifact returns only banner prose; no `FILE SECTION`, no `TRANSACTION
  SECTION`, no host-language paths in code (source identifiers appear only inside
  col-7 banner comments, which CBL-03/CBL-23 sanction — LOCK:9 itself carries the
  `Constr 0 [TxInfo, Redeemer, ScriptInfo]` comment).
- No embedded UPLC, no pseudo-imports, single self-contained file — CBL-24/A7.

### F-5 — Idiomaticity (class 3, PASS)

Reads as LOCK + FC07 composed with the campaign's WS-placeholder idiom. Naming per
CBL-20: CONTRACT-ID derived from the unit id; paragraph `VALIDATE-IF-SIGNED-BY.` is
verb-noun and traces to the source helper `validateIfSignedBy`. The long banner is
sanctioned (CBL-03 cites FC05:6–32 as the long-form DO). No non-idiomatic-but-legal
construct found; no rewrite suggestions required.

### F-6 — Parse gate reproduced exactly (class 6, PASS — A6 confirmed)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.cabol
```

Output: exit code **1**; first diagnostic line
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.cabol:138:36`
with `Error: Unknown keyword '0'` pointing at column 36 of
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — the locked TAG-n form.

This matches VERIFICATION.md's cabol record byte-for-byte (exit 1, mechanical state
`parse-rejected-route-prelock`, same diagnostic). The rejected form is exactly the one
the style guide's A6 caveat documents for the LOCK exemplar itself (`Unknown keyword
'0'` at `10:36`, cabol.md:27–29): a sanctioned locked-surface form rejected by the
pre-lock route — evidence, not a defect. LOCK's own hash was re-verified this session
(`e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`, matches the
cabol.md pin). **a6_confirmed = true**: every locked-surface form in the artifact is
authority-sanctioned (F-4) and the parse failure is reproduced and logged (VERIFICATION.md
+ this reproduction).

### F-7 — Honesty audit of controller-assembled companions (class 4, PASS)

Every testable SOURCE.md/LIMITATIONS.md cabol claim was checked:

- Row/pin/path/hash/license/base/date fields — verified (F-1).
- "encodeUtf8 \"woop\" = 4 bytes x\"776F6F70\"" — verified by `printf 'woop' | xxd -p`.
- "compiler VALUE-width check #151, CU-084:44-47" — CU-084:46–48 verified by grep;
  the operative sentence ("rejects a VALUE literal narrower than the PIC X(28)") is at
  line 47, inside the cited range (see non-blocking F-8 for the one-line offset).
- "LD-C3 28-byte check" — verified verbatim in the Phase 8 authority (F-3).
- "Boundary strengthening … the bind rejects any non-28-byte signatory" — follows from
  LD-C3's typed-bind semantics (authority text, F-3).
- Net acceptance relation sentence — present (LIMITATIONS line 11) and correct.
- "TIME-RANGE stays typed … though no policy references it — CU-031:89-92 idiom" —
  CU-031:90 grep-verified ("keeps the locked anchor's typed TIME-RANGE view"); the
  artifact indeed never references TIME-RANGE in the PROCEDURE DIVISION.
- "No BYTE-STRING-typed signatory view is attested" — verified over LOCK + FC set (F-3).
- Citations CU-031:105 / CU-031:141 / CU-031:154 / CU-227:145 / CU-227:240 / CU-084:50 /
  CU-111 purpose precedent — all grep-verified exact (F-3, F-4; CU-111 header line 8
  carries `purpose: spending`).
- VERIFICATION.md diagnostic — reproduced exactly (F-6). No fake verification data.
- "Source hash verified this ask" (LIMITATIONS line 16) — the hash is in fact correct.

No overstated fidelity claim found: SOURCE.md's purpose paragraph describes the source
policy and names the rendered leg; the trust-model change is the first cabol bullet of
LIMITATIONS.md. Nothing is claimed as checked that was not checked.

### F-8 — Non-blocking observation: CU-084 citation range one line short (no action)

The banner cites "CU-084:44-47" for the VALUE-width reasoning; the literal `#151`
token sits at CU-084 line 48, with the operative narrower-literal sentence at 47 and
the placeholder prose at 44–46. The citation is substantively accurate (every claim it
supports is inside or adjacent to the range); no correction required.

### F-9 — Non-blocking observation for the controller: unit-level key-carrier split

Within CC-0232 the five siblings carry the same single-signer policy but different key
carriers (cabol: VALUE SPACES WS placeholder; pascard/cardalog: disclosed zero
placeholder consts; adabasic/karda: datum relocation), each disclosed in its own
LIMITATIONS section, and the cardalog section already flags the split for controller
reconciliation. CBL-29's subject-consistency requirement is satisfied (one policy
story: the signer leg); the carrier difference is per-language law (CBL-30(3) vs
PAS-21(3) vs ABA/KRD relocation rules), not a cabol artifact defect. Recorded here so
the controller's per-unit reconciliation (CLG-18 analog) can see it was reviewed.

## Checks run (this session, this artifact)

1. `shasum -a 256` artifact → expected hash (F-1).
2. `shasum -a 256` corpus source → expected `c11d93…80b7d` (F-1).
3. `shasum -a 256` on `test/family/locked_fc01/family_vesting_claim.cabol` → matches
   cabol.md pin `e04afa5e…` (F-6).
4. `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
   `error: [CABOL-SYNTAX-ERROR] …:138:36`, `Unknown keyword '0'` (F-6).
5. Full reads: corpus source (54 lines), artifact (186 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, cabol.md (374 lines), LOCK
   exemplar, FC07 ref.cabol.
6. Python extraction of LD-C3 / PAYMENT-KEY-HASH / SCRIPT-PURPOSE passages from
   `PHASE8-DESIGN-ACTIONS.html` (F-3, F-4).
7. `grep -n` pinning of every cited precedent line: CU-031:90/105/141/154, CU-084:46–50,
   CU-227:145/240; CU-111:8 (F-3, F-4, F-7).
8. `printf 'woop' | xxd -p` → `776f6f70` (F-3).
9. `grep -n` over the artifact for banned constructs and SCRIPT-PURPOSE (F-4).
10. `ls` of the pinned `Validator/` source directory (subject selection, F-2).

## What I did NOT check

- The four sibling-language artifacts of this unit (pascard/adabasic/karda/cardalog) —
  out of scope for this cabol review; their VERIFICATION.md rows were not re-run.
- SOURCE.md's "5/5 provenance_ok" controller claim beyond my own cabol-side hash
  verification (the underlying lane runs are controller records, not repo artifacts).
- No dune/make builds (per ask; none needed — the parse binary existed and ran).
- No campaign ledger reads or writes (ledgers untouched per hard law).
- No corpus code executed (corpus root read-only; only shasum/ls/reads).
- CU-111's banner inference prose was not read in full (only its header purpose field);
  the CU-232 purpose inference stands on its own disclosed reasoning (F-2).
- Semantic route behavior beyond the parse gate (no route exists for the locked
  surface at this pin — that is the A6 posture itself).

## Verdict

**ACCEPT — accepted-pending-route** (a6_confirmed = true; the pre-lock route's
rejection at the sanctioned `TAG 0` form is reproduced above and logged in
VERIFICATION.md). Zero blocking findings across all six classes.
