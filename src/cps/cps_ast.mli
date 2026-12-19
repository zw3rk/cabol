(** CPS (Continuation-Passing Style) AST for CABOL

    This module defines a simplified AST suitable for compilation to UPLC. All
    control flow is made explicit through continuations. *)

(** {1 Types} *)

type var = string
(** Variable names in CPS form *)

type cont = string
(** Continuation identifiers *)

(** How a value is encoded at runtime.
    - [ChurchEncoded]: nested Church-pair encoding (FstPair/SndPair on lambdas)
    - [PlutusData]: Plutus Data encoding (UnConstrData/SndPair/HeadList/TailList) *)
type value_encoding = ChurchEncoded | PlutusData

(** Primitive values *)
type value =
  | VInt of int (* Integer literal *)
  | VInteger of Z.t (* Arbitrary-precision integer literal *)
  | VString of string (* String literal *)
  | VByteString of bytes (* Raw byte string literal *)
  | VBool of bool (* Boolean literal *)
  | VUnit (* Unit value *)
  | VBuiltin of string (* Built-in function name *)

(** Primitive operations corresponding to CABOL operations *)
type primop =
  (* Arithmetic *)
  | PAdd
  | PSub
  | PMul
  | PDiv
  | PQuotient
  | PRemainder
  | PMod
  (* Comparison — PGt/PGte/PNeq are desugared during CPS transform *)
  | PEq
  | PLt
  | PLte
  (* String operations *)
  | PConcat
  | PLength
  | PAppendString
  | PEqualsString
  | PEncodeUtf8
  | PDecodeUtf8
  | PChooseData
  | PChooseUnit
  | PMkNilPairData
  (* List operations *)
  | PListContains
  | PListLength
  | PListNth
  | PHeadList
  | PTailList
  | PDropList (* Integer -> List a -> List a (DropList builtin, 1 force) *)
  (* Cryptographic operations *)
  | PSha256
  | PSha3_256
  | PBlake2b_256
  | PBlake2b_224
  | PKeccak_256
  | PVerifyEd25519Signature
  | PVerifyEcdsaSecp256k1Signature
  | PVerifySchnorrSecp256k1Signature
  (* BLS12-381 G1 operations *)
  | PBls12_381_G1_add
  | PBls12_381_G1_neg
  | PBls12_381_G1_scalarMul
  | PBls12_381_G1_equal
  | PBls12_381_G1_hashToGroup
  | PBls12_381_G1_compress
  | PBls12_381_G1_uncompress
  (* BLS12-381 G2 operations *)
  | PBls12_381_G2_add
  | PBls12_381_G2_neg
  | PBls12_381_G2_scalarMul
  | PBls12_381_G2_equal
  | PBls12_381_G2_hashToGroup
  | PBls12_381_G2_compress
  | PBls12_381_G2_uncompress
  (* BLS12-381 pairing operations *)
  | PBls12_381_millerLoop
  | PBls12_381_mulMlResult
  | PBls12_381_finalVerify
  (* Bitwise / structural ByteString operations *)
  | PAndByteString
  | POrByteString
  | PXorByteString
  | PComplementByteString
  | PShiftByteString
  | PRotateByteString
  | PTestBitByteString
  | PWriteBitByteString
  | PReplicateByte
  | PConsByteString
  | PIndexByteString
  (* ByteString <-> Integer conversion *)
  | PIntegerToByteString
  | PByteStringToInteger
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation *)
  | PCountSetBits
  | PFindFirstSetBit
  | PRipemd_160
  | PExpModInteger
  (* Empty native integer list (writeBits indices base) *)
  | PMkNilIntegerList
  (* ByteString operations *)
  | PAppendByteString
  | PSliceByteString
  | PLengthOfByteString
  | PEqualsByteString
  | PLessThanByteString
  | PLessThanEqualsByteString
  (* Data destructuring — used for V3 ScriptContext access *)
  | PUnConstrData    (* Data -> Pair Integer (List Data) *)
  | PFstPair         (* Pair a b -> a *)
  | PSndPair         (* Pair a b -> b *)
  | PNullList        (* List a -> Bool *)
  | PUnIData         (* Data -> Integer *)
  | PUnBData         (* Data -> ByteString *)
  | PConstrData      (* Integer -> List Data -> Data *)
  | PListData        (* List Data -> Data *)
  | PUnListData      (* Data -> List Data *)
  | PUnMapData       (* Data -> List (Pair Data Data) *)
  | PIData           (* Integer -> Data *)
  | PBData           (* ByteString -> Data *)
  | PMapData         (* List (Pair Data Data) -> Data *)
  | PMkPairData      (* Data -> Data -> Pair Data Data *)
  | PEqualsData      (* Data -> Data -> Bool *)
  | PSerialiseData   (* Data -> ByteString *)
  | PLookupCoin      (* ByteString -> ByteString -> Data -> Integer
                        (PV11: lookupCoin currency token (unValueData data)) *)
  (* List construction *)
  | PMkNilData       (* Unit -> List Data *)
  | PMkCons          (* a -> List a -> List a *)
  (* Error *)
  | PError
  (* Debug/Trace *)
  | PTrace
  (* uplcrane FFI primitives (tags 101..126) *)
  | PFfiOpen
  | PFfiSym
  | PFfiCall
  | PFfiAlloc
  | PFfiFree
  | PFfiRead
  | PFfiWrite
  | PFfiLoad32
  | PFfiStore32
  | PFfiLoadI8
  | PFfiStore8
  | PFfiLoadU8
  | PFfiLoad16
  | PFfiStore16
  | PFfiLoad64
  | PFfiStore64
  | PF32Add
  | PF32Sub
  | PF32Mul
  | PF32Div
  | PF32Lt
  | PF64Add
  | PF64Sub
  | PF64Mul
  | PF64Div
  | PF64Lt
  | PMemLoadI8
  | PMemLoadU8
  | PMemLoadI16
  | PMemLoadU16
  | PMemLoadI32
  | PMemLoadU32
  | PMemLoadI64
  | PMemStore8
  | PMemStore16
  | PMemStore32
  | PMemStore64
  | PMemCopy
  | PMemMove
  | PMemSet
  | PMemCmp
  | PMemInit
  | PI32Add
  | PI32Sub
  | PI32Mul
  | PI32DivS
  | PI32DivU
  | PI32RemS
  | PI32RemU
  | PI32And
  | PI32Or
  | PI32Xor
  | PI32Shl
  | PI32ShrU
  | PI32Sar
  | PFixedMul16
  | PFixedDiv16

