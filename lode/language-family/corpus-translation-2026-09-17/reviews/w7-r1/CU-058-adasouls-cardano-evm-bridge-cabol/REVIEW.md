# Senior review — W7 round 1 — CU-058-adasouls-cardano-evm-bridge × cabol

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the
  Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.cabol`
  — sha256 `0af034ce6aa25c59e19a8cbc8800bf03ef99f0e6d74e1fe0b21530da8c9c004a`, re-verified
  by me (matches the ask's pin).
- Corpus source of record: `repositories/AdaSouls/cardano-evm-bridge/ade81ee7a921/validators/bridge.ak`
  (corpus root `…/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`), read in
  full; sha256 re-verified by me: `866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80`
  — matches the pin. `lib/bridge/types.ak` also read (datum/redeemer shapes).

## Six rubric classes

### 1. Fidelity (blocking) — PASS, no findings

Every policy element of `bridge.ak` traced into the artifact:

| Source (line-verified by me) | Artifact | Check |
|---|---|---|
| `expect Some(BridgeDatum { owner }) = datum` (bridge.ak:13) | `IF BRIDGE-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (artifact:105,121) | Some required ⇔ not-omitted required; None/non-Constr-0 → reject both ways |
| `let SpendRedeemer { provided_owner_hash } = redeemer` (bridge.ak:14) | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 (SR-PROVIDED-HASH) … WHEN OTHER REJECT "SPEND REDEEMER NOT RECOGNISED"` (artifact:106-118) | Aiken let-destructure failure = script failure; WHEN OTHER reject is the same net effect |
| `provided_owner_hash == owner` (bridge.ak:20, left conjunct) | `IF SR-PROVIDED-HASH IS NOT EQUAL TO OWNER-PKH OF BRIDGE-DATUM REJECT …` (artifact:108-112) | Equality required; PIC X(28) both sides (VerificationKeyHash = 28 bytes — true) |
| `must_be_signed_by(transaction, owner)` = `list.has(transaction.extra_signatories, vk)` (bridge.ak:17, 28-30) | `VALIDATE SIGNATURE OF OWNER-PKH OF BRIDGE-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact:113-114) | CBL-17 locked spelling; LOCK:48-49 and accepted CU-021:125-126 precedent; disclosed in LIMITATIONS as unproven-by-execution mapping |
| `&&` (bridge.ak:20) | both checks sequential before `ACCEPT` (artifact:113-119) | both conjuncts required; equality first, matching source operand order |
| `else(_) { fail }` (bridge.ak:23-25) | tagged LINKAGE boundary `02 SPENDING-INFO USAGE DATA TAG 1.` (artifact:86) | established locked-surface mapping (LOCK shape; CU-021:49-51 identical disclosure) |
| unused `_utxo: OutputReference` (bridge.ak:10) | `SPENDING-REF` declared, never referenced (artifact:87-89) | faithful |

