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

(** Check if a name is used (free) in a UPLC term. *)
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

(** Substitution for UPLC terms: replace all free occurrences of variable
    name [n] with [replacement]. Handles shadowing in Lambda binders,
    and correctly recurses into Delay/Force nodes. *)
let rec uplc_subst n replacement = function
  | Var (Name (v, _)) when v = n -> replacement
  | Var _ as v -> v
  | Lambda (Name (v, idx), b) when v = n -> Lambda (Name (v, idx), b)  (* Shadowing *)
  | Lambda (n', b) -> Lambda (n', uplc_subst n replacement b)
  | Apply (f, a) -> Apply (uplc_subst n replacement f, uplc_subst n replacement a)
  | Delay t -> Delay (uplc_subst n replacement t)
  | Force t -> Force (uplc_subst n replacement t)
  | t -> t  (* Constant, Error, Builtin — no variables *)

(** Count name occurrences in a term (needed for safe beta reduction). *)
let rec count_name_uses name = function
  | Var n -> if n = name then 1 else 0
  | Lambda (n, body) -> if n = name then 0 else count_name_uses name body
  | Apply (f, x) -> count_name_uses name f + count_name_uses name x
  | Delay t -> count_name_uses name t
  | Force t -> count_name_uses name t
  | _ -> 0

(** Beta reduction for UPLC — single-pass, safe.
    Only inlines single-use bindings (to avoid code size blowup) and
    never drops error-containing arguments. Multi-use bindings and
    unused bindings with Error are left to eliminate_dead_bindings. *)
