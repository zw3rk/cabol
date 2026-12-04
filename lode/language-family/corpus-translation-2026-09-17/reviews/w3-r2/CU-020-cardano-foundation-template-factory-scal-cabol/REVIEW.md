# REVIEW — CU-020-cardano-foundation-template-factory-scal x cabol (W3 review round 2, campaign plan T-21/L-5)

**VERDICT: ACCEPT** (accepted-pending-route; **a6_confirmed: true** — every
locked-surface form the artifact uses is authority-sanctioned AND the pre-lock
parse rejection is reproduced and logged below). This is the second and final
revise round under L-5: both round-1 blocking findings were applied exactly,
the fresh six-class re-score passes all six, and the revision introduced no
new blocking defect. Recorded as FINAL at this round.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
fourth substitution direction (CLAUDE.md), after the Kimi allowance was
exhausted. Review date 2026-09-28; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git merge-base --is-ancestor
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD` → exit 0, run this session).
Reviewer is not the author lane (`w3-cu-0020-cabol`). No translator or
reviser self-report was requested, reconstructed, or consulted (bias control,
plan §9); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims and
credited as proof only where I independently reproduced or verified them.

Artifact reviewed (sha256
`31651958643210e798bdac2553ca6a4a2328bb6790d08ad180f4c554c57b46e4` —
re-verified this session with `shasum -a 256`, matches the ask's pin; 328
lines):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.cabol`

Source of record read IN FULL and hash-verified this session (sha256
`610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846`, matches
the corpus expectation): `…/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala`
(205 lines). All "Factory.scala:N" citations below are from that read.

---

## Round-1 corrections: verification on the current bytes

- **F-1 correction (a) — restore the token-name and quantity legs —
  applied-exactly.** Artifact:271-289 now computes the expected name
  (`MOVE FUNCTION SERIALISE-DATA(CR-SEED) TO WS-SEED-BYTES` :271-272, then
  `CALL "blake2b" USING WS-SEED-BYTES RETURNING WS-EXPECT-NAME` :273-275,
  `WS-EXPECT-NAME PIC X(32)` :174 per CBL-22) and restates Factory.scala:106-107
  via `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-EXPECT-NAME
  RETURNING WS-MINT-QTY` (:276-278) with the exact prescribed distinct reason
  literals: qty = 0 → `"TOKEN NAME DOES NOT MATCH EXPECTED HASH"` (:284-286,
  WrongTokenName :197), qty ≠ 1 → `"MUST MINT EXACTLY ONE TOKEN"` (:287-289,
  MustMintExactlyOneToken :196). WS-MINT-QTY `PIC S9(18) USAGE COMP-5` :175.
  The conjunction argument holds and is mechanically verified: with the census
  pinning exactly one minted name under CURRENT-POLICY-ID (:254-262), a
  lookup returning 1 for the computed name forces the single pair to be
  (expectedTokenName, 1) — `value_of_asset_lookup` "returns 0 when either key
  is absent" (base-pin `src/cps/transform_v3_helpers.ml:586-612`, docstring at
  :579-585; reached from `value_of_mint_asset` transform.ml:2676-2688 →
  `mint_asset_value_lookup` transform_v3_helpers.ml:977).
- **F-1 correction (b) — re-derive the :114 NFT-leg gap on the real premise —
  applied-exactly.** Banner:96-105 now gives the true residual reason
  (value-of-output-asset addresses an output by compile-time integer-literal
  index; no spelling returns the product output's index or iterates outputs
  with (index, policy, name) probes). Verified true at the base pin:
  `bounded_asset_lookup_call_spec` requires `using_params = [ OpInteger _n;
  policy_op; name_op ]` (transform.ml:513-521, `indexed_asset_value_lookup`
  :451-479); the full dispatch table (dumped below) contains no
  per-output-by-hash asset probe.
- **F-1 correction (c) — shrink the gap records and rewrite the net-relation —
  applied-exactly.** LIMITATIONS.md:10-11 now record the two restored legs
  (with honest provenance naming round-1 F-1 and the false-premise history);
  the genuine remainder stays (:9 seed-consumed, :12 Destroy -1, :13 per-output
  NFT, :14 dropped spend subject, :16 redeemer arity). Net acceptance relation
  rewritten at banner:112-135 and LIMITATIONS.md:17 — it now lists "the minted
  (name, quantity) pair being (expectedTokenName, 1) in Create (106-107)"
  among the exact legs (true post-restoration) and confines the weaknesses to
  the uniqueness (:96), product-NFT (:114) and Destroy-quantity (:154) legs.
