# REVIEW — CU-058-adasouls-cardano-evm-bridge × pascard (W7 round 1)

**Verdict: ACCEPT** — zero blocking findings in all six rubric classes; one
non-blocking observation recorded below. `a6_confirmed: true` (every form the
artifact uses is authority-sanctioned; the parse gate is reproduced and logged —
this artifact parses clean, as expected for its route-register shell).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max. Review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted.
  Date 2026-09-30. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W7 round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Bias control:** the translator self-report was not requested, read, or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as
  controller-assembled claims; none was credited as proof — every claim tested
  below was tested against the artifact, the corpus source, the style
  authorities, or a command I ran in this session.

## Class 1 — Fidelity (blocking): PASS

Source read in full: `…/ade81ee7a921/validators/bridge.ak` (30 lines, sha256
`866dd615…a0d80`, verified by me — see SHA256SUMS). The policy is two conjoined
legs plus boundary postures:

| Source element | bridge.ak | Artifact / record | Verdict |
|---|---|---|---|
| Signature leg: `must_be_signed_by(transaction, owner)` = `list.has(transaction.extra_signatories, vk)` | :17, :28-30 | `require Context.Tx.SignedBy(Datum.owner);` (.pascard:57) — the PAS-08 canonical signer check; byte-shape identical to accepted CU-112 `.pascard:53` (`require Context.Tx.SignedBy(Datum.beneficiary);`); helper inlining recorded (LIMITATIONS pascard ¶23) with PAS-15(7) cited | preserved |
| Redeemer-equality leg: `provided_owner_hash == owner` | :20 | Inexpressible: PAS-13 evidences only `Context.Redeemer.Sha256` (preimage — source does no hashing) and `.Message` (literal) redeemer predicates, no equality-against-datum. Dropped AND recorded with the net relation: "artifact is WEAKER than source — accepts any owner-signed spend with arbitrary redeemer payload" (LIMITATIONS pascard ¶20). PAS-19 rung (a) with the required net-relation sentence present | gap honestly recorded |
| Mitigating context for the dropped leg | — | Header (:23-30) and LIMITATIONS ¶21 state it as "Mitigating context, not a claim of equivalence"; the reasoning checks out (the signature leg forces the tx author to hold the owner key, and the redeemer is tx-supplied, so `provided_owner_hash := owner` is always available to any accepted signer); the load-bearing assumption is itself disclosed ("assumes the standard Cardano model that the redeemer is fully spender-supplied", LIMITATIONS ¶29) | honest, qualified |
| `expect Some(BridgeDatum { owner }) = datum` (Option datum) | :13 | Record carrier + implicit `Datum.owner` binding; no Option form on the surface (PAS-15(8)); recorded (LIMITATIONS ¶22). Fail postures match: source `expect` aborts on None/malformed; implicit datum decode aborts on missing/mismatched datum. Not a relaxation | gap honestly recorded |
| Datum shape | `lib/bridge/types.ak` (read by me): `BridgeDatum { owner: VerificationKeyHash }`, single field | `type BridgeDatum record owner: PaymentKeyHash;` (.pascard:53-55) — exact field-for-field | preserved |
| `else(_) { fail }` (rejects every non-spend purpose) | :23-25 | `purpose spending` pinning, recorded (LIMITATIONS ¶26) | preserved |
| Redeemer ABI | SpendRedeemer is a single record type, no enum (types.ak, verified) | No discrimination declared, no constructor order dropped → no PAS-18 shift (LIMITATIONS ¶25 — reasoning verified against types.ak) | no issue |
| Purpose | spend handler only | `purpose spending` + header `purpose: spending`. Note: catalogue row CC-0058 says "Minting + spending", but I listed the pinned commit: `validators/` contains only `bridge.ak` and the whole repo has exactly two `.ak` files (validators/bridge.ak, lib/bridge/types.ak) — no minting validator exists at the pin, so no subject-selection disclosure is owed for a minting half | preserved |

No policy-bearing literals exist in the source (no constants), so none could be
silently altered. Nothing was dropped without a record.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction (A3), not route acceptance, per the ask. The artifact is
PAS-17 **shell 2** and every clause traces to an accepted precedent, verified
line-by-line by me:

