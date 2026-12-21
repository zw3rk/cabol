(** AdaTalk lowering to [Cardano_ir]. Structured, [EHalt]-free:
    validators lower to [TBool] wrapped once in [ERequire];
    [check*] assertions lower to
    [ELet (_, TUnit, ERequire cond, EBool true)] so cascaded checks
    all execute and answer [Boolean]; [^] early returns in
    [ifTrue:]/[ifFalse:] blocks right-fold into [EIf].
    Monomorphization is budget-counted incrementally
    ([TALK-E-MON02] beyond 4096 expanded nodes); block-free user
    helpers become shared [IR.fn_decl]s. Deep ingress guards
    ([FAM-2]) cover every declared field of datum/redeemer/params
    (records, variants sequenced once, containers), including
    unread fields. No [EHalt], no [EListMem], no fallback
    [EReject] is ever emitted. *)
open Adatalk_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module Ck = Adatalk_check

let refuse code sp msg = raise (Refuse (code, sp, msg))

let mono_budget = 4096

type lctx = {
  ck : Ck.checked;
  counter : int ref;
  nodes : int ref;
  fns_tbl : (string * string, IR.fn_decl) Hashtbl.t;
  fns_building : (string * string, unit) Hashtbl.t;
  prog_span : span;
}

type lenv = {
  lenv_cls : string;
  lenv_purpose : Cabol_kernel.Script_context.purpose option;
  lenv_entry : bool;
  lenv_nom : (string * Ck.ty) list;
  lenv_ir : (string * IR.expr) list;
}

let tick lctx sp =
  incr lctx.nodes;
  if !(lctx.nodes) > mono_budget then
    refuse "TALK-E-MON02" sp
      "monomorphization budget exceeded (4096 expanded nodes; TALK-E-MON02)"

let fresh lctx prefix =
  incr lctx.counter;
  "at_" ^ prefix ^ "_" ^ string_of_int !(lctx.counter)

let wire_of_ty = Ck.wire_ty

let ty_of lctx env e =
  Ck.infer_in lctx.ck ~cls:env.lenv_cls ~purpose:env.lenv_purpose
    ~entry:env.lenv_entry env.lenv_nom e

let lookup_nom env sp name =
  match List.assoc_opt name env.lenv_nom with
  | Some t -> t
  | None -> refuse "TALK-E-TYPE01" sp ("unbound variable '" ^ name ^ "'")

let lookup_ir env sp name =
  match List.assoc_opt name env.lenv_ir with
  | Some e -> e
  | None -> refuse "TALK-E-TYPE01" sp ("unbound variable '" ^ name ^ "'")

let with_bindings env bindings_nom bindings_ir =
  { env with
    lenv_nom = bindings_nom @ env.lenv_nom;
    lenv_ir = bindings_ir @ env.lenv_ir }

let rec default_ir lctx ty sp =
  tick lctx sp;
  let bytes_empty = IR.EBytes (Bytes.empty, sp) in
  match ty with
  | Ck.TyPrim "Boolean" -> IR.EBool (false, sp)
  | Ck.TyPrim p when Ck.is_int_like_ty (Ck.TyPrim p) -> IR.EInt (Z.zero, sp)
  | Ck.TyPrim "Bytes" | Ck.TyPrim "String" | Ck.TyPrim "Symbol" -> bytes_empty
  | Ck.TyPrim _ ->
      let w = wire_of_ty ty in
      (match w with
      | IR.THash28 | IR.THash32 | IR.TAssetName ->
          IR.EUnop (IR.DecodeData w, IR.EUnop (IR.BData, bytes_empty, sp), sp)
      | _ -> IR.EUnop (IR.BData, bytes_empty, sp))
  | Ck.TyList e -> IR.EListNil (wire_of_ty e, sp)
  | Ck.TyOption elem ->
      IR.EListAt
        (IR.EListNil (wire_of_ty elem, sp), IR.EInt (Z.zero, sp), sp)
  | Ck.TyRecord { tr_fields; _ } ->
      IR.EMakeRecord
        ( wire_of_ty ty,
          List.map (fun (_, ft) -> default_ir lctx ft sp) tr_fields,
          sp )
  | Ck.TyVariant { tv_arms; _ } ->
      (match tv_arms with
      | [] -> IR.EUnit sp
      | (_, tag, fs) :: _ ->
          IR.EMakeVariant
            ( wire_of_ty ty, tag,
              List.map (fun (_, ft) -> default_ir lctx ft sp) fs,
              sp ))
  | Ck.TyMap _ ->
      refuse "TALK-E-TYPE01" sp "no default Dictionary value in AdaTalk lowering"
  | Ck.TyTuple _ ->
      refuse "TALK-E-TYPE01" sp "no default Tuple value in AdaTalk lowering"
  | Ck.TyBlock _ | Ck.TyAny -> IR.EInt (Z.zero, sp)
  | Ck.TyClass _ -> IR.EUnop (IR.BData, bytes_empty, sp)

(* ---------- deep ingress guards (FAM-2) ---------- *)

let rec guard_cond lctx ty expr sp =
  tick lctx sp;
  let bin op a b = IR.EBinop (op, a, b, sp) in
  let eint n = IR.EInt (n, sp) in
  let true_e = IR.EBool (true, sp) in
  match ty with
  | Ck.TyPrim "Lovelace" ->
      bin IR.And (bin IR.Gte expr (eint Z.zero))
        (bin IR.Lte expr (eint Ck.lovelace_max))
  | Ck.TyPrim "Bps" ->
      bin IR.And (bin IR.Gte expr (eint Z.zero))
        (bin IR.Lte expr (eint Ck.bps_max))
  | Ck.TyPrim ("Pkh" | "ScriptHash" | "PolicyId") ->
      bin IR.Eq (IR.EUnop (IR.ByteLength, expr, sp)) (eint (Z.of_int 28))
  | Ck.TyPrim "Hash32" ->
      bin IR.Eq (IR.EUnop (IR.ByteLength, expr, sp)) (eint (Z.of_int 32))
  | Ck.TyPrim "AssetName" ->
      bin IR.Lte (IR.EUnop (IR.ByteLength, expr, sp)) (eint (Z.of_int 32))
  | Ck.TyPrim _ | Ck.TyAny | Ck.TyClass _ | Ck.TyBlock _ -> true_e
  | Ck.TyList elem ->
      let acc = fresh lctx "gacc" and el = fresh lctx "gel"
      and idx = fresh lctx "gidx" in
      IR.EFold
        ({ fold_coll = IR.UserList expr;
          fold_acc_ty = IR.TBool;
          fold_acc_init = true_e;
          fold_acc = acc;
          fold_elem = el;
          fold_index = idx;
          fold_pred = None;
          fold_body =
            bin IR.And (IR.EVar (acc, sp))
              (guard_cond lctx elem (IR.EVar (el, sp)) sp) },         sp)
  | Ck.TyMap (k, v) ->
      let acc = fresh lctx "gacc" and key = fresh lctx "gkey"
      and value = fresh lctx "gval" in
      IR.EMapFold
        ({ map_fold_map = expr;
          map_fold_acc_ty = IR.TBool;
          map_fold_acc_init = true_e;
          map_fold_acc = acc;
          map_fold_key = key;
          map_fold_value = value;
          map_fold_body =
            bin IR.And (IR.EVar (acc, sp))
              (bin IR.And
                 (guard_cond lctx k (IR.EVar (key, sp)) sp)
                 (guard_cond lctx v (IR.EVar (value, sp)) sp)) },         sp)
  | Ck.TyOption elem ->
      let b = fresh lctx "gsome" in
      IR.EMatchVariant
        ( expr,
          [ { arm_tag = 0; binders = [ (b, wire_of_ty elem) ];
              arm_body = guard_cond lctx elem (IR.EVar (b, sp)) sp };
            { arm_tag = 1; binders = []; arm_body = true_e } ],
          sp )
  | Ck.TyTuple tys ->
      List.fold_left
        (fun acc (i, t) ->
          bin IR.And acc
            (guard_cond lctx t (IR.EProject (expr, i, sp)) sp))
        true_e (List.mapi (fun i t -> (i, t)) tys)
  | Ck.TyRecord { tr_fields; _ } ->
      List.fold_left
        (fun acc (i, (_, t)) ->
          bin IR.And acc
            (guard_cond lctx t (IR.EProject (expr, i, sp)) sp))
        true_e (List.mapi (fun i f -> (i, f)) tr_fields)
  | Ck.TyVariant { tv_arms; _ } ->
      (* sequenced once: a single match whose arm bodies are only the
         per-field guards; the continuation lives outside the match *)
      IR.EMatchVariant
        ( expr,
          List.map
            (fun (tag_i, (_, tag, fs)) ->
              ignore tag_i;
              let binders =
                List.map
                  (fun (fn, ft) ->
                    (fresh lctx ("g" ^ fn), wire_of_ty ft))
                  fs
              in
              let body =
                List.fold_left2
                  (fun acc (bn, _) (_, ft) ->
                    bin IR.And acc
                      (guard_cond lctx ft (IR.EVar (bn, sp)) sp))
                  true_e binders fs
              in
              { arm_tag = tag; IR.binders; arm_body = body })
            (List.mapi (fun i a -> (i, a)) tv_arms),
          sp )

let ingress_wrap lctx ty expr rest sp =
  let u = fresh lctx "ing" in
  IR.ELet (u, IR.TUnit, IR.ERequire (guard_cond lctx ty expr sp, sp), rest, sp)

(* ---------- statement lists & structured ^ ---------- *)

