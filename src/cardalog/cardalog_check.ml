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
  c_raw : A.term list;
      (** Field type terms as written in [:- data]: a bare recursive type
          name marks a [TfChild] field and [list(T)] a [TfChildList]
          field of an [EFoldTree] arm (Wave 4b-2c IR-0). *)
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
  mutable p_meta : (int * int) option;
      (** Static meta-predicate argument: [(param index, rest arity)] of
          the goal argument consumed by [call(Arg, ...)] (Wave 4b-2c). *)
  mutable p_tree : bool;
      (** Structurally decreasing tree predicate lowering to [EFoldTree]. *)
  mutable p_tree_arg : int;
  mutable p_step_tree : (string * int) option;
      (** This predicate is a [foldl_list] step for the given tree
          predicate (its element argument already carries the child's
          fold result inside a tree arm). *)
  mutable p_helper : ((string * int) * int) option;
      (** This predicate is a single-[foldl_list] list helper of the
          given tree predicate over its list argument at the given
          parameter index. *)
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

let rec compat a b =
  IR.equal_ty a b
  || (IR.is_bytes_like a && IR.is_bytes_like b)
  || (IR.is_int_like a && IR.is_int_like b)
  ||
  (match a with
  | IR.TOpaqueData -> IR.is_data_ty b
  | _ -> (match b with IR.TOpaqueData -> IR.is_data_ty a | _ -> false))
  ||
  (match (a, b) with
  | IR.TList x, IR.TList y -> compat x y
  | IR.TMap { key = k1; value = v1 }, IR.TMap { key = k2; value = v2 } ->
      compat k1 k2 && compat v1 v2
  | IR.TTuple xs, IR.TTuple ys ->
      List.length xs = List.length ys && List.for_all2 compat xs ys
  | IR.TOption { elem = x; _ }, IR.TOption { elem = y; _ } -> compat x y
  | _ -> false)

