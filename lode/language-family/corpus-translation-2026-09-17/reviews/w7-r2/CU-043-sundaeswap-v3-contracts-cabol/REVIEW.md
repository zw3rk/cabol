# REVIEW — W7 round 2 (FINAL) — CU-043-sundaeswap-v3-contracts × cabol

- **Verdict: REVISE** (second and final revise round — per L-5 this verdict is
  terminal for the loop and **escalates to the controller**; it does not go
  back to a lane again)
- **a6_confirmed: true** (every locked-surface form the artifact uses is
  authority-sanctioned — verified against LOCK, the grammar, the compiler
  dispatch tables and accepted cells this session; and the route parse failure
  is reproduced and logged below. The defect found is a wrong *operand* of
  sanctioned forms — a semantic error — not unsanctioned syntax, same class
  as r1's F1–F3.)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 r2 (campaign plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol`
  (1028 lines; sha256 `ddc6959cc9598f51636ddbd97624ae07b3f860a03de1bba4080214a2861d0f4d`,
  verified below, matching the ask's pin and the coverage row).
- Corpus source of record: `validators/pool.ak` @ SundaeSwap-finance/sundae-contracts
  `be33466b7dbe0f8e6c0e0f46ff23737897f45835` (871 lines; read IN FULL; sha256
  `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a`,
  verified below). Sibling facts audited read-only this session:
  `lib/types/pool.ak`, `lib/types/settings.ak`, `lib/shared.ak`.
- Round-1 dossier read in full
  (`reviews/w7-r1/CU-043-sundaeswap-v3-contracts-cabol/REVIEW.md`, findings
  F1–F7); bias control per plan §9 — no translator/reviser/controller note was
  credited as proof; every load-bearing claim below was re-established against
  the bytes, the corpus tree, or the compiler this session.

---

## 1. Round-1 corrections — verification on the current bytes

Corrections were additionally confirmed against the actual r1→r2 diff
(`git diff 0851e64b7 0a6db8879 -- examples/corpus-idiomatic/.../CU-043-…/`),
which shows the cabol artifact changed **only** in the corrected blocks — the
revision introduced no unrelated edits.

- **F1 (TX-INPUTS element shape): applied-exactly.**
  `05 WS-FIRST-OUTREF USAGE DATA.` declared (`.cabol:345`);
  `CALL "data-constr-field-data" USING WS-FIRST-INPUT 0 RETURNING WS-FIRST-OUTREF`
  inserted (`.cabol:650-651`); txid/index now read from the nested ref —
  `data-constr-field-bytes WS-FIRST-OUTREF 0` / `data-constr-field-int
  WS-FIRST-OUTREF 1` (`.cabol:652-655`). Banner wire-claim corrected at
  `.cabol:143-146`, procedure comment at `:638-642`, flagged-list entry at
  `:297-300`, and LIMITATIONS.md:23 — all now state "each input element is a
  Constr whose field 0 is the OutputReference; the locked SPENDING-REF form
  applies to that nested field", which is the correct reading of Aiken
  `Input { output_reference, output }` (record → Constr, field 0 =
  OutputReference; OutputReference = Constr 0 [txid, index], the LOCK:34-37
  shape).
- **F2 (preimage byte order): applied-exactly.** `05 WS-EMPTY PIC X(1) VALUE x"".`
  (`.cabol:348`, the CU-008:151 spelling, verified in CU-008's bytes this
  session), `WS-IDX-BYTE`/`WS-HASH-BYTE` X(1) holders (`:349-350`), old
  `WS-PREIMAGE-A` removed; `cons-bytestring(WS-FIRST-IDX, WS-EMPTY) → WS-IDX-BYTE`
  and `cons-bytestring(35, WS-EMPTY) → WS-HASH-BYTE` (`:675-678`), then
  `APPEND-BYTES(WS-FIRST-TXID, APPEND-BYTES(WS-HASH-BYTE, WS-IDX-BYTE))`
  (`:679-681`) = txid ++ 0x23 ++ idx — source order per `pool.ak:386-391`.
  consByteString = integer byte **prepended** (`src/backend/eval_reference.ml:668-678`,
  `Bytes.cat (Bytes.make 1 byte) ys`) and appendByteString = first ++ second
  (`:659-663`) — both re-verified this session; the composition is correct.
- **F3 (SLICE-BYTES argument order): applied-exactly.**
  `MOVE FUNCTION SLICE-BYTES(4, 28, WS-BLAKE-32) TO WS-NEW-POOL-ID`
  (`.cabol:683-684`). Evaluator pins (start, length, bytes) positionally
  (`src/backend/eval_reference.ml:690-707`); accepted CU-060 spells
  `SLICE-BYTES(0, 4, …)` / `(68, 32, …)` at its lines 258/293 (read this
  session).
- **F4 (false "no corpus precedent" claim): applied-exactly.** Banner
  `.cabol:291-293` and LIMITATIONS.md:23 now read "attested by accepted
  CU-060/CU-213/CU-228/CU-229" — all four verified ACCEPT in
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` this session.
- **F5 (CU-115 "flagged-and-accepted" mislabel): applied-exactly.** Banner
  `.cabol:300-301` and LIMITATIONS.md:23 now read "the CU-115 flagged,
  pending-review idiom" — accurate under the current ledger: CU-115 cabol is
  `revise-needed / REVISE (W7 round 1)` in coverage.jsonl (still unaccepted).
- **F6 (unit-level subject divergence): not-applied — correctly so.** It is a
  controller reconciliation item, not a per-cell correction; SOURCE.md still
  records cabol=minting vs pascard/adabasic/karda=spending. Carried below as
  R2-F4 for the controller. Per the review instructions this is not a per-cell
  defect.
- **F7 (x-literal citation nit): applied-exactly.** Banner `.cabol:157-159`
  now cites "CU-059/CU-060 spelling at PIC X(4)" — CU-059:426-428 verified to
  use `PIC X(4) VALUE x"…"` this session.

---

## 2. Findings (fresh-eyes re-score, all six classes)

### R2-F1 — class 1 (fidelity, blocking): the A-reserve leg forces `protocol_fees == 0` on every ada-pair CreatePool; the source's ada branch has no A-quantity slot

`CHECK-CREATE-POOLED-FUNDS` checks the pool output's asset-A quantity against
the **sans-fee** quantity unconditionally:

- `.cabol:913-918` `CALL "sum-output-value-at-script" USING CURRENT-POLICY-ID
  WS-A-POL WS-A-NAME RETURNING WS-A-OUT` / `IF WS-A-OUT IS NOT EQUAL TO
  WS-A-SANS → REJECT BECAUSE "POOL RESERVE A IS WRONG"`,
- where `WS-A-SANS = WS-A-AMT − WS-INIT-FEES` whenever asset A is ada
  (`.cabol:821-826`, mirroring `pool.ak:415-422`), and `WS-A-OUT` is probed
  with the **identical call** that produced `WS-A-AMT` (`.cabol:810-815`) over
  the same census-pinned output — so `WS-A-OUT == WS-A-AMT` always, and the
  check reduces to `WS-INIT-FEES == 0` whenever A is ada (ada = `("", "")`, so
  `(WS-A-POL, WS-A-NAME)` is the lovelace selector; walker semantics verified
  at `src/cps/transform_v3_helpers.ml:4049-4147` — payment credential is
  Address field 0, value matched by (policy, name) over the unmap'd value).

The source's `has_expected_pool_value` **ada branch has no A-quantity slot**
(`pool.ak:616-647`): the fold tuple is (token_count, lovelace, b_amount,
nft_count) — every ada-policy asset lands in the lovelace slot, and
`pool_quantity_a` (= the sans-fee quantity) feeds only (a) the expected
lovelace `final_protocol_fees + pool_quantity_a` (`pool.ak:643`) and (b) the
zero-LP `expect pool_quantity_a == 0` (`pool.ak:639`). The artifact already
spells both of those correctly and separately (`WS-EXPECTED-LOVELACE` fold at
`.cabol:898-905`; the zero-LP `WS-A-SANS == 0` check at `:889-897`). The
A-slot comparison exists only in the **non-ada** branch (`pool.ak:660-663`
vs expected at `:677`), where `pool_quantity_a == coin_a_amt` holds trivially
— there the artifact's check is trivially true exactly as the source's is
(`WS-A-SANS = WS-A-AMT` non-ada).

Worked counterexample (all other legs source-valid): A = ada, output = ₳10 +
5,000 B + NFT, datum protocol_fees = 2,000,000, pool_creation_fee = 1,000,000.
Source: expected fold = (3, 2,000,000 + 8,000,000, 5,000, 1) = actual →
**accepts**. Artifact: `WS-LOVELACE(10,000,000) == WS-EXPECTED-LOVELACE
(2,000,000 + 8,000,000)` passes, then `WS-A-OUT(10,000,000) == WS-A-SANS
(8,000,000)` fails → **REJECTS**. Net effect: every ada-pair CreatePool with
positive initial protocol fees is rejected — including *all* ada pools under
any positive `pool_creation_fee` setting, and the minUTXO-advised
configuration the source's own datum comment prescribes
(`lib/types/pool.ak`, protocol_fees doc: "the creator of the pool can set the
initial protocol fees to whatever minUTXO is needed"). Ada pairs are the
mainline AMM case (empty policy sorts first, so ada is always asset A under
the canonical ordering the artifact itself enforces).

This is **not disclosed**: the banner describes the pooled-funds leg as "the
(sans-fee) A reserve … the ada amount folding fees + A when A is ada
(616-647)" (`.cabol:186-194`), and the net-relation sentence claims CreatePool
is "exact on the … reserve … legs" and "stronger … on the census==1 pinning
and the negative-index guards" only (`.cabol:275-288`); LIMITATIONS.md's cabol
section has no entry for it. Non-ada pairs are unaffected.

Note for the controller: this defect was **already present in the r1 bytes**
(`CHECK-CREATE-POOLED-FUNDS` is unchanged in the r1→r2 diff) — it is a
fresh-eyes find of a pre-existing error that round 1 missed, **not** a
regression introduced by the revision. The revision itself introduced no new
defects.

**Exact correction:** in `CHECK-CREATE-POOLED-FUNDS`, compare against the raw
reserve — `IF WS-A-OUT IS NOT EQUAL TO WS-A-AMT` — which is trivially
consistent in both branches exactly as the source's a-slot is (non-ada:
expected a-slot == `coin_a_amt`, self-read, trivial; ada: no a-slot exists,
and the real ada-case constraints — lovelace == fees + sans at `pool.ak:643`
and the zero-LP expect at `:639` — are already spelled by the
`WS-EXPECTED-LOVELACE` fold and the `WS-A-SANS == 0` check); equivalently,
guard the existing check with `IF WS-A-POL-LEN IS NOT EQUAL TO 0`. In the
same edit: correct the banner's "the (sans-fee) A reserve" phrasing
(`.cabol:186-188`), the net-relation sentence's "exact on the … reserve …
legs" claim (`:277-283`), and add the corresponding LIMITATIONS.md cabol entry
(the reserve leg is trivial/self-referential in the source's CreatePool call,
matching the raw quantity).

### R2-F2 — class 4 (records accuracy, revise-grade): the net-relation sentence over-claims the reserve leg

Consequence of R2-F1, listed separately because it is a records defect that
survives even a code-only fix: `.cabol:275-288` states CreatePool is "exact
on the … reserve … legs" and enumerates the stronger corners exhaustively
(census==1, negative-index) — false for ada pairs as shipped
(`.cabol:913-918`). LIMITATIONS.md likewise has no reserve-leg entry. Not
REJECT-grade: the verification data (sha256s, parse gate) are genuine and
were reproduced by me; the false sentence is the record of a semantic
rendering error, the same grade r1 assigned its F4 (false "no precedent"
claim → REVISE-level), not fabricated evidence. Correction is folded into
R2-F1's exact correction (banner + net-relation + LIMITATIONS).

### R2-F3 — non-blocking nit (class 5 adjacency): header `purpose:` token records the source's purpose set, not the rendered subject

`.cabol:8` reads `* purpose: spending+minting+rewarding` — the source's three
purposes — while the artifact renders the minting boundary only. The accepted
same-convention cells record the rendered subject in this token (CU-128
`.cabol:8` `* purpose: spending` for a dual-purpose pool source; CU-104
`.cabol:8` `* purpose: minting`). The banner's subject-choice block
(`.cabol:31-81`) makes the actual subject unambiguous, so this cannot
mislead a careful reader — but the token should read `* purpose: minting`
(with the source's triple already recorded in the banner at `:27-29`), or
`* purpose: minting (source: spending+minting+rewarding)`. Fold into the same
revise; not blocking on its own.

### R2-F4 — non-blocking, controller reconciliation item (F6 carryover)

SOURCE.md still shows the unit-level posture divergence: cabol renders the
**minting** boundary; pascard/adabasic/karda render **spending** (cardalog's
header records `spending+minting` with a reject-all posture). The cabol
cell's own subject disclosure is thorough and honest, so per CBL-29/CBL-30
and the review instructions this is a unit-level reconciliation item for the
controller, not a per-cell defect. Recorded here so it is not lost at the
L-5 escalation.

---

## 3. What was verified clean (evidence)

- **Hashes:** `shasum -a 256` → artifact
  `ddc6959cc9598f51636ddbd97624ae07b3f860a03de1bba4080214a2861d0f4d`,
  source `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a`
  — both match the ask's pins and the coverage row's `artifact_sha256`.
- **Parse gate reproduced:** `_build/install/default/bin/cabol parse
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol`
  from the repo root → exit **1**, first diagnostic
  `error: [CABOL-SYNTAX-ERROR] …CU-043-sundaeswap-v3-contracts.cabol:451:36`
  (`Unknown keyword '0'` on the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
  line) — byte-identical to VERIFICATION.md's recorded diagnostic, exit and
  mechanical state (`parse-rejected-route-prelock`), and to the coverage
  row's diagnostic field. The rejected form is the CBL-09/LD-C3 locked form
  (LOCK:10 fails identically per style-guide §A6), so the failure is
  evidence, not a defect. The gate was re-run on the **revised** bytes
  (r1 recorded `:443:36`; the current record `:451:36` matches the current
  bytes — honest re-gating after revision).
- **Surface legality (A3), re-established this session:** every form used is
  attested by LOCK, the grammar, the compiler dispatch, and/or accepted cells.
  Compiler reads: `USAGE DATA TAG`/positional children (LOCK:10-29 — the
  artifact's TX-INFO 16-slot layout matches LOCK's field order exactly, and
  `plutus_v3.ml` FIELD-INDEX map confirms 16 TxInfo fields); `EVALUATE
  MATCHING … WHEN CONSTR n (binds)` (FC05; grammar §5); dispatch-table lookups
  this session confirmed every CALL/FUNCTION spelling exists in the compiler:
  `value-of-mint-asset`, `count-tx-outputs-at-script`,
  `sum-output-value-at-script`, `read-output-datum-field-{bytes,data,int}`,
  `read-reference-input-datum-field-{data,int}`,
  `data-constr-{field-data,field-bytes,field-int,tag}`, `data-equals`,
  `cons-bytestring`, `blake2b` (`src/cps/transform.ml:3559` → PBlake2b_256),
  `APPEND-BYTES`/`SLICE-BYTES`/`LENGTH-BYTES`/`INDEX-BYTES`/`LT-BYTES`/
  `EQUALS-BYTES` (`src/cps/transform_expr.ml` dispatch),
  `HEAD-LIST`/`TAIL-LIST`/`SERIALISE-DATA`, `CURRENT-POLICY-ID`
  (`src/cps/transform.ml:4875` region — bound from the Minting currency
  symbol); `value-of-output-asset` literal-first pin
  (`src/cps/transform.ml:2650-2678`). Wire tags re-verified:
  MintingScript = Constr 0 (`plutus_v3.ml` ScriptInfo.minting_tag),
  TxOut = Constr 0 [address 0, value 1, datum 2, refScript 3], OutputDatum
  inline = tag 2, Credential Script = Constr 1
  (`transform_v3_helpers.ml` `construct_script_credential` VInt 1; Address
  payment credential = field 0, confirmed inside the sum-walker at
  `transform_v3_helpers.ml:4101-4105`). Precedents read in the bytes this
  session: CU-060 `SLICE-BYTES(start, length, bytes)`, CU-008
  `PIC X(1) VALUE x""`, CU-059 `PIC X(4) VALUE x"…"`. Grammar §6:
  `<condition> ::= <arithmetic-expression> <relational-operator>
  <arithmetic-expression>` sanctions the inline arithmetic
  (`WS-MINT-NFT + 1 IS NOT EQUAL TO 0`); FUNCTION calls are operands.
  Columns, four divisions, `END CONTRACT`, WHEN OTHER, distinct REJECT
  reasons, `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER"` (FC04/CBL-04), no
  SCRIPT-PURPOSE on the tagged LINKAGE (LD-C3), `VALUE SPACES` placeholder
  (CBL-30(3)/CU-084) — all per CBL-01..CBL-30.
- **Fidelity of everything else in the rendered mint arms** (source read in
  full; sibling type files read this session):
  - PoolMintRedeemer tags MintLP=0 / CreatePool=1 [assets, pool_output,
    metadata_output] / BurnPool=2 — verified against `lib/types/pool.ak:64-88`.
  - PoolDatum 8-field order; fields 0-4, 7 consumed — verified against
    `lib/types/pool.ak:6-34`.
  - SettingsDatum 12-field order; fields 1 (metadata_admin), 10
    (pool_creation_fee) — verified against `lib/types/settings.ak:11-71`;
    the source's head-of-reference-inputs assumption is `settings.ak:85-87`,
    NFT gate `:93-99`, exactly as the banner/LIMITATIONS describe.
  - Canonical ordering == `compare_asset_class(a,b) == Less`
    (`pool.ak:684-692`) — the artifact's nested LT/EQUALS/LT spelling is
    logically equivalent (traced case by case); rejects X/X.
  - Pool identity: element shape, `int_to_ident` guards (n ≤ 255; the
    negative guard is same-verdict-class-stronger, disclosed), preimage
    order, blake2b, drop(4) — all correct post-F1/F2/F3 (see §1).
  - CIP-68 prefixes 000643b0/000de140/0014df10, `prefix ++ ident` —
    verified against `lib/shared.ak:217-241`.
  - `is_sqrt` floor-square spelling — verified against `shared.ak:162-164`.
  - `fees_in_legal_range` 0..10000 both fields — `shared.ak:309-314`.
  - MintLP (first-output NFT == 1, mint == 0 — `pool.ak:533-546`, list.head =
    index 0) and BurnPool (named-entry == −1 with the disclosed fail-open,
    plus the disclosed system consequence that the total-reject spend subject
    blocks any burn) — exact/recorded.
  - Creation fee ≥, ada-side subtraction on empty policy, zero-LP corner
    (reserves-empty + fees-only ada), expected-lovelace folding,
    B-reserve/NFT legs, custody (Script credential + bytes == own policy),
    metadata walk/address-equality/inline-Void (with the Void=Constr-0 pin
    honestly flagged as not in-repo-pinned) — all match the source given the
    disclosed census==1 pinning; the **single** exception is R2-F1.
  - Dropped subjects (spend entry incl. PoolScoop/Manage arms, manage
    validator) and every fail-open corner (extra mint entries, settings
    authentication relocation, staking keys, metadata ref-token quantity,
    token counts, datum arity, S9(18) width) — disclosed in banner AND
    LIMITATIONS; the recording is adequate under the dual-purpose rule
    (subject = minting, expressible, rendered; others recorded as gaps).
- **Honesty of testable claims:** source-sha256 claim re-verified; the
  ledger states for every cited sibling match the artifact's wording
  (CU-115 pending — accurate; CU-128/CU-083/CU-165/CU-059 and the other
  cited cells ACCEPT — accurate as same-round or prior-wave precedent);
  lane ran no parsers (consistent with the work-order prohibition; the gate
  is controller-run and matches the current bytes); the only over-claim
  found is R2-F2.
- **License/provenance (class 5):** header carries all A1 fields verbatim
  (`.cabol:1-12`); license `unknown` recorded exactly per the 2026-09-30
  user ruling (context: `aiken.toml:3` in the pinned tree declares
  Apache-2.0 — already disclosed in the unit's cardalog limitations section;
  per the ruling the header keeps the corpus record verbatim — the correct
  disclosure for this wave); `reviewer: queued` is correct for an
  unaccepted artifact; lane id `w7-cu-0043-cabol` matches coverage.jsonl.
  The only header nit is R2-F3 (purpose token).

## 4. Checks run (commands)

1. `shasum -a 256 <artifact> <pool.ak>` — both pins matched (§3).
2. `_build/install/default/bin/cabol parse <absolute artifact path>` from
   `/Users/angerman/Projects/zw3rk/cabol` → exit 1, diagnostic identical to
   VERIFICATION.md (§3).
3. Full reads: artifact (1028 lines), pool.ak (871), r1 REVIEW.md, rubric,
   cabol style guide, LOCK fixture, `lib/types/pool.ak`, `lib/types/settings.ak`,
   `lib/shared.ak` excerpts, CU-104/CU-128 header excerpts, CU-060/CU-008/CU-059
   excerpts, SOURCE.md/LIMITATIONS.md/VERIFICATION.md.
4. Compiler reads (read-only): `src/cps/transform_expr.ml` (dispatch table:
   APPEND/SLICE/LENGTH/EQ/LT/CONS/INDEX-BYTES), `src/cps/transform.ml`
   (blake2b row, CURRENT-POLICY-ID binding, value-of-output-asset literal
   pin), `src/backend/eval_reference.ml:655-710` (append/cons/slice/index
   semantics), `src/common/plutus_v3.ml` (ScriptInfo/TxOut/OutputDatum
   modules, TxInfo field map), `src/cps/transform_v3_helpers.ml:140-150,4049-4147`
   (script credential, sum-at-script walker).
5. Ledger queries (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   — review states for CU-043 and every cited sibling; full CU-043 cabol row
   dumped (sha/lane/diagnostic all consistent).
6. `git diff 0851e64b7 0a6db8879 -- <unit dir>` — the r1→r2 revision diff,
   confirming the corrections and confining the change set (§1).
7. Grammar lookup: `docs/CABOL - Formal Grammar Specification.md` §5-6
   (condition/relational/arithmetic/operand productions).

## 5. What I did NOT check

- I did not compile or execute the artifact (dune build/make forbidden by the
  ask; the route is pre-lock in any case). R2-F1 was established statically
  against the source's fold semantics, the artifact's own identical duplicate
  probe, and the compiler helper's walker — not by execution.
- I did not verify the controller's "5/5 provenance_ok" claim beyond my own
  hash check of this cell's pin.
- I did not review the sibling-language artifacts of the unit beyond
  SOURCE.md/LIMITATIONS.md (per-cell review; posture divergence recorded as
  R2-F4).
- I did not execute the `VALUE SPACES` placeholder behavior (whether
  `read-reference-input-datum-field-*` at a SPACES hash errors vs. returns
  garbage at runtime); the fail-closed-as-shipped claim is assessed as
  plausible, consistently disclosed, and conservative, not as a reproduced
  result (same stance as r1).
- I did not independently re-verify every precedent count from r1's
  cross-tab; I verified the specific cells this round's claims rest on
  (CU-060/CU-213/CU-228/CU-229/CU-059/CU-008 spellings read in the bytes;
  CU-115/CU-128/CU-083/CU-165 states read from coverage.jsonl).
- I did not check the Void = Constr 0 wire pin beyond the Aiken
  single-constructor rule; the artifact itself flags it as not in-repo-pinned,
  which is the honest posture.

## 6. Verdict rationale

One class-1 fidelity defect (R2-F1): the pooled-funds A-reserve leg compares
against the sans-fee quantity unconditionally, which — because the probe
duplicates the reserve read — reduces to `initial protocol_fees == 0`
whenever asset A is ada, rejecting a mainline class of source-valid
CreatePool transactions, undisclosed (R2-F2 records the accompanying
over-claim). Everything else — the three r1 corrections (verified
applied exactly), provenance, subject/gap disclosure, per-leg fidelity of
the remaining arms, parse evidence, surface sanction — verified clean, and
the revision itself introduced no new defects. The defect is repairable with
forms that exist on the locked surface (one comparison operand, or one guard,
plus three records edits), so this is REVISE, not REJECT: the verification
data are genuine and reproduced, and the false net-relation sentence is the
record of a semantic error, not fabricated evidence (r1's F4 precedent).
Per L-5 this second revise round is final: the verdict escalates to the
controller with these notes; it does not loop to a lane again. a6_confirmed
true: every form used is authority-sanctioned and the route failure is
reproduced and logged — with R2-F1 corrected the artifact would contain only
authority-sanctioned, correctly-operanded forms.
