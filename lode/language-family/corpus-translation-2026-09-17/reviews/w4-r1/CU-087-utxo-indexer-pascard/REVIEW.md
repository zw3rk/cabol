# Senior review — W4 round 1 — CU-087-utxo-indexer × pascard

**Verdict: ACCEPT** (parsed-clean; a6_confirmed = true; no revise round needed)

- unit-id: CU-087-utxo-indexer
- language: pascard
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.pascard`
- reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-28; W4 review round 1 (campaign plan T-21); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)
- bias control: no translator self-report seen or requested; SOURCE.md/LIMITATIONS.md were
  audited claim-by-claim against the artifact, the corpus source and the style authorities,
  and none of their claims was credited as proof.

## What the artifact is

`CU-087-utxo-indexer.pascard:73-79` is a PAS-17 shell-4 minimal spending program
(`program UtxoIndexer; / plutus v3 / purpose spending / params Context / begin / accept / end.`)
under a 71-line provenance header that narrates the source's two helper functions and records
why every policy leg is below the locked surface. The corpus source
(`multi-utxo-indexer.ak`, read in full, 133 lines) is a library module of two higher-order
spending-validation helpers — no validator, no datum, no redeemer, no literals except the
fold seeds `-1, -1, 0` and abort message strings.

## Six scored classes

### 1. Fidelity — PASS

Every policy-bearing element of the source is accounted for in the artifact's records; nothing
is silently simplified; the purpose is not swapped.

- Helper 1 legs, all with accurate line citations checked against the source:
  `Script(spending_script_hash)` credential construction (:25) and
  `payment_credential ==` equality (:34) — no credential read/equality form exists in either
  register (verified by inventorying every `Context.*` accessor across the 12 FC examples +
  locked fixture: only SignedBy/Signatories, Validity.StartsAfter/StartsAtOrAfter,
  ValuePaidToAtLeast, AuthoritySpent, MintsExactlyOne, Redeemer.Sha256/Message, Datum, and the
  locked fixture's ScriptInfo/Datum `as`-casts — nothing reaches tx inputs, outputs or
  redeemers); the `foldl4` walk (:26-53) — PAS-15(6) loops/collection iteration, correct;
  the `i == in1 && in1 > in0 && out1 > out0` guard (:38) — PAS-15(11) evidences only `>=`,
  correct; `expect Some(out_utxo) = outputs |> list.at(out1)` (:39) — PAS-15(8), correct;
  `validation_logic` callback (:23,:40) — PAS-15(7), correct; aborts (:36,:43,:46) and the
  leftover check (:54) — dropped with PAS-15(4) no-reject-channel disclosure, correct.
- Helper 2 legs, likewise: `Spend(_)` filter (:87), coercer callback (:75-76,:88-90),
  stake-credential equality (:80,:91), walk (:101-129), "Too many indices" (:109), ascending
  (:112), `expect Some` lookups (:113-114), credential expect (:115-116), callback (:117),
  leftover (:130). All in header (`CU-087-utxo-indexer.pascard:13-22`) and LIMITATIONS
  (`LIMITATIONS.md:23-32`) with line refs I verified one by one.
- Parameters `indices: Pairs<Int,Int>` / generic `a` — PAS-15(9)+PAS-04 generics gap, correct.
- PAS-21(3) datum relocation correctly declined: the source declares no datum/redeemer, so
  relocating would fabricate (A7); no hash/signer/deadline/amount literal exists in the source
  and none is fabricated in the artifact — verified by reading the source in full.
- Purpose: the source declares no validator; `purpose: spending` follows the helpers' own
  documented role ("performing spending validation", Spend-redeemer traversal) and is disclosed
  as a row-subject choice in header + LIMITATIONS per PAS-20, consistent with the accepted
  same-repo precedents CU-084 and CU-086 (both `purpose: spending`, same reasoning). The
  withdraw-0 staking script of helper 2 is recorded as a coupling element, not swapped into a
  rewarding purpose (PAS-15(13) unexercised anyway).
- Net-acceptance relation stated per PAS-19: bare accept fails OPEN, strictly weaker (strict
  superset) vs any consumer spending validator, no relation vs the module itself
  (`CU-087-utxo-indexer.pascard:52-58`, `LIMITATIONS.md:31`). This matches the CU-084
  accepted-precedent posture for the same class of source; no stronger rung is spellable
  (no evidence accessor exists to guard with, and no reject form exists).

### 2. Surface legality — PASS

The shell is PAS-17 shell 4 verbatim: `program N; / plutus v3 / purpose spending /
params Context / begin … accept end.` — the style guide's own DO citation for that shell is
CU-084 `.pascard:48-54` (accepted pilot), and I diffed CU-087's shell against CU-086:51-57
(W1, accepted wave): identical clause order byte-for-byte modulo the derived program name
(`diff` output: only `program ParameterValidation;` vs `program UtxoIndexer;`). `plutus v3`
is carried by the locked fixture (:3) and FC07; `purpose spending` by FC07:3; `params
Context` by FC00-FC03; bare final `accept` by PAS-07. No invented syntax, no cross-language
leakage, no `uses` clause (the locked fixture's route-rejection trigger), no v3-pragma +
mint-forms composition issue (this is a spending artifact with no FC04 forms). Phase 8
authority (`PHASE8-DESIGN-ACTIONS.html:651` "the locked PasCard fixture is normative") —
no conflict: the artifact uses no casts, no policy DSL, nothing that touches the locked ABI.

### 3. Idiomaticity — PASS

Reads exactly like the canonical minimal register and the accepted campaign precedents:
PAS-14 naming (PascalCase `UtxoIndexer` from the unit slug, matching CU-084's
`TransactionLevelMinting` / CU-086's `ParameterValidation`), PAS-02 `(** … *)` header carrying
all A1 fields with the datum-ABI point covered by "the source declares no datum record and no
redeemer enum" (`CU-087-utxo-indexer.pascard:46-49`), lowercase keywords, one program per
file. No deviation from accepted precedent without justification — where W4 siblings CU-085/
CU-088 (purpose-agnostic libraries) took the clauseless shell with a dual-purpose header,
CU-087's source is spending-only helpers, and shell 4 + `purpose spending` is precisely the
CU-084/CU-086 recorded disposition for that subject.

### 4. Honesty — PASS (one minor editorial note, non-blocking, F-1 below)

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that falls in this
lane's scope was audited and held: provenance hashes (re-verified independently), shell
byte-identity vs CU-086:51-57 (re-verified by diff), every source line citation (re-verified),
every PAS-15 capability citation (re-verified against the style guide's grep-verified gap
list and my own accessor inventory), the parse row (reproduced exactly), and the expressible-
subset claim (no leg was spellable that was skipped). The LIMITATIONS explicitly claims no
semantic equivalence and defers posture to this review per PAS-19 — nothing overstated.

### 5. License/provenance — PASS

Header block complete (`CU-087-utxo-indexer.pascard:60-71`): unit-id, corpus-row CC-0087,
repo `Anastasia-Labs/aiken-design-patterns`, pin `dab059406035ed30a9464211822b1e5520d21cfc`,
path `lib/aiken-design-patterns/multi-utxo-indexer.ak`, source-sha256
`1ff97c8c…` (re-verified against the pinned file), license MIT (no GPL/AGPL issue),
purpose, base-commit `2c2700dcc…`, date 2026-09-28, lane `w4-cu-0087-pascard` — matching the
uniform W4 convention (all 18 W4 pascard artifacts grep-verified `w4-cu-XXXX-pascard`,
continuing the accepted W1 `w1-cu-0086-pascard` shape). `reviewer: queued` is correct for a
round-1 artifact never through an earlier review round.

### 6. Parse evidence — PASS

VERIFICATION.md (`VERIFICATION.md:16-21`) records command, exit 0, mechanical state
parsed-clean, first diagnostic `name: UtxoIndexer`. I reproduced the gate myself with the
exact command the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.pascard
name: UtxoIndexer
params: [Context]
body: [accept]
exit: 0
```