(** Terminal ref of a [TV] chain ([Lnk (TV _)] links). *)
let tv_root r =
  let rec go r =
    match !r with Lnk (TV r') when r' != r -> go r' | _ -> r
  in
  go r

(** R2 CardaLog: refine a type variable already linked to opaque
    [Data] to a concrete data type ([TRecord]/[TVariant]/list/...).
    Entry/builtin positions first type datum variables as
    [TOpaqueData]; a later constructor pattern ([D = amt(X)] after
    [out_inline_datum(Out, D)]) must LINK the variable to the
    exclusive variant — merely returning [compat] left it opaque and
    lowering failed downstream ([CLOG-E3199]/[CIR-E-TYPE]).

    Unification aliases [TV] refs (union-find) instead of copying
    the pointed-to type: [repr] collapses a linked [TV] to its
    [Ir] target, so copying loses the ref identity and later
    refinement of an aliased variable (via a fresh [ta]) never
    reached the original variable's ref. *)
let unify a b =
  let terminal = function
    | TV r -> Some (tv_root r)
    | _ -> None
  in
  match (terminal a, terminal b) with
  | Some ra, Some rb when ra == rb -> true
  | Some ra, Some rb -> (
      (* Both type variables: alias roots so refinement propagates. *)
      match (!ra, !rb) with
      | Unb _, Unb _ ->
          rb := Lnk (TV ra);
          true
      | Unb _, _ ->
          ra := Lnk (TV rb);
          true
      | _, Unb _ ->
          rb := Lnk (TV ra);
          true
      | Lnk (Ir x), Lnk (Ir y) -> compat x y
      | Lnk (H x), Lnk (H y) -> x = y
      | _ -> false)
  | Some r, None | None, Some r -> (
      (* One type variable, one concrete/handle type. *)
      let other = match a with TV _ -> b | _ -> a in
      match !r with
      | Unb _ ->
          r := Lnk other;
          true
      | Lnk (Ir IR.TOpaqueData) -> (
          match repr other with
          | Ir y when IR.is_data_ty y && y <> IR.TOpaqueData ->
              r := Lnk (Ir y);
              true
          | Ir y -> compat IR.TOpaqueData y
          | _ -> false)
      | Lnk (Ir x) -> (
          match repr other with Ir y -> compat x y | H _ | TV _ -> false)
      | Lnk (H x) -> (
          match repr other with H y -> x = y | _ -> false)
      | Lnk (TV _) -> assert false)
  | None, None -> (
      match (repr a, repr b) with
      | Ir x, Ir y -> compat x y
      | H x, H y -> x = y
      | _ -> false)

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

(** R2 CardaLog: guarded [Z.to_int]: arities/tags are arbitrary-
    precision literals in source; a magnitude beyond host [int]
    previously crashed with uncaught [Z.Overflow]. Emits a located
    diagnostic via [on_overflow] and returns [None] instead. *)
let z_to_int_guarded on_overflow (z : Z.t) : int option =
  if z > Z.of_int max_int || z < Z.of_int min_int then (
    on_overflow z;
    None)
  else Some (Z.to_int z)

(* [:- data type/N = [ctor(T1, ..) -> constr(K), ...].] *)
let process_data d (dir : A.directive) =
  let loc = dir.A.dloc in
  let fail msg = err "CLOG-E2010" loc msg in
  match dir.A.dargs with
  | [ { A.t = A.Cmp ("=", [ { A.t = A.Cmp ("/", [ { A.t = A.Atom tname; _ }; { A.t = A.Int n; _ } ]); _ }; { A.t = A.List ctors; _ } ]); _ } ] ->
      if List.mem_assoc tname d.types || base_type tname <> None then
        fail (Printf.sprintf "type `%s` is already declared" tname)
      else
        (* Recursive declarations (Wave 4b-2c IR-0): a placeholder entry
           lets field_ty resolve the type's own name (and list(T)) while
           its constructors are parsed; a direct recursive field carries
           TOpaqueData in the schema (the EFoldTree arm classification
           reads the raw field terms), list(T) carries TList TOpaqueData.
           The placeholder is replaced by the built type below. *)
        d.types <- (tname, IR.TOpaqueData) :: d.types;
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
              | Some name -> (
                  match
                    z_to_int_guarded
                      (fun z ->
                        fail
                          (Printf.sprintf
                             "constructor tag %s is out of range" (Z.to_string z)))
                      k
                  with
                  | None -> None
                  | Some tag ->
                      let tys = List.map (field_ty d) fields in
                      if List.exists (( = ) None) tys then None
                      else Some (name, tag, List.map Option.get tys, fields)))
          | _ ->
              fail "malformed constructor; expected `ctor(type, ...) -> constr(K)`";
              None
        in
        let parsed = List.filter_map parse_ctor ctors in
        if List.length parsed <> List.length ctors then ()
        else (
          (match parsed with
          | [ (_, _, fields, _) ] when Z.of_int (List.length fields) <> n ->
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
          let tags = List.map (fun (_, k, _, _) -> k) parsed in
          if List.length (List.sort_uniq compare tags) <> List.length tags then
            fail (Printf.sprintf "type `%s` repeats a constr tag" tname)
          else if parsed = [] then fail "a data type needs at least one constructor"
          else
            let fnames fields = List.mapi (fun i t -> (Printf.sprintf "f%d" i, t)) fields in
            let ty =
              match parsed with
              | [ (_, k, fields, _) ] ->
                  IR.TRecord
                    { name = tname; constr_tag = k; arity = IR.Exact_arity;
                      fields = fnames fields }
              | arms ->
                  IR.TVariant
                    {
                      name = tname;
                      arms =
                        List.map
                          (fun (a, k, fields, _) ->
                            { IR.arm_tag = k; arm_name = a; arm_fields = fnames fields })
                          arms;
                    }
            in
            d.types <-
              (tname, ty)
              :: List.filter (fun (n, _) -> n <> tname) d.types;
            List.iter
              (fun (cn, k, fields, raw) ->
                if List.mem_assoc cn d.schema then
                  fail (Printf.sprintf "constructor `%s` is already declared" cn)
                else
                  d.schema <-
                    (cn,
                     { c_name = cn; c_type = tname; c_ty = ty; c_tag = k;
                       c_fields = fields; c_raw = raw })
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
              | A.Cmp ("/", [ { A.t = A.Atom p; _ }; { A.t = A.Int a; _ } ]) -> (
                  match
                    z_to_int_guarded
                      (fun z ->
                        err "CLOG-E2002" e.A.tloc
                          (Printf.sprintf
                             "export arity %s is out of range" (Z.to_string z)))
                      a
                  with
                  | None -> None
                  | Some arity -> Some (p, arity, e.A.tloc))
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
  mutable negd : int;  (** Negation/disjunction depth (tree descent). *)
  mutable tr_pred : (string * int) option;
      (** Tree predicate whose clause is being walked, if any. *)
  mutable tr_direct : SS.t;
      (** Head-field variables usable by a direct recursive call. *)
  mutable tr_elems : SS.t;
      (** Variables bound by [list_elem] over a child-list field. *)
  mutable step_tree : (string * int) option;
      (** Tree predicate this step predicate serves, if any. *)
  mutable step_elem : string option;
      (** The step clause's element variable (head pattern). *)
  mutable meta_var : string option;
      (** This clause's static meta-predicate goal variable, if any. *)
  mutable cur_key : (string * int) option;
      (** The predicate whose clause is being walked. *)
  mutable head_vars : SS.t;
      (** Every variable occurring in the current clause head. *)
  mutable head_arg_vars : string option list;
      (** Per head-argument plain variable (when the argument is one). *)
}

let mk_cx d vars =
  { d; vars; sd = false; negd = 0; tr_pred = None; tr_direct = SS.empty;
    tr_elems = SS.empty; step_tree = None; step_elem = None; meta_var = None;
    cur_key = None; head_vars = SS.empty; head_arg_vars = [] }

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
  | A.List elems -> check_list cx t elems expected
  | A.Cons (h, tl) -> check_cons_term cx t h tl expected
  | A.Atom a -> check_ctor cx t a [] expected
  | A.Cmp (f, [ { A.t = A.Atom hex; _ } ]) when List.mem f const_functors -> (
      match bytes_constant f hex with
      | Ok (ty, _) -> if not (unify expected (Ir ty)) then mismatch (f ^ " constant")
      | Error m -> err "CLOG-E3003" t.A.tloc m)
  | A.Cmp (f, args) -> check_ctor cx t f args expected

and elem_rty_of expected =
  match repr expected with Ir (IR.TList t) -> Ir t | _ -> fresh_tv ()

and check_list cx t elems expected =
  let elem = elem_rty_of expected in
  List.iter (fun e -> check_term cx e elem) elems;
  let ety = (try resolve elem with Failure _ -> IR.TOpaqueData) in
  if not (unify expected (Ir (IR.TList ety))) then
    err "CLOG-E3001" t.A.tloc
      (Printf.sprintf "type mismatch: expected %s, found a list"
         (describe_rty expected))

and check_cons_term cx t h tl expected =
  let elem = elem_rty_of expected in
  check_term cx h elem;
  let ety = (try resolve elem with Failure _ -> IR.TOpaqueData) in
  let list_ty = Ir (IR.TList ety) in
  check_term cx tl list_ty;
  if not (unify expected list_ty) then
    err "CLOG-E3001" t.A.tloc
      (Printf.sprintf "type mismatch: expected %s, found a list cons"
         (describe_rty expected))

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

(** R2 (0.9.3): ONLY a bare [_] is a wildcard. A compound pattern
    containing [_] (e.g. [cash(_)]) is a real, refutable pattern: it
    can fail to match, so it must never take the wildcard exemption
    that skips binding/testing/semidet marking (that was a det-mode
    bypass). Sibling [_X] named-anonymous vars are ordinary vars. *)
let anon_only_term (t : A.term) =
  match t.A.t with A.Var "_" -> true | _ -> false

let anon_in (t : A.term) =
  let rec go (t : A.term) =
    match t.A.t with
    | A.Var "_" -> true
    | A.Cons (h, tl) -> go h || go tl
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
  | A.List _ | A.Cons _ -> true

(* ------------------------------------------------------------------ *)
(* Goals: forward mode analysis.                                        *)
(* ------------------------------------------------------------------ *)

type tree_fold_site = {
  tf_loc : D.loc;
  tf_tree : string * int;
  tf_step : string * int;
  tf_extra : A.term list;
  tf_head_arg_vars : string option list;
}
    (** A [foldl_list(step(Extra...), ...)] goal inside a tree clause,
        with the clause's per-argument head variables. *)

type tree_helper_site = {
  th_loc : D.loc;
  th_tree : string * int;
  th_helper : string * int;
  th_args : A.term list;
  th_head_arg_vars : string option list;
}
    (** A list-helper call inside a tree clause, with the clause's
        per-argument head variables. *)

type tree_helper_fold_site = {
  thf_loc : D.loc;
  thf_tree : string * int;
  thf_helper : string * int;
  thf_step : string * int;
  thf_extra : A.term list;
  thf_head_arg_vars : string option list;
}
    (** The [foldl_list] goal inside a list-helper clause, with the
        helper clause's per-argument head variables. *)

type genv = {
  preds : (string * int, pred) Hashtbl.t;
  out_seen : (string * int, bool array) Hashtbl.t;
  params : (string * IR.ty) list;
  tree_step_links : ((string * int) * (string * int) * int * int) list ref;
      (** [(step key, tree key, tree argument j, step closure-extra
          argument k)] relied on by a step clause's recursive call;
          validated against every tree fold/helper call site after the
          walk (BF-5). *)
  tree_fold_sites : tree_fold_site list ref;
  tree_helper_sites : tree_helper_site list ref;
  tree_helper_fold_sites : tree_helper_fold_site list ref;
  meta_regs : (D.loc * (string * int) * pred * int) list ref;
      (** [(call site, meta predicate, concrete predicate, closure
          arity)] to validate after the walk. *)
  meta_calls : ((string * int) * bool list) list ref;
      (** [(meta predicate, bound-before flags of the called arguments)]
          recorded at each [call(MetaVar, ...)] walk site. *)
}

let user_pred g name arity = Hashtbl.find_opt g.preds (name, arity)

(** The step predicate named by a [foldl_between/5] closure: an atom or a
    compound [step(Arg, ...)], with its leading closure arguments. *)
let foldl_closure (t : A.term) =
  match t.A.t with
  | A.Atom n -> Some (n, [])
  | A.Cmp (n, xs) -> Some (n, xs)
  | _ -> None

(** A statically concrete predicate reference: an atom or a compound
    [name(closure_arg, ...)] whose head is a functor (never a variable). *)
let pred_literal (t : A.term) = foldl_closure t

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

(** Statically known bytes-like type of a term, when one is known. *)
and term_static_ir_ty cx (t : A.term) : IR.ty option =
  let of_rty r =
    match repr r with Ir ty -> Some ty | _ -> None
  in
  match t.A.t with
  | A.Var v when not (is_anon v) -> of_rty (var_ty cx v)
  | A.Str _ -> Some IR.TBytes
  | A.Cmp (f, [ { A.t = A.Atom hex; _ } ]) when List.mem f const_functors -> (
      match bytes_constant f hex with Ok (ty, _) -> Some ty | Error _ -> None)
  | A.Atom a | A.Cmp (a, _) -> (
      match find_ctor cx a with Some c -> Some c.c_ty | None -> None)
  | _ -> None

(** [@<]-family / [bytes_lt]-family operands must be bound and statically
    bytes-like ([TBytes]/[THash28]/[THash32]/[TAssetName]). *)
and check_bytes_operands cx bound (goal : A.goal) a b =
  require_bound cx bound a "a byte-comparison operand";
  require_bound cx bound b "a byte-comparison operand";
  check_term cx a (fresh_tv ());
  check_term cx b (fresh_tv ());
  let ok t =
    match term_static_ir_ty cx t with
    | Some ty -> IR.is_bytes_like ty
    | None -> false
  in
  if not (ok a && ok b) then
    err "CLOG-E3204" goal.A.gloc
      "byte comparisons (@<, @=<, @>, @>=, bytes_lt/2, bytes_lte/2, \
       bytes_gt/2, bytes_gte/2) need statically bytes-like operands \
       (bytes/1, pkh/1, policy_id/1, script_hash/1, asset_name/1, tx_id/1, \
       or a variable bound at a bytes-like type); for integers use \
       <, =<, >, >=";
  cx.sd <- true


and walk_goal g cx bound (goal : A.goal) : SS.t =
  match goal.A.g with
  | A.True -> bound
  | A.Unify (a, b) ->
      let ta = fresh_tv () in
      check_term cx a ta;
      check_term cx b ta;
      (* R2 CardaLog: anonymous-variable alignment. ONLY a bare [_]
         side is a fresh wildcard per occurrence: it neither supplies
         a bound value nor needs one. [_ = _] always succeeds (no
         binding, no test). [_ = T] / [T = _] ALSO binds nothing
         (0.9.3): lowering treats a bare-[_] unification as a no-op
         continuation, so marking [T]'s variables bound here left
         them unbound in lowering's env ([CLOG-E3199] on later use).
         [T] must be genuinely bound by another goal; until then it
         stays unbound in the checker too, so later unbound uses are
         clean checker errors. Compound patterns containing [_]
         (e.g. [cash(_)]) are ordinary refutable patterns below.
         Sibling [_X] named-anonymous vars are ordinary vars. *)
      let bare_anon (t : A.term) =
        match t.A.t with A.Var "_" -> true | _ -> false
      in
      if bare_anon a || bare_anon b then bound
      else
        let ba = term_bound bound a and bb = term_bound bound b in
        if ba && bb then (
          cx.sd <- true;
          bound)
        else if (not ba) && not bb then (
          err "CLOG-E3103" goal.A.gloc
            "both sides of = are unbound; one side must be bound";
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
  | A.Compare ((A.BLt | A.BLe | A.BGt | A.BGe), a, b) ->
      check_bytes_operands cx bound goal a b;
      bound
  | A.Compare (_, a, b) ->
      check_arith cx bound a;
      check_arith cx bound b;
      cx.sd <- true;
      bound
  | A.Not gs ->
      cx.negd <- cx.negd + 1;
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
                     | A.Cons (h, tl) -> go (go acc h) tl
                     | A.Cmp (_, a) | A.List a -> List.fold_left go acc a
                     | _ -> acc
                   in
                   go acc t)
                 acc args
           | _ -> A.goal_vars acc g
         in
         List.fold_left vars [] gs);
      ignore (walk_goals g cx bound gs);
      cx.negd <- cx.negd - 1;
      cx.sd <- true;
      bound
  | A.Or (a, b) ->
      (* Bindings made inside a disjunct do not escape it. *)
      cx.negd <- cx.negd + 1;
      ignore (walk_goals g cx bound a);
      ignore (walk_goals g cx bound b);
      cx.negd <- cx.negd - 1;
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
             tx_vote/4, tx_redeemer/4, tx_datum/4, list_elem/3, map_entry/4, \
             between/3)");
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
      if name = "call" && user_pred g "call" arity = None then
        walk_meta_call g cx bound goal args
      else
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
                                 "tx_cert"; "tx_proposal"; "tx_vote"; "tx_redeemer"; "tx_datum";
                                 "list_elem"; "map_entry" ] then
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
                     | "tx_redeemer" -> "tx_redeemer(Tx, Idx, Purpose, Redeemer)"
                     | "tx_datum" -> "tx_datum(Tx, Idx, Hash, Datum)"
                     | "list_elem" -> "list_elem(List, Idx, Elem)"
                     | "map_entry" -> "map_entry(Map, Idx, Key, Value)"
                     | _ -> "tx_withdrawal(Tx, Idx, Credential, Lovelace)"))
              else
                err "CLOG-E3004" goal.A.gloc
                  (Printf.sprintf "unknown predicate %s/%d" name arity);
              bound))

