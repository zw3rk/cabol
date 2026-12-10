module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir
module SC = Cabol_kernel.Script_context
module A = Cardalog_ast
module SS = Set.Make (String)

type handle = H_tx | H_raw_datum | H_raw_redeemer | H_own_ref
type rty = TV of tv ref | Ir of IR.ty | H of handle
and tv = Unb of int | Lnk of rty

let rec repr = function
  | TV { contents = Lnk t } -> repr t
  | t -> t

let counter = ref 0

let fresh_tv () =
  incr counter;
  TV (ref (Unb !counter))

type ctor = {
  c_name : string;
  c_type : string;
  c_ty : IR.ty;
  c_tag : int;
  c_fields : IR.ty list;
}

type amode = In | Out

type pred = {
  p_name : string;
  p_arity : int;
  p_clauses : (int * A.clause) list;
  p_params : rty array;
  mutable p_modes : amode array;
  mutable p_semidet : bool;
  mutable p_called : bool;
  mutable p_exclusive : int option;
}

type entry = {
  e_pred : pred;
  e_purpose : SC.purpose;
  e_tx : string option;
  e_redeemer : string option;
  e_own_ref : string option;
  e_raw_datum : string option;
  e_subject : (string * IR.ty) option;
  e_cid : int;
  e_clause : A.clause;
}

type analysis = {
  program : A.program;
  module_name : string;
  schema : (string * ctor) list;
  preds : pred list;
  entry : entry;
  entries : entry list;
  script_params : (string * IR.ty) list;
  clause_vars : (int, (string, rty) Hashtbl.t) Hashtbl.t;
  warnings : D.t list;
}

let resolve t =
  match repr t with
  | Ir ty -> ty
  | TV _ -> IR.TOpaqueData
  | H _ -> failwith "context handle has no data type"

let find_pred a name arity =
  List.find_opt (fun p -> p.p_name = name && p.p_arity = arity) a.preds

(* ------------------------------------------------------------------ *)
(* Diagnostics.                                                         *)
(* ------------------------------------------------------------------ *)

let errors : D.t list ref = ref []

let err ?help code (loc : D.loc) msg =
  errors :=
    D.error ~code ~message:msg ~primary:loc ?help ~origin:D.Typing
      ~language_id:"cardalog" ()
    :: !errors

let warn code (loc : D.loc) msg =
  D.warning ~code ~message:msg ~primary:loc ~origin:D.Typing
    ~language_id:"cardalog" ()

(* ------------------------------------------------------------------ *)
(* Types and unification.                                               *)
(* ------------------------------------------------------------------ *)

let compat a b =
  IR.equal_ty a b
  || (IR.is_bytes_like a && IR.is_bytes_like b)
  || (IR.is_int_like a && IR.is_int_like b)

let unify a b =
  match (repr a, repr b) with
  | TV r, t | t, TV r -> (
      match t with
      | TV r' when r == r' -> true
      | _ ->
          r := Lnk t;
          true)
  | Ir x, Ir y -> compat x y
  | H x, H y -> x = y
  | _ -> false

let describe_rty t =
  match repr t with
  | TV _ -> "an unconstrained value"
  | Ir ty -> (
      match ty with
      | IR.TInt -> "integer"
      | IR.TBool -> "boolean"
      | IR.TBytes -> "bytes"
      | IR.THash28 -> "a 28-byte hash"
      | IR.THash32 -> "a 32-byte hash"
      | IR.TAssetName -> "asset_name"
      | IR.TPosixTime -> "posix_time"
      | IR.TBlsG1 -> "a BLS12-381 G1 element"
      | IR.TBlsG2 -> "a BLS12-381 G2 element"
      | IR.TBlsMlResult -> "a BLS12-381 Miller-loop result"
      | IR.TRecord r -> r.name
      | IR.TVariant v -> v.name
      | IR.TOpaqueData -> "opaque data"
      | _ -> "a value")
  | H H_tx -> "the transaction handle"
  | H H_raw_datum -> "a raw datum"
  | H H_raw_redeemer -> "a raw redeemer"
  | H H_own_ref -> "the own output reference"

(* ------------------------------------------------------------------ *)
(* Typed byte constants.                                                *)
(* ------------------------------------------------------------------ *)

let bytes_constant fname hex =
  let ty, exact, max =
    match fname with
    | "pkh" | "policy_id" | "script_hash" -> (IR.THash28, Some 28, None)
    | "asset_name" -> (IR.TAssetName, None, Some 32)
    | "tx_id" -> (IR.THash32, Some 32, None)
    | _ -> (IR.TBytes, None, None)
  in
  let bytes =
    if hex = "" then Some Bytes.empty else Cabol_common.Hex.decode hex
  in
  match bytes with
  | None -> Error (Printf.sprintf "%s('%s'): not a hexadecimal byte string" fname hex)
  | Some b -> (
      match (exact, max) with
      | Some n, _ when Bytes.length b <> n ->
          Error
            (Printf.sprintf "%s/1 needs exactly %d bytes (%d hex digits), got %d bytes"
               fname n (2 * n) (Bytes.length b))
      | _, Some n when Bytes.length b > n ->
          Error (Printf.sprintf "%s/1 allows at most %d bytes, got %d" fname n (Bytes.length b))
      | _ -> Ok (ty, b))

let const_functors =
  [ "pkh"; "policy_id"; "script_hash"; "asset_name"; "tx_id"; "bytes" ]

(* ------------------------------------------------------------------ *)
(* Builtin vocabulary (use_module(cardano_plutus_v3)).                  *)
(* ------------------------------------------------------------------ *)

type barg = Cardalog_vocab.barg =
  | B_tx
  | B_in
  | B_out of IR.ty
  | B_either of IR.ty
  | B_ownref
  | B_raw
  | B_pattern
  | B_optdata

type builtin = Cardalog_vocab.builtin = {
  b_args : barg list;
  b_semidet : bool;
  b_generator : bool;
}

let builtin = Cardalog_vocab.builtin


(* ------------------------------------------------------------------ *)
(* Declarations.                                                        *)
(* ------------------------------------------------------------------ *)

type decls = {
  mutable module_name : string option;
  mutable exports : (string * int * D.loc) list;
  mutable imported : bool;
  mutable schema : (string * ctor) list;
  mutable types : (string * IR.ty) list;
  mutable params : (string * IR.ty) list;
  mutable modes : (string * int * amode list * string * D.loc) list;
}

let base_type = function
  | "integer" -> Some IR.TInt
  | "pkh" | "payment_key_hash" | "policy_id" | "script_hash" -> Some IR.THash28
  | "asset_name" -> Some IR.TAssetName
  | "posix_time" -> Some IR.TPosixTime
  | "bytes" -> Some IR.TBytes
  | "tx_id" | "datum_hash" -> Some IR.THash32
  | "data" -> Some IR.TOpaqueData
  | _ -> None

let type_of_name d name =
  match base_type name with
  | Some t -> Some t
  | None -> List.assoc_opt name d.types

(* Wave 3c-2: compositional field schemas over user Data.
   [option(T)] is Some Constr 0 [T] / None Constr 1 [] (matching the
   just/nothing wire shape); [list(T)] is a Plutus list of [T];
   [map(K,V)] is a Plutus map. Nesting is allowed. *)
