module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module A = Cardalog_ast
module C = Cardalog_check
module SC = Cabol_kernel.Script_context

type bnd = Val of string * IR.ty | Handle of C.handle
type env = (string * bnd) list

(* Result position of a conjunction: committed ([Req], the result type),
   a boolean test ([Bool]) or a fold step ([Fold acc]). *)
type mode = Req of IR.ty | Bool | Fold of string

exception Lower_error of D.t

let lerr ?(code = "CLOG-E3199") (loc : D.loc) msg =
  raise
    (Lower_error
       (D.error ~code ~message:msg ~primary:loc ~origin:D.Lowering
          ~language_id:"cardalog" ()))

type st = {
  an : C.analysis;
  mutable fns : IR.fn_decl list;  (** Reverse generation order. *)
  memo : (string, string) Hashtbl.t;
  mutable n : int;
  mutable specn : int;
  mutable meta_sub : (string * C.pred * string list) option;
      (** Active meta-predicate substitution while a specialized
          [H__spec_<n>] clone is generated: [(goal variable, concrete
          predicate, closure parameter names)]. *)
}

(** Active EFoldTree arm context while a tree clause body is lowered. *)
type tree_ctx = {
  tpred : C.pred;
  tri : int;
  tret : IR.ty;
  tchild : (string * string) list;  (** Source var -> TfChild binder. *)
  tlist : (string * string) list;  (** Source var -> TfChildList binder. *)
  telems : string list;
      (** Variables already holding a child result (list_elem elements
          and fold step elements over a TfChildList field). *)
}

type cx = { st : st; cid : int; tree : tree_ctx option }

let fresh st prefix =
  st.n <- st.n + 1;
  Printf.sprintf "%s%d" prefix st.n

let irname v = "u_" ^ v

let is_anon v = v = "_"

(* ------------------------------------------------------------------ *)
(* Expression builders.                                                 *)
(* ------------------------------------------------------------------ *)

let eint n loc = IR.EInt (Z.of_int n, loc)
let ebool b loc = IR.EBool (b, loc)
let evar n loc = IR.EVar (n, loc)
let binop op a b loc = IR.EBinop (op, a, b, loc)

let ty_unit = IR.TUnit

let fail_expr mode loc =
  match mode with
  | Req ty when ty = IR.TUnit -> IR.ERequire (ebool false loc, loc)
  | Req ty -> IR.EReject (ty, "cardalog: no clause applies", loc)
  | Bool -> ebool false loc
  | Fold acc -> evar acc loc

let test_then cx mode t loc rest =
  match mode with
  | Req _ -> IR.ELet (fresh cx.st "k", ty_unit, IR.ERequire (t, loc), rest (), loc)
  | Bool -> IR.EIf (t, rest (), ebool false loc, loc)
  | Fold acc -> IR.EIf (t, rest (), evar acc loc, loc)

let with_var st value ty f =
  match value with
  | IR.EVar (n, _) -> f n
  | _ ->
      let n = fresh st "m" in
      IR.ELet (n, ty, value, f n, IR.span_of_expr value)

(* ------------------------------------------------------------------ *)
(* Terms.                                                               *)
(* ------------------------------------------------------------------ *)

let find_ctor cx name = List.assoc_opt name cx.st.an.C.schema

let var_rty cx v =
  match Hashtbl.find_opt cx.st.an.C.clause_vars cx.cid with
  | Some tbl -> Hashtbl.find_opt tbl v
  | None -> None

let all_bound env (t : A.term) =
  List.for_all
    (fun v -> v <> "_" && match List.assoc_opt v env with Some (Val _) -> true | _ -> false)
    (A.term_vars [] t)

let is_const_functor f = List.mem f [ "pkh"; "policy_id"; "script_hash"; "asset_name"; "tx_id"; "bytes" ]

let const_bytes (t : A.term) f hex =
  match C.bytes_constant f hex with
  | Ok (ty, b) -> (ty, b)
  | Error m -> lerr ~code:"CLOG-E3003" t.A.tloc m