(** Static meta-call: [call(Goal, Arg, ...)] where [Goal] is a concrete
    predicate atom/closure, or this clause's meta-predicate parameter.
    A variable goal that is not the declared meta parameter is a dynamic
    meta-call and is refused [CLOG-E2813]. *)
and walk_meta_call g cx bound (goal : A.goal) args =
  match args with
  | [] ->
      err "CLOG-E2813" goal.A.gloc "call/0 has no goal argument";
      bound
  | h :: rest -> (
      match pred_literal h with
      | Some (cname, extra) ->
          let total = extra @ rest in
          let arity = List.length total in
          if cname = "true" && extra = [] && rest = [] then bound
          else (
            match user_pred g cname arity with
            | Some cp -> walk_user_call g cx bound goal cp total
            | None -> (
                match builtin cname arity with
                | Some b when cx.d.imported ->
                    walk_builtin g cx bound goal cname b total
                | _ ->
                    err "CLOG-E3004" goal.A.gloc
                      (Printf.sprintf "call/…: unknown concrete predicate %s/%d"
                         cname arity);
                    bound))
      | None -> (
          match h.A.t with
          | A.Var v when cx.meta_var = Some v ->
              (match cx.cur_key with
              | Some k ->
                  g.meta_calls :=
                    (k, List.map (term_bound bound) rest) :: !(g.meta_calls)
              | None -> ());
              List.iter (fun a -> check_term cx a (fresh_tv ())) rest;
              if List.for_all (term_bound bound) rest then cx.sd <- true;
              List.fold_left bind_term bound rest
          | _ ->
              err "CLOG-E2813" goal.A.gloc
                ~help:"write call(ConcretePred, ...) with a predicate atom \
                       or closure at this call site, or declare the \
                       enclosing predicate's goal parameter (the variable \
                       used here) and pass a concrete predicate there"
                "dynamic meta-call: a variable goal is only admitted as the enclosing predicate's static meta-predicate parameter";
              bound))

