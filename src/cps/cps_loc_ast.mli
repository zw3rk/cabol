(** CPS AST with location tracking *)

open Loc_wrapper

(** CPS terms with locations *)
type term = term_desc with_loc
and term_desc =
  | TValue of Cps_ast.value
  | TVar of Cps_ast.var
  | TLet of Cps_ast.var * term * term
  | TLetCont of Cps_ast.cont * Cps_ast.var list * term * term
  | TApp of term * term list
  | TContApp of Cps_ast.cont * term list
  | TPrimApp of Cps_ast.primop * term list * Cps_ast.cont
  | TIf of term * term * term
  | TRecord of (string * term) list
  | TSelect of term * string
  | TCase of term * (Cps_ast.pattern * term) list * term option
  | THalt of term
  | TError of string

(** Program with location tracking *)
type program = {
  name : string;
  params : Cps_ast.var list;
  body : term;
}

(** Convert from regular CPS AST *)
val from_cps : Cps_ast.term -> term

(** Convert to regular CPS AST *)
val to_cps : term -> Cps_ast.term

(** Add location to a term *)
val with_loc : ?loc:Cabol_common.Ast.loc -> term_desc -> term