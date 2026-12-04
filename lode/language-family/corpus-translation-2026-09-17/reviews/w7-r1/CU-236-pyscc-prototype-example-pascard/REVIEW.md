# W7 r1 senior review — CU-236-pyscc-prototype-example × pascard

**Verdict: ACCEPT** (zero blocking findings in all six rubric classes; two
non-blocking observations below)

- unit: CU-236-pyscc-prototype-example (corpus row CC-0236, PySCC prototype
  example, Basic validation / tutorial, license unknown)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.pascard`
  (sha256 `2fada83b…96a09c`, verified this session)
- reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md) after the Kimi allowance was
  exhausted; date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign
  plan T-21). Reviewer is not the author lane; the translator self-report was
  neither requested nor reconstructed (plan §9).
- a6_confirmed: **true** — every form the artifact uses is authority-sanctioned
  (PAS-17 shell 3 / FC07-exact; see §2), and the mechanical gate was
  reproduced by this reviewer: the artifact parses **clean** (exit 0), so
  there is no route rejection to reproduce-and-log; the logged clean parse in
  VERIFICATION.md was independently reproduced line-for-line.

---

## Source of record (read in full this session)

`…/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py` (15 lines,
sha256 `117a7bbd…686b2` — matches the pinned expected hash exactly). The
entire policy:

```python
def validator(datum: CancelDatum, redeemer: CancelRedeemer, context: ScriptContext):
    return any(datum.pubkeyhash == s.value for s in context.tx_info.signatories)
```

with `CancelDatum` = CONSTR_ID 0, one `pubkeyhash: bytes` field
(real_sc.py:4-6) and `CancelRedeemer` = CONSTR_ID 0, no fields
(real_sc.py:9-10). One policy-bearing expression, no literals, no other
branches or state transitions.

## Artifact under review (read in full this session)

`CU-236-pyscc-prototype-example.pascard:42-51`:

```pascard
program PysccPrototypeExample;
plutus v3
purpose spending
type CancelDatum record pubkeyhash:PaymentKeyHash
params Context: ScriptContext of CancelDatum
redeemer _
begin
  require Context.Tx.SignedBy(Context.Datum.pubkeyhash);
  accept
end.
```

preceded by a leading `(** … *)` banner (PAS-02) carrying the 12-key
provenance block in canonical order at lines 29-40.

---

## 1. Fidelity (blocking) — PASS

- The source's single policy — spend admitted iff some signatory's
  `PubKeyHash.value` bytes equal `datum.pubkeyhash` — renders as
  `require Context.Tx.SignedBy(Context.Datum.pubkeyhash);` (artifact:49).
  `SignedBy` against a datum key-hash field is the FC01/FC07 signer-membership
  idiom (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:8`,
  `require Context.Tx.SignedBy(Context.Datum.beneficiary);`), i.e. membership
  of the datum's key hash in the transaction signatories — the same relation
  as `any(datum.pubkeyhash == s.value for s in …signatories)`. Verified
  against the pinned prelude this session: `signatories: List[PubKeyHash]`
  (prelude.py:185) and `PubKeyHash.value: bytes` (prelude.py:14-15).
- The `s.value` byte-equality unwrap is folded into `SignedBy` semantics and
  **recorded** in LIMITATIONS.md (pascard §, entry 3) with the correct
  capability-gap citation (no equality operator evidenced, PAS-15(11)).
- Datum mapping: CONSTR 0 + single bytes field → single-field record
  `CancelDatum` (artifact:45), field name preserved (`pubkeyhash`). The
  bytes→`PaymentKeyHash` typing strengthening is recorded (LIMITATIONS pascard
  § entry 1) with a sound net-relation argument: a datum whose bytes match no
  real signatory key hash rejects in both forms, so neither weaker nor
  stronger on the signer policy.
- Redeemer: source Constr-0-no-fields → unconstrained `redeemer _`
  (artifact:47); the widening on malformed-redeemer inputs is recorded
  (LIMITATIONS pascard § entry 2), and this surface behavior is sanctioned by
  the Phase 8 authority ("They accept any Data as the unused redeemer",
  PHASE8-DESIGN-ACTIONS.html, checked-line 190 of the de-tagged text) and by
  the accepted CU-148 unit-redeemer precedent
  (`CU-148-…pascard:14,43-44` — `redeemer _`, no dispatch). Not a silent
  simplification.
- Purpose: `spending` is an inference from the three-argument
  datum/redeemer/context signature, disclosed in the header (artifact:22-25)
  and LIMITATIONS; the grounding citation was verified this session —
  `visit_Module` applies the module's `validator` as the script entry
  (compiler.py:613-636; `"validator"` applied at compiler.py:634). The source
  declares no purpose switch, so nothing was swapped.
- No source constraint is dropped or added: real_sc.py has no
  validity-interval/value/output/mint constraint and the artifact adds none —
  the header's claim (artifact:26) checks out against the full source read.

