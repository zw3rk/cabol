(** UPLC code generation with location tracking *)

open Cabol_cps
open Uplc_loc_ast

(** Environment for code generation *)
module Env = struct
  type t = {
    vars : (string * int) list; (* Maps CPS variables to DeBruijn indices *)
  }

  let empty = { vars = [] }

  let bind_var var env =
    { vars = (var, 0) :: List.map (fun (v, idx) -> (v, idx + 1)) env.vars }

  let lookup_var var env =
    match List.assoc_opt var env.vars with
    | Some idx -> idx
    | None -> failwith (Printf.sprintf "Unbound variable: %s" var)
end

(** Convert CPS value to UPLC constant *)
let convert_value = function
  | Cps_ast.VInt n -> Uplc_ast.Integer (Z.of_int n)
  | Cps_ast.VString s -> Uplc_ast.String s
  | Cps_ast.VBool b -> Uplc_ast.Bool b
  | Cps_ast.VUnit -> Uplc_ast.Unit
  | Cps_ast.VBuiltin _ -> failwith "Builtin values not yet supported"

(** Convert primitive operation *)
let convert_primop = function
  | Cps_ast.PAdd -> Uplc_ast.AddInteger
  | Cps_ast.PSub -> Uplc_ast.SubtractInteger
  | Cps_ast.PMul -> Uplc_ast.MultiplyInteger
  | Cps_ast.PDiv -> Uplc_ast.DivideInteger
  | Cps_ast.PEq -> Uplc_ast.EqualsInteger
  | Cps_ast.PLt -> Uplc_ast.LessThanInteger
  | Cps_ast.PLte -> Uplc_ast.LessThanEqualsInteger
  | _ -> failwith "Primop not yet implemented"

(** Generate UPLC term from CPS term with locations *)
let rec generate_term env term =
  let loc = Loc_wrapper.loc_of term in
  let desc = match Loc_wrapper.value_of term with
    | Cps_loc_ast.TVar v ->
        let idx = Env.lookup_var v env in
        Var (DeBruijn idx)
    | Cps_loc_ast.TValue v ->
        Constant (convert_value v)
    | Cps_loc_ast.TLet (x, e1, e2) ->
        let e1_term = generate_term env e1 in
        let env' = Env.bind_var x env in
        let e2_term = generate_term env' e2 in
        (* let x = e1 in e2 becomes (λx. e2) e1 *)
        Apply (with_loc ?loc (Lambda (Name (x, 0), e2_term)), e1_term)
    | Cps_loc_ast.TApp (f, args) ->
        let f_term = generate_term env f in
        let result = List.fold_left (fun acc arg ->
          Apply (acc, generate_term env arg)
        ) (Loc_wrapper.value_of f_term) args in
        result
    | Cps_loc_ast.TIf (cond, then_t, else_t) ->
        let cond_term = generate_term env cond in
        let then_term = generate_term env then_t in
        let else_term = generate_term env else_t in
        Apply (
          with_loc ?loc (Apply (
            with_loc ?loc (Apply (
              with_loc ?loc (Builtin Uplc_ast.IfThenElse),
              cond_term)),
            with_loc ?loc (Delay then_term))),
          with_loc ?loc (Delay else_term))
    | Cps_loc_ast.TError msg ->
        Error
    | Cps_loc_ast.THalt e ->
        generate_term env e
    | _ -> failwith "Not yet implemented"
  in
  with_loc ?loc desc

(** Generate UPLC from CPS program *)
let generate prog =
  let env = Env.empty in
  (* Add parameter bindings *)
  let env_with_params = List.fold_left (fun env param ->
    Env.bind_var param env
  ) env (List.rev prog.Cps_loc_ast.params) in
  
  (* Generate body *)
  let body = generate_term env_with_params prog.Cps_loc_ast.body in
  
  (* Wrap in lambdas for parameters *)
  List.fold_left (fun acc param ->
    with_loc (Lambda (Name (param, 0), acc))
  ) body prog.Cps_loc_ast.params