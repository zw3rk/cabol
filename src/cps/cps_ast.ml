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
  | VInteger of Z.t (* Arbitrary-precision integer literal *)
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
  (* UPLC String-value operations (H5 exposure). CABOL text data lowers to
     ByteString, so these are only reachable through their CALL surface;
     they exist so every UPLC builtin has a CABOL route and String-typed
     Data payloads can round-trip via decodeUtf8/encodeUtf8. *)
  | PAppendString    (* String -> String -> String *)
  | PEqualsString    (* String -> String -> Bool *)
  | PEncodeUtf8      (* String -> ByteString *)
  | PDecodeUtf8      (* ByteString -> String *)
  (* Data dispatch / sequencing / list primitives (H5 exposure). *)
  | PChooseData      (* in-tree: Data + 6 branch thunks (constr, map, list,
                        int, bytestring, string); the on-chain Plutus
                        chooseData is the scrutinee + 5 branches and
                        returns the selected branch value (the O3
                        choosedata pass rewrites to that form). *)
  | PChooseUnit      (* Unit -> a -> a *)
  | PMkNilPairData   (* Unit -> List (Pair Data Data) *)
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

let effect_of_primop = function
  | PFfiCall | PFfiAlloc | PFfiFree | PFfiRead | PFfiWrite | PFfiLoad32
  | PFfiStore32 | PFfiLoadI8 | PFfiStore8 | PFfiLoadU8 | PFfiLoad16
  | PFfiStore16 | PFfiLoad64 | PFfiStore64 ->
      Impure_io_mem
  | PMemLoadI8 | PMemLoadU8 | PMemLoadI16 | PMemLoadU16 | PMemLoadI32 | PMemLoadU32 | PMemLoadI64 | PMemStore8 | PMemStore16 | PMemStore32 | PMemStore64 | PMemCopy | PMemMove | PMemSet | PMemCmp | PMemInit ->
      Impure_io_mem
  | PI32DivS | PI32DivU | PI32RemS | PI32RemU -> Pure_may_fail
  | PFfiOpen | PFfiSym -> Pure_may_fail
  | PF32Add | PF32Sub | PF32Mul | PF32Div | PF32Lt | PF64Add | PF64Sub
  | PF64Mul | PF64Div | PF64Lt ->
      Pure_total
  | PDiv | PQuotient | PRemainder | PMod | PConsByteString
  | PIndexByteString | PIntegerToByteString | PTestBitByteString
  | PWriteBitByteString | PReplicateByte | PVerifyEd25519Signature
  | PVerifyEcdsaSecp256k1Signature | PVerifySchnorrSecp256k1Signature
  | PBls12_381_G1_uncompress | PBls12_381_G2_uncompress
  | PBls12_381_G1_hashToGroup | PBls12_381_G2_hashToGroup | PDecodeUtf8
  | PHeadList | PTailList | PUnConstrData | PUnMapData | PUnListData
  | PUnIData | PUnBData | PExpModInteger ->
      Pure_may_fail
  | _ -> Pure_total

let is_ffi_primop = function
  | PFfiOpen | PFfiSym | PFfiCall | PFfiAlloc | PFfiFree | PFfiRead
  | PFfiWrite | PFfiLoad32 | PFfiStore32 | PFfiLoadI8 | PFfiStore8
  | PFfiLoadU8 | PFfiLoad16 | PFfiStore16 | PFfiLoad64 | PFfiStore64
  | PF32Add | PF32Sub | PF32Mul | PF32Div | PF32Lt | PF64Add | PF64Sub
  | PF64Mul | PF64Div | PF64Lt ->
      true
  | PMemLoadI8 | PMemLoadU8 | PMemLoadI16 | PMemLoadU16 | PMemLoadI32
  | PMemLoadU32 | PMemLoadI64 | PMemStore8 | PMemStore16 | PMemStore32
  | PMemStore64 | PMemCopy | PMemMove | PMemSet | PMemCmp | PMemInit
  | PI32Add | PI32Sub | PI32Mul | PI32DivS | PI32DivU | PI32RemS
  | PI32RemU | PI32And | PI32Or | PI32Xor | PI32Shl | PI32ShrU | PI32Sar
  | PFixedMul16 | PFixedDiv16 ->
      true
  | _ -> false

let is_uplcrane_v2_primop = function
  | PMemLoadI8 | PMemLoadU8 | PMemLoadI16 | PMemLoadU16 | PMemLoadI32
  | PMemLoadU32 | PMemLoadI64 | PMemStore8 | PMemStore16 | PMemStore32
  | PMemStore64 | PMemCopy | PMemMove | PMemSet | PMemCmp | PMemInit
  | PI32Add | PI32Sub | PI32Mul | PI32DivS | PI32DivU | PI32RemS
  | PI32RemU | PI32And | PI32Or | PI32Xor | PI32Shl | PI32ShrU | PI32Sar
  | PFixedMul16 | PFixedDiv16 ->
      true
  | _ -> false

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
  | TSelect of term * string (* Record field selection *)
  | TConstr of int * term list (* CIP-85 constructor: tag >= 0, strict fields *)
  | TCase of term * term list (* PV11 case: scrutinee plus branches *)
  | THalt of term (* Terminate with a value *)
  | TError of string
  (* Error with message *)
  | TLocated of Cabol_common.Ast.loc * term
  (* Semantically transparent source location *)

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

(** Attach a source location without changing the term's semantics. *)
let located loc term = TLocated (loc, term)

(** The closest location wrapper around [term], if one exists. Nested
    wrappers select the outermost (nearest enclosing) location. *)
let nearest_loc = function TLocated (loc, _) -> Some loc | _ -> None

(** Remove every location wrapper in a term, including wrappers nested below
    other CPS constructors. *)
let rec strip_locations = function
  | TLocated (_, term) -> strip_locations term
  | TLet (x, value, body) ->
      TLet (x, strip_locations value, strip_locations body)
  | TLetCont (k, params, cont_body, body) ->
      TLetCont
        (k, params, strip_locations cont_body, strip_locations body)
  | TApp (fn, args) ->
      TApp (strip_locations fn, List.map strip_locations args)
  | TContApp (k, args) -> TContApp (k, List.map strip_locations args)
  | TPrimApp (op, args, k) ->
      TPrimApp (op, List.map strip_locations args, k)
  | TIf (condition, when_true, when_false) ->
      TIf
        ( strip_locations condition,
          strip_locations when_true,
          strip_locations when_false )
  | TSelect (term, field) -> TSelect (strip_locations term, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map strip_locations fields)
  | TCase (scrutinee, branches) ->
      TCase (strip_locations scrutinee, List.map strip_locations branches)
  | THalt term -> THalt (strip_locations term)
  | (TValue _ | TVar _ | TError _) as term -> term

(** Structural CPS equality with all source locations ignored recursively. *)
let semantic_equal left right = strip_locations left = strip_locations right

(* Historical note (2026-05-18 cleanup):
   This module used to also carry fresh-name generation (fresh_var,
   fresh_cont and their counters + name pools), as well as analysis
   helpers (is_value, free_vars, bound_vars_pattern, subst). All were
   dead — every fresh name in the CPS pipeline now flows through
   [Transform_utils.fresh_var], and the analysis helpers had no
   callers anywhere in the tree. Removing them collapsed cps_ast.ml
   to its actual responsibility: types + smart constructors. *)