and walk_user_call g cx bound (goal : A.goal) p args =
  p.p_called <- true;
  (* Static meta-predicate argument: must be a concrete predicate at
     every call site (specialized to a fresh H__spec_<n> clone). *)
  (match p.p_meta with
  | Some (mi, rest_arity) -> (
      let a = List.nth args mi in
      match pred_literal a with
      | None ->
          err "CLOG-E2813" a.A.tloc
            "a meta-predicate argument must be a concrete predicate atom \
             or closure at the call site (dynamic goals are not CardaLog)"
      | Some (cname, extra) ->
          let total = List.length extra + rest_arity in
          (match user_pred g cname total with
          | None ->
              err "CLOG-E3004" a.A.tloc
                (Printf.sprintf
                   "meta-predicate argument names unknown predicate %s/%d \
                    (closure arguments plus the called arguments)" cname total)
          | Some cp ->
              if cp.p_meta <> None then
                err "CLOG-E2813" a.A.tloc
                  "a meta-predicate argument cannot itself be a \
                   meta-predicate (nested specialization is not admitted)"
              else (
                cp.p_called <- true;
                List.iteri
                  (fun j et ->
                    check_term cx et cp.p_params.(j);
                    require_bound cx bound et "a closure argument")
                  extra;
                g.meta_regs :=
                  (goal.A.gloc, (p.p_name, p.p_arity), cp, List.length extra)
                  :: !(g.meta_regs))))
  | None -> ());
  (* Tree descent: recursive calls only on a strict subterm (direct
     field), an element of a subterm list (list_elem / a specialized
     fold step), never under negation/disjunction. *)
  (match p.p_tree with
  | true ->
      let key = (p.p_name, p.p_arity) in
      let arg = List.nth args p.p_tree_arg in
      let descent_err () =
        err "CLOG-E3202" goal.A.gloc
          ~help:"a tree-recursive call must pass a variable bound directly \
                 by a constructor field pattern of the tree head, or bound \
                 by list_elem/3 over such a field; see the declared \
                 recursive functor schema"
          (Printf.sprintf
             "recursive call %s/%d violates strict subterm descent: its \
              tree argument is not a strict subterm or an element of a \
              subterm list" p.p_name p.p_arity)
      in
      if cx.tr_pred = Some key then
        if cx.negd > 0 then descent_err ()
        else
          (match arg.A.t with
          | A.Var v when SS.mem v cx.tr_direct || SS.mem v cx.tr_elems -> ()
          | _ -> descent_err ())
      else if cx.step_tree = Some key then
        if cx.negd > 0 then descent_err ()
        else
          (match arg.A.t with
          | A.Var v when cx.step_elem = Some v -> ()
          | _ -> descent_err ())
      else if cx.tr_pred <> None || cx.step_tree <> None then descent_err ()
      else () (* external entry call into the tree fold: unrestricted *);
      (* A recursive call also cannot modify a non-tree `in` argument:
         EFoldTree arms recompute subtrees from the head parameters
         alone, so any other term (a body-bound variable such as
         [N1 is N - 1], a literal, a compound) would be silently
         dropped for the root value. Require the exact head parameter
         variable at the same position for a direct self-call. For a
         step-mediated call, require one of the step clause's
         closure-extra head parameters (never its index/element/
         accumulator parameters) and record the (j, k) link; the
         deferred validation in [analyze] then checks that every
         tree fold/helper call site supplies that extra unchanged. *)
      if (cx.tr_pred = Some key || cx.step_tree = Some key) && cx.negd = 0 then
        List.iteri
          (fun j (a : A.term) ->
            if j <> p.p_tree_arg && j < p.p_arity && p.p_modes.(j) = In then (
              let is_meta =
                match p.p_meta with Some (mi, _) -> j = mi | None -> false
              in
              let is_tx =
                match repr p.p_params.(j) with H H_tx -> true | _ -> false
              in
              if not is_meta && not is_tx then
                let ok =
                  match a.A.t with
                  | A.Var v when not (is_anon v) ->
                      if cx.cur_key = Some key then
                        (match List.nth_opt cx.head_arg_vars j with
                         | Some (Some hv) -> v = hv
                         | _ -> false)
                      else (
                        let nextra = List.length cx.head_arg_vars - 4 in
                        let k =
                          if nextra <= 0 then None
                          else
                            let rec find i =
                              if i >= nextra then None
                              else if List.nth_opt cx.head_arg_vars i = Some (Some v)
                              then Some i
                              else find (i + 1)
                            in
                            find 0
                        in
                        match (k, cx.cur_key) with
                        | Some k, Some skey ->
                            g.tree_step_links :=
                              (skey, key, j, k) :: !(g.tree_step_links);
                            true
                        | _ -> false)
                  | _ -> false
                in
                if not ok then
                  err "CLOG-E3202" goal.A.gloc
                    ~help:"EFoldTree recursion carries the tree predicate's \
                           other `in` arguments unchanged from the clause \
                           head; compute derived values outside the \
                           recursive call"
                    (Printf.sprintf
                       "recursive call %s/%d modifies non-tree `in` \
                        argument %d: it must pass the exact head parameter \
                        variable unchanged" p.p_name p.p_arity (j + 1))))
          args
  | false -> ());
  (* Record a list-helper call inside a tree clause for the deferred
     non-tree `in` validation of the helper's fold step links. *)
  (match (cx.tr_pred, p.p_helper, cx.negd) with
   | Some tk, Some (hk, _li), 0 when hk = tk ->
       g.tree_helper_sites :=
         { th_loc = goal.A.gloc; th_tree = tk;
           th_helper = (p.p_name, p.p_arity); th_args = args;
           th_head_arg_vars = cx.head_arg_vars }
         :: !(g.tree_helper_sites)
   | _ -> ());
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
      let is_meta_arg =
        match p.p_meta with Some (mi, _) -> i = mi | None -> false
      in
      if not is_meta_arg then (
        check_term cx a p.p_params.(i);
        if not (term_bound bound a) then (
          seen.(i) <- true;
          any_unbound := true)
        else if anon_in a then
          err "CLOG-E3102" a.A.tloc "an anonymous variable cannot be passed as a bound argument"))
    args;
  if not !any_unbound then cx.sd <- true;
  ignore goal;
  List.fold_left
    (fun b (i, a) ->
      let is_meta_arg =
        match p.p_meta with Some (mi, _) -> i = mi | None -> false
      in
      if is_meta_arg then b else bind_term b a)
    bound
    (List.mapi (fun i a -> (i, a)) args)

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
              (* Record tree fold sites for the deferred non-tree `in`
                 validation: a fold directly in a tree clause, and the
                 single fold inside a list-helper clause. *)
              (match (cx.tr_pred, p.p_step_tree, cx.negd) with
               | Some tk, Some stk, 0 when stk = tk ->
                   g.tree_fold_sites :=
                     { tf_loc = loc; tf_tree = tk;
                       tf_step = (p.p_name, p.p_arity); tf_extra = extra;
                       tf_head_arg_vars = cx.head_arg_vars }
                     :: !(g.tree_fold_sites)
               | _ -> ());
              (match (cx.cur_key, p.p_step_tree, cx.negd) with
               | Some hkey, Some tk, 0 -> (
                   match Hashtbl.find_opt g.preds hkey with
                   | Some hp -> (
                       match hp.p_helper with
                       | Some (hk, _li) when hk = tk ->
                           g.tree_helper_fold_sites :=
                             { thf_loc = loc; thf_tree = tk; thf_helper = hkey;
                               thf_step = (p.p_name, p.p_arity);
                               thf_extra = extra;
                               thf_head_arg_vars = cx.head_arg_vars }
                             :: !(g.tree_helper_fold_sites)
                       | _ -> ())
                   | None -> ())
               | _ -> ());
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

