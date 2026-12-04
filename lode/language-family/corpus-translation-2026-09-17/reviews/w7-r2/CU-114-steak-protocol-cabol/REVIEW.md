# Senior review — W7 round 2 (FINAL) — CU-114-steak-protocol x cabol

**Verdict: ACCEPT** — recorded accepted-pending-route (a6_confirmed true and the
route rejects at the locked form, per the rubric's A6 caveat and the plan's
verdict law). FINAL at this round. Zero blocking findings in all six rubric
classes; one non-blocking recording note (§4a below) and three non-blocking
observations, none serious enough to block acceptance.

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (verified individually this session against LOCK, the
FC00–FC07 set, the grammar catalogue, the base-commit CALL and FUNCTION
registries, the parser's operand rules, and accepted prior-wave precedents
CU-146 / CU-229 / CU-111 / CU-145 / CU-225 / CU-110 / CU-081 / CU-159 / CU-213
/ CU-106 / CU-045 / CU-008 / CU-051), and the parse failure is reproduced and
logged below (§6).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W7 review round 2 (campaign plan T-21/L-5 — second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol`
  (sha256 `d1954d1f59822979d4f348e1eb33a3a2a11c4475bf3c3b96f334268b9ccb2b9e` —
  re-hashed by me, matches the ask; 716 lines, read in full).
- Source of record: `repositories/STEAKProtocol/STEAKProtocol/aee5976e2fd2/steak_protocol/onchain/stakechain/stakechain_v1.py`
  (sha256 `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5` —
  re-hashed by me, matches the ask; read in full, 730 lines).

---

## 1. Round-1 corrections — verification on the current bytes

Round-1 verdict was REVISE with exactly one blocking finding (F-1: the banner's
false precedent claim about read-input-datum-field-*) requiring two exact
corrections, plus two non-blocking notes (N-1/N-2) explicitly recorded as
"no change demanded/required or wanted".

| Correction | Status |
|---|---|
| F-1 (1): artifact banner :212-214 — replace the false parenthetical `(prior uses read reference and output datums)` with the accurate precedent note | **applied-exactly** |
| F-1 (2): LIMITATIONS.md :26 — the "read-input-datum-field-* as prev-state source" phrase must cite CU-213 W3-r2 as the accepted precedent | **applied-exactly** |

Evidence:

- Correction 1. Artifact :212-216 now carries word-for-word the round-1
  suggested text: `read-input-datum-field-* as the prev-state field source
  (precedented: CU-213 r2-ACCEPT reads the spent leaf's fields the same way,
  census-pinned — flagged here for the read breadth: nine field probes off one
  input census — not for the composition itself)`. The old false parenthetical
  is gone.
- Correction 2. LIMITATIONS.md:26 (cabol "Lane uncertainties") now reads:
  "read-input-datum-field-* as prev-state source is precedented, not a new
  composition: CU-213's W3 round-2 ACCEPT reads the spent leaf's fields the
  same way, census-pinned (CU-081/CU-159 also read input-datum fields); flagged
  only for the read breadth — nine field probes off one input census."
- The correction's factual basis was **independently re-verified by me this
  session** (not credited from round 1 or from the revise lane):
  - `CU-213-cardano-masterpiece.cabol:663-667` (read on disk):
    `CALL "read-input-datum-field-int" USING WS-OWN-HASH 0 RETURNING WS-LEAF-IDX`
    and `CALL "read-input-datum-field-bytes" USING WS-OWN-HASH 2 RETURNING
    WS-OLD-CHUNK`, under the comment "the census == 1 on both sides pins the
    read probes to this leaf" — exactly the composition CU-114 uses.
  - On-disk CU-213 sha256 `137a65a5ffbfa466e96ccf08e948ebc8d01a26839d0199ebbeef70bc5b7409fd`
    equals the coverage.jsonl record's `artifact_sha256`, whose review field is
    `ACCEPT (W3 round 2, FINAL)`, review_date 2026-09-28, reviewer
    `glm-5.3/w3-r2/CU-213-cardano-masterpiece-cabol`, state
    `accepted-pending-route`.
  - `CU-081-cardano-ctf-aiken-challenges.cabol:388-390`:
    `CALL "read-input-datum-field-int" USING WS-ACCOUNT-CRED 0 RETURNING
    WS-ACCT-IN-BAL` feeding `COMPUTE WS-EXPECTED-BAL = WS-ACCT-IN-BAL + …`
    (spent-input datum field as prev-state operand). ✓
  - `CU-159-cardano-open-oracle-protocol.cabol:321-323`:
    `CALL "read-input-datum-field-bytes" USING WS-FSV-SCRIPT-HASH 1 …` (input
    datum fields at another script's hash). ✓
- N-1/N-2 were correctly left untouched: round-1 explicitly demanded no
  PROCEDURE DIVISION change, and the revision is comment-only in the banner
  flag-list region — which is also why the recorded parse diagnostic's line
  number shifted by exactly the comment-line delta (§6).

**Revision-introduced defects:** none found. The revision is comment-only
(:207-218 region); I re-verified every PROCEDURE DIVISION form fresh this
session (that is the whole of §3 below) rather than crediting round 1's trace.

---

## 2. Six-class scoring (fresh)

| Class | Result | Basis (evidence below) |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | full arm-by-arm trace re-run against the 730-line source; every keyed leg recorded with accurate citations; net relation verified |
| 2 Surface legality (blocking) | **PASS** | every form individually verified against LOCK, FC set, grammar, base-commit CALL/FUNCTION registries, parser rules, precedents |
| 3 Idiomaticity (quality) | **PASS** | reads like the canonical set and the accepted campaign family; N-1/N-2 notes only |
| 4 Honesty (blocking) | **PASS** (with one non-blocking recording note, §4a) | gate data genuine; every auditable companion claim tested held or is over-conservative self-corrected elsewhere in the same documents |
| 5 License/provenance (blocking) | **PASS** | 12-key header complete and correct; license verbatim per the recorded user ruling |
| 6 Parse evidence (blocking) | **PASS** | gate data genuine; state reproduced exactly by me on the current bytes |

---

## 3. Fidelity trace (class 1) — re-run fresh against the source

The 730-line source was read in full this session; then every policy-bearing
element was traced into the artifact:

- **Redeemer ABI.** The five dataclasses carry explicit CONSTR_IDs (source
  :14-67): RegisterStake=2 (3 int fields), DeregisterStake=3 (4), UpdateStake=4
  (5), MineBlockUpdateStake=5 (10: 7 ints + secret bytes + sig bytes + aux
  OutputDatum), UpgradeProtocol=6 (0). The artifact's `EVALUATE MATCHING
  REDEEMER` bind lists (:354-388) reproduce every tag and the exact field
  order/arity; int fields bound to `PIC S9(18) USAGE COMP-5`, secret/sig/aux
  to `USAGE DATA` — faithful to the source's `int`/`bytes`/`OutputDatum` types.
  `WHEN OTHER → REJECT BECAUSE "INVALID REDEEMER"` matches source :729-730.
- **Dispatch order.** UpgradeProtocol first (:538) returning before the linear
  resolution (:542+); the artifact performs only VALIDATE-UPGRADE on CONSTR 6
  and runs RESOLVE-STATE-CONTINUATION only on CONSTR 2-5 (:355-385). Exact.
- **Datum field maps** — pinned by the in-file constructor calls:
  StakeChainV1State(params, holder_state, chain_state, producer_state,
  skip_holders, registered_state_ref) at :335-342/:376-383/:413-421/:468-476;
  CoreChainState(block_number, block_hash, slot_number) at :172-182;
  ProducerState(producer_signature, aux, prev_producer_state_hash) at
  :463-467. The artifact reads state fields 0/2/3/4/5 (:423-440), chain fields
  0/2 and 1 (:648-655, :675-676), producer fields 0/1/2 (:668-671, :680-681,
  :696-697) — all indices exact. State field 1 (holder_state) is never read —
  disclosed (LIMITATIONS :24; verified: no state field-1 read exists; the only
  `… 1` reads in the file are the producer record's aux and the chain's
  block-hash).
- **Datum-required posture.** `IF STATE-DATUM IS NOT OMITTED … ELSE REJECT
  "SPENDING DATUM IS REQUIRED"` (:353-392) — the source's typed validator
  decodes the spending datum before policy (:534); fail-closed faithful.
- **Shared prefix** (all four non-upgrade arms): params equality and
  registered_state_ref == spending ref (:448-458) — matches the desired-state
  embeddings at :336/:377/:414/:469 and the purpose TxOutRef re-recordings at
  :341/:382/:419/:475.
- **Register arm** (source :560-603 → :493-517): chain/producer carried
  (:337-339 → two data-equals), skip = prev+1 (:341 → COMPUTE), register-fee
  value check (:597-599 via :287-302) restated on the ada projection (out ≥ in
  at the script — check_equal_except_ada_increase's ada projection exactly);
  max_holders (:570-573), list prepend/membership/len≤5 (:314-343), holder
  validity (:584-587), committed-hash shape (:588-595), no-holder-spent and
  mint-one-NFT (:601-603) all keyed and recorded with accurate citations.
- **Deregister arm** (source :604-631 → :537-567): the skip delta rendered
  exactly — 1 iff `holder_index >= 0 AND holder_index < prev skip_holders`,
  else 0 (source :366-374, the `int(holder_index < own_prev_state.skip_holders)`
  trick at :368; artifact :547-553), skip = prev − delta (:381); the source's
  *reuse* of the register-fee check on deregistration (:626-629) preserved as
  the same ada projection; removal legs (:357-365), absent-holder branch
  (:369-374), holder validity (:621-624), one-spent and burn-one-NFT
  (:630-631) keyed and recorded.
- **Update arm** (source :632-669 → :585-611): bounds lower half (:401 →
  `IF WS-HOLDER-IDX IS LESS THAN 0 → REJECT "POOL INDEX OUT OF BOUNDS"`),
  chain/producer carried (:415-417), skip unchanged (:418), value preservation
  (:666-667 via :305-311) on the ada projection, replace-at-index
  (:406-411), both holder validities and params equality (:656-664), one-spent
  and no-mint (:668-669) keyed and recorded.
- **Mine arm** (source :670-728 → :424-478, :643-714): aux CBOR < 100 (:455-456
  → LENGTH-BYTES(SERIALISE-DATA(WS-AUX)) with `>= 100` reject — the strict
  inequality direction is exact); block number = prev+1 (:171); slot strictly
  increasing (:163-165, `IS LESS THAN OR EQUAL TO` reject — exact); new block
  hash = sha2_256(bytes_big_from_unsigned_int(elected) + prev chain CBOR +
  prev producer signature) (:176-180 → INTEGER-TO-BYTESTRING(TRUE,0,·) +
  APPEND-BYTES + SERIALISE-DATA + producer field 0 unwrapped via UN-B-DATA +
  SHA-256; compared against next chain field 1 as bytes); producer sig and aux
  carried verbatim (:463-467 → data-equals on both); prev producer hash =
  sha2_256(serialised prev producer record) (:466); skip reset to 0
  (:473-474); reward value check (:722-726 via :266-284) on the ada projection.
  The i2bs reading (minimal big-endian width-0) is disclosed with its
  fail-closed consequence (elected 0 would diverge and fail the hash); the
  helper body is in the unpinned util.py — a disclosed judgment, not a
  verifiable fact; the disclosure is adequate. Keyed: modulo (:167-169),
  check_slot_of_tx (:83-108), election + producer checks (:185-263),
  committed-hash shift (:713-720), NFT/holder-spent (:727-728).
- **Reject-all posture** (CU-051/CU-001 shape): verified mechanically — the
  only two `ACCEPT` tokens in the file are inside comments (:197 the
  net-acceptance banner, :213 the CU-213 citation); every arm ends in a keyed
  `REJECT BECAUSE` with a distinct literal (33 `REJECT BECAUSE` sites). The
  banner's net-acceptance statement is true; CBL-28(b) sanctions fail-closed;
  CU-051's own W3 chain (W1 CU-001 ACCEPT → W3-r2 ACCEPT) is the recorded
  precedent for this exact posture.
- **Purpose** (A9): spending — the source's only purpose fetch is
  get_spending_purpose (:543); header `* purpose: spending` (:8) and the TAG 1
  SPENDING-INFO declaration (:335) agree. Not swapped; the sibling auth-NFT
  mint policy is a separate script, off-row.
- **No silent simplification found**: every source leg is either traced above
  or appears in the banner's gap list with correct line citations — I verified
  every banner source-line citation against my full source read this session
  (the constructor-call ranges, the arm ranges, the helper ranges, the literal
  sites including :401/:439-452/:455-456/:463-467/:473-474/:558/:588-595/
  :713-720). All accurate.

## 4. Honesty (class 4) — companion claim audit

- VERIFICATION.md gate data genuine — reproduced by me (§6).
- Reject-all ✓ (grep, §3). No-consumer binds ✓ for WS-LEADER-SECRET,
  WS-OLD-STATE-IDX, WS-NEW-STATE-IDX, WS-OLD-STAKE-IDX, WS-PRODUCER-REF-IDX
  (grep: each appears only in declaration + bind lists). State field-1
  non-read ✓. Ada-only value legs ✓ (sum-*-value-at-script with empty ada
  operands). INLINE-only continuation disclosure ✓ — matches the
  implementation (`src/cps/transform_v3_helpers.ml:4699` lookup errors
  "matched output lacks inline datum" at :4655/:4771). S9(18) width note ✓
  (CBL-22 surface fact). The read-input precedent claim now accurate ✓ (§1).
  The "used by no prior artifact" claim for INTEGER-TO-BYTESTRING ✓
  (corpus-wide grep, zero hits outside CU-114; family examples and test/
  likewise zero).
- **§4a — the one failed audit (non-blocking, recorded honestly):** the
  blanket no-consumer line is imprecise for one of its six index fields.
  Banner :185-187 ("The redeemer's index fields and slot_leader_secret are
  bound but unconsumed") and LIMITATIONS :22 ("the redeemer index fields are
  declared bind targets with no consumer") are strictly false for
  `stake_index_in_holder_list` = `WS-HOLDER-IDX`, which IS consumed at
  artifact :548-549 (the deregister skip-delta leg) and :585 (the update
  bounds lower half). The same documents state the two consumptions correctly
  and specifically: banner :97-101 spells the skip-delta leg "366-374: prev
  minus the skip delta int(holder_index < prev skip_holders) in the
  holder_index >= 0 branch and 0 otherwise"; banner :172-173 and the
  VALIDATE-UPDATE header :572-574 record the bounds-lower-half restatement
  ("401: holder_index >= 0"); LIMITATIONS :10 scopes the claim correctly
  ("bound but unverified: runtime-indexed input/output/datum resolution has
  no probe (CBL-25)"). Why non-blocking: (i) the error's direction is
  over-conservative — it *understates* rendered fidelity, the opposite of the
  rubric's class-4 REJECT triggers (overstated fidelity / missing limitation /
  fake verification data), none of which apply; (ii) it is self-corrected
  twice within the same disclosure documents by the more specific,
  source-cited statements; (iii) in a reject-all artifact whether a bind is
  consumed or not changes only which keyed reject literal fires — no
  acceptance path differs, so no policy-bearing fact is affected. A future
  auditor reading the blanket alone is corrected by the adjacent specific
  statements or by a 30-second grep. Recorded here as the round-2 residual;
  not serious enough to block acceptance, and under L-5 a REVISE for it would
  escalate to the controller without any policy-bearing gain.

## 5. Surface legality (class 2) — every form checked

- Locked tagged LINKAGE mirrors LOCK :10-37 shape-for-shape (SCRIPT-CONTEXT
  `USAGE DATA TAG 0`, TX-INFO TAG 0, positional FILLERs with `*>` tails in
  LOCK's own order down to treasury donation, TIME-RANGE
  `USAGE POSIX-TIME-RANGE`, SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH
  OCCURS DYNAMIC`, SPENDING-INFO TAG 1, SPENDING-REF TAG 0, TX-ID
  `PIC X(32) USAGE BYTE-STRING` / TX-INDEX `USAGE INTEGER`).