(* Exact IR types never auto-convert (a 28-byte literal is [TBytes], a key
   field is [THash28]): cross a type boundary through [Data] — the decode
   enforces the target's strict length at run time. *)
let coerce e have want loc =
  if IR.equal_ty have want then e
  else IR.EUnop (IR.DecodeData want, IR.EUnop (IR.EncodeData have, e, loc), loc)

let rec build cx env (t : A.term) : IR.expr =
  let loc = t.A.tloc in
  match t.A.t with
  | A.Int z -> IR.EInt (z, loc)
  | A.Str s -> IR.EBytes (Bytes.of_string s, loc)
  | A.Var v -> (
      match List.assoc_opt v env with
      | Some (Val (n, _)) -> evar n loc
      | _ -> lerr loc (Printf.sprintf "variable %s has no value at this point" v))
  | A.Cmp (f, [ { A.t = A.Atom hex; _ } ]) when is_const_functor f ->
      let _, b = const_bytes t f hex in
      IR.EBytes (b, loc)
  | A.Atom b when (b = "true" || b = "false") && find_ctor cx b = None ->
      ebool (b = "true") loc
  | A.Atom a | A.Cmp (a, _) -> (
      let args = match t.A.t with A.Cmp (_, xs) -> xs | _ -> [] in
      match find_ctor cx a with
      | None -> lerr loc (Printf.sprintf "unknown functor %s" a)
      | Some c -> (
          let es =
            List.map2
              (fun a ft -> coerce (build cx env a) (term_ty cx env a) ft loc)
              args c.C.c_fields
          in
          match c.C.c_ty with
          | IR.TRecord _ -> IR.EMakeRecord (c.C.c_ty, es, loc)
          | _ -> IR.EMakeVariant (c.C.c_ty, c.C.c_tag, es, loc)))
  | A.List elems ->
      build_list_as cx env (list_head_ty cx env elems) t
  | A.Cons (h, _) -> build_list_as cx env (term_ty cx env h) t

and term_ty cx env (t : A.term) : IR.ty =
  match t.A.t with
  | A.Int _ -> IR.TInt
  | A.Str _ -> IR.TBytes
  | A.Atom b when (b = "true" || b = "false") && find_ctor cx b = None -> IR.TBool
  | A.Var v -> (
      match List.assoc_opt v env with
      | Some (Val (_, ty)) -> ty
      | _ -> (
          match var_rty cx v with
          | Some r -> ( try C.resolve r with Failure _ -> IR.TOpaqueData)
          | None -> IR.TOpaqueData))
  | A.Cmp (f, [ { A.t = A.Atom hex; _ } ]) when is_const_functor f ->
      (* The literal's length/class was validated; its IR type is TBytes. *)
      ignore (const_bytes t f hex);
      IR.TBytes
  | A.Atom a | A.Cmp (a, _) -> (
      match find_ctor cx a with Some c -> c.C.c_ty | None -> IR.TOpaqueData)
  | A.List elems -> IR.TList (list_head_ty cx env elems)
  | A.Cons (h, _) -> IR.TList (term_ty cx env h)

and list_head_ty cx env = function
  | [] -> IR.TOpaqueData
  | e :: _ -> term_ty cx env e

(** Build a list term as a [TList ety] value: [EListCons] chain ending
    in [EListNil ety] (or a coerced tail variable). *)
and build_list_as cx env ety (t : A.term) : IR.expr =
  let loc = t.A.tloc in
  match t.A.t with
  | A.List [] -> IR.EListNil (ety, loc)
  | A.List (e :: es) ->
      let tail = A.mk_term loc (A.List es) in
      IR.EListCons
        (coerce (build cx env e) (term_ty cx env e) ety loc,
         build_list_as cx env ety tail, loc)
  | A.Cons (h, tl) ->
      let tl_e =
        match tl.A.t with
        | A.List _ | A.Cons _ -> build_list_as cx env ety tl
        | _ -> coerce (build cx env tl) (term_ty cx env tl) (IR.TList ety) loc
      in
      IR.EListCons (coerce (build cx env h) (term_ty cx env h) ety loc, tl_e, loc)
  | _ -> build cx env t


let rec arith cx env (t : A.term) : IR.expr =
  let loc = t.A.tloc in
  match t.A.t with
  | A.Int z -> IR.EInt (z, loc)
  | A.Var _ -> build cx env t
  | A.Cmp ("-", [ a ]) -> IR.EUnop (IR.Neg, arith cx env a, loc)
  | A.Cmp (op, [ a; b ]) ->
      let o =
        match op with
        | "+" -> IR.Add | "-" -> IR.Sub | "*" -> IR.Mul | "//" -> IR.Quot
        | "div" -> IR.Div | "mod" -> IR.Mod | _ -> IR.Rem
      in
      binop o (arith cx env a) (arith cx env b) loc
  | _ -> lerr loc "not an arithmetic expression"

(* ------------------------------------------------------------------ *)
(* Pattern matching.                                                    *)
(* ------------------------------------------------------------------ *)

(* Match [value] (of type [vty]) against [pat], extending [env] for the
   success continuation [k]. A bound variable or a ground term is an
   equality test; an unbound variable binds; a constructor destructures. *)
let rec match_pat cx env ~fail value vty (pat : A.term) (k : env -> IR.expr) :
    IR.expr =
  let loc = pat.A.tloc in
  let test () =
    IR.EIf (binop IR.Eq value (build cx env pat) loc, k env, fail (), loc)
  in
  match pat.A.t with
  | A.Var "_" -> k env
  | A.Var v -> (
      match List.assoc_opt v env with
      | Some (Val _) -> test ()
      | Some (Handle _) -> lerr loc (Printf.sprintf "%s is a context handle, not a value" v)
      | None ->
          IR.ELet (irname v, vty, value, k ((v, Val (irname v, vty)) :: env), loc))
  | A.Int _ | A.Str _ -> test ()
  | A.Cmp (f, [ { A.t = A.Atom _; _ } ]) when is_const_functor f -> test ()
  | A.List _ | A.Cons _ ->
      let elem_ty =
        match vty with IR.TList t -> t | _ -> IR.TOpaqueData
      in
      let headv = fresh cx.st "lh" and tailv = fresh cx.st "lt" in
      let nil_arm, cons_arm =
        match pat.A.t with
        | A.List [] -> (k env, fail ())
        | A.List (h :: tl) ->
            ( fail (),
              match_pat cx env ~fail (evar headv loc) elem_ty h (fun env1 ->
                  match_pat cx env1 ~fail (evar tailv loc) (IR.TList elem_ty)
                    (A.mk_term loc (A.List tl)) k) )
        | A.Cons (h, tl) ->
            ( fail (),
              match_pat cx env ~fail (evar headv loc) elem_ty h (fun env1 ->
                  match_pat cx env1 ~fail (evar tailv loc) (IR.TList elem_ty)
                    tl k) )
        | _ -> (fail (), fail ())
      in
      IR.EMatchList
        ( { IR.ml_list = value; ml_nil = nil_arm; ml_head = headv;
            ml_tail = tailv; ml_cons = cons_arm },
          loc )
  | A.Atom a | A.Cmp (a, _) -> (
      if all_bound env pat then test ()
      else
        let args = match pat.A.t with A.Cmp (_, xs) -> xs | _ -> [] in
        match find_ctor cx a with
        | None -> lerr loc (Printf.sprintf "unknown functor %s" a)
        | Some c ->
            (* R2: an opaque-Data value (e.g. [out_inline_datum(Out, D)]
               binds [D : TOpaqueData]) destructured by an exclusive
               constructor ([D = amt(X)], [D = cash(X)]) must be
               decoded to the checker's resolved concrete type first;
               projecting/matching the raw Data as a record/variant
               leaked a CIR-E-TYPE internal error. The [decode_data/2]
               sibling already decodes explicitly (vty = c_ty: no-op). *)
            let value =
              if IR.equal_ty vty c.C.c_ty then value
              else if vty = IR.TOpaqueData then
                IR.EUnop (IR.DecodeData c.C.c_ty, value, loc)
              else coerce value vty c.C.c_ty loc
            in
            with_var cx.st value c.C.c_ty (fun vn ->
                match c.C.c_ty with
                | IR.TRecord r ->
                    let items =
                      List.mapi
                        (fun i (a, (_, ft)) -> (IR.EProject (evar vn loc, i, loc), ft, a))
                        (List.combine args r.fields)
                    in
                    chain_pats cx env ~fail items k
                | IR.TVariant v ->
                    let arms =
                      List.map
                        (fun (arm : IR.variant_arm) ->
                          let binders =
                            List.map (fun (_, ft) -> (fresh cx.st "m", ft)) arm.IR.arm_fields
                          in
                          let body =
                            if arm.IR.arm_tag = c.C.c_tag then
                              chain_pats cx env ~fail
                                (List.map2 (fun (bn, ft) a -> (evar bn loc, ft, a)) binders args)
                                k
                            else fail ()
                          in
                          { IR.arm_tag = arm.IR.arm_tag; binders; arm_body = body })
                        v.arms
                    in
                    IR.EMatchVariant (evar vn loc, arms, loc)
                | _ -> lerr loc "constructor over a non-data type"))

and chain_pats cx env ~fail items k =
  match items with
  | [] -> k env
  | (value, ty, pat) :: rest ->
      match_pat cx env ~fail value ty pat (fun env' -> chain_pats cx env' ~fail rest k)

(* ------------------------------------------------------------------ *)
(* Helper functions.                                                    *)
(* ------------------------------------------------------------------ *)

let handle_of cx (t : C.rty) =
  ignore cx;
  match C.repr t with C.H h -> Some h | _ -> None

let slot_params cx (p : C.pred) =
  (* In-mode, non-handle parameters, in order. *)
  List.filter_map
    (fun i ->
      let is_meta =
        match p.C.p_meta with Some (mi, _) -> i = mi | None -> false
      in
      if is_meta then None
      else if p.C.p_modes.(i) <> C.In then None
      else
        match handle_of cx p.C.p_params.(i) with
        | Some C.H_tx -> None
        | Some _ ->
            lerr (snd (List.hd p.C.p_clauses)).A.cloc
              (Printf.sprintf
                 "%s/%d: a raw datum / redeemer / output reference cannot be passed to a \
                  predicate; decode it first"
                 p.C.p_name p.C.p_arity)
        | None -> Some i)
    (List.init p.C.p_arity Fun.id)

let head_args (c : A.clause) = match c.A.head.A.t with A.Cmp (_, a) -> a | _ -> []

let pred_ty cx (p : C.pred) i =
  ignore cx;
  if p.C.p_tree && i = p.C.p_tree_arg then IR.TOpaqueData
  else C.resolve p.C.p_params.(i)

let out_index (p : C.pred) =
  let r = ref None in
  Array.iteri (fun i m -> if m = C.Out then r := Some i) p.C.p_modes;
  !r

let literal_pred (t : A.term) =
  match t.A.t with
  | A.Atom a -> Some (a, [])
  | A.Cmp (a, xs) -> Some (a, xs)
  | _ -> None

let rec lower_goals cx env mode (goals : A.goal list) (final : env -> IR.expr) :
    IR.expr =
  match goals with
  | [] -> final env
  | g :: rest -> lower_goal cx env mode g rest final

and bool_conj cx env goals =
  lower_goals cx env Bool goals (fun _ -> ebool true (loc_of_goals goals))

and loc_of_goals = function
  | g :: _ -> g.A.gloc
  | [] ->
      { D.filename = "<cardalog>"; line_start = 1; line_end = 1; col_start = 0; col_end = 0 }

and lower_goal cx env mode (goal : A.goal) rest final : IR.expr =
  let loc = goal.A.gloc in
  let k env' = lower_goals cx env' mode rest final in
  let fail () = fail_expr mode loc in
  match goal.A.g with
  | A.True -> k env
  | A.Unify (a, b) -> (
      (* R2: an anonymous [_] side unifies with anything and binds
         nothing. [_ = _] always succeeds (the checker aligns both
         anonymous sides); [_ = X] / [X = _] leave [X] for a later
         binding goal — the anonymous side carries no runtime value
         to test or destructure, so this is a no-op continuation,
         never the both-unbound E3103 below. *)
      (match (a.A.t, b.A.t) with
       | A.Var "_", _ | _, A.Var "_" -> k env
       | _, _ -> (
      let ba = all_bound env a and bb = all_bound env b in
      let is_list_term (t : A.term) =
        match t.A.t with A.List _ | A.Cons _ -> true | _ -> false
      in
      let elem_of (t : A.term) =
        match term_ty cx env t with IR.TList et -> et | _ -> IR.TOpaqueData
      in
      match (ba, bb) with
      | true, true when is_list_term a ->
          match_pat cx env ~fail
            (build_list_as cx env (elem_of b) a) (term_ty cx env b) b k
      | true, true when is_list_term b ->
          match_pat cx env ~fail
            (build_list_as cx env (elem_of a) b) (term_ty cx env a) a k
      | true, true ->
          test_then cx mode (binop IR.Eq (build cx env a) (build cx env b) loc) loc (fun () -> k env)
      | true, false -> match_pat cx env ~fail (build cx env a) (term_ty cx env a) b k
      | false, true -> match_pat cx env ~fail (build cx env b) (term_ty cx env b) a k
      | false, false -> lerr ~code:"CLOG-E3103" loc "both sides of = are unbound")))
  | A.Is (x, e) ->
      match_pat cx env ~fail (arith cx env e) IR.TInt x k
  | A.Compare (op, a, b) ->
      (match op with
      | A.BLt | A.BLe | A.BGt | A.BGe ->
          let o =
            match op with
            | A.BLt -> IR.Lt | A.BLe -> IR.Lte | A.BGt -> IR.Gt | A.BGe -> IR.Gte
            | _ -> assert false
          in
          test_then cx mode (binop o (build cx env a) (build cx env b) loc) loc
            (fun () -> k env)
      | _ ->
          let o =
            match op with
            | A.Ge -> IR.Gte | A.Le -> IR.Lte | A.Gt -> IR.Gt | A.Lt -> IR.Lt
            | A.Num_eq -> IR.Eq | A.Num_ne -> IR.Neq
            | _ -> assert false
          in
          test_then cx mode (binop o (arith cx env a) (arith cx env b) loc) loc
            (fun () -> k env))
  | A.Not gs ->
      test_then cx mode (IR.EUnop (IR.Not, bool_conj cx env gs, loc)) loc (fun () -> k env)
  | A.Or (a, b) ->
      test_then cx mode (binop IR.Or (bool_conj cx env a) (bool_conj cx env b) loc) loc
        (fun () -> k env)
  | A.Aggregate (kind, v, gs, r) -> (
      match fuse_unique cx env mode goal rest with
      | Some e -> e
      | None ->
          let agg = lower_aggregate cx env kind v gs loc in
          match_pat cx env ~fail agg IR.TInt r k)
  | A.Call (name, args) -> (
      match C.find_pred cx.st.an name (List.length args) with
      | Some p -> lower_user_call cx env mode goal p args k
      | None ->
          if name = "call" then lower_static_call cx env mode goal args rest final k
          else lower_builtin cx env mode goal name args rest final k)

(* ---- aggregates and generators ------------------------------------ *)

and gen_items cx env (g : A.goal) =
  (* (collection, element type, per-argument items). *)
  match g.A.g with
  | A.Call (name, args) -> (
      let loc = g.A.gloc in
      match (name, args) with
      | "tx_output", [ _; i; o ] ->
          Some (IR.TxOutputs, IR.TOpaqueData, fun idx el -> [ (idx, IR.TInt, i); (el, IR.TOpaqueData, o) ])
      | "tx_signer", [ _; i; kk ] ->
          Some (IR.TxSignatories, IR.TBytes, fun idx el -> [ (idx, IR.TInt, i); (el, IR.TBytes, kk) ])
      | "tx_withdrawal", [ _; i; cred; lov ] ->
          Some
            ( IR.TxWithdrawals,
              IR.TTuple [ IR.TOpaqueData; IR.TInt ],
              fun idx el ->
                [
                  (idx, IR.TInt, i);
                  (IR.EProject (el, 0, loc), IR.TOpaqueData, cred);
                  (IR.EProject (el, 1, loc), IR.TInt, lov);
                ] )
      | "tx_input", [ _; i; id; ix ] ->
          let ref_ty =
            IR.TRecord { name = "TxOutRef"; constr_tag = 0; arity = IR.Exact_arity;
                         fields = [ ("id", IR.THash32); ("ix", IR.TInt) ] }
          in
          let in_ty =
            IR.TRecord { name = "TxInInfo"; constr_tag = 0; arity = IR.Exact_arity;
                         fields = [ ("ref", ref_ty); ("out", IR.TOpaqueData) ] }
          in
          Some
            ( IR.TxInputs, IR.TOpaqueData,
              fun idx el ->
                let r = IR.EProject (IR.EUnop (IR.DecodeData in_ty, el, loc), 0, loc) in
                [ (idx, IR.TInt, i);
                  (IR.EProject (r, 0, loc), IR.THash32, id);
                  (IR.EProject (r, 1, loc), IR.TInt, ix) ] )
      | "tx_mint", [ _; i; pol; tok; qty ] ->
          let mint_ty =
            IR.TRecord { name = "MintEntry"; constr_tag = 0; arity = IR.Exact_arity;
                         fields = [ ("policy", IR.THash28); ("token", IR.TAssetName);
                                    ("qty", IR.TInt) ] }
          in
          Some
            ( IR.TxMintFlattened, IR.TOpaqueData,
              fun idx el ->
                let m = IR.EUnop (IR.DecodeData mint_ty, el, loc) in
                [ (idx, IR.TInt, i);
                  (IR.EProject (m, 0, loc), IR.THash28, pol);
                  (IR.EProject (m, 1, loc), IR.TAssetName, tok);
                  (IR.EProject (m, 2, loc), IR.TInt, qty) ] )
      | "tx_input", [ _; i; inn ] ->
          Some
            ( IR.TxInputs, IR.TOpaqueData,
              fun idx el -> [ (idx, IR.TInt, i); (el, IR.TOpaqueData, inn) ] )
      | "tx_ref_input", [ _; i; inn ] ->
          Some
            ( IR.TxRefInputs, IR.TOpaqueData,
              fun idx el -> [ (idx, IR.TInt, i); (el, IR.TOpaqueData, inn) ] )
      | "tx_cert", [ _; i; c ] ->
          Some
            ( IR.TxCerts, IR.TOpaqueData,
              fun idx el -> [ (idx, IR.TInt, i); (el, IR.TOpaqueData, c) ] )
      | "tx_proposal", [ _; i; p ] ->
          Some
            ( IR.TxProposals, IR.TOpaqueData,
              fun idx el -> [ (idx, IR.TInt, i); (el, IR.TOpaqueData, p) ] )
      | "tx_redeemer", [ _; i; purp; red ] ->
          Some
            ( IR.TxRedeemers,
              IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ],
              fun idx el ->
                [
                  (idx, IR.TInt, i);
                  (IR.EProject (el, 0, loc), IR.TOpaqueData, purp);
                  (IR.EProject (el, 1, loc), IR.TOpaqueData, red);
                ] )
      | "tx_datum", [ _; i; h; d ] ->
          Some
            ( IR.TxDatums,
              IR.TTuple [ IR.THash32; IR.TOpaqueData ],
              fun idx el ->
                [
                  (idx, IR.TInt, i);
                  (IR.EProject (el, 0, loc), IR.THash32, h);
                  (IR.EProject (el, 1, loc), IR.TOpaqueData, d);
                ] )
      | "tx_vote", [ _; i; voter; votes ] ->
          let vty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } in
          Some
            ( IR.TxVotes, IR.TTuple [ IR.TOpaqueData; vty ],
              fun idx el ->
                [ (idx, IR.TInt, i);
                  (IR.EProject (el, 0, loc), IR.TOpaqueData, voter);
                  (IR.EProject (el, 1, loc), vty, votes) ] )
      | "list_elem", [ lst; i; e ] ->
          let lty = list_coll_ty cx env lst in
          let ety = match lty with IR.TList t -> t | _ -> IR.TOpaqueData in
          let coll = IR.UserList (build cx env lst) in
          Some (coll, ety, fun idx el -> [ (idx, IR.TInt, i); (el, ety, e) ])
      | "map_entry", [ mp; i; k; v ] ->
          let kt, vt = map_coll_tys cx env mp in
          let coll = IR.UserList (build cx env mp) in
          Some
            ( coll, IR.TTuple [ kt; vt ],
              fun idx el ->
                [ (idx, IR.TInt, i);
                  (IR.EProject (el, 0, loc), kt, k);
                  (IR.EProject (el, 1, loc), vt, v) ] )
      | _ -> ignore (cx, env); None)
  | _ -> None

(* Whether [map_entry/4]'s index can be dropped for an [EMapFold]:
   the index is [_], or a variable used nowhere else in the aggregate
   (for [count_all] the index value is irrelevant; for [sum_all] it
   must not be the summed value either). The key must also be genuinely
   read (a variable used in the remaining goals): the backend decodes
   [EMapFold] keys fail-closed as the map's key type, so a values-only
   or count fold would trap on a malformed key the source never reads
   (CU-163 row 68). Those folds take the [EFold] path, which never
   decodes an unread key. *)
and map_fold_ok kind v k rest_goals idx =
  let key_read =
    match k.A.t with
    | A.Var w ->
        w <> "_"
        && List.exists (fun g -> List.mem w (A.goal_vars [] g)) rest_goals
    | _ -> false
  in
  key_read
  &&
  match idx.A.t with
  | A.Var "_" -> true
  | A.Var w ->
      (not (List.exists (fun g -> List.mem w (A.goal_vars [] g)) rest_goals))
      && (match kind with A.Count_all -> true | A.Sum_all -> not (List.mem w (A.term_vars [] v)))
  | _ -> false

(* [sum_all]/[count_all] over [map_entry/4] with a droppable index
   folds directly over the map (EMapFold): one shared recursive
   combinator, no per-entry duplication. *)
and lower_aggregate_mapfold cx env kind v loc mp k vv rest_goals =
  let kt, vt = map_coll_tys cx env mp in
  (match (kt, vt) with
  | ((IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult), _)
  | (_, (IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult)) ->
      lerr loc "EMapFold over BLS keys or values is not supported"
  | _ -> ());
  let map_e = build cx env mp in
  let acc = fresh cx.st "acc" and key = fresh cx.st "key" and value = fresh cx.st "val" in
  let body =
    chain_pats cx env
      ~fail:(fun () -> evar acc loc)
      [ (evar key loc, kt, k); (evar value loc, vt, vv) ]
      (fun env' ->
        lower_goals cx env' (Fold acc) rest_goals (fun env'' ->
            let delta =
              match kind with
              | A.Sum_all -> build cx env'' v
              | A.Count_all -> eint 1 loc
            in
            binop IR.Add (evar acc loc) delta loc))
  in
  IR.EMapFold
    ( { IR.map_fold_map = map_e; map_fold_acc_ty = IR.TInt; map_fold_acc_init = eint 0 loc;
        map_fold_acc = acc; map_fold_key = key; map_fold_value = value; map_fold_body = body },
      loc )

