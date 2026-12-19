(** Single source of truth for the out-of-domain builtin table
    (DEF-A-04). [Optimize] and [Cse] both need the same may-fail
    analysis; it used to be duplicated byte-for-byte in each module,
    linked only by a "kept in sync" comment. Both now re-export the
    definition that lives here. *)

(** Builtins that abort the script when applied to out-of-domain
    arguments (empty list, wrong Data tag, division by zero, malformed
    key/point/length, out-of-range index, …). Moving an application of
    one of these from an always-evaluated position to a conditionally-
    evaluated one (under a Delay) — or vice versa — changes whether the
    script aborts, so such terms must be treated as non-total by every
    pass that moves code across evaluation positions. *)
let may_fail = function
  | Uplc_ast.DivideInteger | Uplc_ast.QuotientInteger
  | Uplc_ast.RemainderInteger | Uplc_ast.ModInteger
  | Uplc_ast.ConsByteString | Uplc_ast.IndexByteString
  | Uplc_ast.IntegerToByteString | Uplc_ast.TestBitByteString
  | Uplc_ast.WriteBitByteString | Uplc_ast.ReplicateByte
  | Uplc_ast.VerifyEd25519Signature | Uplc_ast.VerifyEcdsaSecp256k1Signature
  | Uplc_ast.VerifySchnorrSecp256k1Signature
  | Uplc_ast.Bls12_381_G1_uncompress | Uplc_ast.Bls12_381_G2_uncompress
  | Uplc_ast.Bls12_381_G1_hashToGroup | Uplc_ast.Bls12_381_G2_hashToGroup
  | Uplc_ast.DecodeUtf8
  | Uplc_ast.HeadList | Uplc_ast.TailList
  | Uplc_ast.UnConstrData | Uplc_ast.UnMapData | Uplc_ast.UnListData
  | Uplc_ast.UnIData | Uplc_ast.UnBData
  | Uplc_ast.ExpModInteger -> true
  (* uplcrane: all Ffi* builtins may fail (Pure_may_fail + Impure_io_mem);
     F32*/F64* are Pure_total and never may-fail. *)
  | Uplc_ast.FfiOpen | Uplc_ast.FfiSym | Uplc_ast.FfiCall
  | Uplc_ast.FfiAlloc | Uplc_ast.FfiFree | Uplc_ast.FfiRead
  | Uplc_ast.FfiWrite | Uplc_ast.FfiLoad32 | Uplc_ast.FfiStore32
  | Uplc_ast.FfiLoadI8 | Uplc_ast.FfiStore8 | Uplc_ast.FfiLoadU8
  | Uplc_ast.FfiLoad16 | Uplc_ast.FfiStore16 | Uplc_ast.FfiLoad64
  | Uplc_ast.FfiStore64 -> true
  (* uplcrane-v2: linear-memory ops touch mutable memory and the
     div/rem ops fail on zero / MIN/-1; other I32/Fixed ops are total. *)
  | Uplc_ast.MemLoadI8 | Uplc_ast.MemLoadU8 | Uplc_ast.MemLoadI16
  | Uplc_ast.MemLoadU16 | Uplc_ast.MemLoadI32 | Uplc_ast.MemLoadU32
  | Uplc_ast.MemLoadI64 | Uplc_ast.MemStore8 | Uplc_ast.MemStore16
  | Uplc_ast.MemStore32 | Uplc_ast.MemStore64 | Uplc_ast.MemCopy
  | Uplc_ast.MemMove | Uplc_ast.MemSet | Uplc_ast.MemCmp | Uplc_ast.MemInit
  | Uplc_ast.I32DivS | Uplc_ast.I32DivU | Uplc_ast.I32RemS | Uplc_ast.I32RemU ->
      true
  | Uplc_ast.I32Add | Uplc_ast.I32Sub | Uplc_ast.I32Mul | Uplc_ast.I32And
  | Uplc_ast.I32Or | Uplc_ast.I32Xor | Uplc_ast.I32Shl | Uplc_ast.I32ShrU
  | Uplc_ast.I32Sar | Uplc_ast.FixedMul16 | Uplc_ast.FixedDiv16 ->
      false
  | Uplc_ast.F32Add | Uplc_ast.F32Sub | Uplc_ast.F32Mul | Uplc_ast.F32Div
  | Uplc_ast.F32Lt | Uplc_ast.F64Add | Uplc_ast.F64Sub | Uplc_ast.F64Mul
  | Uplc_ast.F64Div | Uplc_ast.F64Lt -> false
  (* PV11: unValueData fails on malformed Value Data (non-Map, non-B
     currency/token keys, non-I quantities); conservative may-fail. *)
  | Uplc_ast.UnValueData -> true
  (* PV11: dropList never fails — a short list yields [], so it is total. *)
  | Uplc_ast.DropList -> false
  (* PV11: lookupCoin never fails on a well-typed Value (absent coin
     yields 0), so it is total like dropList. *)
  | Uplc_ast.LookupCoin -> false
  | _ -> false