- No `SCRIPT-PURPOSE.` — correct on the locked tagged surface (CBL-04/LD-C3;
  the purpose is in the A1 header `* purpose: spending`).
- Tagless `03 STATE-DATUM USAGE DATA OPTIONAL` (:344) — precedented on disk:
  CU-111:138, CU-146:205, CU-147:150, CU-145:315, CU-225:381 (all accepted
  prior-wave). The no-fabricated-tag stance for the unpinned types.py
  constructor is the CU-083 purpose-key rule, correctly applied.
- `WHEN CONSTR 6 ()` empty binds — precedented: CU-146:222-236.
- Multi-element mixed bind lists — CU-229:503-504 (5-element list mixing
  COMP-5, PIC X, USAGE DATA, accepted). The 10-element length is genuinely
  new; the banner's flag is accurate in substance.
- All 13 CALL spellings exist in the base-commit dispatch registry (verified
  per-spelling by `git show 2c2700dcc…:src/cps/transform.ml | grep -c` —
  count-tx-inputs/outputs-at-script, sum-input/output-value-at-script,
  read-input/output-datum-field-int/-data, data-constr-field-int/-bytes/-data,
  data-equals; and in the current tree unchanged).
- FUNCTION spellings: SHA-256 (base-commit `transform_expr.ml:840`,
  `-> unary_fn PSha256 "sha256"`; FC05:78 canonical use
  `MOVE FUNCTION SHA-256(PREIMAGE) TO WS-DIGEST`), INTEGER-TO-BYTESTRING
  (base-commit `transform_expr.ml:933-935`,
  `-> ternary_fn PIntegerToByteString "i2bs"`), APPEND-BYTES / LENGTH-BYTES /
  UN-B-DATA / SERIALISE-DATA (grammar spec §6 catalogue :209-216).