(* [sum_all]/[count_all] over [between/3]: a bounded integer range
   fold (EForRange) with the static backend cap. *)
and lower_aggregate_range cx env kind v loc lo hi i rest_goals =
  (* See [lower_between_range]: the backend iterates [for_lo, for_hi). *)
  let lo_e = build cx env lo
  and hi_e = binop IR.Add (build cx env hi) (eint 1 loc) loc in
  let acc = fresh cx.st "acc" and idx = fresh cx.st "ix" in
  let body =
    chain_pats cx env
      ~fail:(fun () -> evar acc loc)
      [ (evar idx loc, IR.TInt, i) ]
      (fun env' ->
        lower_goals cx env' (Fold acc) rest_goals (fun env'' ->
            let delta =
              match kind with
              | A.Sum_all -> build cx env'' v
              | A.Count_all -> eint 1 loc
            in
            binop IR.Add (evar acc loc) delta loc))
  in
  IR.EForRange
    ( { IR.for_lo = lo_e; for_hi = hi_e; for_bound = IR.max_for_range_bound;
        for_acc_ty = IR.TInt; for_acc_init = eint 0 loc; for_acc = acc;
        for_index = idx; for_stop = None; for_body = body },
      loc )

and lower_aggregate cx env kind v gs loc =
  match gs with
  | gen :: rest_goals -> (
      match gen.A.g with
      | A.Call ("between", [ lo; hi; i ]) ->
          lower_aggregate_range cx env kind v loc lo hi i rest_goals
      | A.Call ("map_entry", [ mp; idx; k; vv ]) when map_fold_ok kind v k rest_goals idx ->
          lower_aggregate_mapfold cx env kind v loc mp k vv rest_goals
      | _ -> (
          match gen_items cx env gen with
          | None ->
              lerr ~code:"CLOG-E3120" loc "an aggregate goal must start with a ledger generator"
          | Some (coll, elem_ty, items) ->
          let acc = fresh cx.st "acc" and el = fresh cx.st "el" and ix = fresh cx.st "ix" in
          let body =
            chain_pats cx env
              ~fail:(fun () -> evar acc loc)
              (items (evar ix loc) (evar el loc))
              (fun env' ->
                lower_goals cx env' (Fold acc) rest_goals (fun env'' ->
                    let delta =
                      match kind with
                      | A.Sum_all -> build cx env'' v
                      | A.Count_all -> eint 1 loc
                    in
                    binop IR.Add (evar acc loc) delta loc))
          in
          ignore elem_ty;
          IR.EFold
            ( {
                IR.fold_coll = coll;
                fold_acc_ty = IR.TInt;
                fold_acc_init = eint 0 loc;
                fold_acc = acc;
                fold_elem = el;
                fold_index = ix;
                fold_pred = None;
                fold_body = body;
              },
              loc )))
  | [] -> lerr ~code:"CLOG-E3120" loc "empty aggregate goal"

(* [count_all(_, (Gen, F...), 1)] directly followed by the same selection
   as an existential, committed: one [EFindUnique]. *)
and fuse_unique cx env mode (goal : A.goal) rest =
  match (mode, goal.A.g, rest) with
  | ( Req rty,
      A.Aggregate (A.Count_all, _, (g1 :: filters), { A.t = A.Int one; _ }),
      g2 :: after )
    when Z.equal one Z.one -> (
      let n = List.length filters in
      let map = ref [] in
      let rec eq_term (a : A.term) (b : A.term) =
        match (a.A.t, b.A.t) with
        | A.Var "_", A.Var "_" -> true
        | A.Var x, A.Var y -> (
            if List.mem_assoc x env then x = y
            else
              match List.assoc_opt x !map with
              | Some y' -> y' = y
              | None ->
                  if List.mem_assoc y env then false
                  else (
                    map := (x, y) :: !map;
                    true))
        | A.Int x, A.Int y -> Z.equal x y
        | A.Str x, A.Str y -> x = y
        | A.Atom x, A.Atom y -> x = y
        | A.Cmp (f, xs), A.Cmp (g, ys) ->
            f = g && List.length xs = List.length ys && List.for_all2 eq_term xs ys
        | _ -> false
      in
      let eq_goal (a : A.goal) (b : A.goal) =
        match (a.A.g, b.A.g) with
        | A.Call (f, xs), A.Call (g, ys) ->
            f = g && List.length xs = List.length ys && List.for_all2 eq_term xs ys
        | _ -> false
      in
      let pure env_g (g : A.goal) =
        match g.A.g with
        | A.Call (nm, args) -> (
            match (C.find_pred cx.st.an nm (List.length args), C.builtin nm (List.length args)) with
            | None, Some _ ->
                List.for_all
                  (fun v -> v = "_" || List.mem_assoc v env_g)
                  (List.fold_left A.term_vars [] args)
            | _ -> false)
        | _ -> false
      in
      match (gen_items cx env g1, gen_items cx env g2) with
      | Some _, Some (coll, elem_ty, items)
        when eq_goal g1 g2 && List.length after >= n
             && (let pre = List.filteri (fun i _ -> i < n) after in
                 List.for_all2 eq_goal filters pre) -> (
          let pre = List.filteri (fun i _ -> i < n) after in
          let body_goals = List.filteri (fun i _ -> i >= n) after in
          let loc = goal.A.gloc in
          let el = fresh cx.st "el" and ix = fresh cx.st "ix" in
          (* The generator's own bindings (index, element) extend [env];
             the filters must be pure tests over them. *)
          let ok_env = ref None in
          ignore
            (chain_pats cx env ~fail:(fun () -> ebool false loc)
               (items (evar ix loc) (evar el loc))
               (fun env' ->
                 ok_env := Some env';
                 ebool true loc));
          match !ok_env with
          | Some env' when List.for_all (pure env') pre ->
              let pred =
                chain_pats cx env ~fail:(fun () -> ebool false loc)
                  (items (evar ix loc) (evar el loc))
                  (fun env'' -> bool_conj cx env'' pre)
              in
              let body =
                chain_pats cx env ~fail:(fun () -> fail_expr mode loc)
                  (items (evar ix loc) (evar el loc))
                  (fun env'' ->
                    lower_goals cx env'' mode body_goals (fun _ -> final_unit rty loc))
              in
              ignore elem_ty;
              Some
                (IR.EFindUnique
                   ( {
                       IR.find_coll = coll;
                       find_elem = el;
                       find_index = ix;
                       find_pred = pred;
                       find_ty = rty;
                       find_body = body;
                     },
                     loc ))
          | _ -> None)
      | _ -> None)
  | _ -> None

and final_unit rty loc =
  if rty = IR.TUnit then IR.EUnit loc else IR.EReject (rty, "cardalog: no result", loc)

(* ---- user predicates ----------------------------------------------- *)

and call_args cx env (p : C.pred) (args : A.term list) =
  List.map
    (fun i ->
      let a = List.nth args i in
      coerce (build cx env a) (term_ty cx env a) (pred_ty cx p i) a.A.tloc)
    (slot_params cx p)

and lower_user_call cx env mode (goal : A.goal) (p : C.pred) args k =
  let loc = goal.A.gloc in
  (* Inside an EFoldTree arm, a recursive call on a child binder is the
     child's already-computed result; a list-helper call folds the
     TfChildList binder with its step specialized likewise. *)
  match cx.tree with
  | Some ctx when (p.C.p_name, p.C.p_arity) = (ctx.tpred.C.p_name, ctx.tpred.C.p_arity) && p.C.p_tree ->
      let arg = List.nth args ctx.tri in
      let bind_result value =
        match out_index p with
        | Some oi ->
            match_pat cx env ~fail:(fun () -> fail_expr mode loc) value
              ctx.tret (List.nth args oi) k
        | None -> test_then cx mode value loc (fun () -> k env)
      in
      (match arg.A.t with
      | A.Var v -> (
          match List.assoc_opt v ctx.tchild with
          | Some binder -> bind_result (evar binder loc)
          | None -> (
              if List.mem v ctx.telems then
                bind_result (build cx env arg)
              else
                lerr ~code:"CLOG-E3202" loc
                  "tree-recursive call argument is not a strict subterm (checker descent violation)"))
      | _ ->
          lerr ~code:"CLOG-E3202" loc
            "tree-recursive call argument is not a strict subterm variable")
  | Some ctx -> (
      match p.C.p_helper with
      | Some (tk, li) when tk = (ctx.tpred.C.p_name, ctx.tpred.C.p_arity) ->
          lower_tree_helper cx env mode goal ctx p li args k
      | _ -> lower_user_call_inner cx env mode goal p args k)
  | None -> lower_user_call_inner cx env mode goal p args k

