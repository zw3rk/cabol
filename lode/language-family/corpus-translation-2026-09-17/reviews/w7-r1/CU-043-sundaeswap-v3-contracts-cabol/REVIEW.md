# REVIEW — W7 round 1 — CU-043-sundaeswap-v3-contracts × cabol

- **Verdict: REVISE**
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned;
  the route parse failure is reproduced and logged below. The defects found are
  wrong *usages* of sanctioned forms — semantic errors — not unsanctioned syntax.)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 r1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol`
  (1013 lines; sha256 verified below).
- Corpus source of record: `validators/pool.ak` @ SundaeSwap-finance/sundae-contracts
  `be33466b7dbe0f8e6c0e0f46ff23737897f45835` (871 lines; read IN FULL; sha256
  verified below). Sibling facts audited read-only: `lib/types/pool.ak`,
  `lib/types/settings.ak`, `lib/shared.ak`.

---

## Findings

### F1 — class 1 (fidelity, blocking): TX-INPUTS element shape misread in DERIVE-POOL-IDENTITY

The artifact treats each element of TX-INPUTS as a bare TxOutRef and reads its
fields directly as tx-id bytes and index int:

- `CU-043…cabol:640` `MOVE FUNCTION HEAD-LIST(TX-INPUTS) TO WS-FIRST-INPUT`
- `CU-043…cabol:641-644` `CALL "data-constr-field-bytes" USING WS-FIRST-INPUT 0
  RETURNING WS-FIRST-TXID` / `CALL "data-constr-field-int" USING WS-FIRST-INPUT
  1 RETURNING WS-FIRST-IDX`
- Banner claim enabling this: `CU-043…cabol:293-296` "TxOutRef-element reads of
  TX-INPUTS (the V3 wire serves inputs as output references; the element shape
  is the locked SPENDING-REF form)".

The source itself disproves the banner's parenthetical: `pool.ak:366-367`
`first_input.output_reference.output_index` and `pool.ak:386-387`
`first_input.output_reference.transaction_id |> bytearray.concat(#"23")` —
input elements are records with an `output_reference` field (Aiken
`Input { output_reference, output }`, imported at `pool.ak:12`; the manage
validator likewise does `pool_input.output` at `pool.ak:729-730`). On the wire
the element is a Constr whose **field 0 is** the OutputReference; the locked
SPENDING-REF shape (`test/family/locked_fc01/family_vesting_claim.cabol:34-37`,
Constr 0 [TX-ID, TX-INDEX]) applies to that nested field, not to the element.
As written, `data-constr-field-bytes(elem, 0)` demands a B node where a Constr
sits → decode failure → CreatePool rejects everything (fail-closed by bug, and
the derived identity is wrong in any case).

**Exact correction:** insert
`CALL "data-constr-field-data" USING WS-FIRST-INPUT 0 RETURNING WS-FIRST-OUTREF`
(declare `05 WS-FIRST-OUTREF USAGE DATA.`) and read
`data-constr-field-bytes WS-FIRST-OUTREF 0` / `data-constr-field-int WS-FIRST-OUTREF 1`;
correct the banner's wire claim accordingly.

### F2 — class 1 (fidelity, blocking): pool-id hash preimage built in reversed byte order

Source `pool.ak:386-391`:
`transaction_id |> bytearray.concat(#"23") |> bytearray.concat(first_input_index)`
— Aiken pipe-left and `concat(a,b) = a ++ b` give preimage =
**txid ++ '#' ++ index-byte**.

The artifact (`CU-043…cabol:663-666`) builds it with two cons prepends:
`cons-bytestring(35, WS-FIRST-TXID)` = `'#' ++ txid`, then
`cons-bytestring(WS-FIRST-IDX, …)` = **index ++ '#' ++ txid** — reversed.
(consByteString semantics: `src/backend/eval_reference.ml:663-678`, integer byte
prepended to the bytestring; the accepted CU-113 spelling `cons-bytestring 119
WS-TOKEN-NAME` for `b"w" + token_name` confirms the byte-first order,
`CU-113…cabol:210-212`.) The banner's own stated intent
(`CU-043…cabol:145-147` "preimage tx-id ++ 0x23 ++ index-byte built by two
cons-bytestring prepends") is not realizable by two prepends. blake2b over a
reversed preimage yields a different identifier → all derived token names and
the datum-identifier leg key on the wrong pool id.

**Exact correction:** build in source order with appends, e.g.
`WS-IDX-BYTE = cons-bytestring(WS-FIRST-IDX, WS-EMPTY)` and
`WS-HASH-BYTE = cons-bytestring(35, WS-EMPTY)` (`05 WS-EMPTY PIC X(1) VALUE x"".`,
the accepted CU-008:151 shape), then
`WS-PREIMAGE = APPEND-BYTES(WS-FIRST-TXID, APPEND-BYTES(WS-HASH-BYTE, WS-IDX-BYTE))`.

### F3 — class 1 (fidelity, blocking): SLICE-BYTES argument order inverted at the call site

`CU-043…cabol:668`: `MOVE FUNCTION SLICE-BYTES(WS-BLAKE-32, 4, 28) TO
WS-NEW-POOL-ID` puts the bytestring in the **start** position. The compiler
wires the three operands positionally to UPLC sliceByteString
(`src/cps/transform_expr.ml:1141-1143` → `PSliceByteString`; the reference
evaluator expects `start:int, length:int, bytestring` and errors otherwise —
`src/backend/eval_reference.ml:690-707`). Accepted precedents all spell it
`(start, length, bytes)`: CU-060 `.cabol:258` `SLICE-BYTES(0, 4, …)`, `:293-297`;
CU-228 `.cabol:266` `SLICE-BYTES(WS-OFF-1, 32, WS-PROOF)`; CU-229 passim; CU-213
passim. The artifact's own banner states the correct order
(`CU-043…cabol:288-290` "arg order (start, length, bytes — the Plutus
sliceByteString order)") and its call-site comment says "SLICE-BYTES (start 4,
length 28)" (`:659-661`) — the call contradicts both.

**Exact correction:** `MOVE FUNCTION SLICE-BYTES(4, 28, WS-BLAKE-32) TO
WS-NEW-POOL-ID`.

### F4 — class 4 (records accuracy, revise): "no corpus precedent" claim for SLICE-BYTES is false

`CU-043…cabol:288-290` and `LIMITATIONS.md:23` claim the SLICE-BYTES argument
order has "no corpus precedent". Counter-evidence (found this session): CU-060,
CU-213 (accepted W3 r2), CU-228, CU-229 all use `SLICE-BYTES(start, length,
bytes)` — my cross-tab over `coverage.jsonl` + the artifact corpus counts 5
total users, 4 in ACCEPTED cells. The false "no precedent" claim masked the
very check that would have caught F3. Not fabricated verification data (the
parse/sha data are genuine and reproduced), so REVISE-level, not REJECT — but
the claim must be corrected, not repeated into r2.

### F5 — class 4 (records accuracy, revise): sibling CU-115 described as "flagged-and-accepted"

`CU-043…cabol:296-297` "data-equals on whole Address payloads (the CU-115
flagged-and-accepted idiom)"; same phrasing in `LIMITATIONS.md:23`. CU-115
cabol is `authored-pending-review / queued (W7 r1)` in
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` and has no dossier under
`reviews/w7-r1/` — it is **not** accepted. (Same-wave CU-128 and CU-083,
also cited in the banner as idiom sources, are likewise unaccepted; CU-110,
CU-213, CU-104, CU-113, CU-053, CU-145, CU-008, CU-010, CU-084, CU-086 — also
cited — ARE accepted, so the citations are not wholly hollow.) Reword to
"flagged, pending review" or re-anchor the idiom on an accepted cell (data-equals
is attested by accepted CU-008/CU-132/CU-145/CU-088).

### F6 — non-blocking, controller reconciliation item: unit-level subject divergence

SOURCE.md's per-language purpose fields show cabol rendering the **minting**
boundary while pascard/adabasic/karda/cardalog render **spending** (or
reject-all). The cabol cell's own subject disclosure is thorough and honest
(banner `CU-043…cabol:31-81`; LIMITATIONS §cabol), so per the review
instructions this is a unit-level reconciliation item for the controller
(CBL-29 consistency), not a per-cell defect.

### F7 — non-blocking citation nit

Banner `CU-043…cabol:155-156` cites "CU-008/CU-115 spelling at PIC X(4)" for
x-literals; CU-008 actually uses `PIC X(1) VALUE x""` (CU-008 `.cabol:146-151`).
The `PIC X(4) VALUE x"…"` precedent is CU-059 `.cabol:426-428` and CU-060
`.cabol:171` — the form itself is attested; fix the citation in r2.

---

## What was verified clean (evidence)

- **Hashes:** `shasum -a 256` → artifact
  `335b51c9a3d1d39a483db072b9f2ab4e9b0aa4130137a90cbbcf72dc5ceeeb60`, source
  `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a` — both
  match the ask's pins.
- **Parse gate reproduced:** `_build/install/default/bin/cabol parse <artifact>`
  from the repo root → exit **1**, first diagnostic
  `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol:443:36`
  (`Unknown keyword '0'` on the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
  line) — byte-identical to VERIFICATION.md's recorded diagnostic, exit and
  mechanical state. The rejected form is the CBL-09/LD-C3 locked form (LOCK:10
  fails the same way per style-guide §A6), so the failure is evidence, not a
  defect.
- **Surface legality (A3):** every form used is attested by LOCK, the grammar,
  the compiler dispatch table, and/or accepted cells — cross-tabulated this
  session (accepted-user counts): `USAGE DATA TAG` 127, `EVALUATE MATCHING` 87,
  `value-of-mint-asset` 26, `count-tx-outputs-at-script` 43,
  `sum-output-value-at-script` 40, `read-output-datum-field-*` 42,
  `read-reference-input-datum-field-*` 6 (CU-159/CU-225/CU-132/CU-027),
  `data-constr-*` 28, `data-equals` 23, `cons-bytestring` 5, `blake2b` 13
  (dispatch `src/cps/transform.ml:3559` maps `"blake2b"` → `PBlake2b_256`,
  confirming the banner's claim), `APPEND-BYTES` 6, `SLICE-BYTES` 4,
  `INDEX-BYTES` 5, `HEAD-LIST`/`TAIL-LIST` 4, `LT-BYTES` 1 (CU-053, accepted),
  `EQUALS-BYTES` 29, `SERIALISE-DATA`+128-nil-sentinel walk (exact CU-213:330-331,511-515
  idiom), `LENGTH-BYTES` 7, `CURRENT-POLICY-ID` 15 (compiler-bound,
  `src/cps/transform.ml:4875`; CU-104:142-143,155 is the accepted MINTING-INFO
  TAG 0 + POLICY-SYMBOL shape), `value-of-output-asset` 2 accepted users
  (CU-016/CU-020) with the compiler pinning `(N:int-literal, policy, name)`
  (`src/cps/transform.ml:2650-2678`) — the artifact's literal-first call matches.
  Inline arithmetic in relationals is grammar-sanctioned
  (`docs/CABOL - Formal Grammar Specification.md:161,194`).
  `PIC X(4) VALUE x"…"` attested (CU-060:171); `VALUE SPACES` placeholder is the
  CBL-30(3)/CU-084 spelling; `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER"`
  per FC04/CBL-04; no SCRIPT-PURPOSE on the tagged LINKAGE per CBL-04.
  Columns, banner, divisions, END CONTRACT, WHEN OTHER, distinct REJECT
  reasons: all per CBL-01..CBL-23.
- **Fidelity of the rendered mint arms, leg by leg** (source read in full):
  - PoolMintRedeemer tags MintLP=0/CreatePool=1/BurnPool=2 and field orders —
    verified against `lib/types/pool.ak:64-88`.
  - PoolDatum consumed fields 0-4,7 — verified against `lib/types/pool.ak:6-34`.
  - SettingsDatum fields 1 (metadata_admin), 10 (pool_creation_fee) — verified
    against `lib/types/settings.ak:11-71`.
  - CIP-68 prefixes 000643b0/000de140/0014df10 and `prefix ++ ident`
    construction — verified against `lib/shared.ak:217-241` (artifact's
    APPEND-BYTES order is correct here).
  - `is_sqrt` floor-square encoding (`lq*lq <= P && (lq+1)^2 > P`) — verified
    against `lib/shared.ak:162-164`.
  - `fees_in_legal_range` 0..10000 — verified `lib/shared.ak:309-314`.
  - Canonical ordering (lexicographic policy-then-name, X/X rejected) — matches
    `compare_asset_class` `pool.ak:684-692` + `pool.ak:359-361`.
  - MintLP: first-output NFT==1 + mint==0 — exact (`pool.ak:533-546`;
    list.head = index 0).
  - BurnPool: per-name ==-1 restatement with whole-value fail-open disclosed —
    honestly recorded (`pool.ak:547-554`).
  - Creation fee ≥, ada-side subtraction on empty policy, zero-LP corner,
    expected-lovelace folding, reserves/NFT legs — all match
    `has_expected_pool_value` `pool.ak:603-681` given the disclosed census==1
    pinning; distinct-token-count fail-open disclosed.
  - Metadata output: address whole-equality, inline-Void (OutputDatum inline =
    tag 2 per `src/common/plutus_v3.ml:152-158`; Void = Constr 0 flagged, not
    in-repo-pinned); ref-token quantity leg disclosed as dropped.
  - Custody: Credential Script = Constr 1 per
    `src/cps/transform_v3_helpers.ml:140-147`; bytes == CURRENT-POLICY-ID.
  - `int_to_ident` n<256 guards mirror `pool.ak:695-698` (`expect n < 256`,
    plus a negative guard — same verdict class, disclosed as stronger).
  - Dropped subjects (spend entry, manage validator) and every fail-open
    corner are disclosed in banner AND LIMITATIONS — the recording is judged
    adequate under the dual-purpose rule (subject = minting, expressible,
    rendered; others recorded as gaps).
- **Honesty of testable claims:** source-sha256 claim re-verified; W7-makeup
  selection doc exists and lists CU-043 as an empty-license-record promotion
  (`waves/W7-makeup-selection.md:14,37`); lane ran no parsers (consistent with
  the work-order prohibition; controller re-gate recorded and reproduced);
  header/license/lane/reviewer tokens per class 5 below.
- **License/provenance (class 5):** header carries all A1 fields verbatim
  (`CU-043…cabol:1-12`); license `unknown` recorded exactly per the 2026-09-30
  user ruling (context: `aiken.toml:3` in the pinned tree declares Apache-2.0 —
  already disclosed in the unit's cardalog limitations section; per the ruling
  the header keeps the corpus record verbatim, which is the correct
  disclosure); `reviewer: queued` is correct for a first-round artifact
  (CBL-30(1)); lane id `w7-cu-0043-cabol` matches coverage.jsonl.

## Checks run (commands)

1. `shasum -a 256 <artifact> <pool.ak>` — both pins matched (output above).
2. `_build/install/default/bin/cabol parse <absolute artifact path>` from
   `/Users/angerman/Projects/zw3rk/cabol` → exit 1, diagnostic identical to
   VERIFICATION.md (output above).
3. Full reads: artifact (1013 lines), pool.ak (871), rubric, cabol style
   guide, locked fixture, `lib/types/pool.ak`, `lib/types/settings.ak`,
   `lib/shared.ak` excerpts, CU-104/CU-113/CU-213/CU-008/CU-060/CU-228/CU-229
   excerpts, `waves/W7-makeup-selection.md`.
4. Compiler reads (read-only): `src/cps/transform_expr.ml:1125-1175`,
   `src/cps/transform.ml:470-500,2650-2690,3559-3644,4875`,
   `src/backend/eval_reference.ml:663-707`, `src/common/plutus_v3.ml:18-90,138-160`,
   `src/cps/transform_v3_helpers.ml:130-155,2840-2843`.
5. Precedent cross-tab: python3 over `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   + glob of all `.cabol` artifacts — per-form total/accepted-user counts
   (tabulated above); review-state lookups for every CU-id cited in the banner.
6. Grammar lookup for arithmetic relationals
   (`docs/CABOL - Formal Grammar Specification.md:161,194`).

## What I did NOT check

- I did not compile or execute the artifact (dune build/make forbidden by the
  ask; the route is pre-lock in any case). The three fidelity defects were
  established by static reading against the compiler's own lowering code and
  the reference evaluator, not by execution.
- I did not verify the controller's "5/5 provenance_ok" claim beyond my own
  hash check of this cell's pin.
- I did not review the sibling-language artifacts of the unit beyond
  SOURCE.md/LIMITATIONS.md (per-cell review; posture divergence recorded as
  F6).
- I did not execute the `VALUE SPACES` placeholder behavior (whether
  `read-reference-input-datum-field-*` at a SPACES hash errors vs. returns
  garbage at runtime); the fail-closed-as-shipped claim is assessed as
  plausible, consistently disclosed, and conservative, not as a reproduced
  result.

## Verdict rationale

Three class-1 fidelity defects (F1-F3), all inside DERIVE-POOL-IDENTITY, all
making the derived pool identifier wrong (wrong element shape, reversed
preimage, inverted slice) — repairable with forms that exist on the locked
surface, so REVISE with the exact corrections above, not REJECT. F4/F5 are
inaccurate record claims to correct in the same revise round. Everything else
— provenance, subject/gap disclosure, per-leg fidelity of the other arms,
parse evidence, surface sanction — verified clean. a6_confirmed true: with
F1-F3 corrected the artifact contains only authority-sanctioned forms, and the
route failure is reproduced and logged.