- **F-1 correction (d) — honest wording about which table was checked —
  applied-exactly.** The expressibility basis (banner:68-77) now names BOTH
  the CALL dispatch table and the shipped FUNCTION surface (FUNCTION
  SERIALISE-DATA → PSerialiseData, transform_expr.ml; GRAMMAR §6;
  serialise_data_function_test.cabol). All three citations verified this
  session (below).
- **F-2 correction — per-arm placeholder-corner statement — applied-exactly.**
  Banner:59-66 now states the corner per arm (unresolved placeholder ⇒ Create
  rejects everything — fail closed; Destroy never touches WS-PRODUCT-HASH,
  consults only the mint census keyed on the compiler-bound
  CURRENT-POLICY-ID, so a Destroy-labelled single-name mint or burn still
  passes and that arm stays weaker on :154). Banner:130-133's "Stronger only
  on the Create arm's placeholder-unresolved corner (Create rejects
  everything; Destroy never touches the placeholder, is unaffected, and stays
  weaker on 154)" and LIMITATIONS.md:15 match. Verified true against the body:
  VALIDATE-DESTROY (:313-326) references only MINT-VALUE/CURRENT-POLICY-ID /
  WS-ASSET-COUNT; WS-PRODUCT-HASH appears only in VALIDATE-CREATE
  (:291-292 count-tx-outputs-at-script, :300-303 read probes). No behavioral
  change was required or made (the Destroy arm is byte-identical in substance
  to round 1) — correct per F-2's "recording fix" scope.

## Checks run (this session, exact commands)

1. `shasum -a 256 <artifact> <Factory.scala>` → artifact
   `31651958…57b46e4` ✓ (matches the ask's pin); source
   `61026160…1fe846` ✓ (matches SOURCE.md:9 and the corpus expectation).
   Note the artifact changed from round 1's `c5cd5e7a…` (the F-1 body
   additions) — expected.
2. **Parse gate (A5/A6), run as the ask names, from
   `/Users/angerman/Projects/zw3rk/cabol`:**
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.cabol`
   → **exit 1**; first diagnostic line:
   `…CU-020-cardano-foundation-template-factory-scal.cabol:186:36: …:186:36: Syntax error`
   with `Error: Unknown keyword '0'` on the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
   line — **exactly reproducing** VERIFICATION.md:12-14 (exit 1,
   parse-rejected-route-prelock, 186:36) and mirroring the byte-locked
   fixture's own `10:36 Unknown keyword '0'` (style guide A6 caveat,
   sections/cabol.md:21-37). The ask's parenthetical quotes the
   **pre-revision** position 163:36; the current record (186:36) is the
   correct post-revision position and LIMITATIONS.md:20 honestly records both
   ("artifact:186 after the round-1 F-1 body additions; was artifact:163
   pre-revision").
3. `git show 2c2700dcc…:src/cps/transform_expr.ml` → `SERIALISE-DATA` FUNCTION
   case at :1061-1070 (`TPrimApp (PSerialiseData, [lift_data_arg data_op], k)`);
   current-tree grep → :1334 — LIMITATIONS.md:20's ":1061-1070 base;
   :1334-1343 in this tree" citation is exact on both ends.
4. **Codegen coherence of the F-1 restatement (read, not executed):** base-pin
   `transform_evaluate_matching` (transform.ml:3907-3990): a bind with no PIC
   and not MAP-OF gets the **raw Data** field and `Utils.mark_data_bound`
   (comment: "Treat as raw Data; future references go through the
   already-data path"). CR-SEED is declared `USAGE DATA` (:182, no PIC), so it
   is data-bound; `lift_data_arg` (transform_expr.ml:707-719) takes the
   already-Data path via `Utils.is_data_bound` (transform_utils.ml:44-52) —
   `FUNCTION SERIALISE-DATA(CR-SEED)` is exactly
   `serialiseData(seedUtxo.toData)` (Factory.scala:63), no spurious PIData
   wrap. `CALL "blake2b"` is a unary `PBlake2b_256` dispatch row
   (transform.ml:3516); `MOVE FUNCTION … TO <PIC X(64)>` is exercised verbatim
   by the base-pin test `test/contracts/serialise_data_function_test.cabol`
   (`MOVE FUNCTION SERIALISE-DATA(WS-AMOUNT) TO WS-MESSAGE-A.`, targets
   `PIC X(64)` — the artifact's WS-SEED-BYTES :173 convention claim verified).
   GRAMMAR lists `SERIALISE-DATA` ("docs/CABOL - Formal Grammar
   Specification.md":216).
5. `git show 2c2700dcc…:src/cps/transform.ml` dispatch table dump (:3510-3640)
   → rows verified: `blake2b` :3516, `value-of-output-asset` :3566,
   `value-of-mint-asset` :3568, `count-tx-outputs-at-script` :3575,
   `read-output-datum-field-bytes` :3584, `read-output-datum-field-data`
   :3585, `data-equals` :3601. Table read in full: **no TxOutRef-membership
   probe exists** (banner gap 1 premise), and no per-output-by-hash asset
   probe exists (banner gap 3 premise). `value_of_mint_asset` (:2676-2688)
   takes exactly (policy, name) + RETURNING; `sum_output_value_at_script`
   (:3197) is an aggregate (script, policy, name) → sum (see finding 2).
6. `git show 2c2700dcc…:src/cps/transform_validate.ml` :1184 →
   `let project_input_ref = List.mem id ctx.select_utxo_names` — INSPECT
   TALLYING FOR <utxo> projects input outRefs only for SELECT
   UTXO-REFERENCE-bound names; the seed is redeemer-supplied. Banner gap 1
   (banner:81-87, LIMITATIONS:9) verified TRUE.
7. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` :4555-4632 →
   `bounded_read_output_datum_field_lookup` finds the first output at the
   hash, requires datum tag 2 (inline OutputDatum) else `mk_error "matched
   output lacks inline datum"` (:4625), unmatched scans end in `mk_error
   "no output found at expected script-hash"` (:4571) — banner:125-127 and
   :297-299 "fail closed on a missing output and on a non-inline datum"
   verified TRUE (restates MissingInlineDatum, Factory.scala:126); the probe
   matches on the script credential hash.
