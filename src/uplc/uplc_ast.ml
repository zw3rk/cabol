(** UPLC (Untyped Plutus Core) AST

    This module defines the AST for Untyped Plutus Core, the target language for
    CABOL compilation. *)

type debruijn_index = int
(** DeBruijn index for variables *)

type unique = int
(** Unique identifier for names *)

(** Names can be either DeBruijn indexed or unique names *)
type name = DeBruijn of debruijn_index | Name of string * unique

(** Built-in types *)
type builtin_type =
  | TyInteger
  | TyByteString
  | TyString
  | TyUnit
  | TyBool
  | TyList of builtin_type
  | TyPair of builtin_type * builtin_type
  | TyData

(** Constants *)
type constant =
  | Integer of Z.t (* Arbitrary precision integers *)
  | ByteString of bytes
  | String of string
  | Unit
  | Bool of bool
  | Data of data
  | List of builtin_type * constant list
  | Pair of builtin_type * builtin_type * constant * constant

and data =
  | Constr of Z.t * data list (* Constructor with tag and fields *)
  | Map of (data * data) list (* Associative map *)
  | DataList of data list (* List of data *)
  | I of Z.t (* Integer data *)
  | B of bytes (* ByteString data *)

(** Default built-in functions *)
type default_fun =
  (* Integer arithmetic *)
  | AddInteger (* Integer -> Integer -> Integer *)
  | SubtractInteger (* Integer -> Integer -> Integer *)
  | MultiplyInteger (* Integer -> Integer -> Integer *)
  | DivideInteger (* Integer -> Integer -> Integer *)
  | QuotientInteger (* Integer -> Integer -> Integer *)
  | RemainderInteger (* Integer -> Integer -> Integer *)
  | ModInteger (* Integer -> Integer -> Integer *)
  | EqualsInteger (* Integer -> Integer -> Bool *)
  | LessThanInteger (* Integer -> Integer -> Bool *)
  | LessThanEqualsInteger (* Integer -> Integer -> Bool *)
  (* ByteString operations *)
  | AppendByteString (* ByteString -> ByteString -> ByteString *)
  | ConsByteString (* Integer -> ByteString -> ByteString *)
  | SliceByteString (* Integer -> Integer -> ByteString -> ByteString *)
  | LengthOfByteString (* ByteString -> Integer *)
  | IndexByteString (* ByteString -> Integer -> Integer *)
  | EqualsByteString (* ByteString -> ByteString -> Bool *)
  | LessThanByteString (* ByteString -> ByteString -> Bool *)
  | LessThanEqualsByteString (* ByteString -> ByteString -> Bool *)
  (* Cryptographic *)
  | Sha2_256 (* ByteString -> ByteString *)
  | Sha3_256 (* ByteString -> ByteString *)
  | Blake2b_256 (* ByteString -> ByteString *)
  | VerifyEd25519Signature (* ByteString -> ByteString -> ByteString -> Bool *)
  | VerifyEcdsaSecp256k1Signature
    (* ByteString -> ByteString -> ByteString -> Bool *)
  | VerifySchnorrSecp256k1Signature
  (* ByteString -> ByteString -> ByteString -> Bool *)
  (* Bitwise operations (Chang-era: a fill/rounding Bool first) *)
  | AndByteString (* Bool -> ByteString -> ByteString -> ByteString *)
  | OrByteString (* Bool -> ByteString -> ByteString -> ByteString *)
  | XorByteString (* Bool -> ByteString -> ByteString -> ByteString *)
  | ComplementByteString (* ByteString -> ByteString *)
  | ShiftByteString (* ByteString -> Integer -> ByteString *)
  | RotateByteString (* ByteString -> Integer -> ByteString *)
  | TestBitByteString (* ByteString -> Integer -> Bool *)
  | WriteBitByteString (* ByteString -> Integer -> Bool -> ByteString *)
  | ReplicateByte (* Integer -> Integer -> ByteString *)
  (* Conversion operations *)
  | IntegerToByteString (* Bool -> Integer -> Integer -> ByteString *)
  | ByteStringToInteger (* Bool -> ByteString -> Integer *)
  (* Additional cryptographic *)
  | Blake2b_224 (* ByteString -> ByteString *)
  | Keccak_256 (* ByteString -> ByteString *)
  (* Chang-era: population-count, bit-search, RIPEMD-160, modular exponentiation *)
  | CountSetBits (* ByteString -> Integer *)
  | FindFirstSetBit (* ByteString -> Integer *)
  | Ripemd_160 (* ByteString -> ByteString *)
  | ExpModInteger (* Integer -> Integer -> Integer -> Integer *)
  (* BLS12-381 G1 operations *)
  | Bls12_381_G1_add (* G1Element -> G1Element -> G1Element *)
  | Bls12_381_G1_neg (* G1Element -> G1Element *)
  | Bls12_381_G1_scalarMul (* Integer -> G1Element -> G1Element *)
  | Bls12_381_G1_equal (* G1Element -> G1Element -> Bool *)
  | Bls12_381_G1_hashToGroup (* ByteString -> ByteString -> G1Element *)
  | Bls12_381_G1_compress (* G1Element -> ByteString *)
  | Bls12_381_G1_uncompress (* ByteString -> G1Element *)
  (* BLS12-381 G2 operations *)
  | Bls12_381_G2_add (* G2Element -> G2Element -> G2Element *)
  | Bls12_381_G2_neg (* G2Element -> G2Element *)
  | Bls12_381_G2_scalarMul (* Integer -> G2Element -> G2Element *)
  | Bls12_381_G2_equal (* G2Element -> G2Element -> Bool *)
  | Bls12_381_G2_hashToGroup (* ByteString -> ByteString -> G2Element *)
  | Bls12_381_G2_compress (* G2Element -> ByteString *)
  | Bls12_381_G2_uncompress (* ByteString -> G2Element *)
  (* BLS12-381 pairing operations *)
  | Bls12_381_millerLoop (* G1Element -> G2Element -> MlResult *)
  | Bls12_381_mulMlResult (* MlResult -> MlResult -> MlResult *)
  | Bls12_381_finalVerify (* MlResult -> MlResult -> Bool *)
  (* String operations *)
  | AppendString (* String -> String -> String *)
  | EqualsString (* String -> String -> Bool *)
  | EncodeUtf8 (* String -> ByteString *)
  | DecodeUtf8 (* ByteString -> String *)
  (* Bool operations *)
  | IfThenElse (* ∀a. Bool -> a -> a -> a *)
  (* Unit *)
  | ChooseUnit (* ∀a. Unit -> a -> a *)
  (* Tracing *)
  | Trace (* ∀a. String -> a -> a *)
  (* Pairs *)
  | FstPair (* ∀a b. Pair a b -> a *)
  | SndPair (* ∀a b. Pair a b -> b *)
  (* Lists *)
  | ChooseList (* ∀a b. List a -> b -> b -> b *)
  | MkCons (* ∀a. a -> List a -> List a *)
  | HeadList (* ∀a. List a -> a *)
  | TailList (* ∀a. List a -> List a *)
  | NullList (* ∀a. List a -> Bool *)
  | DropList (* ∀a. Integer -> List a -> List a (PV11 / CIP-132) *)
  (* Data *)
  | ChooseData (* ∀a. Data -> a -> a -> a -> a -> a -> a *)
  | ConstrData (* Integer -> List Data -> Data *)
  | MapData (* List (Pair Data Data) -> Data *)
  | ListData (* List Data -> Data *)
  | IData (* Integer -> Data *)
  | BData (* ByteString -> Data *)
  | UnConstrData (* Data -> Pair Integer (List Data) *)
  | UnMapData (* Data -> List (Pair Data Data) *)
  | UnListData (* Data -> List Data *)
  | UnIData (* Data -> Integer *)
  | UnBData (* Data -> ByteString *)
  | EqualsData (* Data -> Data -> Bool *)
  | SerialiseData (* Data -> ByteString *)
  (* PV11 Value builtins *)
  | LookupCoin (* ByteString -> ByteString -> Value -> Integer *)
  | UnValueData (* Data -> Value *)
  (* Misc *)
  | MkPairData (* Data -> Data -> Pair Data Data *)
  | MkNilData (* Unit -> List Data *)
  | MkNilPairData (* Unit -> List (Pair Data Data) *)
  (* uplcrane upstream builtins (FLAT tags 101..110) *)
  | FfiOpen (* String -> Integer *)
  | FfiSym (* Integer -> String -> Integer *)
  | FfiCall (* Integer -> String -> List Data -> Data *)
  | FfiAlloc (* Integer -> Integer *)
  | FfiFree (* Integer -> Unit *)
  | FfiRead (* Integer -> Integer -> ByteString *)
  | FfiWrite (* Integer -> ByteString -> Unit *)
  | FfiLoad32 (* Integer -> Integer -> Integer *)
  | FfiStore32 (* Integer -> Integer -> Integer -> Unit *)
  | FfiLoadI8 (* Integer -> Integer -> Integer *)
  (* uplcrane-v1-ext companion builtins (FLAT tags 111..126) *)
  | FfiStore8 (* Integer -> Integer -> Integer -> Unit *)
  | FfiLoadU8 (* Integer -> Integer -> Integer *)
  | FfiLoad16 (* Integer -> Integer -> Integer *)
  | FfiStore16 (* Integer -> Integer -> Integer -> Unit *)
  | FfiLoad64 (* Integer -> Integer -> Integer *)
  | FfiStore64 (* Integer -> Integer -> Integer -> Unit *)
  | F32Add (* Integer -> Integer -> Integer (raw f32 bits) *)
  | F32Sub (* Integer -> Integer -> Integer *)
  | F32Mul (* Integer -> Integer -> Integer *)
  | F32Div (* Integer -> Integer -> Integer *)
  | F32Lt (* Integer -> Integer -> Bool *)
  | F64Add (* Integer -> Integer -> Integer (raw f64 bits) *)
  | F64Sub (* Integer -> Integer -> Integer *)
  | F64Mul (* Integer -> Integer -> Integer *)
  | F64Div (* Integer -> Integer -> Integer *)
  | F64Lt (* Integer -> Integer -> Bool *)