and lower_user_call_inner cx env mode (goal : A.goal) (p : C.pred) args k =
  let loc = goal.A.gloc in
  match p.C.p_meta with
  | Some (mi, rest_arity) ->
      (* Static meta-predicate specialization: clone the helper as a
         fresh first-order H__spec_<n> with the concrete predicate
         substituted for the goal parameter. *)
      let clo = List.nth args mi in
      let cname, extra =
        match literal_pred clo with
        | Some r -> r
        | None ->
            lerr ~code:"CLOG-E2813" clo.A.tloc
              "a meta-predicate argument must be a concrete predicate at the call site"
      in
      let cp =
        match C.find_pred cx.st.an cname (List.length extra + rest_arity) with
        | Some cp -> cp
        | None ->
            lerr ~code:"CLOG-E3004" clo.A.tloc
              (Printf.sprintf "unknown concrete predicate %s/%d" cname
                 (List.length extra + rest_arity))
      in
      let spec_args =
        call_args cx env p args
        @ List.mapi
            (fun j et ->
              coerce (build cx env et) (term_ty cx env et) (pred_ty cx cp j)
                et.A.tloc)
            extra
      in
      (match out_index p with
      | Some oi ->
          let fn = spec_func_fn cx.st p cp (List.length extra) in
          let call = IR.ECall (fn, spec_args, loc) in
          match_pat cx env ~fail:(fun () -> fail_expr mode loc) call
            (pred_ty cx p oi) (List.nth args oi) k
      | None ->
          let fn = spec_bool_fn cx.st p cp (List.length extra) in
          test_then cx mode (IR.ECall (fn, spec_args, loc)) loc (fun () -> k env))
  | None -> (
      match out_index p with
      | Some oi ->
          let fn = func_fn cx.st p in
          let call = IR.ECall (fn, call_args cx env p args, loc) in
          match_pat cx env ~fail:(fun () -> fail_expr mode loc) call
            (pred_ty cx p oi) (List.nth args oi) k
      | None -> (
          match (mode, p.C.p_exclusive) with
          | Req _, Some _ when not p.C.p_tree ->
              (* Tree predicates lower through [bool_fn]/[tree_body]
                 (EFoldTree); the inline exclusive dispatch cannot
                 type the tree argument from the caller's term. *)
              let e = inline_pred cx env p args loc in
              IR.ELet (fresh cx.st "k", ty_unit, e, k env, loc)
          | _ ->
              let fn = bool_fn cx.st p in
              test_then cx mode (IR.ECall (fn, call_args cx env p args, loc)) loc
                (fun () -> k env)))

and lower_static_call cx env mode (goal : A.goal) args rest final k =
  let loc = goal.A.gloc in
  match args with
  | [] -> lerr ~code:"CLOG-E2813" loc "call/0 has no goal argument"
  | h :: rest_args -> (
      match literal_pred h with
      | Some (cname, extra) ->
          let total = extra @ rest_args in
          if cname = "true" && extra = [] && rest_args = [] then k env
          else (
            match C.find_pred cx.st.an cname (List.length total) with
            | Some cp -> lower_user_call cx env mode goal cp total k
            | None -> (
                match C.builtin cname (List.length total) with
                | Some _ ->
                    let g2 = A.mk_goal loc (A.Call (cname, total)) in
                    lower_builtin cx env mode g2 cname total rest final k
                | None ->
                    lerr ~code:"CLOG-E3004" loc
                      (Printf.sprintf "call/…: unknown concrete predicate %s/%d"
                         cname (List.length total))))
      | None -> (
          match h.A.t with
          | A.Var v -> (
              match cx.st.meta_sub with
              | Some (mv, cp, spnames) when mv = v ->
                  let env' =
                    List.mapi
                      (fun j spn ->
                        (Printf.sprintf "$%s" spn, Val (spn, pred_ty cx cp j)))
                      spnames
                    @ env
                  in
                  let fake =
                    List.map
                      (fun spn -> A.mk_term loc (A.Var (Printf.sprintf "$%s" spn)))
                      spnames
                  in
                  lower_user_call cx env' mode goal cp (fake @ rest_args) k
              | _ ->
                  lerr ~code:"CLOG-E2813" loc
                    "dynamic meta-call: the goal variable is not the enclosing predicate's static meta-predicate parameter")
          | _ ->
              lerr ~code:"CLOG-E2813" loc
                "call/… needs a concrete predicate or the meta-predicate parameter as its first argument"))

(* Clause head: bind handles, match In patterns against [values]. *)
and head_chain cx (p : C.pred) (c : A.clause) ~values ~skip ~fail k =
  let args = head_args c in
  let env0 =
    List.concat
      (List.mapi
         (fun i (a : A.term) ->
           match (handle_of cx p.C.p_params.(i), a.A.t) with
           | Some h, A.Var v when v <> "_" -> [ (v, Handle h) ]
           | _ -> [])
         args)
  in
  let items =
    List.filter_map
      (fun i ->
        if i = skip || p.C.p_modes.(i) <> C.In then None
        else
          match List.assoc_opt i values with
          | Some (value, ty) -> Some (value, ty, List.nth args i)
          | None -> None)
      (List.init p.C.p_arity Fun.id)
  in
  chain_pats cx env0 ~fail items k

and clauses_expr cx (p : C.pred) ~values mode ~(clause_final : cx -> A.clause -> env -> IR.expr) =
  let loc = (snd (List.hd p.C.p_clauses)).A.cloc in
  let fail () = fail_expr mode loc in
  match p.C.p_clauses with
  | [ (cid, c) ] ->
      let cx' = { cx with cid } in
      head_chain cx' p c ~values ~skip:(-1) ~fail (fun env ->
          lower_goals cx' env mode c.A.body (clause_final cx' c))
  | clauses -> (
      match p.C.p_exclusive with
      | Some j when j >= 0 ->
          let value_j, ty_j = List.assoc j values in
          with_var cx.st value_j ty_j (fun vn ->
              let varms =
                match ty_j with
                | IR.TVariant { arms; _ } -> arms
                | _ -> lerr loc "internal: exclusive parameter is not a variant"
              in
              let arm_for (arm : IR.variant_arm) =
                let binders = List.map (fun (_, ft) -> (fresh cx.st "m", ft)) arm.IR.arm_fields in
                let clause =
                  List.find_opt
                    (fun (_, (c : A.clause)) ->
                      match (List.nth (head_args c) j).A.t with
                      | A.Atom a | A.Cmp (a, _) -> (
                          match find_ctor cx a with
                          | Some ct -> ct.C.c_tag = arm.IR.arm_tag
                          | None -> false)
                      | _ -> false)
                    clauses
                in
                let body =
                  match clause with
                  | None -> fail ()
                  | Some (cid, c) ->
                      let cx' = { cx with cid } in
                      let sub =
                        match (List.nth (head_args c) j).A.t with
                        | A.Cmp (_, xs) -> xs
                        | _ -> []
                      in
                      let values' = List.filter (fun (i, _) -> i <> j) values in
                      head_chain cx' p c ~values:values' ~skip:j ~fail (fun env ->
                          chain_pats cx' env ~fail
                            (List.map2 (fun (bn, ft) a -> (evar bn loc, ft, a)) binders sub)
                            (fun env' ->
                              lower_goals cx' env' mode c.A.body (clause_final cx' c)))
                in
                { IR.arm_tag = arm.IR.arm_tag; binders; arm_body = body }
              in
              IR.EMatchVariant (evar vn loc, List.map arm_for varms, loc))
      | _ -> lerr loc "internal: clauses are not exclusive")

and inline_pred cx env (p : C.pred) args loc =
  ignore loc;
  let slots = slot_params cx p in
  let loc0 = (snd (List.hd p.C.p_clauses)).A.cloc in
  (* Bind each argument value once, then dispatch. *)
  let rec bind_args acc = function
    | [] ->
        let values = List.rev acc in
        clauses_expr cx p
          ~values:(List.map (fun (i, n, ty) -> (i, (evar n loc0, ty))) values)
          (Req ty_unit)
          ~clause_final:(fun _ c _ -> IR.EUnit c.A.cloc)
    | i :: rest ->
        let a = List.nth args i in
        (* Wave-5A 5d: bind at the declared parameter type, coercing
           the argument term (like [call_args]); binding at [term_ty]
           fed e.g. a TBytes pkh literal where THash28 was expected. *)
        let ty = pred_ty cx p i in
        let e = coerce (build cx env a) (term_ty cx env a) ty a.A.tloc in
        with_var cx.st e ty (fun n -> bind_args ((i, n, ty) :: acc) rest)
  in
  bind_args [] slots

and register_fn st name ~params ~ret ~body ~span =
  st.fns <-
    { IR.fn_name = name; fn_params = params; fn_return = ret; fn_body = body; fn_span = span }
    :: st.fns

and fn_params_values cx (p : C.pred) =
  let slots = slot_params cx p in
  let params = List.map (fun i -> (Printf.sprintf "a%d" i, pred_ty cx p i)) slots in
  let values =
    List.map (fun i -> (i, (evar (Printf.sprintf "a%d" i) (snd (List.hd p.C.p_clauses)).A.cloc, pred_ty cx p i))) slots
  in
  (params, values)

and spec_name st (p : C.pred) (cp : C.pred) extra_len ~func =
  let key =
    Printf.sprintf "spec:%s/%d>%s/%d+%d:%s" p.C.p_name p.C.p_arity cp.C.p_name
      cp.C.p_arity extra_len (if func then "f" else "b")
  in
  match Hashtbl.find_opt st.memo key with
  | Some n -> (n, false)
  | None ->
      st.specn <- st.specn + 1;
      let name = Printf.sprintf "%s__spec_%d" p.C.p_name st.specn in
      Hashtbl.add st.memo key name;
      (name, true)

and with_meta_sub st (p : C.pred) (cp : C.pred) spnames f =
  let mi = fst (Option.get p.C.p_meta) in
  let mv =
    match (List.nth (head_args (snd (List.hd p.C.p_clauses))) mi).A.t with
    | A.Var v -> v
    | _ -> lerr (snd (List.hd p.C.p_clauses)).A.cloc "meta parameter head is not a variable"
  in
  let saved = st.meta_sub in
  st.meta_sub <- Some (mv, cp, spnames);
  let r = f () in
  st.meta_sub <- saved;
  r

and spec_params cx0 (p : C.pred) (cp : C.pred) extra_len =
  let params0, values = fn_params_values cx0 p in
  let spnames = List.init extra_len (fun j -> Printf.sprintf "sp%d" j) in
  let extra_params =
    List.mapi (fun j spn -> (spn, pred_ty cx0 cp j)) spnames
  in
  (params0 @ extra_params, values, spnames)

and spec_func_fn st (p : C.pred) (cp : C.pred) extra_len =
  let name, fresh = spec_name st p cp extra_len ~func:true in
  if not fresh then name
  else
    let cx0 = { st; cid = fst (List.hd p.C.p_clauses); tree = None } in
    let params, values, spnames = spec_params cx0 p cp extra_len in
    let oi = Option.get (out_index p) in
    let ret = pred_ty cx0 p oi in
    let loc = (snd (List.hd p.C.p_clauses)).A.cloc in
    let body =
      with_meta_sub st p cp spnames (fun () ->
          clauses_expr cx0 p ~values (Req ret) ~clause_final:(fun cx' c env ->
              build cx' env (List.nth (head_args c) oi)))
    in
    register_fn st name ~params ~ret ~body ~span:loc;
    name

and spec_bool_fn st (p : C.pred) (cp : C.pred) extra_len =
  let name, fresh = spec_name st p cp extra_len ~func:false in
  if not fresh then name
  else
    let cx0 = { st; cid = fst (List.hd p.C.p_clauses); tree = None } in
    let params, values, _spnames = spec_params cx0 p cp extra_len in
    let loc = (snd (List.hd p.C.p_clauses)).A.cloc in
    let clause_expr (cid, (c : A.clause)) =
      let cx' = { st; cid; tree = None } in
      with_meta_sub st p cp _spnames (fun () ->
          head_chain cx' p c ~values ~skip:(-1)
            ~fail:(fun () -> ebool false c.A.cloc)
            (fun env ->
              let e = bool_conj cx' env c.A.body in
              if c.A.body = [] then ebool true c.A.cloc else e))
    in
    let body =
      match List.map clause_expr p.C.p_clauses with
      | [] -> ebool false loc
      | e :: es -> List.fold_left (fun acc e -> binop IR.Or acc e loc) e es
    in
    register_fn st name ~params ~ret:IR.TBool ~body ~span:loc;
    name

(** Inside a tree arm: fold a TfChildList binder (already-computed
    child results) with a step predicate whose recursive call on its
    element is specialized to the identity. *)
and lower_tree_fold cx env mode (goal : A.goal) ctx (step_p : C.pred)
    list_binder extra_terms init_term out_term k =
  let loc = goal.A.gloc in
  let fail () = fail_expr mode loc in
  let oi =
    match out_index step_p with
    | Some i -> i
    | None ->
        lerr ~code:"CLOG-E3202" loc
          "a tree fold step must be a det function (one output)"
  in
  let acc_ty = pred_ty cx step_p oi in
  let arity = step_p.C.p_arity in
  let elem_idx = arity - 3 and acc0_idx = arity - 2 and acc1_idx = arity - 1 in
  let (scid, sclause) =
    match step_p.C.p_clauses with
    | [ one ] -> one
    | _ ->
        lerr ~code:"CLOG-E3202" loc
          "a tree fold step must have exactly one clause"
  in
  let shead = head_args sclause in
  let elem_var =
    match (List.nth shead elem_idx).A.t with
    | A.Var v -> v
    | _ -> lerr ~code:"CLOG-E3202" loc "tree fold step element head must be a variable"
  in
  let ctx' = { ctx with telems = elem_var :: ctx.telems } in
  let scx = { cx with cid = scid; tree = Some ctx' } in
  let acc = fresh cx.st "tacc" and el = fresh cx.st "tel" and ix = fresh cx.st "tix" in
  (* The step clause runs in a fresh scope, exactly like a call to the
     step function in [lower_foldl_list]: only its own head bindings
     (closure extras, the fold index, the element, the incoming
     accumulator) and handle parameters are visible. Caller variables
     reach the step only as closure-extra values, built in [env] above.
     The index head argument sits between the extras and the element
     (step arity = extras + 4) and is matched against the fold's real
     zero-based index [ix], so a repeated or literal index pattern
     unifies by the ordinary [match_pat] rules. *)
  let idx_idx = arity - 4 in
  if idx_idx < 0 || List.length extra_terms <> idx_idx then
    lerr ~code:"CLOG-E3202" loc
      "a tree fold step takes (Extra..., Index, Elem, Acc0, AccOut)";
  let env_s =
    List.concat
      (List.mapi
         (fun i (a : A.term) ->
           match (handle_of cx step_p.C.p_params.(i), a.A.t) with
           | Some h, A.Var v when v <> "_" -> [ (v, Handle h) ]
           | _ -> [])
         shead)
  in
  let extra_items =
    List.mapi
      (fun j et ->
        (coerce (build cx env et) (term_ty cx env et) (pred_ty cx step_p j)
           et.A.tloc,
         pred_ty cx step_p j, List.nth shead j))
      extra_terms
  in
  let items =
    extra_items
    @ [
        (evar ix loc, IR.TInt, List.nth shead idx_idx);
        (evar el loc, ctx.tret, List.nth shead elem_idx);
        (evar acc loc, acc_ty, List.nth shead acc0_idx);
      ]
  in
  let body =
    chain_pats scx env_s ~fail:(fun () -> evar acc loc) items (fun env' ->
        lower_goals scx env' (Req acc_ty) sclause.A.body (fun env'' ->
            build scx env'' (List.nth shead acc1_idx)))
  in
  let init_e =
    coerce (build cx env init_term) (term_ty cx env init_term) acc_ty
      init_term.A.tloc
  in
  let fold =
    IR.EFold
      ( { IR.fold_coll = IR.UserList (evar list_binder loc);
          fold_acc_ty = acc_ty; fold_acc_init = init_e; fold_acc = acc;
          fold_elem = el; fold_index = ix; fold_pred = None;
          fold_body = body },
        loc )
  in
  match_pat cx env ~fail fold acc_ty out_term k

(** A list-helper call inside a tree arm: the helper's single
    foldl_list folds the TfChildList binder instead of the raw list. *)
and lower_tree_helper cx env mode (goal : A.goal) ctx (hp : C.pred) li args k =
  let loc = goal.A.gloc in
  let list_term = List.nth args li in
  let binder =
    match list_term.A.t with
    | A.Var v -> (
        match List.assoc_opt v ctx.tlist with
        | Some b -> b
        | None ->
            lerr ~code:"CLOG-E3202" loc
              "list-helper argument in a tree clause must be a child-list field variable")
    | _ ->
        lerr ~code:"CLOG-E3202" loc
          "list-helper argument in a tree clause must be a child-list field variable"
  in
  let (_hcid, hclause) =
    match hp.C.p_clauses with
    | [ one ] -> one
    | _ -> lerr ~code:"CLOG-E3202" loc "a tree list helper must have one clause"
  in
  let clo, init_term, _out_term =
    match hclause.A.body with
    | [ { A.g = A.Call ("foldl_list", [ clo; _; init; out ]); _ } ] ->
        (clo, init, out)
    | _ ->
        lerr ~code:"CLOG-E3202" loc
          "a tree list helper body must be one foldl_list/4 goal"
  in
  let sname, extra_terms =
    match literal_pred clo with
    | Some r -> r
    | None -> lerr ~code:"CLOG-E3202" clo.A.tloc "list helper step must be concrete"
  in
  let step_p =
    match C.find_pred cx.st.an sname (List.length extra_terms + 4) with
    | Some sp -> sp
    | None ->
        lerr ~code:"CLOG-E3202" clo.A.tloc
          (Printf.sprintf "unknown list-helper step %s/%d" sname
             (List.length extra_terms + 4))
  in
  (* Bind the helper's other head parameters from the call arguments so
     closure/init terms built in the helper env see caller values. *)
  let fail () = fail_expr mode loc in
  let oi =
    match out_index hp with
    | Some i -> i
    | None ->
        lerr ~code:"CLOG-E3202" loc
          "a tree list helper must be a det function (one output)"
  in
  let items =
    List.filter_map
      (fun (i, ha) ->
        if i = oi then None
        else
          let ty = pred_ty cx hp i in
          Some
            (coerce (build cx env (List.nth args i))
               (term_ty cx env (List.nth args i)) ty ha.A.tloc,
             ty, ha))
      (List.mapi (fun i ha -> (i, ha)) (head_args hclause))
  in
  chain_pats cx env ~fail items (fun env_h ->
      lower_tree_fold cx env_h mode goal ctx step_p binder extra_terms
        init_term (List.nth args oi) k)

(** One EFoldTree arm per clause of a tree predicate: field patterns
    classify as TfChild / TfChildList / TfLeaf by their recursive uses
    in the clause body (mirroring the checker descent scan). *)
and tree_arm cx0 (p : C.pred) ~values ret (cid, (c : A.clause)) =
  let cx = { cx0 with cid } in
  let loc = c.A.cloc in
  let ri = p.C.p_tree_arg in
  let ctor_name, fields =
    match (List.nth (head_args c) ri).A.t with
    | A.Atom a -> (a, [])
    | A.Cmp (a, fs) -> (a, fs)
    | t ->
        lerr ~code:"CLOG-E3202" loc
          (Printf.sprintf "tree head pattern is not a constructor (tag %d)" (match t with _ -> ri))
  in
  let ctor =
    match find_ctor cx ctor_name with
    | Some ct -> ct
    | None ->
        lerr ~code:"CLOG-E3202" (List.nth (head_args c) ri).A.tloc
          (Printf.sprintf "unknown tree constructor %s" ctor_name)
  in
  let field_vars =
    let acc = ref [] in
    List.iter
      (fun f ->
        match f.A.t with A.Var v when v <> "_" -> acc := v :: !acc | _ -> ())
      fields;
    !acc
  in
  let field_kind v =
    let idx =
      let r = ref (-1) in
      List.iteri
        (fun i f ->
          match f.A.t with A.Var w when w = v -> r := i | _ -> ())
        fields;
      !r
    in
    if idx < 0 then `Other
    else
      match (List.nth ctor.C.c_raw idx).A.t with
      | A.Atom a when a = ctor.C.c_type -> `Child
      | A.Cmp ("list", [ { A.t = A.Atom a; _ } ]) when a = ctor.C.c_type ->
          `ChildList
      | _ -> `Other
  in
  let elem_map =
    let acc = ref [] in
    List.iter
      (fun gl ->
        match gl.A.g with
        | A.Call ("list_elem", [ { A.t = A.Var fv; _ }; _; { A.t = A.Var ev; _ } ])
          when List.mem fv field_vars ->
            acc := (ev, fv) :: !acc
        | _ -> ())
      c.A.body;
    !acc
  in
  let direct = ref [] and list_fields = ref [] in
  let classify_call args =
    match (List.nth args ri).A.t with
    | A.Var v when field_kind v = `Child -> direct := v :: !direct
    | A.Var v -> (
        match List.assoc_opt v elem_map with
        | Some fv -> list_fields := fv :: !list_fields
        | None -> ())
    | _ -> ()
  in
  let key = (p.C.p_name, p.C.p_arity) in
  List.iter
    (fun gl ->
      match gl.A.g with
      | A.Call (n, args) ->
          if (n, List.length args) = key then classify_call args
          else if n = "call" then (
            match args with
            | h :: rest -> (
                match literal_pred h with
                | Some (cn, extra)
                  when (cn, List.length extra + List.length rest) = key ->
                    classify_call (extra @ rest)
                | _ -> ())
            | [] -> ())
          else if n = "foldl_list" then (
            match args with
            | [ clo; { A.t = A.Var v; _ }; _; _ ] -> (
                match literal_pred clo with
                | Some (sn, extra) -> (
                    match C.find_pred cx.st.an sn (List.length extra + 4) with
                    | Some spp when spp.C.p_step_tree = Some key
                      && field_kind v = `ChildList ->
                        list_fields := v :: !list_fields
                    | _ -> ())
                | None -> ())
            | _ -> ())
          else (
            match C.find_pred cx.st.an n (List.length args) with
            | Some hp -> (
                match hp.C.p_helper with
                | Some (tk, li) when tk = key -> (
                    match (List.nth args li).A.t with
                    | A.Var v when field_kind v = `ChildList ->
                        list_fields := v :: !list_fields
                    | _ -> ())
                | _ -> ())
            | None -> ())
      | _ -> ())
    c.A.body;
  (* Every field is matched against its binder with the ordinary head
     unification rules ([chain_pats]/[match_pat]), in field order, on
     top of the environment [head_chain] built from the other head
     parameters. A field variable that is already bound there — by an
     earlier parameter or by an earlier field — is therefore an
     equality test against that binding, never a shadowing rebind. *)
  let unify_items = ref [] in
  let child_map = ref [] and list_map = ref [] in
  let specs =
    List.mapi
      (fun i fterm ->
        let schema_ty = List.nth ctor.C.c_fields i in
        let binder = fresh cx.st "tf" in
        let unify ty =
          unify_items := (evar binder fterm.A.tloc, ty, fterm) :: !unify_items
        in
        match fterm.A.t with
        | A.Var v when v <> "_" && List.mem v !direct ->
            unify ret;
            child_map := (v, binder) :: !child_map;
            IR.TfChild binder
        | A.Var v when v <> "_" && List.mem v !list_fields ->
            unify (IR.TList ret);
            list_map := (v, binder) :: !list_map;
            IR.TfChildList binder
        | A.Var v when v <> "_" ->
            unify schema_ty;
            IR.TfLeaf (binder, schema_ty)
        | A.Var _ -> IR.TfLeaf (binder, schema_ty)
        | _ ->
            unify schema_ty;
            IR.TfLeaf (binder, schema_ty))
      fields
  in
  let unify_items = List.rev !unify_items in
  let tchild = !child_map in
  let tlist = !list_map in
  let ctx =
    { tpred = p; tri = ri; tret = ret; tchild; tlist;
      telems = List.map fst elem_map }
  in
  let mode =
    match out_index p with Some _ -> Req ret | None -> Bool
  in
  let arm_body =
    head_chain cx p c ~values ~skip:ri ~fail:(fun () -> fail_expr mode loc)
      (fun env0 ->
        chain_pats cx env0 ~fail:(fun () -> fail_expr mode loc) unify_items
          (fun env2 ->
            lower_goals { cx with tree = Some ctx } env2 mode c.A.body
              (fun env3 ->
                match out_index p with
                | Some oi -> build cx env3 (List.nth (head_args c) oi)
                | None -> ebool true loc)))
  in
  { IR.ta_tag = ctor.C.c_tag; ta_arity = IR.Exact_arity; ta_fields = specs;
    ta_body = arm_body }

and tree_body st (p : C.pred) =
  let cx0 = { st; cid = fst (List.hd p.C.p_clauses); tree = None } in
  let _params, values = fn_params_values cx0 p in
  let ret =
    match out_index p with
    | Some oi -> pred_ty cx0 p oi
    | None -> IR.TBool
  in
  let loc = (snd (List.hd p.C.p_clauses)).A.cloc in
  let root = Printf.sprintf "a%d" p.C.p_tree_arg in
  let arms = List.map (tree_arm cx0 p ~values ret) p.C.p_clauses in
  IR.EFoldTree
    ( { IR.ft_root = evar root loc; ft_result_ty = ret; ft_arms = arms }, loc )

and bool_fn st (p : C.pred) =
  let key = Printf.sprintf "bool:%s/%d" p.C.p_name p.C.p_arity in
  match Hashtbl.find_opt st.memo key with
  | Some n -> n
  | None ->
      let name = Printf.sprintf "t_%s_%d" p.C.p_name p.C.p_arity in
      Hashtbl.add st.memo key name;
      let cx0 = { st; cid = fst (List.hd p.C.p_clauses); tree = None } in
      let params, values = fn_params_values cx0 p in
      let loc = (snd (List.hd p.C.p_clauses)).A.cloc in
      let clause_expr (cid, (c : A.clause)) =
        let cx' = { st; cid; tree = None } in
        head_chain cx' p c ~values ~skip:(-1)
          ~fail:(fun () -> ebool false c.A.cloc)
          (fun env -> bool_conj cx' env c.A.body |> fun e ->
             if c.A.body = [] then ebool true c.A.cloc else e)
      in
      let body =
        if p.C.p_tree then tree_body st p
        else
          match List.map clause_expr p.C.p_clauses with
          | [] -> ebool false loc
          | e :: es -> List.fold_left (fun acc e -> binop IR.Or acc e loc) e es
      in
      register_fn st name ~params ~ret:IR.TBool ~body ~span:loc;
      name

and func_fn st (p : C.pred) =
  let key = Printf.sprintf "func:%s/%d" p.C.p_name p.C.p_arity in
  match Hashtbl.find_opt st.memo key with
  | Some n -> n
  | None ->
      let name = Printf.sprintf "f_%s_%d" p.C.p_name p.C.p_arity in
      Hashtbl.add st.memo key name;
      let cx0 = { st; cid = fst (List.hd p.C.p_clauses); tree = None } in
      let params, values = fn_params_values cx0 p in
      let oi = Option.get (out_index p) in
      let ret = pred_ty cx0 p oi in
      let loc = (snd (List.hd p.C.p_clauses)).A.cloc in
      let body =
        if p.C.p_tree then tree_body st p
        else
          clauses_expr cx0 p ~values (Req ret) ~clause_final:(fun cx' c env ->
              build cx' env (List.nth (head_args c) oi))
      in
      register_fn st name ~params ~ret ~body ~span:loc;
      name

(* ---- ledger vocabulary --------------------------------------------- *)

(* The shared helper's spans are the first use site's, so the source map
   names the user's file (never a synthetic location). *)
and signed_by_fn st ty loc =
  let tag =
    match ty with
    | IR.THash28 -> "h28" | IR.THash32 -> "h32" | IR.TAssetName -> "asset"
    | _ -> "bytes"
  in
  let key = "signed_by:" ^ tag in
  match Hashtbl.find_opt st.memo key with
  | Some n -> n
  | None ->
      let name = "signed_by_" ^ tag in
      Hashtbl.add st.memo key name;
      let body =
        IR.EFold
          ( { IR.fold_coll = IR.TxSignatories; fold_acc_ty = IR.TBool;
              fold_acc_init = ebool false loc; fold_acc = "f"; fold_elem = "sg";
              fold_index = "j"; fold_pred = None;
              fold_body = binop IR.Or (evar "f" loc) (binop IR.Eq (evar "sg" loc) (evar "who" loc) loc) loc },
            loc )
      in
      register_fn st name
        ~params:[ ("who", (match ty with IR.THash28 | IR.THash32 | IR.TAssetName -> ty | _ -> IR.TBytes)) ]
        ~ret:IR.TBool ~body ~span:loc;
      name

and handle_arg env (a : A.term) =
  match a.A.t with
  | A.Var v -> (
      match List.assoc_opt v env with
      | Some (Handle h) -> h
      | _ -> lerr a.A.tloc (Printf.sprintf "%s is not a context handle" v))
  | _ -> lerr a.A.tloc "expected a context handle variable"

(** The raw multi-asset Value map: policy bytes to token bytes to quantity. *)
and value_map_ty =
  IR.TMap
    { key = IR.TBytes; value = IR.TMap { key = IR.TBytes; value = IR.TInt } }

(** [TxInfo] field 12: voter Data to the governance-action map Data. *)
and gov_votes_ty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData }

(** The statically known list type of a [list_elem/3]/[map_keys/2] argument. *)
and list_coll_ty cx env (t : A.term) =
  match term_ty cx env t with
  | (IR.TList _ as l) -> l
  | IR.TOpaqueData -> IR.TOpaqueData
  | _ ->
      lerr t.A.tloc
        "a structural list fold needs a list value (a TList or opaque Data \
         list); for maps use map_entry/4"

(** The statically known key/value types of a [map_entry/4] argument. *)
and map_coll_tys cx env (t : A.term) =
  match term_ty cx env t with
  | IR.TMap { key; value } -> (key, value)
  | _ ->
      lerr t.A.tloc
        "map_entry/4 needs a statically known map value (a TMap); for lists \
         use list_elem/3"

and map_keys_ty cx env (t : A.term) =
  match term_ty cx env t with
  | IR.TMap { key; _ } -> IR.TList key
  | _ -> lerr t.A.tloc "map_keys/2 needs a statically known map value (a TMap)"

and map_entries_ty cx env (t : A.term) =
  match term_ty cx env t with
  | IR.TMap { key; value } -> IR.TList (IR.TTuple [ key; value ])
  | _ -> lerr t.A.tloc "map_entries/2 needs a statically known map value (a TMap)"

(** Option matching for [tx_datum_by_hash/3] and [tx_redeemer_lookup/3]:
    [just(Pattern)] matches the [Some] payload (an opaque Data value),
    [nothing] requires [None], and a bare variable binds or tests the whole
    option value. *)
and lower_optdata cx env mode (goal : A.goal) opt (pat : A.term) k =
  let loc = goal.A.gloc in
  let fail () = fail_expr mode loc in
  let vv = fresh cx.st "mv" in
  let some_arm body =
    { IR.arm_tag = 0; binders = [ (vv, IR.TOpaqueData) ]; arm_body = body }
  in
  let none_arm body = { IR.arm_tag = 1; binders = []; arm_body = body } in
  match pat.A.t with
  | A.Cmp ("just", [ inner ]) ->
      let some_body =
        match_pat cx env ~fail (evar vv loc) IR.TOpaqueData inner k
      in
      (match mode with
      | Req _ | Bool -> IR.EMatchVariant (opt, [ some_arm some_body; none_arm (fail ()) ], loc)
      | Fold acc ->
          IR.EMatchVariant (opt, [ some_arm some_body; none_arm (evar acc loc) ], loc))
  | A.Atom "nothing" ->
      let none_body = k env in
      (match mode with
      | Req _ | Bool -> IR.EMatchVariant (opt, [ some_arm (fail ()); none_arm none_body ], loc)
      | Fold acc ->
          IR.EMatchVariant (opt, [ some_arm (evar acc loc); none_arm none_body ], loc))
  | A.Var v when is_anon v -> k env
  | A.Var v -> (
      match List.assoc_opt v env with
      | Some (Val _) ->
          test_then cx mode (binop IR.Eq opt (build cx env pat) loc) loc (fun () -> k env)
      | _ ->
          let ty = IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData } in
          IR.ELet (irname v, ty, opt, k ((v, Val (irname v, ty)) :: env), loc))
  | _ -> lerr pat.A.tloc "an option position takes just(Pattern), nothing or a variable"

(** Match an [Option] IR value: [Some] payload to [some_body] (binder
    [vv]), [None] to the mode's failure. *)
and match_option cx _env mode loc opt elem_ty some_body =
  let vv = fresh cx.st "mv" in
  let fail_none () =
    match mode with
    | Fold acc -> evar acc loc
    | _ -> fail_expr mode loc
  in
  let arms =
    [
      { IR.arm_tag = 0; binders = [ (vv, elem_ty) ];
        arm_body = some_body vv };
      { IR.arm_tag = 1; binders = []; arm_body = fail_none () };
    ]
  in
  IR.EMatchVariant (opt, arms, loc)

and lower_builtin cx env mode (goal : A.goal) name args rest final k =
  let loc = goal.A.gloc in
  let fail () = fail_expr mode loc in
  let nth i = List.nth args i in
  let test e = test_then cx mode e loc (fun () -> k env) in
  let bind i value ty = match_pat cx env ~fail value ty (nth i) k in
  let out_arg i = build cx env (nth i) in
  match name with
  | "tx_signed_by" ->
      let who = out_arg 1 in
      let ty = term_ty cx env (nth 1) in
      test (IR.ECall (signed_by_fn cx.st ty loc, [ who ], loc))
  | "validity_ends_before" -> test (IR.EFence (IR.EndsBefore, out_arg 1, loc))
  | "validity_ends_at_or_before" -> test (IR.EFence (IR.EndsAtOrBefore, out_arg 1, loc))
  | "validity_starts_at_or_after" -> test (IR.EFence (IR.StartsAtOrAfter, out_arg 1, loc))
  | "validity_starts_after" -> test (IR.EFence (IR.StartsAfter, out_arg 1, loc))
  | "tx_validity" -> bind 1 (IR.EValidTime loc) IR.TOpaqueData
  | "out_has_inline_datum" -> test (IR.ETxOutProj (IR.OutHasInlineDatum, out_arg 0, loc))
  | "out_lovelace" -> bind 1 (IR.ETxOutProj (IR.OutLovelace, out_arg 0, loc)) IR.TInt
  | "out_asset" ->
      bind 3
        (IR.ETxOutProj (IR.OutAsset { policy = out_arg 1; token = out_arg 2 }, out_arg 0, loc))
        IR.TInt
  | "out_pkh" ->
      if all_bound env (nth 1) then
        test (IR.ETxOutProj (IR.OutPaysPkh (out_arg 1), out_arg 0, loc))
      else bind 1 (IR.ETxOutProj (IR.OutPaymentPkh, out_arg 0, loc)) IR.TBytes
  | "out_script_hash" ->
      if all_bound env (nth 1) then
        test (IR.ETxOutProj (IR.OutPaysScript (out_arg 1), out_arg 0, loc))
      else bind 1 (IR.ETxOutProj (IR.OutScriptHash, out_arg 0, loc)) IR.THash28
  | "out_inline_datum" ->
      bind 1 (IR.ETxOutProj (IR.OutInlineDatum, out_arg 0, loc)) IR.TOpaqueData
  | "out_address" ->
      bind 1 (IR.ETxOutProj (IR.OutAddressData, out_arg 0, loc)) IR.TOpaqueData
  | "own_script_hash" ->
      ignore (handle_arg env (nth 1));
      bind 2 (IR.EOwnScriptHash loc) IR.THash28
  | "own_out_ref" ->
      ignore (handle_arg env (nth 1));
      bind 2 (IR.EOwnTxOutRef loc) IR.TOpaqueData
  | "decode_data" ->
      let pat = nth 1 in
      let ty = term_ty cx env pat in
      let raw = nth 0 in
      let value =
        match List.assoc_opt (match raw.A.t with A.Var v -> v | _ -> "") env with
        | Some (Handle C.H_raw_datum) -> IR.EDatum (ty, loc)
        | Some (Handle C.H_raw_redeemer) -> IR.ERedeemer (ty, loc)
        | Some (Val _) -> IR.EUnop (IR.DecodeData ty, build cx env raw, loc)
        | _ -> lerr raw.A.tloc "decode_data/2 needs a raw datum, redeemer or opaque data value"
      in
      match_pat cx env ~fail value ty pat k
  | "sha2_256" -> bind 1 (IR.EUnop (IR.Sha2_256, out_arg 0, loc)) IR.TBytes
  | "sha3_256" -> bind 1 (IR.EUnop (IR.Sha3_256, out_arg 0, loc)) IR.TBytes
  | "blake2b_256" -> bind 1 (IR.EUnop (IR.Blake2b_256, out_arg 0, loc)) IR.TBytes
  | "blake2b_224" -> bind 1 (IR.EUnop (IR.Blake2b_224, out_arg 0, loc)) IR.TBytes
  | "keccak_256" -> bind 1 (IR.EUnop (IR.Keccak_256, out_arg 0, loc)) IR.TBytes
  | "verify_ed25519" ->
      test (IR.ETernop (IR.VerifyEd25519, out_arg 0, out_arg 1, out_arg 2, loc))
  | "verify_ecdsa_secp256k1" ->
      test (IR.ETernop (IR.VerifyEcdsaSecp256k1, out_arg 0, out_arg 1, out_arg 2, loc))
  | "verify_schnorr_secp256k1" ->
      test (IR.ETernop (IR.VerifySchnorrSecp256k1, out_arg 0, out_arg 1, out_arg 2, loc))
  | "slice_bytes" ->
      bind 3 (IR.ETernop (IR.SliceBytes, out_arg 1, out_arg 2, out_arg 0, loc)) IR.TBytes
  | "append_bytes" -> bind 2 (IR.EBinop (IR.AppendBytes, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "cons_byte" -> bind 2 (IR.EBinop (IR.ConsByte, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "index_byte" -> bind 2 (IR.EBinop (IR.IndexByte, out_arg 0, out_arg 1, loc)) IR.TInt
  | "byte_length" -> bind 1 (IR.EUnop (IR.ByteLength, out_arg 0, loc)) IR.TInt
  | "complement_bytes" -> bind 1 (IR.EUnop (IR.ComplementBytes, out_arg 0, loc)) IR.TBytes
  | "bit_and_bytes" -> bind 2 (IR.EBinop (IR.BitAnd, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "bit_or_bytes" -> bind 2 (IR.EBinop (IR.BitOr, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "bit_xor_bytes" -> bind 2 (IR.EBinop (IR.BitXor, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "serialise_data" ->
      let e = out_arg 0 in
      let ty = term_ty cx env (nth 0) in
      let data_e =
        if IR.is_data_ty ty || ty = IR.TOpaqueData then e
        else IR.EUnop (IR.EncodeData ty, e, loc)
      in
      bind 1 (IR.EUnop (IR.SerialiseData, data_e, loc)) IR.TBytes
  | "in_out_ref" -> bind 1 (IR.ETxInProj (IR.InOutRef, out_arg 0, loc)) IR.TOpaqueData
  | "in_out_ref_txid" -> bind 1 (IR.ETxInProj (IR.InOutRefTxId, out_arg 0, loc)) IR.THash32
  | "in_out_ref_idx" -> bind 1 (IR.ETxInProj (IR.InOutRefIdx, out_arg 0, loc)) IR.TInt
  | "in_output" -> bind 1 (IR.ETxInProj (IR.InOutput, out_arg 0, loc)) IR.TOpaqueData
  | "tx_fee" -> bind 1 (IR.ETxFee loc) IR.TInt
  | "tx_id" -> bind 1 (IR.ETxId loc) IR.THash32
  | "tx_withdrawal_of" -> bind 2 (IR.EWithdrawOf (out_arg 1, loc)) IR.TInt
  | "tx_mint_qty" -> bind 3 (IR.EMintQty (out_arg 1, out_arg 2, loc)) IR.TInt
  | "value_qty" ->
      bind 3 (IR.EValueQty (out_arg 0, out_arg 1, out_arg 2, loc)) IR.TInt
  | "value_lovelace" -> bind 1 (IR.EValueLovelace (out_arg 0, loc)) IR.TInt
  | "certifying_cert" -> bind 1 (IR.EScriptInfoArg (IR.SICert, loc)) IR.TOpaqueData
  | "proposing_proc" -> bind 1 (IR.EScriptInfoArg (IR.SIProposal, loc)) IR.TOpaqueData
  | "length" -> bind 1 (IR.EListLen (out_arg 0, loc)) IR.TInt
  | "member" ->
      let elem_e = out_arg 0 in
      let list_e = out_arg 1 in
      let elem_ty = term_ty cx env (nth 0) in
      let list_ty = term_ty cx env (nth 1) in
      let elem_e' =
        match list_ty with
        | IR.TOpaqueData when not (IR.is_data_ty elem_ty) ->
            IR.EUnop (IR.EncodeData elem_ty, elem_e, loc)
        | _ -> elem_e
      in
      test (IR.EListMem (elem_e', list_e, loc))
  | "map_lookup" ->
      let map_e = out_arg 0 in
      let key_e = out_arg 1 in
      let map_ty = term_ty cx env (nth 0) in
      let value_ty =
        match map_ty with
        | IR.TMap { value; _ } -> value
        | _ -> (
            match term_ty cx env (nth 2) with
            | IR.TOpaqueData -> IR.TOpaqueData
            | t -> t)
      in
      let lookup = IR.EMapLookup (map_e, key_e, loc) in
      let opt_ty = IR.TOption { some_tag = 0; none_tag = 1; elem = value_ty } in
      ignore opt_ty;
      let vv = fresh cx.st "mv" in
      let some_body =
        match_pat cx env ~fail:(fun () -> fail_expr mode loc) (evar vv loc) value_ty (nth 2) k
      in
      let arms =
        [ { IR.arm_tag = 0; binders = [ (vv, value_ty) ]; arm_body = some_body };
          { IR.arm_tag = 1; binders = []; arm_body = fail_expr mode loc } ]
      in
      (match mode with
      | Req _ -> IR.EMatchVariant (lookup, arms, loc)
      | Bool -> IR.EMatchVariant (lookup, arms, loc)
      | Fold acc ->
          IR.EMatchVariant
            ( lookup,
              [ { IR.arm_tag = 0; binders = [ (vv, value_ty) ]; arm_body = some_body };
                { IR.arm_tag = 1; binders = []; arm_body = evar acc loc } ],
              loc ))
  | "tx_output" | "tx_signer" | "tx_withdrawal" | "tx_input" | "tx_ref_input"
  | "tx_mint" | "tx_cert" | "tx_proposal" | "tx_vote" | "tx_redeemer"
  | "tx_datum" | "list_elem" | "map_entry" | "between" ->
      lower_existential cx env mode goal rest final
  | "foldl_between" -> lower_foldl_between cx env mode goal args k
  | "foldl_list" -> lower_foldl_list cx env mode goal args k
  | "tx_datum_by_hash" ->
      lower_optdata cx env mode goal (IR.ETxDatumLookup (out_arg 1, loc)) (nth 2) k
  | "out_datum_hash" ->
      bind 1 (IR.ETxOutProj (IR.OutDatumHash, out_arg 0, loc)) IR.THash32
  | "out_value_data" ->
      bind 1 (IR.ETxOutProj (IR.OutValueData, out_arg 0, loc)) value_map_ty
  | "tx_redeemer_lookup" ->
      (* The purpose key is opaque Data. A user-declared Data constructor
         term (e.g. a Spend purpose `spend_key(Ref)` built from an input's
         out-ref) is encoded first, exactly as serialise_data/2 does, so a
         purpose can be named without a list literal. *)
      let key = out_arg 1 in
      let key_ty = term_ty cx env (nth 1) in
      let key_data =
        if key_ty = IR.TOpaqueData then key
        else IR.EUnop (IR.EncodeData key_ty, key, loc)
      in
      lower_optdata cx env mode goal (IR.ETxRedeemerLookup (key_data, loc)) (nth 2) k
  | "tx_certs" -> bind 1 (IR.ETxCerts loc) (IR.TList IR.TOpaqueData)
  | "tx_votes" -> bind 1 (IR.ETxVotes loc) gov_votes_ty
  | "tx_proposals" -> bind 1 (IR.ETxProposals loc) (IR.TList IR.TOpaqueData)
  | "tx_mint_data" -> bind 1 (IR.ETxMintData loc) value_map_ty
  | "voting_voter" ->
      bind 1 (IR.EScriptInfoArg (IR.SIVoter, loc)) IR.TOpaqueData
  | "rewarding_cred" ->
      bind 1 (IR.EScriptInfoArg (IR.SIRewardCred, loc)) IR.TOpaqueData
  | "certifying_idx" -> bind 1 (IR.EScriptInfoArg (IR.SICertIndex, loc)) IR.TInt
  | "proposing_idx" -> bind 1 (IR.EScriptInfoArg (IR.SIProposalIndex, loc)) IR.TInt
  | "map_keys" -> bind 1 (IR.EMapKeys (out_arg 0, loc)) (map_keys_ty cx env (nth 0))
  | "map_entries" ->
      bind 1 (IR.EMapEntries (out_arg 0, loc)) (map_entries_ty cx env (nth 0))
  | "integer_to_bytestring" ->
      bind 3
        (IR.ETernop (IR.IntegerToByteString, out_arg 0, out_arg 1, out_arg 2, loc))
        IR.TBytes
  | "bytestring_to_integer" ->
      bind 2 (IR.EBinop (IR.ByteStringToInteger, out_arg 0, out_arg 1, loc)) IR.TInt
  | "shift_bytes" ->
      bind 2 (IR.EBinop (IR.ShiftBytes, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "rotate_bytes" ->
      bind 2 (IR.EBinop (IR.RotateBytes, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "read_bit" -> bind 2 (IR.EBinop (IR.ReadBit, out_arg 0, out_arg 1, loc)) IR.TBool
  | "write_bits" ->
      bind 3 (IR.ETernop (IR.WriteBits, out_arg 0, out_arg 1, out_arg 2, loc)) IR.TBytes
  | "count_set_bits" ->
      bind 1 (IR.EUnop (IR.CountSetBits, out_arg 0, loc)) IR.TInt
  | "find_first_set_bit" ->
      bind 1 (IR.EUnop (IR.FindFirstSetBit, out_arg 0, loc)) IR.TInt
  | "replicate_byte" ->
      bind 2 (IR.EBinop (IR.ReplicateByte, out_arg 0, out_arg 1, loc)) IR.TBytes
  | "ripemd_160" -> bind 1 (IR.EUnop (IR.Ripemd160, out_arg 0, loc)) IR.TBytes
  | "exp_mod_integer" ->
      bind 3 (IR.ETernop (IR.ExpModInteger, out_arg 0, out_arg 1, out_arg 2, loc)) IR.TInt
  | "constr_data" ->
      bind 2 (IR.EBinop (IR.ConstrData, out_arg 0, out_arg 1, loc)) IR.TOpaqueData
  | "list_data" -> bind 1 (IR.EUnop (IR.ListData, out_arg 0, loc)) IR.TOpaqueData
  | "map_data" -> bind 1 (IR.EUnop (IR.MapData, out_arg 0, loc)) IR.TOpaqueData
  | "i_data" -> bind 1 (IR.EUnop (IR.IData, out_arg 0, loc)) IR.TOpaqueData
  | "b_data" -> bind 1 (IR.EUnop (IR.BData, out_arg 0, loc)) IR.TOpaqueData
  | "un_constr_tag" -> bind 1 (IR.EUnop (IR.UnConstrTag, out_arg 0, loc)) IR.TInt
  | "un_constr_fields" ->
      bind 1 (IR.EUnop (IR.UnConstrFields, out_arg 0, loc)) (IR.TList IR.TOpaqueData)
  | "un_i_data" -> bind 1 (IR.EUnop (IR.UnIData, out_arg 0, loc)) IR.TInt
  | "un_b_data" -> bind 1 (IR.EUnop (IR.UnBData, out_arg 0, loc)) IR.TBytes
  | "un_list_data" ->
      bind 1 (IR.EUnop (IR.UnListData, out_arg 0, loc)) (IR.TList IR.TOpaqueData)
  | "un_map_data" ->
      bind 1
        (IR.EUnop (IR.UnMapData, out_arg 0, loc))
        (IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ]))
  | "bls_g1_add" -> bind 2 (IR.EBinop (IR.BlsG1Add, out_arg 0, out_arg 1, loc)) IR.TBlsG1
  | "bls_g1_neg" -> bind 1 (IR.EUnop (IR.BlsG1Neg, out_arg 0, loc)) IR.TBlsG1
  | "bls_g1_scalar_mul" ->
      bind 2 (IR.EBinop (IR.BlsG1ScalarMul, out_arg 0, out_arg 1, loc)) IR.TBlsG1
  | "bls_g1_equal" -> test (IR.EBinop (IR.BlsG1Equal, out_arg 0, out_arg 1, loc))
  | "bls_g1_compress" ->
      bind 1 (IR.EUnop (IR.BlsG1Compress, out_arg 0, loc)) IR.TBytes
  | "bls_g1_uncompress" ->
      bind 1 (IR.EUnop (IR.BlsG1Uncompress, out_arg 0, loc)) IR.TBlsG1
  | "bls_g1_hash_to_group" ->
      bind 2 (IR.EBinop (IR.BlsG1HashToGroup, out_arg 0, out_arg 1, loc)) IR.TBlsG1
  | "bls_g2_add" -> bind 2 (IR.EBinop (IR.BlsG2Add, out_arg 0, out_arg 1, loc)) IR.TBlsG2
  | "bls_g2_neg" -> bind 1 (IR.EUnop (IR.BlsG2Neg, out_arg 0, loc)) IR.TBlsG2
  | "bls_g2_scalar_mul" ->
      bind 2 (IR.EBinop (IR.BlsG2ScalarMul, out_arg 0, out_arg 1, loc)) IR.TBlsG2
  | "bls_g2_equal" -> test (IR.EBinop (IR.BlsG2Equal, out_arg 0, out_arg 1, loc))
  | "bls_g2_compress" ->
      bind 1 (IR.EUnop (IR.BlsG2Compress, out_arg 0, loc)) IR.TBytes
  | "bls_g2_uncompress" ->
      bind 1 (IR.EUnop (IR.BlsG2Uncompress, out_arg 0, loc)) IR.TBlsG2
  | "bls_g2_hash_to_group" ->
      bind 2 (IR.EBinop (IR.BlsG2HashToGroup, out_arg 0, out_arg 1, loc)) IR.TBlsG2
  | "bls_miller_loop" ->
      bind 2 (IR.EBinop (IR.BlsMillerLoop, out_arg 0, out_arg 1, loc)) IR.TBlsMlResult
  | "bls_mul_ml_result" ->
      bind 2 (IR.EBinop (IR.BlsMulMlResult, out_arg 0, out_arg 1, loc)) IR.TBlsMlResult
  | "bls_final_verify" ->
      test (IR.EBinop (IR.BlsFinalVerify, out_arg 0, out_arg 1, loc))
  | "bytes_lt" -> test (binop IR.Lt (out_arg 0) (out_arg 1) loc)
  | "bytes_lte" -> test (binop IR.Lte (out_arg 0) (out_arg 1) loc)
  | "bytes_gt" -> test (binop IR.Gt (out_arg 0) (out_arg 1) loc)
  | "bytes_gte" -> test (binop IR.Gte (out_arg 0) (out_arg 1) loc)
  | "tx_inputs" -> bind 1 (IR.ETxInputs loc) (IR.TList IR.TOpaqueData)
  | "tx_ref_inputs" -> bind 1 (IR.ETxRefInputs loc) (IR.TList IR.TOpaqueData)
  | "tx_outputs" -> bind 1 (IR.ETxOutputs loc) (IR.TList IR.TOpaqueData)
  | "tx_withdrawals" ->
      bind 1 (IR.ETxWithdrawals loc)
        (IR.TMap { key = IR.TOpaqueData; value = IR.TInt })
  | "tx_signatories" -> bind 1 (IR.ETxSignatories loc) (IR.TList IR.TBytes)
  | "tx_redeemers" ->
      bind 1 (IR.ETxRedeemers loc)
        (IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData })
  | "tx_datums" ->
      bind 1 (IR.ETxDatums loc)
        (IR.TMap { key = IR.THash32; value = IR.TOpaqueData })
  | "reverse" ->
      let src_ty = term_ty cx env (nth 0) in
      let rev_ty =
        match src_ty with IR.TList t -> IR.TList t | _ -> IR.TList IR.TOpaqueData
      in
      bind 1 (IR.EListRev (out_arg 0, loc)) rev_ty
  | ("nth0" | "list_at") ->
      let elem_ty =
        match term_ty cx env (nth 0) with
        | IR.TList t -> t
        | _ -> IR.TOpaqueData
      in
      let opt = IR.EListAt (out_arg 0, out_arg 1, loc) in
      match_option cx env mode loc opt elem_ty (fun vv ->
          match_pat cx env ~fail:(fun () -> fail_expr mode loc)
            (evar vv loc) elem_ty (nth 2) k)
  | ("map_at" | "map_nth0") ->
      let kt, vt =
        match term_ty cx env (nth 0) with
        | IR.TMap { key; value } -> (key, value)
        | _ -> (IR.TOpaqueData, IR.TOpaqueData)
      in
      let opt = IR.EMapAt (out_arg 0, out_arg 1, loc) in
      let pair_ty = IR.TTuple [ kt; vt ] in
      if List.length args = 4 then
        match_option cx env mode loc opt pair_ty (fun vv ->
            chain_pats cx env ~fail:(fun () -> fail_expr mode loc)
              [
                (IR.EProject (evar vv loc, 0, loc), kt, nth 2);
                (IR.EProject (evar vv loc, 1, loc), vt, nth 3);
              ]
              k)
      else
        match_option cx env mode loc opt pair_ty (fun vv ->
            match_pat cx env ~fail:(fun () -> fail_expr mode loc)
              (evar vv loc) pair_ty (nth 2) k)
  | _ -> (
      (* Script parameter. *)
      match List.assoc_opt name cx.st.an.C.script_params with
      | Some ty -> match_pat cx env ~fail (evar name loc) ty (nth 0) k
      | None -> lerr loc (Printf.sprintf "no lowering for %s/%d" name (List.length args)))

(* [foldl_between(Step, Lo, Hi, V0, V)]: the accumulating bounded fold.
   One [EForRange] over [Lo..Hi] (inclusive, as [between/3]) whose body
   calls the step predicate's function with the closure arguments, the
   index and the incoming accumulator; the iteration result is the new
   accumulator. The backend lowers it to one shared recursive combinator
   (the step is emitted once), under the static [max_for_range_bound]. *)
and lower_foldl_between cx env mode (goal : A.goal) args k =
  let loc = goal.A.gloc in
  match args with
  | [ clo; lo; hi; v0; v ] ->
      let name, extra =
        match clo.A.t with
        | A.Atom n -> (n, [])
        | A.Cmp (n, xs) -> (n, xs)
        | _ -> lerr clo.A.tloc "foldl_between/5 needs a step closure"
      in
      let arity = List.length extra + 3 in
      let p =
        match C.find_pred cx.st.an name arity with
        | Some p -> p
        | None -> lerr clo.A.tloc (Printf.sprintf "no step predicate %s/%d" name arity)
      in
      let oi =
        match out_index p with
        | Some i -> i
        | None -> lerr clo.A.tloc (Printf.sprintf "step predicate %s/%d has no output argument" name arity)
      in
      let acc_ty = pred_ty cx p oi in
      let acc = fresh cx.st "fa" and idx = fresh cx.st "fi" in
      (* [$fi]/[$fa] cannot clash with a source variable. *)
      let env_s = ("$fi", Val (idx, IR.TInt)) :: ("$fa", Val (acc, acc_ty)) :: env in
      let ixt = A.mk_term loc (A.Var "$fi") and acct = A.mk_term loc (A.Var "$fa") in
      let body =
        IR.ECall (func_fn cx.st p, call_args cx env_s p (extra @ [ ixt; acct; v ]), loc)
      in
      let init = coerce (build cx env v0) (term_ty cx env v0) acc_ty v0.A.tloc in
      let fold =
        IR.EForRange
          ( { IR.for_lo = arith cx env lo;
              (* [between/3] is inclusive; the backend iterates [lo, hi). *)
              for_hi = binop IR.Add (arith cx env hi) (eint 1 loc) loc;
              for_bound = IR.max_for_range_bound; for_acc_ty = acc_ty; for_acc_init = init;
              for_acc = acc; for_index = idx; for_stop = None; for_body = body },
            loc )
      in
      match_pat cx env ~fail:(fun () -> fail_expr mode loc) fold acc_ty v k
  | _ -> lerr loc "foldl_between/5 takes (Step, Lo, Hi, V0, V)"

(* [foldl_list(Step, List, V0, V)]: the accumulating structural fold over
   a list value. One [EFold] whose body calls the step function with the
   closure arguments, the zero-based index, the element and the incoming
   accumulator (same step convention as [foldl_between], plus the
   element). *)
and lower_foldl_list cx env mode (goal : A.goal) args k =
  let loc = goal.A.gloc in
  match args with
  | [ clo; lst; v0; v ] ->
      let name, extra =
        match clo.A.t with
        | A.Atom n -> (n, [])
        | A.Cmp (n, xs) -> (n, xs)
        | _ -> lerr clo.A.tloc "foldl_list/4 needs a step closure"
      in
      let arity = List.length extra + 4 in
      let p =
        match C.find_pred cx.st.an name arity with
        | Some p -> p
        | None -> lerr clo.A.tloc (Printf.sprintf "no step predicate %s/%d" name arity)
      in
      let oi =
        match out_index p with
        | Some i -> i
        | None -> lerr clo.A.tloc (Printf.sprintf "step predicate %s/%d has no output argument" name arity)
      in
      (* Inside a tree arm, a foldl_list over a child-list field folds
         the TfChildList binder with the step specialized. *)
      (match (cx.tree, p.C.p_step_tree) with
      | Some ctx, Some tk
        when tk = (ctx.tpred.C.p_name, ctx.tpred.C.p_arity) -> (
          match lst.A.t with
          | A.Var lv -> (
              match List.assoc_opt lv ctx.tlist with
              | Some binder ->
                  lower_tree_fold cx env mode goal ctx p binder extra v0 v k
              | None ->
                  lerr ~code:"CLOG-E3202" lst.A.tloc
                    "foldl_list in a tree clause must fold a child-list field variable")
          | _ ->
              lerr ~code:"CLOG-E3202" lst.A.tloc
                "foldl_list in a tree clause must fold a child-list field variable")
      | _ ->
      let acc_ty = pred_ty cx p oi in
      let ety = match list_coll_ty cx env lst with IR.TList t -> t | _ -> IR.TOpaqueData in
      let acc = fresh cx.st "fa" and idx = fresh cx.st "fi" and el = fresh cx.st "fe" in
      let env_s =
        ("$fi", Val (idx, IR.TInt)) :: ("$fe", Val (el, ety)) :: ("$fa", Val (acc, acc_ty)) :: env
      in
      let t n = A.mk_term loc (A.Var n) in
      let body =
        IR.ECall
          ( func_fn cx.st p,
            call_args cx env_s p (extra @ [ t "$fi"; t "$fe"; t "$fa"; v ]),
            loc )
      in
      let init = coerce (build cx env v0) (term_ty cx env v0) acc_ty v0.A.tloc in
      let fold =
        IR.EFold
          ( { IR.fold_coll = IR.UserList (build cx env lst); fold_acc_ty = acc_ty;
              fold_acc_init = init; fold_acc = acc; fold_elem = el; fold_index = idx;
              fold_pred = None; fold_body = body },
            loc )
      in
      match_pat cx env ~fail:(fun () -> fail_expr mode loc) fold acc_ty v k)
  | _ -> lerr loc "foldl_list/4 takes (Step, List, V0, V)"

(* [between/3]: bounded integer range (EForRange) in existential
   position. [I] ranges over [Lo..Hi]; the static backend cap
   [max_for_range_bound] fails closed at run time on wider ranges. *)
and lower_between_range cx env mode loc lo hi i rest final =
  (match mode with
  | Fold _ -> lerr loc "a generator cannot be nested inside an aggregate goal"
  | _ -> ());
  (* The backend iterates [for_lo, for_hi); authentic Prolog [between/3]
     yields [Lo..Hi] inclusive, so the upper bound is shifted by one
     (UPLC integers are unbounded, so [Hi + 1] cannot overflow). *)
  let lo_e = build cx env lo
  and hi_e = binop IR.Add (build cx env hi) (eint 1 loc) loc in
  let idx = fresh cx.st "b" and acc = fresh cx.st "bacc" in
  let inner =
    chain_pats cx env
      ~fail:(fun () -> ebool false loc)
      [ (evar idx loc, IR.TInt, i) ]
      (fun env' -> bool_conj cx env' rest)
  in
  let fold =
    IR.EForRange
      ( { IR.for_lo = lo_e; for_hi = hi_e; for_bound = IR.max_for_range_bound;
          for_acc_ty = IR.TBool; for_acc_init = ebool false loc; for_acc = acc;
          for_index = idx; for_stop = None; for_body = binop IR.Or (evar acc loc) inner loc },
        loc )
  in
  match mode with
  | Bool -> fold
  | Req rty ->
      (* [Req] mode must RUN [final] with the satisfying element's
         bindings (the old code required the boolean fold and then
         returned [final_unit], ignoring [final] entirely, so every
         helper whose result came from a generator always rejected).
         Thread an [Option rty] accumulator: the first element whose
         [rest] goals hold (checked in Bool mode) contributes
         [final env']; no element fails like any other [Req]. *)
      let opt_ty =
        IR.TVariant
          { name = "ClogReqGen";
            arms =
              [ { IR.arm_tag = 0; arm_name = "Some";
                  arm_fields = [ ("value", rty) ] };
                { IR.arm_tag = 1; arm_name = "None"; arm_fields = [] } ] }
      in
      let accv = evar acc loc in
      let inner_req =
        chain_pats cx env
          ~fail:(fun () -> accv)
          [ (evar idx loc, IR.TInt, i) ]
          (fun env' ->
            (* Commit-first: once the accumulator holds a result, later
               elements must not evaluate [rest] at all, so the variant
               match on the accumulator comes before the [rest] check. *)
            IR.EMatchVariant
              ( accv,
                [ { IR.arm_tag = 0;
                    binders = [ (fresh cx.st "seen", rty) ];
                    arm_body = accv };
                  { IR.arm_tag = 1;
                    binders = [];
                    arm_body =
                      IR.EIf
                        ( bool_conj cx env' rest,
                          IR.EMakeVariant
                            ( opt_ty, 0,
                              [ lower_goals cx env' (Req rty) rest final ],
                              loc ),
                          accv, loc ) } ],
                loc ))
      in
      let fold_req =
        IR.EForRange
          ( { IR.for_lo = lo_e; for_hi = hi_e;
              for_bound = IR.max_for_range_bound;
              for_acc_ty = opt_ty;
              for_acc_init = IR.EMakeVariant (opt_ty, 1, [], loc);
              for_acc = acc; for_index = idx; for_stop = None;
              for_body = inner_req },
            loc )
      in
      let rv = fresh cx.st "reqv" in
      IR.EMatchVariant
        ( fold_req,
          [ { IR.arm_tag = 0; binders = [ (rv, rty) ]; arm_body = evar rv loc };
            { IR.arm_tag = 1; binders = []; arm_body = fail_expr (Req rty) loc } ],
          loc )
  | Fold _ -> lerr loc "a generator cannot be nested inside an aggregate goal"

and lower_existential cx env mode (goal : A.goal) rest final =
  let loc = goal.A.gloc in
  (match goal.A.g with
  | A.Call ("between", [ lo; hi; i ]) ->
      lower_between_range cx env mode loc lo hi i rest final
  | _ -> (
      match gen_items cx env goal with
      | None -> lerr loc "not a generator"
      | Some (coll, _, items) -> (
      let el = fresh cx.st "el" and ix = fresh cx.st "ix" and acc = fresh cx.st "ex" in
      let inner =
        chain_pats cx env
          ~fail:(fun () -> ebool false loc)
          (items (evar ix loc) (evar el loc))
          (fun env' -> bool_conj cx env' rest)
      in
      let fold =
        IR.EFold
          ( { IR.fold_coll = coll; fold_acc_ty = IR.TBool; fold_acc_init = ebool false loc;
              fold_acc = acc; fold_elem = el; fold_index = ix; fold_pred = None;
              fold_body = binop IR.Or (evar acc loc) inner loc },
            loc )
      in
      match mode with
      | Bool -> fold
      | Req rty ->
          (* See [lower_between_range]: run [final] for the first
             element satisfying [rest]; never discard it. *)
          let opt_ty =
            IR.TVariant
              { name = "ClogReqGen";
                arms =
                  [ { IR.arm_tag = 0; arm_name = "Some";
                      arm_fields = [ ("value", rty) ] };
                    { IR.arm_tag = 1; arm_name = "None"; arm_fields = [] } ] }
          in
          let accv = evar acc loc in
          let inner_req =
            chain_pats cx env
              ~fail:(fun () -> accv)
              (items (evar ix loc) (evar el loc))
              (fun env' ->
                (* Commit-first: see [lower_between_range] — match the
                   accumulator before evaluating [rest]. *)
                IR.EMatchVariant
                  ( accv,
                    [ { IR.arm_tag = 0;
                        binders = [ (fresh cx.st "seen", rty) ];
                        arm_body = accv };
                      { IR.arm_tag = 1;
                        binders = [];
                        arm_body =
                          IR.EIf
                            ( bool_conj cx env' rest,
                              IR.EMakeVariant
                                ( opt_ty, 0,
                                  [ lower_goals cx env' (Req rty) rest final ],
                                  loc ),
                              accv, loc ) } ],
                    loc ))
          in
          let fold_req =
            IR.EFold
              ( { IR.fold_coll = coll; fold_acc_ty = opt_ty;
                  fold_acc_init = IR.EMakeVariant (opt_ty, 1, [], loc);
                  fold_acc = acc; fold_elem = el; fold_index = ix;
                  fold_pred = None; fold_body = inner_req },
                loc )
          in
          let rv = fresh cx.st "reqv" in
          IR.EMatchVariant
            ( fold_req,
              [ { IR.arm_tag = 0; binders = [ (rv, rty) ];
                  arm_body = evar rv loc };
                { IR.arm_tag = 1; binders = [];
                  arm_body = fail_expr (Req rty) loc } ],
              loc )
      | Fold _ -> lerr loc "a generator cannot be nested inside an aggregate goal")))


(* ------------------------------------------------------------------ *)
(* Program.                                                             *)
(* ------------------------------------------------------------------ *)

let entry_body st (e : C.entry) : IR.expr =
  let cx = { st; cid = e.C.e_cid; tree = None } in
  let clause = e.C.e_clause in
  let loc = clause.A.cloc in
  let env0 =
    List.concat
      [
        (match e.C.e_tx with Some v -> [ (v, Handle C.H_tx) ] | None -> []);
        (match e.C.e_redeemer with Some v -> [ (v, Handle C.H_raw_redeemer) ] | None -> []);
        (match e.C.e_own_ref with Some v -> [ (v, Handle C.H_own_ref) ] | None -> []);
        (match e.C.e_raw_datum with Some v -> [ (v, Handle C.H_raw_datum) ] | None -> []);
      ]
  in
  let wrap_subject body =
    match e.C.e_subject with
    | None -> body
    | Some (v, ty) ->
        let value =
          match ty with
          | IR.TOpaqueData -> IR.EScriptSubject loc
          | _ -> IR.EUnop (IR.DecodeData ty, IR.EScriptSubject loc, loc)
        in
        let env = (v, Val (irname v, ty)) :: env0 in
        ignore env;
        IR.ELet (irname v, ty, value, body, loc)
  in
  let env1 =
    match e.C.e_subject with
    | Some (v, ty) -> (v, Val (irname v, ty)) :: env0
    | None -> env0
  in
  wrap_subject (lower_goals cx env1 (Req ty_unit) clause.A.body (fun _ -> IR.EUnit loc))

let to_program ?(check_policy = IR.Strict_lengths) (an : C.analysis) =
  let st =
    { an; fns = []; memo = Hashtbl.create 16; n = 0; specn = 0; meta_sub = None }
  in
  try
    let entries = an.C.entries in
    let body =
      match entries with
      | [ e ] -> entry_body st e
      | _ ->
          let arms =
            List.map
              (fun (e : C.entry) ->
                { IR.dispatch_purpose = e.C.e_purpose;
                  dispatch_body = entry_body st e })
              entries
          in
          let loc =
            match entries with
            | e :: _ -> e.C.e_clause.A.cloc
            | [] ->
                { D.filename = an.C.program.A.source_path; line_start = 1; line_end = 1;
                  col_start = 0; col_end = 0 }
          in
          IR.EDispatch (arms, loc)
    in
    let purpose =
      match entries with
      | [ e ] -> Some e.C.e_purpose
      | _ -> None
    in
    let prog =
      {
        IR.prog_name = an.C.module_name; language_id = Some "cardalog";
        purpose;
        script_params = an.C.script_params;
        check_policy;
        source_path = an.C.program.A.source_path;
        fns = List.rev st.fns;
        body;
      }
    in
    Ok prog
  with
  | Lower_error d -> Error [ d ]
  | Failure m ->
      Error
        [ D.error ~code:"CLOG-E3199" ~message:("internal lowering failure: " ^ m)
            ~origin:D.Lowering ~language_id:"cardalog" () ]
