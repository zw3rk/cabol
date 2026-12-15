(** AdaBasic surface for the pure Plutus V3 builtins of Wave 3d-1.

    Every entry is a function-call form [NAME(args)] that lowers to one
    [Cardano_ir] unary/binary/ternary operator. The table is data: it lists
    the argument kinds (checked against the elaborated [Cardano_ir] type,
    AdaBasic has no implicit coercions) and the result type. Nothing here
    looks at a fixed policy shape.

    - Int/bytes conversion and bitwise: [INT_TO_BYTES], [BYTES_TO_INT],
      [SHIFT_BYTES], [ROTATE_BYTES], [READ_BIT], [WRITE_BITS],
      [COUNT_SET_BITS], [FIND_FIRST_SET_BIT]
    - Hash and modular arithmetic: [RIPEMD_160], [EXP_MOD_INTEGER]
    - Generic [BuiltinData]: [CONSTR_DATA], [LIST_DATA], [MAP_DATA],
      [I_DATA], [B_DATA], [UN_CONSTR_TAG], [UN_CONSTR_FIELDS], [UN_I_DATA],
      [UN_B_DATA], [UN_LIST_DATA], [UN_MAP_DATA]
    - BLS12-381: [BLS_G1_*], [BLS_G2_*], [BLS_MILLER_LOOP],
      [BLS_MUL_ML_RESULT], [BLS_FINAL_VERIFY] over the opaque
      [G1Element]/[G2Element]/[MlResult] types. *)

open Basic_check
module IR = Cabol_backend.Cardano_ir

(** What an argument must elaborate to. *)
type arg =
  | AInt  (** [Integer]-like *)
  | ABytes  (** bytes-like *)
  | ABool
  | AData  (** raw [Data] *)
  | ADataList  (** [LIST OF Data] *)
  | AIntList  (** [LIST OF Integer] *)
  | APairList  (** [LIST OF] (Data, Data) pairs, as [UN_MAP_DATA] yields *)
  | AG1
  | AG2
  | AMl

type spec = {
  args : arg list;
  build : IR.expr list -> IR.span -> IR.expr;
  res : vty;
}

let arg_ok a (t : IR.ty) =
  match a with
  | AInt -> IR.is_int_like t
  | ABytes -> IR.is_bytes_like t
  | ABool -> IR.equal_ty t IR.TBool
  | AData -> IR.equal_ty t IR.TOpaqueData
  | ADataList -> IR.equal_ty t (IR.TList IR.TOpaqueData)
  | AIntList -> IR.equal_ty t (IR.TList IR.TInt)
  | APairList ->
      IR.equal_ty t (IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ]))
  | AG1 -> IR.equal_ty t IR.TBlsG1
  | AG2 -> IR.equal_ty t IR.TBlsG2
  | AMl -> IR.equal_ty t IR.TBlsMlResult

(** The type an argument of kind [a] is expected to have (for the
    mismatch message). *)
let arg_ty = function
  | AInt -> IR.TInt
  | ABytes -> IR.TBytes
  | ABool -> IR.TBool
  | AData -> IR.TOpaqueData
  | ADataList -> IR.TList IR.TOpaqueData
  | AIntList -> IR.TList IR.TInt
  | APairList -> IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])
  | AG1 -> IR.TBlsG1
  | AG2 -> IR.TBlsG2
  | AMl -> IR.TBlsMlResult

let un op a res =
  {
    args = [ a ];
    build =
      (function [ x ] -> fun l -> IR.EUnop (op, x, l) | _ -> assert false);
    res = plain res;
  }

let bin op a b res =
  {
    args = [ a; b ];
    build =
      (function
      | [ x; y ] -> fun l -> IR.EBinop (op, x, y, l) | _ -> assert false);
    res = plain res;
  }

let tern op a b c res =
  {
    args = [ a; b; c ];
    build =
      (function
      | [ x; y; z ] -> fun l -> IR.ETernop (op, x, y, z, l)
      | _ -> assert false);
    res = plain res;
  }

(** A raw ledger [Value]: policy -> (token -> quantity). *)
let value_ty =
  IR.TMap
    { key = IR.TBytes; value = IR.TMap { key = IR.TBytes; value = IR.TInt } }

