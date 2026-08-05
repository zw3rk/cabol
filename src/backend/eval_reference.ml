(** In-tree UPLC reference evaluator — BE-009 MV (Phase F).

    Fragment only: unit/bool/int/bytes/string constants, named/de Bruijn
    lambdas + application, [Error]. Everything else is [Unsupported].
    Uncosted; step-bounded; not a conformance oracle. *)

open Cabol_uplc

(* -------------------------------------------------------------------------- *)
(* Values / report                                                            *)
(* -------------------------------------------------------------------------- *)

type env = {
  named : (string * Uplc_ast.unique * value) list;
  (** Most-recent binder first for de Bruijn indices. *)
  stack : value list;
}

and value =
  | VConst of Uplc_ast.constant
  | VClosure of env * Uplc_ast.name * Uplc_ast.term

type t =
  | Success of value
  | Failure of string
  | Unsupported of string

let empty_env : env = { named = []; stack = [] }

(** Hard wall against accidental non-termination (Y combinators, etc.). *)
let max_steps = 10_000

(* -------------------------------------------------------------------------- *)
(* Environment                                                                *)
(* -------------------------------------------------------------------------- *)

let extend (env : env) (name : Uplc_ast.name) (v : value) : env =
  match name with
  | Uplc_ast.Name (s, u) ->
      { named = (s, u, v) :: env.named; stack = v :: env.stack }
  | Uplc_ast.DeBruijn _ ->
      (* Binders carry a dummy de Bruijn index; value is always pushed. *)
      { env with stack = v :: env.stack }

let lookup (env : env) (name : Uplc_ast.name) : (value, string) result =
  match name with
  | Uplc_ast.Name (s, u) -> (
      match
        List.find_map
          (fun (s', u', v) -> if s = s' && u = u' then Some v else None)
          env.named
      with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf "unbound name %s#%d" s u))
  | Uplc_ast.DeBruijn i -> (
      match List.nth_opt env.stack i with
      | Some v -> Ok v
      | None ->
          Error (Printf.sprintf "unbound de Bruijn index %d" i))

(* -------------------------------------------------------------------------- *)
(* Eval                                                                       *)
(* -------------------------------------------------------------------------- *)

type step_err =
  | Step_fail of string
  | Step_unsup of string

let rec eval (steps : int) (env : env) (term : Uplc_ast.term) :
    (value, step_err) result =
  if steps <= 0 then Error (Step_fail "step budget exhausted")
  else
    let steps = steps - 1 in
    match term with
    | Uplc_ast.Constant c -> Ok (VConst c)
    | Uplc_ast.Lambda (n, body) -> Ok (VClosure (env, n, body))
    | Uplc_ast.Var n -> (
        match lookup env n with
        | Ok v -> Ok v
        | Error msg -> Error (Step_fail msg))
    | Uplc_ast.Apply (f, x) -> (
        match eval steps env f with
        | Error e -> Error e
        | Ok (VClosure (env', n, body)) -> (
            match eval steps env x with
            | Error e -> Error e
            | Ok xv -> eval steps (extend env' n xv) body)
        | Ok (VConst _) ->
            Error (Step_fail "applied non-function (constant)"))
    | Uplc_ast.Error -> Error (Step_fail "error term")
    | Uplc_ast.Delay _ ->
        Error (Step_unsup "Delay (not in BE-009 MV fragment)")
    | Uplc_ast.Force _ ->
        Error (Step_unsup "Force (not in BE-009 MV fragment)")
    | Uplc_ast.Builtin b ->
        Error
          (Step_unsup
             (Printf.sprintf "Builtin %s (not in BE-009 MV fragment)"
                (Uplc_ast.string_of_builtin b)))

let of_step = function
  | Ok v -> Success v
  | Error (Step_fail msg) -> Failure msg
  | Error (Step_unsup msg) -> Unsupported msg

let run (program : Uplc_ast.program) : t =
  of_step (eval max_steps empty_env program.term)

let run_applied (program : Uplc_ast.program) (args : Uplc_ast.constant list) :
    t =
  let term =
    List.fold_left
      (fun t c -> Uplc_ast.Apply (t, Uplc_ast.Constant c))
      program.term args
  in
  of_step (eval max_steps empty_env term)

let evaluate_artifacts (arts : Backend_artifacts.t) : t =
  run arts.uplc_program

let is_unit_success = function
  | Success (VConst Uplc_ast.Unit) -> true
  | _ -> false

let pp_value ppf = function
  | VConst Uplc_ast.Unit -> Format.fprintf ppf "unit"
  | VConst (Uplc_ast.Bool b) -> Format.fprintf ppf "%b" b
  | VConst (Uplc_ast.Integer z) -> Format.fprintf ppf "%s" (Z.to_string z)
  | VConst (Uplc_ast.String s) -> Format.fprintf ppf "%S" s
  | VConst (Uplc_ast.ByteString _) -> Format.fprintf ppf "<bytes>"
  | VConst _ -> Format.fprintf ppf "<const>"
  | VClosure _ -> Format.fprintf ppf "<closure>"

let pp_outcome ppf = function
  | Success v -> Format.fprintf ppf "Success(%a)" pp_value v
  | Failure msg -> Format.fprintf ppf "Failure(%S)" msg
  | Unsupported msg -> Format.fprintf ppf "Unsupported(%S)" msg

let string_of_outcome t = Format.asprintf "%a" pp_outcome t
