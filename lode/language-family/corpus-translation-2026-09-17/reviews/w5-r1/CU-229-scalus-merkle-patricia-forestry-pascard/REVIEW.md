# Senior review — CU-229-scalus-merkle-patricia-forestry × pascard (W5 round 1)

**Verdict: ACCEPT** (plain acceptance — route parses clean; a6_confirmed: true)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi
allowance was exhausted (CLAUDE.md). Date 2026-09-29. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Campaign plan T-21 (W5 review round 1).

Zero blocking findings in all six rubric classes. Three non-blocking precision observations
recorded at the end (two wording accuracies in the companion record, one lane-token note for
controller reconciliation). Per PAS-19's closing clause the fail-open posture was deferred to
senior review by the lane; **this review confirms the bare-accept documented-fail-open
posture** (reasoning in §1) — the pinned source is a function library that defines no
acceptance relation of its own, no guard it demands is expressible on this surface, and
inventing one would violate A7. This is the exact disposition ACCEPTED for the same situation
in W4 round 1 (CU-085-merkleized-validator × pascard, dossier
`reviews/w4-r1/CU-085-merkleized-validator-pascard/`).

---

## 0. Checksums

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.pascard`:
  `be0f79fe5f3fbb347c3f96dd2c0e40a46e0fd95021dc70f44f899c0b9dba8098` — matches the ask and
  the coverage-ledger row; verified myself with `shasum -a 256`.
- Corpus source of record
  `…/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/trie/MerklePatriciaForestry.scala`:
  sha256 `56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3` — matches the
  expected pin; verified myself with `shasum -a 256`; file read **in full** (309 lines).
- Companion checksums in `SHA256SUMS` (this directory).

Corpus row cross-check (read-only): `manifest/contracts.jsonl` carries `CC-0229` =
"Scalus Merkle Patricia Forestry", canonical use case "Merkle Patricia Forestry", Scalus /
Scala 3, "Resource type: Protocol / library example", "Script purpose: Mixed" (the corpus
taxonomy's label for a purpose-agnostic library — consistent with the artifact's
"purpose-agnostic, none declared", not in conflict with it). `units.jsonl` row CU-229
matches the header field-for-field: repo `scalus3/scalus`, commit
`ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`, path
`scalus-core/shared/…/trie/MerklePatriciaForestry.scala`, source_sha256 `56150c73…`,
license Apache-2.0, wave W5. The pinned tree's `LICENSE` is Apache License Version 2.0
(read, first lines).

## 1. Fidelity (class 1) — PASS

The pinned source is a compiled library object, not a validator: a one-field case-class
wrapper `MerklePatriciaForestry(root: ByteString)` (:13) plus a `@Compile object` (:15-16)
containing the `Blake2b256DigestSize = 32` constant (:20), the `Neighbor` record (:23-28) and
three-variant `ProofStep` enum (:33-36) both `derives FromData/ToData`, `type Proof =
List[ProofStep]` (:41), extension exports `isEmpty` (:48), `has` (:51-52),
`verifyMembership` (:55-59), `verifyNonMembership` (:62-66), `insert` (:71-78), `delete`
(:83-90), `update` (:94-104), constructors `empty` (:107) and `apply` with the 32-byte gate
(:111-113), and the private traversal family `including`/`doIncluding` (:116-148),
`doBranch` (:150-170), `doFork` (:172-192), `doCombined`/`doBranch2`/`doFork2` (:201-308)
returning the 64-byte `excl[32] || incl[32]` pair (:194-195 comment). **Every one of these
line citations in the artifact header was verified by me against the pinned file and is
exact** — including the micro-citations: blake2b_256 at :63/:72/:84/:116-117; require-with-
message at :56-59/:66/:77/:89/:100-103/:112; the equality gates `self.root == NullHash`
(:48), `including(...) == self.root` (:52/:57/:101), `exclRoot == self.root` (:66/:77),
`inclRoot == self.root` (:89); `branch != neighbor.nibble` (:182/:303);
`lengthOfByteString(root) == Blake2b256DigestSize` (:112); the `skip == BigInt(0)`
if/then/else arms (:223-235); the cursor arithmetic (:131-133, :144, :157, :179).

The out-of-path dependency claims also check out: I read `Merkling.scala` in the same pinned
tree — `NullHash` at :13 is exactly 64 hex zeros, the precomputed `NullHash2/4/8` literals
span :17-22, and `combine` (blake2b_256 of append) is :25-26. The pinned file itself contains
**no hash literals** (verified by my full read) — the root/key/value/proof operands are all
function parameters, exactly as the header states; the artifact instantiates none (A7 ✓).

Every policy-bearing family of the source is recorded as inexpressible with a correct rule
cite, and I verified each cited gap against the style guide (`sections/pascard.md`):

| Source element | Gap cite | Verified against |
|---|---|---|
| ByteString everywhere (root, key, value, prefixes, neighbors) + append/slice/cons/index/lengthOfByteString | PAS-15(10) | sections/pascard.md:364 — evidenced field types are `PaymentKeyHash` and `Integer` only; no byte builtin appears in either register |
| blake2b_256 at :63/:72/:84/:116-117 | PAS-13 | sections/pascard.md:324 — "other hash families (`sha3_256`, `blake2b…` — none evidenced)". I additionally ran the corpus-wide test: zero `require`+blake co-occurrences across all `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard` (blake appears in 10+ artifacts, header prose only) — the header's prose-only claim is true |
| recursion / List.Nil-Cons destructuring over the proof | PAS-15(7)/(6) | sections/pascard.md:361 — function/procedure/return/recursion; loops and collection iteration |
| ProofStep constructor payloads, Neighbor record | PAS-15(3) | sections/pascard.md:359 — `data record`/`data variant` with constructor payloads barred |
| `if skip == BigInt(0) then … else` (:223-235) | PAS-15(5) | sections/pascard.md:360 |
| cursor math (`cursor + 1 + skip`, `nextCursor - 1`) and all ==/!= gates | PAS-15(11) | sections/pascard.md:365 — only comparison `>=` evidenced (FC03:6) |
| `require(cond, "message")` message strings | PAS-07 + PAS-15(4) | sections/pascard.md:197-202 — `reject` in no fixture/example; a failed require aborts. CU-227 (W3 r1 ACCEPT) verified as the error-string-drop precedent (its header :37 records the drop) |
| `Proof = List[ProofStep]` | PAS-15(9) | sections/pascard.md:363 — `list of T max N` barred |

No silent simplification: nothing was simplified — total inexpressibility is declared, and
the posture is PAS-19(c) documented fail-open with the mandatory net-relation sentence in
**both** the header ("neither stronger nor weaker against the module itself, and strictly
weaker (accepts a strict superset) against any validator built on these helpers", artifact
:90-96) and LIMITATIONS (:28). That relation is correct: a function library defines no
on-chain endpoint, so a skeleton accepts nothing the module's own code would reject, while
trivially accepting everything any forestry-backed validator would gate.

Purpose/subject (A9, PAS-20): the source declares no validator, datum, or redeemer —
verified by my full read (only case class + library object; no `validator`/purpose
construct). The header's PAS-20 subject choice (clauseless skeleton, no purpose clause) and
the dropped PAS-21(3) alternative (root→datum, key/value/proof→redeemer) are both disclosed
with reasoning I checked: relocation is pointless here because every leg is below the
expressive subset regardless of operand placement, and the root cannot even be typed
(PAS-15(10)) — any Integer-typed stand-in would fabricate (A7). No purpose was swapped.
PAS-18 correctly found inapplicable: the `derives FromData/ToData` types are library
function-parameter wire types, not a redeemer of this artifact, which declares none.

The header's cross-references to sibling dispositions are accurate where testable:
CU-084 and CU-086 pascard artifacts both carry `purpose: spending` (grepped, both accepted)
and CU-086's pinned source does name spending validators
(`lib/aiken-design-patterns/parameter-validation.ak:5` "instances of a specific spending…",
:183+ `validator_function` legs — read). CU-085 (W4 r1 ACCEPT, accepted) is the genuinely
accepted precedent of this exact disposition — its artifact ends in the identical
`program …; params Context / begin / accept / end.` skeleton with the same
`purpose: none (library module…)` field and the same net-relation paragraph (read in full,
89 lines).

## 2. Surface legality (class 2) — PASS

The artifact uses exactly six forms, all route-register canonical:

1. `(** … *)` leading block comment — PAS-02 (sections/pascard.md:62-77), form set by
   FC05/FC06; confirmed at `examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:1-5`.
2. `program ScalusMerklePatriciaForestry;` — PAS-01/PAS-14.
3. `params Context` (no semicolon, no era clause, no purpose clause) — PAS-17(1) clauseless
   route register.
4. `begin` / `accept` / `end.` — byte-identical to
   `examples/family/contracts/FC00-always-accept/pascard/port.pascard` (read: exactly
   `program FamilyAlwaysAccept; params Context begin accept end.`).

No invented syntax, no cross-language leakage, no `uses`/era/purpose hybridization (the
PAS-17 systematic failure mode), no pseudo-imports, no embedded UPLC (A7). Nothing from the
locked register (`uses PlutusV3`, typed `params ctx:`, `var`/`as` downcasts) is used, so the
Phase 8 authority is not needed for sanction here — grep of
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
returns no clauseless-shell content; sanction rests on the style guide's two evidence
registers, which is the authority the guide itself names. Per the ask's legality test I
judged A3 by sanction, not route acceptance — and the route accepts anyway (§6).

## 3. Idiomaticity (class 3) — PASS

It reads exactly like the canonical FC00 always-accept plus the campaign header convention
FC06 sets — the strongest available idiomatic rendering of "no policy is expressible". The
program name is the unit slug in PascalCase (PAS-14). The 117-line header matches the
accepted CU-85-convention for inexpressible-library rows (per-leg disclosure with line
cites; CU-085's accepted header is the same shape at 89 lines). No non-idiomatic-but-legal
constructs to rewrite. One convention divergence is recorded under observations (lane token,
§Observations-3) — disclosed, hence not a finding per the ask's law.

## 4. Honesty (class 4) — PASS (two non-blocking accuracy observations)

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md and the artifact
header against reality; credited none of them as proof (plan §9). Results:

- VERIFICATION.md pascard block (exit 0, parsed-clean, first diagnostic
  `name: ScalusMerklePatriciaForestry`) — **reproduced by me**, see §6. Genuine.
- Both sha256 pins — verified by me, §0.
- All ~40 source line-citations in the header — verified exact, §1.
- Merkling.scala :13/:17-22/:25-26 claims — verified exact, §1.
- "blake appears in prior-wave pascard artifacts only in header prose, never in a require" —
  verified by corpus-wide grep, §1.
- CU-084/CU-086/CU-085/CU-227 precedent claims — verified, §1.
- "no hash literals in the pinned file" — verified, §1.
- LIMITATIONS pascard gap table — every PAS-nn cite checked against the style guide, §1.
- The lane's own disclosures (parse gate NOT run by the lane; Merkling.scala not
  hash-verified; base-commit and lane id taken from coverage rows, controller to confirm)
  are honest and accurate.

One inaccuracy found and two loose wordings — all non-blocking, none meeting the rubric's
REJECT triggers (overstated fidelity of *this* artifact / missing limitation / fake
verification data): see Observations 1-2 below.

## 5. License / provenance (class 5) — PASS

The artifact header carries all twelve A1 fields, single-line, in order: `unit-id`,
`corpus-row: CC-0229`, `source-repo: scalus3/scalus`, `source-commit: ea3f939b…`,
`source-path: scalus-core/…/MerklePatriciaForestry.scala`, `source-sha256: 56150c73…`,
`license: Apache-2.0`, `purpose: none (…)`, `base-commit: 2c2700dc…`, `date: 2026-09-29`,
`lane: wave-cu-0229-pascard`, `reviewer: queued (…)`. Every value matches the ask, the
units.jsonl row, and (for the pin) my own hash runs. Apache-2.0 is permissive and matches
the pinned tree's LICENSE — no GPL/AGPL hygiene issue (A8). The `reviewer:` field correctly
reads `queued`: this is the artifact's first review round (coverage row
`review: "queued (W5 round 1)"`; no review-log entry exists for CU-229), so
queued-plus-reviewer-id would have been wrong. SOURCE.md independently carries row id, repo,
pin, path, sha, license, base commit, date for the pascard artifact and correctly reports
the header purpose.

## 6. Parse evidence (class 6) — PASS

Reproduced the ask's exact gate from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.pascard
name: ScalusMerklePatriciaForestry
params: [Context]
body: [accept]
$ echo $?
0
```