let rec field_ty d (f : A.term) : IR.ty option =
  match f.A.t with
  | A.Atom tn -> (
      match type_of_name d tn with
      | Some t -> Some t
      | None ->
          err "CLOG-E2011" f.A.tloc
            (Printf.sprintf "unknown field type `%s` (declare it with :- data first)" tn);
          None)
  | A.Cmp ("option", [ e ]) -> (
      match field_ty d e with
      | Some t -> Some (IR.TOption { some_tag = 0; none_tag = 1; elem = t })
      | None -> None)
  | A.Cmp ("list", [ e ]) -> (
      match field_ty d e with
      | Some t -> Some (IR.TList t)
      | None -> None)
  | A.Cmp ("map", [ k; v ]) -> (
      match (field_ty d k, field_ty d v) with
      | Some kk, Some vv -> Some (IR.TMap { key = kk; value = vv })
      | _ -> None)
  | _ ->
      err "CLOG-E2011" f.A.tloc
        "a field type is a plain type name or option(T) / list(T) / map(K, V)";
      None

(* [:- data type/N = [ctor(T1, ..) -> constr(K), ...].] *)
let process_data d (dir : A.directive) =
  let loc = dir.A.dloc in
  let fail msg = err "CLOG-E2010" loc msg in
  match dir.A.dargs with
  | [ { A.t = A.Cmp ("=", [ { A.t = A.Cmp ("/", [ { A.t = A.Atom tname; _ }; { A.t = A.Int n; _ } ]); _ }; { A.t = A.List ctors; _ } ]); _ } ] ->
      if List.mem_assoc tname d.types || base_type tname <> None then
        fail (Printf.sprintf "type `%s` is already declared" tname)
      else
        let parse_ctor (c : A.term) =
          match c.A.t with
          | A.Cmp ("->", [ shape; { A.t = A.Cmp ("constr", [ { A.t = A.Int k; _ } ]); _ } ]) ->
              let name, fields =
                match shape.A.t with
                | A.Atom a -> (Some a, [])
                | A.Cmp (a, args) -> (Some a, args)
                | _ -> (None, [])
              in
              (match name with
              | None ->
                  fail "malformed constructor; expected `ctor(type, ...) -> constr(K)`";
                  None
              | Some name ->
                  let tys = List.map (field_ty d) fields
                  in
                  if List.exists (( = ) None) tys then None
                  else Some (name, Z.to_int k, List.map Option.get tys))
          | _ ->
              fail "malformed constructor; expected `ctor(type, ...) -> constr(K)`";
              None
        in
        let parsed = List.filter_map parse_ctor ctors in
        if List.length parsed <> List.length ctors then ()
        else (
          (match parsed with
          | [ (_, _, fields) ] when Z.of_int (List.length fields) <> n ->
              fail
                (Printf.sprintf
                   "type %s/%s has one constructor of arity %d; the declared \
                    arity must match"
                   tname (Z.to_string n) (List.length fields))
          | _ :: _ :: _ when not (Z.equal n Z.zero) ->
              fail
                (Printf.sprintf
                   "type %s with several constructors is declared %s/0"
                   tname tname)
          | _ -> ());
          let tags = List.map (fun (_, k, _) -> k) parsed in
          if List.length (List.sort_uniq compare tags) <> List.length tags then
            fail (Printf.sprintf "type `%s` repeats a constr tag" tname)
          else if parsed = [] then fail "a data type needs at least one constructor"
          else
            let fnames fields = List.mapi (fun i t -> (Printf.sprintf "f%d" i, t)) fields in
            let ty =
              match parsed with
              | [ (_, k, fields) ] ->
                  IR.TRecord
                    { name = tname; constr_tag = k; arity = IR.Exact_arity;
                      fields = fnames fields }
              | arms ->
                  IR.TVariant
                    {
                      name = tname;
                      arms =
                        List.map
                          (fun (a, k, fields) ->
                            { IR.arm_tag = k; arm_name = a; arm_fields = fnames fields })
                          arms;
                    }
            in
            d.types <- (tname, ty) :: d.types;
            List.iter
              (fun (cn, k, fields) ->
                if List.mem_assoc cn d.schema then
                  fail (Printf.sprintf "constructor `%s` is already declared" cn)
                else
                  d.schema <-
                    (cn, { c_name = cn; c_type = tname; c_ty = ty; c_tag = k; c_fields = fields })
                    :: d.schema)
              parsed)
  | _ ->
      fail
        "malformed data declaration; expected `:- data type/N = [ctor(type, \
         ...) -> constr(K), ...].`"

let process_directive d (dir : A.directive) =
  let loc = dir.A.dloc in
  match (dir.A.dname, dir.A.dargs) with
  | "module", [ { A.t = A.Atom n; _ }; { A.t = A.List exps; _ } ] ->
      if d.module_name <> None then err "CLOG-E2002" loc "duplicate :- module directive"
      else (
        d.module_name <- Some n;
        d.exports <-
          List.filter_map
            (fun (e : A.term) ->
              match e.A.t with
              | A.Cmp ("/", [ { A.t = A.Atom p; _ }; { A.t = A.Int a; _ } ]) ->
                  Some (p, Z.to_int a, e.A.tloc)
              | _ ->
                  err "CLOG-E2002" e.A.tloc "export list entries are `name/arity`";
                  None)
            exps)
  | "use_module", [ { A.t = A.Atom "cardano_plutus_v3"; _ } ] -> d.imported <- true
  | "use_module", [ m ] ->
      err "CLOG-E2003" loc
        (Printf.sprintf "unknown module `%s`; only cardano_plutus_v3 is available"
           (match m.A.t with A.Atom a | A.Cmp (a, _) -> a | _ -> "?"))
  | "data", _ -> process_data d dir
  | "param", [ { A.t = A.Atom n; _ }; t ] -> (
      match field_ty d t with
      | Some ty ->
          if List.mem_assoc n d.params then
            err "CLOG-E2012" loc (Printf.sprintf "parameter `%s` is declared twice" n)
          else d.params <- d.params @ [ (n, ty) ]
      | None -> ())
  | "mode", [ spec; { A.t = A.Atom det; _ } ] -> (
      match spec.A.t with
      | A.Cmp (p, args) ->
          let ms =
            List.map
              (fun (a : A.term) ->
                match a.A.t with
                | A.Atom "in" -> Some In
                | A.Atom "out" -> Some Out
                | _ ->
                    err "CLOG-E2013" a.A.tloc "a mode is `in` or `out`";
                    None)
              args
          in
          if List.exists (( = ) None) ms then ()
          else if not (List.mem det [ "det"; "semidet"; "multi"; "nondet" ]) then
            err "CLOG-E2013" loc "determinism is det, semidet, multi or nondet"
          else d.modes <- (p, List.length args, List.map Option.get ms, det, loc) :: d.modes
      | _ -> err "CLOG-E2013" loc "malformed :- mode declaration")
  | name, _ ->
      err "CLOG-E2001"
        ~help:"supported directives: module/2, use_module/1, mode/2, data/1, param/2"
        loc
        (Printf.sprintf "unsupported directive `:- %s`" name)

(* ------------------------------------------------------------------ *)
(* Terms: typing and binding.                                           *)
(* ------------------------------------------------------------------ *)

type cx = {
  d : decls;
  vars : (string, rty) Hashtbl.t;  (** Per-clause variable types. *)
  mutable sd : bool;  (** Current clause contains a semidet goal. *)
}

let var_ty cx v =
  match Hashtbl.find_opt cx.vars v with
  | Some t -> t
  | None ->
      let t = fresh_tv () in
      Hashtbl.add cx.vars v t;
      t

let is_anon v = v = "_"

let find_ctor cx name = List.assoc_opt name cx.d.schema