Datum/redeemer shapes verified against `lib/bridge/types.ak` (lines 3-5 BridgeDatum, 8-10
SpendRedeemer — the artifact's line citations are accurate): each is a single-constructor
record ⇒ Constr 0 with one 28-byte VerificationKeyHash field; artifact declares
`03 BRIDGE-DATUM USAGE DATA TAG 0 OPTIONAL` with one `04 OWNER-PKH PIC X(28) USAGE
PAYMENT-KEY-HASH` (artifact:91-92) — shape-faithful to LOCK:40-42's OPTIONAL-datum form.
Purpose `spending` preserved (A9); the pinned repo's only validator is `bridge`
(verified: the pinned tree contains exactly two .ak files, `lib/bridge/types.ak` and
`validators/bridge.ak` — no second validator, so no subject-selection gap; the corpus
row's "Minting + spending" is a project-level annotation with no minting validator in
the pinned source). The header's "neither weaker nor stronger" net-relation claim is
true as verified leg-by-leg above. No literal, branch, operator, or state transition
missing, altered, or inverted.

### 2. Surface legality (blocking) — PASS, no findings

Every construct sanctioned by LOCK / Phase 8 authority / style guide:

- LINKAGE layout is form-identical to the locked fixture `test/family/locked_fc01/
  family_vesting_claim.cabol:10-43` (LOCK sha256 re-verified by me:
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`, matches the
  style-guide pin): tagged `01 SCRIPT-CONTEXT USAGE DATA TAG 0`, `02 TX-INFO … TAG 0`,
  positional `03 FILLER USAGE DATA. *> …` skippers, `03 TIME-RANGE USAGE
  POSIX-TIME-RANGE.`, `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`,
  `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`, `SPENDING-REF` +
  `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER`, `… TAG 0 OPTIONAL`
  datum — CBL-09.
- Phase 8 authority: `phase8-action-ledger.json` LD-C3 (read by me) prescribes exactly
  this positional tagged LINKAGE projection ("Put the complete projection in LINKAGE
  SECTION … Use TAG for a Plutus Data constructor alternative … FILLER consumes one
  unused position").
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` — FC05:68-88,
  CBL-15; applied to the redeemer exactly as accepted CU-021:114-130 does.
- `VALIDATE SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT` — LOCK:48-49, CBL-17.
- `IS NOT EQUAL TO` word relational — CBL-13, FC05:79.
- No `SCRIPT-PURPOSE.` on the tagged-linkage artifact; purpose stated in the banner —
  CBL-04 locked clause, LOCK:1-5 shape.
- Hygiene grep (run by me): no `SCRIPT-PURPOSE`, `COPY`, `import`, `==`, `&&`, `||`,
  `REMARKS`, `PROGRAM-ID`, `TRANSACTION SECTION`, `FILE SECTION` anywhere in the
  artifact (grep exit 1 = none found). No invented syntax, no cross-language leakage,
  single self-contained file (CBL-24, A7).

### 3. Idiomaticity (quality) — PASS, no findings

- Four divisions in fixed order, `END CONTRACT CU-058-BRIDGE.` close (CBL-01); COBOL
  fixed columns verified byte-wise by me (col-7 `*` comments; division headers, 01s and
  the paragraph at col 8; sentences at col 12+; CBL-02).
- `CONTRACT-ID. CU-058-BRIDGE.` derived from the unit id; verb-noun paragraph
  `VALIDATE-BRIDGE` (CBL-20). `WS-BIND-SPEND` per-arm bind target = the FC05:46-53 /
  CU-021:61-62 pattern (CBL-21). Three distinct REJECT reason literals (CBL-07).
  Numbered policy-step banner comments (CBL-23, FC04 style).
- The whole PROCEDURE composition (IF datum-omitted guard → EVALUATE MATCHING REDEEMER →
  per-arm IF/REJECT/END-IF + VALIDATE → ACCEPT, ELSE REJECT) is structurally the
  accepted CU-021:113-134 shape with the bridge policy substituted — maximal convention
  consistency.
- One point examined and cleared as campaign convention, not a deviation: `TIME-RANGE`
  is declared typed but unused (the bridge policy has no time leg). 42 campaign
  artifacts share exactly this declared-unused positional spelling, including
  pilot-accepted CU-017/CU-019/CU-029/CU-032 (grep across
  `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol`, run by me).

### 4. Honesty (blocking) — PASS, no findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:

- Hashes: artifact and source sha256 re-verified by me (both match).
- All source line citations accurate: bridge.ak 13, 17, 20, 23-25, 28-30 and
  types.ak 3-5, 8-10 (checked against the files I read).
- "No expressibility gap … nothing dropped" (LIMITATIONS cabol §): verified true — all
  four policy legs are present and spelled on the locked surface.
- "the repo's .corpus-provenance.json shows `license_files: []`": verified by me —
  the record reads `"license_files": []` exactly.
- Helper-inlined (CBL-25), WHEN OTHER mirror, SPENDING-REF-unused, conjunction-order
  disclosures: all match the artifact and source as read.
- Net-relation sentence present and true ("neither weaker nor stronger").
- Parse-gate record honest: the lane did not run the parser (disclosed); the
  controller's run is recorded in VERIFICATION.md and I reproduced it exactly (below).
- No overstated fidelity, no missing limitation, no fabricated verification data found.
  Per bias control I credited none of the companions as proof — every credited fact was
  re-derived from the artifact, the corpus files, or my own command output.

### 5. License/provenance (blocking) — PASS, no findings

Artifact header (artifact:1-12) carries all twelve A1 keys, each verified accurate:
unit-id, corpus-row CC-0058, source repo, pinned commit `ade81ee7…`, source path,
source sha256, `license: unknown` (matches the corpus's empty license record — the
W7 user-ruling promotion of 2026-09-30 is disclosed in SOURCE.md and LIMITATIONS; per
the ask I judge the disclosure, which is correct, not the settled license question),
base commit, date, lane `w7-cu-0058-cabol` (same shape as accepted W1 precedent
CU-021's `w1-cu-0021-cabal`… `w1-cu-0021-cabol`), reviewer `queued (a senior review is
pending; you never self-accept)` — correct for a first-round artifact (never
self-filled; the parenthetical follows the accepted CU-021 precedent's
`queued (a senior review is pending)` style). SOURCE.md mirrors the same fields.

### 6. Parse evidence (blocking) — PASS, no findings

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`error: [CABOL-SYNTAX-ERROR] …CU-058-adasouls-cardano-evm-bridge.cabol:64:36`.

Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.cabol:64:36
… 64 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Exit 1; first diagnostic line identical to the recorded one, byte-for-byte. The failing
form is line 64's `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the identical construct the
style guide documents LOCK itself failing on (`Unknown keyword '0'`, pre-lock route,
A6). This is the expected locked-surface rejection, not a defect.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned
by the locked fixture (LOCK:10-43, 45-55), the Phase 8 authority (LD-C3, read), and the
style guide (CBL-04/09/12/13/15/17/21/22), with accepted CU-021 as the direct
composition precedent; (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. Per the ask's verdict law: ACCEPT, recordable as
**accepted-pending-route**.

## Checks run (all by me, this session)

1. `shasum -a 256` artifact → `0af034ce…c004a` (matches ask pin); source `bridge.ak` →
   `866dd615…a0d80` (matches pin); LOCK fixture → `e04afa5e…e379e3c` (matches style-guide
   pin); companions hashed for SHA256SUMS.
2. Full reads: artifact, bridge.ak, lib/bridge/types.ak, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC05 ref.cabol,
   CU-021 .cabol (accepted pilot precedent).
3. Parse gate: `_build/install/default/bin/cabol parse <artifact>` from repo root →
   exit 1, `error: [CABOL-SYNTAX-ERROR] …:64:36` (exact reproduction, above).
4. Banned/foreign-form grep on the artifact (list in §2) → none found.
5. Fixed-column byte check on 11 key lines (col 7/8/12) → all correct.
6. Corpus provenance: `.corpus-provenance.json` read → `license_files: []`;
   catalogue row CC-0058 read (contract/category/license situation as disclosed);
   pinned-tree validator inventory (find over *.ak) → exactly one validator.
7. Phase 8 ledger LD-C3 entry read (normative tagged-LINKAGE text).
8. Campaign-convention scan: 42 artifacts share the declared-unused TIME-RANGE
   positional spelling (grep), including pilot-accepted units.

## What I did NOT check

- No `dune build` / `make` (prohibited by the ask; the prebuilt
  `_build/install/default/bin/cabol` was present and functional, so nothing stale to
  report).
- The other four language cells of this unit (out of scope for this cabol review);
  unit-level posture reconciliation across the five languages belongs to the
  controller — noting only that the cabol section's "no gap" posture differs from the
  four siblings' recorded weaker-than-source postures, which is exactly what the
  surface split predicts (cabol can spell the redeemer-equality leg; the others record
  dropping it).
- No semantic execution of the artifact (no UPLC compile/run): the route is pre-lock
  by design; `VALIDATE SIGNATURE` ⇔ `list.has(extra_signatories, …)` is taken on
  LOCK/CU-021/CBL-17 authority, which LIMITATIONS itself discloses as unproven by
  execution ("no semantic-equivalence proof run").
- Campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, …) left unread
  entirely, per the ask's touch prohibition.
- The translator's self-report is not in the repo and was neither requested nor
  reconstructed; companion claims were audited, not credited.

## Findings

None blocking; none quality. Two informational notes, neither actionable:

1. Reviewer token carries a parenthetical beyond bare `queued`
   (artifact:12) — matches accepted CU-021 precedent style; correct for round 1.
2. `TIME-RANGE` declared typed but unused (artifact:73) — campaign-wide positional
   convention (42 artifacts incl. pilot-accepted units); consistent, not a deviation.

Verdict: **ACCEPT** — record as accepted-pending-route (a6_confirmed = true, route
rejects as documented).