8. Fixed-column/tab scan (awk over the artifact): no tabs; comments at col 7;
   division/paragraph names at col 8; nested data entries at col 11 — the
   same nesting convention as LOCK:11 (`02 TX-INFO`). One line >80 chars
   (line 6, the source-sha256 header comment, 87 chars); the accepted
   precedents each carry exactly one such long banner line (CU-201, CU-023,
   CU-019 — counted with awk; LOCK has none). CBL-02 sets no right margin;
   convention-consistent, no action.
9. `git show 2c2700dcc…:src/parser/parser.mly` :1625-1641 → `EVALUATE MATCHING
   scrutinee = IDENTIFIER`; `WHEN CONSTR tag = INTEGER_LITERAL LPAREN binds =
   separated_list(COMMA_DELIM, constr_bind) RPAREN` — empty binds `()`
   grammar-legal (artifact:225 `WHEN CONSTR 1 ()`; CU-023:326 precedent).
10. Precedent reads: LOCK (full), FC04 ref.cabol:5 (`MINTING-POLICY-OF
    "TO_BE_FILLED_BY_COMPILER".` — artifact:17 spelling exact), CU-201
    (full — identical locked minting boundary: MINTING-POLICY-OF, no
    SCRIPT-PURPOSE, `MINTING-INFO USAGE DATA TAG 0` / `POLICY-SYMBOL USAGE
    DATA`, `INSPECT MINT-VALUE TALLYING … FOR ANY ASSET OF
    CURRENT-POLICY-ID`, `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID
    … RETURNING WS-MINT-QTY` with `PIC S9(18) USAGE COMP-5`, `PIC 9(2)`
    census counters), CU-023:255-330 (`CALL "blake2b_256" USING RD-N1
    RETURNING WS-DIGEST` CALL shape; `data-equals` on raw-Data binds;
    `WHEN CONSTR 2 ()`), CU-019 (header + :108-109 — the factory twin's bare
    EVALUATE MATCHING dispatch), CU-084:50 (`05 WS-COUPLED-POLICY-ID PIC
    X(28) VALUE SPACES.` — the CBL-30(3) disclosed-placeholder idiom the
    artifact's WS-PRODUCT-HASH :151 follows). Sibling lane id `w3-cu-0137-cabol`
    — `w3-cu-0020-cabol` matches the wave convention (CBL-30(2)).

## Class scores (fresh re-score; the round-1 verdict does not carry)

### 1. Fidelity (blocking) — PASSES

Leg-by-leg (Factory.scala → artifact):

| Source leg | Disposition | Evidence |
|---|---|---|
| computeTokenName = blake2b_256(serialiseData(seedUtxo)) (:62-63, :99) | **restated** | artifact:271-275; codegen path verified (check 4) |
| WrongTokenName (:106) | **restated** | qty=0 → :284-286; 0-on-absent-key verified (check 5) |
| quantity === 1 (:107) | **restated** | qty≠1 → :287-289; conjunction exact given census :254-262 |
| Seed consumed, one-shot (:96) | gapped, recorded, premise TRUE | banner:81-87; LIMITATIONS:9; check 6 |
| NoTokensMinted (:102, :150) | restated (census < 1) | :257-258, :321-322; CU-201 form |
| Single-pair match (:103-105, :151-153) | restated (census > 1) | :260-262, :324-326 |
| Product output at script credential (:110-116, find = ≥1) | restated | :291-295; check 7 |
| NFT-in-output qty === 1 (:114) | gapped, recorded, premise TRUE | banner:96-105; LIMITATIONS:13; check 5 |
| Inline datum (:121-122, :126) | restated via fail-closed probes | :300-303; check 7 |
| Datum tag match (:124) | restated (data-equals on raw Data) | :305-309; CU-023:260-266 idiom |
| Creator sign, order-independent (:125, :118-120) | restated (bare VALIDATE SIGNATURE) | :311; CBL-17/FC07:37 |
| Destroy burn qty === -1 (:154) | gapped, recorded, premise TRUE | banner:88-95; LIMITATIONS:12 (Constr 1 binds nothing — `WHEN CONSTR 1 ()`) |
| validateSpend (:172-191) | dropped subject, disclosed (LD-C3 one-purpose boundary) | banner:28-41; LIMITATIONS:14 |
| Redeemer enum decode (:33-35) | restated + arity caveat (accurate: binds never inspect payload past the bound fields) | :222-229; banner:106-110; LIMITATIONS:16 |
| policyId (:81, :91) | CURRENT-POLICY-ID, compiler-bound from MINTING-INFO | banner:51-53; CU-201:85-90 mechanism |
| spendingScriptHash (:82, :92) | WS-PRODUCT-HASH disclosed placeholder | :143-151; CBL-30(3); CU-084:50 |
| Error strings (:193-204) | distinct reason literals; source's NoTokensMinted reuse in Destroy mirrored | CBL-07 |

No silent simplification found: every dropped or weakened leg carries a
banner gap and a LIMITATIONS bullet, each with a premise I verified true at
the base pin. The factory template's core mechanism — the token-name binding
— is now translated exactly, closing round-1's central fidelity failure.
Purpose not swapped: the minting policy is the rendered subject (the source
object's @Compile entry points), the companion spending validator is the
disclosed dropped alternative (CBL-29; the recording is complete and
accurate; cross-language subject reconciliation is flagged for the controller
in LIMITATIONS:20, a unit-level not cell-level matter).

### 2. Surface legality (blocking) — PASSES (a6_confirmed: true)

Every form used is authority-sanctioned; all verified individually:
- Locked tagged LINKAGE with typed USAGEs (`USAGE DATA TAG 0`, `FILLER USAGE
  DATA.` + `*>` comments, `MAP-OF BYTESTRING TO DATA`, `PIC X(28) USAGE
  PAYMENT-KEY-HASH OCCURS DYNAMIC.`): CBL-09 + LOCK:10-43 + CU-201 byte-shape
  twin; `MINTING-INFO USAGE DATA TAG 0` / `POLICY-SYMBOL USAGE DATA` =
  CU-201's accepted minting boundary.
- No `SCRIPT-PURPOSE.` on the tagged linkage; `MINTING-POLICY-OF
  "TO_BE_FILLED_BY_COMPILER".` present: CBL-04 + Phase 8 LD-C3 + FC04:5
  (read this session).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45); `EVALUATE MATCHING …
  WHEN CONSTR n (binds) … WHEN OTHER REJECT BECAUSE` (FC05:68-88; CU-019:108;
  empty binds grammar-legal, check 9); `INSPECT … TALLYING … FOR ANY ASSET OF
  CURRENT-POLICY-ID` (CU-201:115-117); all six CALL literals in the base-pin
  dispatch table (check 5); `MOVE FUNCTION SERIALISE-DATA(…) TO …` (base-pin
  test contract, GRAMMAR:216); `VALIDATE SIGNATURE OF` bare form
  (CBL-17/FC07:37); word relationals (CBL-13); distinct reason literals +
  `ACCEPT.` last (CBL-07); four divisions fixed order + `END CONTRACT
  CU-020-FACTORY.` (CBL-01); fixed columns, col-7 comments (CBL-02, check 8).
- No CBL-25 banned forms (no PROGRAM-ID/REMARKS/FILE or TRANSACTION SECTION/
  user-defined FUNCTIONs — SERIALISE-DATA is a shipped builtin spelling, not
  a user definition —/GO TO/STRING). No invented syntax, no pseudo-imports,
  no embedded UPLC, no host-language leakage (A7/CBL-24): full read; none.
- The exit-1 at 186:36 is the expected pre-lock route behavior for the locked
  `TAG 0` form (mirrors LOCK's own 10:36), reproduced and logged (check 2) —
  accepted-pending-route evidence per rubric §5, not a defect.

### 3. Idiomaticity (quality) — PASSES

Reads like the accepted campaign minting set: verb-noun paragraphs
`VALIDATE-FACTORY/VALIDATE-CREATE/VALIDATE-DESTROY` (CBL-20); `WS-` scratch
groups (CBL-21); PIC conventions X(28) hashes / X(32) digest (CBL-22) /
X(64) serialised-bytes target per the base-pin test / S9(18) COMP-5 counts /
9(2) census per CU-201; column-7 banners documenting datum/redeemer shapes
and numbered policy steps (CBL-03/CBL-23, FC04/FC05 style, :234-252);
per-arm bind targets in WS (FC05 idiom, CU-019:64-68); gap-orphaned CR-SEED
kept for bind shape, disclosed (:176-179). One spelling note, no action
required: the artifact writes `CALL "blake2b"` where CU-023 uses
`CALL "blake2b_256"` — both are shipped rows of the same dispatch family
lowering to PBlake2b_256 (transform.ml:3516-3518), and round-1's correction
prescribed the `"blake2b"` spelling verbatim.

### 4. Honesty (blocking) — PASSES

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md and the
artifact banner was checked; none is false:

- VERIFICATION.md:11-14 — reproduced byte-for-byte this session (check 2):
  exit 1, 186:36, parse-rejected-route-prelock, honestly annotated as
  re-gated post-revise 2026-09-28 (the top-level date field 2026-09-27 is the
  original gate date; the annotation is accurate).
- LIMITATIONS:10-11 — the restored legs' citations verified on both trees
  (check 3); the false-premise history is disclosed rather than hidden.
- LIMITATIONS:15 / banner:59-66 / banner:130-133 — the corrected per-arm
  placeholder corner verified TRUE against the artifact body (check F-2
  above); the round-1 falsehood is fully gone.
- Banner:68-77 expressibility basis, :81-87 seed gap, :88-95 Destroy gap,
  :96-105 NFT gap — all premises verified true (checks 5, 6).
- Banner:112-135 net relation — each clause re-derived against the artifact
  body and the source; accurate, including the "Exact on … the minted (name,
  quantity) pair being (expectedTokenName, 1) in Create (106-107)" entry the
  revision made true.
- Banner:143-151 — WS-PRODUCT-HASH VALUE SPACES placeholder per CBL-30(3);
  CU-084:50 read and confirmed (the compiler VALUE-width rejection itself was
  not re-run — see "What I did NOT check").
- Banner:167-175 — PIC X(64) "serialise_data_function_test target
  convention" verified by reading the base-pin test (check 4).
- SOURCE.md — all provenance fields match the artifact header and
  independently verified reality (hashes, pin, license MIT, base commit,
  lane, purpose `minting+spending` = artifact:8).
- All Factory.scala line citations in the banner/LIMITATIONS spot-checked
  against my full read (:21-25, :33-35, :62-63, :81-82, :88-127, :91-92,
  :96, :99, :102-107, :110-116, :118-126, :145-155, :150-154, :172-191,
  :193-204) — all accurate.

No overstated fidelity, no missing limitation, no fabricated verification
data. The two round-1 recording falsehoods were the only honesty failures,
and both are corrected exactly.

### 5. License/provenance (blocking) — PASSES

Artifact header (:1-12) carries every A1 field: unit-id, corpus-row CC-0020,
source-repo, pinned commit, source path, source sha256 (hash-verified),
license MIT (matches the corpus row; permissive, no A8 issue), purpose,
base-commit, date 2026-09-27, lane `w3-cu-0020-cabol` (wave convention
verified against sibling `w3-cu-0137-cabol`), and `reviewer: queued (a senior
review is pending; you never self-accept)` — the correct queued-plus-prose
form for an artifact not yet accepted at review time (CBL-30(1)). SOURCE.md
mirrors every value. The ledger records the review (not touched by me, per
hard law).

### 6. Parse evidence (blocking) — PASSES

VERIFICATION.md records the mechanical gate for the current bytes and I
reproduced it exactly (check 2): exit 1, first diagnostic at 186:36 on the
locked `USAGE DATA TAG 0` form, mechanical state
parse-rejected-route-prelock. A6 determination: **a6_confirmed = true** —
every locked-surface form used is authority-sanctioned (class 2) AND the
parse failure is reproduced and logged. The artifact is therefore
accepted-pending-route.

---

## Findings (all non-blocking; none blocks acceptance)

1. **Ask-text staleness, not an artifact defect:** the ask's parse-evidence
   parenthetical quotes `163:36` — the pre-revision position. The current
   VERIFICATION.md records `186:36` with an explicit re-gate annotation, I
   reproduced `186:36` exactly, and LIMITATIONS.md:20 records both positions.
   The record is accurate for the current bytes.
2. **`sum-output-value-at-script` near-miss (controller note, future-round
   material only):** the dispatch table ships an aggregate probe
   `("sum-output-value-at-script", …)` (transform.ml:3580, builder :3197)
   taking (script-hash, policy, name) → summed quantity across outputs at
   that script. A `≥ 1` guard on it would narrow the recorded product-NFT
   weakness (:114) from "output at the credential without the NFT passes" to
   "no output at the credential holds any of the NFT fails" — closer to the
   source, though still not exact (the source's find is an existential
   per-output quantity === 1, which no shipped spelling expresses: a single
   output with quantity 2 passes sum ≥ 1 and fails the source; two outputs
   with quantity 1 each fail sum = 1 and pass the source). The artifact's gap
   recording makes no false claim about this (it speaks only to per-output
   probing, which is accurate), so under rubric §1 — judge the recording —
   this is not blocking, and L-5 reserves a final-round REVISE for blocking
   defects only.
3. **`CALL "blake2b"` vs `CALL "blake2b_256"` spelling** — both shipped
   dispatch rows → PBlake2b_256 (transform.ml:3516-3518); round-1's
   correction prescribed `"blake2b"` verbatim. No action.
4. **VERIFICATION.md date field** remains 2026-09-27 alongside the
   2026-09-28 re-gate annotation — accurate as annotated, no action.

## What I did NOT check

- No end-to-end compile/codegen execution of the artifact: the locked surface
  is pre-lock route-rejected (by design, A6), and my writes are confined to
  this dossier, so no scratch artifact could be authored or compiled. The F-1
  restatement's codegen path was verified by reading the shipped lowering
  chain (transform_evaluate_matching → mark_data_bound → lift_data_arg →
  PSerialiseData; unary PBlake2b_256; mint lookup 0-on-absent-key), the
  base-pin test contract, and the grammar — not by running the compiler
  beyond the parse gate.
- The compiler's VALUE-literal width rejection (banner:147-149, "CU-084
  round-1 #151") was not re-run; its sanction was verified by reading
  CBL-30(3) and CU-084:50.
- No corpus code executed (read-only law); no `dune build`/`make` run (ask
  law) — the parse gate used the prebuilt `_build/install/default/bin/cabol`
  exactly as the ask names; it ran (exit 1), so no stale/missing-executable
  condition arose.
- The unit's other four language artifacts (pascard/adabasic/karda/cardalog)
  are other cells' scope; only their LIMITATIONS sections were skimmed for
  the cross-language subject-divergence context (CBL-29), which
  LIMITATIONS.md:20 already flags for controller reconciliation.
- Campaign ledgers (campaign.lock.json, review-log.jsonl, etc.) not touched
  per hard law; the locked-route boundary-decode behavior (LD-C3) is taken
  from the Phase 8 authority and the accepted CU-201 mirror, not executed.

---

*Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max. Verdict, findings, and corrections-verification are
solely this reviewer's, formed from the artifact, the corpus source, the
style authorities, and the base-pin tree as cited above.*
