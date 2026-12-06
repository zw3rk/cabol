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
    (exact Plutus V3 integral `IntervalBound` semantics: each finite bound is
    normalised once in the preamble, `lo = closed ? L : L+1`,
    `hi = closed ? U : U-1`; then `StartsAtOrAfter: d <= lo`,
    `StartsAfter: d < lo`, `EndsBefore: hi < d`, `EndsAtOrBefore: hi <= d`;
    `PosInf`/`NegInf` on the constrained side is `false`; a closure flag other
    than 0/1 is a hard error).
  - `collection`: `TxInputs | TxRefInputs | TxOutputs | TxSignatories | TxMintFlattened | TxWithdrawals | TxCerts | TxVotes | TxProposals | UserList of expr`.
    `UserList` over `TList t` decodes each head cell fail-closed as `t`; over
    `TMap {key; value}` it binds `TTuple [key; value]` pairs;
    `TxWithdrawals`/`TxVotes` bind `(key, value)` pair tuples.
  - `txout_proj`: `OutPaymentPkh | OutScriptHash | OutPaysPkh expr | OutPaysScript expr | OutAddressData | OutLovelace | OutAsset { policy; token } | OutInlineDatum | OutHasInlineDatum`.
  - `expr`: literals, `EVar`, `ELet`, `ECall`, `EUnop`, `EBinop`, `ETernop`,
    `EIf`, `EMakeRecord`, `EProject`, `EMakeVariant`, `EMatchVariant`,
    `EOwnTxOutRef`, `EOwnScriptHash`, `EDatum`, `ERedeemer`, `EScriptSubject`,
    `EValidTime`, `ETxOutProj`, `EFold` (with 0-based `index_var` preserving
    UTXO multiplicity), `EFindUnique` (fails closed on 0 or ≥ 2 matches),
    `EMapLookup (map, key)` (first-match lookup in a `TMap`; result
    `TOption {some_tag = 0; none_tag = 1; elem = value}`),
    `ERequire`, `EReject`.
- **Program & Validation**:
  - `fn_decl`, `program` (with `purpose : Script_context.purpose option`,
    typed `script_params : (string * ty) list` for `SUB-PARAM-1` sidecar
    application, `check_policy`, `source_path`).
  - `val validate : program -> (unit, Diagnostic.t list) result`: enforces
    acyclic helper call graph, type agreement, purpose legality (e.g.
    `EOwnTxOutRef` / `EDatum` only under `Spending`), and emits R1/R2
    unconditional-accept warning when `purpose = None` and `body` is trivially
    true (`EUnit`, pure lets, `require true`), type-checks helpers and the body
    with the typed script params in scope, and rejects the lowering-reserved
    name prefixes `cir_` / `cirjoin_` on every user binder, param and helper
    (`CIR-E-RESERVED`).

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
     `unListData` / `unMapData` with `Exact_arity` (walk `n` tails, assert
     `nullList` once; no `PListLength` loop) vs `Open_arity` (a single
     `headList` probe of the `(n-1)`-th tail), plus FAM-2 byte-length checks
     (`THash28` = 28B, `THash32` = 32B, `TAssetName` ≤ 32B) controlled by
     `check_policy`. Shape validators are single-exit (a Bool computed through
     small branches, tested once). Decoding is shallow: nested fields are
     checked when projected or matched.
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
   - Emit leading lambdas for `script_params` compatible with `Apply_params`;
     each raw param is decoded once in the preamble as its declared type.
   - Preserve Source Map v3 spans from every `expr` `span`.
5. **Join points (Wave 1B, BLOCKING-1)**: every site that sends the caller
   continuation to more than one branch jumps to a `cirjoin_k_<n>` join
   (`join cx sp k f` binds `cirjoin_k_<n> [x] = k x` once). `Codegen_textual`
   emits `cirjoin_k_*` continuations once (same profit test as `shared_k_` /
   `lane86join_k_`; the gate is keyed by name, so other languages are
   unchanged). Without it CU-005 copied continuations exponentially
   (5,975 CPS nodes -> 4.3 M UPLC nodes, 37,693 B Flat).
6. **Hygiene (BLOCKING-3/6)**: every user binder is alpha-renamed to a fresh
   `cir_<name>_<n>` CPS variable (source name and span kept in the Source Map
   `loc_map`); helper call arguments are all lowered to fresh temporaries
   before any helper parameter is bound.
7. **Debug labels**: `compile ~debug_labels:true` makes each error term first
   `trace "<message> @<file>:<line>"` (guarded so the optimizer cannot drop
   it). Test-only; labels are exact only at `-O1` (`-O3` hoists total
   `trace` calls).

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