(** [reverse/2]: input list type flows to the output. *)
and walk_reverse cx bound (goal : A.goal) args =
  match args with
  | [ lst; rev ] ->
      require_bound cx bound lst "the list to reverse";
      check_term cx lst (fresh_tv ());
      (match list_arg_ty cx lst with
      | Some (IR.TList t) ->
          let bound_ref = ref bound and tested = ref false in
          ignore (bind_or_test cx bound_ref tested rev (Ir (IR.TList t)));
          if !tested then cx.sd <- true;
          !bound_ref
      | Some IR.TOpaqueData ->
          let bound_ref = ref bound and tested = ref false in
          ignore
            (bind_or_test cx bound_ref tested rev (Ir (IR.TList IR.TOpaqueData)));
          if !tested then cx.sd <- true;
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "reverse/2 needs a list value (a TList or opaque Data list)";
          bound)
  | _ -> bound

(** [nth0/3] / [list_at/3]: bound index, element follows the list type. *)
and walk_nth0 cx bound (goal : A.goal) args =
  match args with
  | [ lst; idx; elem ] ->
      require_bound cx bound lst "the list";
      check_term cx lst (fresh_tv ());
      require_bound cx bound idx "the index";
      check_term cx idx (Ir IR.TInt);
      cx.sd <- true;
      (match list_arg_ty cx lst with
      | Some (IR.TList t) | Some ((IR.TOpaqueData as t)) ->
          let bound_ref = ref bound and tested = ref false in
          ignore (bind_or_test cx bound_ref tested elem (Ir t));
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "nth0/3 (list_at/3) needs a list value (a TList or opaque Data \
             list); for maps use map_at/4 or map_entry/4";
          bound)
  | _ -> bound

(** [map_at/4] / [map_nth0/4]: bound index into a map in exact ledger
    order; key/value follow the map type. The /3 forms bind the whole
    [(key, value)] entry tuple. *)
and walk_map_at cx bound (goal : A.goal) args =
  match args with
  | [ mp; idx; k; v ] ->
      require_bound cx bound mp "the map";
      check_term cx mp (fresh_tv ());
      require_bound cx bound idx "the index";
      check_term cx idx (Ir IR.TInt);
      cx.sd <- true;
      (match map_arg_ty cx mp with
      | Some (IR.TMap { key; value }) ->
          let bound_ref = ref bound and tested = ref false in
          ignore (bind_or_test cx bound_ref tested k (Ir key));
          ignore (bind_or_test cx bound_ref tested v (Ir value));
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "map_at/4 (map_nth0/4) needs a statically known map value (a \
             TMap); for lists use nth0/3 or list_elem/3";
          bound)
  | [ mp; idx; entry ] ->
      require_bound cx bound mp "the map";
      check_term cx mp (fresh_tv ());
      require_bound cx bound idx "the index";
      check_term cx idx (Ir IR.TInt);
      cx.sd <- true;
      (match map_arg_ty cx mp with
      | Some (IR.TMap { key; value }) ->
          let bound_ref = ref bound and tested = ref false in
          ignore
            (bind_or_test cx bound_ref tested entry
               (Ir (IR.TTuple [ key; value ])));
          !bound_ref
      | _ ->
          err "CLOG-E3002" goal.A.gloc
            "map_at/3 (map_nth0/3) needs a statically known map value (a \
             TMap); for lists use nth0/3 or list_elem/3";
          bound)
  | _ -> bound

and walk_builtin _g cx bound (goal : A.goal) name b args =
  match name with
  | ("bytes_lt" | "bytes_lte" | "bytes_gt" | "bytes_gte") ->
      (match args with
      | [ a; bb ] -> check_bytes_operands cx bound goal a bb
      | _ -> ());
      bound
  | "reverse" -> walk_reverse cx bound goal args
  | ("nth0" | "list_at") -> walk_nth0 cx bound goal args
  | ("map_at" | "map_nth0") -> walk_map_at cx bound goal args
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
          (* R2 wildcard alignment (sibling of [B_either]): a [_]
             argument binds/tests nothing. *)
          if anon_only_term a then ()
          else if term_bound !bound a then tested := true
          else bound := bind_term !bound a
      | B_either ty ->
          check_term cx a (Ir ty);
          (* R2 CardaLog multiplicity: a bound [B_either] argument is
             a test (semidet), and so is a refutable pattern matched
             against it — record both directly in [cx.sd] as well as
             via [tested] so disjunction/aggregate siblings that
             snapshot [cx.sd] cannot lose the test. An unbound
             plain variable merely binds; a [_] wildcard (e.g. a
             generator index) neither binds nor tests. *)
          if anon_only_term a then ()
          else if term_bound !bound a then (
            tested := true;
            cx.sd <- true)
          else if refutable cx a then (
            tested := true;
            cx.sd <- true;
            bound := bind_term !bound a)
          else bound := bind_term !bound a
      | B_pattern ->
          check_term cx a (fresh_tv ());
          if anon_only_term a then ()
          else if term_bound !bound a then tested := true
          else bound := bind_term !bound a)
    b.b_args args;
  if !tested then cx.sd <- true;
  ignore (name, goal);
  !bound

(* ------------------------------------------------------------------ *)
(* Call graph + Tarjan SCC.                                             *)
(* ------------------------------------------------------------------ *)

