# REVIEW — CU-046-sundaeswap-yield-farming-v2-freezer x pascard (W7 r1)

- **Verdict: ACCEPT** (a6_confirmed = true; route accepts — parsed-clean, no pending-route posture needed)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md),
  after the Kimi allowance was exhausted. Date of review: 2026-09-30 (session date 2026-10-02).
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (plan T-21).
- **Reviewer is not the author lane** (`w7-cu-0046-pascard`); translator self-report neither requested
  nor reconstructed (plan §9 bias control).

## 1. Artifact and provenance under review

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.pascard`
- My digest: `85e9a8a0423577f9480e27f61c81c2dac2e0e37a96e2fd5cdf4fde88507d2043` — equals the ask's
  expected sha256 and the coverage row's post-controller-fix `artifact_sha256`.
- Source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/SundaeSwap-finance/sundae-yield-v2/2c17e3005eab/contracts/freezer/validators/freezer.ak`
  — read IN FULL (69 lines); my digest `572b7c3745ec6985740aca9e10334f2c9a033a2fb9f2f55806737a2d955be56d`
  equals the ask's expected value, the artifact header, SOURCE.md, and `units.jsonl` (CU-046 row).

## 2. Controller gate-fix audit (disclosed comment-position header fix)

The ask disclosed that the controller moved the lane's 12-key provenance block from after the prose
banner to the file top and relocated the comment terminator. I audited the FINAL bytes on disk:

- Keys sit at `.pascard:2-13` in canonical token order (`unit-id, corpus-row, source-repo,
  source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer`) —
  byte-form identical to the accepted W6 sibling `CU-233-julc-java-examples.pascard:1-14`
  (key block at top, same order). The pilot-era position (key block after prose,
  `CU-032…pascard:30-41`) is superseded by this W7 convention.
