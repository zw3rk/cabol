(** LinAda checker: nominal types + linear ownership ([Theta]/[Beta])
    in a single threaded pass.

    Diagnostics (first error raised as [Refuse]):
    - [LINA-E-LIN01] use-after-move / move-while-borrowed
    - [LINA-E-LIN02] linear dropped at scope exit / discarded value
    - [LINA-E-LIN03] undischarged linear handle at return / fallthrough
    - [LINA-E-LIN04] branch disagreement or conditional RHS move (&&/||)
    - [LINA-E-LIN05] move of an outer linear var inside [for]
    - [LINA-E-LIN06] entrypoint/fn capability signature violation
    - [LINA-E-LIN07] [:=] on non-mut-copy, or moving a borrow param
    - [LINA-E-LIN08] partial move ([r.f] with non-Copy field)
    - [LINA-E-LINEAR-CONTAINER] Linear/Affine inside List/Map
    - [LINA-E-PURP01] purpose-illegal capability use (incl. [own_policy])
    - [LINA-E-PARAM01] non-Copy script param
    - [LINA-E-TYPE01] nominal type mismatch / unknown / non-exhaustive
    - [LINA-E-CODEC] schema cycle/depth/size/BLS-in-Data refusals
    - [LINA-E-RESERVED] reserved identifier prefixes
    - [LINA-E-LIT] oversized integer literal *)
open Linada_ast

let fail code span msg = Linada_ast.refuse code span msg
let fail_ex ?help ?related code span msg = Linada_ast.refuse ?help ?related code span msg
let suggest = Cabol_backend.Diagnostic_suggest.format_unknown

let reserved_prefixes = [ "cir_"; "cirjoin_"; "ln_"; "linada$"; "lina$" ]

let check_reserved span what name =
  if
    List.exists
      (fun pre ->
        let n = String.length pre in
        String.length name >= n && String.sub name 0 n = pre)
      reserved_prefixes
  then
    fail "LINA-E-RESERVED" span
      (Printf.sprintf "%s '%s' uses a reserved prefix (cir_/cirjoin_/ln_/linada$/lina$)"
         what name)

let capabilities = [ "OwnInput"; "MintAuth"; "ThreadToken"; "LinearValue" ]
let is_capability n = List.mem n capabilities

type ('a, 'b) either = Left of 'a | Right of 'b

type ctx = {
  types : (string, type_decl) Hashtbl.t;
  fns : (string, fn_decl) Hashtbl.t;
  fn_names : string list;
  purpose : string;
  ret_ty : ty;
  in_entry : bool;
  (** N6: allowed purpose set per helper [fn], computed by
      fixpoint propagation of callee constraints before checking. *)
  fn_allowed : (string, string list) Hashtbl.t;
}

type varkind = KCopy | KMove | KBorrow of string | KMut

type entry_v = {
  v_id : int;
  v_ty : ty;
  v_kind : varkind;
  v_span : span;
  v_depth : int;
}

(** Theta entries carry the unique binder [v_id] (never the raw
    surface name): shadowing a name can therefore never hide a live
    linear binding from scope-exit / return checks (C1). *)
type state = {
  env : (string * entry_v) list;
  theta : (int * string * span) list;
  (* Wave P1: first move/consume site per binder id, for dual-site
      [LINA-E-LIN01] diagnostics. *)
  moved_at : (int * string * span) list;
  borrows : (string * span) list;
  for_depth : int;
}

let id_counter = ref 0
let fresh_id () = incr id_counter; !id_counter
let theta_ids st = List.map (fun (id, _, _) -> id) st.theta
let theta_mem st id = List.exists (fun (tid, _, _) -> tid = id) st.theta
let env_entry_of_id st id =
  match List.find_opt (fun (_, en) -> en.v_id = id) st.env with
  | Some (_, en) -> Some en
  | None -> None

type outcome =
  | Returned
  | Diverged
  | Fell of ty

let never_ty = TNamed "__never"
let tx_ty = TNamed "__tx"

let rec resolve_alias ctx = function
  | TNamed n as t -> (
      match Hashtbl.find_opt ctx.types n with
      | Some { d_kind = DAlias { aliased; _ }; _ } ->
          resolve_alias ctx aliased
      | _ -> t)
  | TBorrow t -> TBorrow (resolve_alias ctx t)
  | TList t -> TList (resolve_alias ctx t)
  | TOption t -> TOption (resolve_alias ctx t)
  | TMap (a, b) -> TMap (resolve_alias ctx a, resolve_alias ctx b)
  | TTuple ts -> TTuple (List.map (resolve_alias ctx) ts)
  | t -> t

let decl_of ctx span n =
  match Hashtbl.find_opt ctx.types n with
  | Some d -> d
  | None ->
      let known = Hashtbl.fold (fun k _ acc -> k :: acc) ctx.types []
        @ [ "Int"; "Bool"; "Bytes"; "Pkh"; "PolicyId"; "ScriptHash"; "Hash32";
            "AssetName"; "TokenName"; "Posix"; "Lovelace"; "Bps"; "Unit" ]
        @ capabilities in
      let msg, help = suggest ~kind:"type" ~name:n known in
      fail_ex "LINA-E-TYPE01" span msg ?help

let cap_rank = function CapCopy -> 0 | CapAffine -> 1 | CapLinear -> 2
let cap_of_rank = function 2 -> CapLinear | 1 -> CapAffine | _ -> CapCopy

let rec cls_of_ty ctx span ty =
  cls_of_ty_aux ctx span [] ty

and cls_of_ty_aux ctx span visited = function
  | TBorrow _ -> CapCopy
  | TNamed n ->
      if is_capability n then CapLinear
      else if n = "__never" || n = "__tx" then CapCopy
      else if List.mem n visited then CapCopy
      else begin
        let d = decl_of ctx span n in
        match d.d_kind with
        | DOpaque -> CapCopy
        | DAlias { aliased; _ } -> cls_of_ty_aux ctx span (n :: visited) aliased
        | DRecord { fields; cap; _ } ->
            (* C3(2): effective class is max(declared, fields) so an
               [affine] declaration cannot launder a Linear field. *)
            cap_of_rank
              (List.fold_left
                 (fun acc f ->
                   max acc
                     (cap_rank (cls_of_ty_aux ctx span (n :: visited) f.f_ty)))
                 (match cap with Some c -> cap_rank c | None -> 0)
                 fields)
        | DVariant { arms; cap } ->
            cap_of_rank
              (List.fold_left
                 (fun acc a ->
                   List.fold_left
                     (fun acc f ->
                       max acc
                         (cap_rank
                            (cls_of_ty_aux ctx span (n :: visited) f.f_ty)))
                     acc a.a_fields)
                 (match cap with Some c -> cap_rank c | None -> 0)
                 arms)
      end
  | TList t | TOption t -> cls_of_ty_aux ctx span visited t
  | TMap (a, b) ->
      cap_of_rank
        (max
           (cap_rank (cls_of_ty_aux ctx span visited a))
           (cap_rank (cls_of_ty_aux ctx span visited b)))
  | TTuple ts ->
      cap_of_rank
        (List.fold_left
           (fun acc t -> max acc (cap_rank (cls_of_ty_aux ctx span visited t)))
           0 ts)
  | _ -> CapCopy

let rec equal_ty ctx a b =
  let a = resolve_alias ctx a and b = resolve_alias ctx b in
  match (a, b) with
  | TBorrow x, TBorrow y -> equal_ty ctx x y
  | TList x, TList y -> equal_ty ctx x y
  | TOption x, TOption y -> equal_ty ctx x y
  | TMap (x1, y1), TMap (x2, y2) -> equal_ty ctx x1 x2 && equal_ty ctx y1 y2
  | TTuple xs, TTuple ys ->
      List.length xs = List.length ys && List.for_all2 (equal_ty ctx) xs ys
  | TNamed x, TNamed y -> x = y
  | _ -> a = b (* structural builtins compare equal *)

(** N1/N2: does [ty] contain a [TBorrow] anywhere (through named
    records/variants/aliases)? *)
let rec contains_borrow_ty ctx ty =
  contains_borrow_ty_aux ctx [] ty

and contains_borrow_ty_aux ctx visited = function
  | TBorrow _ -> true
  | TList t | TOption t -> contains_borrow_ty_aux ctx visited t
  | TMap (a, b) ->
      contains_borrow_ty_aux ctx visited a || contains_borrow_ty_aux ctx visited b
  | TTuple ts -> List.exists (contains_borrow_ty_aux ctx visited) ts
  | TNamed n ->
      if List.mem n visited then false
      else begin
        match Hashtbl.find_opt ctx.types n with
        | Some { d_kind = DAlias { aliased; _ }; _ } ->
            contains_borrow_ty_aux ctx (n :: visited) aliased
        | Some { d_kind = DRecord { fields; _ }; _ } ->
            List.exists
              (fun f -> contains_borrow_ty_aux ctx (n :: visited) f.f_ty)
              fields
        | Some { d_kind = DVariant { arms; _ }; _ } ->
            List.exists
              (fun a ->
                List.exists
                  (fun f -> contains_borrow_ty_aux ctx (n :: visited) f.f_ty)
                  a.a_fields)
              arms
        | _ -> false
      end
  | _ -> false

(** N1: [Data]/[TOpaque] unification is only sound for strictly
    Copy, non-borrow types; a Linear/Affine/borrow value unified
    with [Data] would be silently dropped/forged. *)
let is_data_shaped ctx span ty =
  let shaped =
    match resolve_alias ctx ty with
    | TOpaque -> true
    | TList _ | TOption _ | TMap _ | TTuple _ -> true
    | TNamed n -> (
        match Hashtbl.find_opt ctx.types n with
        | Some { d_kind = DRecord _; _ } -> true
        | Some { d_kind = DVariant _; _ } -> true
        | Some { d_kind = DOpaque; _ } -> true
        | _ -> false)
    | _ -> false
  in
  shaped
  && cls_of_ty ctx span ty = CapCopy
  && not (contains_borrow_ty ctx ty)

let rec unify ctx span expected actual =
  if equal_ty ctx expected actual then ()
  else begin
    let e = resolve_alias ctx expected and a = resolve_alias ctx actual in
    let ok =
      match (e, a) with
      | _, TNamed "__never" -> true
      | TNamed "__never", _ -> true
      | TBorrow x, TBorrow y -> (try unify ctx span x y; true with Refuse _ -> false)
      | TBorrow x, y ->
          cls_of_ty ctx span x = CapCopy
          && (try unify ctx span x y; true with Refuse _ -> false)
      | x, TBorrow y ->
          cls_of_ty ctx span x = CapCopy
          && (try unify ctx span x y; true with Refuse _ -> false)
      | TOpaque, y -> is_data_shaped ctx span y
      | x, TOpaque -> is_data_shaped ctx span x
      | _ -> is_int_like e && is_int_like a
    in
    if not ok then
      fail "LINA-E-TYPE01" span
        (Printf.sprintf "type mismatch: expected %s, got %s"
           (string_of_ty expected) (string_of_ty actual))
  end

(** Literal widening: a Bytes-valued literal may stand where any
    bytes-like type is expected (checked at the use site). *)
let unify_arg ctx span expected actual actual_expr =
  let lit_bytes =
    match actual_expr.e_kind with
    | EHex _ | EStr _ -> true
    | _ -> false
  in
  if lit_bytes && is_bytes_like (resolve_alias ctx expected) then ()
  else unify ctx span expected actual

let unwrap_borrow = function TBorrow t -> t | t -> t

let unwrap_borrow_ty ctx ty = resolve_alias ctx (unwrap_borrow (resolve_alias ctx ty))

(* ---------- schema validation ---------- *)

let check_container_elems ctx span =
  let rec go ty =
    match ty with
    | TOption t -> go t (* cls(Option<T>) = cls(T): tracked, not banned *)
    | TList t ->
        if cls_of_ty ctx span t <> CapCopy then
          fail "LINA-E-LINEAR-CONTAINER" span
            (Printf.sprintf
               "Linear/Affine element %s inside %s is refused in v1 (LINA-E-LINEAR-CONTAINER)"
               (string_of_ty t) (string_of_ty ty));
        go t
    | TMap (k, v) ->
        List.iter
          (fun t ->
            if cls_of_ty ctx span t <> CapCopy then
              fail "LINA-E-LINEAR-CONTAINER" span
                (Printf.sprintf
                   "Linear/Affine element %s inside %s is refused in v1 (LINA-E-LINEAR-CONTAINER)"
                   (string_of_ty t) (string_of_ty ty)))
          [ k; v ];
        go k; go v
    | TBorrow t -> go t
    | TTuple ts -> List.iter go ts
    | _ -> ()
  in
  go