(* Unify a term's type with [expected], validating constructors. *)
let rec check_term cx (t : A.term) expected =
  let mismatch what =
    err "CLOG-E3001" t.A.tloc
      (Printf.sprintf "type mismatch: expected %s, found %s"
         (describe_rty expected) what)
  in
  match t.A.t with
  | A.Var v -> if not (is_anon v) then (
        if not (unify (var_ty cx v) expected) then
          mismatch (Printf.sprintf "variable %s of type %s" v (describe_rty (var_ty cx v))))
  | A.Int _ -> if not (unify expected (Ir IR.TInt)) then mismatch "an integer"
  | A.Str _ -> if not (unify expected (Ir IR.TBytes)) then mismatch "a byte string"
  | A.Atom b when (b = "true" || b = "false") && find_ctor cx b = None ->
      if not (unify expected (Ir IR.TBool)) then mismatch "a boolean"
  | A.List _ -> err "CLOG-E3002" t.A.tloc "list terms are not admitted here"
  | A.Atom a -> check_ctor cx t a [] expected
  | A.Cmp (f, [ { A.t = A.Atom hex; _ } ]) when List.mem f const_functors -> (
      match bytes_constant f hex with
      | Ok (ty, _) -> if not (unify expected (Ir ty)) then mismatch (f ^ " constant")
      | Error m -> err "CLOG-E3003" t.A.tloc m)
  | A.Cmp (f, args) -> check_ctor cx t f args expected

and check_ctor cx t name args expected =
  match find_ctor cx name with
  | None ->
      err "CLOG-E3004" t.A.tloc
        (Printf.sprintf "unknown functor %s/%d (declare it with :- data)" name
           (List.length args))
  | Some c ->
      if List.length args <> List.length c.c_fields then
        err "CLOG-E3005" t.A.tloc
          (Printf.sprintf "constructor %s takes %d argument(s), given %d" name
             (List.length c.c_fields) (List.length args))
      else (
        if not (unify expected (Ir c.c_ty)) then
          err "CLOG-E3001" t.A.tloc
            (Printf.sprintf "type mismatch: expected %s, found %s"
               (describe_rty expected) c.c_type);
        List.iter2 (fun a ft -> check_term cx a (Ir ft)) args c.c_fields)

(* Arithmetic expression: bound integer variables, literals, operators. *)
let arith_ops = [ "+"; "-"; "*"; "//"; "div"; "mod"; "rem" ]

let rec check_arith cx bound (t : A.term) =
  match t.A.t with
  | A.Int _ -> ()
  | A.Var v ->
      if is_anon v || not (SS.mem v bound) then
        err "CLOG-E3101" t.A.tloc
          (Printf.sprintf "variable %s is unbound in an arithmetic expression" v)
      else if not (unify (var_ty cx v) (Ir IR.TInt)) then
        err "CLOG-E3001" t.A.tloc
          (Printf.sprintf "variable %s is %s, not an integer" v
             (describe_rty (var_ty cx v)))
  | A.Cmp (op, [ a; b ]) when List.mem op arith_ops ->
      check_arith cx bound a;
      check_arith cx bound b
  | A.Cmp ("-", [ a ]) -> check_arith cx bound a
  | _ -> err "CLOG-E3006" t.A.tloc "not an arithmetic expression"

let term_bound bound (t : A.term) =
  List.for_all (fun v -> SS.mem v bound) (List.filter (fun v -> not (is_anon v)) (A.term_vars [] t))

let anon_in (t : A.term) =
  let rec go (t : A.term) =
    match t.A.t with
    | A.Var "_" -> true
    | A.Cmp (_, a) | A.List a -> List.exists go a
    | _ -> false
  in
  go t

let bind_term bound (t : A.term) =
  List.fold_left (fun s v -> if is_anon v then s else SS.add v s) bound (A.term_vars [] t)

(* A pattern is refutable when matching it can fail. *)
let rec refutable cx (t : A.term) =
  match t.A.t with
  | A.Var _ -> false
  | A.Int _ | A.Str _ -> true
  | A.Cmp (f, [ _ ]) when List.mem f const_functors -> true
  | A.Atom a | A.Cmp (a, _) -> (
      match find_ctor cx a with
      | None -> true
      | Some c -> (
          (match c.c_ty with IR.TVariant v -> List.length v.arms > 1 | _ -> false)
          ||
          match t.A.t with
          | A.Cmp (_, args) -> List.exists (refutable cx) args
          | _ -> false))
  | A.List _ -> true

(* ------------------------------------------------------------------ *)
(* Goals: forward mode analysis.                                        *)
(* ------------------------------------------------------------------ *)

type genv = {
  preds : (string * int, pred) Hashtbl.t;
  out_seen : (string * int, bool array) Hashtbl.t;
  params : (string * IR.ty) list;
}

let user_pred g name arity = Hashtbl.find_opt g.preds (name, arity)

(** The step predicate named by a [foldl_between/5] closure: an atom or a
    compound [step(Arg, ...)], with its leading closure arguments. *)
let foldl_closure (t : A.term) =
  match t.A.t with
  | A.Atom n -> Some (n, [])
  | A.Cmp (n, xs) -> Some (n, xs)
  | _ -> None

let rec walk_goals g cx bound (goals : A.goal list) : SS.t =
  List.fold_left (fun b goal -> walk_goal g cx b goal) bound goals

and require_bound cx bound (t : A.term) what =
  List.iter
    (fun v ->
      if is_anon v then
        err "CLOG-E3102" t.A.tloc (Printf.sprintf "an anonymous variable cannot supply %s" what)
      else if not (SS.mem v bound) then
        err "CLOG-E3102" t.A.tloc (Printf.sprintf "variable %s is unbound where %s is required" v what))
    (A.term_vars [] t);
  ignore cx

and walk_goal g cx bound (goal : A.goal) : SS.t =
  match goal.A.g with
  | A.True -> bound
  | A.Unify (a, b) ->
      let ta = fresh_tv () in
      check_term cx a ta;
      check_term cx b ta;
      let ba = term_bound bound a and bb = term_bound bound b in
      if ba && bb then (
        cx.sd <- true;
        bound)
      else if (not ba) && not bb then (
        err "CLOG-E3103" goal.A.gloc "both sides of = are unbound; one side must be bound";
        bound)
      else (
        (* One side binds, the other supplies the value (or destructures). *)
        let pat = if ba then b else a in
        if refutable cx pat then cx.sd <- true;
        bind_term bound (if ba then b else a))
  | A.Is (x, e) ->
      check_arith cx bound e;
      check_term cx x (Ir IR.TInt);
      if term_bound bound x then (cx.sd <- true; bound)
      else (
        (match x.A.t with
        | A.Var _ -> ()
        | _ -> err "CLOG-E3103" x.A.tloc "the left side of `is` must be a variable");
        bind_term bound x)
  | A.Compare (_, a, b) ->
      check_arith cx bound a;
      check_arith cx bound b;
      cx.sd <- true;
      bound
  | A.Not gs ->
      List.iter
        (fun v ->
          if not (SS.mem v bound) then
            err "CLOG-E3110"
              ~help:"bind the variable before the negation; `\\+` cannot introduce variables"
              goal.A.gloc
              (Printf.sprintf "unbound variable %s in a negated goal" (if is_anon v then "_" else v)))
        (let vars acc (g : A.goal) =
           match g.A.g with
           | A.Call (_, args) ->
               List.fold_left
                 (fun acc (t : A.term) ->
                   let rec go acc (t : A.term) =
                     match t.A.t with
                     | A.Var v -> if List.mem v acc then acc else acc @ [ v ]
                     | A.Cmp (_, a) | A.List a -> List.fold_left go acc a
                     | _ -> acc
                   in
                   go acc t)
                 acc args
           | _ -> A.goal_vars acc g
         in
         List.fold_left vars [] gs);
      ignore (walk_goals g cx bound gs);
      cx.sd <- true;
      bound
  | A.Or (a, b) ->
      (* Bindings made inside a disjunct do not escape it. *)
      ignore (walk_goals g cx bound a);
      ignore (walk_goals g cx bound b);
      cx.sd <- true;
      bound
  | A.Aggregate (kind, v, gs, r) ->
      (match gs with
      | { A.g = A.Call (gen, gargs); _ } :: _
        when (match builtin gen (List.length gargs) with
             | Some { b_generator = true; _ } -> true
             | _ -> false) ->
          ()
      | _ ->
          err "CLOG-E3120" goal.A.gloc
            "an aggregate goal must start with a ledger generator \
             (tx_output/3, tx_signer/3, tx_withdrawal/4, tx_input/4, \
             tx_ref_input/3, tx_mint/5, tx_cert/3, tx_proposal/3, \
             tx_vote/4, list_elem/3, map_entry/4, between/3)");
      (* The aggregate body is a local scope: its bindings do not escape. *)
      let sd0 = cx.sd in
      let inner = walk_goals g cx bound gs in
      cx.sd <- sd0;
      (match kind with
      | A.Sum_all ->
          check_term cx v (Ir IR.TInt);
          if not (term_bound inner v) then
            err "CLOG-E3121" v.A.tloc "the sum_all value variable is not bound by the aggregate goal"
      | A.Count_all ->
          (match v.A.t with
          | A.Var vn when (not (is_anon vn)) && SS.mem vn inner -> ()
          | A.Var "_" -> ()
          | _ ->
              err "CLOG-E3121" v.A.tloc
                "count_all's first argument must be a variable bound by the \
                 generator (the output index), so identical outputs stay distinct"));
      check_term cx r (Ir IR.TInt);
      if term_bound bound r then (cx.sd <- true; bound) else bind_term bound r
  | A.Call (name, args) -> (
      let arity = List.length args in
      match (user_pred g name arity, builtin name arity) with
      | Some p, _ -> walk_user_call g cx bound goal p args
      | None, Some b when cx.d.imported -> walk_builtin g cx bound goal name b args
      | None, Some _ ->
          err "CLOG-E2004" goal.A.gloc
            (Printf.sprintf "%s/%d needs `:- use_module(cardano_plutus_v3).`" name arity);
          bound
      | None, None -> (
          match (List.assoc_opt name g.params, args) with
          | Some ty, [ a ] ->
              check_term cx a (Ir ty);
              if term_bound bound a then (cx.sd <- true; bound) else bind_term bound a
          | _ ->
              if List.mem name [ "tx_output"; "tx_signer"; "tx_withdrawal"; "tx_input"; "tx_mint";
                                 "tx_cert"; "tx_proposal"; "tx_vote"; "list_elem"; "map_entry" ] then
                err "CLOG-E3122"
                  ~help:"the index argument keeps byte-identical outputs distinct"
                  goal.A.gloc
                  (Printf.sprintf
                     "%s/%d is not the ledger generator: use %s with an index \
                      argument so identical outputs are never deduplicated"
                     name arity
                     (match name with
                     | "tx_output" -> "tx_output(Tx, Idx, Out)"
                     | "tx_signer" -> "tx_signer(Tx, Idx, Key)"
                     | "tx_input" -> "tx_input(Tx, Idx, TxId, Index)"
                     | "tx_mint" -> "tx_mint(Tx, Idx, Policy, Token, Qty)"
                     | "tx_cert" -> "tx_cert(Tx, Idx, Cert)"
                     | "tx_proposal" -> "tx_proposal(Tx, Idx, Proposal)"
                     | "tx_vote" -> "tx_vote(Tx, Idx, Voter, Votes)"
                     | "list_elem" -> "list_elem(List, Idx, Elem)"
                     | "map_entry" -> "map_entry(Map, Idx, Key, Value)"
                     | _ -> "tx_withdrawal(Tx, Idx, Credential, Lovelace)"))
              else
                err "CLOG-E3004" goal.A.gloc
                  (Printf.sprintf "unknown predicate %s/%d" name arity);
              bound))

and walk_user_call g cx bound (goal : A.goal) p args =
  p.p_called <- true;
  let seen =
    match Hashtbl.find_opt g.out_seen (p.p_name, p.p_arity) with
    | Some a -> a
    | None ->
        let a = Array.make p.p_arity false in
        Hashtbl.add g.out_seen (p.p_name, p.p_arity) a;
        a
  in
  let any_unbound = ref false in
  List.iteri
    (fun i (a : A.term) ->
      check_term cx a p.p_params.(i);
      if not (term_bound bound a) then (
        seen.(i) <- true;
        any_unbound := true)
      else if anon_in a then
        err "CLOG-E3102" a.A.tloc "an anonymous variable cannot be passed as a bound argument")
    args;
  if not !any_unbound then cx.sd <- true;
  ignore goal;
  List.fold_left (fun b a -> bind_term b a) bound args

(** The option type bound by [tx_datum_by_hash/3] and [tx_redeemer_lookup/3]. *)
and opt_data_ty =
  IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData }

(** The statically known type of a variable, or [None] for handles and
    unregistered names. *)
and static_ty cx v =
  match Hashtbl.find_opt cx.vars v with
  | Some r -> ( try Some (resolve r) with Failure _ -> None)
  | None -> None

(** The statically known type of a term used as a map argument. *)
and map_arg_ty cx (t : A.term) =
  match t.A.t with
  | A.Var v when not (is_anon v) -> (
      match static_ty cx v with Some (IR.TMap _ as m) -> Some m | _ -> None)
  | _ -> None

(** The statically known type of a term used as a list argument. *)
and list_arg_ty cx (t : A.term) =
  match t.A.t with
  | A.Var v when not (is_anon v) -> (
      match static_ty cx v with
      | Some ((IR.TList _ as l)) -> Some l
      | Some IR.TOpaqueData -> Some IR.TOpaqueData
      | _ -> None)
  | _ -> None

(** Bind-or-test [t] against [ty]: a bound term is a test, an unbound one
    binds. Returns the extended bound set. *)
and bind_or_test cx bound_ref tested (t : A.term) (ty : rty) =
  check_term cx t ty;
  if term_bound !bound_ref t then (
    tested := true;
    !bound_ref)
  else (
    bound_ref := bind_term !bound_ref t;
    !bound_ref)

and walk_optdata cx bound_ref tested (t : A.term) =
  match t.A.t with
  | A.Cmp ("just", [ inner ]) ->
      check_term cx inner (Ir IR.TOpaqueData);
      if term_bound !bound_ref inner then tested := true
      else bound_ref := bind_term !bound_ref inner
  | A.Atom "nothing" -> tested := true
  | A.Var v when is_anon v -> ()
  | A.Var _ ->
      check_term cx t (Ir opt_data_ty);
      if term_bound !bound_ref t then tested := true
      else bound_ref := bind_term !bound_ref t
  | _ ->
      err "CLOG-E3004" t.A.tloc
        "an option position takes just(Pattern), nothing or a variable"

(** [map_keys/2]: the key list type follows the input map. *)
and walk_map_keys cx bound (goal : A.goal) args =
  match args with
  | [ m; ks ] ->
      require_bound cx bound m "an input argument";
      check_term cx m (fresh_tv ());
      (match map_arg_ty cx m with
      | Some (IR.TMap { key; _ }) ->
          let bound_ref = ref bound and tested = ref false in
          ignore (bind_or_test cx bound_ref tested ks (Ir (IR.TList key)));
          if !tested then cx.sd <- true;
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "map_keys/2 needs a statically known map value (a TMap)";
          bound)
  | _ -> bound