Exit 0 and first diagnostic line match VERIFICATION.md exactly. A6: every form the artifact
uses is authority-sanctioned (class 2 above) and the gate result is reproduced and logged —
a6_confirmed = true. Since the artifact parses clean, it records as accepted (not merely
accepted-pending-route).

## Findings

- **F-1 (minor, editorial, non-blocking — no verdict change):** `LIMITATIONS.md:32` (pascard
  section) says "All five source abort messages dropped". The source has **six** `fail` sites —
  `grep -n 'fail @'` on `multi-utxo-indexer.ak` returns :36, :43, :46, :109, :120, :124 —
  (four distinct message strings). The substance of the claim is true and complete: every
  abort channel is disclosed as dropped (header :12-13,:21-22 cite :36,:54,:109,:130, and the
  per-leg LIMITATIONS entries cover both helpers' walks), so no abort escapes recording; only
  the tally is off. This is not an overstated fidelity claim (nothing is claimed present that
  is absent), not a missing limitation, and not fake verification data, so it does not meet
  the rubric's class-4 fault types; recorded here so the controller may fix the count if it
  touches the file for other reasons.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `00ce5c64184bff24acb1880c6d80cf2ba7f3561e55ca863b50bdafaf543be0bb` (matches the ask).
2. `shasum -a 256` on the pinned corpus source → `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420` (matches the row).
3. Read the corpus source in full (133 lines).
4. Read the artifact in full (79 lines) and all three companions.
5. Parse gate (class 6): exact command and output above — exit 0, `name: UtxoIndexer`.
6. `diff` of the artifact shell vs `CU-086-parameter-validation.pascard:51-57` — clause order byte-identical modulo program name; CU-084:48-54 read and compared.
7. `grep -n 'fail @'` on the source — six sites (F-1).
8. Inventory of every `Context.*` accessor across `examples/family/contracts/*/pascard/*.pascard` + `test/family/locked_fc01/family_vesting_claim.pascard` — no inputs/outputs/redeemers accessor exists.
9. Style-authority reads: `sections/pascard.md` (all PAS-15 items cited by the artifact verified against it), locked fixture, FC00 + FC07 files; FC01-FC06 forms cross-checked via the accessor inventory.
10. Phase 8 authority grep for PasCard sections (`PHASE8-DESIGN-ACTIONS.html`) — locked fixture normative; no conflict.
11. Wave-convention grep: all 18 W4 pascard artifacts carry `lane: w4-cu-XXXX-pascard`.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/abas/karda/clog) and their LIMITATIONS /
  VERIFICATION rows — out of scope for this per-artifact pascard review; their parse claims
  were not reproduced.
- The campaign ledgers (`units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`,
  `campaign.lock.json`, `catalogue-map.jsonl`) — not read; the ask itself names CU-084 and the
  W1-W3 waves as accepted precedent context, which is what this review relied on.
- Whether the aiken_scott_utils `foldl4` accumulator timing shifts the position leg (flagged
  in the karda section of LIMITATIONS) — immaterial to the pascard artifact, whose walk is
  wholly and symmetrically dropped.
- Corpus code was never executed; `dune build` / `make` were never run (barred; the pascard
  binary was present and current enough to run the gate).
- No claim in this review rests on the translator's self-report: every credited fact was
  re-derived from the artifact, the source, the style authorities, or a command I ran.
