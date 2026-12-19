(** Pretty-printer for CPS AST *)

open Cps_ast
open Format

(** Convert bytes to hex string for display *)
let bytes_to_hex b =
  let len = Bytes.length b in
  let hex = Bytes.create (len * 2) in
  for i = 0 to len - 1 do
    let byte = Char.code (Bytes.get b i) in
    let hi = byte lsr 4 and lo = byte land 0xf in
    let hex_char n = if n < 10 then Char.chr (n + Char.code '0') else Char.chr (n - 10 + Char.code 'a') in
    Bytes.set hex (i * 2) (hex_char hi);
    Bytes.set hex (i * 2 + 1) (hex_char lo)
  done;
  hex

(** Print a value *)
let pp_value fmt = function
  | VInt n -> fprintf fmt "%d" n
  | VInteger z -> fprintf fmt "%s" (Z.to_string z)
  | VString s -> fprintf fmt "%S" s
  | VByteString b -> fprintf fmt "#%s" (Bytes.to_string (bytes_to_hex b))
  | VBool b -> fprintf fmt "%b" b
  | VUnit -> fprintf fmt "()"
  | VBuiltin b -> fprintf fmt "builtin:%s" b

(** Print a primitive operation *)
let pp_primop fmt = function
  | PAdd -> fprintf fmt "+"
  | PSub -> fprintf fmt "-"
  | PMul -> fprintf fmt "*"
  | PDiv -> fprintf fmt "/"
  | PQuotient -> fprintf fmt "quotientInteger"
  | PRemainder -> fprintf fmt "remainderInteger"
  | PMod -> fprintf fmt "modInteger"
  | PEq -> fprintf fmt "=="
  | PLt -> fprintf fmt "<"
  | PLte -> fprintf fmt "<="
  | PConcat -> fprintf fmt "concat"
  | PLength -> fprintf fmt "length"
  | PAppendString -> fprintf fmt "appendString"
  | PEqualsString -> fprintf fmt "equalsString"
  | PEncodeUtf8 -> fprintf fmt "encodeUtf8"
  | PDecodeUtf8 -> fprintf fmt "decodeUtf8"
  | PChooseData -> fprintf fmt "chooseData"
  | PChooseUnit -> fprintf fmt "chooseUnit"
  | PMkNilPairData -> fprintf fmt "mkNilPairData"
  | PListContains -> fprintf fmt "listContains"
  | PListLength -> fprintf fmt "listLength"
  | PListNth -> fprintf fmt "listNth"
  | PHeadList -> fprintf fmt "headList"
  | PTailList -> fprintf fmt "tailList"
  | PDropList -> fprintf fmt "dropList"
  | PSha256 -> fprintf fmt "sha2_256"
  | PSha3_256 -> fprintf fmt "sha3_256"
  | PBlake2b_256 -> fprintf fmt "blake2b_256"
  | PBlake2b_224 -> fprintf fmt "blake2b_224"
  | PKeccak_256 -> fprintf fmt "keccak_256"
  | PVerifyEd25519Signature -> fprintf fmt "verifyEd25519Signature"
  | PVerifyEcdsaSecp256k1Signature ->
      fprintf fmt "verifyEcdsaSecp256k1Signature"
  | PVerifySchnorrSecp256k1Signature ->
      fprintf fmt "verifySchnorrSecp256k1Signature"
  (* BLS12-381 *)
  | PBls12_381_G1_add -> fprintf fmt "bls12_381_G1_add"
  | PBls12_381_G1_neg -> fprintf fmt "bls12_381_G1_neg"
  | PBls12_381_G1_scalarMul -> fprintf fmt "bls12_381_G1_scalarMul"
  | PBls12_381_G1_equal -> fprintf fmt "bls12_381_G1_equal"
  | PBls12_381_G1_hashToGroup -> fprintf fmt "bls12_381_G1_hashToGroup"
  | PBls12_381_G1_compress -> fprintf fmt "bls12_381_G1_compress"
  | PBls12_381_G1_uncompress -> fprintf fmt "bls12_381_G1_uncompress"
  | PBls12_381_G2_add -> fprintf fmt "bls12_381_G2_add"
  | PBls12_381_G2_neg -> fprintf fmt "bls12_381_G2_neg"
  | PBls12_381_G2_scalarMul -> fprintf fmt "bls12_381_G2_scalarMul"
  | PBls12_381_G2_equal -> fprintf fmt "bls12_381_G2_equal"
  | PBls12_381_G2_hashToGroup -> fprintf fmt "bls12_381_G2_hashToGroup"
  | PBls12_381_G2_compress -> fprintf fmt "bls12_381_G2_compress"
  | PBls12_381_G2_uncompress -> fprintf fmt "bls12_381_G2_uncompress"
  | PBls12_381_millerLoop -> fprintf fmt "bls12_381_millerLoop"
  | PBls12_381_mulMlResult -> fprintf fmt "bls12_381_mulMlResult"
  | PBls12_381_finalVerify -> fprintf fmt "bls12_381_finalVerify"
  (* Bitwise ByteString *)
  | PAndByteString -> fprintf fmt "andByteString"
  | POrByteString -> fprintf fmt "orByteString"
  | PXorByteString -> fprintf fmt "xorByteString"
  | PComplementByteString -> fprintf fmt "complementByteString"
  | PShiftByteString -> fprintf fmt "shiftByteString"
  | PRotateByteString -> fprintf fmt "rotateByteString"
  | PTestBitByteString -> fprintf fmt "readBit"
  | PWriteBitByteString -> fprintf fmt "writeBits"
  | PReplicateByte -> fprintf fmt "replicateByte"
  | PConsByteString -> fprintf fmt "consByteString"
  | PIndexByteString -> fprintf fmt "indexByteString"
  (* Conversion *)
  | PIntegerToByteString -> fprintf fmt "integerToByteString"
  | PByteStringToInteger -> fprintf fmt "byteStringToInteger"
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation *)
  | PCountSetBits -> fprintf fmt "countSetBits"
  | PFindFirstSetBit -> fprintf fmt "findFirstSetBit"
  | PRipemd_160 -> fprintf fmt "ripemd_160"
  | PExpModInteger -> fprintf fmt "expModInteger"
  | PMkNilIntegerList -> fprintf fmt "mkNilIntegerList"
  | PAppendByteString -> fprintf fmt "appendByteString"
  | PSliceByteString -> fprintf fmt "sliceByteString"
  | PLengthOfByteString -> fprintf fmt "lengthOfByteString"
  | PEqualsByteString -> fprintf fmt "equalsByteString"
  | PLessThanByteString -> fprintf fmt "lessThanByteString"
  | PLessThanEqualsByteString -> fprintf fmt "lessThanEqualsByteString"
  | PUnConstrData -> fprintf fmt "unConstrData"
  | PFstPair -> fprintf fmt "fstPair"
  | PSndPair -> fprintf fmt "sndPair"
  | PNullList -> fprintf fmt "nullList"
  | PUnIData -> fprintf fmt "unIData"
  | PUnBData -> fprintf fmt "unBData"
  | PConstrData -> fprintf fmt "constrData"
  | PListData -> fprintf fmt "listData"
  | PUnListData -> fprintf fmt "unListData"
  | PUnMapData -> fprintf fmt "unMapData"
  | PIData -> fprintf fmt "iData"
  | PBData -> fprintf fmt "bData"
  | PMapData -> fprintf fmt "mapData"
  | PMkPairData -> fprintf fmt "mkPairData"
  | PEqualsData -> fprintf fmt "equalsData"
  | PSerialiseData -> fprintf fmt "serialiseData"
  | PLookupCoin -> fprintf fmt "lookupCoin"
  | PMkNilData -> fprintf fmt "mkNilData"
  | PMkCons -> fprintf fmt "mkCons"
  | PError -> fprintf fmt "error"
  | PTrace -> fprintf fmt "trace"
  | PFfiOpen -> fprintf fmt "ffiOpen"
  | PFfiSym -> fprintf fmt "ffiSym"
  | PFfiCall -> fprintf fmt "ffiCall"
  | PFfiAlloc -> fprintf fmt "ffiAlloc"
  | PFfiFree -> fprintf fmt "ffiFree"
  | PFfiRead -> fprintf fmt "ffiRead"
  | PFfiWrite -> fprintf fmt "ffiWrite"
  | PFfiLoad32 -> fprintf fmt "ffiLoad32"
  | PFfiStore32 -> fprintf fmt "ffiStore32"
  | PFfiLoadI8 -> fprintf fmt "ffiLoadI8"
  | PFfiStore8 -> fprintf fmt "ffiStore8"
  | PFfiLoadU8 -> fprintf fmt "ffiLoadU8"
  | PFfiLoad16 -> fprintf fmt "ffiLoad16"
  | PFfiStore16 -> fprintf fmt "ffiStore16"
  | PFfiLoad64 -> fprintf fmt "ffiLoad64"
  | PFfiStore64 -> fprintf fmt "ffiStore64"
  | PF32Add -> fprintf fmt "f32Add"
  | PF32Sub -> fprintf fmt "f32Sub"
  | PF32Mul -> fprintf fmt "f32Mul"
  | PF32Div -> fprintf fmt "f32Div"
  | PF32Lt -> fprintf fmt "f32Lt"
  | PF64Add -> fprintf fmt "f64Add"
  | PF64Sub -> fprintf fmt "f64Sub"
  | PF64Mul -> fprintf fmt "f64Mul"
  | PF64Div -> fprintf fmt "f64Div"
  | PF64Lt -> fprintf fmt "f64Lt"
  | PMemLoadI8 -> fprintf fmt "memLoadI8"
  | PMemLoadU8 -> fprintf fmt "memLoadU8"
  | PMemLoadI16 -> fprintf fmt "memLoadI16"
  | PMemLoadU16 -> fprintf fmt "memLoadU16"
  | PMemLoadI32 -> fprintf fmt "memLoadI32"
  | PMemLoadU32 -> fprintf fmt "memLoadU32"
  | PMemLoadI64 -> fprintf fmt "memLoadI64"
  | PMemStore8 -> fprintf fmt "memStore8"
  | PMemStore16 -> fprintf fmt "memStore16"
  | PMemStore32 -> fprintf fmt "memStore32"
  | PMemStore64 -> fprintf fmt "memStore64"
  | PMemCopy -> fprintf fmt "memCopy"
  | PMemMove -> fprintf fmt "memMove"
  | PMemSet -> fprintf fmt "memSet"
  | PMemCmp -> fprintf fmt "memCmp"
  | PMemInit -> fprintf fmt "memInit"
  | PI32Add -> fprintf fmt "i32Add"
  | PI32Sub -> fprintf fmt "i32Sub"
  | PI32Mul -> fprintf fmt "i32Mul"
  | PI32DivS -> fprintf fmt "i32DivS"
  | PI32DivU -> fprintf fmt "i32DivU"
  | PI32RemS -> fprintf fmt "i32RemS"
  | PI32RemU -> fprintf fmt "i32RemU"
  | PI32And -> fprintf fmt "i32And"
  | PI32Or -> fprintf fmt "i32Or"
  | PI32Xor -> fprintf fmt "i32Xor"
  | PI32Shl -> fprintf fmt "i32Shl"
  | PI32ShrU -> fprintf fmt "i32ShrU"
  | PI32Sar -> fprintf fmt "i32Sar"
  | PFixedMul16 -> fprintf fmt "fixedMul16"
  | PFixedDiv16 -> fprintf fmt "fixedDiv16"