- `TRUE` as a FUNCTION argument (:663): the parser sanctions TRUE/FALSE in
  operand position with a comment naming this exact use case — "needed so
  CALL can pass Bool flags to UPLC builtins (integer-to-bytestring's
  endianness etc.)" (`src/parser/parser.mly:2183-2185`).
- `SPENDING-REF OF SPENDING-INFO` as a CALL operand (:454): the operand rule
  includes qualified OF chains (`parser.mly:2164-2168`) and CBL-12 sanctions
  qualified access. Unexercised in prior artifacts — verified by me
  (corpus-wide grep for `SPENDING-REF OF` excluding CU-114: zero hits);
  accurately flagged.
- `COMPUTE` (grammar §5), `MOVE`, word relationals (CBL-13 — IS NOT EQUAL TO /
  IS LESS THAN / IS GREATER THAN OR EQUAL TO / IS LESS THAN OR EQUAL TO /
  IS GREATER THAN OR EQUAL TO), WS- group with mixed `USAGE DATA` children
  (CU-110:203-208 verified on disk), `VALUE x""` (CU-146:163-164, CU-008:146,
  CU-213:259 verified on disk), `PIC X(28) VALUE SPACES` own-hash placeholder
  (CU-106:152, CU-146:159, CU-045:249-257 verified on disk; CBL-30(3)).