let block_stmts = function
  | { e_node = EBlockLit blk; _ } -> Some blk
  | _ -> None

let block_is_returning blk =
  match List.rev blk.blk_body with
  | { e_node = EReturn _; _ } :: _ -> true
  | _ -> false

let rec lower_stmts lctx env stmts fallback =
  match stmts with
  | [] -> fallback
  | { e_node = EReturn e; _ } :: _ -> lower_expr lctx env e
  | { e_node = EAssign (name, rhs); e_span = sp } :: rest ->
      let rhs_ty = try ty_of lctx env rhs with Refuse _ -> Ck.TyAny in
      let v = fresh lctx ("v" ^ name) in
      let rhs_ir = lower_expr lctx env rhs in
      let env' =
        { env with
          lenv_ir = (name, IR.EVar (v, sp)) :: env.lenv_ir;
          lenv_nom =
            (name, match List.assoc_opt name env.lenv_nom with
                   | Some Ck.TyAny | None -> rhs_ty
                   | Some t -> t)
            :: env.lenv_nom }
      in
      IR.ELet
        ( v, wire_of_ty rhs_ty, rhs_ir,
          lower_stmts lctx env' rest fallback,
          sp )
  | s :: rest -> (
      match if_pattern s with
      | Some (recv, Some b1, Some b2) ->
          let sty = ty_of lctx env s in
          let fb = default_ir lctx sty s.e_span in
          let v1 = lower_block_value lctx env b1 fb in
          let v2 = lower_block_value lctx env b2 fb in
          let ir =
            IR.EIf (lower_expr lctx env recv, v1, v2, s.e_span)
          in
          if (block_is_returning b1 && block_is_returning b2) || rest = []
          then ir
          else
            let u = fresh lctx "u" in
            IR.ELet
              ( u, wire_of_ty sty, ir,
                lower_stmts lctx env rest fallback,
                s.e_span )
      | Some (recv, Some b, None) ->
          (* ifTrue: [ ... ] — structured early return *)
          let sty = ty_of lctx env s in
          let fb = default_ir lctx sty s.e_span in
          let bv = lower_block_value lctx env b fb in
          let recv_ir = lower_expr lctx env recv in
          if block_is_returning b then
            IR.EIf (recv_ir, bv, lower_stmts lctx env rest fallback, s.e_span)
          else if rest = [] then IR.EIf (recv_ir, bv, fb, s.e_span)
          else begin
            let u = fresh lctx "u" in
            let then_ir =
              IR.ELet
                ( u, wire_of_ty (ty_of_block lctx env b), bv,
                  IR.EUnit s.e_span,
                  s.e_span )
            in
            IR.EIf
              ( recv_ir, then_ir, lower_stmts lctx env rest fallback,
                s.e_span )
          end
      | Some (recv, None, Some b) ->
          let sty = ty_of lctx env s in
          let fb = default_ir lctx sty s.e_span in
          let bv = lower_block_value lctx env b fb in
          let recv_ir = lower_expr lctx env recv in
          if block_is_returning b then
            IR.EIf (recv_ir, lower_stmts lctx env rest fallback, bv, s.e_span)
          else if rest = [] then IR.EIf (recv_ir, fb, bv, s.e_span)
          else begin
            let u = fresh lctx "u" in
            let else_ir =
              IR.ELet
                ( u, wire_of_ty (ty_of_block lctx env b), bv,
                  IR.EUnit s.e_span,
                  s.e_span )
            in
            IR.EIf
              ( recv_ir, lower_stmts lctx env rest fallback, else_ir,
                s.e_span )
          end
      | _ ->
          if rest = [] then lower_expr lctx env s
          else begin
            let sty = ty_of lctx env s in
            let u = fresh lctx "u" in
            IR.ELet
              ( u, wire_of_ty sty, lower_expr lctx env s,
                lower_stmts lctx env rest fallback,
                s.e_span )
          end)

and if_pattern s =
  match s.e_node with
  | ESend { recv; sel = "ifTrue:"; args = [ b ] } ->
      (match block_stmts b with Some blk -> Some (recv, Some blk, None) | None -> None)
  | ESend { recv; sel = "ifFalse:"; args = [ b ] } ->
      (match block_stmts b with Some blk -> Some (recv, None, Some blk) | None -> None)
  | ESend { recv; sel = "ifTrue:ifFalse:"; args = [ b1; b2 ] } ->
      (match block_stmts b1, block_stmts b2 with
      | Some blk1, Some blk2 -> Some (recv, Some blk1, Some blk2)
      | _ -> None)
  | _ -> None

and ty_of_block lctx env blk =
  match blk.blk_body with
  | [] -> Ck.TyAny
  | _ ->
      (try
         let fake =
           { e_node = EBlockLit blk; e_span = blk.blk_span }
         in
         match ty_of lctx env fake with
         | Ck.TyBlock (_, t) -> t
         | t -> t
       with Refuse _ -> Ck.TyAny)

and lower_block_value lctx env blk fallback =
  lower_stmts lctx env blk.blk_body fallback

and lower_expr lctx env e =
  tick lctx e.e_span;
  match e.e_node with
  | EInt n -> IR.EInt (n, e.e_span)
  | EStr s -> IR.EBytes (Bytes.of_string s, e.e_span)
  | ESym s -> IR.EBytes (Bytes.of_string s, e.e_span)
  | EBool b -> IR.EBool (b, e.e_span)
  | ENil ->
      IR.EListAt
        ( IR.EListNil (IR.TOpaqueData, e.e_span),
          IR.EInt (Z.zero, e.e_span),
          e.e_span )
  | EChar n -> IR.EInt (Z.of_int n, e.e_span)
  | EVar name ->
      let ir = lookup_ir env e.e_span name in
      (match ir with
      | IR.EVar (v, _) -> IR.EVar (v, e.e_span)
      | _ -> ir)
  | ESelf | ESuper -> self_tuple_expr lctx env e.e_span env.lenv_cls
  | EBlockLit blk ->
      lower_block_value lctx env blk (IR.EUnit e.e_span)
  | EArrayLit _ ->
      refuse "TALK-E-TYPE01" e.e_span
        "{ } literals are only valid as caseOf: arguments"
  | EAssign (name, rhs) ->
      let v = fresh lctx ("v" ^ name) in
      let rhs_ty = try ty_of lctx env rhs with Refuse _ -> Ck.TyAny in
      IR.ELet
        (v, wire_of_ty rhs_ty, lower_expr lctx env rhs, IR.EVar (v, e.e_span), e.e_span)
  | EReturn inner -> lower_expr lctx env inner
  | ESend { recv; sel; args } -> lower_send lctx env recv sel args e.e_span
  | ECascade { recv; first_sel; first_args; rest } ->
      lower_cascade lctx env recv first_sel first_args rest e.e_span

and self_tuple_expr lctx env sp cls =
  let ivars = Ck.all_ivars lctx.ck cls in
  let fields =
    List.map
      (fun (n, _) ->
        ( n,
          wire_of_ty
            (match List.assoc_opt n env.lenv_nom with
            | Some t -> t
            | None -> Ck.TyPrim "Integer") ))
      ivars
  in
  let self_ty =
    IR.TRecord
      { name = mangle ("Self_" ^ cls);
        constr_tag = 0;
        arity = IR.Exact_arity;
        fields = fields }
  in
  let values =
    List.map
      (fun (n, _) ->
        try lookup_ir env sp n
        with Refuse _ -> default_ir lctx (Ck.TyPrim "Integer") sp)
      ivars
  in
  IR.EMakeRecord (self_ty, values, sp)

(* ---------- sends ---------- *)

and assert_wrap lctx cond sp =
  let u = fresh lctx "chk" in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), IR.EBool (true, sp), sp)

and contains_block e =
  match e.e_node with
  | EBlockLit _ -> true
  | ESend { recv; args; _ } -> contains_block recv || List.exists contains_block args
  | ECascade { recv; first_args; rest; _ } ->
      contains_block recv || List.exists contains_block first_args
      || List.exists (fun (_, args, _) -> List.exists contains_block args) rest
  | EArrayLit xs -> List.exists contains_block xs
  | EAssign (_, rhs) -> contains_block rhs
  | EReturn inner -> contains_block inner
  | _ -> false

and ivar_ty lctx name =
  match List.assoc_opt name lctx.ck.Ck.ck_param_ty_of with
  | Some t -> t
  | None -> Ck.TyPrim "Integer"

and self_ty_wire lctx env cls =
  let ivars = Ck.all_ivars lctx.ck cls in
  let fields =
    List.map
      (fun (n, _) ->
        ( n,
          wire_of_ty
            (match List.assoc_opt n env.lenv_nom with
            | Some t -> t
            | None -> ivar_ty lctx n) ))
      ivars
  in
  IR.TRecord
    { name = mangle ("Self_" ^ cls);
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = fields }

and class_purpose_of lctx cls =
  let ps =
    List.filter_map
      (fun (m, p) -> if m.m_class = cls then Some p else None)
      (Ck.entries_of lctx.ck)
  in
  match ps with [ p ] -> Some p | _ -> None

and lower_send lctx env recv sel args sp =
  let recv_ty = ty_of lctx env recv in
  lower_send_on lctx env recv recv_ty sel args sp

and lower_block_arg lctx env arg binder_nom binder_ir fallback =
  match arg.e_node with
  | EBlockLit blk ->
      let env' =
        with_bindings env
          (List.combine blk.blk_params binder_nom)
          (List.combine blk.blk_params binder_ir)
      in
      lower_stmts lctx env' blk.blk_body fallback
  | _ ->
      refuse "TALK-E-TYPE01" arg.e_span "expected a block [ ... ] argument"