(** Expand a type counting nodes: depth <= 16, expanded nodes <= 1024,
    named-type cycles refused. [root] names are pre-seeded visited. *)
let expand_validate ctx span root_names ty =
  let budget = ref 1024 in
  let rec go visited depth ty =
    decr budget;
    if !budget < 0 then
      fail "LINA-E-CODEC" span
        "expanded schema exceeds 1024 nodes (exponential DAG schema refused)";
    if depth > 16 then
      fail "LINA-E-CODEC" span "schema nesting depth exceeds 16";
    match ty with
    | TNamed n ->
        if is_capability n then ()
        else if List.mem n visited then
          fail "LINA-E-CODEC" span
            (Printf.sprintf "recursive schema through type '%s' refused" n)
        else begin
          let d = decl_of ctx span n in
          let visited = n :: visited in
          (match d.d_kind with
          | DRecord { fields; _ } ->
              List.iter (fun f -> go visited (depth + 1) f.f_ty) fields
          | DVariant { arms; _ } ->
              List.iter
                (fun a -> List.iter (fun f -> go visited (depth + 1) f.f_ty) a.a_fields)
                arms
          | DAlias { aliased; _ } -> go visited (depth + 1) aliased
          | DOpaque -> ())
        end
    | TList t | TOption t -> go visited (depth + 1) t
    | TMap (a, b) -> go visited (depth + 1) a; go visited (depth + 1) b
    | TTuple ts -> List.iter (go visited (depth + 1)) ts
    | TBorrow t -> go visited depth t
    | _ -> ()
  in
  go root_names 0 ty

let rec check_bls_in_data ctx span ~in_data ty =
  match resolve_alias ctx ty with
  | (TBlsG1 | TBlsG2 | TBlsMl) as t ->
      if in_data then
        fail "LINA-E-CODEC" span
          (Printf.sprintf "BLS type %s is refused in a Data position"
             (string_of_ty t))
  | TList t | TOption t -> check_bls_in_data ctx span ~in_data t
  | TMap (a, b) ->
      check_bls_in_data ctx span ~in_data a;
      check_bls_in_data ctx span ~in_data b
  | TTuple ts -> List.iter (check_bls_in_data ctx span ~in_data) ts
  | TBorrow t -> check_bls_in_data ctx span ~in_data t
  | TNamed n -> (
      (* resolved aliases already unfolded; records/variants are
         validated per-declaration in data position at registration *)
      match Hashtbl.find_opt ctx.types n with
      | Some { d_kind = DRecord { fields; _ }; _ } when in_data ->
          List.iter
            (fun f -> check_bls_in_data ctx span ~in_data:true f.f_ty)
            fields
      | Some { d_kind = DVariant { arms; _ }; _ } when in_data ->
          List.iter
            (fun a ->
              List.iter
                (fun f -> check_bls_in_data ctx span ~in_data:true f.f_ty)
                a.a_fields)
            arms
      | _ -> ())
  | _ -> ()

(** C2: [&T] is strictly non-escaping. A borrow type may never occur
    in a first-class position (record/variant field, alias target,
    container element, tuple element, fn return, decode target);
    it is only legal as a [&param] or a direct [&var] alias binding,
    both handled outside [wellformed_ty]. *)
let forbid_borrow_ty span ty =
  let rec go = function
    | TBorrow _ ->
        fail "LINA-E-LIN06" span
          "borrow type &T is not a first-class type (LINA-E-LIN06): \
           borrows may only appear as &parameters or direct &var aliases"
    | TList t | TOption t -> go t
    | TMap (a, b) -> go a; go b
    | TTuple ts -> List.iter go ts
    | _ -> ()
  in
  go ty

let wellformed_ty ctx span ~in_data ty =
  expand_validate ctx span [] ty;
  check_container_elems ctx span ty;
  check_bls_in_data ctx span ~in_data ty;
  forbid_borrow_ty span ty;
  (* C3(6): a Data position can never forge a capability or any
     non-Copy (Linear/Affine) value out of untrusted bytes. *)
  if in_data && cls_of_ty ctx span ty <> CapCopy then
    fail "LINA-E-CODEC" span
      (Printf.sprintf
         "type %s is not Copy and is refused in a Data position \
          (LINA-E-CODEC): capabilities (OwnInput/MintAuth/ThreadToken/\
          LinearValue) and Linear/Affine types cannot be decoded or \
          stored as data"
         (string_of_ty ty));
  (* unknown named types *)
  let rec unknown = function
    | TNamed n ->
        if not (is_capability n) && not (Hashtbl.mem ctx.types n) then
          fail "LINA-E-TYPE01" span ("unknown type '" ^ n ^ "'")
    | TList t | TOption t | TBorrow t -> unknown t
    | TMap (a, b) -> unknown a; unknown b
    | TTuple ts -> List.iter unknown ts
    | _ -> ()
  in
  unknown ty

(* ---------- state ---------- *)

let empty_state = { env = []; theta = []; moved_at = []; borrows = []; for_depth = 0 }

let lookup st name = List.assoc_opt name st.env

let theta_names st = List.map (fun (_, n, _) -> n) st.theta

let bind_var st ~name ~ty ~kind ~span =
  check_reserved span "variable" name;
  (* C1: rebinding a name whose current binding is still live in
     theta (an undischarged Linear/Affine handle) would silently
     drop that handle; refuse the shadow outright. *)
  (match lookup st name with
  | Some old when theta_mem st old.v_id ->
      fail "LINA-E-LIN02" span
        (Printf.sprintf
           "binding '%s' shadows a live linear handle that has not been \
            discharged (LINA-E-LIN02); consume it (settle_*/authorize_*/\
            continue_state/reject) before rebinding the name"
           name)
  | _ -> ());
  let entry =
    { v_id = fresh_id (); v_ty = ty; v_kind = kind; v_span = span;
      v_depth = st.for_depth }
  in
  let st = { st with env = (name, entry) :: List.remove_assoc name st.env } in
  match kind with
  | KMove -> { st with theta = (entry.v_id, name, span) :: st.theta }
  | _ -> st

let check_dup_binders span what names =
  let rec go seen = function
    | [] -> ()
    | n :: rest ->
        if List.mem n seen then
          fail "LINA-E-DUP" span
            (Printf.sprintf "duplicate binder '%s' in %s (LINA-E-DUP)" n what);
        go (n :: seen) rest
  in
  go [] names

(* Wave P1: dual-site [LINA-E-LIN01] — primary at the second use,
    [~related] at the first move/borrow, plus [&x] borrow help. *)
let moved_related st id =
  match List.find_opt (fun (mid, _, _) -> mid = id) st.moved_at with
  | Some (_, _, msp) ->
      [ { Cabol_backend.Diagnostic.loc = msp; message = "first moved or consumed here" } ]
  | None -> []

let fail_use_after_move st en name span =
  fail_ex "LINA-E-LIN01" span
    (Printf.sprintf "'%s' was already moved or consumed (LINA-E-LIN01)" name)
    ~related:(moved_related st en.v_id)
    ~help:(Printf.sprintf
             "if you only need to read '%s', borrow it with &%s instead of moving it; a linear value can be moved exactly once"
             name name)

let use_move _ctx st name span =
  match lookup st name with
  | None ->
      let msg, help = suggest ~kind:"variable" ~name (List.map fst st.env) in
      fail_ex "LINA-E-TYPE01" span msg ?help
  | Some en -> (
      match en.v_kind with
      | KMove ->
          if en.v_depth < st.for_depth then
            fail "LINA-E-LIN05" span
              (Printf.sprintf
                 "cannot move outer linear variable '%s' inside a for fold (LINA-E-LIN05); borrow it instead"
                 name);
          (match List.find_opt (fun (bn, _) -> bn = name) st.borrows with
           | Some (_, bsp) ->
               fail_ex "LINA-E-LIN01" span
                 (Printf.sprintf
                    "cannot move '%s' while it is borrowed (LINA-E-LIN01)" name)
                 ~related:[ { Cabol_backend.Diagnostic.loc = bsp;
                              message = Printf.sprintf "'%s' is borrowed here" name } ]
                 ~help:(Printf.sprintf
                          "move '%s' only after the &%s borrow ends, or keep using the borrow instead of moving"
                          name name)
           | None -> ());
          if not (theta_mem st en.v_id) then fail_use_after_move st en name span;
          { st with
            theta = List.filter (fun (tid, _, _) -> tid <> en.v_id) st.theta;
            moved_at = (en.v_id, name, span) :: st.moved_at }
      | KBorrow src ->
          fail_ex "LINA-E-LIN01" span
            (Printf.sprintf
               "cannot move through borrow '%s' (LINA-E-LIN01)" name)
            ~related:[ { Cabol_backend.Diagnostic.loc = en.v_span;
                         message = Printf.sprintf "'%s' is a borrow of '%s' here" name src } ]
            ~help:(Printf.sprintf "borrowed values are read through &%s; move '%s' itself, not the borrow" src src)
      | KCopy | KMut -> st)

let use_read _ctx st name span =
  match lookup st name with
  | None ->
      let msg, help = suggest ~kind:"variable" ~name (List.map fst st.env) in
      fail_ex "LINA-E-TYPE01" span msg ?help
  | Some en -> (
      match en.v_kind with
      | KMove ->
          if not (theta_mem st en.v_id) then fail_use_after_move st en name span;
          st
      | _ -> st)

let is_reject_call = function
  | { e_kind = ECall ({ e_kind = EVar "reject"; _ }, _); _ } -> true
  | _ -> false

let check_int_bits span z =
  if Z.numbits z > 256 then
    fail "LINA-E-LIT" span "integer literal exceeds 256 bits (LINA-E-LIT)"

(** N3: an expression-position [EIf] may not contain [return]
    anywhere (only [reject] divergence or fall-through), since
    lowering could otherwise swallow the returned value. *)
let rec expr_contains_return e =
  match e.e_kind with
  | EIf (_, t, el) ->
      List.exists stmt_contains_return (t @ el)
  | EField (b, _) -> expr_contains_return b
  | ECall (f, args) ->
      expr_contains_return f || List.exists expr_contains_return args
  | EBinop (_, a, b) -> expr_contains_return a || expr_contains_return b
  | EUnop (_, a) -> expr_contains_return a
  | EListLit xs | ETupleLit xs -> List.exists expr_contains_return xs
  | ESome x | EDecode (_, x) -> expr_contains_return x
  | ERecordLit (_, fs) ->
      List.exists (fun (_, x) -> expr_contains_return x) fs
  | _ -> false

and stmt_contains_return s =
  match s.s_kind with
  | SReturn _ -> true
  | SLet { value; _ } | SDestructure { value; _ } | SRequire value
  | SAssign (_, value) | SExpr value ->
      expr_contains_return value
  | SIf (c, t, el) ->
      expr_contains_return c
      || List.exists stmt_contains_return t
      || (match el with Some el -> List.exists stmt_contains_return el | None -> false)
  | SMatch (scrut, arms) ->
      expr_contains_return scrut
      || List.exists
           (fun a -> List.exists stmt_contains_return a.ma_body)
           arms
  | SFor (_, coll, body) ->
      expr_contains_return coll || List.exists stmt_contains_return body

(** R1: an expression-position [EIf] returns no updated env, so an
    [SAssign] to a variable bound outside the [EIf] would be silently
    dropped at lowering. Detect assignments to names not shadowed by
    an inner binding earlier in the enclosing branch block. *)
let rec expr_contains_outer_assign shadowed e =
  match e.e_kind with
  | EIf (_, t, el) ->
      block_contains_outer_assign shadowed t
      || block_contains_outer_assign shadowed el
  | EField (b, _) -> expr_contains_outer_assign shadowed b
  | ECall (f, args) ->
      expr_contains_outer_assign shadowed f
      || List.exists (expr_contains_outer_assign shadowed) args
  | EBinop (_, a, b) ->
      expr_contains_outer_assign shadowed a
      || expr_contains_outer_assign shadowed b
  | EUnop (_, a) -> expr_contains_outer_assign shadowed a
  | EListLit xs | ETupleLit xs ->
      List.exists (expr_contains_outer_assign shadowed) xs
  | ESome x | EDecode (_, x) -> expr_contains_outer_assign shadowed x
  | ERecordLit (_, fs) ->
      List.exists (fun (_, x) -> expr_contains_outer_assign shadowed x) fs
  | _ -> false