## 2. Surface legality (blocking) — PASS

Every construct is sanctioned; route behavior was not used as the legality test.

- Shell = PAS-17 shell 3 verbatim ("Era+purpose-first (FC07-exact) with
  single-line record, typed params, unconstrained redeemer"):
  `program N;` / `plutus v3` / `purpose spending` / single-line
  `type D record f:T` / `params Context: ScriptContext of D` / `redeemer _` /
  `begin … end.` — byte-identical in shape to FC07
  (`FC07…/port.pascard:1-10`) and to the accepted DO precedents CU-032
  (`.pascard:40-49`) and CU-148 (`.pascard:38-47`).
- `plutus v3` without semicolon matches FC07:2 (the locked fixture's
  `plutus v3;` is the locked-register variant; the artifact stays in one
  register throughout, per PAS-07's consistency rule).
- Field type `PaymentKeyHash` is the evidenced type (PAS-04: "Field types in
  evidence are `PaymentKeyHash` and `Integer` only"); FC07's `PubKeyHash` is
  the outlier the accepted precedents (CU-032:43, CU-148:41) also do not
  copy. Phase 8 corroborates (`A value used as a payment key hash has static
  type PaymentKeyHash`, de-tagged line 151; `TxInfo.signatories … LIST OF
  PaymentKeyHash`, de-tagged line 639).
- `require Context.Tx.SignedBy(…) ;` unparenthesized route-register form =
  PAS-07/PAS-08 DO form (FC01-claim:8, FC07:8); final bare `accept` with no
  semicolon (PAS-07); no `reject`, no `if`, no loops, no compound conditions,
  no invented helpers, no `uses` clause invented, no foreign comment forms,
  no snake_case identifiers (`pubkeyhash` is a single lowercase word, also the
  source's own spelling). No cross-language leakage observed.
- No PAS-15 gap item is written as syntax; the two gaps hit (equality
  operator, redeemer tag narrowing) are recorded in LIMITATIONS instead —
  exactly the golden law's required handling.

## 3. Idiomaticity (quality) — PASS

The artifact reads exactly like the canonical FC07 example and the accepted
CU-032/CU-148 precedents: same clause order, same single-line record, same
`require … ;` + bare `accept` cadence, PascalCase program name derived from
the unit slug (`PysccPrototypeExample`, PAS-14), PascalCase type name
preserved from the source (`CancelDatum`), lowercase field. No
non-idiomatic-but-legal constructs found; no rewrite suggestions needed.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited; none is overstated, none fabricated.

- Provenance: all 12 header values independently verified (see §5 below).
- pyscc grounding citations reproduced exactly this session:
  prelude.py:14-15 (`PubKeyHash.value: bytes`), prelude.py:177-188 (11-field
  pre-V3 `TxInfo`), prelude.py:185 (`signatories: List[PubKeyHash]`),
  compiler.py:613-636 (`visit_Module` applies the module's `validator`),
  README.md:8 ("This project is a PoC and not ready for use" — quoted in the
  header banner, artifact:3).
- LIMITATIONS pascard § uncertainty claim "no LICENSE/COPYING file exists
  anywhere in the pinned pyscc tree": reproduced —
  `find …/pyscc/252a1e091b03 -iname '*license*' -o -iname '*copying*'`
  returned nothing (exit 0, empty).
- LIMITATIONS pascard § honestly states the parse gate was NOT run by the
  lane (forbidden to it) and that the controller verifies — consistent with
  VERIFICATION.md's controller re-gate record, which this reviewer reproduced
  exactly (§6 below).
- Net acceptance relation is stated per PAS-19 ("neither weaker nor stronger"
  for the datum typing; explicit recorded widening only on
  malformed-redeemer inputs). The CU-148 precedent citation in the header is
  accurate (CU-148 `.pascard:14` "unit redeemer stays unconstrained (no case
  dispatch)").

## 5. License / provenance (blocking) — PASS

- All 12 keys present in canonical order (artifact:29-40; verified by
  grep this session): unit-id CU-236-pyscc-prototype-example, corpus-row
  CC-0236, source-repo OpShin/pyscc, source-commit
  252a1e091b03785ac0d8240fabcdf6bee8020246, source-path examples/real_sc.py,
  source-sha256 117a7bbd…686b2 (hash-verified), license unknown, purpose
  spending, base-commit 2c2700dcc…c36f, date 2026-09-30, lane
  w7-cu-0236-pascard, reviewer queued.
- License `unknown` is disclosed, factually accurate (no LICENSE/COPYING in
  the pinned tree — reproduced above), and matches the corpus row. Per the
  review instruction, the underlying license question was settled by the
  user's 2026-09-30 ruling; the DISCLOSURE is judged here and is correct.
- `reviewer: queued` is correct for a W7 round-1 artifact (first review
  round; the queued-plus-reviewer-id form belongs only to artifacts already
  through an earlier round).
- Lane id matches the campaign ledger exactly: coverage.jsonl pascard row for
  this unit records `lane: w7-cu-0236-pascard` (read-only check).
- SOURCE.md carries the same row/pin/path/sha256/license/base/date data and
  the pascard purpose statement; all verified.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard §) records command, exit 0, mechanical state
`parsed-clean`, diagnostic `name: PysccPrototypeExample`. Reproduced by this
reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.pascard
name: PysccPrototypeExample
params: [Context]
body: [require-cardano; accept]
exit:0
```

Exit 0 and first diagnostic line match the recorded gate exactly. A clean
parse is expected for a route-register (FC07-shaped) artifact per the style
guide's parse-gate note; the artifact's legality was judged by sanction
(§2), not by route acceptance.

---

## Checks run (this session)

1. `shasum -a 256` on the corpus source and the artifact — both match the
   pinned expected values (`117a7bbd…686b2`, `2fada83b…96a09c`).
2. Full read of `real_sc.py` (15 lines) and of the artifact (52 lines).
3. `sed`/`grep -n` over the pinned pyscc tree (read-only): prelude.py:14-15,
   :162, :177-188, :185; compiler.py:613-636 (`"validator"` at :634);
   README.md:8.
4. `find …/pyscc/252a1e091b03 -iname '*license*' -o -iname '*copying*'` —
   empty result (license-unknown claim verified).
5. Parse gate (exact command above) from the repo root — exit 0, first
   diagnostic `name: PysccPrototypeExample`.
6. Read of the style authorities: `sections/pascard.md` (PAS-01…PAS-21),
   locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`,
   `examples/family/contracts/FC07-gift-simple/pascard/port.pascard`,
   precedents CU-032 and CU-148 `.pascard` (full reads), and pascard-relevant
   passages of `PHASE8-DESIGN-ACTIONS.html` (de-tagged lines 151, 190, 571,
   639).
7. Lane/reviewer convention survey: grep of `lane:` and `reviewer:` across
   all accepted pascard artifacts; lane cross-check against coverage.jsonl
   (read-only).
8. `git log --follow` on the artifact (read-only): single commit
   `0851e64b7` ("campaign(w7): author 135 makeup-wave artifacts").
9. `ls` of the unit directory (one artifact per language + three companions).

## What I did NOT check

- The four sibling-language cells of CU-236 (cabol/abas/karda/clog) — out of
  scope for this per-artifact review; their LIMITATIONS sections were read
  only where the ask directs unit-level reconciliation, and no posture
  divergence requires reconciliation here (all five languages render the same
  signer-membership policy at spending purpose; only each surface's own
  recorded deviations differ, which is the expected per-surface outcome).
- The user's 2026-09-30 license ruling itself and the W7 promotion decision —
  settled by the user per the ask; only the disclosure was judged.
- Whether pyscc's runtime enforces the annotated CancelRedeemer constructor on
  an unread redeemer — not determinable from the pinned tree (the LIMITATIONS
  uncertainty says the same); immaterial to this surface's verdict since the
  widening is recorded either way.
- The pre-edit state of the pascard header (see observation 1) — not
  reconstructable from git history.
- Compilation beyond `parse` (no compile route was asked for; no build was
  run, per instruction).

## Non-blocking observations (no rubric class violated)

1. VERIFICATION.md pascard § "controller r1 gate note" describes a
   comment-position edit: "the 12-key block was moved to the file top in
   canonical order and the comment terminator relocated to the prose end".
   The landed arrangement is prose (artifact:1-27) then keys (29-40) then the
   terminator (end of line 40) — which matches the accepted CU-032/CU-148
   precedent arrangement exactly, so the landed state is conformant; but the
   note's directional wording ("to the file top") does not literally describe
   keys at lines 29-40 unless read as "into the file's top comment block".
   `git log --follow` shows the artifact born in a single commit (0851e64b7),
   so the pre-edit state cannot be inspected; all verifiable outcomes of the
   note (canonical 12-key order, values, one leading block comment, clean
   parse) were independently confirmed. Recorded as wording ambiguity in a
   controller note, not a defect of the artifact.
2. W7 lane ids use the `w7-cu-NNNN-pascard` prefix where W1–W6 used
   `wave-cu-NNNN-pascard` (PAS-21(2) spells the W1 form). The deviation is
   uniform across all 14 W7 pascard artifacts (grep survey) and matches
   coverage.jsonl's own lane value for this unit, so it is the wave's
   convention as recorded in the ledger, not a per-artifact deviation. PAS-21
   notes lane ids must match coverage.jsonl — they do.

## Verdict rationale

Zero findings in classes 1–6. The artifact is a minimal, fully sanctioned
FC07-shell rendering whose single deviation pair (PaymentKeyHash datum
typing; unconstrained redeemer) is disclosed with correct citations and a
sound net-acceptance argument, whose provenance block is complete and
verified, and whose parse gate reproduces clean exactly as logged. ACCEPT.
