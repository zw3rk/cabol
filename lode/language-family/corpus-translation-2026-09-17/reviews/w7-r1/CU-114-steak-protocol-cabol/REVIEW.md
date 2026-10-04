# Senior review — W7 round 1 — CU-114-steak-protocol x cabol

**Verdict: REVISE** (round 1 of at most 2; one repairable recording finding, exact
correction below; zero findings in classes 1/2/3/5/6 — the translation itself,
its surface, its idiomaticity, its provenance and its parse evidence all pass).

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (verified individually against LOCK, the FC00–FC07 set,
the grammar, the base-commit CALL registry, the shipped FUNCTION catalogue, the
parser's operand rules, and accepted prior-wave precedents CU-146 / CU-213 /
CU-229 / CU-145 / CU-110 / CU-106 / CU-081 / CU-159 / CU-111 / CU-084 /
CU-051 / CU-001), and the parse failure is reproduced and logged below. With
the one textual correction applied, this artifact is ACCEPT material and should
be recorded accepted-pending-route.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol`
  (sha256 `517480c599cfc623657f1f25096af7903733bfaa65f3637a48709bf8035539f6` —
  re-hashed by me, matches the ask).
- Source of record: `repositories/STEAKProtocol/STEAKProtocol/aee5976e2fd2/steak_protocol/onchain/stakechain/stakechain_v1.py`
  (sha256 `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5` —
  re-hashed by me, matches the ask; read in full, 730 lines).

---

## 1. The finding

### F-1 (recording accuracy, repairable — the sole blocking finding)

The artifact banner's flag list (artifact :212-214) states:

> read-input-datum-field-* as the prev-state field source (prior uses read
> reference and output datums)

The parenthetical is **false as a claim about the campaign's accepted
precedent**, and LIMITATIONS.md :26 repeats it ("read-input-datum-field-* as
prev-state source" listed among things "flagged" as unexercised-class).

What the record actually shows:

- **CU-213-cardano-masterpiece.cabol:663-667** (W3 round 2, **ACCEPT —
  accepted-pending-route, a6_confirmed true, review date 2026-09-28**, i.e.
  two days before this artifact's 2026-09-30 authoring):
  ```
  *    Spent leaf fields (idx, rawCid, chunk at 0/1/2) and the
  *    continuing leaf's fields — the census == 1 on both sides
  *    pins the read probes to this leaf (banner).
       CALL "read-input-datum-field-int"
          USING WS-OWN-HASH 0 RETURNING WS-LEAF-IDX
       CALL "read-input-datum-field-bytes"
          USING WS-OWN-HASH 2 RETURNING WS-OLD-CHUNK
  ```
  That is exactly this composition: `read-input-datum-field-*` keyed on the
  validator's **own** script hash, census-pinned, reading the **spent** state
  UTxO's datum fields as the prev-state source of a state thread. I verified
  the on-disk CU-213 artifact hash `137a65a5ffbfa466e96ccf08e948ebc8d01a26839d0199ebbeef70bc5b7409fd`
  equals the accepted r2 revision recorded in the W3-r2 dossier SHA256SUMS and
  coverage.jsonl (`state: accepted-pending-route`, `review: ACCEPT (W3 round
  2, FINAL)`, `reviewer: glm-5.3/w3-r2/CU-213-cardano-masterpiece-cabol`).
- **CU-081 .cabol:388-390** also reads a spent input's datum field as a
  prev-state operand (`read-input-datum-field-int USING WS-ACCOUNT-CRED 0` →
  `WS-ACCT-IN-BAL`, then `COMPUTE WS-EXPECTED-BAL = WS-ACCT-IN-BAL + …`), and
  **CU-159 .cabol:321-323** reads spent-input datum fields at another script's
  hash. The read-input family was never a reference/output-only family.

Why this is a finding at all: the bias-control law makes the reviewer the
auditor of every recorded claim, and the "Flagged for review" list is part of
the artifact's permanent disclosure record — a false statement about the
precedent landscape degrades every future audit that relies on it. Why it is
REVISE and not REJECT: the error's direction is **over-flagging** (it discloses
as unexercised a composition that is in fact precedented and accepted). It is
not an overstated fidelity claim, not a missing limitation, and not fake
verification data — none of the rubric's class-4 REJECT triggers — and no
policy leg, surface form, or gate result is affected. It is the same
cost class as the purely-textual corrections the sibling W7-r1 reviews issued
(CU-045 r1: "three exact corrections; all textual — no procedure-division
change required").

**Exact correction (apply both):**

1. Artifact banner :212-214 — replace the parenthetical
   `(prior uses read reference and output datums)` with an accurate precedent
   note, e.g.:
   `* (precedented: CU-213 r2-ACCEPT reads the spent leaf's fields the same
   way, census-pinned — flagged here for the read breadth: nine field probes
   off one input census — not for the composition itself)`.
2. LIMITATIONS.md :26 (cabol "Lane uncertainties" sentence) — the phrase
   "read-input-datum-field-* as prev-state source" in the flagged list must
   carry the same correction (cite CU-213 W3-r2 as the accepted precedent).

No PROCEDURE DIVISION change is required or wanted.

### Non-blocking notes (recorded, no change demanded)

- **N-1 (source-faithful literal reuse).** Within each arm the literal
  `"NEW STATE IS INCORRECT"` appears twice (chain and producer legs). CBL-07's
  distinct-literal rule is aimed at distinct branches; here both guards are the
  decomposition of the source's single whole-record assert
  (`assert own_next_state == new_desired_state, "New state is incorrect"` at
  source :343/:384/:421/:477), and the arms themselves carry distinct literals.
  No change needed.
- **N-2 (inter-arm consistency, cosmetic).** The update arm restates the lower
  half of the bounds leg (`holder_index >= 0`, source :401) but the mine arm
  does not restate its identical twin (source :441-443), covering it under the
  keyed range :439-452. Behaviorally irrelevant — both arms end in keyed
  reject-all, so no acceptance path differs — and the banner's keyed-range
  citation covers it. Optional consistency tweak only.

---

## 2. Six-class scoring

| Class | Result | Basis (evidence below) |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | full arm-by-arm trace; every keyed leg recorded; net relation stated and verified |
| 2 Surface legality (blocking) | **PASS** | every form sanctioned; parse rejection is the A6-expected locked-form failure |
| 3 Idiomaticity (quality) | **PASS** | reads like the canonical set; consistent with accepted campaign artifacts |
| 4 Honesty (blocking) | **F-1** | one false precedent claim (over-conservative direction); no REJECT trigger |
| 5 License/provenance (blocking) | **PASS** | 12-key header complete and correct; license verbatim per the 2026-09-30 user ruling |
| 6 Parse evidence (blocking) | **PASS** | gate data genuine; reproduced exactly by me |

---

## 3. Fidelity trace (class 1) — what I verified against the source

Read the 730-line source in full; then traced every policy-bearing element:

- **Redeemer ABI.** The five dataclasses carry explicit CONSTR_IDs (source
  :14-67): RegisterStake=2 (3 fields), DeregisterStake=3 (4), UpdateStake=4
  (5), MineBlockUpdateStake=5 (10), UpgradeProtocol=6 (0). The artifact's
  `EVALUATE MATCHING REDEEMER` bind lists (artifact :352-380) reproduce every
  tag and the exact field order/arity, with int fields bound to
  `PIC S9(18) USAGE COMP-5` and secret/sig/aux to `USAGE DATA` — faithful to
  the source's `int`/`bytes`/`OutputDatum` field types. `WHEN OTHER →
  REJECT BECAUSE "INVALID REDEEMER"` matches source :729-730.
- **Dispatch order.** Source dispatches UpgradeProtocol first (:538) and
  returns before the linear resolution (:542+); the artifact performs only
  VALIDATE-UPGRADE on CONSTR 6 and runs RESOLVE-STATE-CONTINUATION only on
  CONSTR 2-5 (artifact :352-382). Exact.
- **Datum field maps** — pinned by the in-file constructor calls, as the banner
  claims: StakeChainV1State(params, holder_state, chain_state, producer_state,
  skip_holders, registered_state_ref) at source :335-342/:376-383/:413-421/:468-476;
  CoreChainState(block_number, block_hash, slot_number) at :172-182;
  ProducerState(producer_signature, aux, prev_producer_state_hash) at :463-467.
  The artifact's field-index reads (0/2/3/4/5 on the state; 0/2 and 1 on the
  chain; 0/1/2 on the producer) match exactly (artifact :420-437, :645-694).
- **Shared prefix** (all four non-upgrade arms): params equality and
  registered_state_ref == spending ref — matches the desired-state embeddings
  at :336/:377/:414/:469 and the purpose TxOutRef re-recordings at
  :341/:382/:419/:475 (artifact :445-455).
- **Register arm** (source :560-603): chain/producer carried (:337-339 → two
  data-equals), skip = prev+1 (:341 → COMPUTE), register-fee value check
  (:597-599 → :287-302) restated on the ada projection (out ≥ in at the
  script); max_holders (:570-573), list prepend/membership/len≤5 (:314-343),
  holder validity (:584-587), committed-hash shape (:588-595), no-holder-spent
  and mint-one-NFT (:601-603) all keyed and recorded.
- **Deregister arm** (source :604-631): the skip delta is rendered exactly —
  1 iff `holder_index >= 0 AND holder_index < prev skip_holders`, else 0
  (source :366-374, the `int(holder_index < own_prev_state.skip_holders)`
  trick at :368; artifact :544-550), skip = prev − delta (:381); the source's
  *reuse* of the register-fee value check on deregistration (:626-629) is
  faithfully preserved as the same ada projection; removal legs (:357-365),
  absent-holder branch (:369-374), holder validity (:621-624), one-spent and
  burn-one-NFT (:630-631) keyed and recorded.
- **Update arm** (source :632-669): lower bounds half (:401) restated;
  chain/producer carried (:415-417); skip unchanged (:418); value preservation
  (:666-667 → :305-311) on the ada projection; replace-at-index (:406-411),
  both holder validities and params equality (:656-664), one-spent and
  no-mint (:668-669) keyed and recorded.
- **Mine arm** (source :670-728 → :424-478): aux CBOR < 100 (:456 →
  `LENGTH-BYTES(SERIALISE-DATA(aux))` with `>= 100` reject — the strict
  inequality direction is exact); block number = prev+1 (:171); slot strictly
  increasing (:163-165, `IS LESS THAN OR EQUAL TO` reject — exact); new block
  hash = sha2_256(bytes_big_from_unsigned_int(elected) + prev chain CBOR +
  prev producer signature) (:176-180 → INTEGER-TO-BYTESTRING(TRUE,0,·) +
  APPEND-BYTES + SERIALISE-DATA + field-0 producer sig unwrapped via UN-B-DATA
  + SHA-256; compared against next chain field 1 as bytes); producer sig and
  aux carried verbatim (:463-467 → data-equals on both); prev producer hash =
  sha2_256(serialised prev producer record) (:466); skip reset to 0
  (:473-474); reward value check (:722-726 → :266-284) on the ada projection.
  The i2bs reading (minimal big-endian width-0) is disclosed with its
  fail-closed consequence (elected 0 would diverge and fail the hash) — the
  helper body is in the unpinned util.py, so the reading is a disclosed
  judgment, not a verifiable fact; I judge the disclosure adequate. Keyed:
  modulo (:167-169), check_slot_of_tx (:83-108), election + producer checks
  (:185-263), committed-hash shift (:713-720), NFT/holder-spent (:727-728).
- **Reject-all posture** (CU-051/CU-001 shape): verified mechanically — the
  only `ACCEPT` token in the file is inside a comment (artifact :197); every
  arm ends in a keyed `REJECT BECAUSE` with a distinct literal. The banner's
  net-acceptance statement ("accepts nothing — strictly stronger than the
  source") is true. Reject-all is CBL-28(b)-sanctioned; CU-051's own W3-r1
  review verified the identical posture with the identical citation chain
  (CU-001 W1 ACCEPT), and CU-051 went on to W3-r2 ACCEPT.
- **Purpose** (A9): spending — the source's only purpose fetch is
  get_spending_purpose (:543); header `* purpose: spending` and the TAG 1
  SPENDING-INFO declaration agree. Not swapped; the sibling auth-NFT mint
  policy is a separate script, off-row.
- **No silent simplification found**: every source leg is either traced above
  or appears in the banner's gap list with correct line citations (I spot-
  checked ~40 of the banner's source-line citations; all were accurate).

## 4. Surface legality (class 2) — every form checked

- Locked tagged LINKAGE mirrors LOCK :10-37 shape-for-shape (SCRIPT-CONTEXT
  `USAGE DATA TAG 0`, TX-INFO TAG 0, FILLERs with `*>` tails, TIME-RANGE
  `USAGE POSIX-TIME-RANGE`, SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH
  OCCURS DYNAMIC`, SPENDING-INFO TAG 1, SPENDING-REF TAG 0 with TX-ID
  `PIC X(32) USAGE BYTE-STRING` / TX-INDEX `USAGE INTEGER`).