(** [Ctx.Votes]: voter -> governance-action votes. *)
let votes_ty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData }

(** Result of the datum/redeemer map lookups. *)
let data_option_ty =
  IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData }

let g1 = IR.TBlsG1
let g2 = IR.TBlsG2
let ml = IR.TBlsMlResult
let dlist = IR.TList IR.TOpaqueData
let pairs = IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])

(** Lower-cased surface name → spec. *)
let table : (string * spec) list =
  [
    (* Integer <-> bytes and bitwise. *)
    ("int_to_bytes", tern IR.IntegerToByteString ABool AInt AInt IR.TBytes);
    ("bytes_to_int", bin IR.ByteStringToInteger ABool ABytes IR.TInt);
    ("shift_bytes", bin IR.ShiftBytes ABytes AInt IR.TBytes);
    ("rotate_bytes", bin IR.RotateBytes ABytes AInt IR.TBytes);
    ("read_bit", bin IR.ReadBit ABytes AInt IR.TBool);
    ("write_bits", tern IR.WriteBits ABytes AIntList ABool IR.TBytes);
    ("count_set_bits", un IR.CountSetBits ABytes IR.TInt);
    ("find_first_set_bit", un IR.FindFirstSetBit ABytes IR.TInt);
    ("replicate_byte", bin IR.ReplicateByte AInt AInt IR.TBytes);
    (* Hash, modular arithmetic. *)
    ("ripemd_160", un IR.Ripemd160 ABytes IR.TBytes);
    ("exp_mod_integer", tern IR.ExpModInteger AInt AInt AInt IR.TInt);
    (* Generic BuiltinData. *)
    ("constr_data", bin IR.ConstrData AInt ADataList IR.TOpaqueData);
    ("list_data", un IR.ListData ADataList IR.TOpaqueData);
    ("map_data", un IR.MapData APairList IR.TOpaqueData);
    ("i_data", un IR.IData AInt IR.TOpaqueData);
    ("b_data", un IR.BData ABytes IR.TOpaqueData);
    ("un_constr_tag", un IR.UnConstrTag AData IR.TInt);
    ("un_constr_fields", un IR.UnConstrFields AData dlist);
    ("un_i_data", un IR.UnIData AData IR.TInt);
    ("un_b_data", un IR.UnBData AData IR.TBytes);
    ("un_list_data", un IR.UnListData AData dlist);
    ("un_map_data", un IR.UnMapData AData pairs);
    (* BLS12-381 G1. *)
    ("bls_g1_add", bin IR.BlsG1Add AG1 AG1 g1);
    ("bls_g1_neg", un IR.BlsG1Neg AG1 g1);
    ("bls_g1_scalar_mul", bin IR.BlsG1ScalarMul AInt AG1 g1);
    ("bls_g1_equal", bin IR.BlsG1Equal AG1 AG1 IR.TBool);
    ("bls_g1_hash_to_group", bin IR.BlsG1HashToGroup ABytes ABytes g1);
    ("bls_g1_compress", un IR.BlsG1Compress AG1 IR.TBytes);
    ("bls_g1_uncompress", un IR.BlsG1Uncompress ABytes g1);
    (* BLS12-381 G2. *)
    ("bls_g2_add", bin IR.BlsG2Add AG2 AG2 g2);
    ("bls_g2_neg", un IR.BlsG2Neg AG2 g2);
    ("bls_g2_scalar_mul", bin IR.BlsG2ScalarMul AInt AG2 g2);
    ("bls_g2_equal", bin IR.BlsG2Equal AG2 AG2 IR.TBool);
    ("bls_g2_hash_to_group", bin IR.BlsG2HashToGroup ABytes ABytes g2);
    ("bls_g2_compress", un IR.BlsG2Compress AG2 IR.TBytes);
    ("bls_g2_uncompress", un IR.BlsG2Uncompress ABytes g2);
    (* Pairing. *)
    ("bls_miller_loop", bin IR.BlsMillerLoop AG1 AG2 ml);
    ("bls_mul_ml_result", bin IR.BlsMulMlResult AMl AMl ml);
    ("bls_final_verify", bin IR.BlsFinalVerify AMl AMl IR.TBool);
  ]

let find k = List.assoc_opt k table