(** Print a term *)
let rec pp_term fmt = function
  | TLocated (_, term) -> pp_term fmt term
  | TValue v -> pp_value fmt v
  | TVar x -> fprintf fmt "%s" x
  | TLet (x, e1, e2) ->
      fprintf fmt "@[<v>let %s =@ %a in@ %a@]" x pp_term e1 pp_term e2
  | TLetCont (k, params, e1, e2) ->
      fprintf fmt "@[<v>letcont %s(%a) =@ %a in@ %a@]" k
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ", ") pp_print_string)
        params pp_term e1 pp_term e2
  | TApp (f, args) ->
      fprintf fmt "@[<hv>(%a@ %a)@]" pp_term f
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt "@ ") pp_term)
        args
  | TContApp (k, args) ->
      fprintf fmt "@[<hv>jump %s(%a)@]" k
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ",@ ") pp_term)
        args
  | TPrimApp (op, args, k) ->
      fprintf fmt "@[<hv>%a(%a) -> %s@]" pp_primop op
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ",@ ") pp_term)
        args k
  | TIf (test, t, f) ->
      fprintf fmt "@[<v>if %a then@ %a@ else@ %a@]" pp_term test pp_term t
        pp_term f
  | TSelect (e, l) -> fprintf fmt "%a.%s" pp_term e l
  | TConstr (tag, fields) ->
      if fields = [] then fprintf fmt "(constr %d)" tag
      else
        fprintf fmt "@[<hv>(constr %d@ %a)@]" tag
          (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt "@ ") pp_term)
          fields
  | TCase (scrutinee, branches) ->
      fprintf fmt "@[<hv>(case@ %a@ %a)@]" pp_term scrutinee
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt "@ ") pp_term)
        branches
  | THalt e -> fprintf fmt "halt(%a)" pp_term e
  | TError msg -> fprintf fmt "error(%S)" msg

(** Print a program *)
let pp_program fmt prog =
  fprintf fmt "@[<v>CPS Contract: %s@," prog.name;
  fprintf fmt "Parameters: %a@,"
    (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ", ") pp_print_string)
    prog.params;
  fprintf fmt "Body:@,%a@]" pp_term prog.body

(** Convert to string *)
let term_to_string t = asprintf "%a" pp_term t

let program_to_string p = asprintf "%a" pp_program p