(** Three-tier effect class mirroring [Uplc_ast.effect_class]. *)
type effect_class = Pure_total | Pure_may_fail | Impure_io_mem

val effect_of_primop : primop -> effect_class
val is_ffi_primop : primop -> bool
val is_uplcrane_v2_primop : primop -> bool

(** CPS terms - all control flow is explicit *)
type term =
  | TValue of value  (** A simple value *)
  | TVar of var  (** Variable reference *)
  | TLet of var * term * term  (** Let binding: let var = term1 in term2 *)
  | TLetCont of cont * var list * term * term
      (** Continuation binding: letcont k(vars) = term1 in term2 *)
  | TApp of term * term list  (** Function application *)
  | TContApp of cont * term list
      (** Continuation application - jump to continuation *)
  | TPrimApp of primop * term list * cont
      (** Primitive operation with explicit continuation *)
  | TIf of term * term * term  (** Conditional: if test then term1 else term2 *)
  | TSelect of term * string  (** Record field selection *)
  | TConstr of int * term list
      (** CIP-85 constructor: tag >= 0, strict fields *)
  | TCase of term * term list
      (** PV11 case: scrutinee plus branches *)
  | THalt of term  (** Terminate with a value (success) *)
  | TError of string  (** Error with message (failure) *)
  | TLocated of Cabol_common.Ast.loc * term
      (** Semantically transparent source location. External exhaustive
          matches must handle this additive constructor. *)

type program = {
  name : string;  (** Contract name *)
  params : var list;  (** Parameters (datum, redeemer, context) *)
  body : term;  (** Main body *)
  var_encodings : (var * value_encoding) list;
    (** Encoding for each variable: LINKAGE → PlutusData, WS → ChurchEncoded *)
}
(** Top-level CPS program *)

(** {1 Smart Constructors} *)

val mk_value : value -> term
val mk_var : var -> term
val mk_let : var -> term -> term -> term
val mk_app : term -> term list -> term
val mk_if : term -> term -> term -> term
val mk_halt : term -> term
val mk_error : string -> term

val located : Cabol_common.Ast.loc -> term -> term
(** Attach a source location without changing term semantics. *)

val nearest_loc : term -> Cabol_common.Ast.loc option
(** Return the closest enclosing location wrapper. For nested wrappers, this
    is the outermost wrapper. Raw terms return [None]. *)

val strip_locations : term -> term
(** Remove all location wrappers recursively. *)

val semantic_equal : term -> term -> bool
(** Recursive structural equality that ignores all location wrappers. *)

(* Fresh-name generation and analysis helpers used to live here
   (fresh_var, fresh_cont, is_value, free_vars, subst, etc.). All
   were dead — fresh names are produced by [Transform_utils.fresh_var]
   and the analysis helpers had no callers. Removed 2026-05-18. *)