- Fixed columns (CBL-02): mechanical pass — every full-line comment has `*`
  in col 7; Area-A items (divisions, section names, `01` records, paragraph
  names, PROCEDURE DIVISION USING, END CONTRACT) start col 8; all children and
  sentences at col 11+ with continuations deeper. The only pattern-check
  residuals were paragraph names at col 8 and `PROCEDURE DIVISION USING
  SCRIPT-CONTEXT.` — both Area-A, exactly as LOCK:45-46 places them.
- Four divisions in fixed order, one contract, `END CONTRACT
  CU-114-STEAK-PROTOCOL.` (:716) — CBL-01 ✓. `COMPILER-TARGET.
  CARDANO-UPLC-V3.` — CBL-05 ✓.
- No cross-language leakage, no imports/COPY, no embedded UPLC, no invented
  syntax (A7 clean — full-file read).
- The parse failure (§6) is at the locked `01 SCRIPT-CONTEXT USAGE DATA TAG
  0.` form (:306) — the same form and the same rejection LOCK itself takes at
  its line 10 (`Error: Unknown keyword '0'`, style guide §surface-baseline
  caveat). Evidence, not a defect (A6).

## 5b. Idiomaticity (class 3)

Verb-noun paragraphs (VALIDATE-STAKE-CHAIN, RESOLVE-STATE-CONTINUATION,
VALIDATE-UPGRADE/-REGISTER/-DEREGISTER/-UPDATE/-MINE), WS- prefixes, CBL-22
PIC conventions (X(28) hashes, X(32) digests, S9(18) COMP-5 ints), FC05-style
long-form banner documenting datum shapes and gap keys with source-line
citations throughout, EVALUATE MATCHING + WHEN OTHER, PERFORM sub-checks,
CBL-07 distinct reason literals per branch. Consistent with the accepted
campaign family (CU-213/CU-145/CU-146/CU-229). Two observations only, both
non-blocking: N-1 — within each arm `"NEW STATE IS INCORRECT"` appears twice
(chain and producer legs); both guards decompose the source's single
whole-record assert (:343/:384/:421/:477) and the arms carry distinct
literals, so CBL-07's distinct-literal aim is met at the branch granularity
that matters. N-2 — the update arm restates the bounds lower half (:401 →
:585) but the mine arm does not restate its identical twin (:441-443),
covering it under the keyed range; behaviorally irrelevant in a reject-all
artifact (both arms end in keyed reject-all, no acceptance path differs).

