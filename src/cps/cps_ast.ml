(** CPS (Continuation-Passing Style) AST for CABOL

    This module defines a simplified AST suitable for compilation to UPLC. All
    control flow is made explicit through continuations. *)

type var = string
(** Variable names in CPS form *)

type cont = string
(** Continuation identifiers *)

(** How a value is encoded at runtime.
    - [ChurchEncoded]: nested Church-pair encoding (FstPair/SndPair on lambdas)
      — used for WORKING-STORAGE records constructed by the compiler.
    - [PlutusData]: Plutus Data encoding (UnConstrData/SndPair/HeadList/TailList)
      — used for LINKAGE SECTION parameters passed from the Plutus ledger. *)
type value_encoding = ChurchEncoded | PlutusData

(** Primitive values *)
type value =
  | VInt of int (* Integer literal *)
  | VString of string (* String literal *)
  | VByteString of bytes (* Raw byte string literal *)
  | VBool of bool (* Boolean literal *)
  | VUnit (* Unit value *)
  | VBuiltin of string (* Built-in function name *)

(** Primitive operations *)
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
  (* List operations *)
  | PListContains
  | PListLength
  | PListNth
  | PHeadList
  | PTailList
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
  (* List construction *)
  | PMkNilData       (* Unit -> List Data *)
  | PMkCons          (* a -> List a -> List a *)
  (* Error *)
  | PError
  (* Debug/Trace *)
  | PTrace

(** CPS terms *)
type term =
  | TValue of value (* A simple value *)
  | TVar of var (* Variable reference *)
  | TLet of var * term * term (* Let binding: let var = term1 in term2 *)
  | TLetCont of cont * var list * term * term
    (* Continuation binding: letcont k(vars) = term1 in term2 *)
  | TApp of term * term list (* Function application *)
  | TContApp of cont * term list (* Continuation application *)
  | TPrimApp of primop * term list * cont
    (* Primitive operation with continuation *)
  | TIf of term * term * term (* Conditional: if test then term1 else term2 *)
  | TRecord of (string * term) list (* Record construction *)
  | TSelect of term * string (* Record field selection *)
  | TCase of term * (pattern * term) list * term option
    (* Pattern matching with optional default *)
  | THalt of term (* Terminate with a value *)
  | TError of string
(* Error with message *)

and pattern =
  | PVar of var (* Variable pattern *)
  | PValue of value (* Literal pattern *)
  | PWildcard (* Wildcard pattern *)

type program = {
  name : string; (* Contract name *)
  params : var list; (* Parameters (datum, redeemer, context) *)
  body : term; (* Main body *)
  var_encodings : (var * value_encoding) list;
    (** Encoding for each variable: LINKAGE params → PlutusData,
        WORKING-STORAGE records → ChurchEncoded. Used by codegen
        to select the correct field-access pattern. *)
}
(** Top-level CPS program *)

(** Smart constructors *)
let mk_value v = TValue v

let mk_var x = TVar x
let mk_let x e1 e2 = TLet (x, e1, e2)
let mk_app f args = TApp (f, args)
let mk_if test t f = TIf (test, t, f)
let mk_halt v = THalt v
let mk_error msg = TError msg

(* Historical note (2026-05-18 cleanup):
   This module used to also carry fresh-name generation (fresh_var,
   fresh_cont and their counters + name pools), as well as analysis
   helpers (is_value, free_vars, bound_vars_pattern, subst). All were
   dead — every fresh name in the CPS pipeline now flows through
   [Transform_utils.fresh_var], and the analysis helpers had no
   callers anywhere in the tree. Removing them collapsed cps_ast.ml
   to its actual responsibility: types + smart constructors. *)
