(** Cost-attribution trace over the reference evaluator (BE-009 family).

    Runs a UPLC program applied to Data arguments with the
    [Eval_reference] observer active and records, per innermost
    enclosing binding (scope):
    - CEK step counts by kind (var, lam, apply, force, delay, constant,
      builtin, error);
    - every saturated builtin call with its argument sizes;
    - the first-seen enclosing binding stack per scope, so later
      stages can resolve each scope to a region (context decode,
      datum decode, ...) through its ancestors.

    Sizes follow the fixed evaluator's machine-size conventions (see
    [scripts/cost/costmodel.py], probed against pluc): integers count
    64-bit limbs (minimum 1), bytestrings 8-byte words (minimum 1),
    strings utf-8 bytes // 4, Data 4 + content per node. Non-constant
    arguments (closures, delays, partial builtins) carry no size; the
    builtins that accept them are constant-cost, so the costing side
    ignores those slots.

    Costing itself lives in Python ([scripts/cost/costmodel.py]), the
    single implementation driven by the pinned protocol parameters.
    This module only counts and measures. *)

open Cabol_uplc

(** Argument measurement: integers carry their value (some roles, such
    as the [integerToByteString] width or the [replicateByte] count, need
    the value, not just its limb count); bytestrings and strings carry
    their byte length; Data carries its machine size (see
    [scripts/cost/costmodel.py]); anything else carries nothing (only
    constant-cost builtins accept such arguments, and they ignore
    sizes). *)
type measure =
  | MInt of string
  | MLen of int
  | MSize of int
  | MNull

type builtin_call = {
  name : string;
  sizes : measure list;
  scope : string list;
      (** Enclosing bindings, innermost first; ["<top>"] when empty. *)
}

type trace = {
  outcome : string;
  steps : (string * int) list;
  steps_by_scope : (string * (string * int) list) list;
  scope_stacks : (string * string list) list;
      (** First-seen enclosing stack per scope, innermost first, sorted. *)
  calls : builtin_call list;
  budget_used : int;
}

let rec data_size : Uplc_ast.data -> int = function
  | Uplc_ast.I z ->
      let bits = Z.numbits (Z.abs z) in
      let limbs = (bits + 63) / 64 in
      4 + (if limbs > 1 then limbs else 1)
  | Uplc_ast.B bs ->
      let words = (Bytes.length bs + 7) / 8 in
      4 + (if words > 1 then words else 1)
  | Uplc_ast.DataList ds ->
      4 + List.fold_left (fun acc x -> acc + data_size x) 0 ds
  | Uplc_ast.Map pairs ->
      4
      + List.fold_left
            (fun acc (k, v) -> acc + data_size k + data_size v)
            0 pairs
  | Uplc_ast.Constr (_, fields) ->
      4 + List.fold_left (fun acc x -> acc + data_size x) 0 fields

let measure_of_value : Eval_reference.value -> measure = function
  | Eval_reference.VConst (Uplc_ast.Integer z) -> MInt (Z.to_string z)
  | Eval_reference.VConst (Uplc_ast.ByteString bs) -> MLen (Bytes.length bs)
  | Eval_reference.VConst (Uplc_ast.String s) -> MLen (String.length s)
  | Eval_reference.VConst (Uplc_ast.Data d) -> MSize (data_size d)
  | Eval_reference.VConst _ -> MNull
  | Eval_reference.VClosure _ | Eval_reference.VDelay _ | Eval_reference.VBuiltin _
    ->
      MNull

let outcome_string : Eval_reference.t -> string = function
  | Eval_reference.Success (Eval_reference.VConst Uplc_ast.Unit) -> "unit"
  | Eval_reference.Success _ -> "value"
  | Eval_reference.Failure msg -> "check:" ^ msg
  | Eval_reference.Unsupported msg -> "unsupported:" ^ msg

type collector = {
  steps : (string, int) Hashtbl.t;
  scoped : (string, (string, int) Hashtbl.t) Hashtbl.t;
  stacks : (string, string list) Hashtbl.t;
      (** First-seen enclosing stack per scope, innermost first. *)
  mutable calls : builtin_call list;
  mutable stack : string list;
  mutable used : int;
}