- `program AdasoulsCardanoEvmBridge;` / `params Context` (no semicolon) /
  `purpose spending` / `type` declaration / `begin … accept end.` — byte-shape
  identical to accepted CU-112 `.pascard:45-52` (r1 ACCEPT per style guide
  PAS-16) and CU-019 `.pascard:37-45`; `params Context` without semicolon =
  `examples/family/contracts/FC01-vesting/pascard/claim.pascard:2`.
- `type BridgeDatum record … end;` = FC01-claim:3-6 / CU-112:48-51 (PAS-04);
  field type `PaymentKeyHash` is an evidenced type (PAS-04).
- `require Context.Tx.SignedBy(Datum.owner);` = FC01-claim:8 / CU-112:53
  (PAS-05 route-register implicit datum, PAS-07 guard, PAS-08 signer check —
  not the invented `Context.Tx.Signer` DON'T-form).
- Final bare `accept` (no semicolon) then `end.` = PAS-07.
- Token sweep run by me: `grep -inE "reject|\bif\b|\bthen\b|\belse\b|\bfor\b|\bwhile\b|\band\b|\bor\b|\bunit\b|\btarget\b|interface|implementation|data |PosixTime|Option|\bmatch\b|\bswitch\b|\buses\b|plutus"` over code lines 50-59 → zero matches (all such words live only inside the `(** … *)` prose header, which is legal comment text). No cross-language leakage, no invented syntax, no `reject(`, no compound conditions, no era clause mismatched with the shell.

## Class 3 — Idiomaticity (quality): PASS

The artifact reads exactly like the canonical idiom for this policy shape
(FC01-claim / CU-112): one `require` guard + bare `accept`, record datum named
after the source type, PascalCase program name derived from the unit slug
(`adasouls-cardano-evm-bridge` → `AdasoulsCardanoEvmBridge`, PAS-14), lowercase
field `owner`, one register (route) used consistently throughout. No
non-idiomatic-but-legal construct found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable companion claim was audited; none failed:

- Source sha256 `866dd615…a0d80` — verified by me (`shasum -a 256`).
- Artifact sha256 `29f78b9f…f31c` — verified by me; identical to the value in
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:662` (`artifact_sha256`).
- VERIFICATION.md pascard record (exit 0, parsed-clean, first diagnostic
  `name: AdasoulsCardanoEvmBridge`) — reproduced by me (see Class 6).
- Precedent citations (CU-019/CU-112 shell-2 forms) — both artifacts read by me;
  forms are identical to what the header/LIMITATIONS claim.
- types.ak citations (SpendRedeemer single record, BridgeDatum single field) —
  verified by reading the file.
- bridge.ak line citations (:13, :20, :23-25, :28-30) — all correct.
- Parse-gate disclosure chain is honest: lane records it did not run the gate
  (forbidden to lanes), controller records it ran and logged it, and my
  independent run confirms the record.
- The weaker-than-source net relation is stated plainly in three places
  (header :23-26, LIMITATIONS ¶20, ¶29) — no overstatement of equivalence
  anywhere; the one equivalence-flavored passage is explicitly labelled
  "Mitigating context, not a claim of equivalence".

**Non-blocking observation (recorded, not a defect):** LIMITATIONS pascard ¶24
calls `PaymentKeyHash` "the only evidenced key-hash type on this surface
(CU-112 precedent)". Strictly, `examples/family/contracts/FC07-gift-simple/
pascard/port.pascard:4` evidences `PubKeyHash` as a datum field type too, so
"only evidenced" is an overstatement of exclusivity. The material claim — that
`PaymentKeyHash` is sanctioned and CU-112-precedented for exactly this
datum-owner vkey-hash situation — is true, `PaymentKeyHash` is the dominant
spelling across the registers (fixture FC01/02/03/05/06, CU-112), and no policy
decision turns on the exclusivity. I score this as a minor documentation
imprecision, not an overstated fidelity claim; it does not trigger REVISE. A
future lane edit may simply drop "only".

## Class 5 — License / provenance (blocking): PASS

- The leading `(** … *)` header carries all 12 plan §8-A1 fields (unit-id,
  corpus-row, source-repo, source-commit, source-path, source-sha256, license,
  purpose, base-commit, date, lane, reviewer) in the canonical order, matching
  the accepted CU-019/CU-112 key blocks (CU-112 additionally carries
  `plutus-era`; shell 2 has no era clause, so omitting it is consistent).
- Values cross-checked against `coverage.jsonl:662` (lane `w7-cu-0058-pascard`,
  date 2026-09-30, baseline pin `2c2700dcc4…`, sha256) — all match; repo/path
  cross-checked against the corpus catalogue row CC-0058 — match.
- License disclosure judged per the ask's W7 caveat: header records
  `license: unknown`; SOURCE.md discloses "empty corpus record — user promotion
  2026-09-30"; I verified the emptiness independently — the pinned repo's
  `.corpus-provenance.json:9` reads `"license_files": []` and
  `waves/W7-makeup-selection.md:58` lists row 58 as "empty record — promoted".
  The disclosure is complete and honest; the underlying license ruling was
  settled by the user on 2026-09-30 and is not re-adjudicated here.
- `reviewer: queued` is correct: coverage shows `review: "queued (W7 r1)"` —
  this is the artifact's first review round, so the queued-plus-reviewer-id
  form does not apply yet.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed: true

- VERIFICATION.md records: command `dune exec pascard -- parse <artifact>`
  (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
  parsed-clean (controller re-gate 2026-09-30), first diagnostic
  `name: AdasoulsCardanoEvmBridge`.
- Reproduced by me, exactly as the ask names it, from
  `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.pascard`
  → output `name: AdasoulsCardanoEvmBridge` / `params: [Context]` /
  `body: [require; accept]`, `EXIT=0`. Identical to the record.
- A6 determination: every locked-surface form the artifact uses is
  authority-sanctioned (Class 2 evidence) AND the parse run is reproduced and
  logged (above). The artifact exits 0 — there is no parse failure to
  reproduce; parsed-clean is the expected outcome for a route-register shell
  (style-guide parse-gate note: "Route-register artifacts … are expected to
  parse"), and per the ask I judged legality by sanction, not by route
  acceptance. `a6_confirmed = true`; the verdict is plain ACCEPT (no
  pending-route qualifier needed — the route accepts).

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact → `29f78b9f…f31c` (matches ask + coverage.jsonl:662).
2. `shasum -a 256` on `validators/bridge.ak` → `866dd615…a0d80` (matches pinned value).
3. Read `bridge.ak` in full (30 lines); read `lib/bridge/types.ak` in full.
4. `_build/install/default/bin/pascard parse <artifact>` from the repo root →
   exit 0, first diagnostic `name: AdasoulsCardanoEvmBridge` (recorded above).
5. Read the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`,
   `FC01-vesting/pascard/claim.pascard`, `FC07-gift-simple/pascard/port.pascard`,
   accepted precedents CU-112 and CU-019 `.pascard` — form-by-form comparison.
6. Token sweep for unsanctioned/foreign forms over the artifact's code lines → clean.
7. Corpus catalogue row CC-0058 read (`catalogue/tables/contract_catalogue.jsonl:58`);
   repo validator inventory (`find … -name "*.ak"` → exactly two files);
   `.corpus-provenance.json` license record read (`"license_files": []`);
   `waves/W7-makeup-selection.md` row 58 read.
8. Coverage ledger row for this artifact read (`coverage.jsonl:662`) — header
   values cross-checked.
9. Grep of the Phase 8 authority (PHASE8-DESIGN-ACTIONS.html) for purpose/params
   clause discussions — see "did NOT check".

## What I did NOT check

- The four sibling artifacts of the unit (`.cabol`, `.abas`, `.karda`, `.clog`)
  and their VERIFICATION.md entries — out of scope for this per-artifact review;
  their parse records were incidentally visible in the coverage ledger but I did
  not reproduce their gates.
- Any execution-level semantics: no UPLC generation, no `pluc`, no wallet-level
  model check of the acceptance relation. The weaker-net reasoning was checked
  analytically against the source, not by execution.
- The translator self-report (not in the repo; not requested — bias control).
  Controller process claims I cannot observe ("each lane re-verified
  independently (5/5 provenance_ok)", the r1 gate-note edit history) are
  recorded as untestable process statements, not credited as proof; the current
  header state they describe is consistent with what I read.
- The Phase 8 authority was checked only by keyword grep (no purpose-clause
  discussion surfaced by that grep); the operative sanction for shell 2 rests
  on PAS-17 and the accepted precedents CU-019/CU-112, which I verified
  directly. A deeper Phase 8 read was not needed for any form in this artifact.
- `units.jsonl` directly (cross-check used coverage.jsonl:662 instead).
- No dune build / make was run (prohibited); the prebuilt
  `_build/install/default/bin/pascard` binary was used as instructed.