Exit 0, parsed-clean, first diagnostic line `name: ScalusMerklePatriciaForestry` — exactly
what VERIFICATION.md records (command, exit 0, mechanical state parsed-clean, diagnostic).
The binary existed and ran; no build was needed or attempted (per the ask's hard law).

## A6 determination

**a6_confirmed: true.** (a) Every form the artifact uses is authority-sanctioned: the
FC00-exact clauseless shell (PAS-17(1)), the FC06-form `(** *)` header (PAS-02), PascalCase
program name (PAS-14) — all route-register canonical per the style guide's two evidence
registers; no locked-register or invented form is present. (b) There is no parse failure to
reproduce — the artifact is route-register and parses clean, which the style guide's
parse-gate note says is expected; the clean parse **was** reproduced and logged by me (§6)
and by VERIFICATION.md. Since the route accepts (exit 0), this is a plain ACCEPT, not
accepted-pending-route.

---

## Observations (non-blocking; no revise round required)

1. **LIMITATIONS.md:31 says "same shell as accepted CU-228" — CU-228 is not accepted.**
   Evidence: `coverage.jsonl` row for CU-228 pascard reads `"review": "queued (W5 round 1)"`,
   `"state": "authored-pending-review"`; `review-log.jsonl` (665 entries) contains zero
   CU-228 or CU-229 entries. The shell-identity part is true (CU-228 pascard tail read:
   `program ScalusMerkleTree; params Context begin accept end.`, same PAS-17(1) skeleton),
   and the substantive claim (shell 1 is sanctioned and parses) is independently verified,
   so nothing material rests on the wrong word — but the controller should correct
   "accepted" to "sibling"/"concurrent" at reconciliation. Not a class-4 REJECT trigger: it
   is not an overstated fidelity claim about this artifact, not a missing limitation, and
   not fake verification data; it sits inside the paragraph the lane itself flagged for
   controller confirmation.
2. **The header's "CU-228/CU-085 same-repo disposition/precedent" compound (artifact :33,
   :87-88) is loose**: CU-228 is same-repo (scalus3/scalus), CU-085 is
   Anastasia-Labs/aiken-design-patterns — a different repo, cited validly as the *accepted*
   precedent of the disposition. The disposition claim itself is true for both. Cosmetic;
   no action required beyond reconciliation awareness.
