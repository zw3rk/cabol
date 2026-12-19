(** Cost-attribution trace over the reference evaluator (BE-009 family).

    Runs a UPLC program applied to Data arguments with the
    [Eval_reference] observer active and records, per innermost
    enclosing binding (scope):
    - CEK step counts by kind (var, lam, apply, force, delay, constant,
      builtin, error);
    - every saturated builtin call with its argument sizes;
    - for every list, pair and Data argument, an argument-identity
      record (see [arg_ident] below);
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
    This module only counts and measures. Identity records are purely
    observational: they add JSON fields and change no step count, no
    size, and no evaluation outcome. *)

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

(** Argument identity for list-reuse measurement.

    [oid] is an object-identity number: two arguments share it exactly
    when they are the same physical constant object in the reference
    evaluator (the collector interns constants by physical equality and
    holds every seen object alive for the whole run, so numbers are
    never recycled). Sharing is preserved through unwrapping builtins:
    [tailList] returns the physical tail cells of its input,
    [headList]/[fstPair]/[sndPair] return physical subvalues, so a
    second walk of the same list meets the same objects. Builders
    allocate: [mkCons] makes a fresh spine cell, and
    [unConstrData]/[listData]/[constrData] rebuild fresh wrapper cells
    around shared underlying [Data], so two separately built
    equal-valued lists (or two decodes of one [Data] value) carry
    distinct [oid]s.

    [hash] is the MD5 of the constant's canonical serialisation: equal
    values hash equally even when built separately, so "equal-valued
    but distinct objects" is [same hash, different oid]. It is a
    same-run label, not a security claim.

    [spine]/[tail] apply to list arguments only: [spine] numbers the
    argument's physical spine cells and [tail] the spine of its tail
    (which is exactly the object a [tailList] of this argument would
    return), so walk chains reconstruct without result reporting. *)
type arg_ident = {
  oid : int option;
  hash : string option;
  spine : (int * int option) option;
}

type builtin_call = {
  name : string;
  sizes : measure list;
  scope : string list;
      (** Enclosing bindings, innermost first; ["<top>"] when empty. *)
  ident : arg_ident list;
      (** One entry per argument, in order; all-[None] origins for
          non-constant arguments. *)
}

let rec string_of_ty : Uplc_ast.builtin_type -> string = function
  | Uplc_ast.TyInteger -> "int"
  | Uplc_ast.TyByteString -> "bs"
  | Uplc_ast.TyString -> "str"
  | Uplc_ast.TyUnit -> "unit"
  | Uplc_ast.TyBool -> "bool"
  | Uplc_ast.TyList t -> "list(" ^ string_of_ty t ^ ")"
  | Uplc_ast.TyPair (a, b) ->
      "pair(" ^ string_of_ty a ^ "," ^ string_of_ty b ^ ")"
  | Uplc_ast.TyData -> "data"

let add_hex (buf : Buffer.t) (bs : bytes) : unit =
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bs

let rec write_data (buf : Buffer.t) : Uplc_ast.data -> unit = function
  | Uplc_ast.Constr (tag, fields) ->
      Buffer.add_string buf ("C" ^ Z.to_string tag ^ "[");
      List.iter
        (fun d -> write_data buf d; Buffer.add_char buf ',')
        fields;
      Buffer.add_char buf ']'
  | Uplc_ast.Map pairs ->
      Buffer.add_string buf "M[";
      List.iter
        (fun (k, v) ->
          write_data buf k;
          Buffer.add_char buf '=';
          write_data buf v;
          Buffer.add_char buf ',')
        pairs;
      Buffer.add_char buf ']'
  | Uplc_ast.DataList ds ->
      Buffer.add_string buf "L[";
      List.iter
        (fun d -> write_data buf d; Buffer.add_char buf ',')
        ds;
      Buffer.add_char buf ']'
  | Uplc_ast.I z -> Buffer.add_string buf ("I" ^ Z.to_string z)
  | Uplc_ast.B bs ->
      Buffer.add_char buf 'B';
      add_hex buf bs

let rec write_const (buf : Buffer.t) : Uplc_ast.constant -> unit = function
  | Uplc_ast.Integer z -> Buffer.add_string buf ("i" ^ Z.to_string z)
  | Uplc_ast.ByteString bs ->
      Buffer.add_char buf 'b';
      add_hex buf bs
  | Uplc_ast.String s ->
      Buffer.add_string buf (Printf.sprintf "s%d:" (String.length s));
      Buffer.add_string buf s
  | Uplc_ast.Unit -> Buffer.add_char buf 'u'
  | Uplc_ast.Bool b -> Buffer.add_char buf (if b then 't' else 'f')
  | Uplc_ast.Data d ->
      Buffer.add_char buf 'd';
      write_data buf d
  | Uplc_ast.List (ty, xs) ->
      Buffer.add_string buf ("l" ^ string_of_ty ty ^ "[");
      List.iter
        (fun c -> write_const buf c; Buffer.add_char buf ',')
        xs;
      Buffer.add_char buf ']'
  | Uplc_ast.Pair (a, b, x, y) ->
      Buffer.add_string buf
        ("p" ^ string_of_ty a ^ "," ^ string_of_ty b ^ "(");
      write_const buf x;
      Buffer.add_char buf ',';
      write_const buf y;
      Buffer.add_char buf ')'