- Every key value verified against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (CU-046 row)
  and my own checks: repo/commit/path/sha256/license/purpose/base/date/lane all match;
  `reviewer: queued` is correct for a first review round (ask's class-5 rule; PAS-21(1)).
- The leading `(** … *)` comment is lexically well-formed, terminator `*)` at line 80 after the
  prose; the parse gate exits 0 (below), so the edit introduced no comment break.
- No finding introduced or masked by the edit: the program body (`.pascard:83-92`) is untouched by a
  comment-position change and I judged its forms independently (§4); the prose has no duplicated or
  orphaned keys and reads coherently with the key block on top. The fix preserves the lane's
  expressed records — the coverage row's `controller_fix` text matches what the bytes show.

## 3. Parse evidence (class 6) — reproduced

Command (exactly as the ask names it), run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.pascard
```

Output:

```
name: SundaeswapYieldFarmingV2Freezer
params: [Context]
body: [require; accept]
EXIT=0
```

- Exit 0; first diagnostic line `name: SundaeswapYieldFarmingV2Freezer` — exactly what VERIFICATION.md
  records (mechanical state parsed-clean, controller re-gate 2026-09-30) and what the coverage row
  records (`parse_exit: 0`, `parse_state: parsed-clean`, `gate_verdict: OK`,
  `diagnostic: name: SundaeswapYieldFarmingV2Freezer`).
- No parse failure exists to log; A6's failure clause is vacuous. The binary was present and not
  stale (no missing-executable finding). I did not build anything (ask forbids dune/make).

**A6 determination:** every form the artifact uses is authority-sanctioned (§4) AND the parse result
is reproduced and logged (this section) → **a6_confirmed = true**. Because the route accepts, the
artifact is recordable as accepted outright (the ask's accepted-pending-route posture applies only
when the route rejects).

## 4. Surface legality (class 2) and idiomaticity (class 3)

The artifact is PAS-17 **shell 2** (params-before-purpose, no era clause), as its header states
(`.pascard:16-19`), with accepted precedents CU-019/029/041/112 (style guide PAS-17(2) list) and —
verified by me byte-shape — CU-157 and CU-144. Form-by-form against the authorities:

| Form (artifact line) | Sanction |
|---|---|
| `program SundaeswapYieldFarmingV2Freezer;` (:83) | PAS-01/PAS-14 — PascalCase from unit slug, as CU-157/CU-233 |
| `params Context` (:84) | FC00 `port.pascard:2`, FC01-claim:2 |
| `purpose spending` (:85) | PAS-03 (FC07:3); PAS-17(2) position after params |
| `type StakeDatum record / owner: PaymentKeyHash; / end;` (:86-88) | PAS-04 — byte-shape of FC01-claim:3-6 |
| `require Context.Tx.SignedBy(Datum.owner);` (:90) | PAS-08 route register — FC01-claim:8, CU-157 body |
| bare `accept`, `end.` (:91-92) | PAS-07 — no semicolon on accept |

- No era clause, no `uses`, no `reject(`, no `if/then`, no loops, no arithmetic/boolean infix, no
  invented identifiers or modules, no cross-language leakage (checked the full 92-line file).
- The `(** … *)` leading header is the PAS-02 sanctioned comment form carrying the A1 field block.
- Idiomaticity: the body is exactly the canonical FC01-claim idiom minus the deadline leg the source
  does not have, and exactly the CU-157 yield-farming sibling shape the header cites (datum record +
  signature guard, no redeemer dispatch). Naming per PAS-14. The FC03 const-set threshold temptation
  is correctly resisted (A7/PAS-21(3), the CU-144 reasoning) — the owner stays datum-supplied, so the
  datum-field signer form (PAS-08) is the faithful choice, unlike CU-144's zero-const placeholder
  whose signer was a script parameter.
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) grepped for pascard surface decisions — nothing
  contradicting shell-2 route-register forms.

## 5. Fidelity (class 1)

Source policy (read in full): the whole validator is
`multisig.satisfied(datum.owner, ctx.transaction.extra_signatories, ctx.transaction.validity_range)`
(freezer.ak:27-31) over `StakeDatum {owner: MultisigScript, data: Data}` (freezer.ak:9-12); redeemer
`_r: Void` unused (freezer.ak:24); one validator only (freezer.ak:21-33); no literals, no own
validity fence; purpose pinned by the Spend test scaffold (freezer.ak:66).

- **Signature leaf translation.** `require Context.Tx.SignedBy(Datum.owner)` is exactly the leaf's
  membership semantics, verified three ways: (a) corpus aicone copy
  `repositories/SundaeSwap-finance/aicone/753436d6caea/lib/sundae/multisig.ak:28` —
  `Signature { key_hash } -> list.has(signatories, key_hash)`; (b) the source's own commented test
  (freezer.ak:57,63,67): `extra_signatories: ["X"]` + `owner: multisig.Signature("X")` → accept; (c)
  the freezer's compiled blueprint `contracts/freezer/plutus.json` — MultisigScript constructors
  index 0-5 = Signature(key_hash)/AllOf/AnyOf/AtLeast/Before/After, no Script-withdrawal arm,
  confirming the header's "no withdrawal leg" reading of the 3-arg call.
- **Coarsening recorded, not silent.** MultisigScript → PaymentKeyHash (the tree's Signature leaf)
  with composite/fenced classes rejecting at the typed datum binding: LIMITATIONS.md pascard ¶1-3,
  with correct PAS-15(3)/(6)/(7)/(10) cites and the CU-145/CU-157 precedent (CU-145's
  "same nominal coarsening" wording verified at `CU-145…pascard:24-26`).
- **`data: Data` drop recorded** (LIMITATIONS pascard ¶5, freezer.ak:14 NOTE "Unused" verified); the
  CU-032/CU-107 consumed-subset convention is real (CU-107 pascard LIMITATIONS datum-narrowing
  entries; CU-032/CU-157 "record keeps only owner").
- **Delegation drop recorded** (freezer.ak:15-19 — verified declared-but-unused).
- **Redeemer unconstrained recorded** (CU-144 precedent verified).
- **Test scaffold not translated** — non-policy (its live body returns True, freezer.ak:68).
- **No fabrication:** no key hash, deadline, or amount literal appears anywhere in the artifact body;
  the source pins none. Purpose spending preserved (A9).
- **Net acceptance relation stated** per PAS-19 (LIMITATIONS pascard ¶9): equal on the Signature-leaf
  datum class, strictly stronger on composite/fenced classes — the accepted CU-157 surface-domain
  framing ("for every datum this surface can carry… semantics coincide"), not an overstatement.

## 6. Honesty (class 4) — audit of every testable claim

All artifact-header citations verified against the source I read: freezer.ak:21-33 (validator),
:27-31 (call), :7 (import), :9-12 (datum), :14 (NOTE), :15-19 (Delegation), :24 (Void redeemer),
:35-69 (test scaffold), :66 (Spend) — all correct. `types/multisig.go:12-19` — verified: exactly the
six variants Signature/AllOf/AnyOf/AtLeast/Before/After, no withdrawal leg. Aicone
`multisig.ak:21-63, :52-59` — verified: satisfied fn spans 21-63; After arm 52-59 with closed
`time <= lo`, open `time < lo`, non-finite False, matching the header's parenthetical. VERIFICATION.md
gate data reproduced exactly (§3). SOURCE.md fields match units.jsonl.

One inaccuracy found (non-blocking, recorded as finding 1): LIMITATIONS.md pascard
lane-uncertainties paragraph says "The pinned sundae-yield-v2 snapshot carries no lib/ or aiken.lock
locally" — **`contracts/freezer/aiken.lock` exists** (I read it: it pins
`SundaeSwap-finance/aicone` version `main`, no rev). The sentence's conclusion — the exact pinned
multisig source is unreadable, so semantics are triangulated — remains independently true (the lock
pins a *floating branch with no revision*, and no sundae/multisig source is vendored anywhere in the
corpus snapshot; my `find` located multisig.ak only under the separate aicone repo and
extracted-contracts/GH-0147). The artifact header itself makes no "no aiken.lock" claim; its
citations are accurate. This is not an overstated fidelity claim, a missing limitation, or fake
verification data — if anything the lock file's floating `main` pin *strengthens* the lane's
epistemic-fallback disclosure. It is a wording slip in a controller-assembled doc (which a pascard
revise lane could not even fix); disposition: controller-side wording correction, not a revise round.

Observations (not findings): (i) the pascard section omits the Constr-tag nominal-decode nuance that
the cardalog sibling section of the same unit carries ("a source Signature-leaf datum is a tagged
Constr … stand-in semantics pending resolvable schema products"); pascard follows the accepted CU-157
framing instead, so there is no precedent deviation — an optional unit-level harmonization item per
the ask's reconciliation rule. (ii) The `reviewer:` value carries a parenthetical after `queued`
(`.pascard:13`); it reads as queued, self-fills no reviewer id, and matches sibling CU-236's form.

## 7. License/provenance (class 5)

- All 12 header keys present, values equal to `units.jsonl` of record and my own digests; canonical
  order (§2). Lane id `w7-cu-0046-pascard` matches the coverage row.
- License: row of record is `unknown` (units.jsonl); recorded verbatim in the header with the W7
  user-ruling promotion disclosed (`.pascard:78-80`), judged as disclosure per the ask. (The
  snapshot's compiled blueprint preamble does carry Apache-2.0 — I checked — which the unit's cabol
  section already records; the row value stands and was never upgraded, which is the compliant
  behavior.)
- `reviewer: queued` — correct for a first-round artifact (ask's rule; PAS-21(1)).

## 8. Checks run (all executed in this session)

1. `shasum -a 256` on artifact and source — both match (§1).
2. `_build/install/default/bin/pascard parse <artifact>` from the repo root — exit 0,
   `name: SundaeswapYieldFarmingV2Freezer` (§3).
3. Full read of `freezer.ak` (69 lines) + verification of every header line-cite.
4. Read `types/multisig.go:1-60` (variant set).
5. Read aicone `lib/sundae/multisig.ak` in full (satisfied semantics, time arms).
6. Read `contracts/freezer/aiken.lock` (floating `main`, no rev).
7. Parsed `contracts/freezer/plutus.json` (validator `freezer.stake`; MultisigScript constructors
   0-5; Apache-2.0 preamble).
8. Read the rubric, `sections/pascard.md`, locked fixture `family_vesting_claim.pascard`,
   FC00/FC01/FC07 canonical examples; grepped Phase 8 authority for pascard.
9. Read precedents CU-032, CU-144, CU-145 (grep), CU-157 (full header+body), CU-233 (header form).
10. Read `units.jsonl` CU-046 row and the `coverage.jsonl` pascard row (incl. `controller_fix`).

## 9. What I did NOT check

- The route's compiled/backend semantics of `SignedBy` and of typed datum binding decode (no product
  semantics resolve at this base; the campaign judges these claims at surface-evidence level, and the
  artifact's forward-looking decode claims match the accepted CU-157/CU-107 framing — I judged them
  as consistent precedent, not as executed behavior).
- The cabol/adabasic/karda/cardalog artifacts of this unit (other cells' reviews); their LIMITATIONS
  sections were read only where they bear on shared provenance (the aiken.lock/blueprint/license
  claims — both spot-checks I ran held).
- The exact pinned `sundae/multisig` source — it is not vendored in the corpus (confirmed by find);
  its semantics are only triangulable, as the unit docs disclose.
- No dune build / make (forbidden by the ask); no corpus code executed (read-only).
- The translator self-report (bias control — not requested, not reconstructed).

## 10. Verdict

ACCEPT. Zero blocking findings in all six classes; a6_confirmed = true with the route accepting
(parsed-clean), so the artifact may be recorded accepted. One non-blocking wording correction is
referred to the controller for LIMITATIONS.md (finding 1).