(** Three-tier effect class for optimizer safety (spec section 3.2).
    [Pure_total] terms may be inlined, shared, dropped and floated;
    [Pure_may_fail] terms may fail but have no observable effect beyond
    failure; [Impure_io_mem] terms perform I/O or raw-memory effects
    whose order and multiplicity are observable and must never be
    reordered, deduplicated, sunk or dropped. *)
type effect_class = Pure_total | Pure_may_fail | Impure_io_mem

let effect_of_fun = function
  | FfiCall | FfiAlloc | FfiFree | FfiRead | FfiWrite | FfiLoad32
  | FfiStore32 | FfiLoadI8 | FfiStore8 | FfiLoadU8 | FfiLoad16
  | FfiStore16 | FfiLoad64 | FfiStore64 ->
      Impure_io_mem
  | FfiOpen | FfiSym -> Pure_may_fail
  | F32Add | F32Sub | F32Mul | F32Div | F32Lt | F64Add | F64Sub | F64Mul
  | F64Div | F64Lt ->
      Pure_total
  (* Cardano builtins that abort out-of-domain (mirrors
     [Builtin_domain.may_fail]). *)
  | DivideInteger | QuotientInteger | RemainderInteger | ModInteger
  | ConsByteString | IndexByteString | IntegerToByteString
  | TestBitByteString | WriteBitByteString | ReplicateByte
  | VerifyEd25519Signature | VerifyEcdsaSecp256k1Signature
  | VerifySchnorrSecp256k1Signature | Bls12_381_G1_uncompress
  | Bls12_381_G2_uncompress | Bls12_381_G1_hashToGroup
  | Bls12_381_G2_hashToGroup | DecodeUtf8 | HeadList | TailList
  | UnConstrData | UnMapData | UnListData | UnIData | UnBData
  | ExpModInteger | UnValueData ->
      Pure_may_fail
  | _ -> Pure_total