and stmt_contains_outer_assign shadowed s =
  match s.s_kind with
  | SAssign (n, e) ->
      (not (List.mem n shadowed)) || expr_contains_outer_assign shadowed e
  | SLet { value; _ } | SDestructure { value; _ } | SRequire value
  | SReturn value | SExpr value ->
      expr_contains_outer_assign shadowed value
  | SIf (c, t, el) ->
      expr_contains_outer_assign shadowed c
      || block_contains_outer_assign shadowed t
      || (match el with
          | Some el -> block_contains_outer_assign shadowed el
          | None -> false)
  | SMatch (scrut, arms) ->
      expr_contains_outer_assign shadowed scrut
      || List.exists
           (fun a ->
             block_contains_outer_assign (a.ma_binders @ shadowed) a.ma_body)
           arms
  | SFor (var, coll, body) ->
      expr_contains_outer_assign shadowed coll
      || block_contains_outer_assign (var :: shadowed) body

and block_contains_outer_assign shadowed = function
  | [] -> false
  | s :: rest ->
      let shadowed' =
        match s.s_kind with
        | SLet { name; _ } -> name :: shadowed
        | SDestructure { binders; _ } -> List.map snd binders @ shadowed
        | _ -> shadowed
      in
      stmt_contains_outer_assign shadowed s
      || block_contains_outer_assign shadowed' rest

type mode = Mov | Read

let rec check_expr ctx st e mode =
  match e.e_kind with
  | EInt z -> check_int_bits e.e_span z; (st, TInt)
  | EHex s ->
      if String.length s mod 2 = 0 then (st, TBytes)
      else begin
        check_int_bits e.e_span (Z.of_string_base 16 s);
        (st, TInt)
      end
  | EStr _ -> (st, TBytes)
  | EBool _ -> (st, TBool)
  | ENone _ -> (st, TOption TOpaque)
  | ESome x ->
      let (s, t) = check_expr ctx st x Mov in
      forbid_borrow_ty e.e_span (TOption t);
      (s, TOption t)
  | EVar n -> (
      if n = "tx" && lookup st n = None then (st, tx_ty)
      else
        match lookup st n with
        | None -> (
            let hits =
              Hashtbl.fold
                (fun vn d acc ->
                  match d.d_kind with
                  | DVariant { arms; _ } ->
                      List.map (fun _ -> vn)
                        (List.filter
                           (fun a -> a.a_name = n && a.a_fields = [])
                           arms)
                      @ acc
                  | _ -> acc)
                ctx.types []
            in
            (match hits with
            | [ vn ] -> (st, TNamed vn)
            | [] ->
                fail "LINA-E-TYPE01" e.e_span ("unknown variable '" ^ n ^ "'")
            | _ ->
                fail "LINA-E-TYPE01" e.e_span
                  ("ambiguous variant constructor '" ^ n ^ "'")))
        | Some en -> (
            match en.v_kind with
            | KBorrow _ -> (st, TBorrow en.v_ty)
            | KMove ->
                let s =
                  match mode with
                  | Mov -> use_move ctx st n e.e_span
                  | Read -> use_read ctx st n e.e_span
                in
                (s, en.v_ty)
            | KCopy | KMut -> (st, en.v_ty)))
  | EListLit xs ->
      let (s, elem) =
        List.fold_left
          (fun (s, acc) x ->
            let (s, t) = check_expr ctx s x Mov in
            (match acc with
            | None -> (s, Some t)
            | Some et ->
                unify ctx x.e_span et t;
                (s, Some et)))
          (st, None) xs
      in
      (match elem with
      | None -> (s, TList TOpaque)
      | Some et ->
          forbid_borrow_ty e.e_span (TList et);
          if cls_of_ty ctx e.e_span et <> CapCopy then
            fail "LINA-E-LINEAR-CONTAINER" e.e_span
              "Linear/Affine element in list literal refused (LINA-E-LINEAR-CONTAINER)";
          (s, TList et))
  | ETupleLit xs ->
      let (s, ts) =
        List.fold_left
          (fun (s, acc) x ->
            let (s, t) = check_expr ctx s x Mov in
            (s, t :: acc))
          (st, []) xs
      in
      let ts = List.rev ts in
      List.iter (forbid_borrow_ty e.e_span) ts;
      if ts = [] then (s, TUnit) else (s, TTuple ts)
  | ERecordLit (name, fields) ->
      let d = decl_of ctx e.e_span name in
      (match d.d_kind with
      | DRecord { fields = decl_fields; _ } ->
          let decl_names = List.map (fun f -> f.f_name) decl_fields in
          let given = List.map fst fields in
          if List.sort String.compare decl_names <> List.sort String.compare given then
            fail "LINA-E-TYPE01" e.e_span
              (Printf.sprintf
                 "record '%s' literal fields [%s] do not match declaration [%s]"
                 name
                 (String.concat ", " given)
                 (String.concat ", " decl_names));
          let s =
            List.fold_left
              (fun s (fname, fx) ->
                let ft = (List.find (fun f -> f.f_name = fname) decl_fields).f_ty in
                let (s, t) = check_expr ctx s fx Mov in
                unify_arg ctx fx.e_span ft t fx;
                s)
              st fields
          in
          (s, TNamed name)
      | _ -> fail "LINA-E-TYPE01" e.e_span ("'" ^ name ^ "' is not a record type"))
  | EField (base, fname) -> check_field ctx st e base fname
  | EUnop (Borrow, x) -> (
      match x.e_kind with
      | EVar n -> (
          match lookup st n with
          | Some en ->
              ignore (use_read ctx st n x.e_span);
              let s =
                match en.v_kind with
                | KMove ->
                    { st with borrows = (n, x.e_span) :: List.filter (fun (bn, _) -> bn <> n) st.borrows }
                | _ -> st
              in
              (s, TBorrow (unwrap_borrow en.v_ty))
          | None ->
              fail "LINA-E-TYPE01" x.e_span
                ("cannot borrow unknown variable '" ^ n ^ "'"))
      | _ -> fail "LINA-E-TYPE01" x.e_span "borrow requires a variable")
  | EUnop (Neg, x) ->
      let (s, t) = check_expr ctx st x Mov in
      let t = unwrap_borrow_ty ctx t in
      if is_int_like (resolve_alias ctx t) then (s, t)
      else fail "LINA-E-TYPE01" e.e_span "negation requires an integer type"
  | EUnop (Not, x) ->
      let (s, t) = check_expr ctx st x Mov in
      let t = unwrap_borrow_ty ctx t in
      if resolve_alias ctx t = TBool then (s, TBool)
      else fail "LINA-E-TYPE01" e.e_span "'!' requires Bool"
  | EBinop (And, l, r) -> check_andor ctx st e l r
  | EBinop (Or, l, r) -> check_andor ctx st e l r
  | EBinop (op, l, r) ->
      let (s1, lt) = check_expr ctx st l Mov in
      let (s2, rt) = check_expr ctx s1 r Mov in
      (s2, binop_result_ty ctx e.e_span op lt rt l r)
  | EDecode (t, x) ->
      wellformed_ty ctx e.e_span ~in_data:true t;
      let (s, xt) = check_expr ctx st x Mov in
      (match resolve_alias ctx xt with
      | TOpaque -> ()
      | _ ->
          fail "LINA-E-TYPE01" x.e_span
            "decode<...> expects a Data (TOpaque) value");
      (s, t)
  | ECall (f, args) -> check_call ctx st e f args
  | EIf (c, t, el) -> check_if_expr ctx st e c t el
  | ERange _ ->
      fail "LINA-E-TYPE01" e.e_span "range expression only allowed in for"

and binop_result_ty ctx span op lt rt _l r =
  let lt = unwrap_borrow_ty ctx lt and rt = unwrap_borrow_ty ctx rt in
  let le = resolve_alias ctx lt and re = resolve_alias ctx rt in
  match op with
  | Add | Sub | Mul | Div | Mod ->
      if is_int_like le && is_int_like re then lt
      else
        fail "LINA-E-TYPE01" span
          (Printf.sprintf "arithmetic requires integer operands, got %s and %s"
             (string_of_ty lt) (string_of_ty rt))
  | Lt | Lte | Gt | Gte ->
      if
        (is_int_like le && is_int_like re)
        || (is_bytes_like le && is_bytes_like re && equal_ty ctx lt rt)
      then TBool
      else
        fail "LINA-E-TYPE01" span
          "comparison operands must both be integers (or equal bytes-like)"
  | Eq | Neq ->
      (* C3(3): comparing a Linear/Affine temporary would move and
         discard it; equality is only defined on Copy values. *)
      if cls_of_ty ctx span lt <> CapCopy || cls_of_ty ctx span rt <> CapCopy then
        fail "LINA-E-LIN02" span
          "equality on a Linear/Affine value is refused (LINA-E-LIN02): \
           it would move and discard the handle; compare Copy data views instead";
      unify_arg ctx span lt rt r;
      TBool
  | And | Or -> fail "LINA-E-TYPE01" span "logical &&/|| operands are checked by the short-circuit path"

and check_field ctx st e base fname =
  match base.e_kind with
  | EVar "tx" when lookup st "tx" = None -> (
      match fname with
      | "inputs" | "outputs" -> (st, TList TOpaque)
      | "mint" ->
          (* N7(5): bare [tx.mint] is refused here; it is only legal
             as a for-loop collection (checker/lowering both use the
             flattened TxMint entry representation there) *)
          fail "LINA-E-TYPE01" e.e_span
            "tx.mint may only be used as a for-loop collection (LINA-E-TYPE01); bind tx.mint via minted_qty or iterate it"
      | "signatories" -> (st, TList TBytes)
      | _ ->
          fail "LINA-E-TYPE01" e.e_span
            ("unknown tx field '" ^ fname ^ "'; tx members are called as methods (tx.signed_by(...)) or are inputs/outputs/signatories/mint"))
  | _ ->
      let (s, bt_raw) = check_expr ctx st base Read in
      (* C3(3): projecting a field off an owned Linear temporary
         (e.g. [Wrap { inner: own }.tag]) would discard the rest of
         the handle; only variables / borrows of variables may be
         receivers of field access on Linear values. *)
      let recv_ok =
        match base.e_kind with
        | EVar _ -> true
        | EUnop (Borrow, { e_kind = EVar _; _ }) -> true
        | _ -> false
      in
      if (not recv_ok) && cls_of_ty ctx e.e_span bt_raw = CapLinear then
        fail "LINA-E-LIN02" e.e_span
          "field access on a temporary Linear value is refused \
           (LINA-E-LIN02): it would discard the handle; bind it to a \
           variable first";
      let bt = unwrap_borrow_ty ctx bt_raw in
      match resolve_alias ctx bt with
      | TNamed rn -> (
          let d = decl_of ctx e.e_span rn in
          match d.d_kind with
          | DRecord { fields; _ } -> (
              match List.find_opt (fun f -> f.f_name = fname) fields with
              | None ->
                  fail "LINA-E-TYPE01" e.e_span
                    (Printf.sprintf "record '%s' has no field '%s'" rn fname)
              | Some f ->
                  if cls_of_ty ctx e.e_span f.f_ty <> CapCopy then
                    fail "LINA-E-LIN08" e.e_span
                      (Printf.sprintf
                         "partial move of non-Copy field '%s' is refused (LINA-E-LIN08); destructure the whole record: let %s { ... } = ...;"
                         fname rn);
                  (s, f.f_ty))
          | _ ->
              fail "LINA-E-TYPE01" e.e_span
                (Printf.sprintf
                   "field access on non-record type %s (capabilities use method calls)"
                   (string_of_ty bt)))
      | _ ->
          fail "LINA-E-TYPE01" e.e_span
            (Printf.sprintf "field access on non-record type %s" (string_of_ty bt))

and check_andor ctx st e l r =
  let (s1, lt) = check_expr ctx st l Mov in
  unify ctx l.e_span TBool lt;
  let (s2, rt) = check_expr ctx s1 r Mov in
  unify ctx r.e_span TBool rt;
  let moved_in_rhs =
    List.filter_map
      (fun (id, n, _) -> if theta_mem s2 id then None else Some n)
      s1.theta
  in
  if moved_in_rhs <> [] then
    fail "LINA-E-LIN04" e.e_span
      (Printf.sprintf
         "conditional move of %s in the RHS of &&/|| (LINA-E-LIN04); desugared if/else requires both branches to consume identically"
         (String.concat ", " moved_in_rhs));
  ({ s2 with theta = s1.theta; borrows = s1.borrows }, TBool)