and lower_send_on lctx env recv recv_ty sel args sp =
  if sel = "and:" || sel = "or:" then begin
    let op = if sel = "and:" then IR.And else IR.Or in
    IR.EBinop
      ( op, lower_expr lctx env recv,
        lower_block_arg lctx env (List.hd args) [] [] (IR.EBool (false, sp)),
        sp )
  end
  else if sel = "ifTrue:ifFalse:" || sel = "ifTrue:" || sel = "ifFalse:" then begin
    let fake = { e_node = ESend { recv; sel; args }; e_span = sp } in
    let sty = try ty_of lctx env fake with Refuse _ -> Ck.TyAny in
    let fb = default_ir lctx sty sp in
    match sel with
    | "ifTrue:ifFalse:" ->
        IR.EIf
          ( lower_expr lctx env recv,
            lower_block_arg lctx env (List.nth args 0) [] [] fb,
            lower_block_arg lctx env (List.nth args 1) [] [] fb,
            sp )
    | "ifTrue:" ->
        IR.EIf
          ( lower_expr lctx env recv,
            lower_block_arg lctx env (List.hd args) [] [] fb,
            fb,
            sp )
    | _ ->
        IR.EIf
          ( lower_expr lctx env recv,
            fb,
            lower_block_arg lctx env (List.hd args) [] [] fb,
            sp )
  end
  else if sel = "caseOf:" then lower_case_of lctx env recv recv_ty args sp
  else if sel = "value" || (String.length sel >= 5 && String.sub sel 0 5 = "value") then
    (match recv.e_node with
    | EBlockLit blk ->
        let arg_irs = List.map (lower_expr lctx env) args in
        let arg_tys =
          List.map (fun a -> try ty_of lctx env a with Refuse _ -> Ck.TyAny) args
        in
        let env' =
          with_bindings env (List.combine blk.blk_params arg_tys)
            (List.combine blk.blk_params arg_irs)
        in
        lower_stmts lctx env' blk.blk_body (IR.EUnit sp)
    | _ -> lower_send_general lctx env recv recv_ty sel args sp)
  else lower_send_general lctx env recv recv_ty sel args sp

