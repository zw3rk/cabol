# REVIEW — CU-063-zklogin-aiken × cabol (W5 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed true)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-29. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.cabol`
  — sha256 verified `b97c9aa16f2fb506a879aca657be4c2be909394cde6fcc34dd65eb203c475c6f` (matches the ask).
- Source of record: `repositories/eryxcoop/zklogin-aiken/315893c64eb7/backend/validators/zk_login.ak`
  — read in full; sha256 verified `78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9` (matches the ask).
- Companions audited and credited as proof of nothing: SOURCE.md, LIMITATIONS.md, VERIFICATION.md.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of `zk_login.ak` is traced or recorded:

| Source | Artifact / record | Evidence |
|---|---|---|
| head-expect `list.head` (:65) | self-equality probe `CALL "data-equals" USING PROOF-PI-A (1) PROOF-PI-A (1) RETURNING WS-HEAD-PROBE` (artifact 206-208) | lowering verified: literal index 1 → `walk_to_head 0` → `PHeadList` on the empty list is a runtime fault (`src/cps/transform_expr.ml:394-408`); `data_equals` returns VInt 1/0 (`src/cps/transform.ml:3013-3024`); tautology + fault-carried rejection disclosed in banner 100-106 and LIMITATIONS |
| `verify_ephemeral_signature` (:28; `ephemeral_auth.ak:6-9` = blake2b_224(eph_pk) ∈ extra_signatories) | `CALL "blake2b_224"` (215-217) + `VALIDATE SIGNATURE OF WS-EPH-KEY-HASH` (218) | `ephemeral_auth.ak` read: exactly that definition. Lowering verified: signatories = TxInfo field 8 (`src/common/plutus_v3.ml:29`), WORKING-STORAGE operand PBData-wrapped (`src/cps/transform_validate.ml:176-190`) |
| `validity_range == entirely_before(max_epoch)` (:30) | upper pin `WS-VALID-TO = max_epoch − 1` (229-235); lower half recorded gap | `entirely_before` verified in the pinned-stdlib copy (`…/parsing-education/017b4c25a9dd/…/interval.ak:130-145`: lower `NegativeInfinity`, upper `Finite` `is_inclusive: False`); tx-valid-to = last contained ms, strict upper −1 (`src/cps/transform_v3_helpers.ml:2100-2119`); NegInf lower fault documented there and in accepted CU-089:64-65; the one-tick closed-upper fail-open corner disclosed (banner 77-86, LIMITATIONS) |
| `zk_verify_or_fail` Groth16 leg (:32, 43-84) | CBL-28(b) fail-closed terminal `REJECT BECAUSE "GROTH16 PROOF IS NOT VERIFIABLE ON THIS SURFACE"` (245-246) | registry verified: only raw BLS12-381 G1/G2/pairing prims, no composite verifier (`src/cps/transform.ml:3572-3591`); composing groth_verify would be invented derivation; accepting without it authorizes unverified logins — rung (b) is the correct posture |
| take/drop/to_int split (:22-26) | recorded unrendered (banner 57-61, LIMITATIONS) | no slice intrinsic in the CALL catalogue (read `transform.ml:3555-3654`: no take/drop/slice entry); feeds only the inexpressible leg |
| VK constants (:48-63), `zk_login_id` param (:15) | undeclared, disclosed (banner 62-66, LIMITATIONS) | consumerless on this surface; CU-019 accepted disposition (pilot revised→ACCEPT, review-log.jsonl) supports record-not-fabricate for parameters with no expressible consumer |
| test harness (:86-126) | not translated, recorded | off-chain scaffolding (A7) |
| `_datum: Option<Data>` unused (:17) | `03 SPENDING-DATUM USAGE DATA.` (193) | byte-identical to accepted CU-084:88's ignored datum slot |
| redeemer wire shape | ZK/ZkLoginRedeemer/Proof Constr-0 records mirrored (171-183) | verified against source :10-13, `types.ak`, Proof fields piA/piB/piC |
| net acceptance relation | empty acceptance set, strictly stronger, fail-open corners dominated (banner 117-125, LIMITATIONS) | required CBL-28 sentence present and true |

