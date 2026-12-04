# Senior review (W5 round 1) — CU-063-zklogin-aiken × karda

**VERDICT: ACCEPT** — coverage record: **accepted-pending-route** (rubric §5 / plan A6:
(a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide sanctioned
(and matches the accepted CU-013/CU-056 karda precedents); (b) the pre-lock route
rejection is reproduced and logged — reproduced by this reviewer byte-for-byte, and it
matches VERIFICATION.md and the controller's `w5-gate.jsonl` cell record). The artifact
is a fail-closed (KRD-17(b)) spending validator whose policy body is the constant Boolean
`0b`; every policy-bearing element of the Aiken source is either owned by the locked
combinator's boundary or recorded in `LIMITATIONS.md` with accurate line citations and
correct rule ids; the net acceptance relation ("strictly stronger") is stated in both the
artifact header and `LIMITATIONS.md` and is true. No findings in any of the six rubric
classes. Four non-blocking observations (§8) are recorded; none meets a blocking trigger.

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution after
  the Kimi allowance was exhausted (CLAUDE.md). Reviewer ≠ author (authoring lane
  `w5-cu-0063-karda`; this reviewer is a fresh W5-r1 spawn, campaign plan T-21).
- Date: 2026-09-29. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified to exist: `git log --format='%H %s' -1 2c2700dc…` → "review(stage0): accept
  finite R4 exit correction").
- Review round: W5 round 1 (no earlier review round for this cell; artifact reviewer
  field correctly reads `queued` — §5).

## Identity of the bytes reviewed

Artifact:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.karda`

```
$ shasum -a 256 <artifact>
870f14fc14fb8c31a536e82a00ffe52ba9d1301199ab55fb8488721d59c6fd82   (matches the ask pin
                                                                     and w5-gate.jsonl)
```

Source of record (read in full, 126 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/eryxcoop/zklogin-aiken/315893c64eb7/backend/validators/zk_login.ak`

```
$ shasum -a 256 <zk_login.ak>
78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9   (matches the ask pin
                                                                     and artifact header :6)
```

## §1 Fidelity (A2 traceable policy decisions, A9 purpose preserved) — PASS

The source policy is one spend handler `zk_login.spend` (zk_login.ak:16-35) whose value
is the conjunction of `verifies_ephemeral_signature && max_epoch_is_valid` (:34) under an
aborting precondition `expect _redeemer = zk_verify_or_fail(...)` (:32). All four legs are
recorded in the karda section of `LIMITATIONS.md:46-55` with accurate source line cites:

| Source element | Lines | Disposition |
|---|---|---|
| 16-byte split of the 32-byte ephemeral key + `to_int_big_endian` widening | :22-26 | recorded not rendered (LIMITATIONS karda bullet 2, "byte-level decoding unattested"); described in header :34-37 |
| `verify_ephemeral_signature` = `blake2b_224(ephemeral_public_key)` ∈ `tx.extra_signatories` | :28; `ephemeral_auth.ak:6-8` (read: verified — `blake2b_224(redeemer.ephemeral_public_key)` then `list.has(tx.extra_signatories, …)`) | recorded not rendered (bullet 3); the one locked-spelling subset (membership over `tx`signatories`, KRD-10) is deliberately kept OFF the accept path with the CU-013 `owner_signed` rationale — a self-referential signer check would admit exactly the unauthenticated login the Groth16 leg exists to exclude. This is the accepted CU-013 reasoning (CU-013 `.karda:66-70`, w3-r1 ACCEPT), applied consistently. |
| `validity_range == entirely_before(max_epoch)` | :30 | recorded not rendered (bullet 4); no upper-bound checked view is attested and the required −∞ lower bound is a bound class `tx[`validity;`from]` rejects on access — verified against the authority (see §2) |
| `zk_verify_or_fail` (hardcoded `SnarkVerificationKey` nPublic 4 + vk points :48-63, `list.head` expect :65, Single/Many flatten :67-72, `groth_verify` + `fail` :75-78) | :32, :38-41, :43-84 | recorded not rendered (bullet 1); every sub-element named in the header :47-56 with line cites I verified against the full source read |
| Validator parameter `zk_login_id: Int` | :15 | relocated into the stand-in datum module per KRD-19(3) default, disclosed in header :113-123 and LIMITATIONS bullet 6 |
| `_datum: Option<Data>` never read | :17 | required-Just datum stand-in `ZkLoginDatumV1` disclosed as fabricated-but-acceptance-moot (bullet 5; KRD-15(3)) |
| Redeemer `ZK<ZkLoginRedeemer>` unreachable from `[tx;datum]` policy | :10-13, :18 | recorded (bullet 7, KRD-15(4)/(6)); authority-verified: the adapter calls `userFunc[ctx`tx;typedDatum]` only (PHASE8 Karda adapter, `spendingValidatorApply`) |
| Aiken test scaffolding | :86-126 | recorded not translated (bullet 8, host-side harness) — the CU-013 A7 precedent |

No silent simplification found: going line by line through the source, every
policy-bearing literal (the VK constants), branch (`Single/Many`, `if !groth_verify`),
operator (conjunction at :34, negation at :75) and boundary (parameter, datum, redeemer)
is either translated through the combinator's owned boundary or has a limitations entry.
Posture KRD-17(b) fail-closed is correctly taken: no expressible subset admits a
transaction without authorizing an unverified login. The net acceptance relation
("strictly stronger — accepts nothing the source accepts and nothing it rejects") is
stated in the artifact (:103-107) and LIMITATIONS (bullet 7 of karda section) and is true
of the constant-`0b` body. Purpose **spending** preserved (header :8;
`PlutusV3.spendingValidator` combinator :150): no swap.

## §2 Surface legality (A3 locked forms, A7 no fabrication) — PASS

Every form in the code body (artifact :138-156) is a fixture line:

- `imports:`PlutusV3`ZkLoginDatumV1;` (:138) = fixture :2 form; the stand-in datum-module
  residency convention (no in-repo module file; declaration described in the header,
  :109-123) is the accepted CU-013 (`IdentityDatumV1`, w3-r1 ACCEPT §6) and CU-056
  (`SwapDatumV1`, w4-r2 ACCEPT) precedent — verified in `review-log.jsonl`.
- `zkLoginLogic:{[tx;datum]` / `0b` / ` };` (:144-146) = fixture :3-7 lambda shape; the
  body is the constant Boolean atom `0b`, which "rejects" (authority, require/Boolean
  rule) and is a Boolean result as the adapter demands. A constant-Boolean unconditional
  policy is the KRD-15(8) "confirm with review" case — confirmed here: KRD-17 explicitly
  permits "reject-all as a policy lambda that never admits", and CU-013's identical
  `0b` body was accepted at w3-r1.
- `compiledValidator:PlutusV3.spendingValidator[ZkLoginDatumV1.ZkLoginDatum; zkLoginLogic];`
  (:150-153) = fixture :10-13 (qualified datum reference, two arguments).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:156) = fixture :16.
- All comments are q slash comments, one per line, at line start (KRD-02); no percent
  comments, no `plutus: v3` pragma, no `on Tag:` dispatch, no dot paths, no cross-language
  leakage (KRD-01 one-layer check passes). No fabricated syntax, no pseudo-imports beyond
  the accepted module-form convention, no embedded UPLC (A7).

The artifact's authority claims check out: PHASE8-DESIGN-ACTIONS.html (Karda section,
read lines ~860-1000) states `tx[`validity;`from]` "returns the effective finite lower
bound … an infinite or malformed bound rejects when accessed" (the artifact's :88-92
"bound class that view rejects on access (authority lines 977-981)") and "POSIXTime is an
arbitrary-precision integer" (artifact :119-121 "authority lines 957-959"); both verified
in the extracted authority text. Wave-relevant note: no FC04 minting forms are used, so
the v3-pragma-plus-mint-forms grammar hazard does not arise.

## §3 Idiomaticity (A4 naming/layout/idiom) — PASS

The artifact reads like the locked fixture and the accepted precedents: lowerCamelCase
`zkLoginLogic`/`compiledValidator` (KRD-11), the fixture's four-part skeleton (KRD-03),
explicit entry registration (KRD-05), qualified datum reference (KRD-14), prose
slash-comment header in the CU-013/CU-056 style. The header is long but the campaign's
accepted convention (CU-013: 99 comment lines, CU-056 similar) is exactly this. No
non-idiomatic-but-legal construct found; no rewrite suggestions.

## §4 Honesty (A2/A10) — PASS

Every companion claim I could test was tested and held:

- Both sha256 pins verified by my own `shasum -a 256` runs (above).
- "Repo root LICENSE is MIT" — read `$C/LICENSE`: "MIT License / Copyright (c) 2025 Eryx".
- "backend aiken.toml package manifest labels the compiled package Apache-2.0" — read
  `$C/backend/aiken.toml`: `license = "Apache-2.0"`. The dual-label disclosure is
  accurate and the row's MIT governs (both licenses are permissive; A8 clean).
- `types.ak:3-6` — read: `ZkLoginRedeemer { max_epoch: Int, ephemeral_public_key:
  VerificationKey }` with `VerificationKey` from `aiken/crypto`; the header's typing
  claim (:26-30) is exact. The test constant at :100 is 32 bytes (64 hex chars).
- `ephemeral_auth.ak:6-8` — read; semantics exactly as the header :38-42 states.
- `zkLoginId.ts:48-63` Poseidon over iss/aud/sub/salt — read
  `$C/frontend/src-frontend/aux/zkLoginId.ts:40-70`: `computeZkLoginId` =
  `poseidonHash([hashASCIIStrToField(iss), hashASCIIStrToField(aud),
  hashASCIIStrToField(sub), BigInt(userSalt)])`. Exact.
- "pinned aiken-lang/stdlib v2.2.0 helper, not vendored in the corpus checkout" —
  aiken.toml pins `aiken-lang/stdlib v2.2.0`; `find` over the pinned tree finds only
  three .ak files (zk_login.ak, ephemeral_auth.ak, types.ak), no `interval.ak`. The
  LIMITATIONS' own uncertainty note ("open/closed endpoint is unverified; the
  inexpressibility record does not depend on it") is correct — whole-interval equality is
  unspelled under either endpoint reading, which I confirmed independently (no
  upper-bound view exists in the authority).
- Every source line citation in the header and LIMITATIONS karda section was checked
  against the full source read: :15, :17, :22-26, :28, :30, :32, :34, :38-41, :43-84,
  :48-63, :65, :67-72, :73, :75-78, :86-126, :98, :100 — all accurate.
- SOURCE.md "70/70 provenance_ok" — `grep -c '"provenance_ok": true'
  corpus-idiomatic/cardano-2026-08-29/staging/w5-gate.jsonl` → 70 of 70 lines.
- VERIFICATION.md's karda entry (exit 1, `parse-rejected-route-prelock`, diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`) — reproduced
  exactly by my own run (§6) and matches the `w5-gate.jsonl` cell record (unit
  CU-063, lane w5-cu-0063-karda, parse_exit 1, same parse_diag, same artifact sha256).
- The lane honestly discloses what it did NOT do: "Syntax route not run in-lane (barred
  by the ask)", "base-commit … not independently re-verified", "No CU-064 sibling landed
  yet; cross-language reconciliation pending". Nothing is overstated; no verification
  data is fabricated. LIMITATIONS.md exists with a full karda section (A10).

