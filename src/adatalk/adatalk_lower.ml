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

let refuse code sp msg = Adatalk_ast.refuse code sp msg

let mono_budget = 4096

type lctx = {
  ck : Ck.checked;
  counter : int ref;
  nodes : int ref;
  fns_tbl : (string * string, IR.fn_decl) Hashtbl.t;
  fns_building : (string * string, unit) Hashtbl.t;
  prog_span : span;
  guards_on : bool;
}

type lenv = {
  lenv_cls : string;
  lenv_purpose : Cabol_kernel.Script_context.purpose option;
  lenv_entry : bool;
  lenv_nom : (string * Ck.ty) list;
  lenv_ir : (string * IR.expr) list;
  (* Unshadowed ivar bindings, isolated from [lenv_nom]/[lenv_ir] so
     params/temps shadowing an ivar name cannot corrupt [self]. *)
  lenv_ivars_nom : (string * Ck.ty) list;
  lenv_ivars_ir : (string * IR.expr) list;
}

let tick lctx sp =
  incr lctx.nodes;
  if !(lctx.nodes) > mono_budget then
    refuse "TALK-E-MON02" sp
      "monomorphization budget exceeded (4096 expanded nodes; TALK-E-MON02)"

let wire_of_ty = Ck.wire_ty

let fresh lctx prefix =
  incr lctx.counter;
  mangle prefix ^ "_" ^ string_of_int !(lctx.counter)

(* Align checker-compatible but wire-distinct types (THash28/32/
   TAssetName <-> TBytes, TPosixTime <-> TInt) at IR joins/lets/calls.
   Unmatched pairs are returned unchanged (backend validation will
   name the real problem). *)
let coerce_wire ~from_ty ~to_ty expr sp =
  if IR.equal_ty from_ty to_ty then expr
  else
    let bytes_like = function
      | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName -> true
      | _ -> false
    in
    let int_like = function IR.TInt | IR.TPosixTime -> true | _ -> false in
    (match from_ty, to_ty with
    | (IR.THash28 | IR.THash32 | IR.TAssetName), IR.TBytes ->
        IR.EUnop (IR.UnBData, IR.EUnop (IR.EncodeData from_ty, expr, sp), sp)
    | IR.TBytes, (IR.THash28 | IR.THash32 | IR.TAssetName) ->
        IR.EUnop (IR.DecodeData to_ty, IR.EUnop (IR.BData, expr, sp), sp)
    | IR.TPosixTime, IR.TInt ->
        IR.EUnop
          (IR.UnIData, IR.EUnop (IR.EncodeData IR.TPosixTime, expr, sp), sp)
    | IR.TInt, IR.TPosixTime ->
        IR.EUnop (IR.DecodeData IR.TPosixTime, IR.EUnop (IR.IData, expr, sp), sp)
    | _ when bytes_like from_ty && bytes_like to_ty ->
        let as_bytes =
          if IR.equal_ty from_ty IR.TBytes then expr
          else
            IR.EUnop
              (IR.UnBData, IR.EUnop (IR.EncodeData from_ty, expr, sp), sp)
        in
        IR.EUnop (IR.DecodeData to_ty, IR.EUnop (IR.BData, as_bytes, sp), sp)
    | _ when int_like from_ty && int_like to_ty ->
        let as_int =
          if IR.equal_ty from_ty IR.TInt then expr
          else
            IR.EUnop
              (IR.UnIData, IR.EUnop (IR.EncodeData from_ty, expr, sp), sp)
        in
        IR.EUnop (IR.DecodeData to_ty, IR.EUnop (IR.IData, as_int, sp), sp)
    | _ -> expr)

let coerce_join sp ty1 ir1 ty2 ir2 =
  let jt = Ck.join_ty ty1 ty2 in
  ( coerce_wire ~from_ty:(wire_of_ty ty1) ~to_ty:(wire_of_ty jt) ir1 sp,
    coerce_wire ~from_ty:(wire_of_ty ty2) ~to_ty:(wire_of_ty jt) ir2 sp,
    jt )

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