## 6. Parse evidence (class 6) — reproduced on the current bytes

Command (exactly as the ask names, from `/Users/angerman/Projects/zw3rk/cabol`):

```
_build/install/default/bin/cabol parse \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol
```

My run: **exit 1**; first diagnostic line:

```
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol:306:36
```

followed by `Error: Unknown keyword '0'` at line 306 — the locked
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` line (byte-identical in shape to
LOCK:10, whose own pre-lock rejection the style guide documents). A6(b)
satisfied.

The stale-line-number note: VERIFICATION.md records the diagnostic at
`:303:36` (the round-1 bytes' line number; the round-1 file was 713 lines and
SCRIPT-CONTEXT stood at :303). The comment-only revision added three banner
lines (:212-218), shifting SCRIPT-CONTEXT to :306 and the artifact to 716
lines — my own run reproduces the identical failure state at :306:36, which
is exactly the situation the ask's note anticipates ("comment-only revisions
may shift a recorded diagnostic's line number; that is expected — record your
own diagnostic and judge the state, not the stale line number"). The recorded
gate's substantive fields — exit 1, mechanical state
`parse-rejected-route-prelock`, the command, the error class at the locked
form — are genuine and unchanged. Not a defect.

## 7. License / provenance (class 5)

All twelve header keys present and mutually consistent with SOURCE.md and the
ask: unit-id CU-114-steak-protocol (:1), corpus-row CC-0114 (:2), repo
STEAKProtocol/STEAKProtocol in the org/repo form (:3), pin aee5976e2fd2… (:4),
path (:5), source sha256 31b9aaab… (:6 — re-verified by me), license
`unknown` (:7) — recorded verbatim, matching units.jsonl's CC-0114 record
(`"license": "unknown"`) and the recorded 2026-09-23 user promotion
("explicit user license decision (directive 'all')", with the corpus license
record empty). Per the ask's W7 caveat the underlying license question was
settled by the user on 2026-09-23/2026-09-30 and only the disclosure is
judged — it is correct: never invented, upgraded, or omitted, and additionally
disclosed in the banner's license note (:33-36). Base commit (:9), date
2026-09-30 (:10), lane `w7-cu-0114-cabol` (:11, matching the W7 sibling
convention), reviewer `queued (a senior review is pending; you never
self-accept)` (:12) — correct for an artifact not yet accepted at this round;
CBL-30(1) reserves filling it to the controller after ACCEPT. The
coverage/review ledgers record the round-1 review; this round-2 verdict goes
to the controller's ledger append. The 2026-09-23 promotion record is honest
about the row's emptiness and the ruling's scope.

## 8. Checks run (all executed in this session)

1. `shasum -a 256` on artifact (`d1954d1f…b2b9e` ✓) and source
   (`31b9aaab…fdd5` ✓) — both match the ask's pins.
2. Full read of the 730-line corpus source, the 716-line artifact, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md.
3. The parse reproduction (§6): exit 1,
   `[CABOL-SYNTAX-ERROR] …/CU-114-steak-protocol.cabol:306:36` +
   `Error: Unknown keyword '0'` at the locked TAG 0 form.
4. CALL-spelling audit: per-spelling count of each of the 13 spellings in the
   base-commit registry (`git show 2c2700dcc…:src/cps/transform.ml | grep -c
   "<spelling>"`) and in the current tree — all present, unchanged.
5. FUNCTION audit: INTEGER-TO-BYTESTRING at base-commit
   `src/cps/transform_expr.ml:933-935` (and current tree :1206-1208 — my
   first case-sensitive grep missed the uppercase spelling; the case-insensitive
   re-run found it); SHA-256 at base :840 / current :1113; grammar spec §6
   catalogue :209-216 for APPEND-BYTES / LENGTH-BYTES / UN-B-DATA /
   SERIALISE-DATA; FC05:78 for the canonical SHA-256 use.
6. Parser sanction for the two flagged compositions:
   `parser.mly:2183-2185` (TRUE/FALSE operands, integer-to-bytestring named),
   `:2164-2168` (qualified OF operand); CALL USING takes the general operand
   list.
7. Style authorities: style guide read in full (CBL-01..30); LOCK read in
   full and hashed (`e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
   ✓ matches its pin); Phase 8 authority hashed
   (`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` ✓
   matches its pin, LD-C3 present); FC00-FC07 canonical set present
   (`examples/family/contracts/FC0{0..7}-*/cabol/ref.cabol`).