let is_impure_builtin b = effect_of_fun b = Impure_io_mem

let is_uplcrane_ffi = function
  | FfiOpen | FfiSym | FfiCall | FfiAlloc | FfiFree | FfiRead | FfiWrite
  | FfiLoad32 | FfiStore32 | FfiLoadI8 ->
      true
  | _ -> false

let is_uplcrane_ext_builtin = function
  | FfiStore8 | FfiLoadU8 | FfiLoad16 | FfiStore16 | FfiLoad64
  | FfiStore64 | F32Add | F32Sub | F32Mul | F32Div | F32Lt | F64Add
  | F64Sub | F64Mul | F64Div | F64Lt ->
      true
  | _ -> false

let is_ffi_builtin b = is_uplcrane_ffi b || is_uplcrane_ext_builtin b

let uplcrane_tag = function
  | FfiOpen -> Some 101
  | FfiSym -> Some 102
  | FfiCall -> Some 103
  | FfiAlloc -> Some 104
  | FfiFree -> Some 105
  | FfiRead -> Some 106
  | FfiWrite -> Some 107
  | FfiLoad32 -> Some 108
  | FfiStore32 -> Some 109
  | FfiLoadI8 -> Some 110
  | FfiStore8 -> Some 111
  | FfiLoadU8 -> Some 112
  | FfiLoad16 -> Some 113
  | FfiStore16 -> Some 114
  | FfiLoad64 -> Some 115
  | FfiStore64 -> Some 116
  | F32Add -> Some 117
  | F32Sub -> Some 118
  | F32Mul -> Some 119
  | F32Div -> Some 120
  | F32Lt -> Some 121
  | F64Add -> Some 122
  | F64Sub -> Some 123
  | F64Mul -> Some 124
  | F64Div -> Some 125
  | F64Lt -> Some 126
  | _ -> None