No missing, altered, or inverted policy literal without a limitations entry. Leg
reordering (Groth16 reject last) is disclosed and acceptance-immaterial under
reject-all.

### 2. Surface legality (blocking) — PASS

- CBL-01/02/05/06: four divisions in order, `END CONTRACT`, fixed columns audited
  mechanically (Area A at col 8 for all divisions/paragraphs, 179 col-7 `*` comment
  lines, sentences col 12+, zero tab bytes — checked with `LC_ALL=C grep -n "$(printf '\t')"`: empty).
- CBL-04: no `SCRIPT-PURPOSE.` on the tagged LINKAGE; `* purpose: spending` in the
  banner (line 8) + `TAG 1` on SPENDING-INFO (186) — the locked purpose declaration.
- CBL-09: TX-INFO mirrors LOCK's 16 positional slots verbatim (149-166 vs LOCK:12-29);
  typed usages `POSIX-TIME-RANGE`, `PAYMENT-KEY-HASH OCCURS DYNAMIC`, `INTEGER`,
  `PIC X(32) USAGE BYTE-STRING` all LOCK-attested.
- `03 PROOFS OCCURS DYNAMIC.` group with `USAGE DATA TAG 0` children to depth 05:
  accepted precedent CU-011:187-191 (W2 ACCEPT, to depth 06) and CU-085:169-173
  (W4 revised ACCEPT) — the artifact's own cited idiom.
- `COMPUTE` (230): grammar-sanctioned (`docs/CABOL - Formal Grammar Specification.md:143`)
  and precedented across accepted corpus artifacts (CU-007/008/085/086/087…).
- CALL spellings all registry-documented: `"blake2b_224"` (`transform.ml:3561`),
  `"tx-valid-to"` (:3615), `"data-equals"` (:3644); CALL/subscript/RETURNING shapes
  byte-consistent with accepted CU-085:278-282.
- `VALIDATE SIGNATURE OF WS-…`: lowering-supported (verified) and attested in
  accepted CU-008:267, CU-145:462, CU-147:171, CU-225:466.
- Reject-all shape (no ACCEPT): CBL-28-permitted; accepted precedent CU-001 and
  CU-026 cabol (both zero-ACCEPT, W1 ACCEPT in review-log.jsonl).
- A7/CBL-24: single self-contained file, no imports, no embedded UPLC, no host
  syntax. The head-probe is a disclosed composition of sanctioned forms, not
  invented syntax. No minting forms / no pragma-composition concern (spending artifact).

### 3. Idiomaticity (quality) — PASS

Reads like the canonical set: numbered policy-step comments (CBL-23, FC04 style),
shape-documenting banner (FC05 style), verb-noun paragraph `CHECK-ZK-LOGIN`
(CBL-20), `WS-` scratch with `S9(18) COMP-5 VALUE 0` (CBL-21), `PIC X(28)` digest
(CBL-22, CU-008:169/CU-086:126 convention), word relationals (CBL-13), qualified
`OF` access (CBL-12), distinct REJECT reason literals (CBL-07). No
non-idiomatic-but-legal construct requiring a rewrite.

### 4. Honesty (blocking) — PASS, with one conservative-direction inaccuracy noted

Every testable companion claim audited against reality; all code citations verified
true (see class-1 table). Parse evidence genuine (reproduced byte-identically, class 6).

**Finding H-1 (non-blocking accuracy note):** LIMITATIONS.md:19 states VALIDATE
SIGNATURE on a WORKING-STORAGE operand is "not attested in a prior accepted
artifact" — contradicted by accepted cells CU-008:267 (W2 revised ACCEPT),
CU-147:171 (W3 ACCEPT), CU-225:466 (W4 ACCEPT), CU-145:462 (W4 ACCEPT). The error
understates the precedent base (conservative direction); it does not inflate the
artifact's fidelity, omit a limitation, or fabricate verification data, so it is
not a rubric class-4 REJECT trigger. Recommended correction at verdict-recording
time: replace with "attested in accepted CU-008/CU-145/CU-147/CU-225".