and lower_case_of lctx env recv recv_ty args sp =
  let (vname, varms) =
    match recv_ty with
    | Ck.TyVariant { tv_name; tv_arms } -> (tv_name, tv_arms)
    | _ -> refuse "TALK-E-TYPE01" sp "caseOf: needs a variant receiver"
  in
  ignore vname;
  let elems =
    match (List.hd args).e_node with
    | EArrayLit xs -> xs
    | _ -> refuse "TALK-E-TYPE01" sp "caseOf: needs { } arms"
  in
  let fb =
    let fake =
      { e_node = ESend { recv; sel = "caseOf:"; args }; e_span = sp }
    in
    let sty = try ty_of lctx env fake with Refuse _ -> Ck.TyAny in
    default_ir lctx sty sp
  in
  let arms =
    List.map
      (fun elem ->
        let (pat, body) =
          match elem.e_node with
          | ESend { recv = p; sel = "->"; args = [ b ] } -> (p, b)
          | _ -> refuse "TALK-E-TYPE01" elem.e_span "caseOf: bad arm"
        in
        let blk_pat =
          match pat.e_node with
          | EBlockLit blk -> blk
          | _ -> refuse "TALK-E-TYPE01" pat.e_span "caseOf: bad pattern"
        in
        let arm_name =
          match blk_pat.blk_body with
          | [ { e_node = ESym s; _ } ] -> s
          | _ -> refuse "TALK-E-TYPE01" pat.e_span "caseOf: pattern must be [ #Arm ]"
        in
        let (_, tag, fields) =
          match List.find_opt (fun (n, _, _) -> n = arm_name) varms with
          | Some a -> a
          | None -> refuse "TALK-E-TYPE01" pat.e_span ("unknown arm #" ^ arm_name)
        in
        let blk_body =
          match body.e_node with
          | EBlockLit blk -> blk
          | _ -> refuse "TALK-E-TYPE01" body.e_span "caseOf: arm body must be a block"
        in
        let binder_vars =
          List.map (fun (fn, ft) -> (fresh lctx ("a" ^ fn), ft)) fields
        in
        let binders =
          List.map (fun (bn, ft) -> (bn, wire_of_ty ft)) binder_vars
        in
        let env' =
          with_bindings env
            (List.combine blk_body.blk_params (List.map snd binder_vars))
            (List.combine blk_body.blk_params
               (List.map
                  (fun (bn, _) -> IR.EVar (bn, sp))
                  binder_vars))
        in
        ({ arm_tag = tag;
           binders;
           arm_body = lower_stmts lctx env' blk_body.blk_body fb }
          : IR.match_arm))
      elems
  in
  IR.EMatchVariant (lower_expr lctx env recv, arms, sp)

and lower_cascade lctx env recv first_sel first_args rest sp =
  let recv_ty = ty_of lctx env recv in
  let msgs =
    (if first_sel = "" then [] else [ (first_sel, first_args, sp) ]) @ rest
  in
  match msgs with
  | [] -> lower_expr lctx env recv
  | _ ->
      let rv = fresh lctx "recv" in
      let synth = { e_node = EVar rv; e_span = sp } in
      let recv_ir = lower_expr lctx env recv in
      let env' =
        { env with
          lenv_nom = (rv, recv_ty) :: env.lenv_nom;
          lenv_ir = (rv, recv_ir) :: env.lenv_ir }
      in
      let rec seq envcur = function
        | [] -> IR.EUnit sp
        | [ (sel, args, msp) ] -> lower_send_on lctx envcur synth recv_ty sel args msp
        | (sel, args, msp) :: rest' ->
            let fake =
              { e_node = ESend { recv = synth; sel; args }; e_span = msp }
            in
            let mty =
              try ty_of lctx envcur fake with Refuse _ -> Ck.TyAny
            in
            let u = fresh lctx "casc" in
            IR.ELet
              ( u, wire_of_ty mty,
                lower_send_on lctx envcur synth recv_ty sel args msp,
                seq envcur rest',
                msp )
      in
      IR.ELet (rv, wire_of_ty recv_ty, recv_ir, seq env' msgs, sp)

and fold_coll_for lctx env recv recv_ty =
  match recv.e_node with
  | ESend { sel = "signatories"; _ } -> (IR.TxSignatories, Ck.TyPrim "Pkh")
  | ESend { sel = "outputs"; _ } -> (IR.TxOutputs, Ck.TyPrim "TxOut")
  | ESend { sel = "mintFlattened"; _ } | ESend { sel = "mint"; _ } ->
      (IR.TxMintFlattened, Ck.mint_entry_ty)
  | ESend { sel = "inputs"; _ } -> (IR.TxInputs, Ck.TyPrim "TxIn")
  | ESend { sel = "refInputs"; _ } -> (IR.TxRefInputs, Ck.TyPrim "TxIn")
  | _ ->
      let elem =
        match recv_ty with Ck.TyList e -> e | _ -> Ck.TyAny
      in
      (IR.UserList (lower_expr lctx env recv), elem)

and elem_expr_for _lctx coll elem_nom el sp =
  match coll with
  | IR.TxMintFlattened ->
      IR.EUnop (IR.DecodeData (wire_of_ty Ck.mint_entry_ty), IR.EVar (el, sp), sp)
  | IR.TxSignatories ->
      (match wire_of_ty elem_nom with
      | (IR.THash28 | IR.THash32 | IR.TAssetName) as w ->
          IR.EUnop
            (IR.DecodeData w, IR.EUnop (IR.BData, IR.EVar (el, sp), sp), sp)
      | _ -> IR.EVar (el, sp))
  | _ -> IR.EVar (el, sp)

and make_fold lctx coll ~acc_wire ~init ~elem_nom sp body_fn =
  let acc = fresh lctx "acc" and el = fresh lctx "elem"
  and idx = fresh lctx "idx" in
  let elem_expr = elem_expr_for lctx coll elem_nom el sp in
  let body = body_fn acc elem_expr el idx in
  ignore elem_nom;
  IR.EFold
    ({ fold_coll = coll;
      fold_acc_ty = acc_wire;
      fold_acc_init = init;
      fold_acc = acc;
      fold_elem = el;
      fold_index = idx;
      fold_pred = None;
      fold_body = body },     sp)

and lower_list_send lctx env _recv recv_ty coll elem_nom sel args sp =
  let acc_var_ir acc = IR.EVar (acc, sp) in
  (* generic fold body builder: given acc/elem var names, build env' *)
  let fold_with ~acc_wire ~init body_fn =
    make_fold lctx coll ~acc_wire ~init ~elem_nom sp body_fn
  in
  match sel with
  | "select:" | "reject:" ->
      let arg = List.hd args in
      let result =
        fold_with ~acc_wire:(IR.TList (wire_of_ty elem_nom))
          ~init:(IR.EListNil (wire_of_ty elem_nom, sp))
          (fun acc elem_expr _el _idx ->
            let env' =
              with_bindings env
                [ (block_param_name arg 0, elem_nom) ]
                [ (block_param_name arg 0, elem_expr) ]
            in
            let pred =
              lower_block_arg lctx env' arg [ elem_nom ] [ elem_expr ]
                (IR.EBool (false, sp))
            in
            let pred =
              if sel = "reject:" then IR.EUnop (IR.Not, pred, sp) else pred
            in
            IR.EIf
              ( pred,
                IR.EListCons (elem_expr, acc_var_ir acc, sp),
                acc_var_ir acc,
                sp ))
      in
      IR.EListRev (result, sp)
  | "collect:" ->
      let arg = List.hd args in
      let result_ty =
        let env' =
          with_bindings env
            [ (block_param_name arg 0, elem_nom) ]
            [ (block_param_name arg 0, default_ir lctx elem_nom sp) ]
        in
        match (try ty_of lctx env' arg with Refuse _ -> Ck.TyAny) with
        | Ck.TyBlock (_, t) -> t
        | _ -> Ck.TyAny
      in
      let result =
        fold_with ~acc_wire:(IR.TList (wire_of_ty result_ty))
          ~init:(IR.EListNil (wire_of_ty result_ty, sp))
          (fun acc elem_expr _el _idx ->
            let env' =
              with_bindings env
                [ (block_param_name arg 0, elem_nom) ]
                [ (block_param_name arg 0, elem_expr) ]
            in
            let body =
              lower_block_arg lctx env' arg [ elem_nom ] [ elem_expr ]
                (default_ir lctx result_ty sp)
            in
            IR.EListCons (body, acc_var_ir acc, sp))
      in
      IR.EListRev (result, sp)
  | "anySatisfy:" | "allSatisfy:" ->
      let arg = List.hd args in
      let initv = sel = "allSatisfy:" in
      let op = if sel = "anySatisfy:" then IR.Or else IR.And in
      fold_with ~acc_wire:IR.TBool ~init:(IR.EBool (initv, sp))
        (fun acc elem_expr _el _idx ->
          let env' =
            with_bindings env
              [ (block_param_name arg 0, elem_nom) ]
              [ (block_param_name arg 0, elem_expr) ]
          in
          let pred =
            lower_block_arg lctx env' arg [ elem_nom ] [ elem_expr ]
              (IR.EBool (false, sp))
          in
          IR.EBinop (op, acc_var_ir acc, pred, sp))
  | "inject:into:" ->
      let init_ty = ty_of lctx env (List.nth args 0) in
      let init_ir = lower_expr lctx env (List.nth args 0) in
      let arg = List.nth args 1 in
      fold_with ~acc_wire:(wire_of_ty init_ty) ~init:init_ir
        (fun acc elem_expr _el _idx ->
          let env' =
            with_bindings env
              [ (block_param_name arg 0, init_ty);
                (block_param_name arg 1, elem_nom) ]
              [ (block_param_name arg 0, acc_var_ir acc);
                (block_param_name arg 1, elem_expr) ]
          in
          lower_block_arg lctx env' arg [ init_ty; elem_nom ]
            [ acc_var_ir acc; elem_expr ]
            (default_ir lctx init_ty sp))
  | "detect:ifNone:" ->
      let opt_ty =
        IR.TVariant
          { name = "DetectOption";
            arms =
              [ { arm_tag = 0; arm_name = "Some";
                  arm_fields = [ ("value", wire_of_ty elem_nom) ] };
                { arm_tag = 1; arm_name = "None"; arm_fields = [] } ] }
      in
      let folded =
        fold_with ~acc_wire:opt_ty
          ~init:(IR.EMakeVariant (opt_ty, 1, [], sp))
          (fun acc elem_expr _el _idx ->
            let some_b = fresh lctx "some" in
            let pred_arg = List.nth args 0 in
            let env' =
              with_bindings env
                [ (block_param_name pred_arg 0, elem_nom) ]
                [ (block_param_name pred_arg 0, elem_expr) ]
            in
            let pred =
              lower_block_arg lctx env' pred_arg [ elem_nom ] [ elem_expr ]
                (IR.EBool (false, sp))
            in
            IR.EMatchVariant
              ( acc_var_ir acc,
                [ { arm_tag = 0;
                    binders = [ (some_b, wire_of_ty elem_nom) ];
                    arm_body = IR.EVar (acc, sp) };
                  { arm_tag = 1; binders = [];
                    arm_body =
                      IR.EIf
                        ( pred,
                          IR.EMakeVariant (opt_ty, 0, [ elem_expr ], sp),
                          IR.EMakeVariant (opt_ty, 1, [], sp),
                          sp ) } ],
                sp ))
      in
      let res_b = fresh lctx "det" in
      IR.EMatchVariant
        ( folded,
          [ { arm_tag = 0;
              binders = [ (res_b, wire_of_ty elem_nom) ];
              arm_body = IR.EVar (res_b, sp) };
            { arm_tag = 1; binders = [];
              arm_body =
                lower_block_arg lctx env (List.nth args 1) [] []
                  (default_ir lctx elem_nom sp) } ],
          sp )
  | "detectUnique:" ->
      let el = fresh lctx "elem" and idx = fresh lctx "idx" in
      let elem_expr = elem_expr_for lctx coll elem_nom el sp in
      let arg = List.hd args in
      let env' =
        with_bindings env
          [ (block_param_name arg 0, elem_nom) ]
          [ (block_param_name arg 0, elem_expr) ]
      in
      let pred =
        lower_block_arg lctx env' arg [ elem_nom ] [ elem_expr ]
          (IR.EBool (false, sp))
      in
      IR.EFindUnique
        ({ find_coll = coll;
          find_elem = el;
          find_index = idx;
          find_pred = pred;
          find_ty = wire_of_ty elem_nom;
          find_body = elem_expr },         sp)
  | "do:" ->
      let arg = List.hd args in
      fold_with ~acc_wire:(IR.TList (wire_of_ty elem_nom))
        ~init:(IR.EListNil (wire_of_ty elem_nom, sp))
        (fun acc elem_expr _el _idx ->
          let env' =
            with_bindings env
              [ (block_param_name arg 0, elem_nom) ]
              [ (block_param_name arg 0, elem_expr) ]
          in
          let body =
            lower_block_arg lctx env' arg [ elem_nom ] [ elem_expr ]
              (IR.EUnit sp)
          in
          let u = fresh lctx "do" in
          let body_ty =
            match ty_of lctx env' arg with
            | Ck.TyBlock (_, t) -> t
            | _ -> Ck.TyAny
          in
          IR.ELet
            ( u, wire_of_ty body_ty, body,
              IR.EListCons (elem_expr, acc_var_ir acc, sp),
              sp ))
  | "includes:" ->
      let arg_ir = lower_expr lctx env (List.hd args) in
      fold_with ~acc_wire:IR.TBool ~init:(IR.EBool (false, sp))
        (fun acc elem_expr _el _idx ->
          IR.EBinop
            ( IR.Or, acc_var_ir acc,
              IR.EBinop (IR.Eq, elem_expr, arg_ir, sp),
              sp ))
  | "size" ->
      fold_with ~acc_wire:IR.TInt ~init:(IR.EInt (Z.zero, sp))
        (fun acc _ _ _ ->
          IR.EBinop (IR.Add, acc_var_ir acc, IR.EInt (Z.one, sp), sp))
  | "isEmpty" ->
      fold_with ~acc_wire:IR.TBool ~init:(IR.EBool (true, sp))
        (fun _ _ _ _ -> IR.EBool (false, sp))
  | "reverse" ->
      (match coll with
      | IR.UserList e -> IR.EListRev (e, sp)
      | _ ->
          fold_with ~acc_wire:(IR.TList (wire_of_ty elem_nom))
            ~init:(IR.EListNil (wire_of_ty elem_nom, sp))
            (fun acc elem_expr _el _idx ->
              IR.EListCons (elem_expr, acc_var_ir acc, sp)))
  | "flattenCollect:" ->
      let arg = List.hd args in
      let inner_ty =
        let env' =
          with_bindings env
            [ (block_param_name arg 0, elem_nom) ]
            [ (block_param_name arg 0, default_ir lctx elem_nom sp) ]
        in
        match (try ty_of lctx env' arg with Refuse _ -> Ck.TyAny) with
        | Ck.TyBlock (_, Ck.TyList t) -> t
        | _ -> Ck.TyAny
      in
      let outer =
        fold_with ~acc_wire:(IR.TList (wire_of_ty inner_ty))
          ~init:(IR.EListNil (wire_of_ty inner_ty, sp))
          (fun acc elem_expr _el _idx ->
            let env' =
              with_bindings env
                [ (block_param_name arg 0, elem_nom) ]
                [ (block_param_name arg 0, elem_expr) ]
            in
            let seg =
              lower_block_arg lctx env' arg [ elem_nom ] [ elem_expr ]
                (IR.EListNil (wire_of_ty inner_ty, sp))
            in
            let ia = fresh lctx "iacc" and ie = fresh lctx "ielem"
            and ii = fresh lctx "iidx" in
            let inner =
              IR.EFold
                ({ fold_coll = IR.UserList seg;
                  fold_acc_ty = IR.TList (wire_of_ty inner_ty);
                  fold_acc_init = acc_var_ir acc;
                  fold_acc = ia;
                  fold_elem = ie;
                  fold_index = ii;
                  fold_pred = None;
                  fold_body =
                    IR.EListCons
                      (IR.EVar (ie, sp), IR.EVar (ia, sp), sp) },                 sp)
            in
            IR.EListRev (inner, sp))
      in
      IR.EListRev (outer, sp)
  | _ ->
      refuse "TALK-E-SEL01" sp ("unknown collection selector " ^ sel)
  |> fun r -> ignore recv_ty; r

and block_param_name arg i =
  match arg.e_node with
  | EBlockLit blk ->
      (match List.nth_opt blk.blk_params i with
      | Some n -> n
      | None -> "x" ^ string_of_int i)
  | _ -> "x" ^ string_of_int i

and floor_div_ir a b sp =
  (* IR.Div/IR.Quot both lower to truncating quotientInteger in this
     backend, so Smalltalk floored [//] is derived: adjust when the
     truncating remainder is nonzero and signs differ. *)
  let q = IR.EBinop (IR.Quot, a, b, sp) in
  let r = IR.EBinop (IR.Rem, a, b, sp) in
  let same_sign =
    IR.EBinop
      ( IR.Eq,
        IR.EBinop (IR.Lt, a, IR.EInt (Z.zero, sp), sp),
        IR.EBinop (IR.Lt, b, IR.EInt (Z.zero, sp), sp),
        sp )
  in
  let adjust =
    IR.EBinop
      ( IR.Or, IR.EBinop (IR.Eq, r, IR.EInt (Z.zero, sp), sp), same_sign, sp )
  in
  IR.EIf (adjust, q, IR.EBinop (IR.Sub, q, IR.EInt (Z.one, sp), sp), sp)

and lower_send_general lctx env recv recv_ty sel args sp =
  (* binary operators first (checker already validated) *)
  let arith = [ "+"; "-"; "*"; "//"; "\\"; "/" ] in
  let compare_ops = [ "<"; "<="; ">"; ">="; "="; "~=" ] in
  if sel = "//" then
    floor_div_ir (lower_expr lctx env recv)
      (lower_expr lctx env (List.hd args)) sp
  else if List.mem sel arith || List.mem sel compare_ops then begin
    let op =
      match sel with
      | "+" -> IR.Add
      | "-" -> IR.Sub
      | "*" -> IR.Mul
      | "//" -> IR.Div
      | "\\" -> IR.Mod
      | "/" -> IR.Quot
      | "<" -> IR.Lt
      | "<=" -> IR.Lte
      | ">" -> IR.Gt
      | ">=" -> IR.Gte
      | "=" -> IR.Eq
      | "~=" -> IR.Neq
      | _ -> assert false
    in
    IR.EBinop
      (op, lower_expr lctx env recv, lower_expr lctx env (List.hd args), sp)
  end
  else if sel = "&" then begin
    let op =
      if Ck.is_bytes_like_ty recv_ty then IR.AppendBytes else IR.And
    in
    IR.EBinop
      (op, lower_expr lctx env recv, lower_expr lctx env (List.hd args), sp)
  end
  else if sel = "|" then
    IR.EBinop
      (IR.Or, lower_expr lctx env recv, lower_expr lctx env (List.hd args), sp)
  else begin
    (* self ambient *)
    let self_cls =
      match recv.e_node with
      | ESelf -> Some env.lenv_cls
      | ESuper ->
          (match Ck.class_chain lctx.ck env.lenv_cls with
          | _ :: c2 :: _ -> Some c2.c_name
          | _ -> Some env.lenv_cls)
      | _ ->
          (match recv_ty with Ck.TyClass c -> Some c | _ -> None)
    in
    let ambient =
      match self_cls, sel with
      | Some _, "txInfo" -> Some (IR.EScriptContext sp)
      | Some _, "datum" ->
          let dt =
            match Ck.datum_ty lctx.ck with
            | Some t -> t
            | None -> Ck.TyPrim "OpaqueData"
          in
          Some (IR.EDatum (wire_of_ty dt, sp))
      | Some _, "redeemer" ->
          let rt =
            match Ck.redeemer_ty lctx.ck with
            | Some t -> t
            | None -> Ck.TyPrim "OpaqueData"
          in
          Some (IR.ERedeemer (wire_of_ty rt, sp))
      | Some _, "ownScriptHash" -> Some (IR.EOwnScriptHash sp)
      | Some _, ("ownPolicy" | "policyId") ->
          Some
            (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp))
      | _ -> None
    in
    match ambient with
    | Some ir -> ir
    | None ->
        let user_cls =
          match self_cls, recv_ty with
          | Some c, _ when (match recv.e_node with ESelf | ESuper -> true | _ -> false) -> Some c
          | Some c, Ck.TyClass _ -> Some c
          | _, Ck.TyPrim p when Ck.find_class lctx.ck p <> None -> Some p
          | _ -> None
        in
        (match user_cls with
        | Some cls ->
            (match Ck.lookup_method lctx.ck cls sel with
            | Some _ -> lower_user_send lctx env cls sel args sp
            | None ->
                lower_prim_send lctx env recv recv_ty sel args sp)
        | None -> lower_general2 lctx env recv recv_ty sel args sp)
  end

and lower_general2 lctx env recv recv_ty sel args sp =
  match recv_ty with
  | Ck.TyList elem ->
      let (coll, elem_nom) = fold_coll_for lctx env recv recv_ty in
      ignore elem;
      lower_list_send lctx env recv recv_ty coll elem_nom sel args sp
  | Ck.TyMap (k, v) ->
      let recv_ir = lower_expr lctx env recv in
      (match sel with
      | "at:" ->
          IR.EMapLookup (recv_ir, lower_expr lctx env (List.hd args), sp)
      | "keys" -> IR.EMapKeys (recv_ir, sp)
      | "entries" -> IR.EMapEntries (recv_ir, sp)
      | "values" ->
          let coll = IR.UserList (IR.EMapEntries (recv_ir, sp)) in
          let acc = fresh lctx "acc" and el = fresh lctx "elem"
          and idx = fresh lctx "idx" in
          ignore idx;
          let folded =
            IR.EFold
              ({ fold_coll = coll;
                 fold_acc_ty = IR.TList (wire_of_ty v);
                 fold_acc_init = IR.EListNil (wire_of_ty v, sp);
                 fold_acc = acc;
                 fold_elem = el;
                 fold_index = idx;
                 fold_pred = None;
                 fold_body =
                   IR.EListCons
                     ( IR.EProject (IR.EVar (el, sp), 1, sp),
                       IR.EVar (acc, sp),
                       sp ) },
               sp)
          in
          IR.EListRev (folded, sp)
      | "includesKey:" ->
          let arg_ir = lower_expr lctx env (List.hd args) in
          let coll = IR.UserList (IR.EMapEntries (recv_ir, sp)) in
          let acc = fresh lctx "acc" and el = fresh lctx "elem"
          and idx = fresh lctx "idx" in
          ignore idx;
          IR.EFold
            ({ fold_coll = coll;
               fold_acc_ty = IR.TBool;
               fold_acc_init = IR.EBool (false, sp);
               fold_acc = acc;
               fold_elem = el;
               fold_index = idx;
               fold_pred = None;
               fold_body =
                 IR.EBinop
                   ( IR.Or, IR.EVar (acc, sp),
                     IR.EBinop
                       ( IR.Eq, IR.EProject (IR.EVar (el, sp), 0, sp),
                         arg_ir,
                         sp ),
                     sp ) },
             sp)
      | "size" | "isEmpty" | "inject:into:" ->
          let coll = IR.UserList (IR.EMapEntries (recv_ir, sp)) in
          lower_list_send lctx env recv recv_ty coll (Ck.TyTuple [ k; v ])
            sel args sp
      | _ ->
          refuse "TALK-E-SEL01" sp ("unknown Dictionary selector " ^ sel))
  | Ck.TyOption elem ->
      let recv_ir = lower_expr lctx env recv in
      (match sel with
      | "ifSome:ifNone:" ->
          let b = fresh lctx "some" in
          let arg0 = List.nth args 0 in
          let env1 =
            with_bindings env
              [ (block_param_name arg0 0, elem) ]
              [ (block_param_name arg0 0, IR.EVar (b, sp)) ]
          in
          IR.EMatchVariant
            ( recv_ir,
              [ { arm_tag = 0; binders = [ (b, wire_of_ty elem) ];
                  arm_body =
                    lower_block_arg lctx env1 arg0 [ elem ]
                      [ IR.EVar (b, sp) ]
                      (default_ir lctx elem sp) };
                { arm_tag = 1; binders = [];
                  arm_body =
                    lower_block_arg lctx env (List.nth args 1) [] []
                      (default_ir lctx elem sp) } ],
              sp )
      | "ifNone:" ->
          let b = fresh lctx "some" in
          IR.EMatchVariant
            ( recv_ir,
              [ { arm_tag = 0;
                  binders = [ (b, wire_of_ty elem) ];
                  arm_body = IR.EVar (b, sp) };
                { arm_tag = 1; binders = [];
                  arm_body =
                    lower_block_arg lctx env (List.hd args) [] []
                      (default_ir lctx elem sp) } ],
              sp )
      | "isNil" ->
          let b = fresh lctx "some" in
          IR.EMatchVariant
            ( recv_ir,
              [ { arm_tag = 0;
                  binders = [ (b, wire_of_ty elem) ];
                  arm_body = IR.EBool (false, sp) };
                { arm_tag = 1; binders = [];
                  arm_body = IR.EBool (true, sp) } ],
              sp )
      | "isNotNil" ->
          let b = fresh lctx "some" in
          IR.EMatchVariant
            ( recv_ir,
              [ { arm_tag = 0;
                  binders = [ (b, wire_of_ty elem) ];
                  arm_body = IR.EBool (true, sp) };
                { arm_tag = 1; binders = [];
                  arm_body = IR.EBool (false, sp) } ],
              sp )
      | _ -> refuse "TALK-E-SEL01" sp ("unknown Option selector " ^ sel))
  | Ck.TyRecord { tr_fields; tr_name; tr_tag = _ } ->
      (match (let rec findi i = function [] -> None | (fn, _) :: r -> if fn = sel then Some i else findi (i+1) r in findi 0 tr_fields) with
      | Some idx -> IR.EProject (lower_expr lctx env recv, idx, sp)
      | None ->
          refuse "TALK-E-SEL01" sp
            (Printf.sprintf "unknown selector %s for %s record" sel tr_name))
  | _ -> lower_prim_send lctx env recv recv_ty sel args sp

and lower_prim_send lctx env recv recv_ty sel args sp =
  let recv_ir = lazy (lower_expr lctx env recv) in
  let argv i = lower_expr lctx env (List.nth args i) in
  let signed_by_fold target =
    let el = fresh lctx "sig" and acc = fresh lctx "acc"
    and idx = fresh lctx "idx" in
    let coll =
      match target with
      | `Signatories -> IR.TxSignatories
      | `Outputs -> IR.TxOutputs
    in
    ignore idx;
    IR.EFold
      ({ fold_coll = coll;
        fold_acc_ty = IR.TBool;
        fold_acc_init = IR.EBool (false, sp);
        fold_acc = acc;
        fold_elem = el;
        fold_index = idx;
        fold_pred = None;
        fold_body =
          IR.EBinop
            ( IR.Or, IR.EVar (acc, sp),
              IR.EBinop (IR.Eq, IR.EVar (el, sp), argv 0, sp),
              sp ) },       sp)
  in
  let paid_lovelace pays =
    let el = fresh lctx "out" and acc = fresh lctx "acc"
    and idx = fresh lctx "idx" in
    ignore idx;
    let proj =
      match pays with
      | `Pkh -> IR.OutPaysPkh (argv 0)
      | `Script -> IR.OutPaysScript (argv 0)
    in
    IR.EFold
      ({ fold_coll = IR.TxOutputs;
        fold_acc_ty = IR.TInt;
        fold_acc_init = IR.EInt (Z.zero, sp);
        fold_acc = acc;
        fold_elem = el;
        fold_index = idx;
        fold_pred = None;
        fold_body =
          IR.EIf
            ( IR.ETxOutProj (proj, IR.EVar (el, sp), sp),
              IR.EBinop
                ( IR.Add, IR.EVar (acc, sp),
                  IR.ETxOutProj (IR.OutLovelace, IR.EVar (el, sp), sp),
                  sp ),
              IR.EVar (acc, sp),
              sp ) },       sp)
  in
  let fence_of = function
    | "startsAtOrAfter:" | "checkStartsAtOrAfter:" -> IR.StartsAtOrAfter
    | "startsStrictlyAfter:" | "checkStartsStrictlyAfter:" -> IR.StartsAfter
    | "endsStrictlyBefore:" | "checkEndsStrictlyBefore:" -> IR.EndsBefore
    | "endsAtOrBefore:" | "checkEndsAtOrBefore:" -> IR.EndsAtOrBefore
    | _ -> IR.StartsAfter
  in
  let is_check = String.length sel >= 5 && String.sub sel 0 5 = "check" in
  match recv_ty with
  | Ck.TyPrim "Tx" ->
      (match sel with
      | "signatories" -> IR.ETxSignatories sp
      | "outputs" -> IR.ETxOutputs sp
      | "inputs" -> IR.ETxInputs sp
      | "refInputs" -> IR.ETxRefInputs sp
      | "validityRange" -> IR.EValidTime sp
      | "fee" -> IR.ETxFee sp
      | "txId" -> IR.ETxId sp
      | "mint" | "mintFlattened" ->
          let (coll, elem_nom) = fold_coll_for lctx env recv recv_ty in
          ignore elem_nom;
          let el = fresh lctx "mint" and acc = fresh lctx "acc"
          and idx = fresh lctx "idx" in
          let folded =
            IR.EFold
              ({ fold_coll = coll;
                fold_acc_ty = IR.TList (wire_of_ty Ck.mint_entry_ty);
                fold_acc_init =
                  IR.EListNil (wire_of_ty Ck.mint_entry_ty, sp);
                fold_acc = acc;
                fold_elem = el;
                fold_index = idx;
                fold_pred = None;
                fold_body =
                  IR.EListCons
                    ( elem_expr_for lctx coll Ck.mint_entry_ty el sp,
                      IR.EVar (acc, sp),
                      sp ) },               sp)
          in
          IR.EListRev (folded, sp)
      | "signedBy:" | "includesSigner:" -> signed_by_fold `Signatories
      | "checkSigner:" -> assert_wrap lctx (signed_by_fold `Signatories) sp
      | "checkPaidTo:atLeast:" | "paidTo:atLeast:" ->
          let cond =
            IR.EBinop (IR.Gte, paid_lovelace `Pkh, argv 1, sp)
          in
          if is_check then assert_wrap lctx cond sp else cond
      | "checkPaidToScript:atLeast:" ->
          assert_wrap lctx
            (IR.EBinop (IR.Gte, paid_lovelace `Script, argv 1, sp))
            sp
      | "paidLovelaceTo:" -> paid_lovelace `Pkh
      | "paidLovelaceToScript:" -> paid_lovelace `Script
      | "checkStartsAtOrAfter:" | "checkStartsStrictlyAfter:"
      | "checkEndsStrictlyBefore:" | "checkEndsAtOrBefore:" ->
          assert_wrap lctx (IR.EFence (fence_of sel, argv 0, sp)) sp
      | "checkContinuingDatum:" | "continuesWith:" | "checkContinuing:" ->
          let arg_ty = ty_of lctx env (List.hd args) in
          let enc =
            IR.EUnop
              (IR.EncodeData (wire_of_ty arg_ty), argv 0, sp)
          in
          let el = fresh lctx "out" and acc = fresh lctx "acc"
          and idx = fresh lctx "idx" in
          ignore idx;
          let el_ir = IR.EVar (el, sp) in
          let pays_scr =
            IR.ETxOutProj
              (IR.OutPaysScript (IR.EOwnScriptHash sp), el_ir, sp)
          in
          let has_datum =
            IR.ETxOutProj (IR.OutHasInlineDatum, el_ir, sp)
          in
          let datum_eq =
            IR.EBinop
              (IR.Eq, IR.ETxOutProj (IR.OutInlineDatum, el_ir, sp), enc, sp)
          in
          let body =
            IR.EBinop
              ( IR.Or, IR.EVar (acc, sp),
                IR.EBinop (IR.And, pays_scr, IR.EBinop (IR.And, has_datum, datum_eq, sp), sp),
                sp )
          in
          let cond =
            IR.EFold
              ({ fold_coll = IR.TxOutputs;
                fold_acc_ty = IR.TBool;
                fold_acc_init = IR.EBool (false, sp);
                fold_acc = acc;
                fold_elem = el;
                fold_index = idx;
                fold_pred = None;
                fold_body = body },               sp)
          in
          if is_check then assert_wrap lctx cond sp else cond
      | "mintAt:token:" | "mintQty:token:" -> IR.EMintQty (argv 0, argv 1, sp)
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel ^ " for Tx"))
  | Ck.TyPrim "TxOut" ->
      (match sel with
      | "lovelace" -> IR.ETxOutProj (IR.OutLovelace, Lazy.force recv_ir, sp)
      | "paysPkh:" ->
          IR.ETxOutProj (IR.OutPaysPkh (argv 0), Lazy.force recv_ir, sp)
      | "paysScript:" ->
          IR.ETxOutProj (IR.OutPaysScript (argv 0), Lazy.force recv_ir, sp)
      | "hasInlineDatum" ->
          IR.ETxOutProj (IR.OutHasInlineDatum, Lazy.force recv_ir, sp)
      | "inlineDatum" ->
          IR.ETxOutProj (IR.OutInlineDatum, Lazy.force recv_ir, sp)
      | "paymentPkh" ->
          IR.ETxOutProj (IR.OutPaymentPkh, Lazy.force recv_ir, sp)
      | "scriptHash" ->
          IR.ETxOutProj (IR.OutScriptHash, Lazy.force recv_ir, sp)
      | "assetAt:token:" | "qtyAt:token:" ->
          IR.ETxOutProj
            ( IR.OutAsset { policy = argv 0; token = argv 1 },
              Lazy.force recv_ir,
              sp )
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel ^ " for TxOut"))
  | Ck.TyPrim "TxIn" ->
      (match sel with
      | "out" -> IR.ETxInProj (IR.InOutput, Lazy.force recv_ir, sp)
      | "lovelace" ->
          IR.ETxInProj
            (IR.InTxOut IR.OutLovelace, Lazy.force recv_ir, sp)
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel ^ " for TxIn"))
  | Ck.TyPrim "ValidityRange" ->
      (match sel with
      | "startsAtOrAfter:" | "startsStrictlyAfter:" | "endsStrictlyBefore:"
      | "endsAtOrBefore:" ->
          IR.EFence (fence_of sel, argv 0, sp)
      | _ ->
          refuse "TALK-E-SEL01" sp
            ("unknown selector " ^ sel ^ " for ValidityRange"))
  | Ck.TyPrim "Value" ->
      (match sel with
      | "lovelace" -> IR.EValueLovelace (Lazy.force recv_ir, sp)
      | "qtyAt:token:" | "assetAt:token:" ->
          IR.EValueQty (Lazy.force recv_ir, argv 0, argv 1, sp)
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel ^ " for Value"))
  | Ck.TyPrim p when Ck.is_int_like_ty (Ck.TyPrim p) ->
      (match sel with
      | "quo:" ->
          IR.EBinop (IR.Quot, Lazy.force recv_ir, argv 0, sp)
      | "rem:" -> IR.EBinop (IR.Rem, Lazy.force recv_ir, argv 0, sp)
      | "div:" -> floor_div_ir (Lazy.force recv_ir) (argv 0) sp
      | "mod:" -> IR.EBinop (IR.Mod, Lazy.force recv_ir, argv 0, sp)
      | "min:" ->
          IR.EIf
            ( IR.EBinop (IR.Lt, Lazy.force recv_ir, argv 0, sp),
              Lazy.force recv_ir,
              argv 0,
              sp )
      | "max:" ->
          IR.EIf
            ( IR.EBinop (IR.Gt, Lazy.force recv_ir, argv 0, sp),
              Lazy.force recv_ir,
              argv 0,
              sp )
      | "negated" ->
          IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp), Lazy.force recv_ir, sp)
      | "abs" ->
          IR.EIf
            ( IR.EBinop
                (IR.Gte, Lazy.force recv_ir, IR.EInt (Z.zero, sp), sp),
              Lazy.force recv_ir,
              IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp), Lazy.force recv_ir, sp),
              sp )
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel))
  | Ck.TyPrim p when Ck.is_bytes_like_ty (Ck.TyPrim p) ->
      (match sel with
      | "size" -> IR.EUnop (IR.ByteLength, Lazy.force recv_ir, sp)
      | "appendBytes:" ->
          IR.EBinop (IR.AppendBytes, Lazy.force recv_ir, argv 0, sp)
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel))
  | Ck.TyPrim "Boolean" ->
      (match sel with
      | "not" -> IR.EUnop (IR.Not, Lazy.force recv_ir, sp)
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel))
  | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel)