and check_call ctx st e f args =
  let purp_req req span =
    match req with
    | None -> ()
    | Some r ->
        if ctx.purpose <> r then
          fail "LINA-E-PURP01" span
            (Printf.sprintf
               "this operation requires the %s purpose, not %s (LINA-E-PURP01)"
               r ctx.purpose)
  in
  let check_args st params =
    if List.length params <> List.length args then
      fail "LINA-E-TYPE01" e.e_span
        (Printf.sprintf "arity mismatch: expected %d argument(s), got %d"
           (List.length params) (List.length args));
    let pre_borrows = st.borrows in
    let s =
      List.fold_left
        (fun s ((pty, pmode), arg) ->
          match pmode with
          | `Borrow -> (
              match arg.e_kind with
              | EUnop (Borrow, _) ->
                  let (s, t) = check_expr ctx s arg Mov in
                  unify_arg ctx arg.e_span pty t arg;
                  s
              | EVar n -> (
                  match lookup s n with
                  | Some en -> (
                      match en.v_kind with
                      | KBorrow _ ->
                          let (s, t) = check_expr ctx s arg Mov in
                          unify_arg ctx arg.e_span pty t arg;
                          s
                      | KMove ->
                          fail "LINA-E-LIN06" arg.e_span
                            (Printf.sprintf
                               "borrow parameter requires &%s, not a plain move of '%s' (LINA-E-LIN06)"
                               n n)
                      | KCopy | KMut ->
                          let (s, t) = check_expr ctx s arg Mov in
                          unify_arg ctx arg.e_span pty t arg;
                          s)
                  | None ->
                      fail "LINA-E-TYPE01" arg.e_span
                        ("unknown variable '" ^ n ^ "'"))
              | _ ->
                  fail "LINA-E-TYPE01" arg.e_span
                    "borrow parameter requires &var or a borrow variable")
          | `Move | `Copy ->
              if pmode = `Move then begin
                let borrowed =
                  match arg.e_kind with
                  | EUnop (Borrow, _) -> true
                  | EVar n -> (
                      match lookup s n with
                      | Some en -> (match en.v_kind with KBorrow _ -> true | _ -> false)
                      | None -> false)
                  | _ -> false
                in
                if borrowed then
                  fail "LINA-E-LIN01" arg.e_span
                    "cannot move a borrowed value into a move parameter (LINA-E-LIN01)"
              end;
              let (s, t) = check_expr ctx s arg Mov in
              unify_arg ctx arg.e_span pty t arg;
              s)
        st (List.combine params args)
    in
    { s with borrows = pre_borrows }
  in
  match f.e_kind with
  | EField (base, m) -> (
      match base.e_kind with
      | EVar "tx" when lookup st "tx" = None -> (
          match m with
          | "signed_by" ->
              purp_req None e.e_span;
              (check_args st [ (TPkh, `Copy) ], TBool)
          | "starts_strictly_after" | "starts_at_or_after" | "ends_before"
          | "ends_at_or_before" ->
              (check_args st [ (TPosix, `Copy) ], TBool)
          | "paid_to" -> (check_args st [ (TPkh, `Copy) ], TInt)
          | "paid_asset" ->
              (check_args st
                 [ (TPkh, `Copy); (TPolicyId, `Copy); (TAssetName, `Copy) ],
               TInt)
          | "fee" -> (check_args st [], TInt)
          | "tx_id" -> (check_args st [], THash32)
          | "own_policy" ->
              purp_req (Some "minting") e.e_span;
              (check_args st [], TPolicyId)
          | "minted_qty" ->
              (check_args st [ (TPolicyId, `Copy); (TAssetName, `Copy) ], TInt)
          | _ ->
              fail "LINA-E-TYPE01" e.e_span ("unknown tx method '" ^ m ^ "'"))
      | _ ->
          let (s1, bt_raw) = check_expr ctx st base Read in
          (* C3(3): method call on an owned Linear temporary
             ([id(own).lovelace()]) discards the handle. *)
          let recv_ok =
            match base.e_kind with
            | EVar _ -> true
            | EUnop (Borrow, { e_kind = EVar _; _ }) -> true
            | _ -> false
          in
          if (not recv_ok) && cls_of_ty ctx e.e_span bt_raw = CapLinear then
            fail "LINA-E-LIN02" e.e_span
              "method call on a temporary Linear value is refused \
               (LINA-E-LIN02): it would discard the handle; bind it to \
               a variable first";
          let s1 = { s1 with borrows = st.borrows } in
          let bt = unwrap_borrow_ty ctx bt_raw in
          let bt = resolve_alias ctx bt in
          let base_st = s1 in
          (match bt with
          | TNamed "OwnInput" -> (
              match m with
              | "lovelace" -> (check_args base_st [], TInt)
              | "out_ref" -> (check_args base_st [], TOpaque)
              | "datum" -> (check_args base_st [], TOpaque)
              | "value" -> (check_args base_st [], TNamed "LinearValue")
              | "token_qty" ->
                  (check_args base_st [ (TPolicyId, `Copy); (TAssetName, `Copy) ], TInt)
              | "own_script_input_count" -> (check_args base_st [], TInt)
              | _ ->
                  fail "LINA-E-TYPE01" e.e_span
                    ("unknown OwnInput accessor '" ^ m ^ "'"))
          | TNamed "LinearValue" -> (
              match m with
              | "lovelace" -> (check_args base_st [], TInt)
              | "token_qty" ->
                  (check_args base_st [ (TPolicyId, `Copy); (TAssetName, `Copy) ], TInt)
              | _ ->
                  fail "LINA-E-TYPE01" e.e_span
                    ("unknown LinearValue accessor '" ^ m ^ "'"))
          | _ ->
              fail "LINA-E-TYPE01" e.e_span
                (Printf.sprintf "unknown method '%s' on %s" m (string_of_ty bt))))
  | EVar name -> (
      match name with
      | "reject" -> (
          (* H1: reject must discharge every live Linear handle.
             Handles are moved (never borrowed, never Copy), and
             afterwards zero Linear ids may remain in theta. *)
          let remaining_linear s =
            List.filter_map
              (fun (id, n, _) ->
                match env_entry_of_id s id with
                | Some en
                  when cls_of_ty ctx e.e_span en.v_ty = CapLinear ->
                    Some n
                | _ -> None)
              s.theta
          in
          let check_no_linear_left s =
            match remaining_linear s with
            | [] -> ()
            | names ->
                fail "LINA-E-LIN03" e.e_span
                  (Printf.sprintf
                     "reject leaves linear handle(s) %s undischarged \
                      (LINA-E-LIN03); pass every live handle to reject"
                     (String.concat ", " names))
          in
          match args with
          | [] ->
              fail "LINA-E-TYPE01" e.e_span "reject requires a message"
          | [ msg ] ->
              let (s, mt) = check_expr ctx st msg Mov in
              unify ctx msg.e_span TBytes mt;
              check_no_linear_left s;
              (s, never_ty)
          | _ ->
              let (handles, msg) =
                let rec split = function
                  | [ m ] -> ([], m)
                  | h :: rest ->
                      let (hs, m) = split rest in
                      (h :: hs, m)
                  | [] -> fail "LINA-E-TYPE01" e.e_span "reject requires a message"
                in
                split args
              in
              let s =
                List.fold_left
                  (fun s handle ->
                    let borrowed =
                      match handle.e_kind with
                      | EUnop (Borrow, _) -> true
                      | EVar n -> (
                          match lookup s n with
                          | Some en -> (match en.v_kind with KBorrow _ -> true | _ -> false)
                          | None -> false)
                      | _ -> false
                    in
                    if borrowed then
                      fail "LINA-E-LIN01" handle.e_span
                        "reject handle must be moved, not borrowed (LINA-E-LIN01)";
                    let (s, ht) = check_expr ctx s handle Mov in
                    if cls_of_ty ctx handle.e_span ht = CapCopy then
                      fail "LINA-E-LIN01" handle.e_span
                        "reject handle must be a Linear/Affine capability, \
                         not a Copy value (LINA-E-LIN01)";
                    s)
                  st handles
              in
              let (s, mt) = check_expr ctx s msg Mov in
              unify ctx msg.e_span TBytes mt;
              check_no_linear_left s;
              (s, never_ty))
      | "Some" -> (
          match args with
          | [ x ] ->
              let (s, t) = check_expr ctx st x Mov in
              forbid_borrow_ty e.e_span (TOption t);
              (s, TOption t)
          | _ -> fail "LINA-E-TYPE01" e.e_span "Some takes one argument")
      | "own_policy" ->
          purp_req (Some "minting") e.e_span;
          (check_args st [], TPolicyId)
      | "continue_state" when List.length args = 3 ->
          purp_req (Some "spending") e.e_span;
          (check_args st
             [ (TNamed "OwnInput", `Move); (TNamed "ThreadToken", `Move);
               (TOpaque, `Copy) ],
           TUnit)
      | _ -> (
          match prim_signature name with
          | Some (req, params, ret) ->
              purp_req req e.e_span;
              (check_args st params, ret)
          | None -> (
              match Hashtbl.find_opt ctx.fns name with
              | Some fd ->
                  (* N6: the callee must be legal under the caller's
                     own purpose, not merely under some purpose *)
                  (match Hashtbl.find_opt ctx.fn_allowed name with
                  | Some allowed when not (List.mem ctx.purpose allowed) ->
                      fail "LINA-E-PURP01" e.e_span
                        (Printf.sprintf
                           "function '%s' is only legal in purpose(s) [%s], \
                            not %s (LINA-E-PURP01)"
                           name
                           (String.concat ", " allowed)
                           ctx.purpose)
                  | _ -> ());
                  let params =
                    List.map
                      (fun prm ->
                        if prm.p_borrow then (TBorrow prm.p_ty, `Borrow)
                        else if cls_of_ty ctx prm.p_span prm.p_ty <> CapCopy then
                          (prm.p_ty, `Move)
                        else (prm.p_ty, `Copy))
                      fd.fn_params
                  in
                  (check_args st params,
                   Option.value fd.fn_return ~default:TUnit)
              | None -> (
                  (* variant arm constructor *)
                  let hits =
                    Hashtbl.fold
                      (fun vn d acc ->
                        match d.d_kind with
                        | DVariant { arms; _ } ->
                            List.filter_map
                              (fun a ->
                                if a.a_name = name then Some (vn, a) else None)
                              arms
                            @ acc
                        | _ -> acc)
                      ctx.types []
                  in
                  match hits with
                  | [ (vn, arm) ] ->
                      let params =
                        List.map
                          (fun fld ->
                            (fld.f_ty,
                             if cls_of_ty ctx fld.f_span fld.f_ty <> CapCopy
                             then `Move else `Copy))
                          arm.a_fields
                      in
                      (check_args st params, TNamed vn)
                  | [] ->
                      let msg, help = suggest ~kind:"function" ~name ctx.fn_names in
                      fail_ex "LINA-E-TYPE01" e.e_span msg ?help
                  | _ ->
                      fail "LINA-E-TYPE01" e.e_span
                        ("ambiguous constructor '" ^ name ^ "'")))))
  | _ ->
      fail "LINA-E-TYPE01" e.e_span "expression is not callable"