## §5 License/provenance (A1/A8) — PASS

Header block (:1-12) complete and correct: unit-id CU-063-zklogin-aiken, corpus-row
CC-0063, repo eryxcoop/zklogin-aiken, commit 315893c64eb…(full 40-hex, matches the ask),
path backend/validators/zk_login.ak, source-sha256 78bc5fb1…f1d9 (verified), license MIT
(verified against the corpus LICENSE), purpose spending, base-commit 2c2700dc… (exists),
date 2026-09-29, lane `w5-cu-0063-karda` (unit-based per KRD-19(2); matches w5-gate.jsonl),
reviewer `queued` — correct for a first-round artifact (the queued-plus-reviewer-id form
is for artifacts already through an earlier round; this one has none — verified against
review-log.jsonl: no earlier CU-063-karda entry). No GPL/AGPL source; MIT row governs;
the Apache-2.0 package self-label is disclosed rather than hidden.

## §6 Parse evidence (A5/A6) — PASS, a6_confirmed = true

VERIFICATION.md records the exact mechanical gate the rubric requires: command
(`dune exec karda -- check <artifact>`, executed via `_build/install/default/bin/karda`),
exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by this reviewer (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
$ echo $?
1
```

Byte-identical diagnostic and exit; matches VERIFICATION.md and w5-gate.jsonl. Baseline
cross-check: the locked fixture itself rejects identically
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ exit 1, same diagnostic), confirming the route speaks the pre-lock surface — the
rejection is A6 evidence, not a defect. The artifact correctly uses `check` (the style
guide's correction record notes `parse` is not a karda subcommand).

**A6 determination:** (a) every locked-surface form used is sanctioned (§2); (b) the
parse failure is reproduced and logged (above; VERIFICATION.md; w5-gate.jsonl). →
`a6_confirmed: true`, recording **accepted-pending-route**.

## §7 Precedent consistency (ask's idiomaticity bar for W5)

The artifact deviates from no accepted karda precedent. Its shape is the CU-013 karda
artifact (ACCEPT w3-r1, 2026-09-27) almost clause for clause — fail-closed `0b` body,
stand-in `<Contract>DatumV1` module with the constrType declaration described in the
header, disclosed parameter relocation (KRD-19(3)), stated net relation, test scaffolding
untranslated — and CU-056 (ACCEPT w4-r2) confirms the module/POSIXTime convention. The
CU-006 upper-bound recording it cites exists (CU-006 `.karda:48`, LIMITATIONS karda
section). See O-1 for the one sibling (non-precedent) citation.

## §8 Non-blocking observations (no rubric class triggered)

- **O-1 (citation hygiene).** Header :72-73 cites "the CU-060 disposition for the
  same-shaped message.parse_and_verify leg" as supporting rationale. CU-060 is a
  same-wave W5 sibling whose r1 review runs in parallel — it is not yet an accepted
  precedent (review-log.jsonl has no CU-060 karda entry). The load-bearing citations
  (CU-013 owner_signed ruling; CU-013/CU-056 module convention; CU-006 upper-bound
  recording) are accepted precedents and were verified by this review. No correction
  required; the controller may want future lanes to cite only accepted rounds.
- **O-2 (completeness nit).** The source's `trace` statements (:73, :76) are not
  individually named in the karda LIMITATIONS section (the pascard section records
  them). Aiken traces are diagnostics with no acceptance effect, so no fidelity entry is
  required; noted for completeness.
- **O-3 (phrasing nit).** Header :25 calls the :98 test instantiation "a 256-bit field
  element"; the constant 5.149…×10^76 has bit length 255 (2^255 ≈ 5.79×10^76). The
  arbitrary-precision typing justification holds either way; immaterial.
- **O-4 (timing note).** LIMITATIONS:57 says "No CU-064 sibling landed yet";
  CU-064 artifacts exist at review time (landed after the lane wrote the note). The
  sentence is an honest snapshot flagging pending controller reconciliation, not a
  claim about this artifact; immaterial.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol; git read-only; no dune/make)

1. `shasum -a 256` on artifact and corpus source — both match their pins (§ "Identity of
   the bytes reviewed"). Locked-fixture sha also matches the style guide pin
   (`ad279f33…d0b6153`).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.karda`
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, same diagnostic (baseline: route speaks pre-lock surface).
4. Full read of `zk_login.ak` (126 lines) and of the corpus support files the artifact
   cites: `LICENSE`, `backend/aiken.toml`, `backend/validators/types.ak`,
   `backend/validators/ephemeral_auth.ak`, `frontend/src-frontend/aux/zkLoginId.ts:40-70`;
   `find` over the pinned tree for vendored `interval.ak` (none).
5. Full read of the artifact (157 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md;
   rubric REVIEW-RUBRIC.md; style guide sections/karda.md (all KRD rules); locked
   fixture; PHASE8-DESIGN-ACTIONS.html Karda section (adapter, datum module, checked
   views, comment rules — extracted text of lines ~860-1000).
6. Precedent verification: read CU-013 karda artifact in full and its w3-r1 REVIEW.md
   (ACCEPT, accepted-pending-route, same shape explicitly blessed); CU-056 karda module
   convention; CU-006 karda upper-bound recording; `review-log.jsonl` queries (CU-013
   karda ACCEPT w3-r1; CU-056 karda ACCEPT w4-r2; no CU-060/CU-063 karda entries).
7. `w5-gate.jsonl` cell record for `w5-cu-0063-karda` (artifact sha256, parse_exit 1,
   parse_diag, purpose, provenance_ok all match) and `grep -c '"provenance_ok": true'`
   → 70/70 (SOURCE.md claim verified).
8. `git log --format='%H %s' -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (base-commit
   existence) and `git rev-parse HEAD` (93b711177…; working tree contains the W5 waves).

## What I did NOT check

- No `dune build`/`make` (forbidden by the ask); I used the existing
  `_build/install/default/bin/karda` binary as instructed. A stale-binary concern does
  not arise for this gate: the ask's own expected diagnostic was reproduced exactly.
- The exact endpoint semantics of `entirely_before` from aiken-lang/stdlib v2.2.0 — the
  stdlib is not vendored in the pinned checkout (verified absent), so it cannot be read
  here; the artifact and LIMITATIONS record this same uncertainty honestly, and the
  inexpressibility finding is independent of it (no upper-bound view exists under either
  reading, per the Phase 8 authority).
- The cryptographic substance of the source (Groth16/VK/proof correctness, Poseidon
  construction) — out of scope; this review judges translation fidelity, not the
  circuit.
- The four sibling-language artifacts of this unit (per-artifact review; the controller
  reconciles the unit).
- The full karda route test suite and any route-behavior beyond the two `check` runs
  above (not part of the named check).