let rec beta_reduce = function
  | Apply (Lambda (name, body), arg) ->
      let body' = beta_reduce body in
      let arg' = beta_reduce arg in
      let uses = count_name_uses name body' in
      if uses = 1 then
        let var_name = match name with
          | Name (n, _) -> n
          | DeBruijn _ -> failwith "Beta reduction not supported for De Bruijn indices"
        in
        (* Single use — inline without size increase. Don't recurse into
           the result to avoid exponential blowup; the fixpoint loop in
           the optimizer will pick up further reductions. *)
        uplc_subst var_name arg' body'
      else
        (* 0 uses or 2+ uses — don't inline (let dead binding elimination
           handle 0 uses with its error check; keep multi-use as-is). *)
        Apply (Lambda (name, body'), arg')
  | Apply (f, arg) ->
      Apply (beta_reduce f, beta_reduce arg)
  | Lambda (name, body) ->
      Lambda (name, beta_reduce body)
  | Delay t -> Delay (beta_reduce t)
  | Force t -> Force (beta_reduce t)
  | term -> term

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

(** Force/Delay cancellation: Force(Delay(t)) → t.
    This pattern arises from TIf codegen which wraps branches in
    Delay for laziness then Forces the result. After inlining or
    simplification, the Force and Delay become adjacent and can
    be cancelled. *)
let rec eliminate_force_delay = function
  | Force (Delay t) -> eliminate_force_delay t
  | Apply (f, x) ->
      Apply (eliminate_force_delay f, eliminate_force_delay x)
  | Lambda (name, body) ->
      Lambda (name, eliminate_force_delay body)
  | Delay t -> Delay (eliminate_force_delay t)
  | Force t -> Force (eliminate_force_delay t)
  | term -> term

(** Run Force/Delay cancellation to fixpoint *)
let eliminate_force_delay_fixpoint term =
  let rec go term =
    let term' = eliminate_force_delay term in
    if term = term' then term else go term'
  in
  go term

(** Constant folding for arithmetic, comparison, and boolean operations.
    Evaluates compile-time-known expressions, enabling downstream dead
    code elimination when branches become statically determined. *)
let rec constant_fold = function
  (* Arithmetic *)
  | Apply (Apply (Builtin AddInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.add n1 n2))
  | Apply (Apply (Builtin SubtractInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.sub n1 n2))
  | Apply (Apply (Builtin MultiplyInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.mul n1 n2))
  | Apply (Apply (Builtin DivideInteger, Constant (Integer n1)), Constant (Integer n2))
    when not (Z.equal n2 Z.zero) ->
      Constant (Integer (Z.div n1 n2))
  (* Integer comparison *)
  | Apply (Apply (Builtin EqualsInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Bool (Z.equal n1 n2))
  | Apply (Apply (Builtin LessThanInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Bool (Z.lt n1 n2))
  | Apply (Apply (Builtin LessThanEqualsInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Bool (Z.leq n1 n2))
  (* ByteString operations *)
  | Apply (Apply (Builtin AppendByteString, Constant (ByteString b1)), Constant (ByteString b2)) ->
      Constant (ByteString (Bytes.cat b1 b2))
  | Apply (Apply (Builtin EqualsByteString, Constant (ByteString b1)), Constant (ByteString b2)) ->
      Constant (Bool (Bytes.equal b1 b2))
  (* String comparison *)
  | Apply (Apply (Builtin EqualsString, Constant (String s1)), Constant (String s2)) ->
      Constant (Bool (String.equal s1 s2))
  (* Data equality *)
  | Apply (Apply (Builtin EqualsData, Constant (Data d1)), Constant (Data d2)) ->
      Constant (Bool (d1 = d2))
  (* Boolean ifThenElse on constant condition:
     Force(Apply(Apply(Apply(Force(Builtin IfThenElse), Constant(Bool b)), then), else))
     → Force(then) when b = true, Force(else) when b = false *)
  | Force (Apply (Apply (Apply (Force (Builtin IfThenElse), Constant (Bool true)), then_branch), _else_branch)) ->
      constant_fold (Force then_branch)
  | Force (Apply (Apply (Apply (Force (Builtin IfThenElse), Constant (Bool false)), _then_branch), else_branch)) ->
      constant_fold (Force else_branch)
  (* Arithmetic identity strength reductions *)
  | Apply (Apply (Builtin AddInteger, Constant (Integer n)), x) when Z.equal n Z.zero ->
      constant_fold x
  | Apply (Apply (Builtin AddInteger, x), Constant (Integer n)) when Z.equal n Z.zero ->
      constant_fold x
  | Apply (Apply (Builtin MultiplyInteger, Constant (Integer n)), x) when Z.equal n Z.one ->
      constant_fold x
  | Apply (Apply (Builtin MultiplyInteger, x), Constant (Integer n)) when Z.equal n Z.one ->
      constant_fold x
  | Apply (Apply (Builtin SubtractInteger, x), Constant (Integer n)) when Z.equal n Z.zero ->
      constant_fold x
  | Apply (Apply (Builtin DivideInteger, x), Constant (Integer n)) when Z.equal n Z.one ->
      constant_fold x
  (* Recursive descent *)
  | Apply (f, arg) ->
      let f' = constant_fold f and arg' = constant_fold arg in
      (* Re-check after folding children — may enable new reductions *)
      let result = Apply (f', arg') in
      if result <> Apply (f, arg) then constant_fold result else result
  | Lambda (name, body) ->
      Lambda (name, constant_fold body)
  | Delay t -> Delay (constant_fold t)
  | Force t ->
      let t' = constant_fold t in
      let result = Force t' in
      if result <> Force t then constant_fold result else result
  | term -> term

(** Free variables in a UPLC term — needed for eta reduction safety check. *)
module NameSet = Set.Make(struct
  type t = name
  let compare a b = match (a, b) with
    | Name (s1, _), Name (s2, _) -> String.compare s1 s2
    | DeBruijn i1, DeBruijn i2 -> Int.compare i1 i2
    | Name _, DeBruijn _ -> -1
    | DeBruijn _, Name _ -> 1
end)

let rec free_vars_set = function
  | Var n -> NameSet.singleton n
  | Lambda (n, body) -> NameSet.remove n (free_vars_set body)
  | Apply (f, x) -> NameSet.union (free_vars_set f) (free_vars_set x)
  | Delay t -> free_vars_set t
  | Force t -> free_vars_set t
  | Constant _ | Error | Builtin _ -> NameSet.empty

(** Eta reduction: Lambda(x, Apply(f, Var x)) → f when x ∉ FV(f).
    Eliminates redundant wrapper lambdas left over from CPS codegen. *)
let rec eta_reduce = function
  | Lambda (x, Apply (f, Var x')) when x = x' && not (NameSet.mem x (free_vars_set f)) ->
      eta_reduce f
  | Apply (f, x) -> Apply (eta_reduce f, eta_reduce x)
  | Lambda (name, body) -> Lambda (name, eta_reduce body)
  | Delay t -> Delay (eta_reduce t)
  | Force t -> Force (eta_reduce t)
  | term -> term

(** Run eta reduction to fixpoint *)
let eta_reduce_fixpoint term =
  let rec go term =
    let term' = eta_reduce term in
    if term = term' then term else go term'
  in
  go term

(** Z combinator pattern: λf.(λx.f(λv.x x v))(λx.f(λv.x x v))
    Detect this structural pattern regardless of variable names. *)
let is_z_combinator = function
  | Lambda (f, Apply (
      Lambda (x1, Apply (Var f1, Lambda (v1, Apply (Apply (Var x1a, Var x1b), Var v1a)))),
      Lambda (x2, Apply (Var f2, Lambda (v2, Apply (Apply (Var x2a, Var x2b), Var v2a))))))
    when f = f1 && f = f2
      && x1 = x1a && x1 = x1b
      && v1 = v1a
      && x2 = x2a && x2 = x2b
      && v2 = v2a -> true
  | _ -> false

(** Count Z combinator occurrences in a UPLC term *)
let rec count_z_combinators = function
  | t when is_z_combinator t -> 1
  | Apply (f, x) -> count_z_combinators f + count_z_combinators x
  | Lambda (_, body) -> count_z_combinators body
  | Delay t -> count_z_combinators t
  | Force t -> count_z_combinators t
  | Var _ | Constant _ | Error | Builtin _ -> 0

(** Replace Z combinator occurrences with a variable reference *)
let rec replace_z_combinator z_name = function
  | t when is_z_combinator t -> Var z_name
  | Apply (f, x) -> Apply (replace_z_combinator z_name f, replace_z_combinator z_name x)
  | Lambda (n, body) -> Lambda (n, replace_z_combinator z_name body)
  | Delay t -> Delay (replace_z_combinator z_name t)
  | Force t -> Force (replace_z_combinator z_name t)
  | t -> t

(** Share the Z combinator: if used more than once, bind it once at
    the outermost scope and reference via variable. Saves ~160 bytes
    per additional usage (8 UPLC nodes). *)
let share_z_combinator term =
  let count = count_z_combinators term in
  if count <= 1 then term  (* No sharing needed *)
  else
    let z_name = Name ("Z", 0) in
    let z_def =
      let f = Name ("f", 0) and x = Name ("x", 0) and v = Name ("v", 0) in
      Lambda (f,
        Apply (
          Lambda (x, Apply (Var f, Lambda (v, Apply (Apply (Var x, Var x), Var v)))),
          Lambda (x, Apply (Var f, Lambda (v, Apply (Apply (Var x, Var x), Var v))))))
    in
    let body' = replace_z_combinator z_name term in
    Apply (Lambda (z_name, body'), z_def)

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
  | Cabol_common.Optimization_level.O3 ->
      (* Maximum: all O2 passes + force/delay, eta, Z sharing, CSE *)
      let rec fixpoint term =
        let term' =
          term
          |> optimize_identity_applications
          |> eliminate_force_delay_fixpoint
          |> eliminate_dead_bindings_fixpoint
          |> beta_reduce
          |> constant_fold
          |> eta_reduce_fixpoint
          |> eliminate_dead_bindings_fixpoint
        in
        if term = term' then term else fixpoint term'
      in
      term
      |> share_z_combinator   (* Share Z combinator before other passes *)
      |> fixpoint              (* Run standard passes to fixpoint *)
      |> Cse.apply_cse        (* CSE on the fully reduced term *)
      |> eliminate_dead_bindings_fixpoint  (* Clean up after CSE *)

(** Legacy interface for compatibility *)
let optimize ?(eliminate_identity=true) term =
  if eliminate_identity then
    optimize_identity_applications term
  else
    term