3. **Lane token `wave-cu-0229-pascard` diverges from the W1-W4 accepted convention
   `wN-cu-NNNN-pascard`** (CU-085 `w4-cu-0085-pascard`, CU-086 `w1-cu-0086-pascard`, CU-227
   `w3-cu-0227-pascard` — all verified in coverage.jsonl). It follows PAS-21(2)'s literal
   `wave-<unit-slug>-pascard` spelling, matches the coverage.jsonl lane field for this row,
   and the divergence is disclosed in LIMITATIONS.md:31 with a controller-confirm request
   (the karda/cardalog siblings used `w5-cu-0229-*`, so the unit mixes tokens). Deviation
   from accepted precedent WITH recorded justification — per the ask, not an idiomaticity
   finding; flagged for controller normalization at integration.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `be0f79fe…` (matches ask + coverage row).
2. `shasum -a 256` on the pinned Scala source → `56150c73…` (matches pin + units row).
3. Full read of the pinned `MerklePatriciaForestry.scala` (309 lines) + verification of
   every header line-citation listed in §1.
4. Full read of `Merkling.scala` (dependency) — :13/:15-16/:17-22/:25-26 claims verified.
5. `_build/install/default/bin/pascard parse <artifact>` → exit 0,
   `name: ScalusMerklePatriciaForestry` (§6; the ask's named check, at the named scale).
6. Read `sections/pascard.md` in full; verified every PAS-01/02/07/13/14/15(3)(4)(5)(6)(7)(9)(10)(11)/17(1)/18/19/20/21 cite in header and LIMITATIONS.
7. Read the locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (locked
   register — unused by this artifact) and the canonical `FC00-always-accept` (byte-exact
   shell match) and `FC06-htlc-hashlock` header form.
8. Coverage-ledger greps (CU-084/085/086/227/228/229) + read of CU-085's accepted pascard
   artifact (precedent) and CU-228's pascard tail (shell identity).
9. Corpus-wide grep over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard` for
   blake-in-require: zero occurrences; blake present in header prose of 10+ artifacts.
10. `manifest/contracts.jsonl` CC-0229 row and `units.jsonl` CU-229 row cross-check; Apache-2.0
    LICENSE head verified in the pinned tree.
11. CU-086 pinned source (`parameter-validation.ak`) grepped — names spending validators,
    confirming the header's CU-084/CU-086 purpose claim.
12. `W5-selection.md` exists and references CU-229 (3 hits).
13. Phase 8 authority file confirmed present; grepped for clauseless/always-accept content
    (none — not needed for route-register forms, §2).
14. `review-log.jsonl` grepped for CU-228/CU-229 entries: none (first-round confirmation).

## What I did NOT check

- The sibling artifacts of the unit (cabol/abas/karda/clog) beyond the ledger rows and the
  two tails read for shell identity — this is a per-artifact review; cross-language subject
  reconciliation (PAS-20's "controller reconciles per unit", incl. the adabasic
  `purpose: spending` divergence) is the controller's, not this verdict's, scope.
- Merkling.scala's own sha256 (not the pinned source of record; the LIMITATIONS itself
  discloses it was not hash-verified; I read it read-only for prose-claim verification).
- The Fused variant mentioned in the units.jsonl selection reason — not the pinned source of
  this row.
- No dune/make builds (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard`
  existed and ran, so no stale-executable finding arises.
- The locked fixture's own route rejection was not re-run (not required: the artifact uses
  no locked-register form and parses clean).
- The translator's self-report — not requested, not reconstructed (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md claims were audited against reality and credited as none of them
  as proof.