let rec default_ir lctx ty sp () =
  tick lctx sp;
  let bytes_empty = IR.EBytes (Bytes.empty, sp) in
  let hash_default w n = IR.EBytes (Bytes.make n '\000', sp) |> fun b ->
      IR.EUnop (IR.DecodeData w, IR.EUnop (IR.BData, b, sp), sp) in
  match ty with
  | Ck.TyPrim "Boolean" -> IR.EBool (false, sp)
  | Ck.TyPrim p when Ck.is_int_like_ty (Ck.TyPrim p) ->
      if p = "PosixTime" then
        IR.EUnop
          (IR.DecodeData IR.TPosixTime, IR.EUnop (IR.IData, IR.EInt (Z.zero, sp), sp), sp)
      else IR.EInt (Z.zero, sp)
  | Ck.TyPrim "Bytes" | Ck.TyPrim "String" | Ck.TyPrim "Symbol" -> bytes_empty
  | Ck.TyPrim ("Pkh" | "ScriptHash" | "PolicyId") -> hash_default IR.THash28 28
  | Ck.TyPrim "Hash32" -> hash_default IR.THash32 32
  | Ck.TyPrim "AssetName" ->
      IR.EUnop (IR.DecodeData IR.TAssetName, IR.EUnop (IR.BData, bytes_empty, sp), sp)
  | Ck.TyPrim _ ->
      let w = wire_of_ty ty in
      (match w with
      | IR.THash28 -> hash_default IR.THash28 28
      | IR.THash32 -> hash_default IR.THash32 32
      | IR.TAssetName ->
          IR.EUnop (IR.DecodeData IR.TAssetName, IR.EUnop (IR.BData, bytes_empty, sp), sp)
      | IR.TMap _ ->
          refuse "TALK-E-TYPE01" sp
            "no default Dictionary/Value in AdaTalk lowering"
      | _ -> IR.EUnop (IR.BData, bytes_empty, sp))
  | Ck.TyList e -> IR.EListNil (wire_of_ty e, sp)
  | Ck.TyOption elem ->
      IR.EListAt
        (IR.EListNil (wire_of_ty elem, sp), IR.EInt (Z.zero, sp), sp)
  | Ck.TyRecord { tr_fields; _ } ->
      IR.EMakeRecord
        ( wire_of_ty ty,
          List.map (fun (_, ft) -> default_ir lctx ft sp ()) tr_fields,
          sp )
  | Ck.TyVariant { tv_arms; _ } ->
      (match tv_arms with
      | [] -> IR.EUnit sp
      | (_, tag, fs) :: _ ->
          IR.EMakeVariant
            ( wire_of_ty ty, tag,
              List.map (fun (_, ft) -> default_ir lctx ft sp ()) fs,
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
  if not lctx.guards_on then rest
  else begin
    let u = fresh lctx "ing" in
    IR.ELet (u, IR.TUnit, IR.ERequire (guard_cond lctx ty expr sp, sp), rest, sp)
  end

(* ---------- statement lists & structured ^ ---------- *)

let block_stmts = function
  | { e_node = EBlockLit blk; _ } -> Some blk
  | _ -> None

let block_is_returning blk =
  List.exists
    (fun s -> match s.e_node with EReturn _ -> true | _ -> false)
    blk.blk_body

let rec lower_stmts lctx env stmts fallback =
  match stmts with
  | [] -> fallback ()
  | { e_node = EReturn e; _ } :: _ -> lower_expr lctx env e
  | { e_node = EAssign (name, rhs); e_span = sp; _ } :: rest ->
      let rhs_ty = try ty_of lctx env rhs with Refuse _ -> Ck.TyAny in
      let target_ty =
        match List.assoc_opt name env.lenv_nom with
        | Some Ck.TyAny | None -> rhs_ty
        | Some t -> t
      in
      let v = fresh lctx ("v" ^ name) in
      let rhs_ir =
        coerce_wire ~from_ty:(wire_of_ty rhs_ty)
          ~to_ty:(wire_of_ty target_ty)
          (lower_expr lctx env rhs) sp
      in
      let env' =
        { env with
          lenv_ir = (name, IR.EVar (v, sp)) :: env.lenv_ir;
          lenv_nom = (name, target_ty) :: env.lenv_nom }
      in
      IR.ELet
        ( v, wire_of_ty target_ty, rhs_ir,
          lower_stmts lctx env' rest fallback,
          sp )
  | s :: rest -> (
      match if_pattern s with
      | Some (recv, Some b1, Some b2) ->
          let t1 = ty_of_block lctx env b1 in
          let t2 = ty_of_block lctx env b2 in
          let sty = try ty_of lctx env s with Refuse _ -> Ck.join_ty t1 t2 in
          let recv_ir = lower_expr lctx env recv in
          let r1 = block_is_returning b1 and r2 = block_is_returning b2 in
          let v1 =
            coerce_wire ~from_ty:(wire_of_ty t1) ~to_ty:(wire_of_ty sty)
              (lower_block_value lctx env b1 (default_ir lctx t1 s.e_span))
              s.e_span
          in
          let v2 =
            coerce_wire ~from_ty:(wire_of_ty t2) ~to_ty:(wire_of_ty sty)
              (lower_block_value lctx env b2 (default_ir lctx t2 s.e_span))
              s.e_span
          in
          if r1 && r2 then IR.EIf (recv_ir, v1, v2, s.e_span)
          else if rest = [] then IR.EIf (recv_ir, v1, v2, s.e_span)
          else if r1 then
            (* Returning branch taken directly; other branch discards
               its value and falls through to rest ONCE. *)
            let u = fresh lctx "u" in
            IR.EIf
              ( recv_ir, v1,
                IR.ELet
                  ( u, wire_of_ty sty, v2,
                    lower_stmts lctx env rest fallback, s.e_span ),
                s.e_span )
          else if r2 then
            let u = fresh lctx "u" in
            IR.EIf
              ( recv_ir,
                IR.ELet
                  ( u, wire_of_ty sty, v1,
                    lower_stmts lctx env rest fallback, s.e_span ),
                v2, s.e_span )
          else
            (* Neither returns: bind the EIf once, rest lowered once
               (no exponential duplication). *)
            let u = fresh lctx "u" in
            IR.ELet
              ( u, wire_of_ty sty,
                IR.EIf (recv_ir, v1, v2, s.e_span),
                lower_stmts lctx env rest fallback,
                s.e_span )
      | Some (recv, Some b, None) ->
          let bt = ty_of_block lctx env b in
          let sty = try ty_of lctx env s with Refuse _ -> bt in
          let bv =
            coerce_wire ~from_ty:(wire_of_ty bt) ~to_ty:(wire_of_ty sty)
              (lower_block_value lctx env b (default_ir lctx bt s.e_span))
              s.e_span
          in
          let recv_ir = lower_expr lctx env recv in
          if block_is_returning b then
            IR.EIf (recv_ir, bv, lower_stmts lctx env rest fallback, s.e_span)
          else if rest = [] then
            IR.EIf
              ( recv_ir, bv, default_ir lctx sty s.e_span (), s.e_span )
          else begin
            let u = fresh lctx "u" and u2 = fresh lctx "u" in
            let then_ir =
              IR.ELet (u, wire_of_ty sty, bv, IR.EUnit s.e_span, s.e_span)
            in
            IR.ELet
              ( u2, IR.TUnit,
                IR.EIf (recv_ir, then_ir, IR.EUnit s.e_span, s.e_span),
                lower_stmts lctx env rest fallback,
                s.e_span )
          end
      | Some (recv, None, Some b) ->
          let bt = ty_of_block lctx env b in
          let sty = try ty_of lctx env s with Refuse _ -> bt in
          let bv =
            coerce_wire ~from_ty:(wire_of_ty bt) ~to_ty:(wire_of_ty sty)
              (lower_block_value lctx env b (default_ir lctx bt s.e_span))
              s.e_span
          in
          let recv_ir = lower_expr lctx env recv in
          if block_is_returning b then
            IR.EIf (recv_ir, lower_stmts lctx env rest fallback, bv, s.e_span)
          else if rest = [] then
            IR.EIf
              ( recv_ir, default_ir lctx sty s.e_span (), bv, s.e_span )
          else begin
            let u = fresh lctx "u" and u2 = fresh lctx "u" in
            let else_ir =
              IR.ELet (u, wire_of_ty sty, bv, IR.EUnit s.e_span, s.e_span)
            in
            IR.ELet
              ( u2, IR.TUnit,
                IR.EIf (recv_ir, IR.EUnit s.e_span, else_ir, s.e_span),
                lower_stmts lctx env rest fallback,
                s.e_span )
          end
      | _ ->
          if rest = [] then lower_expr lctx env s
          else begin
            let sty = try ty_of lctx env s with Refuse _ -> Ck.TyAny in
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
           { e_paren = false; e_node = EBlockLit blk; e_span = blk.blk_span }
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
      lower_block_value lctx env blk (fun () -> IR.EUnit e.e_span)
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
  (* R1: ivars are read STRICTLY from the isolated ivar bindings, never
     from [lenv_nom]/[lenv_ir] where a param/temp may shadow the name. *)
  let ivars = Ck.all_ivars lctx.ck cls in
  let fields =
    List.map
      (fun (n, _) ->
        ( mangle n,
          wire_of_ty
            (match List.assoc_opt n env.lenv_ivars_nom with
            | Some t -> t
            | None -> ivar_ty lctx n) ))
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
        match List.assoc_opt n env.lenv_ivars_ir with
        | Some (IR.EVar (v, _)) -> IR.EVar (v, sp)
        | Some e -> e
        | None -> default_ir lctx (ivar_ty lctx n) sp ())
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

(* Purpose-gated ambient sends (datum/redeemer/ownScriptHash/
   ownPolicy) are illegal inside a purpose-less fn_decl under an
   EDispatch program (CIR-E-PURPOSE), so helpers that (transitively)
   use them are inlined at the call site instead of shared. *)
and purpose_gated_method lctx m =
  let seen = Hashtbl.create 16 in
  let ambient_sels =
    [ "datum"; "redeemer"; "ownScriptHash"; "ownPolicy"; "policyId" ]
  in
  (* R2: continuing-datum sends emit [EOwnScriptHash] under the hood on
     ANY receiver, so they are purpose-gated wherever they appear. *)
  let continuing_sels =
    [ "checkContinuingDatum:"; "continuesWith:"; "checkContinuing:" ]
  in
  let rec gated_method mm =
    let key = (mm.m_class, mm.m_selector) in
    if Hashtbl.mem seen key then false
    else begin
      Hashtbl.replace seen key ();
      List.exists (gated_expr mm.m_class) mm.m_body
    end
  and lookup_cls cls recv =
    (* R2: [super] resolves from the superclass of [cls], never [cls]. *)
    match recv.e_node with
    | ESuper -> (
        match Ck.class_chain lctx.ck cls with
        | _ :: c2 :: _ -> c2.c_name
        | _ -> cls)
    | _ -> cls
  and self_gated cls recv sel =
    (match recv.e_node with ESelf | ESuper -> true | _ -> false)
    && (List.mem sel ambient_sels
        || (match Ck.lookup_method lctx.ck (lookup_cls cls recv) sel with
            | Some sub -> gated_method sub
            | None -> false))
  and gated_expr cls e =
    match e.e_node with
    | ESend { recv; sel; args } ->
        List.mem sel continuing_sels
        || self_gated cls recv sel
        || gated_expr cls recv
        || List.exists (gated_expr cls) args
    | ECascade { recv; first_sel; first_args; rest } ->
        List.mem first_sel continuing_sels
        || self_gated cls recv first_sel
        || gated_expr cls recv
        || List.exists (gated_expr cls) first_args
        || List.exists
             (fun (s, a, _) ->
               List.mem s continuing_sels
               || self_gated cls recv s
               || List.exists (gated_expr cls) a)
             rest
    | EBlockLit blk -> List.exists (gated_expr cls) blk.blk_body
    | EArrayLit xs -> List.exists (gated_expr cls) xs
    | EAssign (_, rhs) -> gated_expr cls rhs
    | EReturn inner -> gated_expr cls inner
    | _ -> false
  in
  gated_method m

and ivar_ty lctx name =
  match List.assoc_opt name lctx.ck.Ck.ck_param_ty_of with
  | Some t -> t
  | None -> Ck.TyPrim "Integer"

and self_ty_wire lctx env cls =
  let ivars = Ck.all_ivars lctx.ck cls in
  let fields =
    List.map
      (fun (n, _) ->
        ( mangle n,
          wire_of_ty
            (match List.assoc_opt n env.lenv_ivars_nom with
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

and purpose_key = function
  | None -> "Any"
  | Some Cabol_kernel.Script_context.Spending -> "Spending"
  | Some Cabol_kernel.Script_context.Minting -> "Minting"
  | Some Cabol_kernel.Script_context.Rewarding -> "Rewarding"
  | Some Cabol_kernel.Script_context.Certifying -> "Certifying"
  | Some Cabol_kernel.Script_context.Voting -> "Voting"
  | Some Cabol_kernel.Script_context.Proposing -> "Proposing"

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
        lower_block_arg lctx env (List.hd args) [] [] (fun () -> IR.EBool (false, sp)),
        sp )
  end
  else if sel = "yourself" && args = [] then lower_expr lctx env recv
  else if sel = "ifTrue:ifFalse:" || sel = "ifTrue:" || sel = "ifFalse:" then begin
    let fake = { e_paren = false; e_node = ESend { recv; sel; args }; e_span = sp } in
    let sty = try ty_of lctx env fake with Refuse _ -> Ck.TyAny in
    let fb = default_ir lctx sty sp in
    let bt_of arg =
      match (try ty_of lctx env arg with Refuse _ -> Ck.TyAny) with
      | Ck.TyBlock (_, t) -> t
      | t -> t
    in
    let recv_ir = lower_expr lctx env recv in
    match sel with
    | "ifTrue:ifFalse:" ->
        let (v1, v2, _) =
          coerce_join sp
            (bt_of (List.nth args 0))
            (lower_block_arg lctx env (List.nth args 0) [] [] fb)
            (bt_of (List.nth args 1))
            (lower_block_arg lctx env (List.nth args 1) [] [] fb)
        in
        IR.EIf (recv_ir, v1, v2, sp)
    | "ifTrue:" ->
        IR.EIf
          ( recv_ir,
            coerce_wire ~from_ty:(wire_of_ty (bt_of (List.hd args)))
              ~to_ty:(wire_of_ty sty)
              (lower_block_arg lctx env (List.hd args) [] [] fb) sp,
            fb (),
            sp )
    | _ ->
        IR.EIf
          ( recv_ir,
            fb (),
            coerce_wire ~from_ty:(wire_of_ty (bt_of (List.hd args)))
              ~to_ty:(wire_of_ty sty)
              (lower_block_arg lctx env (List.hd args) [] [] fb) sp,
            sp )
  end
  else if sel = "caseOf:" then lower_case_of lctx env recv recv_ty args sp
  else if
    (sel = "key" || sel = "first" || sel = "value" || sel = "second")
    && (match recv_ty with Ck.TyTuple _ -> true | _ -> false)
  then
    let idx =
      match sel with "key" | "first" -> 0 | _ -> 1
    in
    IR.EProject (lower_expr lctx env recv, idx, sp)
  else if sel = "value" || (String.length sel >= 5 && String.sub sel 0 5 = "value") then
    (match recv.e_node with
    | EBlockLit blk ->
        let arg_tys =
          List.map (fun a -> try ty_of lctx env a with Refuse _ -> Ck.TyAny) args
        in
        let binders =
          List.mapi
            (fun i a ->
              ignore a;
              let v = fresh lctx "varg" in
              (v, List.nth_opt arg_tys i |> Option.value ~default:Ck.TyAny))
            blk.blk_params
        in
        let env' =
          with_bindings env
            (List.combine blk.blk_params (List.map snd binders))
            (List.combine blk.blk_params
               (List.map (fun (vn, _) -> IR.EVar (vn, sp)) binders))
        in
        let body = lower_stmts lctx env' blk.blk_body (fun () -> IR.EUnit sp) in
        List.fold_left2
          (fun acc (vn, vt) a ->
            tick lctx sp;
            IR.ELet (vn, wire_of_ty vt, lower_expr lctx env a, acc, sp))
          body (List.rev binders) (List.rev args)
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
  let sty =
    let fake =
      { e_paren = false; e_node = ESend { recv; sel = "caseOf:"; args }; e_span = sp }
    in
    try ty_of lctx env fake with Refuse _ -> Ck.TyAny
  in
  let fb = default_ir lctx sty sp in
  let arms =
    List.map
      (fun elem ->
        let (pat, body) =
          match elem.e_node with
          | ESend { recv = p; sel = "->"; args = [ b ] } -> (p, b)
          | _ -> refuse "TALK-E-TYPE01" elem.e_span "caseOf: bad arm"
        in
        let arm_name =
          match pat.e_node with
          | ESym s -> s
          | EVar s -> s
          | EBlockLit blk_pat -> (
              match blk_pat.blk_body with
              | [ { e_node = ESym s; _ } ] -> s
              | [ { e_node = EVar s; _ } ] -> s
              | _ ->
                  refuse "TALK-E-TYPE01" pat.e_span
                    "caseOf: pattern must be #Arm or [ #Arm ]")
          | _ -> refuse "TALK-E-TYPE01" pat.e_span "caseOf: bad pattern"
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
        let bt = ty_of_block lctx env' blk_body in
        ({ arm_tag = tag;
           binders;
           arm_body =
             coerce_wire ~from_ty:(wire_of_ty bt) ~to_ty:(wire_of_ty sty)
               (lower_stmts lctx env' blk_body.blk_body fb) sp }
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
      let synth = { e_paren = false; e_node = EVar rv; e_span = sp } in
      let recv_ir = lower_expr lctx env recv in
      (* R2: [self] lowers to a [TRecord] tuple, not the [TOpaqueData]
         wire of [TyClass _]; bind the cascade receiver at its real wire
         type so the [ELet] type-checks against [self_tuple_expr]. *)
      let recv_wire =
        match recv.e_node with
        | ESelf | ESuper -> self_ty_wire lctx env env.lenv_cls
        | _ -> (
            match recv_ty with
            | Ck.TyClass c -> self_ty_wire lctx env c
            | _ -> wire_of_ty recv_ty)
      in
      let env' =
        { env with
          lenv_nom = (rv, recv_ty) :: env.lenv_nom;
          lenv_ir = (rv, IR.EVar (rv, sp)) :: env.lenv_ir }
      in
      let rec seq envcur = function
        | [] -> IR.EUnit sp
        | [ (sel, args, msp) ] -> lower_send_on lctx envcur synth recv_ty sel args msp
        | (sel, args, msp) :: rest' ->
            let fake =
              { e_paren = false; e_node = ESend { recv = synth; sel; args }; e_span = msp }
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
      IR.ELet (rv, recv_wire, recv_ir, seq env' msgs, sp)

and is_tx_recv lctx env r =
  (try ty_of lctx env r = Ck.TyPrim "Tx" with Refuse _ -> false)

and fold_coll_for lctx env recv recv_ty =
  let tx_send sel =
    match recv.e_node with
    | ESend { recv = r; sel = s2; args = [] } -> s2 = sel && is_tx_recv lctx env r
    | _ -> false
  in
  if tx_send "signatories" then (IR.TxSignatories, Ck.TyPrim "Pkh")
  else if tx_send "outputs" then (IR.TxOutputs, Ck.TyPrim "TxOut")
  else if tx_send "mintFlattened" || tx_send "mint" then
    (IR.TxMintFlattened, Ck.mint_entry_ty)
  else if tx_send "inputs" then (IR.TxInputs, Ck.TyPrim "TxIn")
  else if tx_send "refInputs" then (IR.TxRefInputs, Ck.TyPrim "TxIn")
  else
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

and pure_total_expr lctx env e =
  match e.e_node with
  | EInt _ | EStr _ | ESym _ | EBool _ | ENil | EChar _ | EVar _ | ESelf
  | ESuper -> true
  | EBlockLit blk ->
      List.for_all (pure_total_expr lctx env) blk.blk_body
  | EReturn inner -> pure_total_expr lctx env inner
  | ESend { recv; sel; args } -> pure_send_total lctx env recv sel args
  | ECascade { recv; first_sel; first_args; rest } ->
      pure_total_cascade lctx env recv first_sel first_args rest
  | EArrayLit _ | EAssign _ -> false

and pure_total_cascade lctx env recv first_sel first_args rest =
  let msgs =
    (if first_sel = "" then [] else [ (first_sel, first_args) ])
    @ List.map (fun (s, a, _) -> (s, a)) rest
  in
  let rec go cur = function
    | [] -> true
    | (sel, args) :: tl ->
        pure_send_total lctx env cur sel args
        && go
             { e_paren = false;
               e_node = ESend { recv = cur; sel; args };
               e_span = cur.e_span }
             tl
  in
  go recv msgs

(* N2: strictly type-directed Pure_total. A send is pure-total only
   when its receiver has a concrete primitive/record/tuple type and
   the selector is a provably total primitive ON THAT TYPE. Every
   user-defined method (any receiver whose class defines [sel], and
   every [self] send resolving to a method) is excluded, even when
   named like a primitive ([fee], [size], [value], [out], [at:], ...).
   May-fail primitives are excluded on every type: [inlineDatum],
   [paymentPkh], [scriptHash], [at:], [value] (TxOut), [detect:ifNone:],
   [datum]/[redeemer] ambient reads, and all division ([//], [\\], [/],
   [div:], [mod:], [quo:], [rem:]). Asserted [check*] forms (ERequire)
   are excluded. *)
and pure_send_total lctx env recv sel args =
  if not (pure_total_expr lctx env recv) then false
  else if not (List.for_all (pure_total_expr lctx env) args) then false
  else
    let nargs n = List.length args = n in
    let is_check =
      String.length sel >= 5 && String.sub sel 0 5 = "check"
    in
    if is_check then false
    else
      (match recv.e_node with
      | ESelf | ESuper ->
          let cls =
            match recv.e_node with
            | ESuper -> (
                match Ck.class_chain lctx.ck env.lenv_cls with
                | _ :: c2 :: _ -> c2.c_name
                | _ -> env.lenv_cls)
            | _ -> env.lenv_cls
          in
          if Ck.lookup_method lctx.ck cls sel <> None then false
          else
            let eff_purpose =
              match env.lenv_purpose with
              | Some _ as p -> p
              | None -> class_purpose_of lctx cls
            in
            (match sel with
            | "txInfo" | "yourself" -> nargs 0
            | "ownPolicy" | "policyId" ->
                nargs 0
                && eff_purpose
                   = Some Cabol_kernel.Script_context.Minting
            | "ownScriptHash" ->
                nargs 0
                && eff_purpose
                   = Some Cabol_kernel.Script_context.Spending
            | _ -> false)
      | _ -> (
          match
            (try Some (ty_of lctx env recv) with Refuse _ -> None)
          with
          | None -> false
          | Some recv_ty ->
              pure_send_on_ty lctx env recv_ty sel args))

and pure_send_on_ty lctx env recv_ty sel args =
  let nargs n = List.length args = n in
  let is_check =
    String.length sel >= 5 && String.sub sel 0 5 = "check"
  in
  if is_check then false
  else if sel = "yourself" && nargs 0 then true
  else
    let user_cls =
      match recv_ty with
      | Ck.TyClass c -> Some c
      | Ck.TyPrim p when Ck.find_class lctx.ck p <> None -> Some p
      | _ -> None
    in
    if
      (match user_cls with
      | Some c -> Ck.lookup_method lctx.ck c sel <> None
      | None -> false)
    then false
    else
      let arg_ty i =
        try Some (ty_of lctx env (List.nth args i)) with Refuse _ -> None
      in
      let eq_ok () =
        nargs 1
        && (match arg_ty 0 with
            | Some t -> t = recv_ty
            | None -> false)
      in
      (match recv_ty with
      | Ck.TyPrim "Tx" ->
          (match sel with
          | "signatories" | "outputs" | "inputs" | "refInputs" | "mint"
            | "mintFlattened" | "validityRange" | "fee" | "txId" ->
              nargs 0
          | "signedBy:" | "includesSigner:" | "paidLovelaceTo:"
            | "paidLovelaceToScript:" ->
              nargs 1
          | "paidTo:atLeast:" | "mintAt:token:" | "mintQty:token:" ->
              nargs 2
          | _ -> false)
      | Ck.TyPrim "TxOut" ->
          (match sel with
          | "lovelace" | "hasInlineDatum" -> nargs 0
          | "paysPkh:" | "paysScript:" -> nargs 1
          | "assetAt:token:" | "qtyAt:token:" -> nargs 2
          | _ -> false)
      | Ck.TyPrim "TxIn" -> sel = "lovelace" && nargs 0
      | Ck.TyPrim "ValidityRange" ->
          (match sel with
          | "startsAtOrAfter:" | "startsStrictlyAfter:"
            | "endsStrictlyBefore:" | "endsAtOrBefore:" ->
              nargs 1
          | _ -> false)
      | Ck.TyPrim "Value" ->
          (match sel with
          | "lovelace" -> nargs 0
          | "qtyAt:token:" | "assetAt:token:" -> nargs 2
          | _ -> false)
      | Ck.TyPrim p when Ck.is_int_like_ty (Ck.TyPrim p) ->
          (match sel with
          | "+" | "-" | "*" | "<" | "<=" | ">" | ">=" | "=" | "~=" -> nargs 1
          | "negated" | "abs" -> nargs 0
          | "min:" | "max:" -> nargs 1
          | _ -> false)
      | Ck.TyPrim p when Ck.is_bytes_like_ty (Ck.TyPrim p) ->
          (match sel with
          | "size" | "blake2b224" | "blake2b256" | "sha256" | "sha3_256" ->
              nargs 0
          | "appendBytes:" | "&" -> nargs 1
          | "=" | "~=" -> eq_ok ()
          | _ -> false)
      | Ck.TyPrim "Boolean" ->
          (match sel with
          | "not" -> nargs 0
          | "and:" | "or:" | "ifTrue:" | "ifFalse:" | "&" -> nargs 1
          | "ifTrue:ifFalse:" -> nargs 2
          | "=" | "~=" -> eq_ok ()
          | _ -> false)
      | Ck.TyPrim _ -> false
      | Ck.TyRecord { tr_fields; _ } ->
          nargs 0 && List.mem_assoc sel tr_fields
      | Ck.TyTuple tys ->
          (match sel with
          | "key" | "first" | "value" | "second" ->
              nargs 0 && List.length tys = 2
          | "=" | "~=" -> eq_ok ()
          | _ -> false)
      | Ck.TyList _ ->
          (match sel with
          | "size" | "isEmpty" | "reverse" -> nargs 0
          | "=" | "~=" -> eq_ok ()
          | _ -> false)
      | Ck.TyMap _ ->
          (match sel with
          | "keys" | "values" | "entries" | "size" | "isEmpty" -> nargs 0
          | "includesKey:" -> nargs 1
          | "=" | "~=" -> eq_ok ()
          | _ -> false)
      | Ck.TyOption _ ->
          (match sel with
          | "isNil" | "isNotNil" | "isSome" | "isNone" -> nargs 0
          | "=" | "~=" -> eq_ok ()
          | _ -> false)
      | Ck.TyBlock (params, _) -> sel = "value" && nargs (List.length params)
      | Ck.TyVariant _ | Ck.TyClass _ | Ck.TyAny -> false)

and lower_list_send lctx env _recv recv_ty coll elem_nom sel args sp =
  let acc_var_ir acc = IR.EVar (acc, sp) in
  (* generic fold body builder: given acc/elem var names, build env' *)
  let fold_with ~acc_wire ~init body_fn =
    make_fold lctx coll ~acc_wire ~init ~elem_nom sp body_fn
  in
  (* Pure_total-guarded select: fusion (M6/N2): select: + size/inject:/
     allSatisfy:/anySatisfy: fold in a single pass only when the inner
     receiver, the select predicate, and (for short-circuiting folds)
     the outer block are all type-directed Pure_total. *)
  let fused_select =
    match sel with
    | ("size" | "inject:into:" | "allSatisfy:" | "anySatisfy:") ->
        (match _recv.e_node with
        | ESend { recv = inner_recv; sel = "select:"; args = [ pred_arg ] } ->
            let inner_ty = ty_of lctx env inner_recv in
            let (icoll, ielem) =
              fold_coll_for lctx env inner_recv inner_ty
            in
            let penv_nominal =
              with_bindings env
                [ (block_param_name pred_arg 0, ielem) ]
                [ (block_param_name pred_arg 0, IR.EUnit sp) ]
            in
            let outer_pure =
              match sel with
              | "anySatisfy:" | "allSatisfy:" ->
                  let arg = List.hd args in
                  let oenv =
                    with_bindings env
                      [ (block_param_name arg 0, ielem) ]
                      [ (block_param_name arg 0, IR.EUnit sp) ]
                  in
                  pure_total_expr lctx oenv arg
              | _ -> true
            in
            (match
               pure_total_expr lctx penv_nominal pred_arg
               && pure_total_expr lctx env inner_recv
               && outer_pure
             with
            | false -> None
            | true ->
            let pred_ir env' elem_expr =
              lower_block_arg lctx env' pred_arg [ ielem ] [ elem_expr ]
                (fun () -> IR.EBool (false, sp))
            in
            let penv elem_expr =
              with_bindings env
                [ (block_param_name pred_arg 0, ielem) ]
                [ (block_param_name pred_arg 0, elem_expr) ]
            in
            let fused =
              match sel with
              | "size" ->
                  make_fold lctx icoll ~acc_wire:IR.TInt
                    ~init:(IR.EInt (Z.zero, sp)) ~elem_nom:ielem sp
                    (fun acc elem_expr _el _idx ->
                      let env' = penv elem_expr in
                      IR.EIf
                        ( pred_ir env' elem_expr,
                          IR.EBinop
                            (IR.Add, acc_var_ir acc, IR.EInt (Z.one, sp), sp),
                          acc_var_ir acc,
                          sp ))
              | "inject:into:" ->
                  let init_ty = ty_of lctx env (List.nth args 0) in
                  let init_ir = lower_expr lctx env (List.nth args 0) in
                  let arg = List.nth args 1 in
                  make_fold lctx icoll ~acc_wire:(wire_of_ty init_ty)
                    ~init:init_ir ~elem_nom:ielem sp
                    (fun acc elem_expr _el _idx ->
                      let env' = penv elem_expr in
                      let pred = pred_ir env' elem_expr in
                      let env'' =
                        with_bindings env
                          [ (block_param_name arg 0, init_ty);
                            (block_param_name arg 1, ielem) ]
                          [ (block_param_name arg 0, acc_var_ir acc);
                            (block_param_name arg 1, elem_expr) ]
                      in
                      let bt =
                        match arg.e_node with
                        | EBlockLit blk -> ty_of_block lctx env'' blk
                        | _ -> init_ty
                      in
                      IR.EIf
                        ( pred,
                          coerce_wire ~from_ty:(wire_of_ty bt)
                            ~to_ty:(wire_of_ty init_ty)
                            (lower_block_arg lctx env'' arg
                               [ init_ty; ielem ]
                               [ acc_var_ir acc; elem_expr ]
                               (default_ir lctx init_ty sp))
                            sp,
                          acc_var_ir acc,
                          sp ))
              | "allSatisfy:" | "anySatisfy:" ->
                  let is_all = sel = "allSatisfy:" in
                  let arg = List.hd args in
                  make_fold lctx icoll ~acc_wire:IR.TBool
                    ~init:(IR.EBool (is_all, sp)) ~elem_nom:ielem sp
                    (fun acc elem_expr _el _idx ->
                      let env' = penv elem_expr in
                      let pred = pred_ir env' elem_expr in
                      let cenv =
                        with_bindings env
                          [ (block_param_name arg 0, ielem) ]
                          [ (block_param_name arg 0, elem_expr) ]
                      in
                      let hit =
                        lower_block_arg lctx cenv arg [ ielem ] [ elem_expr ]
                          (fun () -> IR.EBool (false, sp))
                      in
                      IR.EBinop
                        ( (if is_all then IR.And else IR.Or),
                          acc_var_ir acc,
                          IR.EIf
                            ( pred, hit, IR.EBool (is_all, sp), sp ),
                          sp ))
              | _ -> assert false
            in
            Some fused)
        | _ -> None)
    | _ -> None
  in
  (match fused_select with
   | Some ir -> ir
   | None ->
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
                (fun () -> IR.EBool (false, sp))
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
            [ (block_param_name arg 0, IR.EUnit sp) ]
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
              (fun () -> IR.EBool (false, sp))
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
          let bt =
            match arg.e_node with
            | EBlockLit blk -> ty_of_block lctx env' blk
            | _ -> init_ty
          in
          coerce_wire ~from_ty:(wire_of_ty bt) ~to_ty:(wire_of_ty init_ty)
            (lower_block_arg lctx env' arg [ init_ty; elem_nom ]
               [ acc_var_ir acc; elem_expr ]
               (default_ir lctx init_ty sp))
            sp)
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
                (fun () -> IR.EBool (false, sp))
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
      (* N4: join some/none wire types (e.g. PosixTime vs Integer). *)
      let none_arg = List.nth args 1 in
      let none_ty =
        match none_arg.e_node with
        | EBlockLit blk -> ty_of_block lctx env blk
        | _ -> elem_nom
      in
      let sty = Ck.join_ty elem_nom none_ty in
      let res_b = fresh lctx "det" in
      IR.EMatchVariant
        ( folded,
          [ { arm_tag = 0;
              binders = [ (res_b, wire_of_ty elem_nom) ];
              arm_body =
                coerce_wire ~from_ty:(wire_of_ty elem_nom)
                  ~to_ty:(wire_of_ty sty) (IR.EVar (res_b, sp)) sp };
            { arm_tag = 1; binders = [];
              arm_body =
                coerce_wire ~from_ty:(wire_of_ty none_ty)
                  ~to_ty:(wire_of_ty sty)
                  (lower_block_arg lctx env none_arg [] []
                     (default_ir lctx none_ty sp))
                  sp } ],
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
          (fun () -> IR.EBool (false, sp))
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
      let folded =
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
              (fun () -> IR.EUnit sp)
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
      in
      IR.EListRev (folded, sp)
  | "includes:" ->
      (* W4B 5: the search argument is hoisted into a let before the
         fold, so it is evaluated exactly once — never 0x on an
         empty collection and never Nx per element. *)
      let av = fresh lctx "arg" in
      IR.ELet
        ( av, wire_of_ty elem_nom, lower_expr lctx env (List.hd args),
          fold_with ~acc_wire:IR.TBool ~init:(IR.EBool (false, sp))
            (fun acc elem_expr _el _idx ->
              IR.EBinop
                ( IR.Or, acc_var_ir acc,
                  IR.EBinop (IR.Eq, elem_expr, IR.EVar (av, sp), sp),
                  sp )),
          sp )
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
            [ (block_param_name arg 0, IR.EUnit sp) ]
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
                (fun () -> IR.EListNil (wire_of_ty inner_ty, sp))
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
            inner)
      in
      IR.EListRev (outer, sp)
  | _ ->
      refuse "TALK-E-SEL01" sp ("unknown collection selector " ^ sel))
  |> fun r -> ignore recv_ty; r

and block_param_name arg i =
  match arg.e_node with
  | EBlockLit blk ->
      (match List.nth_opt blk.blk_params i with
      | Some n -> n
      | None -> "x" ^ string_of_int i)
  | _ -> "x" ^ string_of_int i

and floor_div_ir lctx ~a_ty ~b_ty a b sp =
  (* IR.Div/IR.Quot both lower to truncating quotientInteger in this
     backend, so Smalltalk floored [//] is derived: adjust when the
     truncating remainder is nonzero and signs differ. Operands are
     ELet-bound ONCE (no exponential duplication). N4: coerce wire-distinct
     int-like operands (e.g. TPosixTime) to TInt before the TInt binds. *)
  tick lctx sp;
  let a = coerce_wire ~from_ty:(wire_of_ty a_ty) ~to_ty:IR.TInt a sp in
  let b = coerce_wire ~from_ty:(wire_of_ty b_ty) ~to_ty:IR.TInt b sp in
  let va = fresh lctx "fdva" and vb = fresh lctx "fdvb" in
  let a' = IR.EVar (va, sp) and b' = IR.EVar (vb, sp) in
  let q = IR.EBinop (IR.Quot, a', b', sp) in
  let r = IR.EBinop (IR.Rem, a', b', sp) in
  let same_sign =
    IR.EBinop
      ( IR.Eq,
        IR.EBinop (IR.Lt, a', IR.EInt (Z.zero, sp), sp),
        IR.EBinop (IR.Lt, b', IR.EInt (Z.zero, sp), sp),
        sp )
  in
  let adjust =
    IR.EBinop
      ( IR.Or, IR.EBinop (IR.Eq, r, IR.EInt (Z.zero, sp), sp), same_sign, sp )
  in
  let body =
    IR.EIf (adjust, q, IR.EBinop (IR.Sub, q, IR.EInt (Z.one, sp), sp), sp)
  in
  IR.ELet (va, IR.TInt, a, IR.ELet (vb, IR.TInt, b, body, sp), sp)

(* Tuple/record equality decomposes into component equality (IR Eq
   has no structured-pair/record form at the backend). *)
and structured_eq_ir _lctx ~neg ty a b sp =
  let rec eq_of ty x y =
    match ty with
    | Ck.TyTuple tys ->
        List.fold_left
          (fun acc (i, t) ->
            IR.EBinop
              ( IR.And, acc,
                eq_of t (IR.EProject (x, i, sp)) (IR.EProject (y, i, sp)),
                sp ))
          (IR.EBool (true, sp))
          (List.mapi (fun i t -> (i, t)) tys)
    | Ck.TyRecord { tr_fields; _ } ->
        List.fold_left
          (fun acc (i, (_, t)) ->
            IR.EBinop
              ( IR.And, acc,
                eq_of t (IR.EProject (x, i, sp)) (IR.EProject (y, i, sp)),
                sp ))
          (IR.EBool (true, sp))
          (List.mapi (fun i f -> (i, f)) tr_fields)
    | _ -> IR.EBinop (IR.Eq, x, y, sp)
  and neq_of ty x y =
    match ty with
    | Ck.TyTuple tys ->
        List.fold_left
          (fun acc (i, t) ->
            IR.EBinop
              ( IR.Or, acc,
                neq_of t (IR.EProject (x, i, sp)) (IR.EProject (y, i, sp)),
                sp ))
          (IR.EBool (false, sp))
          (List.mapi (fun i t -> (i, t)) tys)
    | Ck.TyRecord { tr_fields; _ } ->
        List.fold_left
          (fun acc (i, (_, t)) ->
            IR.EBinop
              ( IR.Or, acc,
                neq_of t (IR.EProject (x, i, sp)) (IR.EProject (y, i, sp)),
                sp ))
          (IR.EBool (false, sp))
          (List.mapi (fun i f -> (i, f)) tr_fields)
    | _ -> IR.EBinop (IR.Neq, x, y, sp)
  in
  if neg then neq_of ty a b else eq_of ty a b

and lower_send_general lctx env recv recv_ty sel args sp =
  (* binary operators first (checker already validated) *)
  let arith = [ "+"; "-"; "*"; "//"; "\\\\"; "/" ] in
  let compare_ops = [ "<"; "<="; ">"; ">="; "="; "~=" ] in
  if sel = "//" then
    floor_div_ir lctx ~a_ty:recv_ty
      ~b_ty:(ty_of lctx env (List.hd args))
      (lower_expr lctx env recv) (lower_expr lctx env (List.hd args)) sp
  else if
    (sel = "=" || sel = "~=")
    && (match recv_ty with Ck.TyTuple _ | Ck.TyRecord _ -> true | _ -> false)
  then begin
    let rv = fresh lctx "eqr" and av = fresh lctx "eqa" in
    let eq =
      structured_eq_ir lctx ~neg:(sel = "~=") recv_ty (IR.EVar (rv, sp))
        (IR.EVar (av, sp)) sp
    in
    IR.ELet
      ( rv, wire_of_ty recv_ty, lower_expr lctx env recv,
        IR.ELet
          ( av, wire_of_ty recv_ty, lower_expr lctx env (List.hd args), eq,
            sp ),
        sp )
  end
  else if List.mem sel arith || List.mem sel compare_ops then begin
    let op =
      match sel with
      | "+" -> IR.Add
      | "-" -> IR.Sub
      | "*" -> IR.Mul
      | "//" -> IR.Div
      | "\\\\" -> IR.Mod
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
          (* W4B 5: hoist the key argument before the fold (exactly
             once, even on an empty dictionary). *)
          let av = fresh lctx "arg" in
          let coll = IR.UserList (IR.EMapEntries (recv_ir, sp)) in
          let acc = fresh lctx "acc" and el = fresh lctx "elem"
          and idx = fresh lctx "idx" in
          ignore idx;
          IR.ELet
            ( av, wire_of_ty k, lower_expr lctx env (List.hd args),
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
                             IR.EVar (av, sp),
                             sp ),
                         sp ) },
                 sp),
              sp )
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
          let sty =
            let fake =
              { e_paren = false;
                e_node = ESend { recv; sel = "ifSome:ifNone:"; args };
                e_span = sp }
            in
            try ty_of lctx env fake with Refuse _ -> Ck.TyAny
          in
          let bt0 =
            match block_stmts arg0 with
            | Some blk -> ty_of_block lctx env1 blk
            | None -> sty
          in
          let bt1 =
            match block_stmts (List.nth args 1) with
            | Some blk -> ty_of_block lctx env blk
            | None -> sty
          in
          IR.EMatchVariant
            ( recv_ir,
              [ { arm_tag = 0; binders = [ (b, wire_of_ty elem) ];
                  arm_body =
                    coerce_wire ~from_ty:(wire_of_ty bt0)
                      ~to_ty:(wire_of_ty sty)
                      (lower_block_arg lctx env1 arg0 [ elem ]
                         [ IR.EVar (b, sp) ]
                         (default_ir lctx bt0 sp))
                      sp };
                { arm_tag = 1; binders = [];
                  arm_body =
                    coerce_wire ~from_ty:(wire_of_ty bt1)
                      ~to_ty:(wire_of_ty sty)
                      (lower_block_arg lctx env (List.nth args 1) [] []
                         (default_ir lctx bt1 sp))
                      sp } ],
              sp )
      | "ifNone:" ->
          let b = fresh lctx "some" in
          let bt1 =
            match block_stmts (List.hd args) with
            | Some blk -> ty_of_block lctx env blk
            | None -> elem
          in
          IR.EMatchVariant
            ( recv_ir,
              [ { arm_tag = 0;
                  binders = [ (b, wire_of_ty elem) ];
                  arm_body = IR.EVar (b, sp) };
                { arm_tag = 1; binders = [];
                  arm_body =
                    coerce_wire ~from_ty:(wire_of_ty bt1)
                      ~to_ty:(wire_of_ty elem)
                      (lower_block_arg lctx env (List.hd args) [] []
                         (default_ir lctx bt1 sp))
                      sp } ],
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
  | Ck.TyTuple _ ->
      let idx =
        match sel with "key" | "first" -> 0 | "value" | "second" -> 1
        | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel ^ " for Tuple")
      in
      IR.EProject (lower_expr lctx env recv, idx, sp)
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
    (* W4B 5: the signer argument is evaluated exactly once before
       the fold — an empty signatory list must not skip it (and a
       non-empty one must not re-evaluate it per element). *)
    let av = fresh lctx "signer" in
    let aw = wire_of_ty (ty_of lctx env (List.hd args)) in
    IR.ELet
      ( av, aw, argv 0,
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
                  IR.EBinop (IR.Eq, IR.EVar (el, sp), IR.EVar (av, sp), sp),
                  sp ) },
           sp),
        sp )
  in
  let paid_lovelace pays =
    let el = fresh lctx "out" and acc = fresh lctx "acc"
    and idx = fresh lctx "idx" in
    ignore idx;
    (* W4B 5: hoist the payee argument before the outputs fold. *)
    let av = fresh lctx "payee" in
    let proj =
      match pays with
      | `Pkh -> IR.OutPaysPkh (IR.EVar (av, sp))
      | `Script -> IR.OutPaysScript (IR.EVar (av, sp))
    in
    IR.ELet
      ( av, wire_of_ty (ty_of lctx env (List.hd args)), argv 0,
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
                  sp ) },
           sp),
        sp )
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
      | "signatories" ->
          let el = fresh lctx "sig" and acc = fresh lctx "acc"
          and idx = fresh lctx "idx" in
          ignore idx;
          let folded =
            IR.EFold
              ({ fold_coll = IR.TxSignatories;
                 fold_acc_ty = IR.TList IR.THash28;
                 fold_acc_init = IR.EListNil (IR.THash28, sp);
                 fold_acc = acc;
                 fold_elem = el;
                 fold_index = idx;
                 fold_pred = None;
                 fold_body =
                   IR.EListCons
                     ( IR.EUnop
                         ( IR.DecodeData IR.THash28,
                           IR.EUnop (IR.BData, IR.EVar (el, sp), sp),
                           sp ),
                       IR.EVar (acc, sp),
                       sp ) },         sp)
          in
          IR.EListRev (folded, sp)
      | "outputs" -> IR.ETxOutputs sp
      | "inputs" -> IR.ETxInputs sp
      | "refInputs" -> IR.ETxRefInputs sp
      | "validityRange" -> IR.EValidTime sp
      | "fee" -> IR.ETxFee sp
      | "txId" -> IR.ETxId sp
      | "mint" | "mintFlattened" ->
          let coll = IR.TxMintFlattened in
          ignore recv_ty;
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
          IR.EUnop
            ( IR.DecodeData IR.THash28,
              IR.EUnop
                (IR.BData, IR.ETxOutProj (IR.OutPaymentPkh, Lazy.force recv_ir, sp), sp),
              sp )
      | "value" -> IR.ETxOutProj (IR.OutValueData, Lazy.force recv_ir, sp)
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
      | "quo:" | "rem:" | "mod:" ->
          let op =
            match sel with "quo:" -> IR.Quot | "rem:" -> IR.Rem | _ -> IR.Mod
          in
          let arg_ty = ty_of lctx env (List.hd args) in
          IR.EBinop
            ( op,
              coerce_wire ~from_ty:(wire_of_ty recv_ty) ~to_ty:IR.TInt
                (Lazy.force recv_ir) sp,
              coerce_wire ~from_ty:(wire_of_ty arg_ty) ~to_ty:IR.TInt
                (argv 0) sp,
              sp )
      | "div:" ->
          floor_div_ir lctx ~a_ty:recv_ty
            ~b_ty:(ty_of lctx env (List.hd args))
            (Lazy.force recv_ir) (argv 0) sp
      | "min:" | "max:" ->
          (* N4: coerce to TInt before the TInt ELet binds. *)
          let arg_ty = ty_of lctx env (List.hd args) in
          let va = fresh lctx "mva" and vb = fresh lctx "mvb" in
          let a' = IR.EVar (va, sp) and b' = IR.EVar (vb, sp) in
          let cmp = if sel = "min:" then IR.Lt else IR.Gt in
          IR.ELet
            ( va, IR.TInt,
              coerce_wire ~from_ty:(wire_of_ty recv_ty) ~to_ty:IR.TInt
                (Lazy.force recv_ir) sp,
              IR.ELet
                ( vb, IR.TInt,
                  coerce_wire ~from_ty:(wire_of_ty arg_ty) ~to_ty:IR.TInt
                    (argv 0) sp,
                  IR.EIf (IR.EBinop (cmp, a', b', sp), a', b', sp),
                  sp ),
              sp )
      | "negated" ->
          IR.EBinop
            ( IR.Sub, IR.EInt (Z.zero, sp),
              coerce_wire ~from_ty:(wire_of_ty recv_ty) ~to_ty:IR.TInt
                (Lazy.force recv_ir) sp,
              sp )
      | "abs" ->
          let va = fresh lctx "ava" in
          let a' = IR.EVar (va, sp) in
          IR.ELet
            ( va, IR.TInt,
              coerce_wire ~from_ty:(wire_of_ty recv_ty) ~to_ty:IR.TInt
                (Lazy.force recv_ir) sp,
              IR.EIf
                ( IR.EBinop (IR.Gte, a', IR.EInt (Z.zero, sp), sp),
                  a',
                  IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp), a', sp),
                  sp ),
              sp )
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel))
  | Ck.TyPrim "OpaqueData" ->
      (match sel with
      | "decodeAs:" ->
          tick lctx sp;
          let (target_ty, _name) =
            match List.hd args with
            | { e_node = ESym name; e_span = asp; _ } ->
                (match List.assoc_opt name lctx.ck.Ck.ck_registry with
                | Some sty ->
                    (Ck.expand_spec ~sp:asp lctx.ck.Ck.ck_registry sty, name)
                | None ->
                    refuse "TALK-E-CODEC" asp
                      ("decodeAs: unknown spec #" ^ name))
            | a ->
                refuse "TALK-E-TYPE01" a.e_span
                  "decodeAs: needs a #SpecName symbol"
          in
          (* N6: bind the decode ONCE; guards/body read the variable. *)
          let v = fresh lctx "dec" and u = fresh lctx "decg" in
          let d = fresh lctx "decv" in
          let decoded = IR.EVar (d, sp) in
          IR.ELet
            ( v, IR.TOpaqueData, Lazy.force recv_ir,
              IR.ELet
                ( d, wire_of_ty target_ty,
                  IR.EUnop
                    ( IR.DecodeData (wire_of_ty target_ty),
                      IR.EVar (v, sp), sp ),
                  (if lctx.guards_on then
                     IR.ELet
                       ( u, IR.TUnit,
                         IR.ERequire (guard_cond lctx target_ty decoded sp, sp),
                         decoded,
                         sp )
                   else decoded),
                  sp ),
              sp )
      | _ -> refuse "TALK-E-SEL01" sp ("unknown selector " ^ sel))
  | Ck.TyPrim p when Ck.is_bytes_like_ty (Ck.TyPrim p) ->
      (match sel with
      | "size" -> IR.EUnop (IR.ByteLength, Lazy.force recv_ir, sp)
      | "appendBytes:" ->
          IR.EBinop (IR.AppendBytes, Lazy.force recv_ir, argv 0, sp)
      | "blake2b224" -> IR.EUnop (IR.Blake2b_224, Lazy.force recv_ir, sp)
      | "blake2b256" -> IR.EUnop (IR.Blake2b_256, Lazy.force recv_ir, sp)
      | "sha256" -> IR.EUnop (IR.Sha2_256, Lazy.force recv_ir, sp)
      | "sha3_256" -> IR.EUnop (IR.Sha3_256, Lazy.force recv_ir, sp)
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
  if has_block || purpose_gated_method lctx m then begin
    (* Inline (monomorphize) block-bearing helpers. Arguments are
       ELet-bound ONCE (strict call-by-value; no call-by-name
       exponential duplication). *)
    let binders =
      List.mapi
        (fun i pn ->
          let v = fresh lctx ("pa" ^ pn) in
          let at =
            List.nth_opt arg_tys i |> Option.value ~default:Ck.TyAny
          in
          let actual =
            List.nth_opt args i
            |> Option.map (fun a ->
                 try ty_of lctx env a with Refuse _ -> Ck.TyAny)
            |> Option.value ~default:Ck.TyAny
          in
          (pn, v, at, actual))
        m.m_params
    in
    (* R1: seed the callee with the isolated ivar bindings only, never
       the caller's [lenv_nom]/[lenv_ir] (dynamic capture of caller
       params/temps by callee ivars). *)
    let env' =
      { env with
        lenv_cls = m.m_class;
        lenv_nom =
          (List.map (fun (pn, _, at, _) -> (pn, at)) binders)
          @ List.map (fun t -> (t, Ck.TyAny)) m.m_temps
          @ env.lenv_ivars_nom;
        lenv_ir =
          (List.map (fun (pn, v, _, _) -> (pn, IR.EVar (v, sp))) binders)
          @ List.map
              (fun t -> (t, default_ir lctx Ck.TyAny sp ()))
              m.m_temps
          @ env.lenv_ivars_ir;
        lenv_ivars_nom = env.lenv_ivars_nom;
        lenv_ivars_ir = env.lenv_ivars_ir;
        lenv_entry = false }
    in
    let body = lower_stmts lctx env' m.m_body (default_ir lctx result_ty sp) in
    List.fold_left2
      (fun acc (pn, v, at, actual) air ->
        ignore pn;
        tick lctx sp;
        let bound =
          if actual = Ck.TyAny || at = Ck.TyAny then air
          else
            coerce_wire ~from_ty:(wire_of_ty actual)
              ~to_ty:(wire_of_ty at) air sp
        in
        IR.ELet (v, wire_of_ty at, bound, acc, sp))
      body (List.rev binders) (List.rev arg_irs)
  end
  else begin
    let decl = get_or_build_fn lctx env m arg_tys result_ty in
    let self_expr = self_tuple_expr lctx env sp m.m_class in
    let actual_tys =
      List.map
        (fun a -> try ty_of lctx env a with Refuse _ -> Ck.TyAny)
        args
    in
    let coerced =
      List.mapi
        (fun i air ->
          let param_ty =
            List.nth_opt arg_tys i |> Option.value ~default:Ck.TyAny
          in
          let actual_ty =
            List.nth_opt actual_tys i |> Option.value ~default:Ck.TyAny
          in
          if actual_ty = Ck.TyAny || param_ty = Ck.TyAny then air
          else
            coerce_wire ~from_ty:(wire_of_ty actual_ty)
              ~to_ty:(wire_of_ty param_ty) air sp)
        arg_irs
    in
    IR.ECall (decl.IR.fn_name, self_expr :: coerced, sp)
  end

and get_or_build_fn lctx caller_env m arg_tys result_ty =
  (* N5: propagate the caller's purpose (multi-purpose validators have
     no single class purpose); key/mangle by purpose so a helper used
     under distinct purposes lowers to distinct fn_decls. *)
  let purpose =
    (match caller_env.lenv_purpose with
    | Some _ as p -> p
    | None -> class_purpose_of lctx m.m_class)
  in
  let key = (m.m_class, m.m_selector ^ "$" ^ purpose_key purpose) in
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
      (* N1: method params shadow ivars (checker order in [nom]/[ir]).
         R1: the ivar portion is also kept separately, unshadowed, for
         [self_tuple_expr]. *)
      let ivars_nom = List.map (fun (n, _) -> (n, ivar_ty lctx n)) ivars in
      let ivars_ir =
        List.mapi
          (fun i (n, _) ->
            (n, IR.EProject (IR.EVar (self_var, m.m_span), i, m.m_span)))
          ivars
      in
      let nom =
        List.combine m.m_params arg_tys
        @ ivars_nom
        @ List.map (fun t -> (t, Ck.TyAny)) m.m_temps
      in
      let env0 =
        { lenv_cls = m.m_class;
          lenv_purpose = purpose;
          lenv_entry = false;
          lenv_nom = nom;
          lenv_ir =
            List.combine m.m_params
              (List.map (fun v -> IR.EVar (v, m.m_span)) param_vars)
            @ ivars_ir
            @ List.map
                (fun t -> (t, default_ir lctx Ck.TyAny m.m_span ()))
                m.m_temps;
          lenv_ivars_nom = ivars_nom;
          lenv_ivars_ir = ivars_ir }
      in
      let body = lower_stmts lctx env0 m.m_body (default_ir lctx result_ty m.m_span) in
      let self_wire = self_ty_wire lctx env0 m.m_class in
      let decl : IR.fn_decl =
        { fn_name =
            mangle
              (m.m_class ^ "$" ^ m.m_selector ^ "$" ^ purpose_key purpose);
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
  (* N1: method params shadow ivars (checker order in [nom]/[ir]).
     R1: the ivar portion is also kept separately, unshadowed, for
     [self_tuple_expr]. *)
  let ivars_nom = List.map (fun (n, _) -> (n, ivar_ty lctx n)) ivars in
  let ivars_ir =
    List.map
      (fun (n, _) ->
        ( n,
          match List.assoc_opt n (Ck.params_of lctx.ck |> List.map (fun (pn, _, _) -> (pn, pn))) with
          | Some _ -> IR.EVar (n, sp0)
          | None -> default_ir lctx (ivar_ty lctx n) sp0 ()))
      ivars
  in
  let nom =
    List.combine m.m_params param_tys
    @ ivars_nom
    @ List.map (fun t -> (t, Ck.TyAny)) m.m_temps
  in
  let env0 =
    { lenv_cls = m.m_class;
      lenv_purpose = Some purpose;
      lenv_entry = true;
      lenv_nom = nom;
      lenv_ir =
        List.combine m.m_params
          (List.map (fun v -> IR.EVar (v, sp0)) param_vars)
        @ ivars_ir
        @ List.map
            (fun t -> (t, default_ir lctx Ck.TyAny sp0 ()))
            m.m_temps;
      lenv_ivars_nom = ivars_nom;
      lenv_ivars_ir = ivars_ir }
  in
  let core_bool = lower_stmts lctx env0 m.m_body (fun () -> IR.EBool (false, sp0)) in
  let core = IR.ERequire (core_bool, sp0) in
  (* ingress: params, then redeemer, then datum (all declared fields) *)
  let core =
    List.fold_left
      (fun acc (pn, pt, _) ->
        ingress_wrap lctx pt (IR.EVar (pn, sp0)) acc sp0)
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

let program_of_checked ?(guards_on = true) ck =
  Ck.set_phase_lower ck;
  let prog = ck.Ck.ck_prog in
  let lctx =
    { ck;
      counter = ref 0;
      nodes = ref 0;
      fns_tbl = Hashtbl.create 16;
      fns_building = Hashtbl.create 16;
      prog_span = prog.prog_span;
      guards_on }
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
      { prog_name = entry_cls; language_id = Some "adatalk";
        IR.purpose;
        script_params =
          List.map
            (fun (n, t, _) -> (n, wire_of_ty t))
            (Ck.params_of ck);
        check_policy = (if guards_on then IR.Strict_lengths else IR.Lenient_lengths);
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
              "lowering produced an unsupported construct" () ]
    else
      (match IR.validate program with
      | Ok () -> Ok program
      | Error ds -> Error ds)
  with
  | Refuse (code, sp, msg, help, related) ->
      Error
        [ D.error ~code ~message:msg ~primary:sp ?help ~related
            ~origin:D.Lowering ~language_id:"adatalk" () ]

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
        let guards_on =
          Option.fold ~none:true
            ~some:(fun cp -> cp.Cabol_common.Check_policy.fault_guards)
            cabol_checks
        in
        (match program_of_checked ~guards_on ck with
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