(** [map_entries/2]: the entry list carries the input map's key/value types. *)
and walk_map_entries cx bound (goal : A.goal) args =
  match args with
  | [ m; es ] ->
      require_bound cx bound m "an input argument";
      check_term cx m (fresh_tv ());
      (match map_arg_ty cx m with
      | Some (IR.TMap { key; value }) ->
          let bound_ref = ref bound and tested = ref false in
          ignore
            (bind_or_test cx bound_ref tested es
               (Ir (IR.TList (IR.TTuple [ key; value ]))));
          if !tested then cx.sd <- true;
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "map_entries/2 needs a statically known map value (a TMap)";
          bound)
  | _ -> bound

(** [list_elem/3]: the element type follows the input list. *)
and walk_list_elem cx bound (goal : A.goal) args =
  match args with
  | [ lst; idx; elem ] ->
      require_bound cx bound lst "an input argument";
      check_term cx lst (fresh_tv ());
      check_term cx idx (Ir IR.TInt);
      let bound_ref = ref bound in
      if term_bound !bound_ref idx then cx.sd <- true
      else bound_ref := bind_term !bound_ref idx;
      (match list_arg_ty cx lst with
      | Some (IR.TList t) | Some ((IR.TOpaqueData as t)) ->
          let tested = ref false in
          ignore (bind_or_test cx bound_ref tested elem (Ir t));
          if !tested then cx.sd <- true;
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "list_elem/3 needs a list value (a TList or opaque Data list); \
             for maps use map_entry/4";
          !bound_ref)
  | _ -> bound

(** [map_entry/4]: the key/value types follow the input map. *)
and walk_map_entry cx bound (goal : A.goal) args =
  match args with
  | [ mp; idx; k; v ] ->
      require_bound cx bound mp "an input argument";
      check_term cx mp (fresh_tv ());
      check_term cx idx (Ir IR.TInt);
      let bound_ref = ref bound in
      if term_bound !bound_ref idx then cx.sd <- true
      else bound_ref := bind_term !bound_ref idx;
      (match map_arg_ty cx mp with
      | Some (IR.TMap { key; value }) ->
          let tested = ref false in
          ignore (bind_or_test cx bound_ref tested k (Ir key));
          ignore (bind_or_test cx bound_ref tested v (Ir value));
          if !tested then cx.sd <- true;
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "map_entry/4 needs a statically known map value (a TMap); for \
             lists use list_elem/3";
          !bound_ref)
  | _ -> bound

(** [map_lookup/3]: the value type follows the input map, so a nested
    map stays statically known. *)
and walk_map_lookup cx bound (_goal : A.goal) args =
  match args with
  | [ m; k; v ] ->
      require_bound cx bound m "an input argument";
      check_term cx m (fresh_tv ());
      require_bound cx bound k "an input argument";
      check_term cx k (fresh_tv ());
      let vty =
        match map_arg_ty cx m with
        | Some (IR.TMap { value; _ }) -> Ir value
        | _ -> fresh_tv ()
      in
      let bound_ref = ref bound and tested = ref false in
      ignore (bind_or_test cx bound_ref tested v vty);
      if !tested then cx.sd <- true;
      !bound_ref
  | _ -> bound

(** [foldl_between(Step, Lo, Hi, V0, V)]: the accumulating, statically
    bounded fold of the Wave 3f bytes/hash vocabulary. It is [foldl/4]
    (SWI-Prolog [library(apply)]) over the integers [Lo..Hi] of
    [between/3]: [V] is [V0] threaded through [Step(Extra..., I, Acc0,
    Acc1)] for [I = Lo, Lo+1, ..., Hi]. [Step] is a closure naming a user
    predicate of arity [length(Extra) + 3]; the predicate must be a det
    function (one output, the last argument), so the fold lowers to one
    [EForRange] whose body calls the step function. The static backend
    cap [max_for_range_bound] fails closed on a wider dynamic range. *)
and walk_foldl_between g cx bound (goal : A.goal) args =
  match args with
  | [ clo; lo; hi; v0; v ] -> (
      let loc = goal.A.gloc in
      match foldl_closure clo with
      | None ->
          err "CLOG-E3004" clo.A.tloc
            "foldl_between/5's first argument must name a step predicate: an \
             atom or a compound `step(Arg, ...)`";
          bound
      | Some (name, extra) -> (
          let arity = List.length extra + 3 in
          match user_pred g name arity with
          | None ->
              err "CLOG-E3004" clo.A.tloc
                (Printf.sprintf
                   "foldl_between/5: no step predicate %s/%d (the closure's \
                    arguments, then the index, the incoming accumulator and \
                    the new accumulator)"
                   name arity);
              bound
          | Some p ->
              check_arith cx bound lo;
              check_arith cx bound hi;
              require_bound cx bound v0 "the initial accumulator";
              List.iter (fun a -> require_bound cx bound a "a closure argument") extra;
              (* The index is a fresh, bound-on-entry variable of the step. *)
              let ix = Printf.sprintf "$ix%d_%d" loc.D.line_start loc.D.col_start in
              let ixt = A.mk_term loc (A.Var ix) in
              check_term cx ixt (Ir IR.TInt);
              let step_args = extra @ [ ixt; v0; v ] in
              let b = walk_user_call g cx (SS.add ix bound) goal p step_args in
              (* The accumulator keeps one type across iterations. *)
              if not (unify p.p_params.(arity - 2) p.p_params.(arity - 1)) then
                err "CLOG-E3001" goal.A.gloc
                  (Printf.sprintf
                     "foldl_between/5: the accumulator of %s/%d changes type \
                      between its input and output arguments" name arity);
              SS.remove ix b))
  | _ -> bound

(** [foldl_list(Step, List, V0, V)]: [foldl/4] over a list value, with the
    zero-based element index threaded to the step, as [list_elem/3] does:
    [Step(Extra..., I, Elem, Acc0, Acc1)] is called for each element in
    order. [List] is a bound list value (a [TList] or opaque Data list);
    the fold is structural (one [EFold] whose step is emitted once). *)
and walk_foldl_list g cx bound (goal : A.goal) args =
  match args with
  | [ clo; lst; v0; v ] -> (
      let loc = goal.A.gloc in
      match foldl_closure clo with
      | None ->
          err "CLOG-E3004" clo.A.tloc
            "foldl_list/4's first argument must name a step predicate: an \
             atom or a compound `step(Arg, ...)`";
          bound
      | Some (name, extra) -> (
          let arity = List.length extra + 4 in
          match user_pred g name arity with
          | None ->
              err "CLOG-E3004" clo.A.tloc
                (Printf.sprintf
                   "foldl_list/4: no step predicate %s/%d (the closure's \
                    arguments, then the index, the element, the incoming \
                    accumulator and the new accumulator)"
                   name arity);
              bound
          | Some p ->
              require_bound cx bound lst "the list";
              check_term cx lst (fresh_tv ());
              require_bound cx bound v0 "the initial accumulator";
              List.iter (fun a -> require_bound cx bound a "a closure argument") extra;
              let suffix = Printf.sprintf "%d_%d" loc.D.line_start loc.D.col_start in
              let ix = "$ix" ^ suffix and el = "$el" ^ suffix in
              let ixt = A.mk_term loc (A.Var ix) and elt = A.mk_term loc (A.Var el) in
              check_term cx ixt (Ir IR.TInt);
              (match list_arg_ty cx lst with
              | Some (IR.TList t) | Some (IR.TOpaqueData as t) -> check_term cx elt (Ir t)
              | _ ->
                  err "CLOG-E3002" loc
                    "foldl_list/4 needs a list value (a TList or opaque Data list)");
              let step_args = extra @ [ ixt; elt; v0; v ] in
              let b =
                walk_user_call g cx (SS.add ix (SS.add el bound)) goal p step_args
              in
              if not (unify p.p_params.(arity - 2) p.p_params.(arity - 1)) then
                err "CLOG-E3001" loc
                  (Printf.sprintf
                     "foldl_list/4: the accumulator of %s/%d changes type \
                      between its input and output arguments" name arity);
              SS.remove ix (SS.remove el b)))
  | _ -> bound

and walk_builtin _g cx bound (goal : A.goal) name b args =
  match name with
  | "map_keys" -> walk_map_keys cx bound goal args
  | "map_entries" -> walk_map_entries cx bound goal args
  | "list_elem" -> walk_list_elem cx bound goal args
  | "map_entry" -> walk_map_entry cx bound goal args
  | "map_lookup" -> walk_map_lookup cx bound goal args
  | "foldl_between" -> walk_foldl_between _g cx bound goal args
  | "foldl_list" -> walk_foldl_list _g cx bound goal args
  | _ ->
  let bound = ref bound in
  let tested = ref b.b_semidet in
  List.iter2
    (fun spec (a : A.term) ->
      match spec with
      | B_tx ->
          (match a.A.t with
          | A.Var v when (not (is_anon v)) && SS.mem v !bound ->
              if not (unify (var_ty cx v) (H H_tx)) then
                err "CLOG-E3001" a.A.tloc (Printf.sprintf "%s is not the transaction handle" v)
          | _ -> err "CLOG-E3102" a.A.tloc "the first argument must be the bound Tx variable")
      | B_in -> require_bound cx !bound a "an input argument"; check_term cx a (fresh_tv ())
      | B_optdata -> walk_optdata cx bound tested a
      | B_ownref ->
          (match a.A.t with
          | A.Var v when (not (is_anon v)) && SS.mem v !bound ->
              if not (unify (var_ty cx v) (H H_own_ref)) then
                err "CLOG-E3001" a.A.tloc (Printf.sprintf "%s is not the own output reference" v)
          | _ -> err "CLOG-E3102" a.A.tloc "expected the bound own-reference variable")
      | B_raw ->
          (match a.A.t with
          | A.Var v when (not (is_anon v)) && SS.mem v !bound -> ()
          | _ -> err "CLOG-E3102" a.A.tloc "expected a bound raw datum / redeemer variable")
      | B_out ty ->
          check_term cx a (Ir ty);
          if term_bound !bound a then tested := true else bound := bind_term !bound a
      | B_either ty ->
          check_term cx a (Ir ty);
          if term_bound !bound a then tested := true else bound := bind_term !bound a
      | B_pattern ->
          check_term cx a (fresh_tv ());
          if term_bound !bound a then tested := true else bound := bind_term !bound a)
    b.b_args args;
  if !tested then cx.sd <- true;
  ignore (name, goal);
  !bound

(* ------------------------------------------------------------------ *)
(* Call graph + Tarjan SCC.                                             *)
(* ------------------------------------------------------------------ *)

let rec goal_calls ~neg (g : A.goal) acc =
  match g.A.g with
  | A.Call (n, args) -> (
      let acc = (n, List.length args, neg, g.A.gloc) :: acc in
      match (n, args) with
      | "foldl_between", [ clo; _; _; _; _ ] -> (
          (* The closure names a user step predicate: a call-graph edge. *)
          match foldl_closure clo with
          | Some (m, extra) -> (m, List.length extra + 3, neg, g.A.gloc) :: acc
          | None -> acc)
      | "foldl_list", [ clo; _; _; _ ] -> (
          match foldl_closure clo with
          | Some (m, extra) -> (m, List.length extra + 4, neg, g.A.gloc) :: acc
          | None -> acc)
      | _ -> acc)
  | A.Not gs -> List.fold_left (fun a x -> goal_calls ~neg:true x a) acc gs
  | A.Or (a, b) ->
      List.fold_left (fun acc x -> goal_calls ~neg x acc) (List.fold_left (fun acc x -> goal_calls ~neg x acc) acc a) b
  | A.Aggregate (_, _, gs, _) -> List.fold_left (fun a x -> goal_calls ~neg x a) acc gs
  | _ -> acc

let tarjan nodes edges =
  (* nodes: key list; edges: key -> (key * bool) list. Returns SCCs. *)
  let index = Hashtbl.create 16 and low = Hashtbl.create 16 in
  let on = Hashtbl.create 16 in
  let stack = ref [] and counter = ref 0 and out = ref [] in
  let rec strong v =
    Hashtbl.replace index v !counter;
    Hashtbl.replace low v !counter;
    incr counter;
    stack := v :: !stack;
    Hashtbl.replace on v true;
    List.iter
      (fun (w, _) ->
        if not (Hashtbl.mem index w) then (
          strong w;
          Hashtbl.replace low v (min (Hashtbl.find low v) (Hashtbl.find low w)))
        else if Hashtbl.find_opt on w = Some true then
          Hashtbl.replace low v (min (Hashtbl.find low v) (Hashtbl.find index w)))
      (edges v);
    if Hashtbl.find low v = Hashtbl.find index v then (
      let rec pop acc =
        match !stack with
        | w :: rest ->
            stack := rest;
            Hashtbl.replace on w false;
            if w = v then w :: acc else pop (w :: acc)
        | [] -> acc
      in
      out := pop [] :: !out)
  in
  List.iter (fun v -> if not (Hashtbl.mem index v) then strong v) nodes;
  !out

(* ------------------------------------------------------------------ *)
(* Entry clause.                                                        *)
(* ------------------------------------------------------------------ *)

let entry_info cx cid (p : pred) (c : A.clause) =
  let loc = c.A.cloc in
  let none = { e_pred = p; e_purpose = SC.Spending; e_tx = None; e_redeemer = None;
               e_own_ref = None; e_raw_datum = None; e_subject = None;
               e_cid = cid; e_clause = c } in
  match c.A.head.A.t with
  | A.Cmp (_, [ { A.t = A.Cmp ("script_context", [ tx; red; info ]); _ } ]) -> (
      let var_of what (t : A.term) =
        match t.A.t with
        | A.Var "_" -> None
        | A.Var v -> Some v
        | _ ->
            err "CLOG-E3010" t.A.tloc (what ^ " must be a variable or `_`");
            None
      in
      let e_tx = var_of "the Tx position" tx in
      let e_redeemer = var_of "the redeemer position" red in
      Option.iter (fun v -> ignore (unify (var_ty cx v) (H H_tx))) e_tx;
      Option.iter (fun v -> ignore (unify (var_ty cx v) (H H_raw_redeemer))) e_redeemer;
      let base = { none with e_tx; e_redeemer } in
      let subject (t : A.term) ty =
        match t.A.t with
        | A.Var "_" -> None
        | A.Var v ->
            ignore (unify (var_ty cx v) (Ir ty));
            Some (v, ty)
        | _ ->
            err "CLOG-E3010" t.A.tloc "the payload position must be a variable or `_`";
            None
      in
      let hidden (t : A.term) what =
        match t.A.t with
        | A.Var "_" -> ()
        | _ ->
            err "CLOG-E3011" t.A.tloc
              (what ^ " is not exposed by the backend; write `_` for this position")
      in
      match info.A.t with
      | A.Cmp ("minting_script", [ s ]) ->
          { base with e_purpose = SC.Minting; e_subject = subject s IR.THash28 }
      | A.Cmp ("rewarding_script", [ s ]) ->
          { base with e_purpose = SC.Rewarding; e_subject = subject s IR.TOpaqueData }
      | A.Cmp ("voting_script", [ s ]) ->
          { base with e_purpose = SC.Voting; e_subject = subject s IR.TOpaqueData }
      | A.Cmp ("certifying_script", [ i; cert ]) ->
          hidden cert "the certificate payload";
          { base with e_purpose = SC.Certifying; e_subject = subject i IR.TInt }
      | A.Cmp ("proposing_script", [ i; prop ]) ->
          hidden prop "the proposal payload";
          { base with e_purpose = SC.Proposing; e_subject = subject i IR.TInt }
      | A.Cmp ("spending_script", [ r; dm ]) ->
          let e_own_ref = var_of "the output reference position" r in
          Option.iter (fun v -> ignore (unify (var_ty cx v) (H H_own_ref))) e_own_ref;
          let e_raw_datum =
            match dm.A.t with
            | A.Cmp ("just", [ d ]) ->
                let v = var_of "the datum position" d in
                Option.iter (fun v -> ignore (unify (var_ty cx v) (H H_raw_datum))) v;
                v
            | A.Var "_" -> None
            | _ ->
                err "CLOG-E3012" dm.A.tloc
                  "write `just(Datum)` for the inline datum, or `_` to ignore it";
                None
          in
          { base with e_purpose = SC.Spending; e_own_ref; e_raw_datum }
      | _ ->
          err "CLOG-E3013" info.A.tloc
            "the third script_context argument must be one of minting_script/1, \
             spending_script/2, rewarding_script/1, certifying_script/2, \
             voting_script/1, proposing_script/2";
          base)
  | _ ->
      err "CLOG-E3014" loc
        "the entry predicate takes exactly one argument of shape script_context(Tx, Redeemer, ScriptInfo)";
      none

(* ------------------------------------------------------------------ *)
(* Main analysis.                                                       *)
(* ------------------------------------------------------------------ *)

let head_args (c : A.clause) =
  match c.A.head.A.t with A.Cmp (_, a) -> a | _ -> []

let analyze (program : A.program) =
  errors := [];
  counter := 0;
  let d =
    { module_name = None; exports = []; imported = false; schema = [];
      types = []; params = []; modes = [] }
  in
  List.iter
    (function A.Directive dir -> process_directive d dir | A.Clause _ -> ())
    program.A.statements;
  let first_loc =
    match program.A.statements with
    | A.Directive x :: _ -> x.A.dloc
    | A.Clause c :: _ -> c.A.cloc
    | [] ->
        { D.filename = program.A.source_path; line_start = 1; line_end = 1; col_start = 0; col_end = 0 }
  in
  if d.module_name = None then
    err "CLOG-E2002" first_loc "missing `:- module(Name, [entry/1]).`";
  if not d.imported then
    err "CLOG-E2004" first_loc "missing `:- use_module(cardano_plutus_v3).`";
  (* Collect clauses by predicate. *)
  let cid = ref 0 in
  let order = ref [] in
  let tbl : (string * int, (int * A.clause) list ref) Hashtbl.t = Hashtbl.create 16 in
  List.iter
    (function
      | A.Directive _ -> ()
      | A.Clause c -> (
          match A.head_indicator c.A.head with
          | None -> ()
          | Some (n, a) ->
              incr cid;
              (match Hashtbl.find_opt tbl (n, a) with
              | Some l -> l := !l @ [ (!cid, c) ]
              | None ->
                  order := (n, a) :: !order;
                  Hashtbl.add tbl (n, a) (ref [ (!cid, c) ]))))
    program.A.statements;
  let keys = List.rev !order in
  let g =
    { preds = Hashtbl.create 16; out_seen = Hashtbl.create 16; params = d.params }
  in
  List.iter
    (fun (n, a) ->
      if builtin n a <> None || List.mem_assoc n d.params then
        err "CLOG-E2005" (snd (List.hd !(Hashtbl.find tbl (n, a)))).A.cloc
          (Printf.sprintf "%s/%d redefines a ledger vocabulary predicate" n a);
      let clauses = !(Hashtbl.find tbl (n, a)) in
      Hashtbl.add g.preds (n, a)
        { p_name = n; p_arity = a; p_clauses = clauses;
          p_params = Array.init a (fun _ -> fresh_tv ());
          p_modes = Array.make a In; p_semidet = false; p_called = false;
          p_exclusive = None })
    keys;
  (* Entry. *)
  let entry_key =
    match d.exports with
    | [ (n, 1, loc) ] ->
        if Hashtbl.mem g.preds (n, 1) then Some (n, 1)
        else (
          err "CLOG-E2006" loc (Printf.sprintf "exported predicate %s/1 has no clauses" n);
          None)
    | [] -> None
    | (_, _, loc) :: _ ->
        err "CLOG-E2006" loc "export exactly one entry predicate `name/1`";
        None
  in
  (* Call graph and SCC. *)
  let edges_of key =
    let p = Hashtbl.find g.preds key in
    List.concat_map
      (fun (_, (c : A.clause)) ->
        List.fold_left (fun acc gl -> goal_calls ~neg:false gl acc) [] c.A.body)
      p.p_clauses
    |> List.filter_map (fun (n, a, neg, loc) ->
           if Hashtbl.mem g.preds (n, a) then Some ((n, a), neg, loc) else None)
  in
  let sccs =
    tarjan keys (fun k -> List.map (fun (t, neg, _) -> (t, neg)) (edges_of k))
  in
  let cyclic = ref false in
  List.iter
    (fun comp ->
      let self_loop =
        match comp with
        | [ k ] -> List.exists (fun (t, _, _) -> t = k) (edges_of k)
        | _ -> false
      in
      if List.length comp > 1 || self_loop then (
        cyclic := true;
        let neg_edge =
          List.exists
            (fun k -> List.exists (fun (t, neg, _) -> neg && List.mem t comp) (edges_of k))
            comp
        in
        let k0 = List.hd comp in
        let loc =
          match
            List.find_opt (fun (t, _, _) -> List.mem t comp) (edges_of k0)
          with
          | Some (_, _, l) -> l
          | None -> (snd (List.hd !(Hashtbl.find tbl k0))).A.cloc
        in
        let names = String.concat ", " (List.map (fun (n, a) -> Printf.sprintf "%s/%d" n a) comp) in
        if neg_edge then
          err "CLOG-E3201" loc
            (Printf.sprintf
               "non-stratified negation: {%s} depend on each other through \\+" names)
        else
          err "CLOG-E2815" loc
            (Printf.sprintf
               "recursion among {%s}: CardaLog predicates must be statically \
                terminating; recursion is not admitted"
               names)))
    sccs;
  let clause_vars = Hashtbl.create 16 in
  let warnings = ref [] in
  let entries = ref [] in
  (match entry_key with
  | Some ek when not !cyclic ->
      (* Reachability + callers-first topological order (DAG). *)
      let visited = Hashtbl.create 16 and post = ref [] in
      let rec dfs k =
        if not (Hashtbl.mem visited k) then (
          Hashtbl.add visited k ();
          List.iter (fun (t, _, _) -> dfs t) (edges_of k);
          post := k :: !post)
      in
      dfs ek;
      let topo = !post in
      let _entry_pred = Hashtbl.find g.preds ek in
      (* Wave 3c-2: the entry may have several clauses, one per purpose. *)
      List.iter
        (fun k ->
          let p = Hashtbl.find g.preds k in
          let is_entry = k = ek in
          (match Hashtbl.find_opt g.out_seen k with
          | Some seen ->
              p.p_modes <- Array.map (fun b -> if b then Out else In) seen
          | None -> ());
          let outs = Array.fold_left (fun n m -> if m = Out then n + 1 else n) 0 p.p_modes in
          if outs > 1 then
            err "CLOG-E3107" (snd (List.hd p.p_clauses)).A.cloc
              (Printf.sprintf "%s/%d has %d output arguments; at most one is supported" p.p_name p.p_arity outs);
          List.iter
            (fun (id, (c : A.clause)) ->
              let cx = { d; vars = Hashtbl.create 8; sd = false } in
              Hashtbl.replace clause_vars id cx.vars;
              let bound0, einfo =
                if is_entry then (
                  let ei = entry_info cx id p c in
                  entries := ei :: !entries;
                  let b = ref SS.empty in
                  List.iter
                    (Option.iter (fun v -> b := SS.add v !b))
                    [ ei.e_tx; ei.e_redeemer; ei.e_own_ref; ei.e_raw_datum;
                      Option.map fst ei.e_subject ];
                  (!b, Some ei))
                else
                  let bound = ref SS.empty in
                  List.iteri
                    (fun i (a : A.term) ->
                      check_term cx a p.p_params.(i);
                      if p.p_modes.(i) = In then (
                        (* Several clauses select by head pattern; only a
                           lone clause can fail on its own head. *)
                        if refutable cx a && List.length p.p_clauses = 1 then cx.sd <- true;
                        bound := bind_term !bound a))
                    (head_args c);
                  (!bound, None)
              in
              ignore einfo;
              let bound1 = walk_goals g cx bound0 c.A.body in
              (* Outputs must be bound by the end of the body. *)
              if not is_entry then
                List.iteri
                  (fun i (a : A.term) ->
                    if p.p_modes.(i) = Out && not (term_bound bound1 a) then
                      err "CLOG-E3104" a.A.tloc
                        (Printf.sprintf "output argument %d of %s/%d is not bound by the clause body"
                           (i + 1) p.p_name p.p_arity))
                  (head_args c);
              if cx.sd then p.p_semidet <- true)
            p.p_clauses;
          (* Exclusivity: some In parameter whose head patterns are distinct
             variant arms; a single clause is trivially exclusive. *)
          (match p.p_clauses with
          | [ _ ] -> p.p_exclusive <- Some (-1)
          | clauses ->
              let try_param j =
                if p.p_modes.(j) <> In then None
                else
                  let tags =
                    List.map
                      (fun (_, (c : A.clause)) ->
                        match (List.nth (head_args c) j).A.t with
                        | A.Atom a | A.Cmp (a, _) -> (
                            match List.assoc_opt a d.schema with
                            | Some { c_ty = IR.TVariant _; c_tag; _ } -> Some c_tag
                            | _ -> None)
                        | _ -> None)
                      clauses
                  in
                  if List.for_all Option.is_some tags
                     && List.length (List.sort_uniq compare tags) = List.length tags
                  then Some j
                  else None
              in
              p.p_exclusive <-
                List.find_map try_param (List.init p.p_arity Fun.id));
          (* Func predicates (one output) must be det. *)
          if outs = 1 && not is_entry then (
            let loc = (snd (List.hd p.p_clauses)).A.cloc in
            if p.p_semidet then
              err "CLOG-E3108"
                ~help:"a predicate with an output argument must be det: split the \
                       tests into a separate predicate"
                loc
                (Printf.sprintf "%s/%d has an output argument but contains a test that can fail"
                   p.p_name p.p_arity)
            else
              match p.p_clauses with
              | [ _ ] -> ()
              | clauses -> (
                  match p.p_exclusive with
                  | None ->
                      err "CLOG-E3108" loc
                        (Printf.sprintf
                           "%s/%d has several clauses that are not distinguished by a \
                            constructor pattern, so it is not det"
                           p.p_name p.p_arity)
                  | Some j when j >= 0 -> (
                      let first = List.hd clauses |> snd in
                      let t = List.nth (head_args first) j in
                      let arms =
                        match t.A.t with
                        | A.Atom a | A.Cmp (a, _) -> (
                            match List.assoc_opt a d.schema with
                            | Some { c_ty = IR.TVariant v; _ } -> List.length v.arms
                            | _ -> 0)
                        | _ -> 0
                      in
                      if arms <> List.length clauses then
                        err "CLOG-E3108" loc
                          (Printf.sprintf
                             "%s/%d does not cover every constructor of its argument, so it is not det"
                             p.p_name p.p_arity))
                  | Some _ -> ())))
        topo;
      Hashtbl.iter
        (fun (n, a) p ->
          if not (List.mem (n, a) topo) then
            warnings :=
              warn "CLOG-W3001" (snd (List.hd p.p_clauses)).A.cloc
                (Printf.sprintf "predicate %s/%d is not reachable from the entry and is ignored" n a)
              :: !warnings)
        g.preds
  | _ -> ());
  (* Declared modes agree with the inferred ones. *)
  List.iter
    (fun (n, a, ms, det, loc) ->
      match Hashtbl.find_opt g.preds (n, a) with
      | None -> err "CLOG-E2014" loc (Printf.sprintf "mode declaration for unknown predicate %s/%d" n a)
      | Some p ->
          if det = "multi" || det = "nondet" then
            err "CLOG-E3109" loc
              (Printf.sprintf
                 "%s/%d declared %s: nondeterminism needs unbounded backtracking; \
                  use sum_all/3 or count_all/3 over a ledger generator" n a det)
          else if (not !cyclic) && Hashtbl.mem g.preds (n, a)
                  && (match entry_key with Some ek -> ek <> (n, a) | None -> true)
                  && p.p_called
          then (
            if Array.to_list p.p_modes <> ms then
              err "CLOG-E3105" loc
                (Printf.sprintf "declared modes of %s/%d disagree with the modes its callers use" n a)
            else if det = "det" && p.p_semidet then
              err "CLOG-E3108" loc (Printf.sprintf "%s/%d is declared det but can fail" n a)
            else if det = "semidet" && Array.exists (( = ) Out) p.p_modes then
              err "CLOG-E3108" loc
                (Printf.sprintf "%s/%d has an output argument, so it is det, not semidet" n a)))
    d.modes;
  let ordered = List.rev !entries in
  (* Wave 3c-2: entry clauses must name distinct purposes. *)
  let _ =
    let seen = Hashtbl.create 6 in
    List.iter
      (fun (e : entry) ->
        let tag =
          match e.e_purpose with
          | SC.Spending -> 1
          | SC.Minting -> 2
          | SC.Rewarding -> 3
          | SC.Certifying -> 4
          | SC.Voting -> 5
          | SC.Proposing -> 6
        in
        if Hashtbl.mem seen tag then
          err "CLOG-E2007" (snd (List.hd e.e_pred.p_clauses)).A.cloc
            "the entry has two clauses for the same purpose; write one clause per purpose"
        else Hashtbl.add seen tag ())
      ordered
  in
  match (List.rev !errors, ordered) with
  | [], (e :: _ as full) ->
      Ok
        { program;
          module_name = Option.value d.module_name ~default:"";
          schema = List.rev d.schema;
          preds = List.map (fun k -> Hashtbl.find g.preds k) keys;
          entry = e; entries = full; script_params = d.params; clause_vars;
          warnings = List.rev !warnings }
  | [], [] ->
      Error
        [ D.error ~code:"CLOG-E2006" ~message:"no entry predicate: export `name/1` from :- module"
            ~primary:first_loc ~origin:D.Typing ~language_id:"cardalog" () ]
  | errs, _ ->
      let key (d : D.t) =
        match d.D.primary with Some l -> (l.D.line_start, l.D.col_start) | None -> (0, 0)
      in
      Error (List.stable_sort (fun a b -> compare (key a) (key b)) errs)
