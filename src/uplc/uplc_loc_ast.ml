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

let rec from_uplc (term : Uplc_ast.term) : term =
  let open Uplc_ast in
  let desc = match term with
    | Var n -> Var n
    | Lambda (n, t) -> Lambda (n, from_uplc t)
    | Apply (f, a) -> Apply (from_uplc f, from_uplc a)
    | Constant c -> Constant c
    | Builtin b -> Builtin b
    | Error -> Error
    | Force t -> Force (from_uplc t)
    | Delay t -> Delay (from_uplc t)
  in
  with_loc desc

let rec to_uplc term =
  let open Uplc_ast in
  match Loc_wrapper.value_of term with
  | Var n -> Var n
  | Lambda (n, t) -> Lambda (n, to_uplc t)
  | Apply (f, a) -> Apply (to_uplc f, to_uplc a)
  | Constant c -> Constant c
  | Builtin b -> Builtin b
  | Error -> Error
  | Force t -> Force (to_uplc t)
  | Delay t -> Delay (to_uplc t)