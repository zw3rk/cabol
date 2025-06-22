(** UPLC AST with location tracking *)

open Cabol_cps

(** UPLC term with location *)
type term = term_desc Loc_wrapper.with_loc
and term_desc =
  | Var of Uplc_ast.name
  | Lambda of Uplc_ast.name * term
  | Apply of term * term
  | Constant of Uplc_ast.constant
  | Builtin of Uplc_ast.default_fun
  | Error
  | Force of term
  | Delay of term

(** Convert from regular UPLC AST *)
val from_uplc : Uplc_ast.term -> term

(** Convert to regular UPLC AST *)
val to_uplc : term -> Uplc_ast.term

(** Create located term *)
val with_loc : ?loc:Cabol_common.Ast.loc -> term_desc -> term