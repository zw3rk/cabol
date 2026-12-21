(** LamAda abstract syntax. All spans are 0-based [Diagnostic.loc].
    Surface forms are S-expressions ([sx]); macro expansion operates on
    syntax carrying scope sets, and the checker resolves template-free
    references ([SDefRef]) at the macro-definition site. *)
type span = Cabol_backend.Diagnostic.loc

exception Refuse of string * span * string * string option
  * Cabol_backend.Diagnostic.related_span list

val refuse :
  ?help:string -> ?related:Cabol_backend.Diagnostic.related_span list ->
  string -> span -> string -> 'a

val language_id : string
val lovelace_max : Z.t
val node_counter : unit -> int

type sx_node =
  | SInt of Z.t
  | SBytes of bytes
  | SStr of string
  | SBool of bool
  | SIdent of string
  | SDefRef of string
  | SList of sx list

and sx = {
  sx_id : int;
  sx_node : sx_node;
  sx_span : span;
  sx_scopes : int list;
  sx_def_span : span option;
}

val mk : ?scopes:int list -> span -> sx_node -> sx
val ident : span -> string -> sx
val name_of : sx -> string option
val is_ident : sx -> string -> bool
val span_of : sx -> span
val list_of : sx -> sx list option

type ty =
  | TInt
  | TBool
  | TBytes
  | THash28_nom of string (* "pkh" | "policy-id" | "script-hash" *)
  | THash32
  | TAssetName
  | TPosix
  | TUnit
  | TOpaque
  | TLovelace
  | TBps
  | TList of ty
  | TOption of ty
  | TMap of ty * ty
  | TTuple of ty list
  | TRecord_ref of string
  | TVariant_ref of string
  | TBls_g1
  | TBls_g2
  | TBls_ml
  | TVar of (int * ty ref)

val ty_var : unit -> ty
val prune : ty -> ty
val string_of_ty : ty -> string
val is_int_like : ty -> bool
val is_bytes_like : ty -> bool

type field_info = { fi_name : string; fi_ty : ty; fi_span : span }
type record_info = {
  ri_name : string;
  ri_tag : int;
  ri_fields : field_info list;
  ri_span : span;
}
type arm_info = {
  ai_name : string;
  ai_tag : int;
  ai_fields : field_info list;
  ai_span : span;
}
type variant_info = {
  vi_name : string;
  vi_arms : arm_info list;
  vi_span : span;
}

type program = { prog_name : string; prog_span : span; prog_decls : sx list }

val program_of_sx : string -> sx list -> (program, string * span * string) result