(** UPLC Terms *)
type term =
  | TLocated of Cabol_common.Ast.loc * term
  | Var of name
  | Delay of term (* Delay evaluation *)
  | Lambda of name * term (* Lambda abstraction *)
  | Apply of term * term (* Application *)
  | Constant of constant (* Constants *)
  | Force of term (* Force delayed computation *)
  | Error (* Error term *)
  | Builtin of default_fun (* Built-in function *)
  | Constr of int * term list
      (** UPLC 1.1.0 CIP-85 sum-of-products constructor: tag >= 0,
          strict fields evaluated left-to-right. *)
  | Case of term * term list
      (* UPLC 1.1.0 case (PV11): scrutinee plus branches. For a Bool
         scrutinee the branches are [false-branch; true-branch], in that
         order; only the chosen branch is evaluated. *)

type program = {
  version : int * int * int; (* Major, minor, patch *)
  term : term;
}
(** UPLC Program *)

(** Smart constructors *)
let mk_var name = Var name

let mk_delay t = Delay t
let mk_lambda name body = Lambda (name, body)
let mk_apply f x = Apply (f, x)
let mk_constant c = Constant c
let mk_force t = Force t
let mk_error = Error
let mk_builtin b = Builtin b
let mk_constr tag fields = Constr (tag, fields)

(** Create a program *)
let mk_program ?(version = (1, 0, 0)) term = { version; term }

(** Integer operations helpers *)
let mk_integer n = Constant (Integer (Z.of_int n))

let mk_integer_z n = Constant (Integer n)

(** String helpers *)
let mk_string s = Constant (String s)

let mk_bytestring b = Constant (ByteString b)

(** Boolean helpers *)
let mk_bool b = Constant (Bool b)

let mk_true = mk_bool true
let mk_false = mk_bool false

(** Unit helper *)
let mk_unit = Constant Unit

(** Data helpers *)
let mk_data_integer n = Constant (Data (I (Z.of_int n)))

let mk_data_bytestring b = Constant (Data (B b))
let mk_data_constr tag fields = Constant (Data ((Constr (Z.of_int tag, fields) : data)))
let mk_data_list ds = Constant (Data (DataList ds))
let mk_data_map pairs = Constant (Data (Map pairs))

(** Apply a builtin to arguments *)
let apply_builtin builtin args =
  List.fold_left mk_apply (mk_builtin builtin) args

(** Fresh name generation *)
let name_counter = ref 0

let fresh_name prefix =
  let n = !name_counter in
  incr name_counter;
  Name (prefix, n)

let reset_names () = name_counter := 0