let hash_const (c : Uplc_ast.constant) : string =
  let buf = Buffer.create 64 in
  write_const buf c;
  Digest.to_hex (Digest.string (Buffer.contents buf))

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

(* PV11 unValueData uses node count, independent of the atom sizes.
   lookupCoin uses the sum of the two maximum search tree depths. *)
let rec data_nodes = function
  | Uplc_ast.I _ | Uplc_ast.B _ -> 1
  | Uplc_ast.DataList ds | Uplc_ast.Constr (_, ds) ->
      List.fold_left (fun n d -> n + data_nodes d) 1 ds
  | Uplc_ast.Map pairs ->
      List.fold_left (fun n (k, v) -> n + data_nodes k + data_nodes v) 1 pairs

let measure_of_value builtin : Eval_reference.value -> measure = function
  | Eval_reference.VConst (Uplc_ast.Data d) when builtin = Uplc_ast.UnValueData ->
      MSize (data_nodes d)
  | Eval_reference.VConst (Uplc_ast.Integer z) -> MInt (Z.to_string z)
  | Eval_reference.VConst (Uplc_ast.ByteString bs) -> MLen (Bytes.length bs)
  | Eval_reference.VConst (Uplc_ast.String s) -> MLen (String.length s)
  | Eval_reference.VConst (Uplc_ast.Data d) -> MSize (data_size d)
  | Eval_reference.VValue xs ->
      let inner = List.fold_left (fun n (_, vs) -> max n (List.length vs)) 0 xs in
      let depth n = Z.numbits (Z.of_int n) in
      MSize (depth (List.length xs) + depth inner)
  | Eval_reference.VConst _ -> MNull
  | Eval_reference.VClosure _ | Eval_reference.VDelay _ | Eval_reference.VBuiltin _
  | Eval_reference.VConstr _ | Eval_reference.VBlsG1 _ | Eval_reference.VBlsG2 _
  | Eval_reference.VBlsMl _ ->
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
  next_id : int ref;
  id_consts : (Uplc_ast.constant * int) list ref;
      (** Interned constants by physical equality; the list holds every
          seen object alive, so numbers are never recycled. *)
  id_spines : (Uplc_ast.constant list * int) list ref;
      (** Interned list-spine cell chains by physical equality. *)
}

(** Number the object [x], reusing the number of a physically equal
    object seen before. Linear scan with [(==)]: call counts per trace
    are in the low thousands, so this stays far below a millisecond
    per call and keeps the instrument exact. *)
let intern_phys (table : ('a * int) list ref) (next : int ref) (x : 'a) : int
    =
  match List.find_opt (fun (y, _) -> y == x) !table with
  | Some (_, id) -> id
  | None ->
      let id = !next in
      incr next;
      table := (x, id) :: !table;
      id

let no_ident : arg_ident = { oid = None; hash = None; spine = None }

let ident_of_value (col : collector) : Eval_reference.value -> arg_ident =
  function
  | Eval_reference.VConst (Uplc_ast.List (_, xs) as c) ->
      let oid = intern_phys col.id_consts col.next_id c in
      let spine = intern_phys col.id_spines col.next_id xs in
      let tail =
        match xs with
        | [] -> None
        | _ :: t -> Some (intern_phys col.id_spines col.next_id t)
      in
      { oid = Some oid; hash = Some (hash_const c); spine = Some (spine, tail) }
  | Eval_reference.VConst ((Uplc_ast.Pair _ | Uplc_ast.Data _) as c) ->
      {
        oid = Some (intern_phys col.id_consts col.next_id c);
        hash = Some (hash_const c);
        spine = None;
      }
  | _ -> no_ident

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
      next_id = ref 0;
      id_consts = ref [];
      id_spines = ref [];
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
              sizes = List.map (measure_of_value b) args;
              scope =
                (match col.stack with [] -> [ "<top>" ] | s -> s);
              ident = List.map (ident_of_value col) args;
            }
            :: col.calls);
    }
  in
  (col, obs)

let all_kinds =
  [
    "var";
    "lam";
    "apply";
    "force";
    "delay";
    "const";
    "builtin";
    "case";
    "constr";
    "error";
  ]

let run_program (program : Uplc_ast.program) (args : Uplc_ast.constant list) :
    trace =
  (match Foreign_ffi.target_rejection Backend_config.Cardano_uplc_v3 program.term with
  | Some msg -> invalid_arg msg
  | None -> ());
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

let yojson_of_ident (a : arg_ident) : Yojson.Safe.t =
  let opt_int = function None -> `Null | Some n -> `Int n in
  `Assoc
    [
      ("id", opt_int a.oid);
      ( "hash",
        (match a.hash with None -> `Null | Some h -> `String h) );
      ( "spine",
        (match a.spine with
        | None -> `Null
        | Some (s, tail) ->
            `Assoc [ ("id", `Int s); ("tail", opt_int tail) ]) );
    ]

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
                   ("ident", `List (List.map yojson_of_ident c.ident));
                 ])
             t.calls) );
      ("budget_used", `Int t.budget_used);
    ]
