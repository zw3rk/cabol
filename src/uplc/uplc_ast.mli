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
  (* Bitwise operations *)
  | AndByteString (* ByteString -> ByteString -> ByteString *)
  | OrByteString (* ByteString -> ByteString -> ByteString *)
  | XorByteString (* ByteString -> ByteString -> ByteString *)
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
  (* uplcrane-v2 extended builtins (FLAT tag 127 + unsigned LEB128 ext_id 0..30) *)
  | MemLoadI8
  | MemLoadU8
  | MemLoadI16
  | MemLoadU16
  | MemLoadI32
  | MemLoadU32
  | MemLoadI64
  | MemStore8
  | MemStore16
  | MemStore32
  | MemStore64
  | MemCopy
  | MemMove
  | MemSet
  | MemCmp
  | MemInit
  | I32Add
  | I32Sub
  | I32Mul
  | I32DivS
  | I32DivU
  | I32RemS
  | I32RemU
  | I32And
  | I32Or
  | I32Xor
  | I32Shl
  | I32ShrU
  | I32Sar
  | FixedMul16
  | FixedDiv16

(** Three-tier effect class (spec section 3.2). *)
type effect_class = Pure_total | Pure_may_fail | Impure_io_mem

val effect_of_fun : default_fun -> effect_class
val is_impure_builtin : default_fun -> bool

(** Upstream uplcrane tags 101..110. *)
val is_uplcrane_ffi : default_fun -> bool

(** Companion tags 111..126. *)
val is_uplcrane_ext_builtin : default_fun -> bool

(** uplcrane-v2 extended builtins (tag 127 + LEB128 ext_id 0..30). *)
val is_uplcrane_v2_builtin : default_fun -> bool

(** Any uplcrane builtin: tags 101..110, 111..126, or v2 tag 127. *)
val is_ffi_builtin : default_fun -> bool

val uplcrane_v2_ext_id : default_fun -> int option
val uplcrane_v2_of_ext_id : int -> default_fun option

(** FLAT tag for uplcrane builtins, [None] for Cardano builtins. *)
val uplcrane_tag : default_fun -> int option

(** UPLC Terms *)
type term =
  | TLocated of Cabol_common.Ast.loc * term
      (** Source provenance. Semantically transparent and omitted from UPLC
          serialization. *)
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
      (** UPLC 1.1.0 case (PV11): scrutinee plus branches. For a Bool
          scrutinee the branches are [false-branch; true-branch], in that
          order; only the chosen branch is evaluated. *)

type program = {
  version : int * int * int; (* Major, minor, patch *)
  term : term;
}
(** UPLC Program *)

val mk_var : name -> term
(** Smart constructors *)

val mk_delay : term -> term
val mk_lambda : name -> term -> term
val mk_apply : term -> term -> term
val mk_constant : constant -> term
val mk_force : term -> term
val mk_error : term
val mk_builtin : default_fun -> term
val mk_constr : int -> term list -> term

val mk_program : ?version:int * int * int -> term -> program
(** Create a program *)

val mk_integer : int -> term
(** Integer operations helpers *)

val mk_integer_z : Z.t -> term

val mk_string : string -> term
(** String helpers *)

val mk_bytestring : bytes -> term

val mk_bool : bool -> term
(** Boolean helpers *)

val mk_true : term
val mk_false : term

val mk_unit : term
(** Unit helper *)

val mk_data_integer : int -> term
(** Data helpers *)

val mk_data_bytestring : bytes -> term
val mk_data_constr : int -> data list -> term
val mk_data_list : data list -> term
val mk_data_map : (data * data) list -> term

val apply_builtin : default_fun -> term list -> term
(** Apply a builtin to arguments *)

val fresh_name : string -> name
(** Fresh name generation *)

val reset_names : unit -> unit

val node_count : term -> int
(** Term size (every node counts 1, including location wrappers).
    Measurement only (lane-42 continuation statistics); never used to
    branch a rewrite. *)

val textual_name : name -> string
(** Render a binder or occurrence for textual UPLC. *)

val string_of_name : name -> string
(** Convert name to string for debugging *)

val string_of_builtin : default_fun -> string
(** Convert builtin to string *)

(** Does the term contain any [Impure_io_mem] builtin application? *)
val term_contains_impure : term -> bool

(** Does the term contain any uplcrane builtin (tags 101..126 or v2 tag 127)? *)
val term_contains_ffi : term -> bool
val term_contains_uplcrane_v2 : term -> bool
val term_contains_builtin : (default_fun -> bool) -> term -> bool
