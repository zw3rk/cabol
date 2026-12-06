# /goal — Wave 1: Shared Compositional Middle IR (`Cardano_ir` + `Cardano_ir_lower`)

Implement the shared, language-neutral compositional Plutus V3 middle IR in
`src/backend/` so all four sibling frontends (PasCard, AdaBasic, CardaLog,
Karda) can lower arbitrary user `Data` schemas, pure helper functions, and
fused single-pass ledger folds through **one** backend path (`Cardano_ir` →
`Cps_ast` → `Compile.compile_from_cps` with `Backend_input.No_fields`),
eliminating the 215 KB UPLC bloat caused by per-predicate `ScriptContext`
re-decoding.

Prerequisite: Wave -1 and Wave 0 landed.  
Specs:
- `lode/language-family/OPEN-WORLD-AUTHENTIC-LINEAGE.goal` (§1)
- `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§1 Wire ABI + `CU-005` English Auction)

---

## 1. Deliverables in `src/backend/`

### 1.1 `src/backend/cardano_ir.mli` & `src/backend/cardano_ir.ml`
Implement the complete typed IR interface:
- **Open-World Types (`ty`)**:
  `TUnit`, `TBool`, `TInt` (`Z.t`), `TBytes`, `THash28` (FAM-2), `THash32`,
  `TAssetName`, `TPosixTime`, `TOption { some_tag; none_tag; elem }`,
  `TList`, `TMap`, `TTuple`, `TRecord { name; constr_tag; arity; fields }`
  (`Exact_arity | Open_arity`), `TVariant { name; arms }`, `TOpaqueData`.
- **Pure Operators**:
  - `binop`: `Add | Sub | Mul | Div | Quot | Rem | Mod | Eq | Neq | Lt | Lte | Gt | Gte | And | Or | AppendBytes | ConsByte | IndexByte | BitAnd | BitOr | BitXor`
  - `unop`: `Neg | Not | ByteLength | ComplementBytes | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256 | EncodeData of ty | DecodeData of ty | SerialiseData`
  - `ternop`: `MulDiv | SliceBytes | VerifyEd25519 | VerifyEcdsaSecp256k1 | VerifySchnorrSecp256k1`
- **First-Class Ledger Views & Statically Terminating Folds**:
  - `time_fence`: `StartsAtOrAfter | StartsAfter | EndsBefore | EndsAtOrBefore`
    (exact Plutus V3 `IntervalBound` closure-boolean semantics; fail closed on
    `PosInf`/`NegInf` when a finite fence is required).
  - `collection`: `TxInputs | TxRefInputs | TxOutputs | TxSignatories | TxMintFlattened | TxWithdrawals | TxCerts | TxVotes | TxProposals | UserList of expr`.
  - `txout_proj`: `OutPaymentPkh | OutScriptHash | OutPaysPkh expr | OutPaysScript expr | OutAddressData | OutLovelace | OutAsset { policy; token } | OutInlineDatum | OutHasInlineDatum`.
  - `expr`: literals, `EVar`, `ELet`, `ECall`, `EUnop`, `EBinop`, `ETernop`,
    `EIf`, `EMakeRecord`, `EProject`, `EMakeVariant`, `EMatchVariant`,
    `EOwnTxOutRef`, `EOwnScriptHash`, `EDatum`, `ERedeemer`, `EScriptSubject`,
    `EValidTime`, `ETxOutProj`, `EFold` (with 0-based `index_var` preserving
    UTXO multiplicity), `EFindUnique` (fails closed on 0 or ≥ 2 matches),
    `ERequire`, `EReject`.
- **Program & Validation**:
  - `fn_decl`, `program` (with `purpose : Script_context.purpose option`,
    `script_params` for `SUB-PARAM-1` sidecar application, `check_policy`,
    `source_path`).
  - `val validate : program -> (unit, Diagnostic.t list) result`: enforces
    acyclic helper call graph, type agreement, purpose legality (e.g.
    `EOwnTxOutRef` / `EDatum` only under `Spending`), and emits R1/R2
    unconditional-accept warning when `purpose = None` and `body` is trivially
    true.

### 1.2 `src/backend/cardano_ir_lower.mli` & `src/backend/cardano_ir_lower.ml`
Lower validated `Cardano_ir.program` to `Cabol_cps.Cps_ast.program` and invoke
`Compile.compile_from_cps` under `Backend_input.No_fields`:
1. **Decode-Once Preamble Hoisting**:
   Analyze referenced `ScriptContext` / `TxInfo` / `ScriptInfo` fields across
   the entire `program` and hoist each needed projection **once** into top-level
   `TLet` bindings at validator entry (never re-walk the 16-field `TxInfo`
   constr per predicate).
2. **User `Data` Codecs & Fast `EqualsData`**:
   - `DecodeData ty`: fail-closed `unConstrData` / `unIData` / `unBData` /
     `unListData` / `unMapData` with `Exact_arity` (assert `nullList` on tail)
     vs `Open_arity` support, plus FAM-2 byte-length checks (`THash28` = 28B,
     `THash32` = 32B, `TAssetName` ≤ 32B) controlled by `check_policy`.
   - `EncodeData ty`: constructs canonical Plutus `Data` (`constrData`,
     `iData`, `bData`, `listData`, `mapData`).
   - `EBinop (Eq, a, b)` on `TRecord`/`TVariant`/`TOpaqueData`: lowers to
     `equalsData` when comparing against encoded `Data` (e.g., continuing inline
     datum equality in `CU-005`).
3. **Single-Pass Tail-Recursive Folds (`EFold`, `EFindUnique`)**:
   Lower `EFold` to one Z-combinator / recursive CPS loop over the underlying
   `BuiltinList` / `BuiltinMap`, fusing optional `filter` and accumulator
   update into a single traversal. Lower `EFindUnique` to a single pass that
   tracks match count (0 → `TError`, 1 → `body`, ≥ 2 → `TError`).
4. **Six-Purpose Plutus V3 Dispatch & `SUB-PARAM-1` Binders**:
   - Preserve exact Plutus V3 `ScriptInfo` tags (Minting=0, Spending=1,
     Rewarding=2, Certifying=3, Voting=4, Proposing=5) and fail-closed
     rejection on wrong purpose.
   - Emit leading lambdas for `script_params` compatible with `Apply_params`.
   - Preserve Source Map v3 spans from every `expr` `span`.

---

## 2. Proof Milestone: Direct OCaml `CU-005` English Auction Wire Battery

Add `test/backend/test_cardano_ir_auction.ml` constructing the complete
**`CU-005` English Auction** (`OPEN-WORLD-GOLDEN-SPEC.md §1`) directly as a
`Cardano_ir.program`, compiling it via `Cardano_ir.compile` at `-O3` and `-O1`,
and executing it through pinned **`pluc`** against a full accept/reject wire
battery:

- **Accept cases**:
  1. First valid bid (`NoBid` → `SomeBid`, `NewAmt >= MinBid`, signed by bidder,
     before deadline, single continuing script output with NFT + ADA + exact
     updated inline datum).
  2. Higher bid (`SomeBid(Prev)` → `SomeBid(New)`, `NewAmt > Prev.Amount`, full
     refund to `Prev.Bidder` including split across two identical UTXOs!).
  3. Close auction with winner (`SomeBid(Win)`, at/after deadline, signed by
     seller OR winner, seller paid `>= Win.Amount`, winner receives NFT).
  4. Close auction with no bids (`NoBid`, at/after deadline, signed by seller,
     seller reclaims NFT).
- **Reject cases (must evaluate to `Error` in `pluc`, never silently accept)**:
  1. Wrong `ScriptInfo` purpose (e.g., Minting instead of Spending).
  2. Missing bidder signature on `PlaceBid`.
  3. `PlaceBid` at or after `Deadline` (or `+inf` upper bound).
  4. `PlaceBid` below `MinBid` (from `NoBid`) or `<= Prev.Amount` (from `SomeBid`).
  5. Missing or short refund to previous bidder.
  6. 0 or 2 continuing script outputs (`EFindUnique` / `ContCount != 1`).
  7. Continuing output missing NFT, underpaid ADA, or tampered inline datum.
  8. `CloseAuction` before `Deadline` (or `-inf` lower bound).
  9. `CloseAuction` unauthorized signer, underpaid seller, or missing NFT to winner.
- **Size & optimization check**:
  Verify `-O3` Flat-encoded script size (`Flat_encode`) and pretty UPLC size
  are compact (orders of magnitude smaller than the legacy 215 KB residual
  bloat) and emit valid Source Map v3.

---

## 3. Verification Gates

```bash
nix develop -c dune build -j 1
nix develop -c dune runtest -j 1 test/backend
nix develop -c make test-unit test-cps test-golden-uplc
```

All `Cardano_ir` unit tests + `CU-005` `pluc` accept/reject batteries pass at
`-O3` and `-O1`; `-O3` factoring, PV11 `DropList`, and `Flat_encode` stay green.