and prim_signature = function
  | "settle_lovelace" | "settle_to" | "settle_to_tagged"
  | "settle_to_single_input" ->
      Some
        ( Some "spending",
          [ (TNamed "OwnInput", `Move); (TPkh, `Copy); (TLovelace, `Copy) ],
          TUnit )
  | "authorize_spend" ->
      Some (Some "spending", [ (TNamed "OwnInput", `Move); (TPkh, `Copy) ], TUnit)
  | "continue_state" ->
      Some
        ( Some "spending",
          [ (TNamed "OwnInput", `Move); (TPolicyId, `Copy);
            (TAssetName, `Copy); (TOpaque, `Copy) ],
          TUnit )
  | "continue_state_funded" ->
      Some
        ( Some "spending",
          [ (TNamed "OwnInput", `Move); (TPolicyId, `Copy);
            (TAssetName, `Copy); (TOpaque, `Copy); (TLovelace, `Copy) ],
          TUnit )
  | "thread_token" ->
      Some
        ( Some "spending",
          [ (TBorrow (TNamed "OwnInput"), `Borrow); (TPolicyId, `Copy);
            (TAssetName, `Copy) ],
          TNamed "ThreadToken" )
  | "mint_single_token" | "authorize_mint" ->
      Some
        ( Some "minting",
          [ (TNamed "MintAuth", `Move); (TAssetName, `Copy); (TInt, `Copy) ],
          TUnit )
  | "burn_only" | "consume_mint" ->
      Some (Some "minting", [ (TNamed "MintAuth", `Move) ], TUnit)
  | _ -> None

and check_if_expr ctx st e c t el =
  if List.exists stmt_contains_return (t @ el) then
    fail "LINA-E-TYPE01" e.e_span
      "return inside an expression if is refused (LINA-E-TYPE01): \
       only reject or fall-through statements may appear in a \
       value-position if; use a statement if for returns";
  if
    block_contains_outer_assign [] t || block_contains_outer_assign [] el
  then
    fail "LINA-E-TYPE01" e.e_span
      "cannot mutate outer variable inside expression-position if; \
       use a statement if instead (LINA-E-TYPE01)";
  let (s1, ct) = check_expr ctx st c Mov in
  let s1 = { s1 with borrows = st.borrows } in
  unify ctx c.e_span TBool ct;
  let (out_t, s_t) = check_block ctx s1 t (theta_ids s1) in
  let (out_e, s_e) = check_block ctx s1 el (theta_ids s1) in
  let (out_ty, s) =
    merge_outcomes ctx e.e_span s1 [ out_t; out_e ] [ s_t; s_e ] true
  in
  let ty =
    match out_ty with
    | Some ty -> ty
    | None -> never_ty (* H4: both branches diverge *)
  in
  (s, ty)

(** Merge branch outcomes. Returns [(fell_ty option, merged_state)] plus
    terminality encoded by caller via [outcome_of_merged]: we return
    [(terminal_outcome option, fell_ty option, state)] through a
    3-tuple wrapper below instead. *)
and merge_outcomes ctx span st1 outcomes states _check_tys =
  let fell =
    List.filter_map
      (fun (o, s) ->
        match o with Fell t -> Some (t, s) | _ -> None)
      (List.combine outcomes states)
  in
  let outer_ids = theta_ids st1 in
  let sets =
    List.map
      (fun (_, s) ->
        List.sort compare
          (List.filter (fun id -> List.mem id outer_ids) (theta_ids s)))
      fell
  in
  (match sets with
  | [] -> (None, { st1 with theta = [] })
  | s0 :: rest ->
      if List.exists (( <> ) s0) rest then begin
        (* Wave P1: variable names + binding spans, never raw ids. *)
        let name_of_id id =
          match List.find_opt (fun (tid, _, _) -> tid = id) st1.theta with
          | Some (_, n, _) -> n
          | None -> (match List.find_opt (fun (_, e) -> e.v_id = id) st1.env with
              | Some (n, _) -> n | None -> "?") in
        let names_of ids = List.map name_of_id ids in
        let other = List.find (( <> ) s0) rest in
        let diff = List.filter (fun id -> not (List.mem id other)) s0
          @ List.filter (fun id -> not (List.mem id s0)) other in
        let related =
          List.filter_map (fun id ->
            match List.find_opt (fun (tid, _, _) -> tid = id) st1.theta with
            | Some (_, n, bsp) ->
                Some { Cabol_backend.Diagnostic.loc = bsp;
                       message = Printf.sprintf "'%s' is live on only some branches" n }
            | None -> None) diff in
        fail_ex "LINA-E-LIN04" span
          (Printf.sprintf
             "branch disagreement (LINA-E-LIN04): remaining live linear \
              variables differ: [%s] vs [%s]"
             (String.concat ", " (names_of s0))
             (String.concat ", " (names_of other)))
          ~related
          ~help:"every live linear variable must be consumed identically on all branches (or in none)"
      end;
      let (ft, fs) = List.hd fell in
      List.iter
        (fun (t, _) -> unify ctx span ft t)
        (List.tl fell);
      (Some ft, { fs with env = st1.env; borrows = st1.borrows; for_depth = st1.for_depth }))

and terminal_outcome outcomes =
  if List.for_all (fun o -> o = Returned || o = Diverged) outcomes then
    if List.exists (fun o -> o = Returned) outcomes then Returned else Diverged
  else Fell TUnit

and check_block ctx st stmts entry_ids =
  let last_span = ref None in
  let rec go st stmts fell_ty =
    match stmts with
    | [] ->
        (* scope-exit drop check for vars bound inside this block,
           keyed by unique binder id (C1). Wave P1: anchored at the
           scope-exit (last statement) span, related to the binding. *)
        List.iter
          (fun (id, name, bspan) ->
            if
              (not (List.mem id entry_ids))
              && (match env_entry_of_id st id with
                  | Some en -> cls_of_ty ctx bspan en.v_ty = CapLinear
                  | None -> false)
            then
              fail_ex "LINA-E-LIN02" (Option.value !last_span ~default:bspan)
                (Printf.sprintf
                   "linear variable '%s' is dropped at scope exit without being consumed (LINA-E-LIN02); discharge it with settle_*/authorize_*/continue_state/reject"
                   name)
                ~related:[ { Cabol_backend.Diagnostic.loc = bspan;
                             message = Printf.sprintf "'%s' is bound here" name } ])
          st.theta;
        (Fell fell_ty, st)
    | stmt :: rest -> (
        last_span := Some stmt.s_span;
        let (out, st', stmt_ty) = check_stmt ctx st stmt in
        match out with
        | Returned | Diverged -> (out, st')
        | Fell _ -> go st' rest stmt_ty)
  in
  go st stmts TUnit

and check_stmt ctx st stmt =
  match stmt.s_kind with
  | SLet { name; annot; is_mut; value } -> (
      (* borrow alias: let r = &x / let r2 = r *)
      let borrow_src =
        match value.e_kind with
        | EUnop (Borrow, { e_kind = EVar n; _ }) -> Some n
        | EVar n -> (
            match lookup st n with
            | Some en -> (
                match en.v_kind with KBorrow src -> Some src | _ -> None)
            | None -> None)
        | _ -> None
      in
      let (s, vt) = check_expr ctx st value Mov in
      let s =
        match borrow_src with
        | None -> { s with borrows = st.borrows }
        | Some _ -> s
      in
      (* C2: a TBorrow value may only bind as a borrow alias of a
         direct [&var]/borrow-variable source. Never unwrap a borrow
         type into a forged owned KMove value. *)
      let annot_is_borrow =
        match annot with
        | Some (TBorrow _) -> true
        | Some at -> (
            match resolve_alias ctx at with TBorrow _ -> true | _ -> false)
        | None -> false
      in
      let vt_is_borrow =
        match resolve_alias ctx vt with TBorrow _ -> true | _ -> false
      in
      (* N2: let mut may never hold a borrow (reassigning it would
         erase the borrow tracking of the new target), and a borrow
         type may never be bound except as a direct non-mut alias. *)
      if is_mut && (borrow_src <> None || contains_borrow_ty ctx vt) then
        fail "LINA-E-LIN06" stmt.s_span
          "let mut cannot bind a borrow (LINA-E-LIN06): borrows are \
           read-only aliases and may not be reassigned";
      if borrow_src = None || is_mut then
        forbid_borrow_ty stmt.s_span vt;
      (match annot with
      | Some at when not annot_is_borrow ->
          wellformed_ty ctx stmt.s_span ~in_data:false at
      | _ -> ());
      if (annot_is_borrow || vt_is_borrow) && borrow_src = None then
        fail "LINA-E-LIN06" stmt.s_span
          "borrow value escapes its lexical source (LINA-E-LIN06): \
           &T may only be bound by a direct [&var] alias or passed to \
           a &parameter; it cannot be stored, returned, or converted \
           to an owned value";
      let ty =
        match annot with
        | Some at ->
            unify ctx value.e_span at vt;
            unwrap_borrow at
        | None -> vt
      in
      if is_mut && cls_of_ty ctx stmt.s_span ty <> CapCopy then
        fail "LINA-E-LIN07" stmt.s_span
          "let mut is only allowed for Copy accumulators (LINA-E-LIN07)";
      let (kind, ty) =
        match borrow_src with
        | Some src when not is_mut ->
            (KBorrow src, unwrap_borrow_ty ctx ty)
        | _ ->
            if is_mut then (KMut, ty)
            else if cls_of_ty ctx stmt.s_span ty <> CapCopy then (KMove, ty)
            else (KCopy, ty)
      in
      let s = bind_var s ~name ~ty ~kind ~span:stmt.s_span in
      (Fell TUnit, s, TUnit))
  | SDestructure { type_name; binders; value } -> (
      let d = decl_of ctx stmt.s_span type_name in
      match d.d_kind with
      | DRecord { fields; _ } -> (
          let field_names = List.map (fun f -> f.f_name) fields in
          let binder_fields = List.map fst binders in
          check_dup_binders stmt.s_span "destructure binders"
            (List.map snd binders);
          (* H3: unknown binder fields are a clean TYPE01, never Not_found *)
          List.iter
            (fun fname ->
              if not (List.mem fname field_names) then
                fail "LINA-E-TYPE01" stmt.s_span
                  (Printf.sprintf
                     "record '%s' has no field '%s' (LINA-E-TYPE01)"
                     type_name fname))
            binder_fields;
          let (s, vt_raw) = check_expr ctx st value Mov in
          let s = { s with borrows = st.borrows } in
          (* C2/C3(4): borrowed sources include [&var] expressions and
             any TBorrow-typed value, not only KBorrow variables; the
             source class comes from the checked type of ANY value
             expression (record literals, calls, ...). *)
          let is_borrowed =
            match value.e_kind with
            | EUnop (Borrow, _) -> true
            | EVar n -> (
                match lookup st n with
                | Some en -> (match en.v_kind with KBorrow _ -> true | _ -> false)
                | None -> false)
            | _ -> (
                match resolve_alias ctx vt_raw with TBorrow _ -> true | _ -> false)
          in
          let vt = unwrap_borrow_ty ctx vt_raw in
          unify ctx value.e_span (TNamed type_name) vt;
          let src_cls =
            if is_borrowed then CapCopy
            else cls_of_ty ctx stmt.s_span vt_raw
          in
          if src_cls <> CapCopy then begin
            if List.sort String.compare field_names <> List.sort String.compare binder_fields then
              fail "LINA-E-LIN02" stmt.s_span
                (Printf.sprintf
                   "destructuring a Linear/Affine record must be exhaustive (LINA-E-LIN02): missing [%s]"
                   (String.concat ", "
                      (List.filter
                         (fun f -> not (List.mem f binder_fields))
                         field_names)))
          end;
          if is_borrowed then
            List.iter
              (fun (fname, _) ->
                match List.find_opt (fun f -> f.f_name = fname) fields with
                | Some f ->
                    if cls_of_ty ctx stmt.s_span f.f_ty <> CapCopy then
                      fail "LINA-E-LIN08" stmt.s_span
                        "cannot move a non-Copy field out of a borrowed record (LINA-E-LIN08)"
                | None -> ())
              binders;
          let s =
            List.fold_left
              (fun s (fname, binder) ->
                let f =
                  match List.find_opt (fun f -> f.f_name = fname) fields with
                  | Some f -> f
                  | None ->
                      fail "LINA-E-TYPE01" stmt.s_span
                        (Printf.sprintf "record '%s' has no field '%s'"
                           type_name fname)
                in
                let kind =
                  if is_borrowed then KCopy
                  else if cls_of_ty ctx stmt.s_span f.f_ty <> CapCopy then KMove
                  else KCopy
                in
                bind_var s ~name:binder ~ty:f.f_ty ~kind ~span:stmt.s_span)
              s binders
          in
          (Fell TUnit, s, TUnit))
      | _ ->
          fail "LINA-E-TYPE01" stmt.s_span
            ("'" ^ type_name ^ "' is not a record type"))
  | SRequire e ->
      let (s, t) = check_expr ctx st e Mov in
      unify ctx e.e_span TBool t;
      (Fell TUnit, { s with borrows = st.borrows }, TUnit)
  | SReturn e ->
      if st.for_depth > 0 then
        fail "LINA-E-TYPE01" stmt.s_span "return inside a for fold is refused";
      let (s, t) = check_expr ctx st e Mov in
      (match resolve_alias ctx t with
      | TNamed "__never" -> ()
      | _ -> unify ctx e.e_span ctx.ret_ty t);
      List.iter
        (fun (id, name, bspan) ->
          match env_entry_of_id s id with
          | Some en when cls_of_ty ctx bspan en.v_ty = CapLinear ->
              fail_ex "LINA-E-LIN03" stmt.s_span
                (Printf.sprintf
                   "linear handle '%s' is undischarged at return (LINA-E-LIN03); discharge it on every path"
                   name)
                ~related:[ { Cabol_backend.Diagnostic.loc = bspan;
                             message = Printf.sprintf "'%s' is bound here" name } ]
          | _ -> ())
        s.theta;
      (Returned, s, TUnit)
  | SExpr e ->
      if is_reject_call e then begin
        (* H1: statement-position reject follows the same rule as
           [return reject(...)]: every live Linear handle must be
           discharged by the reject call itself. *)
        let (s, _) = check_expr ctx st e Mov in
        List.iter
          (fun (id, name, bspan) ->
            match env_entry_of_id s id with
            | Some en when cls_of_ty ctx bspan en.v_ty = CapLinear ->
                fail_ex "LINA-E-LIN03" stmt.s_span
                  (Printf.sprintf
                     "linear handle '%s' is undischarged at reject \
                      (LINA-E-LIN03); pass it to reject"
                     name)
                  ~related:[ { Cabol_backend.Diagnostic.loc = bspan;
                               message = Printf.sprintf "'%s' is bound here" name } ]
            | _ -> ())
          s.theta;
        (Diverged, s, TUnit)
      end else begin
        let (s, t) = check_expr ctx st e Mov in
        let tr = resolve_alias ctx t in
        if tr = TNamed "__never" then (Diverged, s, TUnit)
        else if cls_of_ty ctx e.e_span t = CapLinear then
          fail "LINA-E-LIN02" e.e_span
            "expression statement discards a Linear value (LINA-E-LIN02); bind and discharge it"
        else if tr <> TUnit then
          fail "LINA-E-LIN02" e.e_span
            (Printf.sprintf
               "expression statement discards a non-unit %s value (LINA-E-LIN02); use require(...) or bind the result"
               (string_of_ty t))
        else (Fell TUnit, { s with borrows = st.borrows }, t)
      end
  | SAssign (name, e) -> (
      match lookup st name with
      | None ->
          fail "LINA-E-TYPE01" stmt.s_span ("unknown variable '" ^ name ^ "'")
      | Some en -> (
          (match en.v_kind with
          | KMut -> ()
          | KMove ->
              fail "LINA-E-LIN07" stmt.s_span
                (Printf.sprintf
                   "cannot assign (:=) to Linear/Affine variable '%s' (LINA-E-LIN07)"
                   name)
          | KBorrow _ ->
              fail "LINA-E-LIN07" stmt.s_span
                "cannot assign through a borrow (LINA-E-LIN07)"
          | KCopy ->
              fail "LINA-E-LIN07" stmt.s_span
                (Printf.sprintf
                   "'%s' is not declared let mut (LINA-E-LIN07)" name));
          let (s, t) = check_expr ctx st e Mov in
          if contains_borrow_ty ctx t then
            fail "LINA-E-LIN06" e.e_span
              "cannot assign a borrow-containing value (LINA-E-LIN06)";
          unify ctx e.e_span en.v_ty t;
          (Fell TUnit, { s with borrows = st.borrows }, TUnit)))
  | SIf (c, t, el) ->
      let (s1, ct) = check_expr ctx st c Mov in
      let s1 = { s1 with borrows = st.borrows } in
      unify ctx c.e_span TBool ct;
      let (out_t, s_t) = check_block ctx s1 t (theta_ids s1) in
      let (out_e, s_e) =
        match el with
        | Some el -> check_block ctx s1 el (theta_ids s1)
        | None -> (Fell TUnit, s1)
      in
      let (_, s) =
        merge_outcomes ctx stmt.s_span s1 [ out_t; out_e ] [ s_t; s_e ] false
      in
      let out = terminal_outcome [ out_t; out_e ] in
      (out, s, TUnit)
  | SMatch (scrut, arms) -> check_match_stmt ctx st stmt scrut arms
  | SFor (var, coll, body) -> (
      (* C3(5): header moves are threaded into the post-loop state;
         the pre-loop state is never resurrected. *)
      let (elem_ty, s_after_hdr) =
        match coll.e_kind with
        | ERange (lo, hi, _) ->
            let (s1, lot) = check_expr ctx st lo Mov in
            let (s2, hit) = check_expr ctx s1 hi Mov in
            if
              not
                (is_int_like (resolve_alias ctx lot)
                 && is_int_like (resolve_alias ctx hit))
            then
              fail "LINA-E-TYPE01" coll.e_span "range bounds must be integers";
            (TInt, s2)
        | EField ({ e_kind = EVar "tx"; _ }, "mint")
          when lookup st "tx" = None ->
            (* N7(5): flattened mint entries, consistent with lowering *)
            (TOpaque, st)
        | _ ->
            let (s1, ct) = check_expr ctx st coll Mov in
            (match resolve_alias ctx (unwrap_borrow_ty ctx ct) with
            | TList et -> (et, s1)
            | _ ->
                fail "LINA-E-TYPE01" coll.e_span
                  "for requires a List or a range")
      in
      let st_in = { s_after_hdr with for_depth = s_after_hdr.for_depth + 1 } in
      let st_in =
        bind_var st_in ~name:var ~ty:elem_ty ~kind:KCopy ~span:stmt.s_span
      in
      ignore (check_block ctx st_in body (theta_ids s_after_hdr));
      (Fell TUnit, { s_after_hdr with borrows = st.borrows }, TUnit))

and check_match_stmt ctx st stmt scrut arms =
  (* scrutinee: linear variant var is consumed by matching *)
  let (s1, st_ty, scrut_borrowed) =
    match scrut.e_kind with
    | EVar n -> (
        match lookup st n with
        | Some en -> (
            match en.v_kind with
            | KBorrow _ -> (st, en.v_ty, true)
            | KMove ->
                let s = use_move ctx st n scrut.e_span in
                (s, en.v_ty, false)
            | KCopy | KMut -> (st, en.v_ty, false))
        | None ->
            let (s, t) = check_expr ctx st scrut Mov in
            (s, t, false))
    | EUnop (Borrow, _) ->
        let (s, t) = check_expr ctx st scrut Mov in
        (s, unwrap_borrow_ty ctx t, true)
    | _ ->
        let (s, t) = check_expr ctx st scrut Mov in
        (s, t, false)
  in
  let s1 = { s1 with borrows = st.borrows } in
  let vty = unwrap_borrow_ty ctx st_ty in
  (match resolve_alias ctx vty with
  | TOption elem -> (
      let given = List.map (fun a -> a.ma_name) arms in
      if List.sort String.compare given <> [ "None"; "Some" ] then
        fail "LINA-E-TYPE01" stmt.s_span
          "Option match must have exactly Some and None arms (LINA-E-TYPE01)";
      if scrut_borrowed && cls_of_ty ctx stmt.s_span elem <> CapCopy then
        fail "LINA-E-LIN08" stmt.s_span
          "cannot move a non-Copy Option payload out of a borrow (LINA-E-LIN08)";
      let results =
        List.map
          (fun arm ->
            check_dup_binders arm.ma_span "match binders" arm.ma_binders;
            let s_arm =
              match (arm.ma_name, arm.ma_binders) with
              | "Some", [ binder ] ->
                  let kind =
                    if scrut_borrowed then KCopy
                    else if cls_of_ty ctx arm.ma_span elem <> CapCopy then KMove
                    else KCopy
                  in
                  bind_var s1 ~name:binder ~ty:elem ~kind ~span:arm.ma_span
              | "Some", _ ->
                  fail "LINA-E-TYPE01" arm.ma_span "Some arm takes exactly one binder"
              | "None", [] -> s1
              | "None", _ ->
                  fail "LINA-E-TYPE01" arm.ma_span "None arm takes no binders"
              | _ ->
                  let msg, help = suggest ~kind:"match arm" ~name:arm.ma_name [ "Some"; "None" ] in
                  fail_ex "LINA-E-TYPE01" arm.ma_span msg ?help
            in
            check_block ctx s_arm arm.ma_body (theta_ids s1))
          arms
      in
      let outcomes = List.map fst results in
      let states = List.map snd results in
      let (_, s) = merge_outcomes ctx stmt.s_span s1 outcomes states false in
      (terminal_outcome outcomes, s, TUnit))
  | _ -> (
      let decl = decl_of ctx scrut.e_span (match resolve_alias ctx vty with TNamed n -> n | _ ->
          fail "LINA-E-TYPE01" scrut.e_span "match scrutinee must be a variant or Option")
      in
  match decl.d_kind with
  | DVariant { arms = decl_arms; _ } -> (
      let decl_names = List.map (fun a -> a.a_name) decl_arms in
      let given = List.map (fun a -> a.ma_name) arms in
      if List.sort String.compare decl_names <> List.sort String.compare given then
        fail "LINA-E-TYPE01" stmt.s_span
          (Printf.sprintf
             "match is not exhaustive: arms [%s] vs variant [%s] (LINA-E-TYPE01)"
             (String.concat ", " given) (String.concat ", " decl_names));
      let results =
        List.map
          (fun arm ->
            check_dup_binders arm.ma_span "match binders" arm.ma_binders;
            let decl_arm =
              List.find (fun a -> a.a_name = arm.ma_name) decl_arms
            in
            if List.length arm.ma_binders <> List.length decl_arm.a_fields then
              fail "LINA-E-TYPE01" arm.ma_span
                (Printf.sprintf
                   "arm '%s' binder count mismatch: expected %d, got %d"
                   arm.ma_name
                   (List.length decl_arm.a_fields)
                   (List.length arm.ma_binders));
            if scrut_borrowed then
              List.iter
                (fun f ->
                  if cls_of_ty ctx arm.ma_span f.f_ty <> CapCopy then
                    fail "LINA-E-LIN08" arm.ma_span
                      "cannot move a non-Copy field out of a borrowed variant (LINA-E-LIN08)")
                decl_arm.a_fields;
            let s_arm =
              List.fold_left2
                (fun s binder f ->
                  let kind =
                    if scrut_borrowed then KCopy
                    else if cls_of_ty ctx arm.ma_span f.f_ty <> CapCopy then KMove
                    else KCopy
                  in
                  bind_var s ~name:binder ~ty:f.f_ty ~kind ~span:arm.ma_span)
                s1 arm.ma_binders decl_arm.a_fields
            in
            check_block ctx s_arm arm.ma_body (theta_ids s1))
          arms
      in
      let outcomes = List.map fst results in
      let states = List.map snd results in
      let (_, s) =
        merge_outcomes ctx stmt.s_span s1 outcomes states false
      in
      (terminal_outcome outcomes, s, TUnit))
  | _ ->
      fail "LINA-E-TYPE01" scrut.e_span "match scrutinee must be a variant"))

(* ---------- program checking ---------- *)

type checked = {
  ck_program : program;
  ck_types : (string * type_decl) list;
  ck_fns : (string * fn_decl) list;
  ck_consts : (string * const_decl) list;
  ck_validators : validator_decl list;
}

let calls_in_block stmts =
  let rec w_expr e acc =
    match e.e_kind with
    | ECall ({ e_kind = EVar n; _ }, args) ->
        List.fold_left (fun a x -> w_expr x a) (n :: acc) args
    | ECall (f, args) -> List.fold_left (fun a x -> w_expr x a) (w_expr f acc) args
    | EField (b, _) -> w_expr b acc
    | EBinop (_, a, b) -> w_expr b (w_expr a acc)
    | EUnop (_, a) -> w_expr a acc
    | EListLit xs | ETupleLit xs -> List.fold_left (fun a x -> w_expr x a) acc xs
    | ESome x -> w_expr x acc
    | EDecode (_, x) -> w_expr x acc
    | ERecordLit (_, fs) -> List.fold_left (fun a (_, x) -> w_expr x a) acc fs
    | EIf (c, t, el) ->
        List.fold_left (fun a s -> w_stmt s a) (w_expr c acc) (t @ el)
    | _ -> acc
  and w_stmt s acc =
    match s.s_kind with
    | SLet { value; _ } -> w_expr value acc
    | SDestructure { value; _ } -> w_expr value acc
    | SRequire e | SReturn e | SExpr e -> w_expr e acc
    | SAssign (_, e) -> w_expr e acc
    | SIf (c, t, el) ->
        let acc = w_expr c acc in
        let acc = List.fold_left (fun a x -> w_stmt x a) acc t in
        (match el with Some el -> List.fold_left (fun a x -> w_stmt x a) acc el | None -> acc)
    | SMatch (scrut, arms) ->
        let acc = w_expr scrut acc in
        List.fold_left
          (fun a arm -> List.fold_left (fun a2 x -> w_stmt x a2) a arm.ma_body)
          acc arms
    | SFor (_, coll, body) ->
        List.fold_left (fun a x -> w_stmt x a) (w_expr coll acc) body
  in
  List.fold_left (fun a s -> w_stmt s a) [] stmts

let check_program (prog : program) : checked =
  id_counter := 0;
  let types = Hashtbl.create 32 in
  let fns = Hashtbl.create 32 in
  let consts = Hashtbl.create 16 in
  let validators = ref [] in
  let add_type d =
    check_reserved d.d_span "type" d.d_name;
    if Hashtbl.mem types d.d_name then
      fail "LINA-E-TYPE01" d.d_span ("duplicate type '" ^ d.d_name ^ "'");
    Hashtbl.replace types d.d_name d
  in
  let add_fn f =
    check_reserved f.fn_span "function" f.fn_name;
    if Hashtbl.mem fns f.fn_name then
      fail "LINA-E-TYPE01" f.fn_span ("duplicate function '" ^ f.fn_name ^ "'");
    Hashtbl.replace fns f.fn_name f
  in
  let add_const c =
    check_reserved c.c_span "const" c.c_name;
    if Hashtbl.mem consts c.c_name then
      fail "LINA-E-TYPE01" c.c_span ("duplicate const '" ^ c.c_name ^ "'");
    Hashtbl.replace consts c.c_name c
  in
  List.iter
    (function
      | TValidator v ->
          check_reserved v.v_span "validator" v.v_name;
          List.iter add_type v.v_types;
          List.iter add_fn v.v_fns;
          List.iter add_const v.v_consts;
          validators := v :: !validators
      | TType d -> add_type d
      | TFn f -> add_fn f
      | TConst c -> add_const c)
    prog.prog_decls;
  let validators = List.rev !validators in
  (* base ctx for schema validation *)
  let fn_allowed : (string, string list) Hashtbl.t = Hashtbl.create 16 in
  let base_ctx =
    { types; fns; fn_names = Hashtbl.fold (fun k _ a -> k :: a) fns [];
      purpose = "spending"; ret_ty = TBool; in_entry = false; fn_allowed }
  in
  (* per-declaration schema validation *)
  Hashtbl.iter
    (fun _ d ->
      (match d.d_kind with
      | DRecord { fields; cap; _ } ->
          let fnames = List.map (fun f -> f.f_name) fields in
          if List.length (List.sort_uniq String.compare fnames) <> List.length fnames then
            fail "LINA-E-TYPE01" d.d_span
              ("duplicate field name in record '" ^ d.d_name ^ "'");
          List.iter
            (fun f ->
              check_reserved f.f_span "field" f.f_name;
              forbid_borrow_ty f.f_span f.f_ty;
              expand_validate base_ctx f.f_span [ d.d_name ] f.f_ty;
              check_container_elems base_ctx f.f_span f.f_ty;
              check_bls_in_data base_ctx f.f_span ~in_data:true f.f_ty)
            fields;
          (match cap with
          | Some CapCopy ->
              List.iter
                (fun f ->
                  if cls_of_ty base_ctx f.f_span f.f_ty <> CapCopy then
                    fail "LINA-E-TYPE01" f.f_span
                      "copy record cannot contain a Linear/Affine field")
                fields
          | Some CapAffine ->
              (* C3(2): affine cannot launder a Linear field *)
              List.iter
                (fun f ->
                  if cls_of_ty base_ctx f.f_span f.f_ty = CapLinear then
                    fail "LINA-E-TYPE01" f.f_span
                      "affine record cannot contain a Linear field \
                       (LINA-E-TYPE01)")
                fields
          | _ -> ())
      | DVariant { arms; cap } ->
          let anames = List.map (fun a -> a.a_name) arms in
          let atags = List.map (fun a -> a.a_tag) arms in
          if List.length (List.sort_uniq String.compare anames) <> List.length anames then
            fail "LINA-E-TYPE01" d.d_span
              ("duplicate arm name in variant '" ^ d.d_name ^ "'");
          if List.length (List.sort_uniq compare atags) <> List.length atags then
            fail "LINA-E-TYPE01" d.d_span
              ("duplicate arm tag in variant '" ^ d.d_name ^ "'");
          List.iter
            (fun a ->
              check_reserved a.a_span "variant arm" a.a_name;
              let fnames = List.map (fun f -> f.f_name) a.a_fields in
              if List.length (List.sort_uniq String.compare fnames) <> List.length fnames then
                fail "LINA-E-TYPE01" a.a_span
                  ("duplicate field name in arm '" ^ a.a_name ^ "'");
              List.iter
                (fun f ->
                  check_reserved f.f_span "field" f.f_name;
                  forbid_borrow_ty f.f_span f.f_ty;
                  expand_validate base_ctx f.f_span [ d.d_name ] f.f_ty;
                  check_container_elems base_ctx f.f_span f.f_ty;
                  check_bls_in_data base_ctx f.f_span ~in_data:true f.f_ty)
                a.a_fields)
            arms;
          (match cap with
          | Some CapCopy ->
              List.iter
                (fun a ->
                  List.iter
                    (fun f ->
                      if cls_of_ty base_ctx f.f_span f.f_ty <> CapCopy then
                        fail "LINA-E-TYPE01" f.f_span
                          "copy variant cannot contain a Linear/Affine field")
                    a.a_fields)
                arms
          | Some CapAffine ->
              List.iter
                (fun a ->
                  List.iter
                    (fun f ->
                      if cls_of_ty base_ctx f.f_span f.f_ty = CapLinear then
                        fail "LINA-E-TYPE01" f.f_span
                          "affine variant cannot contain a Linear field \
                           (LINA-E-TYPE01)")
                    a.a_fields)
                arms
          | _ -> ())
      | DAlias { aliased; range } ->
          expand_validate base_ctx d.d_span [ d.d_name ] aliased;
          check_container_elems base_ctx d.d_span aliased;
          forbid_borrow_ty d.d_span aliased;
          (match range with
          | Some (lo, hi) ->
              if Z.compare lo hi > 0 then
                fail "LINA-E-TYPE01" d.d_span
                  "alias range lower bound exceeds upper bound";
              (* C6: a ranged alias must be over an integer-like base *)
              if not (is_int_like (resolve_alias base_ctx aliased)) then
                fail "LINA-E-TYPE01" d.d_span
                  (Printf.sprintf
                     "ranged alias over non-integer type %s is refused \
                      (LINA-E-TYPE01)"
                     (string_of_ty aliased))
          | None -> ())
      | DOpaque -> ()))
    types;
  (* params wellformed; script params Copy-only *)
  let check_param_decl ctx ~in_data prm =
    ignore ctx;
    check_reserved prm.p_span "parameter" prm.p_name;
    wellformed_ty base_ctx prm.p_span ~in_data prm.p_ty
  in
  List.iter
    (fun v ->
      List.iter
        (fun prm ->
          if cls_of_ty base_ctx prm.p_span prm.p_ty <> CapCopy then
            fail "LINA-E-PARAM01" prm.p_span
              "script params must be Copy scalars (LINA-E-PARAM01)";
          check_param_decl base_ctx ~in_data:true prm)
        v.v_params)
    validators;
  (* fn call graph acyclic (incl. self-recursion) *)
  Hashtbl.iter
    (fun name f ->
      let callees =
        List.filter (fun c -> Hashtbl.mem fns c) (calls_in_block f.fn_body)
      in
      let rec dfs visited n =
        if List.mem n visited then
          fail "LINA-E-TYPE01" f.fn_span
            (Printf.sprintf
               "recursive function call cycle through '%s' is refused (no recursion in LinAda v1)"
               n);
        match Hashtbl.find_opt fns n with
        | Some g ->
            List.iter
              (fun c ->
                if Hashtbl.mem fns c then dfs (n :: visited) c)
              (calls_in_block g.fn_body)
        | None -> ()
      in
      dfs [] name;
      ignore callees)
    fns;
  (* N6: compute each helper fn's allowed purpose set by fixpoint:
     direct purpose-requiring operations intersect the set, and a
     call to another fn intersects the callee's set (transitively). *)
  let all_purposes =
    [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ]
  in
  let prim_purpose = function
    | "own_policy" | "mint_single_token" | "authorize_mint" | "burn_only"
    | "consume_mint" -> Some "minting"
    | "settle_lovelace" | "settle_to" | "settle_to_tagged"
    | "settle_to_single_input" | "authorize_spend" | "continue_state"
    | "continue_state_funded"
    | "thread_token" -> Some "spending"
    | _ -> None
  in
  let call_names_in_block stmts =
    let rec w_expr e acc =
      match e.e_kind with
      | ECall ({ e_kind = EVar n; _ }, args) ->
          List.fold_left (fun a x -> w_expr x a) (n :: acc) args
      | ECall (({ e_kind = EField (_, m); _ } as f), args) ->
          List.fold_left (fun a x -> w_expr x a) (m :: w_expr f acc) args
      | ECall (f, args) -> List.fold_left (fun a x -> w_expr x a) (w_expr f acc) args
      | EField (b, _) -> w_expr b acc
      | EBinop (_, a, b) -> w_expr b (w_expr a acc)
      | EUnop (_, a) -> w_expr a acc
      | EListLit xs | ETupleLit xs -> List.fold_left (fun a x -> w_expr x a) acc xs
      | ESome x -> w_expr x acc
      | EDecode (_, x) -> w_expr x acc
      | ERecordLit (_, fs) -> List.fold_left (fun a (_, x) -> w_expr x a) acc fs
      | EIf (c, t, el) ->
          List.fold_left (fun a s -> w_stmt s a) (w_expr c acc) (t @ el)
      | _ -> acc
    and w_stmt s acc =
      match s.s_kind with
      | SLet { value; _ } | SDestructure { value; _ } -> w_expr value acc
      | SRequire e | SReturn e | SExpr e -> w_expr e acc
      | SAssign (_, e) -> w_expr e acc
      | SIf (c, t, el) ->
          let acc = w_expr c acc in
          let acc = List.fold_left (fun a x -> w_stmt x a) acc t in
          (match el with Some el -> List.fold_left (fun a x -> w_stmt x a) acc el | None -> acc)
      | SMatch (scrut, arms) ->
          let acc = w_expr scrut acc in
          List.fold_left
            (fun a arm -> List.fold_left (fun a2 x -> w_stmt x a2) a arm.ma_body)
            acc arms
      | SFor (_, coll, body) ->
          List.fold_left (fun a x -> w_stmt x a) (w_expr coll acc) body
    in
    List.fold_left (fun a s -> w_stmt s a) [] stmts
  in
  Hashtbl.iter (fun n _ -> Hashtbl.replace fn_allowed n all_purposes) fns;
  let fn_fixpoint_step () =
    let changed = ref false in
    Hashtbl.iter
      (fun n f ->
        let names = call_names_in_block f.fn_body in
        let reqs =
          List.filter_map (fun c -> prim_purpose c) names
        in
        let callees =
          List.filter
            (fun c -> Hashtbl.mem fns c && prim_purpose c = None)
            names
        in
        let cur = Hashtbl.find fn_allowed n in
        let step1 =
          List.fold_left
            (fun acc p -> List.filter (fun q -> q = p) acc)
            cur reqs
        in
        let step2 =
          List.fold_left
            (fun acc c ->
              let allowed_c =
                match Hashtbl.find_opt fn_allowed c with
                | Some a -> a
                | None -> all_purposes
              in
              List.filter (fun q -> List.mem q allowed_c) acc)
            step1 callees
        in
        if step2 <> cur then begin
          Hashtbl.replace fn_allowed n step2;
          changed := true
        end)
      fns;
    !changed
  in
  while fn_fixpoint_step () do
    ()
  done;
  (* consts: DFS cycle detection (H3) + topological inference of
     untyped const types (M3) *)
  let const_ctx =
    { base_ctx with purpose = "spending"; ret_ty = TUnit }
  in
  let rec refs_of_expr e acc =
    match e.e_kind with
    | EVar n -> n :: acc
    | EField (b, _) -> refs_of_expr b acc
    | ECall (f, args) ->
        List.fold_left (fun a x -> refs_of_expr x a) (refs_of_expr f acc) args
    | EBinop (_, a, b) -> refs_of_expr b (refs_of_expr a acc)
    | EUnop (_, a) -> refs_of_expr a acc
    | EListLit xs | ETupleLit xs ->
        List.fold_left (fun a x -> refs_of_expr x a) acc xs
    | ESome x -> refs_of_expr x acc
    | EDecode (_, x) -> refs_of_expr x acc
    | ERecordLit (_, fs) -> List.fold_left (fun a (_, x) -> refs_of_expr x a) acc fs
    | EIf (c, t, el) ->
        List.fold_left
          (fun a s -> refs_of_stmt s a)
          (refs_of_expr c acc) (t @ el)
    | _ -> acc
  and refs_of_stmt s acc =
    match s.s_kind with
    | SLet { value; _ } | SDestructure { value; _ } -> refs_of_expr value acc
    | SRequire e | SReturn e | SExpr e -> refs_of_expr e acc
    | SAssign (_, e) -> refs_of_expr e acc
    | SIf (c, t, el) ->
        let acc = refs_of_expr c acc in
        let acc = List.fold_left (fun a x -> refs_of_stmt x a) acc t in
        (match el with Some el -> List.fold_left (fun a x -> refs_of_stmt x a) acc el | None -> acc)
    | SMatch (scrut, arms) ->
        let acc = refs_of_expr scrut acc in
        List.fold_left
          (fun a arm -> List.fold_left (fun a2 x -> refs_of_stmt x a2) a arm.ma_body)
          acc arms
    | SFor (_, coll, body) ->
        List.fold_left (fun a x -> refs_of_stmt x a) (refs_of_expr coll acc) body
  in
  Hashtbl.iter
    (fun name c ->
      let rec dfs visited n =
        if List.mem n visited then
          fail "LINA-E-TYPE01" c.c_span
            (Printf.sprintf
               "cyclic const definition through '%s' is refused (LINA-E-TYPE01)"
               n);
        match Hashtbl.find_opt consts n with
        | Some cn ->
            List.iter
              (fun r -> if Hashtbl.mem consts r then dfs (n :: visited) r)
              (refs_of_expr cn.c_value [])
        | None -> ()
      in
      dfs [] name)
    consts;
  let const_known : (string, ty) Hashtbl.t = Hashtbl.create 16 in
  Hashtbl.iter
    (fun n c ->
      match c.c_ty with
      | Some t ->
          wellformed_ty base_ctx c.c_span ~in_data:false t;
          (* N5: a const is a reusable Copy value; a Linear/Affine
             (or borrow) const could be duplicated/dropped freely *)
          if cls_of_ty base_ctx c.c_span t <> CapCopy
             || contains_borrow_ty base_ctx t
          then
            fail "LINA-E-LIN06" c.c_span
              (Printf.sprintf
                 "const '%s' has non-Copy type %s (LINA-E-LIN06): \
                  consts must be Copy values"
                 n (string_of_ty t));
          Hashtbl.replace const_known n t
      | None -> ())
    consts;
  let const_inferred_tys : (string, ty) Hashtbl.t = Hashtbl.create 16 in
  let const_total = Hashtbl.length consts in
  let rec infer_pass () =
    if Hashtbl.length const_inferred_tys >= const_total then ()
    else begin
      let progress = ref false in
      Hashtbl.iter
        (fun n c ->
          if not (Hashtbl.mem const_inferred_tys n) then begin
            let refs = refs_of_expr c.c_value [] in
            if
              List.for_all
                (fun r ->
                  (not (Hashtbl.mem consts r)) || Hashtbl.mem const_known r)
                refs
            then begin
              let st =
                Hashtbl.fold
                  (fun cn ct acc ->
                    let cd = Hashtbl.find consts cn in
                    bind_var acc ~name:cn ~ty:ct ~kind:KCopy ~span:cd.c_span)
                  const_known empty_state
              in
              let (_, t) = check_expr const_ctx st c.c_value Mov in
              let ft =
                match c.c_ty with
                | Some at -> unify const_ctx c.c_span at t; at
                | None -> t
              in
              if cls_of_ty const_ctx c.c_span ft <> CapCopy
                 || contains_borrow_ty const_ctx ft
              then
                fail "LINA-E-LIN06" c.c_span
                  (Printf.sprintf
                     "const '%s' has non-Copy type %s (LINA-E-LIN06): \
                      consts must be Copy values"
                     n (string_of_ty ft));
              Hashtbl.replace const_known n ft;
              Hashtbl.replace const_inferred_tys n ft;
              progress := true
            end
          end)
        consts;
      if !progress then infer_pass ()
      else if Hashtbl.length const_inferred_tys < const_total then
        fail "LINA-E-TYPE01" prog.prog_span
          "cyclic or unresolvable const definitions (LINA-E-TYPE01)"
    end
  in
  infer_pass ();
  (* check one body (fn/invariant/entry) *)
  let param_env ctx st params =
    check_dup_binders
      (match params with p :: _ -> p.p_span | [] -> prog.prog_span)
      "parameter names" (List.map (fun p -> p.p_name) params);
    List.fold_left
      (fun s prm ->
        let kind =
          if prm.p_borrow then KBorrow prm.p_name
          else if cls_of_ty ctx prm.p_span (unwrap_borrow prm.p_ty) <> CapCopy then KMove
          else KCopy
        in
        bind_var s ~name:prm.p_name ~ty:(unwrap_borrow prm.p_ty) ~kind
          ~span:prm.p_span)
      st params
  in
  let const_env =
    Hashtbl.fold
      (fun n cd acc ->
        let ty =
          match Hashtbl.find_opt const_inferred_tys n with
          | Some t -> t
          | None -> (match cd.c_ty with Some t -> t | None -> TOpaque)
        in
        bind_var acc ~name:n ~ty ~kind:KCopy ~span:cd.c_span)
      consts empty_state
  in
  let check_body ctx script_params params body ~require_terminal what span =
    (* W4B 1b: a script parameter must never share a name with an
       entry/fn/invariant parameter. The checker bound entry params
       over script params while lowering resolved the script param
       first, so the compiled contract could read the deployer
       supplied script parameter where the checker (and an auditor)
       saw the datum/redeemer. Reject every collision here, at the
       colliding parameter's own span. *)
    let script_names = List.map (fun p -> p.p_name) script_params in
    List.iter
      (fun p ->
        if List.mem p.p_name script_names then
          fail_ex "LINA-E-TYPE01" p.p_span
            (Printf.sprintf
               "parameter '%s' shadows a script parameter of the same \
                name (LINA-E-TYPE01); rename the script parameter or \
                this parameter so checker and lowering cannot diverge"
               p.p_name)
            ~related:
              (List.filter_map
                 (fun sp ->
                   if String.equal sp.p_name p.p_name then
                     Some
                       { Cabol_backend.Diagnostic.loc = sp.p_span;
                         message =
                           Printf.sprintf
                             "script parameter '%s' is declared here"
                             sp.p_name }
                   else None)
                 script_params))
      params;
    let st = param_env ctx const_env script_params in
    let st = param_env ctx st params in
    (* C3(1): entry_ids = [] so an unused Linear *parameter* is
       reported dropped on fallthrough, not exempted as "outer". *)
    let (out, _) = check_block ctx st body [] in
    (match (out, require_terminal) with
    | Fell _, true ->
        fail "LINA-E-LIN03" span
          (Printf.sprintf
             "%s must terminate on every path (return/reject) (LINA-E-LIN03)"
             what)
    | _ -> ());
    out
  in
  (* invariants *)
  List.iter
    (fun v ->
      List.iter
        (fun inv ->
          check_reserved inv.i_span "invariant" inv.i_name;
          List.iter (check_param_decl base_ctx ~in_data:true) inv.i_params;
          let ctx =
            { base_ctx with purpose = "spending"; ret_ty = TBool; in_entry = false }
          in
          ignore (check_body ctx v.v_params inv.i_params inv.i_body ~require_terminal:false "invariant" inv.i_span))
        v.v_invariants)
    validators;
  (* fns *)
  Hashtbl.iter
    (fun _ f ->
      List.iter (check_param_decl base_ctx ~in_data:false) f.fn_params;
      (match f.fn_return with
      | Some t -> wellformed_ty base_ctx f.fn_span ~in_data:false t
      | None -> ());
      let ret = Option.value f.fn_return ~default:TUnit in
      let owner_params =
        match
          List.find_opt
            (fun v -> List.exists (fun g -> g.fn_name = f.fn_name) v.v_fns)
            validators
        with
        | Some v -> v.v_params
        | None -> []
      in
      (* H2: helper fns are checked under the owning validator's
         actual entry purpose(s) (e.g. [burn_only] inside a minting
         helper), accepting the first purpose that checks cleanly. *)
      let owner_purposes =
        let acc = ref [] in
        List.iter
          (fun v ->
            if List.exists (fun g -> g.fn_name = f.fn_name) v.v_fns then
              List.iter
                (fun e ->
                  if not (List.mem e.e_purpose !acc) then
                    acc := e.e_purpose :: !acc)
                v.v_entries)
          validators;
        match List.rev !acc with
        | [] -> [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ]
        | ps -> ps
      in
      let rec try_purposes first_err = function
        | [] -> (
            match first_err with
            | Some (code, sp, msg, help, related) -> fail_ex ?help ~related code sp msg
            | None -> fail "LINA-E-TYPE01" f.fn_span "function has no applicable script purpose")
        | purp :: rest ->
            let ctx =
              { base_ctx with purpose = purp; ret_ty = ret; in_entry = false }
            in
            (try
               Some
                 (check_body ctx owner_params f.fn_params f.fn_body
                    ~require_terminal:false "function" f.fn_span)
             with Refuse (code, sp, msg, help, related) as r ->
               let first_err =
                 match first_err with Some _ -> first_err | None -> Some (code, sp, msg, help, related)
               in
               (ignore r; try_purposes first_err rest))
      in
      let out = Option.get (try_purposes None owner_purposes) in
      (match out with
      | Fell ft ->
          if f.fn_return = None then
            (match resolve_alias base_ctx ft with
            | TUnit -> ()
            | _ ->
                fail "LINA-E-TYPE01" f.fn_span
                  "function without -> annotation must fall through with Unit (annotate the return type)")
          else unify base_ctx f.fn_span ret ft
      | _ -> ()))
    fns;
  (* entries *)
  List.iter
    (fun v ->
      List.iter
        (fun e ->
          check_reserved e.e_span "entrypoint" e.e_name;
          let ctx =
            { base_ctx with purpose = e.e_purpose; ret_ty = TBool; in_entry = true }
          in
          let purpose_ty_ok prm =
            check_param_decl ctx ~in_data:true prm
          in
          (match e.e_purpose with
          | "spending" ->
              (match e.e_params with
              | [ own; datum; redeemer ] ->
                  purpose_ty_ok datum;
                  purpose_ty_ok redeemer;
                  if not (equal_ty ctx own.p_ty (TNamed "OwnInput")) || own.p_borrow then
                    fail "LINA-E-LIN06" own.p_span
                      "spending entrypoint requires first parameter (own: OwnInput) (LINA-E-LIN06)";
                  check_reserved own.p_span "parameter" own.p_name;
                  if cls_of_ty ctx datum.p_span datum.p_ty <> CapCopy then
                    fail "LINA-E-LIN06" datum.p_span
                      "datum parameter must be a Copy data view (LINA-E-LIN06)";
                  if cls_of_ty ctx redeemer.p_span redeemer.p_ty <> CapCopy then
                    fail "LINA-E-LIN06" redeemer.p_span
                      "redeemer parameter must be a Copy data view (LINA-E-LIN06)"
              | _ ->
                  fail "LINA-E-LIN06" e.e_span
                    "spending validate(own: OwnInput, datum: D, redeemer: R) takes exactly 3 parameters (LINA-E-LIN06)")
          | "minting" ->
              (match e.e_params with
              | [ auth; redeemer ] ->
                  purpose_ty_ok redeemer;
                  if not (equal_ty ctx auth.p_ty (TNamed "MintAuth")) || auth.p_borrow then
                    fail "LINA-E-LIN06" auth.p_span
                      "minting entrypoint requires first parameter (auth: MintAuth) (LINA-E-LIN06)";
                  if cls_of_ty ctx redeemer.p_span redeemer.p_ty <> CapCopy then
                    fail "LINA-E-LIN06" redeemer.p_span
                      "minting redeemer must be Copy (LINA-E-LIN06)"
              | _ ->
                  fail "LINA-E-LIN06" e.e_span
                    "minting policy(auth: MintAuth, redeemer: R) takes exactly 2 parameters (LINA-E-LIN06)")
          | _ ->
              (* H2: generic purposes bind at most subject+redeemer *)
              if List.length e.e_params > 2 then
                fail "LINA-E-LIN06" e.e_span
                  "certifying/rewarding/voting/proposing entrypoints \
                   take at most 2 parameters (subject, redeemer) \
                   (LINA-E-LIN06)";
              List.iter
                (fun prm ->
                  purpose_ty_ok prm;
                  if is_capability (string_of_ty prm.p_ty) then
                    fail "LINA-E-PURP01" prm.p_span
                      "OwnInput/MintAuth are only legal in spending/minting entrypoints (LINA-E-PURP01)";
                  if cls_of_ty ctx prm.p_span prm.p_ty <> CapCopy then
                    fail "LINA-E-LIN06" prm.p_span
                      "non-spending/minting entrypoint parameters must be Copy (LINA-E-LIN06)")
                e.e_params;
              if e.e_params = [] then
                fail "LINA-E-LIN06" e.e_span
                  "entrypoint requires at least one parameter");
          ignore (check_body ctx v.v_params e.e_params e.e_body ~require_terminal:true "entrypoint" e.e_span))
        v.v_entries)
    validators;
  {
    ck_program = prog;
    ck_types = Hashtbl.fold (fun k v a -> (k, v) :: a) types [];
    ck_fns = Hashtbl.fold (fun k v a -> (k, v) :: a) fns [];
    ck_consts =
      Hashtbl.fold
        (fun k v a ->
          let v =
            match (v.c_ty, Hashtbl.find_opt const_inferred_tys k) with
            | None, Some t -> { v with c_ty = Some t }
            | _ -> v
          in
          (k, v) :: a)
        consts [];
    ck_validators = validators;
  }