(** Term size. Same count as the default-off pass timer in
    [Optimize] ([node_count] there): every node counts 1, including
    location wrappers. Measurement only for the lane-42
    continuation statistics ([CABOL_DEBUG_CONT_STATS=1]); never used
    to branch a rewrite. *)
let rec node_count = function
  | TLocated (_, t) | Delay t | Force t | Lambda (_, t) -> 1 + node_count t
  | Apply (f, x) -> 1 + node_count f + node_count x
  | Constr (_, fields) ->
      1 + List.fold_left (fun acc f -> acc + node_count f) 0 fields
  | Case (scrutinee, branches) ->
      1 + node_count scrutinee
      + List.fold_left (fun acc branch -> acc + node_count branch) 0 branches
  | Var _ | Constant _ | Error | Builtin _ -> 1

(** Does [term] contain any builtin matching [pred]? *)
let rec term_contains_builtin pred = function
  | TLocated (_, t) -> term_contains_builtin pred t
  | Builtin b -> pred b
  | Apply (f, x) -> term_contains_builtin pred f || term_contains_builtin pred x
  | Lambda (_, body) | Delay body | Force body -> term_contains_builtin pred body
  | Constr (_, fields) -> List.exists (term_contains_builtin pred) fields
  | Case (scrutinee, branches) ->
      term_contains_builtin pred scrutinee
      || List.exists (term_contains_builtin pred) branches
  | Var _ | Constant _ | Error -> false

let term_contains_impure t = term_contains_builtin is_impure_builtin t

let term_contains_ffi t = term_contains_builtin is_ffi_builtin t

(** Render a name for textual UPLC. Named binders include their unique so
    distinct internal binders cannot collapse to one textual identifier. *)
let textual_name = function
  | DeBruijn i -> Printf.sprintf "!%d" i
  | Name (s, u) -> Printf.sprintf "%s_%d" s u

(** Convert name to string for debugging *)
let string_of_name = function
  | DeBruijn i -> Printf.sprintf "_%d" i
  | Name (s, u) -> Printf.sprintf "%s_%d" s u

