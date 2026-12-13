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
  (* PV11: unValueData fails on malformed Value Data (non-Map, non-B
     currency/token keys, non-I quantities); conservative may-fail. *)
  | Uplc_ast.UnValueData -> true
  (* PV11: dropList never fails — a short list yields [], so it is total. *)
  | Uplc_ast.DropList -> false
  (* PV11: lookupCoin never fails on a well-typed Value (absent coin
     yields 0), so it is total like dropList. *)
  | Uplc_ast.LookupCoin -> false
  | _ -> false
