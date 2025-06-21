(** CPS (Continuation-Passing Style) AST for CABOL
    
    This module defines a simplified AST suitable for compilation to UPLC.
    All control flow is made explicit through continuations. *)

(** {1 Types} *)

(** Variable names in CPS form *)
type var = string

(** Continuation identifiers *)
type cont = string

(** Primitive values *)
type value =
  | VInt of int                    (* Integer literal *)
  | VString of string              (* String literal *)
  | VBool of bool                  (* Boolean literal *)
  | VUnit                          (* Unit value *)
  | VBuiltin of string             (* Built-in function name *)

(** Primitive operations corresponding to CABOL operations *)
type primop =
  (* Arithmetic *)
  | PAdd | PSub | PMul | PDiv
  (* Comparison *)
  | PEq | PNeq | PLt | PLte | PGt | PGte
  (* String operations *)
  | PConcat | PLength
  (* Validation operations *)
  | PValidateSignature
  | PValidateTimeAfter
  | PValidateTimeBefore
  (* Assertion operations *)
  | PAssertOutputHasValue
  | PAssertOutputHasDatum
  | PAssertOutputMatches
  | PAssertMintedValue
  (* Script context access *)
  | PGetDatum
  | PGetRedeemer
  | PGetScriptContext
  | PGetSignatories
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
  (* Error *)
  | PError
  (* Debug/Trace *)
  | PTrace

(** CPS terms - all control flow is explicit *)
type term =
  | TValue of value
    (** A simple value *)
    
  | TVar of var
    (** Variable reference *)
    
  | TLet of var * term * term
    (** Let binding: let var = term1 in term2 *)
    
  | TLetCont of cont * var list * term * term
    (** Continuation binding: letcont k(vars) = term1 in term2 *)
    
  | TApp of term * term list
    (** Function application *)
    
  | TContApp of cont * term list
    (** Continuation application - jump to continuation *)
    
  | TPrimApp of primop * term list * cont
    (** Primitive operation with explicit continuation *)
    
  | TIf of term * term * term
    (** Conditional: if test then term1 else term2 *)
    
  | TRecord of (string * term) list
    (** Record construction *)
    
  | TSelect of term * string
    (** Record field selection *)
    
  | TCase of term * (pattern * term) list * term option
    (** Pattern matching with optional default *)
    
  | THalt of term
    (** Terminate with a value (success) *)
    
  | TError of string
    (** Error with message (failure) *)

and pattern =
  | PVar of var
    (** Variable pattern - binds the value *)
  | PValue of value
    (** Literal pattern - matches exact value *)
  | PRecord of (string * pattern) list
    (** Record pattern - matches record structure *)
  | PWildcard
    (** Wildcard pattern - matches anything *)

(** Top-level CPS program *)
type program = {
  name : string;           (** Contract name *)
  params : var list;       (** Parameters (datum, redeemer, context) *)
  body : term;             (** Main body *)
}

(** {1 Smart Constructors} *)

val mk_value : value -> term
val mk_var : var -> term
val mk_let : var -> term -> term -> term
val mk_app : term -> term list -> term
val mk_if : term -> term -> term -> term
val mk_halt : term -> term
val mk_error : string -> term

(** {1 Fresh Name Generation} *)

(** Generate a fresh variable name with given prefix *)
val fresh_var : string -> var

(** Generate a fresh continuation name with given prefix *)
val fresh_cont : string -> cont

(** Reset fresh name counters (useful for testing) *)
val reset_fresh_vars : unit -> unit
val reset_fresh_conts : unit -> unit

(** {1 Analysis Functions} *)

(** Check if a term is a value (doesn't need evaluation) *)
val is_value : term -> bool

(** Get free variables in a term *)
val free_vars : term -> var list

(** Get variables bound by a pattern *)
val bound_vars_pattern : pattern -> var list

(** {1 Transformation Functions} *)

(** Substitute a term for a variable [subst x s t] replaces x with s in t *)
val subst : var -> term -> term -> term