let rec goal_calls ~meta ~user_call ~neg (g : A.goal) acc =
  match g.A.g with
  | A.Call (n, args) -> (
      let acc = (n, List.length args, neg, g.A.gloc) :: acc in
      let literal_edge clo rest_arity =
        match pred_literal clo with
        | Some (m, extra) ->
            (m, List.length extra + rest_arity, neg, g.A.gloc) :: acc
        | None -> acc
      in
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
      | "call", (h :: rest) when not (user_call (List.length args)) ->
          literal_edge h (List.length rest)
      | _ -> (
          match meta (n, List.length args) with
          | Some (mi, rest_arity) ->
              literal_edge (List.nth args mi) rest_arity
          | None -> acc))
  | A.Not gs ->
      List.fold_left (fun a x -> goal_calls ~meta ~user_call ~neg:true x a) acc gs
  | A.Or (a, b) ->
      List.fold_left
        (fun acc x -> goal_calls ~meta ~user_call ~neg x acc)
        (List.fold_left (fun acc x -> goal_calls ~meta ~user_call ~neg x acc) acc a)
        b
  | A.Aggregate (_, _, gs, _) ->
      List.fold_left (fun a x -> goal_calls ~meta ~user_call ~neg x a) acc gs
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
    { preds = Hashtbl.create 16; out_seen = Hashtbl.create 16; params = d.params;
      tree_step_links = ref []; tree_fold_sites = ref [];
      tree_helper_sites = ref []; tree_helper_fold_sites = ref [];
      meta_regs = ref []; meta_calls = ref [] }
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
          p_exclusive = None; p_meta = None; p_tree = false; p_tree_arg = -1;
          p_step_tree = None; p_helper = None })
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
  (* Wave 4b-2c static pre-passes: meta-predicate parameters, recursive
     functor schemas (tree predicates), foldl_list steps and list
     helpers. All roles are structural (head patterns + goal shapes);
     the lowering consumes the marks and re-derives field classes. *)
  let pred_of_key k = Hashtbl.find_opt g.preds k in
  let user_call_pred a = Hashtbl.mem g.preds ("call", a) in
  let rec collect_calls (gl : A.goal) acc =
    match gl.A.g with
    | A.Call (n, args) -> (n, args, gl) :: acc
    | A.Not gs -> List.fold_left (fun a x -> collect_calls x a) acc gs
    | A.Or (a, b) ->
        List.fold_left (fun a x -> collect_calls x a)
          (List.fold_left (fun a x -> collect_calls x a) acc a) b
    | A.Aggregate (_, _, gs, _) ->
        List.fold_left (fun a x -> collect_calls x a) acc gs
    | _ -> acc
  in
  (* Meta-predicate parameters: a head variable consumed as
     [call(Var, ...)] in every clause where it occurs. *)
  Hashtbl.iter
    (fun _ p ->
      let occ = ref [] in
      List.iter
        (fun (_, (c : A.clause)) ->
          List.iter
            (fun gl ->
              List.iter
                (fun (n, args, _) ->
                  match (n, args) with
                  | "call", { A.t = A.Var v; _ } :: rest
                    when not (user_call_pred (List.length args)) ->
                      occ := (v, List.length rest, c.A.cloc) :: !occ
                  | _ -> ())
                (collect_calls gl []))
            c.A.body)
        p.p_clauses;
      let names =
        List.sort_uniq compare (List.map (fun (v, _, _) -> v) !occ)
      in
      match names with
      | [] -> ()
      | [ v ] ->
          let idx_of (c : A.clause) =
            let r = ref None in
            List.iteri
              (fun i (a : A.term) ->
                match a.A.t with A.Var w when w = v -> r := Some i | _ -> ())
              (head_args c);
            !r
          in
          let idxs =
            List.map (fun (_, c) -> idx_of c) p.p_clauses
          in
          let rests =
            List.sort_uniq compare (List.map (fun (_, r, _) -> r) !occ)
          in
          (match (idxs, rests) with
          | idx :: _, [ rest_arity ]
            when rest_arity >= 0
                 && List.for_all (( = ) idx) idxs
                 && List.for_all Option.is_some idxs ->
              p.p_meta <- Some (Option.get idx, rest_arity)
          | _ ->
              err "CLOG-E2813" (snd (List.hd p.p_clauses)).A.cloc
                (Printf.sprintf
                   "%s/%d: the goal variable %s of call/… must be the same \
                    head parameter, with the same number of called \
                    arguments, in every clause" p.p_name p.p_arity v))
      | _ ->
          err "CLOG-E2813" (snd (List.hd p.p_clauses)).A.cloc
            (Printf.sprintf
               "%s/%d: several goal variables are called; a meta-predicate \
                takes exactly one static goal parameter" p.p_name p.p_arity))
    g.preds;
  (* Recursive functor schemas: types whose constructors mention the
     type itself (bare, or under list/1). *)
  let is_rec_raw tname (f : A.term) =
    match f.A.t with
    | A.Atom a -> a = tname
    | A.Cmp ("list", [ { A.t = A.Atom a; _ } ]) -> a = tname
    | _ -> false
  in
  let rec_types =
    let acc = ref [] in
    List.iter
      (fun (_, (ct : ctor)) ->
        if List.exists (is_rec_raw ct.c_type) ct.c_raw
           && not (List.mem ct.c_type !acc)
        then acc := ct.c_type :: !acc)
      d.schema;
    !acc
  in
  let tree_ri_tbl : ((string * int), int) Hashtbl.t = Hashtbl.create 8 in
  let tree_candidate_ri (p : pred) =
    let rec find_i i =
      if i >= p.p_arity then None
      else
        let infos =
          List.map
            (fun (_, (c : A.clause)) ->
              match (List.nth (head_args c) i).A.t with
              | A.Atom a | A.Cmp (a, _) -> List.assoc_opt a d.schema
              | _ -> None)
            p.p_clauses
        in
        (match infos with
        | Some ct :: _
          when List.mem ct.c_type rec_types
               && List.for_all
                    (fun o ->
                      match o with
                      | Some ct' -> ct'.c_type = ct.c_type
                      | None -> false)
                    infos ->
            Some i
        | _ -> find_i (i + 1))
    in
    find_i 0
  in
  Hashtbl.iter
    (fun k p ->
      match tree_candidate_ri p with
      | Some ri -> Hashtbl.replace tree_ri_tbl k ri
      | None -> ())
    g.preds;
  (* foldl_list steps of a tree predicate: single clause, plain
     element/accumulator head variables, exactly one recursive call on
     the element variable per clause. *)
  let step_tbl : ((string * int), (string * int) * int) Hashtbl.t =
    Hashtbl.create 8
  in
  Hashtbl.iter
    (fun skey (sp : pred) ->
      if sp.p_arity >= 4 then
        let elem_idx = sp.p_arity - 3 in
        Hashtbl.iter
          (fun tkey tri ->
            let tp = Hashtbl.find g.preds tkey in
            let ok_clause ((_, (c : A.clause)) : int * A.clause) =
              let hargs = head_args c in
              let plain_var i =
                match (List.nth hargs i).A.t with
                | A.Var v -> Some v
                | _ -> None
              in
              match
                ( plain_var elem_idx,
                  plain_var (sp.p_arity - 2),
                  plain_var (sp.p_arity - 1) )
              with
              | Some ev, Some _, Some _ ->
                  let calls =
                    List.concat_map (fun gl -> collect_calls gl []) c.A.body
                  in
                  let pcalls =
                    List.filter
                      (fun (n, args, _) ->
                        n = tp.p_name && List.length args = tp.p_arity)
                      calls
                  in
                  let other_tree =
                    List.exists
                      (fun (n, args, _) ->
                        match Hashtbl.find_opt tree_ri_tbl
                                (n, List.length args) with
                        | Some _ -> not (n = tp.p_name)
                        | None -> false)
                      calls
                  in
                  (not other_tree)
                  && (match pcalls with
                      | [ (_, pargs, _) ] -> (
                          match (List.nth pargs tri).A.t with
                          | A.Var v -> v = ev
                          | _ -> false)
                      | _ -> false)
              | _ -> false
            in
            if List.length sp.p_clauses = 1
               && List.for_all ok_clause sp.p_clauses
               && not (Hashtbl.mem step_tbl skey)
            then Hashtbl.replace step_tbl skey (tkey, elem_idx))
          tree_ri_tbl)
    g.preds;
  (* List helpers of a tree predicate: a single clause whose body is
     one foldl_list over the helper's list parameter with a tree step. *)
  let helper_tbl :
      ((string * int), (string * int) * int * (string * int)) Hashtbl.t =
    Hashtbl.create 8
  in
  Hashtbl.iter
    (fun hkey (hp : pred) ->
      match hp.p_clauses with
      | [ (_, (c : A.clause)) ] -> (
          match c.A.body with
          | [ { A.g =
                  A.Call ("foldl_list", [ clo; { A.t = A.Var lv; _ }; _; _ ]);
                _ } ] -> (
              let li =
                let r = ref None in
                List.iteri
                  (fun i (a : A.term) ->
                    match a.A.t with A.Var w when w = lv -> r := Some i | _ -> ())
                  (head_args c);
                !r
              in
              (match (li, pred_literal clo) with
              | Some li, Some (sname, extra) -> (
                  let skey = (sname, List.length extra + 4) in
                  match Hashtbl.find_opt step_tbl skey with
                  | Some (tkey, _) ->
                      Hashtbl.replace helper_tbl hkey (tkey, li, skey)
                  | None -> ())
              | _ -> ()))
          | _ -> ())
      | _ -> ())
    g.preds;
  (* Call graph and SCC. *)
  let edges_of key =
    let p = Hashtbl.find g.preds key in
    List.concat_map
      (fun (_, (c : A.clause)) ->
        List.fold_left
          (fun acc gl ->
            goal_calls ~meta:(fun k ->
                match Hashtbl.find_opt g.preds k with
                | Some pp -> pp.p_meta
                | None -> None)
              ~user_call:(fun a -> Hashtbl.mem g.preds ("call", a))
              ~neg:false gl acc)
          [] c.A.body)
      p.p_clauses
    |> List.filter_map (fun (n, a, neg, loc) ->
           if Hashtbl.mem g.preds (n, a) then Some ((n, a), neg, loc) else None)
  in
  let sccs =
    tarjan keys (fun k -> List.map (fun (t, neg, _) -> (t, neg)) (edges_of k))
  in
  let cyclic = ref false in
  (* A cyclic SCC is admitted only as one structurally decreasing tree
     predicate with its foldl_list steps/list helpers (IR-0); every
     other cycle keeps the existing located refusals. *)
  let tree_scc_tree comp =
    let trees = List.filter (fun k -> Hashtbl.mem tree_ri_tbl k) comp in
    match trees with
    | [ tk ] ->
        let ok k =
          k = tk
          || (match Hashtbl.find_opt helper_tbl k with
              | Some (hk, _, _) -> hk = tk
              | None -> (
                  match Hashtbl.find_opt step_tbl k with
                  | Some (hk, _) -> hk = tk
                  | None -> false))
        in
        if List.for_all ok comp then Some tk else None
    | _ -> None
  in
  let mark_tree_scc tk comp =
    let tp = Hashtbl.find g.preds tk in
    let ri = Hashtbl.find tree_ri_tbl tk in
    tp.p_tree <- true;
    tp.p_tree_arg <- ri;
    let tags =
      List.map
        (fun (_, (c : A.clause)) ->
          match (List.nth (head_args c) ri).A.t with
          | A.Atom a | A.Cmp (a, _) -> (
              match List.assoc_opt a d.schema with
              | Some ct -> Some ct.c_tag
              | None -> None)
          | _ -> None)
        tp.p_clauses
    in
    (match List.find_opt (fun t -> List.length (List.filter (fun t2 -> t2 = t) tags) > 1) tags with
    | Some _ ->
        err "CLOG-E3202" (snd (List.hd tp.p_clauses)).A.cloc
          (Printf.sprintf
             "tree predicate %s/%d repeats a constructor tag; each EFoldTree arm tag must be distinct once" tp.p_name tp.p_arity)
    | None -> ());
    List.iter
      (fun k ->
        if k <> tk then (
          (match Hashtbl.find_opt step_tbl k with
          | Some (hk, _) when hk = tk ->
              (Hashtbl.find g.preds k).p_step_tree <- Some tk
          | _ -> ());
          match Hashtbl.find_opt helper_tbl k with
          | Some (hk, li, _) when hk = tk ->
              (Hashtbl.find g.preds k).p_helper <- Some (tk, li)
          | _ -> ()))
      comp
  in
  List.iter
    (fun comp ->
      let self_loop =
        match comp with
        | [ k ] -> List.exists (fun (t, _, _) -> t = k) (edges_of k)
        | _ -> false
      in
      if List.length comp > 1 || self_loop then (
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
        match (neg_edge, if neg_edge then None else tree_scc_tree comp) with
        | false, Some tk -> mark_tree_scc tk comp
        | true, _ ->
            cyclic := true;
            err "CLOG-E3201" loc
              (Printf.sprintf
                 "non-stratified negation: {%s} depend on each other through \\+" names)
        | false, None ->
            cyclic := true;
            err "CLOG-E2815" loc
              (Printf.sprintf
                 "recursion among {%s}: CardaLog predicates must be statically \
                  terminating; recursion is not admitted"
                 names)))
    sccs;
  (* Per-clause checker context for tree descent, steps and meta goals,
     plus the static descent scan of each tree clause (field variables
     used directly, elements of subterm lists, conflicts). *)
  let setup_clause_cx cx (p : pred) (c : A.clause) =
    cx.cur_key <- Some (p.p_name, p.p_arity);
    let hargs = head_args c in
    cx.head_arg_vars <-
      List.map
        (fun (a : A.term) ->
          match a.A.t with
          | A.Var v when not (is_anon v) -> Some v
          | _ -> None)
        hargs;
    cx.head_vars <-
      List.fold_left (fun acc v -> SS.add v acc) SS.empty
        (List.filter (fun v -> not (is_anon v))
           (List.fold_left (fun acc a -> A.term_vars acc a) [] hargs));
    let var_at i =
      match (List.nth hargs i).A.t with A.Var v -> Some v | _ -> None
    in
    (match p.p_meta with
    | Some (mi, _) -> cx.meta_var <- var_at mi
    | None -> ());
    (match p.p_step_tree with
    | Some tk ->
        cx.step_tree <- Some tk;
        cx.step_elem <- var_at (p.p_arity - 3)
    | None -> ());
    if p.p_tree then (
      let ri = p.p_tree_arg in
      let key = (p.p_name, p.p_arity) in
      cx.tr_pred <- Some key;
      (* Field variables by declared schema kind: a bare recursive
         field is a direct child, list(Recursive) a child list; other
         fields are leaves and cannot be recursive call arguments. *)
      let direct_ok, list_ok =
        let d0 = ref SS.empty and l0 = ref SS.empty in
        let cname, fields =
          match (List.nth hargs ri).A.t with
          | A.Atom a -> (a, [])
          | A.Cmp (a, fs) -> (a, fs)
          | _ -> ("", [])
        in
        (match List.assoc_opt cname d.schema with
        | Some ct ->
            List.iter2
              (fun (f : A.term) (raw : A.term) ->
                match f.A.t with
                | A.Var v when not (is_anon v) -> (
                    match raw.A.t with
                    | A.Atom a when a = ct.c_type -> d0 := SS.add v !d0
                    | A.Cmp ("list", [ { A.t = A.Atom a; _ } ])
                      when a = ct.c_type ->
                        l0 := SS.add v !l0
                    | _ -> ())
                | _ -> ())
              fields ct.c_raw
        | None -> ());
        (!d0, !l0)
      in
      let elem_map = ref [] in
      let elems = ref SS.empty in
      List.iter
        (fun gl ->
          match gl.A.g with
          | A.Call ("list_elem", [ { A.t = A.Var fv; _ }; _; { A.t = A.Var ev; _ } ])
            when SS.mem fv list_ok ->
              elem_map := (ev, fv) :: !elem_map;
              elems := SS.add ev !elems
          | _ -> ())
        c.A.body;
      let direct = ref SS.empty in
      let list_fields = ref SS.empty in
      let descent_err loc =
        err "CLOG-E3202" loc
          ~help:"a tree-recursive call must pass a variable bound directly \
                 by a constructor field pattern of the tree head, or bound \
                 by list_elem/3 over such a field; see the declared \
                 recursive functor schema"
          (Printf.sprintf
             "recursive call in %s/%d violates strict subterm descent"
             p.p_name p.p_arity)
      in
      let check_arg loc args =
        match (List.nth args ri).A.t with
        | A.Var v when SS.mem v direct_ok -> direct := SS.add v !direct
        | A.Var v -> (
            match List.assoc_opt v !elem_map with
            | Some fv -> list_fields := SS.add fv !list_fields
            | None -> descent_err loc)
        | _ -> descent_err loc
      in
      let rec scan nested (gl : A.goal) =
        match gl.A.g with
        | A.Call (n, args) ->
            let arity = List.length args in
            if (n, arity) = key then (
              if nested then
                err "CLOG-E3202" gl.A.gloc
                  "a tree-recursive call cannot appear under \\+, ; or an \
                   aggregate; recursion happens only through the \
                   EFoldTree arms (direct fields, foldl_list steps and \
                   list helpers)"
              else check_arg gl.A.gloc args)
            else if n = "call" then (
              match args with
              | h :: rest -> (
                  match pred_literal h with
                  | Some (cn, extra) when (cn, List.length extra + List.length rest) = key ->
                      if nested then descent_err gl.A.gloc
                      else check_arg gl.A.gloc (extra @ rest)
                  | _ -> ())
              | [] -> ())
            else if n = "foldl_list" then (
              match args with
              | [ clo; lv; _; _ ] -> (
                  match (pred_literal clo, lv.A.t) with
                  | Some (sn, extra), A.Var v
                    when (match pred_of_key (sn, List.length extra + 4) with
                        | Some spp -> spp.p_step_tree = Some key
                        | None -> false) ->
                      if SS.mem v list_ok then
                        list_fields := SS.add v !list_fields
                      else descent_err gl.A.gloc
                  | _ -> ())
              | _ -> ())
            else (
              match pred_of_key (n, arity) with
              | Some hp -> (
                  match hp.p_helper with
                  | Some (hk, li) when hk = key ->
                      (match (List.nth args li).A.t with
                      | A.Var v when SS.mem v list_ok ->
                          list_fields := SS.add v !list_fields
                      | _ -> descent_err gl.A.gloc)
                  | _ -> ())
              | None -> ())
        | A.Not gs -> List.iter (scan true) gs
        | A.Or (a, b) ->
            List.iter (scan true) a;
            List.iter (scan true) b
        | A.Aggregate (_, _, gs, _) -> List.iter (scan true) gs
        | _ -> ()
      in
      List.iter (scan false) c.A.body;
      SS.iter
        (fun v ->
          if SS.mem v !list_fields then
            err "CLOG-E3202" c.A.cloc
              (Printf.sprintf
                 "tree field variable %s is used both as a direct child \
                  and as a child list in %s/%d; split it into two fields"
                 v p.p_name p.p_arity))
        !direct;
      cx.tr_direct <- !direct;
      cx.tr_elems <- !elems)
  in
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
              let cx = mk_cx d (Hashtbl.create 8) in
              setup_clause_cx cx p c;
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
  (* BF-5 deferred validation: every (step, tree, j, k) link relied on
     by a step clause must be supplied unchanged at each tree fold site,
     transitively through list helpers (tree head variable -> helper
     parameter -> step closure extra -> recursive call argument). *)
  let tree_in_err loc msg =
    err "CLOG-E3202" loc
      ~help:"EFoldTree recursion carries the tree predicate's other `in` \
             arguments unchanged from the clause head; compute derived \
             values outside the recursive call"
      msg
  in
  List.iter
    (fun (skey, tkey, j, k) ->
      List.iter
        (fun (site : tree_fold_site) ->
          if site.tf_tree = tkey && site.tf_step = skey then
            let ok =
              match
                ( List.nth_opt site.tf_head_arg_vars j,
                  List.nth_opt site.tf_extra k )
              with
              | Some (Some hv), Some ({ A.t = A.Var v; _ } : A.term) ->
                  v = hv && not (is_anon v)
              | _ -> false
            in
            if not ok then
              tree_in_err site.tf_loc
                (Printf.sprintf
                   "tree fold step %s/%d modifies non-tree `in` argument \
                    %d of %s/%d: the fold must pass the exact head \
                    parameter variable as closure argument %d"
                   (fst skey) (snd skey) (j + 1) (fst tkey) (snd tkey)
                   (k + 1)))
        !(g.tree_fold_sites);
      List.iter
        (fun (site : tree_helper_fold_site) ->
          if site.thf_tree = tkey && site.thf_step = skey then
            let call_sites =
              List.filter
                (fun (cs : tree_helper_site) ->
                  cs.th_tree = tkey && cs.th_helper = site.thf_helper)
                !(g.tree_helper_sites)
            in
            if call_sites <> [] then
              let khs =
                match List.nth_opt site.thf_extra k with
                | Some ({ A.t = A.Var v; _ } : A.term)
                  when not (is_anon v) ->
                    List.filter_map
                      (fun (i, hav) -> if hav = Some v then Some i else None)
                      (List.mapi (fun i hav -> (i, hav))
                         site.thf_head_arg_vars)
                | _ -> []
              in
              (match khs with
               | [] ->
                   tree_in_err site.thf_loc
                     (Printf.sprintf
                        "tree list helper %s/%d modifies non-tree `in` \
                         argument %d of %s/%d: its fold must pass its \
                         exact head parameter variable as closure \
                         argument %d to step %s/%d"
                         (fst site.thf_helper) (snd site.thf_helper)
                         (j + 1) (fst tkey) (snd tkey) (k + 1)
                         (fst skey) (snd skey))
               | _ ->
                   List.iter
                     (fun (cs : tree_helper_site) ->
                       let ok =
                         List.exists
                           (fun kh ->
                             match
                               ( List.nth_opt cs.th_head_arg_vars j,
                                 List.nth_opt cs.th_args kh )
                             with
                             | Some (Some hv),
                               Some ({ A.t = A.Var v; _ } : A.term) ->
                                 v = hv && not (is_anon v)
                             | _ -> false)
                           khs
                       in
                       if not ok then
                         tree_in_err cs.th_loc
                           (Printf.sprintf
                              "tree list helper call modifies non-tree \
                               `in` argument %d of %s/%d: the call must \
                               pass the exact head parameter variable \
                               unchanged"
                              (j + 1) (fst tkey) (snd tkey)))
                     call_sites))
        !(g.tree_helper_fold_sites))
    (List.sort_uniq compare !(g.tree_step_links));
  (* Meta-predicate registrations: the concrete predicate's output must
     not be captured by a closure argument. *)
  List.iter
    (fun (_loc, hkey, cp, extra_len) ->
      (match
         List.find_opt
           (fun (k, flags) -> k = hkey && List.length flags = cp.p_arity - extra_len)
           !(g.meta_calls)
       with
      | Some (_, flags) ->
          List.iteri
            (fun idx bound_before ->
              let pos = extra_len + idx in
              if (not bound_before) && pos < cp.p_arity then
                cp.p_modes.(pos) <- Out)
            flags
      | None -> ());
      let outs =
        Array.fold_left (fun n m -> if m = Out then n + 1 else n) 0 cp.p_modes
      in
      if outs > 1 then
        err "CLOG-E3107" _loc
          (Printf.sprintf
             "concrete predicate %s/%d used through a meta-predicate has %d output arguments; at most one is supported"
             cp.p_name cp.p_arity outs)
      else if outs = 1 && cp.p_semidet then
        (* The concrete predicate's clause walk ran before its output
           mode was assignable through the meta call, so its semidet
           flag is not reliable evidence here; the specialized clone
           fails closed at the call site instead. *)
        ())
    !(g.meta_regs);
  List.iter
    (fun (loc, _hkey, cp, extra_len) ->
      let oi =
        let r = ref None in
        Array.iteri (fun i m -> if m = Out then r := Some i) cp.p_modes;
        !r
      in
      match oi with
      | Some oi when oi < extra_len ->
          err "CLOG-E2813" loc
            (Printf.sprintf
               "meta-predicate argument: the output argument of %s/%d is captured by a closure argument; pass the output through the called arguments instead" cp.p_name cp.p_arity)
      | _ -> ())
    !(g.meta_regs);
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
