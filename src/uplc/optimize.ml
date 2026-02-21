(** UPLC optimization passes *)

open Uplc_ast

(** Check if a lambda is an identity function *)
let is_identity_lambda = function
  | Lambda (Name (param, _), Var (Name (var, _))) when param = var -> true
  | _ -> false

(** Optimize away identity applications *)
let rec optimize_identity_applications = function
  | Apply (Lambda (Name (param, _), Var (Name (var, _))), arg) when param = var ->
      (* Identity application: (λx.x) arg → arg *)
      optimize_identity_applications arg
  | Apply (f, arg) ->
      Apply (optimize_identity_applications f, optimize_identity_applications arg)
  | Lambda (name, body) ->
      Lambda (name, optimize_identity_applications body)
  | term -> term

(** Beta reduction for UPLC *)
let rec beta_reduce = function
  | Apply (Lambda (name, body), arg) ->
      (* Substitute arg for name in body *)
      let rec subst n replacement = function
        | Var (Name (v, _)) when v = n -> replacement
        | Var _ as v -> v
        | Lambda (Name (v, idx), b) when v = n -> Lambda (Name (v, idx), b)  (* Shadowing *)
        | Lambda (n', b) -> Lambda (n', subst n replacement b)
        | Apply (f, a) -> Apply (subst n replacement f, subst n replacement a)
        | t -> t
      in
      let var_name = match name with 
        | Name (n, _) -> n 
        | DeBruijn _ -> failwith "Beta reduction not supported for De Bruijn indices"
      in
      beta_reduce (subst var_name arg body)
  | Apply (f, arg) ->
      Apply (beta_reduce f, beta_reduce arg)
  | Lambda (name, body) ->
      Lambda (name, beta_reduce body)
  | term -> term

(** Dead binding elimination: remove Apply(Lambda(x, body), arg) when x
    is unused in body. This is the UPLC equivalent of eliminating unused
    let bindings. Critical for removing the V3 preamble's unconditional
    unpacking of all ScriptContext fields — most contracts only use a few.

    Run to fixpoint since eliminating one binding may expose another. *)
let rec is_name_used name term =
  match term with
  | Var n -> n = name
  | Lambda (n, body) ->
      (* If n shadows name, x can't be used in body *)
      if n = name then false
      else is_name_used name body
  | Apply (f, x) -> is_name_used name f || is_name_used name x
  | Delay t -> is_name_used name t
  | Force t -> is_name_used name t
  | _ -> false  (* Constant, Error, Builtin — no variable references *)

(** Check if a term contains an Error node anywhere.
    Bindings whose arguments contain Error must be kept even when unused,
    because the argument evaluation serves as a validator that intentionally
    aborts on invalid inputs. Removing it would silently accept bad data.

    Bindings whose arguments do NOT contain Error (e.g., preamble
    destructuring of ScriptContext) are safe to eliminate when unused —
    they're deterministic data extractions with no intentional error paths. *)
let rec contains_error = function
  | Error -> true
  | Apply (f, x) -> contains_error f || contains_error x
  | Lambda (_, body) -> contains_error body
  | Force t -> contains_error t
  | Delay t -> contains_error t
  | Var _ | Constant _ | Builtin _ -> false

let rec eliminate_dead_bindings = function
  | Apply (Lambda (name, body), arg) ->
      let body' = eliminate_dead_bindings body in
      let arg' = eliminate_dead_bindings arg in
      if is_name_used name body' then
        Apply (Lambda (name, body'), arg')
      else if contains_error arg' then
        Apply (Lambda (name, body'), arg')  (* Keep: arg has intentional error paths *)
      else
        body'  (* x unused, arg has no error paths — safe to drop *)
  | Apply (f, x) ->
      Apply (eliminate_dead_bindings f, eliminate_dead_bindings x)
  | Lambda (name, body) ->
      Lambda (name, eliminate_dead_bindings body)
  | Delay t -> Delay (eliminate_dead_bindings t)
  | Force t -> Force (eliminate_dead_bindings t)
  | term -> term

(** Run dead binding elimination to fixpoint *)
let eliminate_dead_bindings_fixpoint term =
  let rec go term =
    let term' = eliminate_dead_bindings term in
    if term = term' then term else go term'
  in
  go term

(** Constant folding for arithmetic operations *)
let rec constant_fold = function
  | Apply (Apply (Builtin AddInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.add n1 n2))
  | Apply (Apply (Builtin SubtractInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.sub n1 n2))
  | Apply (Apply (Builtin MultiplyInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.mul n1 n2))
  | Apply (f, arg) ->
      Apply (constant_fold f, constant_fold arg)
  | Lambda (name, body) ->
      Lambda (name, constant_fold body)
  | term -> term

(** Apply optimizations based on level *)
let optimize_at_level level term =
  match level with
  | Cabol_common.Optimization_level.O0 ->
      term  (* No optimizations *)
  | Cabol_common.Optimization_level.O1 ->
      (* Basic: identity elimination + dead binding elimination *)
      term
      |> optimize_identity_applications
      |> eliminate_dead_bindings_fixpoint
  | Cabol_common.Optimization_level.O2 ->
      (* Aggressive: all passes with dead binding elimination *)
      term
      |> optimize_identity_applications
      |> eliminate_dead_bindings_fixpoint
      |> beta_reduce
      |> constant_fold
      |> eliminate_dead_bindings_fixpoint  (* Re-run after beta reduction *)

(** Legacy interface for compatibility *)
let optimize ?(eliminate_identity=true) term =
  if eliminate_identity then
    optimize_identity_applications term
  else
    term