and lower_user_send lctx env cls sel args sp =
  let m =
    match Ck.lookup_method lctx.ck cls sel with
    | Some m -> m
    | None -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel)
  in
  let key = (m.m_class, sel) in
  let arg_irs = List.map (lower_expr lctx env) args in
  let arg_tys =
    match Hashtbl.find_opt lctx.ck.Ck.ck_param_tys key with
    | Some ts -> ts
    | None ->
        List.map
          (fun a -> try ty_of lctx env a with Refuse _ -> Ck.TyAny)
          args
  in
  let result_ty =
    match Hashtbl.find_opt lctx.ck.Ck.ck_returns key with
    | Some t -> t
    | None -> Ck.TyAny
  in
  let has_block = List.exists contains_block m.m_body in
  if has_block then begin
    (* inline (monomorphize) block-bearing helpers *)
    let env' =
      { env with
        lenv_nom =
          (List.combine m.m_params arg_tys)
          @ List.map (fun t -> (t, Ck.TyAny)) m.m_temps
          @ env.lenv_nom;
        lenv_ir =
          (List.combine m.m_params arg_irs)
          @ List.map
              (fun t -> (t, default_ir lctx Ck.TyAny sp))
              m.m_temps
          @ env.lenv_ir;
        lenv_entry = false }
    in
    lower_stmts lctx env' m.m_body (default_ir lctx result_ty sp)
  end
  else begin
    let decl = get_or_build_fn lctx env m arg_tys result_ty in
    let self_expr = self_tuple_expr lctx env sp m.m_class in
    IR.ECall (decl.IR.fn_name, self_expr :: arg_irs, sp)
  end

