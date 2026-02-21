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
  | PVerifyEd25519Signature
  (* ByteString operations *)
  | PAppendByteString
  | PSliceByteString
  | PLengthOfByteString
  | PEqualsByteString
  | PLessThanByteString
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
  (* List construction *)
  | PMkNilData       (* Unit -> List Data *)
  | PMkCons          (* a -> List a -> List a *)
  (* Error *)
  | PError
  (* Debug/Trace *)
  | PTrace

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
  | TRecord of (string * term) list  (** Record construction *)
  | TSelect of term * string  (** Record field selection *)
  | TCase of term * (pattern * term) list * term option
      (** Pattern matching with optional default *)
  | THalt of term  (** Terminate with a value (success) *)
  | TError of string  (** Error with message (failure) *)

and pattern =
  | PVar of var  (** Variable pattern - binds the value *)
  | PValue of value  (** Literal pattern - matches exact value *)
  | PRecord of (string * pattern) list
      (** Record pattern - matches record structure *)
  | PWildcard  (** Wildcard pattern - matches anything *)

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

(** {1 Fresh Name Generation} *)

val fresh_var : string -> var
(** Generate a fresh variable name with given prefix *)

val fresh_cont : string -> cont
(** Generate a fresh continuation name with given prefix *)

val reset_fresh_vars : unit -> unit
(** Reset fresh name counters (useful for testing) *)

val reset_fresh_conts : unit -> unit

(** {1 Analysis Functions} *)

val is_value : term -> bool
(** Check if a term is a value (doesn't need evaluation) *)

val free_vars : term -> var list
(** Get free variables in a term *)

val bound_vars_pattern : pattern -> var list
(** Get variables bound by a pattern *)

(** {1 Transformation Functions} *)

val subst : var -> term -> term -> term
(** Substitute a term for a variable [subst x s t] replaces x with s in t *)