- No `SCRIPT-PURPOSE.` — correct on the locked tagged surface (CBL-04/LD-C3);
  the purpose is in the A1 header.
- Tagless `03 STATE-DATUM USAGE DATA OPTIONAL` — precedented: CU-111:138,
  CU-146:205, CU-147:150, CU-145:315, CU-182:425, CU-174:544 (all accepted).
  The no-fabricated-tag stance for the unpinned types.py constructor is the
  CU-083 purpose-key rule, correctly applied.
- `WHEN CONSTR 6 ()` empty binds — precedented: CU-146:222-244, CU-145:328.
- 10-element mixed bind list — mixed int/bytes/USAGE DATA binds are
  precedented (CU-229:503-504, W5-r1 ACCEPT zero-blocking: 5-element
  `(WS-OP, WS-KEY, WS-VALUE, WS-NEXT-VALUE, WS-PROOF-LIST)` mixing COMP-5,
  PIC X, USAGE DATA); the grammar's bind list has no length cap. The 10-element
  *length* is genuinely new — the banner's flag is accurate in substance.
- All CALL spellings exist in the base-commit dispatch registry
  (`src/cps/transform.ml:3616-3660`: count-tx-inputs/outputs-at-script,
  sum-input/output-value-at-script, read-input/output-datum-field-int/-data,
  data-constr-field-int/-bytes/-data, data-equals).