and get_or_build_fn lctx caller_env m arg_tys result_ty =
  let key = (m.m_class, m.m_selector) in
  match Hashtbl.find_opt lctx.fns_tbl key with
  | Some d -> d
  | None ->
      if Hashtbl.mem lctx.fns_building key then
        refuse "TALK-E-MON01" m.m_span
          "recursive helper cycle (TALK-E-MON01)";
      Hashtbl.replace lctx.fns_building key ();
      let self_var = fresh lctx "self" in
      let param_vars = List.map (fun p -> fresh lctx ("p" ^ p)) m.m_params in
      let ivars = Ck.all_ivars lctx.ck m.m_class in
      let purpose = class_purpose_of lctx m.m_class in
      let nom =
        List.map (fun (n, _) -> (n, ivar_ty lctx n)) ivars
        @ List.combine m.m_params arg_tys
        @ List.map (fun t -> (t, Ck.TyAny)) m.m_temps
      in
      let env0 =
        { lenv_cls = m.m_class;
          lenv_purpose = purpose;
          lenv_entry = false;
          lenv_nom = nom;
          lenv_ir =
            List.mapi
              (fun i (n, _) ->
                ( n,
                  IR.EProject (IR.EVar (self_var, m.m_span), i, m.m_span) ))
              ivars
            @ List.combine m.m_params
                (List.map (fun v -> IR.EVar (v, m.m_span)) param_vars)
            @ List.map
                (fun t -> (t, default_ir lctx Ck.TyAny m.m_span))
                m.m_temps }
      in
      let _ = caller_env in
      let body = lower_stmts lctx env0 m.m_body (default_ir lctx result_ty m.m_span) in
      let self_wire = self_ty_wire lctx env0 m.m_class in
      let decl : IR.fn_decl =
        { fn_name = mangle (m.m_class ^ "$" ^ m.m_selector);
          fn_params =
            (self_var, self_wire)
            :: List.combine param_vars (List.map wire_of_ty arg_tys);
          fn_return = wire_of_ty result_ty;
          fn_body = body;
          fn_span = m.m_span }
      in
      Hashtbl.remove lctx.fns_building key;
      Hashtbl.replace lctx.fns_tbl key decl;
      decl

