(** UPLC AST with location tracking *)

open Cabol_cps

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

let with_loc ?loc desc = Loc_wrapper.with_loc ?loc desc

let rec to_uplc (term : term) : Uplc_ast.term =
  match Loc_wrapper.value_of term with
  | Var n -> Uplc_ast.Var n
  | Lambda (n, t) -> Uplc_ast.Lambda (n, to_uplc t)
  | Apply (f, a) -> Uplc_ast.Apply (to_uplc f, to_uplc a)
  | Constant c -> Uplc_ast.Constant c
  | Builtin b -> Uplc_ast.Builtin b
  | Error -> Uplc_ast.Error
  | Force t -> Uplc_ast.Force (to_uplc t)
  | Delay t -> Uplc_ast.Delay (to_uplc t)