**Nit:** banner cites `interval.ak 127-144`; the definition sits at 130-145
(doc at 130, fn at 135). Materially accurate; no action required.

### 5. License/provenance (blocking) — PASS

Header (artifact 1-12) carries every A1 field: unit-id, corpus-row CC-0063,
repo `eryxcoop/zklogin-aiken`, pin `315893c6…`, path, source sha256 (verified),
license MIT (verified against the repo-root LICENSE: "MIT License, Copyright (c)
2025 Eryx"), purpose spending, base commit (matches campaign pin), date 2026-09-29,
lane `wave-cu-063-zklogin-aiken-cabol` (unit-based per CBL-30(2)), reviewer
`queued` — correct for a first review round (CBL-30(1)). AUTHOR/DATE-WRITTEN
present. W5-selection.md:61 confirms CU-063/CC-0063/MIT in this wave. A8: MIT,
no hygiene issue.

### 6. Parse evidence (blocking) — PASS

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.cabol:147:36
… Error: Unknown keyword '0'  (on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`)
EXIT=1
```

VERIFICATION.md's recorded first diagnostic line and exit code match byte-for-byte;
mechanical state `parse-rejected-route-prelock` is correct. The failure is on the
locked `USAGE DATA TAG 0` form — the same diagnostic class LOCK itself produces
(style-guide A6 caveat, checks of 2026-09-22) — evidence, not a defect.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
authority-sanctioned — LOCK-attested tagged LINKAGE and typed usages,
grammar-sanctioned COMPUTE, registry-documented CALL spellings, and
accepted-precedent compositions (OCCURS DYNAMIC groups CU-011/CU-085; WS-operand
VALIDATE SIGNATURE CU-008/145/147/225; reject-all CU-001/CU-026; opaque datum
slot CU-084); the head-probe novelty is disclosed and composed entirely of
sanctioned forms; (b) the parse failure is reproduced and logged above. The
artifact is eligible for `accepted-pending-route`; nothing should be weakened to
satisfy the pre-lock route.

## Checks run (all executed this session)

1. `shasum -a 256` artifact + source → both match the ask's expected digests.
2. `_build/install/default/bin/cabol parse <artifact>` (cwd `/Users/angerman/Projects/zw3rk/cabol`) → exit 1, `147:36`, `Unknown keyword '0'` (recorded above).
3. Full read of `zk_login.ak`, `ephemeral_auth.ak`, `types.ak`, LICENSE, `backend/aiken.lock` (stdlib pin v2.2.0 confirmed), and the vendored `interval.ak` `entirely_before` definition.
4. Code reads: `transform.ml:3013-3024, 3555-3654`; `transform_validate.ml:150-213`; `transform_v3_helpers.ml:2090-2144`; `transform_expr.ml:388-420, 476-590`; `plutus_v3.ml:29`; grammar line 143.
5. Precedent audit via review-log.jsonl (read-only) + file reads: CU-001/CU-011/CU-019/CU-084/CU-086/CU-089/CU-008/CU-085/CU-145/CU-147/CU-225 verdicts and cited lines; W5 unit list via `git show --stat c0069de32` (CU-159/CU-064 are same-wave, excluded from precedent).
6. Mechanical column/tab audit of the artifact; byte comparison of CALL punctuation against CU-085:278-282.

## What I did NOT check

- No build/compile/lowering execution (forbidden by the ask); every lowering claim
  above is a code read at the base-commit tree, per the campaign's L-4 discipline.
- Lines after 147 are unreachable for today's route (parse stops at the first
  locked form); their legality rests on LOCK/grammar/accepted-precedent sanction,
  which is exactly the A6 accepted-pending-route posture. The banner's per-element
  boundary-decode claim is judged against the locked-surface contract ("exact
  arity via ordered children") as accepted CU-085/CU-011 already read it — not
  mechanically verifiable on the pre-lock route, and dominated by the terminal
  reject regardless.
- SOURCE.md's campaign-wide "70/70 provenance_ok" count (controller-level; I
  verified this unit's two hashes only).
- The unit's other four language artifacts (out of scope for this review).
- Semantic execution of the artifact (no locked-surface runner exists yet).