(* ---------- program assembly ---------- *)

let entry_body_ir lctx m purpose =
  let sp0 = lctx.prog_span in
  let param_tys =
    match Hashtbl.find_opt lctx.ck.Ck.ck_param_tys (m.m_class, m.m_selector) with
    | Some ts -> ts
    | None -> List.map (fun _ -> Ck.TyAny) m.m_params
  in
  let datum_var = fresh lctx "datum" in
  let redeemer_var = fresh lctx "redeemer" in
  let param_vars =
    List.mapi
      (fun i name ->
        match name, purpose with
        | _, Cabol_kernel.Script_context.Spending when i = 0 -> datum_var
        | _, Cabol_kernel.Script_context.Spending when i = 1 -> redeemer_var
        | "redeemer", _ -> redeemer_var
        | _, _ when i = 0 -> redeemer_var
        | _ -> fresh lctx ("p" ^ name))
      m.m_params
  in
  let ivars = Ck.all_ivars lctx.ck m.m_class in
  let nom =
    List.map (fun (n, _) -> (n, ivar_ty lctx n)) ivars
    @ List.combine m.m_params param_tys
    @ List.map (fun t -> (t, Ck.TyAny)) m.m_temps
  in
  let env0 =
    { lenv_cls = m.m_class;
      lenv_purpose = Some purpose;
      lenv_entry = true;
      lenv_nom = nom;
      lenv_ir =
        List.map
          (fun (n, _) ->
            ( n,
              match List.assoc_opt n (Ck.params_of lctx.ck |> List.map (fun (pn, _, _) -> (pn, pn))) with
              | Some _ -> IR.EVar (mangle n, sp0)
              | None -> default_ir lctx (ivar_ty lctx n) sp0 ))
          ivars
        @ List.combine m.m_params
            (List.map (fun v -> IR.EVar (v, sp0)) param_vars)
        @ List.map
            (fun t -> (t, default_ir lctx Ck.TyAny sp0))
            m.m_temps }
  in
  let core_bool = lower_stmts lctx env0 m.m_body (IR.EBool (false, sp0)) in
  let core = IR.ERequire (core_bool, sp0) in
  (* ingress: params, then redeemer, then datum (all declared fields) *)
  let core =
    List.fold_left
      (fun acc (pn, pt, _) ->
        ingress_wrap lctx pt (IR.EVar (mangle pn, sp0)) acc sp0)
      core (Ck.params_of lctx.ck)
  in
  let core =
    match Ck.redeemer_ty lctx.ck with
    | None -> core
    | Some rt when List.mem redeemer_var param_vars ->
        ingress_wrap lctx rt (IR.EVar (redeemer_var, sp0)) core sp0
    | Some _ -> core
  in
  let core =
    match Ck.datum_ty lctx.ck, purpose with
    | Some dt, Cabol_kernel.Script_context.Spending
      when List.mem datum_var param_vars ->
        ingress_wrap lctx dt (IR.EVar (datum_var, sp0)) core sp0
    | _ -> core
  in
  let core =
    if List.mem redeemer_var param_vars then begin
      let rt =
        match Ck.redeemer_ty lctx.ck with
        | Some t -> t
        | None -> Ck.TyPrim "OpaqueData"
      in
      IR.ELet
        ( redeemer_var, wire_of_ty rt,
          IR.ERedeemer (wire_of_ty rt, sp0),
          core,
          sp0 )
    end
    else core
  in
  let core =
    match purpose with
    | Cabol_kernel.Script_context.Spending
      when List.mem datum_var param_vars ->
        let dt =
          match Ck.datum_ty lctx.ck with
          | Some t -> t
          | None -> Ck.TyPrim "OpaqueData"
        in
        IR.ELet
          ( datum_var, wire_of_ty dt, IR.EDatum (wire_of_ty dt, sp0),
            core,
            sp0 )
    | _ -> core
  in
  core