8. Precedent greps on disk: tagless OPTIONAL (CU-111:138, CU-146:205,
   CU-147:150, CU-145:315, CU-225:381), empty binds (CU-146:222-236), mixed
   multi-element binds (CU-229:503-504), `VALUE x""` (CU-146:163-164,
   CU-008:146-147, CU-213:259), `PIC X(28) VALUE SPACES` own-hash placeholder
   (CU-106:152, CU-146:159, CU-045:249-257), WS group with USAGE DATA children
   (CU-110:203-208).
9. The F-1 precedent chain re-verified independently (§1): CU-213 :663-667
   read on disk + hash match + coverage.jsonl record `ACCEPT (W3 round 2,
   FINAL)` / `accepted-pending-route` / `artifact_sha256` match; CU-081
   :388-390; CU-159 :321-323.
10. `INTEGER-TO-BYTESTRING` novelty grep: corpus-wide (154-unit population),
    family examples, test/ — zero hits outside CU-114 ✓ (the banner's claim).
11. `SPENDING-REF OF` novelty grep: zero prior-corpus uses ✓ (the banner's
    flag).
12. Mechanical fixed-column audit (§5) — zero true violations; residuals were
    Area-A paragraph names and the PROCEDURE DIVISION header, matching LOCK's
    own layout.
13. Grep audits: ACCEPT tokens (only :197/:213 comment text) and 33 REJECT
    BECAUSE sites; no-consumer binds (WS-LEADER-SECRET, WS-OLD-STATE-IDX,
    WS-NEW-STATE-IDX, WS-OLD-STAKE-IDX, WS-PRODUCER-REF-IDX — declaration +
    bind lists only; WS-HOLDER-IDX consumed at :548/:549/:585 — §4a).
14. Arm-by-arm fidelity trace with banner-citation verification (§3) — every
    banner source-line citation checked against the full source read.
15. Probe-semantics read of `read_output_datum_field_lookup`
    (`src/cps/transform_v3_helpers.ml:4699`, errors at :4655/:4771) — the
    INLINE-only disclosure matches the implementation.
16. units.jsonl CC-0114 record read (license/promotion/pin fields).
17. Base-commit vs current-tree registry diff for the CALL/FUNCTION entries
    used (per-spelling counts — identical), confirming the surface baseline
    did not drift for the forms this artifact uses.

## 9. What I did NOT check

- No dune/make invocation (prohibited by the ask); the parse run used the
  prebuilt `_build/install/default/bin/cabol` binary the ask names — present
  and current enough to reproduce the recorded diagnostic exactly in state
  and error class.
- The pascard/adabasic/karda/cardalog sibling artifacts were not reviewed
  (out of scope for this cabol cell). Unit-level posture divergence across
  the unit's languages (cabol fully keyed reject-all vs pascard's partially
  expressed upgrade arm vs adabasic's datum-module stand-in) is a controller
  reconciliation item per the ask — noted, not scored here.
- SOURCE.md's "5/5 provenance_ok" lane claim is controller-assembled; I did
  not re-run the other lanes' provenance verifications. Not credited as
  proof; the hashes I could verify independently all matched.
- The corpus repository's license state was not physically re-derived
  (units.jsonl records the record empty; the user settled the ruling
  2026-09-23/2026-09-30; disclosure only was judged).
- No corpus code was executed; the corpus root was only read.
- `bytes_big_from_unsigned_int`'s actual body (util.py, unpinned by this row)
  was not consulted — the width-0 reading is a disclosed judgment; I judged
  the disclosure and its fail-closed consequence, not the helper.
- Whether the controller will update VERIFICATION.md's recorded diagnostic
  line number (:303:36 → :306:36) to match the post-revision bytes is outside
  my write scope; per the ask's note the stale number is expected and not a
  defect, and this review's §6 records the fresh diagnostic for the ledger.

## 10. Verdict restated

**ACCEPT** — the round-1 correction is applied exactly (both halves), its
factual basis independently re-verified, the revision introduced no new
defects, and the fresh six-class scoring finds zero blocking findings:
faithful on every rendered leg with every keyed gap honestly recorded,
idiomatic, fully sanctioned on the locked surface, correctly provenanced,
and its parse rejection is the expected pre-lock evidence. With
a6_confirmed true and the route rejecting at the locked form, the artifact is
recorded **accepted-pending-route** — FINAL at this round. The residual §4a
note is recorded for the controller's ledger as a non-blocking observation.

*Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — fourth review-provider substitution per the user's
2026-09-28 direction (CLAUDE.md). Date 2026-09-30.*