let bump tbl key =
  Hashtbl.replace tbl key
    (1 + (match Hashtbl.find_opt tbl key with None -> 0 | Some n -> n))

let make_collector () : collector * Eval_reference.observer =
  let col =
    {
      steps = Hashtbl.create 16;
      scoped = Hashtbl.create 64;
      stacks = Hashtbl.create 64;
      calls = [];
      stack = [];
      used = 0;
    }
  in
  let region () =
    match col.stack with [] -> "<top>" | name :: _ -> name
  in
  let obs : Eval_reference.observer =
    {
      on_step =
        (fun kind ->
          let name = Eval_reference.step_name kind in
          col.used <- col.used + 1;
          bump col.steps name;
          let scope_table =
            match Hashtbl.find_opt col.scoped (region ()) with
            | Some t -> t
            | None ->
                let t = Hashtbl.create 8 in
                Hashtbl.add col.scoped (region ()) t;
                t
          in
          bump scope_table name);
      on_push =
        (fun name ->
          let scope = match name with None -> "<anon>" | Some s -> s in
          col.stack <- scope :: col.stack;
          if not (Hashtbl.mem col.stacks scope) then
            Hashtbl.add col.stacks scope (List.map Fun.id col.stack));
      on_pop = (fun () -> col.stack <- List.tl col.stack);
      on_saturate =
        (fun b args ->
          col.calls <-
            {
              name = Uplc_ast.string_of_builtin b;
              sizes = List.map measure_of_value args;
              scope =
                (match col.stack with [] -> [ "<top>" ] | s -> s);
            }
            :: col.calls);
    }
  in
  (col, obs)

let all_kinds = [ "var"; "lam"; "apply"; "force"; "delay"; "const"; "builtin"; "error" ]

let run_program (program : Uplc_ast.program) (args : Uplc_ast.constant list) :
    trace =
  let col, obs = make_collector () in
  let budget = 100_000_000 in
  let outcome = Eval_reference.run_applied_observed obs ~budget program args in
  let steps =
    List.map
      (fun k ->
        (k, match Hashtbl.find_opt col.steps k with None -> 0 | Some n -> n))
      all_kinds
  in
  let steps_by_scope =
    Hashtbl.fold
      (fun scope tbl acc ->
        let kinds =
          List.map
            (fun k ->
              (k, match Hashtbl.find_opt tbl k with None -> 0 | Some n -> n))
            all_kinds
        in
        (scope, kinds) :: acc)
      col.scoped []
    |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  in
  let scope_stacks =
    Hashtbl.fold (fun scope stack acc -> (scope, stack) :: acc) col.stacks []
    |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  in
  {
    outcome = outcome_string outcome;
    steps;
    steps_by_scope;
    scope_stacks;
    calls = List.rev col.calls;
    budget_used = col.used;
  }

let yojson_of_size : measure -> Yojson.Safe.t = function
  | MNull -> `Null
  | MInt s -> `Assoc [ ("int", `String s) ]
  | MLen n -> `Assoc [ ("len", `Int n) ]
  | MSize n -> `Assoc [ ("size", `Int n) ]

let yojson_of_trace (t : trace) : Yojson.Safe.t =
  `Assoc
    [
      ("outcome", `String t.outcome);
      ( "steps",
        `Assoc (List.map (fun (k, n) -> (k, `Int n)) t.steps) );
      ( "steps_by_scope",
        `Assoc
          (List.map
             (fun (scope, kinds) ->
               (scope, `Assoc (List.map (fun (k, n) -> (k, `Int n)) kinds)))
             t.steps_by_scope) );
      ( "scope_stacks",
        `Assoc
          (List.map
             (fun (scope, stack) ->
               (scope, `List (List.map (fun s -> `String s) stack)))
             t.scope_stacks) );
      ( "builtins",
        `List
          (List.map
             (fun c ->
               `Assoc
                 [
                   ("name", `String c.name);
                   ("sizes", `List (List.map yojson_of_size c.sizes));
                   ("scope", `List (List.map (fun s -> `String s) c.scope));
                 ])
             t.calls) );
      ("budget_used", `Int t.budget_used);
    ]