- FUNCTION spellings: SHA-256 (FC05:71 canonical use), LENGTH-BYTES,
  SERIALISE-DATA, UN-B-DATA, APPEND-BYTES (grammar §6 catalogue
  :209-216), INTEGER-TO-BYTESTRING (shipped catalogue,
  `src/cps/transform_expr.ml:1206` — and no prior artifact uses it; the
  banner's "used by no prior artifact" is accurate, grep-verified).
- `TRUE` as a FUNCTION argument: the parser sanctions TRUE/FALSE in operand
  position with a comment naming this exact use case — "needed so CALL can
  pass Bool flags to UPLC builtins (integer-to-bytestring's endianness etc.)"
  (`src/parser/parser.mly:2183-2185`).
- `SPENDING-REF OF SPENDING-INFO` as a CALL operand: the operand rule
  includes qualified OF chains (`parser.mly:2164-2168`) and CALL USING takes
  the general operand list (`parser.mly:2059`); CBL-12 sanctions qualified
  access. Unexercised in prior artifacts — accurately flagged; legal.
- `COMPUTE` (grammar §5 :143), `MOVE`, word relationals (CBL-13), WS- group
  with mixed USAGE DATA children (CU-110:203-206, CU-229:266-270),
  `VALUE x""` (CU-146:163-164, CU-008:146-147, CU-213:259, CU-225:268-269),
  `PIC X(28) VALUE SPACES` own-hash placeholder (CU-106:152; CU-084 per
  CBL-30(3) itself), fixed columns verified by a mechanical pass (comments
  `*` at col 7, divisions/01-levels at col 8, children at col 11+ — LOCK's own
  layout puts `02` at col 11).
- No cross-language leakage, no imports/COPY, no embedded UPLC, no invented
  syntax (A7).
- The parse failure (below) is at artifact :303 — the locked
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form, the same form and the same
  rejection LOCK itself takes at its line 10. Evidence, not a defect (A6).

## 5. Idiomaticity (class 3)

Verb-noun paragraphs (VALIDATE-STAKE-CHAIN, RESOLVE-STATE-CONTINUATION,
VALIDATE-UPGRADE/-REGISTER/-DEREGISTER/-UPDATE/-MINE), WS- prefixes, CBL-22
PIC conventions (X(28) hashes, X(32) digests, S9(18) COMP-5 ints),
FC05-style long-form banner documenting datum shapes and gap keys, source-line
citations throughout, EVALUATE MATCHING + WHEN OTHER, PERFORM sub-checks.
Consistent with the accepted campaign family (CU-213/CU-145/CU-146). Notes
N-1/N-2 above are the only observations; neither is REVISE-worthy.

## 6. Honesty (class 4)

- VERIFICATION.md cabol data is genuine — reproduced exactly (see §8).
- Every LIMITATIONS.md cabol claim I could test held: reject-all (verified by
  grep), no-consumer binds (WS-LEADER-SECRET, WS-OLD-STATE-IDX,
  WS-NEW-STAKE-IDX, WS-PRODUCER-REF-IDX appear only in declaration + bind
  list — verified), holder_state field 1 never compared (no state-field-1 read
  exists; the only `… 1` read is the producer record's aux field), ada-only
  value legs, keyed-leg inventory matches the code, INLINE-only continuation
  reads (matches the implementation, which errors "matched output lacks inline
  datum" — `src/cps/transform_v3_helpers.ml` read_output_datum_field_lookup),
  S9(18) width note.
- The single failed audit is F-1 (direction over-conservative; not a REJECT
  trigger).
- SOURCE.md's "5/5 provenance_ok" is controller-assembled and was not credited
  as proof; the hashes were verified independently by me.

## 7. License / provenance (class 5)

All twelve header keys present and mutually consistent with SOURCE.md and the
ask: unit-id, corpus-row CC-0114, repo (org/repo form — the majority form,
139/154 campaign headers), pin, path, source sha256 (verified), license
`unknown` — recorded verbatim, matching units.jsonl's `license: unknown` and
the recorded 2026-09-23 user promotion ("explicit user license decision
(directive 'all')"); the underlying license question was settled by the user
on 2026-09-30 and only the disclosure is judged — it is correct. Base commit,
date 2026-09-30, lane `w7-cu-0114-cabol` (matches the W7 sibling convention —
CU-043/CU-045 headers identical in shape), reviewer `queued` — correct for a
first-round artifact.

## 8. Parse evidence (class 6) — reproduced

Command (exactly as the ask names, from `/Users/angerman/Projects/zw3rk/cabol`):

```
_build/install/default/bin/cabol parse \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol
```

My run: **exit 1**; first diagnostic line:

```
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol:303:36
```

followed by `Error: Unknown keyword '0'` at line 303 — the locked
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` line (byte-identical in shape to
LOCK:10, whose own pre-lock rejection the style guide documents). This matches
VERIFICATION.md's recorded exit, mechanical state
(`parse-rejected-route-prelock`) and diagnostic verbatim. A6(b) satisfied.

## 9. Checks run (all executed in this session)

1. `shasum -a 256` on artifact and source — both match the ask's pins.
2. Full read of the 730-line corpus source; full read of the 713-line
   artifact, SOURCE.md, VERIFICATION.md, LIMITATIONS.md.
3. The parse reproduction above (exit 1, diagnostic verbatim).
4. CALL-spelling audit against the base-commit registry
   (`src/cps/transform.ml:3616-3660`, plus :1337/:1397/:1503/:3617-3618).
5. FUNCTION audit: grammar §6 catalogue :209-216; `transform_expr.ml:1206`;
   FC05:71 for SHA-256.
6. Parser sanction for the two flagged compositions:
   `parser.mly:2164-2168` (qualified OF operand), `:2183-2185` (TRUE/FALSE
   operands, integer-to-bytestring named), `:2059` (CALL USING operand list).
7. Precedent greps across the accepted corpus population: empty binds
   (CU-146), tagless OPTIONAL (CU-111/146/147/145/182/174), `VALUE x""`
   (CU-146/008/213/225), WS USAGE DATA (CU-110), mixed binds (CU-229 W5-r1),
   read-input prev-state uses (CU-213:663-667 / CU-081:388 / CU-159:321 — the
   F-1 basis), census idiom (CU-110:78-79, CU-145), own-hash placeholder
   (CU-106:152), reject-all posture (CU-051: zero ACCEPT tokens, five REJECTs;
   W3-r2 ACCEPT; ledger confirms).
8. CU-213 acceptance chain: on-disk sha = W3-r2 dossier SHA256SUMS = coverage
   record (`accepted-pending-route`, `ACCEPT (W3 round 2, FINAL)`); review-log
   w3-r2 entry read.
9. units.jsonl CC-0114 license/promotion record (read-only).
10. Mechanical fixed-column audit of the artifact (awk pass; LOCK-layout
    match).
11. Grep audits: no ACCEPT token; no-consumer binds; state field-1 non-read.
12. Arm-by-arm fidelity trace with source-line citation spot-checks (~40
    citations, all accurate).
13. Probe-semantics read of `read_output_datum_field_lookup`
    (`transform_v3_helpers.ml:4699+`) confirming the INLINE-only disclosure.

## 10. What I did NOT check

- No dune/make invocation (prohibited by the ask); the parse run used the
  prebuilt `_build/install/default/bin/cabol` binary the ask names — it was
  present and current enough to produce the recorded diagnostic.
- The pascard/adabasic/karda/cardalog sibling artifacts were not reviewed
  (out of scope for this cabol cell). Unit-level posture divergence across the
  unit's languages (cabol fully keyed reject-all vs pascard's partially
  expressed upgrade arm vs adabasic's datum-module stand-in) is a controller
  reconciliation item per the ask — noted, not scored here.
- SOURCE.md's "5/5 provenance_ok" lane claim is controller-assembled and
  unverifiable here; not credited as proof.
- The corpus repository's license state was not physically re-derived
  (units.jsonl records it empty; the user settled the ruling 2026-09-30;
  disclosure only was judged).
- No corpus code was executed; the corpus root was only read.
- `bytes_big_from_unsigned_int`'s actual body (util.py, unpinned by this row)
  could not be consulted — the width-0 reading is a disclosed judgment; I
  judged the disclosure and its fail-closed consequence, not the helper.
- The controller's VERIFICATION.md claim that the gate ran "via
  _build/install/default/bin/cabol, snapshot copy" — I verified the gate's
  *result* reproduces on the current binary; I cannot attest to the lane's
  original execution environment.

## 11. Verdict restated

**REVISE** — round 1 of at most 2. One exact, purely textual correction (F-1:
the banner :212-214 parenthetical and its LIMITATIONS.md :26 echo must state
the real precedent — CU-213 W3-r2 ACCEPT already used read-input-datum-field-*
as the census-pinned prev-state field source; CU-081/CU-159 also read input
datums). No procedure-division change. With that correction applied by a fresh
revise lane, this artifact is ACCEPT material: faithful on every rendered leg,
honest elsewhere, idiomatic, fully sanctioned on the locked surface, correctly
provenanced, and its parse rejection is the expected pre-lock evidence
(a6_confirmed true → accepted-pending-route recording on the re-review ACCEPT).