(** Convert builtin to string *)
let string_of_builtin = function
  | AddInteger -> "addInteger"
  | SubtractInteger -> "subtractInteger"
  | MultiplyInteger -> "multiplyInteger"
  | DivideInteger -> "divideInteger"
  | QuotientInteger -> "quotientInteger"
  | RemainderInteger -> "remainderInteger"
  | ModInteger -> "modInteger"
  | EqualsInteger -> "equalsInteger"
  | LessThanInteger -> "lessThanInteger"
  | LessThanEqualsInteger -> "lessThanEqualsInteger"
  | AppendByteString -> "appendByteString"
  | ConsByteString -> "consByteString"
  | SliceByteString -> "sliceByteString"
  | LengthOfByteString -> "lengthOfByteString"
  | IndexByteString -> "indexByteString"
  | EqualsByteString -> "equalsByteString"
  | LessThanByteString -> "lessThanByteString"
  | LessThanEqualsByteString -> "lessThanEqualsByteString"
  | Sha2_256 -> "sha2_256"
  | Sha3_256 -> "sha3_256"
  | Blake2b_256 -> "blake2b_256"
  | VerifyEd25519Signature -> "verifyEd25519Signature"
  | VerifyEcdsaSecp256k1Signature -> "verifyEcdsaSecp256k1Signature"
  | VerifySchnorrSecp256k1Signature -> "verifySchnorrSecp256k1Signature"
  | AppendString -> "appendString"
  | EqualsString -> "equalsString"
  | EncodeUtf8 -> "encodeUtf8"
  | DecodeUtf8 -> "decodeUtf8"
  | IfThenElse -> "ifThenElse"
  | ChooseUnit -> "chooseUnit"
  | Trace -> "trace"
  | FstPair -> "fstPair"
  | SndPair -> "sndPair"
  | ChooseList -> "chooseList"
  | MkCons -> "mkCons"
  | HeadList -> "headList"
  | TailList -> "tailList"
  | NullList -> "nullList"
  | DropList -> "dropList"
  | ChooseData -> "chooseData"
  | ConstrData -> "constrData"
  | MapData -> "mapData"
  | ListData -> "listData"
  | IData -> "iData"
  | BData -> "bData"
  | UnConstrData -> "unConstrData"
  | UnMapData -> "unMapData"
  | UnListData -> "unListData"
  | UnIData -> "unIData"
  | UnBData -> "unBData"
  | EqualsData -> "equalsData"
  | SerialiseData -> "serialiseData"
  | LookupCoin -> "lookupCoin"
  | UnValueData -> "unValueData"
  | MkPairData -> "mkPairData"
  | MkNilData -> "mkNilData"
  | MkNilPairData -> "mkNilPairData"
  (* Bitwise operations *)
  | AndByteString -> "andByteString"
  | OrByteString -> "orByteString"
  | XorByteString -> "xorByteString"
  | ComplementByteString -> "complementByteString"
  | ShiftByteString -> "shiftByteString"
  | RotateByteString -> "rotateByteString"
  | TestBitByteString -> "readBit"
  | WriteBitByteString -> "writeBits"
  | ReplicateByte -> "replicateByte"
  (* Conversion operations *)
  | IntegerToByteString -> "integerToByteString"
  | ByteStringToInteger -> "byteStringToInteger"
  (* Additional cryptographic *)
  | Blake2b_224 -> "blake2b_224"
  | Keccak_256 -> "keccak_256"
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation. *)
  | CountSetBits -> "countSetBits"
  | FindFirstSetBit -> "findFirstSetBit"
  | Ripemd_160 -> "ripemd_160"
  | ExpModInteger -> "expModInteger"
  (* BLS12-381 G1 operations *)
  | Bls12_381_G1_add -> "bls12_381_G1_add"
  | Bls12_381_G1_neg -> "bls12_381_G1_neg"
  | Bls12_381_G1_scalarMul -> "bls12_381_G1_scalarMul"
  | Bls12_381_G1_equal -> "bls12_381_G1_equal"
  | Bls12_381_G1_hashToGroup -> "bls12_381_G1_hashToGroup"
  | Bls12_381_G1_compress -> "bls12_381_G1_compress"
  | Bls12_381_G1_uncompress -> "bls12_381_G1_uncompress"
  (* BLS12-381 G2 operations *)
  | Bls12_381_G2_add -> "bls12_381_G2_add"
  | Bls12_381_G2_neg -> "bls12_381_G2_neg"
  | Bls12_381_G2_scalarMul -> "bls12_381_G2_scalarMul"
  | Bls12_381_G2_equal -> "bls12_381_G2_equal"
  | Bls12_381_G2_hashToGroup -> "bls12_381_G2_hashToGroup"
  | Bls12_381_G2_compress -> "bls12_381_G2_compress"
  | Bls12_381_G2_uncompress -> "bls12_381_G2_uncompress"
  (* BLS12-381 pairing operations *)
  | Bls12_381_millerLoop -> "bls12_381_millerLoop"
  | Bls12_381_mulMlResult -> "bls12_381_mulMlResult"
  | Bls12_381_finalVerify -> "bls12_381_finalVerify"
  | FfiOpen -> "ffiOpen"
  | FfiSym -> "ffiSym"
  | FfiCall -> "ffiCall"
  | FfiAlloc -> "ffiAlloc"
  | FfiFree -> "ffiFree"
  | FfiRead -> "ffiRead"
  | FfiWrite -> "ffiWrite"
  | FfiLoad32 -> "ffiLoad32"
  | FfiStore32 -> "ffiStore32"
  | FfiLoadI8 -> "ffiLoadI8"
  | FfiStore8 -> "ffiStore8"
  | FfiLoadU8 -> "ffiLoadU8"
  | FfiLoad16 -> "ffiLoad16"
  | FfiStore16 -> "ffiStore16"
  | FfiLoad64 -> "ffiLoad64"
  | FfiStore64 -> "ffiStore64"
  | F32Add -> "f32Add"
  | F32Sub -> "f32Sub"
  | F32Mul -> "f32Mul"
  | F32Div -> "f32Div"
  | F32Lt -> "f32Lt"
  | F64Add -> "f64Add"
  | F64Sub -> "f64Sub"
  | F64Mul -> "f64Mul"
  | F64Div -> "f64Div"
  | F64Lt -> "f64Lt"