let rec contains_bad_ir = function
  | IR.EHalt _ | IR.EListMem _ -> true
  | IR.EReject (_, msg, _) -> String.length msg >= 8 && String.sub msg 0 8 = "adatalk:"
  | IR.ELet (_, _, a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.ECall (_, args, _) -> List.exists contains_bad_ir args
  | IR.EUnop (_, a, _) -> contains_bad_ir a
  | IR.EBinop (_, a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.ETernop (_, a, b, c, _) ->
      contains_bad_ir a || contains_bad_ir b || contains_bad_ir c
  | IR.EIf (a, b, c, _) ->
      contains_bad_ir a || contains_bad_ir b || contains_bad_ir c
  | IR.EDispatch (arms, _) ->
      List.exists (fun a -> contains_bad_ir a.IR.dispatch_body) arms
  | IR.EMakeRecord (_, xs, _) -> List.exists contains_bad_ir xs
  | IR.EProject (a, _, _) -> contains_bad_ir a
  | IR.EMakeVariant (_, _, xs, _) -> List.exists contains_bad_ir xs
  | IR.EMatchVariant (a, arms, _) ->
      contains_bad_ir a
      || List.exists (fun a -> contains_bad_ir a.IR.arm_body) arms
  | IR.EScriptInfoArg _ | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _
  | IR.EDatum _ | IR.ERedeemer _ | IR.EScriptContext _ | IR.EScriptInfo _
  | IR.EScriptSubject _ | IR.ETxFee _ | IR.ETxId _ | IR.ETxDatumLookup _
  | IR.ETxRedeemerLookup _ -> false
  | IR.ETxInProj (p, a, _) ->
      contains_bad_ir a
      || (match p with IR.InTxOut tp -> contains_bad_ir (proj_expr tp) | _ -> false)
  | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
  | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
  | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
  | IR.ETxDatums _ | IR.EValidTime _ | IR.EEndpoint _ -> false
  | IR.EListNil _ | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _
  | IR.EVar _ -> false
  | IR.EListCons (a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.EListRev (a, _) -> contains_bad_ir a
  | IR.EListAt (a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.EMapAt (a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.EMatchList (s, _) ->
      contains_bad_ir s.IR.ml_list || contains_bad_ir s.IR.ml_nil
      || contains_bad_ir s.IR.ml_cons
  | IR.EFoldTree (s, _) ->
      contains_bad_ir s.IR.ft_root
      || List.exists (fun a -> contains_bad_ir a.IR.ta_body) s.IR.ft_arms
  | IR.EMapKeys (a, _) -> contains_bad_ir a
  | IR.EMapEntries (a, _) -> contains_bad_ir a
  | IR.EWithdrawOf (a, _) -> contains_bad_ir a
  | IR.EMintQty (a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.EListLen (a, _) -> contains_bad_ir a
  | IR.EDataKind (a, _) -> contains_bad_ir a
  | IR.EFence (_, a, _) -> contains_bad_ir a
  | IR.ETxOutProj (p, a, _) ->
      contains_bad_ir a || contains_bad_ir (proj_expr p)
  | IR.EFold (s, _) ->
      contains_bad_ir s.IR.fold_acc_init || contains_bad_ir s.IR.fold_body
      || (match s.IR.fold_coll with
          | IR.UserList e -> contains_bad_ir e
          | _ -> false)
      || (match s.IR.fold_pred with None -> false | Some e -> contains_bad_ir e)
  | IR.EFindUnique (s, _) ->
      contains_bad_ir s.IR.find_pred || contains_bad_ir s.IR.find_body
      || (match s.IR.find_coll with
          | IR.UserList e -> contains_bad_ir e
          | _ -> false)
  | IR.EMapLookup (a, b, _) -> contains_bad_ir a || contains_bad_ir b
  | IR.EForRange (s, _) ->
      contains_bad_ir s.IR.for_lo || contains_bad_ir s.IR.for_hi
      || contains_bad_ir s.IR.for_acc_init
      || contains_bad_ir s.IR.for_body
  | IR.EMapFold (s, _) ->
      contains_bad_ir s.IR.map_fold_map
      || contains_bad_ir s.IR.map_fold_acc_init
      || contains_bad_ir s.IR.map_fold_body
  | IR.EValueQty (a, b, c, _) ->
      contains_bad_ir a || contains_bad_ir b || contains_bad_ir c
  | IR.EValueLovelace (a, _) -> contains_bad_ir a
  | IR.ERequire (a, _) -> contains_bad_ir a

and proj_expr = function
  | IR.OutPaysPkh e | IR.OutPaysScript e -> e
  | IR.OutAsset { policy; token } ->
      IR.EBinop (IR.Add, policy, token, dummy_span ~path:"<proj>")
  | _ -> IR.EUnit (dummy_span ~path:"<proj>")

let program_of_checked ck =
  Ck.set_phase_lower ck;
  let prog = ck.Ck.ck_prog in
  let lctx =
    { ck;
      counter = ref 0;
      nodes = ref 0;
      fns_tbl = Hashtbl.create 16;
      fns_building = Hashtbl.create 16;
      prog_span = prog.prog_span }
  in
  try
    let entries = Ck.entries_of ck in
    let (purpose, body) =
      match entries with
      | [] ->
          refuse "TALK-E-TYPE01" prog.prog_span "no entry method"
      | [ (m, p) ] ->
          (Some p, entry_body_ir lctx m p)
      | _ ->
          ( None,
            IR.EDispatch
              ( List.map
                  (fun (m, p) ->
                    ({ dispatch_purpose = p;
                       dispatch_body = entry_body_ir lctx m p }
                      : IR.dispatch_arm))
                  entries,
                prog.prog_span ) )
    in
    let fns =
      Hashtbl.fold (fun _ d acc -> d :: acc) lctx.fns_tbl []
      |> List.sort (fun a b -> String.compare a.IR.fn_name b.IR.fn_name)
    in
    let entry_cls =
      match Ck.entry_class_of ck with Some c -> c | None -> "Validator"
    in
    let program : IR.program =
      { prog_name = entry_cls;
        IR.purpose;
        script_params =
          List.map
            (fun (n, t, _) -> (mangle n, wire_of_ty t))
            (Ck.params_of ck);
        check_policy = IR.Strict_lengths;
        source_path = prog.prog_span.Cabol_backend.Diagnostic.filename;
        IR.fns;
        IR.body }
    in
    let bad =
      contains_bad_ir program.IR.body
      || List.exists (fun f -> contains_bad_ir f.IR.fn_body) program.IR.fns
    in
    if bad then
      Error
        [ D.error ~code:"TALK-E-LOWER" ~primary:prog.prog_span
            ~origin:D.Lowering ~language_id:"adatalk"
            ~message:
              "lowering emitted a forbidden node (EHalt/EListMem/fallback \
               EReject)" () ]
    else
      (match IR.validate program with
      | Ok () -> Ok program
      | Error ds -> Error ds)
  with
  | Refuse (code, sp, msg) ->
      Error
        [ D.error ~code ~message:msg ~primary:sp ~origin:D.Lowering
            ~language_id:"adatalk" () ]

let shape_of_wire = function
  | IR.THash28 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 28),
       "is declared pkh (28 bytes)")
  | IR.THash32 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 32),
       "is declared hash32 (32 bytes)")
  | IR.TBytes | IR.TAssetName ->
      (Cabol_backend.Apply_params.Bytes_data None, "is declared bytes")
  | IR.TInt | IR.TPosixTime ->
      (Cabol_backend.Apply_params.Integer_data, "is declared int")
  | _ -> (Cabol_backend.Apply_params.Any_data, "")

let bind_sidecar prog ~sidecar:(path, text) =
  let module AP = Cabol_backend.Apply_params in
  let declared = List.map fst prog.IR.script_params in
  match AP.parse_and_bind ~declared ~path ~text with
  | Error ds -> Error ds
  | Ok bound ->
      let expect =
        List.map
          (fun (n, ty) ->
            let shape, label = shape_of_wire ty in
            { AP.pe_name = n; AP.pe_shape = shape; AP.pe_label = label })
          prog.IR.script_params
      in
      (match AP.check_types ~sidecar:(path, text) ~expect bound with
      | _ :: _ as ds -> Error ds
      | [] ->
          Ok
            (List.filter_map
               (fun (p : Cabol_backend.Backend_config.script_param) ->
                 Option.map
                   (fun d -> (p.Cabol_backend.Backend_config.sp_name, d))
                   p.Cabol_backend.Backend_config.sp_data)
               bound))

let compile_source ?requested_optimization ?params_sidecar ?debug_labels
    ?cabol_checks ~path source =
  let (ds, ck_opt) = Ck.check_source ~path source in
  match ck_opt with
  | None -> Error ds
  | Some ck ->
      if D.has_error ds then Error ds
      else
        (match program_of_checked ck with
        | Error ds2 -> Error (ds @ ds2)
        | Ok prog ->
            let params =
              match params_sidecar with
              | None -> Ok None
              | Some sc ->
                  (match bind_sidecar prog ~sidecar:sc with
                  | Ok p -> Ok (Some p)
                  | Error ds3 -> Error ds3)
            in
            (match params with
            | Error ds3 -> Error (ds @ ds3)
            | Ok params ->
                let config =
                  { (Cabol_backend.Backend_config.default ()) with
                    Cabol_backend.Backend_config.language_id = "adatalk";
                    Cabol_backend.Backend_config.emit_source_map = true }
                in
                let cabol_checks =
                  Option.map
                    (fun cp ->
                      Cabol_common.Check_policy.with_d2_for_level
                        (Option.value requested_optimization
                           ~default:
                             (Cabol_backend.Backend_config.default ())
                               .Cabol_backend.Backend_config.optimization)
                        cp)
                    cabol_checks
                in
                (match
                   Cabol_backend.Cardano_ir_lower.compile
                     ?requested_optimization ?params ?debug_labels
                     ?cabol_checks config prog
                 with
                | Ok outcome ->
                    Ok
                      { outcome with
                        Cabol_backend.Compile.diagnostics =
                          ds
                          @ outcome.Cabol_backend.Compile.diagnostics }
                | Error ds4 -> Error (ds @ ds4))))
