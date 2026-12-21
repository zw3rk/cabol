open Lamada_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let refuse code sp msg = Lamada_ast.refuse code sp msg

let sp_of sx = sx.sx_span

type env_entry =
  | LVar of { ty : IR.ty; ir : IR.expr; raw : IR.expr option }
  | LTopVal of { ty : IR.ty; ir : IR.expr; raw : IR.expr option }
  | LFun of {
      lf_params : (string * IR.ty) list;
      lf_param_sxs : sx list;
      lf_body : sx list;
      lf_env : (string * env_entry) list;
      lf_ret_ty : IR.ty;
    }
  | LTopFn of string

type lctx = {
  ck : Lamada_check.checked;
  counter : int ref;
  fns : IR.fn_decl list ref;
  top_vals : (string * env_entry) list ref;
  guards_on : bool;
}

let fresh lctx prefix =
  incr lctx.counter;
  "la_" ^ prefix ^ "_" ^ string_of_int !(lctx.counter)

let sanitize s =
  let buf = Buffer.create (String.length s * 2) in
  let hexdigit n = "0123456789abcdef".[n] in
  String.iter
    (fun c ->
      if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
      then Buffer.add_char buf c
      else if c = '_' then Buffer.add_string buf "__"
      else begin
        let n = Char.code c in
        Buffer.add_char buf '_';
        Buffer.add_char buf 'h';
        Buffer.add_char buf (hexdigit (n / 16));
        Buffer.add_char buf (hexdigit (n mod 16));
        Buffer.add_char buf '_'
      end)
    s;
  Buffer.contents buf

let fresh_for lctx name = fresh lctx (sanitize name)

let ty_of_sx_id lctx sx =
  match Hashtbl.find_opt lctx.ck.Lamada_check.ck_tys sx.sx_id with
  | Some t -> t
  | None -> TInt

let wire lctx t = Lamada_check.wire_ty lctx.ck t
let wire_of_sx lctx sx = wire lctx (ty_of_sx_id lctx sx)

let msg_of_sx = function
  | { sx_node = SStr s; _ } -> s
  | { sx_node = SBytes b; _ } -> Bytes.to_string b
  | _ -> "lamada error"

let fn_ir_name name = "la_" ^ sanitize name

let rec param_env lctx =
  List.map
    (fun (n, t, _) ->
      (n, LVar { ty = wire lctx t; ir = IR.EVar (n, dummy_span_of lctx); raw = None }))
    lctx.ck.Lamada_check.ck_params

and dummy_span_of lctx = lctx.ck.Lamada_check.ck_span

let lookup env name = List.assoc_opt name env

let rec lower_body lctx env exprs =
  match exprs with
  | [] -> IR.EUnit (lctx.ck.Lamada_check.ck_span)
  | [ e ] -> lower_expr lctx env e
  | e :: rest ->
      let u = fresh lctx "unit" in
      let sp = (sp_of e) in
      IR.ELet (u, IR.TUnit, lower_expr lctx env e, lower_body lctx env rest, sp)

and lower_expr lctx env sx =
  let sp = (sp_of sx) in
  match sx.sx_node with
  | SInt n -> IR.EInt (n, sp)
  | SBool b -> IR.EBool (b, sp)
  | SStr s -> IR.EBytes (Bytes.of_string s, sp)
  | SBytes b -> (
      let raw = IR.EBytes (b, sp) in
      match wire_of_sx lctx sx with
      | IR.THash28 ->
          IR.EUnop (IR.DecodeData IR.THash28, IR.EUnop (IR.BData, raw, sp), sp)
      | IR.THash32 ->
          IR.EUnop (IR.DecodeData IR.THash32, IR.EUnop (IR.BData, raw, sp), sp)
      | IR.TAssetName ->
          IR.EUnop (IR.DecodeData IR.TAssetName, IR.EUnop (IR.BData, raw, sp), sp)
      | _ -> raw)
  | SIdent n -> lower_ident lctx env sx n
  | SDefRef n -> lower_defref lctx env sx n
  | SList [] -> IR.EReject (wire_of_sx lctx sx, "lamada: empty expression", sp)
  | SList (h :: args) -> lower_form lctx env sx h args

and lower_ident lctx env sx n =
  match lookup env n with
  | Some (LVar { ir = IR.EVar (v, _); _ }) -> IR.EVar (v, (sp_of sx))
  | Some (LVar { ir; _ }) -> ir
  | Some (LTopVal { ir = IR.EVar (v, _); _ }) -> IR.EVar (v, (sp_of sx))
  | Some (LTopVal { ir; _ }) -> ir
  | Some (LFun _) | Some (LTopFn _) ->
      IR.EReject (wire_of_sx lctx sx, "lamada: function used as value", (sp_of sx))
  | None -> lower_0ary lctx sx n

and lower_defref lctx _env sx n =
  (* definition-site: resolve top-level values/params only; local
     binders in [env] never capture a definition-site reference.
     Top-level values already lowered onto [lctx.top_vals] (R3-CRIT-1)
     win first, so a macro-introduced SDefRef of a value def shadowed
     by a local binder still resolves to the top-level value. Never
     re-invoke lowering of value defs here. *)
  match List.assoc_opt n !(lctx.top_vals) with
  | Some (LTopVal { ir; _ }) -> ir
  | Some _ -> lower_0ary lctx sx n
  | None -> (
      match lookup (param_env lctx) n with
      | Some (LVar { ir; _ }) -> ir
      | _ -> lower_0ary lctx sx n)

and lower_0ary lctx sx n =
  let sp = (sp_of sx) in
  match n with
  | "tx/signatories" -> IR.ETxSignatories sp
  | "tx/inputs" -> IR.ETxInputs sp
  | "tx/ref-inputs" -> IR.ETxRefInputs sp
  | "tx/outputs" -> IR.ETxOutputs sp
  | "tx/certs" -> IR.ETxCerts sp
  | "tx/votes" -> IR.ETxVotes sp
  | "tx/proposals" -> IR.ETxProposals sp
  | "tx/redeemers" -> IR.ETxRedeemers sp
  | "tx/datums" -> IR.ETxDatums sp
  | "tx/mint" -> IR.ETxMintData sp
  | "tx/withdrawals" -> IR.ETxWithdrawals sp
  | "tx/fee" -> IR.ETxFee sp
  | "tx/id" -> IR.ETxId sp
  | "tx/validity-range" -> IR.EValidTime sp
  | "own-policy" ->
      IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp)
  | "own-script-hash" -> IR.EOwnScriptHash sp
  | "own-tx-out-ref" -> IR.EOwnTxOutRef sp
  | _ ->
      IR.EReject (wire_of_sx lctx sx, "lamada: unbound identifier " ^ n, sp)

and is_value_def_fn (f : Lamada_check.fn_info) =
  match f.Lamada_check.fn_value_lambda with
  | Some rhs -> (
      match rhs.sx_node with
      | SList (hh :: _ :: _) when name_of hh = Some "lambda" -> false
      | _ -> true)
  | None -> false

and mentions_value_name name sx =
  let rec go sx =
    match sx.sx_node with
    | SIdent n -> n = name
    | SDefRef n -> n = name
    | SList xs -> List.exists go xs
    | _ -> false
  in
  go sx

and topo_value_defs lctx =
  (* Value definitions in dependency-first order (NEW-CRIT-4). Cycles
     are refused by the checker (LAMA-E-RECURSION in collect_fns); on
     a residual cycle the def is emitted once anyway. *)
  let defs =
    List.filter is_value_def_fn lctx.ck.Lamada_check.ck_fns
  in
  let done_ref = ref [] in
  let visiting = ref [] in
  let rec visit (f : Lamada_check.fn_info) =
    if List.exists (fun g -> g.Lamada_check.fn_name = f.Lamada_check.fn_name) !done_ref
       || List.mem f.Lamada_check.fn_name !visiting then ()
    else begin
      visiting := f.Lamada_check.fn_name :: !visiting;
      (match f.Lamada_check.fn_value_lambda with
       | Some rhs ->
           List.iter
             (fun (g : Lamada_check.fn_info) ->
               if g.Lamada_check.fn_name <> f.Lamada_check.fn_name
                  && mentions_value_name g.Lamada_check.fn_name rhs
               then visit g)
             defs
       | None -> ());
      visiting := List.tl !visiting;
      done_ref := f :: !done_ref
    end
  in
  List.iter visit defs;
  List.rev !done_ref

and top_fn_env lctx =
  (* All non-value-def top-level functions as [LTopFn], on top of
     [param_env] (R3-CRIT-2): the same seeding [program_of_checked]
     uses for the validator body, so calls from value-def RHSs to
     user functions shadowing builtins/accessors dispatch to [ECall]. *)
  List.fold_left
    (fun e (g : Lamada_check.fn_info) ->
      if is_value_def_fn g then e
      else (g.Lamada_check.fn_name, LTopFn (fn_ir_name g.Lamada_check.fn_name)) :: e)
    (param_env lctx) lctx.ck.Lamada_check.ck_fns

and populate_top_vals lctx =
  (* Lower each top-level value def ONCE, in topological order, onto
     [lctx.top_vals] (R3-CRIT-1). Each RHS is lowered in an environment
     of the value defs already populated plus [top_fn_env], so chained
     definitions [(define a 10) (define b (+ a 1))] resolve while a
     macro-introduced [SDefRef] to a ledger atom or a shadowed name
     falls through [lower_defref] to [param_env]/[lower_0ary] instead
     of recursing back into value-def lowering. *)
  List.iter
    (fun (f : Lamada_check.fn_info) ->
      match f.Lamada_check.fn_value_lambda with
      | Some rhs ->
          let env = !(lctx.top_vals) @ top_fn_env lctx in
          let ir = lower_expr lctx env rhs in
          lctx.top_vals :=
            (f.Lamada_check.fn_name,
             LTopVal { ty = wire lctx f.Lamada_check.fn_ret; ir; raw = None })
            :: !(lctx.top_vals)
      | None -> ())
    (topo_value_defs lctx)

and lower_form lctx env sx h args =
  match name_of h with
  | Some "lambda" ->
      IR.EReject (wire_of_sx lctx sx, "lamada: lambda value", (sp_of sx))
  | Some "let" -> lower_let lctx env sx args false
  | Some "let*" -> lower_let lctx env sx args true
  | Some "letrec" -> lower_letrec lctx env sx args
  | Some "if" -> lower_if lctx env sx args
  | Some "begin" -> lower_body lctx env args
  | Some "and" -> lower_andor lctx env sx args true
  | Some "or" -> lower_andor lctx env sx args false
  | Some "not" -> (
      match args with
      | [ a ] -> IR.EUnop (IR.Not, lower_expr lctx env a, (sp_of sx))
      | _ -> IR.EReject (IR.TBool, "lamada: not arity", (sp_of sx)))
  | Some "match" -> lower_match lctx env sx args
  | Some "match-list" -> lower_match_list lctx env sx args
  | Some "ann" -> (match args with [ e; _ ] -> lower_expr lctx env e | _ -> reject_ir lctx sx)
  | Some "decode" -> lower_decode lctx env sx args
  | Some "require!" -> (
      match args with
      | [ c; _msg ] -> IR.ERequire (lower_expr lctx env c, (sp_of sx))
      | _ -> reject_ir lctx sx)
  | Some "error" -> (
      match args with
      | [ msg ] ->
          IR.EReject (wire_of_sx lctx sx, msg_of_sx msg, (sp_of sx))
      | _ -> reject_ir lctx sx)
  | _ -> lower_call lctx env sx h args

and reject_ir lctx sx =
  IR.EReject (wire_of_sx lctx sx, "lamada: unsupported form", (sp_of sx))

and lower_if lctx env sx args =
  match args with
  | [ c; t; e ] ->
      IR.EIf (lower_expr lctx env c, lower_expr lctx env t, lower_expr lctx env e, (sp_of sx))
  | [ c; t ] ->
      let else_ir =
        match prune (ty_of_sx_id lctx sx) with
        | TBool -> IR.EBool (false, (sp_of sx))
        | _ -> IR.EUnit (sp_of sx)
      in
      IR.EIf (lower_expr lctx env c, lower_expr lctx env t, else_ir, (sp_of sx))
  | _ -> reject_ir lctx sx

and lower_andor lctx env sx args is_and =
  let sp = (sp_of sx) in
  let rec go = function
    | [] -> IR.EBool (is_and, sp)
    | [ a ] -> lower_expr lctx env a
    | a :: tl ->
        if is_and then
          IR.EIf
            (lower_expr lctx env a, go tl, IR.EBool (false, sp), sp)
        else
          IR.EIf
            (lower_expr lctx env a, IR.EBool (true, sp), go tl, sp)
  in
  go args

and lower_let lctx env sx args sequential =
  match args with
  | binds_sx :: body ->
      let binds = match list_of binds_sx with Some bs -> bs | None -> [] in
      let rec go_binds cur_env rest lets_rev =
        match rest with
        | [] ->
            let env2 = cur_env in
            let body_ir = lower_body lctx env2 body in
            List.fold_right
              (fun (v, ty, ir) acc -> IR.ELet (v, ty, ir, acc, (sp_of sx)))
              (List.rev lets_rev) body_ir
        | b :: tl -> (
            match list_of b with
            | Some (nm :: [ rhs ]) ->
                let name = binder_name_of_x nm in
                (match lambda_parts_x rhs with
                | Some (params_sx, lam_body) ->
                    let param_sxs =
                      match list_of params_sx with Some ps -> ps | None -> []
                    in
                    let params =
                      List.map
                        (fun p ->
                          let pn = binder_name_of_x p in
                          (pn, wire_of_sx lctx p))
                        param_sxs
                    in
                    let captured =
                      if sequential then cur_env else env
                    in
                    let entry =
                      LFun
                        {
                          lf_params = params;
                          lf_param_sxs = param_sxs;
                          lf_body = lam_body;
                          lf_env = captured;
                          lf_ret_ty = wire_of_sx lctx rhs;
                        }
                    in
                    let next_env =
                      if sequential then (name, entry) :: cur_env
                      else (name, entry) :: cur_env
                    in
                    go_binds next_env tl lets_rev
                | None ->
                    let base_env = if sequential then cur_env else env in
                    let v = fresh_for lctx name in
                    let ty = wire_of_sx lctx rhs in
                    let ir = lower_expr lctx base_env rhs in
                    let entry = LVar { ty; ir = IR.EVar (v, (sp_of rhs)); raw = None } in
                    let next_env =
                      if sequential then (name, entry) :: cur_env else (name, entry) :: cur_env
                    in
                    (* for parallel let, rhs uses outer env (already lowered);
                       body env accumulates all *)
                    go_binds next_env tl ((v, ty, ir) :: lets_rev))
            | _ -> reject_ir lctx sx)
      in
      go_binds env binds []
  | _ -> reject_ir lctx sx

and binder_name_of_x = function
  | { sx_node = SIdent n; _ } -> n
  | { sx_node = SDefRef n; _ } -> n
  | { sx_node = SList ({ sx_node = SIdent n; _ } :: _); _ } -> n
  | { sx_node = SList ({ sx_node = SDefRef n; _ } :: _); _ } -> n
  | sx -> refuse "LAMA-E-PARSE" (sp_of sx) "malformed binder"

and lambda_parts_x sx =
  match sx.sx_node with
  | SList (h :: params_sx :: body) when name_of h = Some "lambda" ->
      Some (params_sx, body)
  | _ -> None

and pack_acc _lctx _sp _acc_tys exprs =
  match exprs with
  | [ e ] -> e
  | _ -> List.hd exprs

and acc_wire_ty lctx acc_tys _result_ty =
  match acc_tys with
  | [ t ] -> wire lctx t
  | [] -> IR.TUnit
  | t :: _ -> wire lctx t

and lower_letrec lctx env sx _args =
  match Hashtbl.find_opt lctx.ck.Lamada_check.ck_loops sx.sx_id with
  | Some (Range_loop { index_name; acc_names; acc_tys; lo; hi; hi_plus_one; inits; updates; result_ty }) ->
      let sp = (sp_of sx) in
      let acc_var = fresh lctx "acc" in
      let idx_var = fresh_for lctx index_name in
      let acc_ty_ir = acc_wire_ty lctx acc_tys result_ty in
      let init_ir =
        pack_acc lctx sp acc_tys
          (List.map (lower_expr lctx env) inits)
      in
      let hi_ir = lower_expr lctx env hi in
      let hi_ir =
        if hi_plus_one then
          IR.EBinop (IR.Add, hi_ir, IR.EInt (Z.one, sp), sp)
        else hi_ir
      in
      let body_ir =
        let upd_env =
          (index_name, LVar { ty = IR.TInt; ir = IR.EVar (idx_var, sp); raw = None })
          :: acc_env_for_pack lctx env sp acc_var acc_names acc_tys
        in
        let upd_irs = List.map (lower_expr lctx upd_env) updates in
        pack_acc lctx sp acc_tys upd_irs
      in
      (match acc_tys with
      | [ _ ] -> body_ir
      | _ -> body_ir)
      |> fun packed ->
      let _ = packed in
      IR.EForRange
        (
          {
            IR.for_lo = lower_expr lctx env lo;
            IR.for_hi = hi_ir;
            IR.for_bound = IR.max_for_range_bound;
            IR.for_acc_ty = acc_ty_ir;
            IR.for_acc_init = init_ir;
            IR.for_acc = acc_var;
            IR.for_index = idx_var;
            IR.for_stop = None;
            IR.for_body = body_ir;
          },
          sp
        )
  | Some (List_loop { coll; elem_name; tail_name; acc_names; acc_tys; inits; updates; result_ty }) ->
      let sp = (sp_of sx) in
      ignore tail_name;
      let (coll_tag, coll_ir) = collection_of lctx env coll in
      ignore coll_ir;
      let acc_var = fresh lctx "acc" in
      let elem_var = fresh_for lctx elem_name in
      let idx_var = fresh lctx "idx" in
      let elem_ty =
        match prune (ty_of_sx_id lctx coll) with
        | TList e -> wire lctx e
        | _ -> IR.TOpaqueData
      in
      let init_ir =
        pack_acc lctx sp acc_tys (List.map (lower_expr lctx env) inits)
      in
      let body_ir =
        let upd_env =
          (elem_name, LVar { ty = elem_ty; ir = IR.EVar (elem_var, sp); raw = None })
          :: acc_env_for_pack lctx env sp acc_var acc_names acc_tys
        in
        pack_acc lctx sp acc_tys (List.map (lower_expr lctx upd_env) updates)
      in
      IR.EFold
        (
          {
            IR.fold_coll = coll_tag;
            IR.fold_acc_ty = acc_wire_ty lctx acc_tys result_ty;
            IR.fold_acc_init = init_ir;
            IR.fold_acc = acc_var;
            IR.fold_elem = elem_var;
            IR.fold_index = idx_var;
            IR.fold_pred = None;
            IR.fold_body = body_ir;
          },
          sp
        )
  | None -> reject_ir lctx sx

and acc_env_for_pack lctx env sp acc_var acc_names acc_tys =
  match acc_tys with
  | [ t ] ->
      [(List.hd acc_names, LVar { ty = wire lctx t; ir = IR.EVar (acc_var, sp); raw = None })]
      @ env
  | _ ->
      List.fold_left
        (fun e (i, n, t) ->
          let v = fresh_for lctx n in
          (* NOTE: pack projections are emitted by caller via lets over
             the body; here we bind names to projection exprs directly,
             which duplicates the projection per use (pure, correct) *)
          let proj = IR.EProject (IR.EVar (acc_var, sp), i, sp) in
          ignore v;
          (n, LVar { ty = wire lctx t; ir = proj; raw = None }) :: e)
        env
        (List.mapi (fun i (n, t) -> (i, n, t)) (List.combine acc_names acc_tys))

and collection_of lctx env coll =
  let coll_name =
    match coll.sx_node with
    | SList [ x ] -> name_of x
    | _ -> name_of coll
  in
  match coll_name with
  | Some "tx/outputs" -> (IR.TxOutputs, IR.ETxOutputs (sp_of coll))
  | Some "tx/inputs" -> (IR.TxInputs, IR.ETxInputs (sp_of coll))
  | Some "tx/ref-inputs" -> (IR.TxRefInputs, IR.ETxRefInputs (sp_of coll))
  | Some "tx/signatories" -> (IR.TxSignatories, IR.ETxSignatories (sp_of coll))
  | Some "tx/certs" -> (IR.TxCerts, IR.ETxCerts (sp_of coll))
  | Some "tx/withdrawals" -> (IR.TxWithdrawals, IR.ETxWithdrawals (sp_of coll))
  | Some "tx/votes" -> (IR.TxVotes, IR.ETxVotes (sp_of coll))
  | Some "tx/proposals" -> (IR.TxProposals, IR.ETxProposals (sp_of coll))
  | Some "tx/redeemers" -> (IR.TxRedeemers, IR.ETxRedeemers (sp_of coll))
  | Some "tx/datums" -> (IR.TxDatums, IR.ETxDatums (sp_of coll))
  | Some "tx/mint" -> (IR.TxMintFlattened, IR.ETxMintData (sp_of coll))
  | _ -> let e = lower_expr lctx env coll in (IR.UserList e, e)

and lower_match lctx env sx args =
  match args with
  | scrut :: arms ->
      let sp = (sp_of sx) in
      let scrut_ir = lower_expr lctx env scrut in
      let st = prune (ty_of_sx_id lctx scrut) in
      let vi =
        match st with
        | TVariant_ref n -> List.assoc_opt n lctx.ck.Lamada_check.ck_variants
        | _ -> None
      in
      (match vi with
      | None -> reject_ir lctx sx
      | Some vi ->
          let scrut_v = fresh lctx "scrut" in
          let wildcard =
            List.find_opt
              (fun arm ->
                match list_of arm with
                | Some (pat :: _) -> (
                    match list_of pat with
                    | Some (h :: _) -> name_of h = Some "_"
                    | _ -> false)
                | _ -> false)
              arms
          in
          let ir_arms =
            List.map
              (fun ai ->
                let arm_opt =
                  match
                    List.find_opt
                      (fun arm ->
                        match list_of arm with
                        | Some (pat :: _) -> (
                            match list_of pat with
                            | Some (h :: _) -> name_of h = Some ai.ai_name
                            | _ -> false)
                        | _ -> false)
                      arms
                  with
                  | Some _ as specific -> specific
                  | None -> wildcard
                in
                match arm_opt with
                | None ->
                    {
                      arm_tag = ai.ai_tag;
                      IR.binders = List.map (fun _ -> (fresh lctx "b", IR.TInt)) ai.ai_fields;
                      IR.arm_body = reject_ir lctx sx;
                    }
                | Some arm -> (
                    match list_of arm with
                    | Some (pat :: body) -> (
                        let binders_sx =
                          match list_of pat with
                          | Some (_ :: bs) -> bs
                          | _ -> []
                        in
                        let is_wild =
                          match wildcard with Some w -> w.sx_id = arm.sx_id | None -> false
                        in
                        if is_wild then begin
                          let env' =
                            match binders_sx with
                            | [ b ] ->
                                (binder_name_of_x b,
                                 LVar
                                   {
                                     ty = wire lctx (TVariant_ref vi.vi_name);
                                     ir = IR.EVar (scrut_v, sp);
                                     raw = None;
                                   })
                                :: env
                            | _ -> env
                          in
                          {
                            arm_tag = ai.ai_tag;
                            IR.binders =
                              List.map
                                (fun f -> (fresh_for lctx f.fi_name, wire lctx f.fi_ty))
                                ai.ai_fields;
                            IR.arm_body = lower_body lctx env' body;
                          }
                        end else begin
                          let env' =
                            List.fold_left2
                              (fun e b f ->
                                let bn = binder_name_of_x b in
                                let v = fresh_for lctx bn in
                                let entry =
                                  LVar
                                    {
                                      ty = wire lctx f.fi_ty;
                                      ir = IR.EVar (v, (sp_of b));
                                      raw = None;
                                    }
                                in
                                (bn, entry) :: e)
                              env binders_sx ai.ai_fields
                          in
                          let binders_ir =
                            List.map2
                              (fun b f -> (fresh_for lctx (binder_name_of_x b), wire lctx f.fi_ty))
                              binders_sx ai.ai_fields
                          in
                          (* NOTE fresh vars differ between env and binders_ir;
                             rebuild env from binders_ir *)
                          let env'' =
                            List.fold_left2
                              (fun e (v, ty) b ->
                                let bn = binder_name_of_x b in
                                (bn, LVar { ty; ir = IR.EVar (v, (sp_of b)); raw = None }) :: e)
                              env
                              (List.combine
                                 (List.map fst binders_ir)
                                 (List.map snd binders_ir))
                              binders_sx
                          in
                          ignore env';
                          let body_ir = lower_body lctx env'' body in
                          let body_ir =
                            guard_binders lctx binders_sx ai.ai_fields env'' body_ir sp
                          in
                          {
                            arm_tag = ai.ai_tag;
                            IR.binders = binders_ir;
                            IR.arm_body = body_ir;
                          }
                        end)
                    | _ ->
                        {
                          arm_tag = ai.ai_tag;
                          IR.binders = [];
                          IR.arm_body = reject_ir lctx sx;
                        }))
              vi.vi_arms
          in
          let m = IR.EMatchVariant (scrut_ir, ir_arms, sp) in
          let has_wild_binder =
            match wildcard with
            | Some arm -> (
                match list_of arm with
                | Some (pat :: _) -> (
                    match list_of pat with Some (_ :: [ _ ]) -> true | _ -> false)
                | _ -> false)
            | None -> false
          in
          if has_wild_binder then begin
            match m with
            | IR.EMatchVariant (_, arms, msp) ->
                IR.ELet
                  (scrut_v, wire lctx (TVariant_ref vi.vi_name), scrut_ir,
                   IR.EMatchVariant (IR.EVar (scrut_v, msp), arms, msp), msp)
            | _ -> m
          end else m)
  | _ -> reject_ir lctx sx

and guard_binders _lctx _binders_sx _fields _env body _sp =
  (* Ingress (validator datum/redeemer/params) and every (decode ...) site
     already guard decoded values; re-guarding here would only duplicate
     checks inside every match arm (HIGH-2). *)
  body

and lower_match_list lctx env sx args =
  match args with
  | scrut :: arms ->
      let sp = (sp_of sx) in
      let list_ir = lower_expr lctx env scrut in
      let elem_ty =
        match prune (ty_of_sx_id lctx scrut) with
        | TList e -> wire lctx e
        | _ -> IR.TOpaqueData
      in
      let head_v = fresh lctx "head" and tail_v = fresh lctx "tail" in
      let nil_body =
        match
          List.find_opt
            (fun arm ->
              match list_of arm with
              | Some (pat :: _) -> (
                  match list_of pat with Some (h :: _) -> name_of h = Some "nil" | _ -> false)
              | _ -> false)
            arms
        with
        | Some arm -> (
            match list_of arm with
            | Some (_ :: body) -> lower_body lctx env body
            | _ -> reject_ir lctx sx)
        | None -> reject_ir lctx sx
      in
      let cons_body =
        match
          List.find_opt
            (fun arm ->
              match list_of arm with
              | Some (pat :: _) -> (
                  match list_of pat with Some (h :: _) -> name_of h = Some "cons" | _ -> false)
              | _ -> false)
            arms
        with
        | Some arm -> (
            match list_of arm with
            | Some (pat :: body) -> (
                let (hd_b, tl_b) =
                  match list_of pat with
                  | Some (_ :: [ h; t ]) -> (h, t)
                  | _ -> (pat, pat)
                in
                let env' =
                  (binder_name_of_x tl_b,
                   LVar { ty = IR.TList elem_ty; ir = IR.EVar (tail_v, sp); raw = None })
                  :: (binder_name_of_x hd_b,
                      LVar { ty = elem_ty; ir = IR.EVar (head_v, sp); raw = None })
                  :: env
                in
                lower_body lctx env' body)
            | _ -> reject_ir lctx sx)
        | None -> reject_ir lctx sx
      in
      IR.EMatchList
        (
          {
            IR.ml_list = list_ir;
            IR.ml_nil = nil_body;
            IR.ml_head = head_v;
            IR.ml_tail = tail_v;
            IR.ml_cons = cons_body;
          },
          sp
        )
  | _ -> reject_ir lctx sx

and lower_decode lctx env sx args =
  match args with
  | [ _ty_sx; e ] ->
      let ty = prune (ty_of_sx_id lctx sx) in
      let t = wire lctx ty in
      let sp = (sp_of sx) in
      let v = fresh lctx "dec" in
      let decoded = IR.EUnop (IR.DecodeData t, lower_expr lctx env e, sp) in
      (* guard the decoded value then return it *)
      IR.ELet
        (v, t, decoded, guard_value lctx ty (IR.EVar (v, sp)) (IR.EVar (v, sp)) sp 0 [], sp)
  | _ -> reject_ir lctx sx



and ty_needs_guard lctx ty depth visited =
  if depth > 8 then false
  else
    match prune ty with
    | TLovelace | TBps | THash28_nom _ | THash32 -> true
    | TAssetName -> true
    | TRecord_ref n ->
        if List.mem n visited then false
        else
          (match List.assoc_opt n lctx.ck.Lamada_check.ck_records with
          | Some ri ->
              List.exists
                (fun f -> ty_needs_guard lctx f.fi_ty (depth + 1) (n :: visited))
                ri.ri_fields
          | None -> false)
    | TVariant_ref n ->
        if List.mem n visited then false
        else
          (match List.assoc_opt n lctx.ck.Lamada_check.ck_variants with
          | Some vi ->
              List.exists
                (fun a ->
                  List.exists
                    (fun f -> ty_needs_guard lctx f.fi_ty (depth + 1) (n :: visited))
                    a.ai_fields)
                vi.vi_arms
          | None -> false)
    | TTuple ts -> List.exists (fun t -> ty_needs_guard lctx t (depth + 1) visited) ts
    | TOption t -> ty_needs_guard lctx t (depth + 1) visited
    | TList t -> ty_needs_guard lctx t (depth + 1) visited
    | TMap (k, v) ->
        ty_needs_guard lctx k (depth + 1) visited
        || ty_needs_guard lctx v (depth + 1) visited
    | _ -> false

and guard_value lctx ty expr rest sp depth visited =
  if depth > 8 then rest
  else
    match prune ty with
    | TLovelace ->
        require_range lctx sp expr Z.zero Lamada_ast.lovelace_max rest
    | TBps ->
        require_range lctx sp expr Z.zero (Z.of_string "10000") rest
    | THash28_nom _ ->
        require_len_eq lctx sp expr 28 rest
    | THash32 -> require_len_eq lctx sp expr 32 rest
    | TAssetName -> require_len_le lctx sp expr 32 rest
    | TRecord_ref n ->
        if List.mem n visited then rest
        else
          (match List.assoc_opt n lctx.ck.Lamada_check.ck_records with
          | Some ri ->
              List.fold_left
                (fun acc (i, f) ->
                  guard_value lctx f.fi_ty (IR.EProject (expr, i, sp)) acc sp
                    (depth + 1) (n :: visited))
                rest (List.mapi (fun i f -> (i, f)) ri.ri_fields)
          | None -> rest)
    | TVariant_ref n ->
        if List.mem n visited then rest
        else
          (match List.assoc_opt n lctx.ck.Lamada_check.ck_variants with
          | Some vi ->
              if
                List.exists
                  (fun a ->
                    List.exists
                      (fun f -> ty_needs_guard lctx f.fi_ty (depth + 1) (n :: visited))
                      a.ai_fields)
                  vi.vi_arms
              then begin
                (* HIGH-2: TUnit-returning match sequenced ONCE before rest;
                   validator body is never duplicated per arm. *)
                let arms =
                  List.map
                    (fun a ->
                      let binders =
                        List.map
                          (fun f -> (fresh_for lctx f.fi_name, wire lctx f.fi_ty))
                          a.ai_fields
                      in
                      let body =
                        List.fold_left2
                          (fun acc (v, _ty) f ->
                            guard_value lctx f.fi_ty (IR.EVar (v, sp)) acc sp
                              (depth + 1) (n :: visited))
                          (IR.EUnit sp) binders a.ai_fields
                      in
                      { arm_tag = a.ai_tag; IR.binders; IR.arm_body = body })
                    vi.vi_arms
                in
                let u = fresh lctx "vguard" in
                IR.ELet (u, IR.TUnit, IR.EMatchVariant (expr, arms, sp), rest, sp)
              end else rest
          | None -> rest)
    | TOption t ->
        if ty_needs_guard lctx t (depth + 1) visited then begin
          let v = fresh lctx "optv" in
          let elem_wire = wire lctx t in
          let some_body =
            guard_value lctx t (IR.EVar (v, sp)) (IR.EUnit sp) sp (depth + 1) visited
          in
          let u = fresh lctx "oguard" in
          IR.ELet
            (u, IR.TUnit,
             IR.EMatchVariant
               (expr,
                [
                  { arm_tag = 0; IR.binders = [ (v, elem_wire) ]; IR.arm_body = some_body };
                  { arm_tag = 1; IR.binders = []; IR.arm_body = IR.EUnit sp };
                ], sp),
             rest, sp)
        end else rest
    | TList t ->
        if ty_needs_guard lctx t (depth + 1) visited then begin
          let ev = fresh lctx "lelem" in
          let av = fresh lctx "lacc" in
          let iv = fresh lctx "lidx" in
          let body =
            guard_value lctx t (IR.EVar (ev, sp)) (IR.EUnit sp) sp (depth + 1) visited
          in
          let u = fresh lctx "lguard" in
          IR.ELet
            (u, IR.TUnit,
             IR.EFold
               (
                 {
                   IR.fold_coll = IR.UserList expr;
                   fold_acc_ty = IR.TUnit;
                   fold_acc_init = IR.EUnit sp;
                   fold_acc = av;
                   fold_elem = ev;
                   fold_index = iv;
                   fold_pred = None;
                   fold_body = body;
                 }, sp),
             rest, sp)
        end else rest
    | TMap (k, v) ->
        if
          ty_needs_guard lctx k (depth + 1) visited
          || ty_needs_guard lctx v (depth + 1) visited
        then begin
          let kv = fresh lctx "mkey" in
          let vv = fresh lctx "mval" in
          let av = fresh lctx "macc" in
          let body_v =
            guard_value lctx v (IR.EVar (vv, sp)) (IR.EUnit sp) sp (depth + 1) visited
          in
          let body =
            guard_value lctx k (IR.EVar (kv, sp)) body_v sp (depth + 1) visited
          in
          let u = fresh lctx "mguard" in
          IR.ELet
            (u, IR.TUnit,
             IR.EMapFold
               (
                 {
                   IR.map_fold_map = expr;
                   map_fold_acc_ty = IR.TUnit;
                   map_fold_acc_init = IR.EUnit sp;
                   map_fold_acc = av;
                   map_fold_key = kv;
                   map_fold_value = vv;
                   map_fold_body = body;
                 }, sp),
             rest, sp)
        end else rest
    | TTuple ts ->
        List.fold_left
          (fun acc (i, t) ->
            guard_value lctx t (IR.EProject (expr, i, sp)) acc sp (depth + 1) visited)
          rest (List.mapi (fun i t -> (i, t)) ts)
    | _ -> rest

and require_range lctx sp expr lo hi rest =
  if not lctx.guards_on then rest
  else begin
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      (IR.And,
       IR.EBinop (IR.Lte, IR.EInt (lo, sp), expr, sp),
       IR.EBinop (IR.Lte, expr, IR.EInt (hi, sp), sp),
       sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)
  end

and require_len_eq lctx sp expr want rest =
  if not lctx.guards_on then rest
  else begin
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      (IR.Eq, IR.EUnop (IR.ByteLength, expr, sp),
       IR.EInt (Z.of_int want, sp), sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)
  end

and require_len_le lctx sp expr want rest =
  if not lctx.guards_on then rest
  else begin
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      (IR.Lte, IR.EUnop (IR.ByteLength, expr, sp),
       IR.EInt (Z.of_int want, sp), sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)
  end

and lower_call lctx env sx h args =
  match h.sx_node with
  | SList _ -> (
      match lambda_parts_x h with
      | Some (params_sx, body) ->
          let param_sxs =
            match list_of params_sx with Some ps -> ps | None -> []
          in
          beta_apply lctx env sx param_sxs body args
      | None ->
          IR.EReject (wire_of_sx lctx sx, "lamada: computed call", (sp_of sx)))
  | _ ->
      let n =
        match name_of h with Some n -> n | None -> reject_ir lctx sx |> fun _ -> ""
      in
      lower_call_named lctx env sx n h args

and beta_apply lctx env sx param_sxs body args =
  let sp = (sp_of sx) in
  let lets =
    List.map2
      (fun p a ->
        let pn = binder_name_of_x p in
        let v = fresh_for lctx pn in
        (pn, v, wire_of_sx lctx a, lower_expr lctx env a))
      param_sxs args
  in
  let env' =
    List.fold_left
      (fun e (pn, v, ty, _) ->
        (pn, LVar { ty; ir = IR.EVar (v, sp); raw = None }) :: e)
      env lets
  in
  let body_ir = lower_body lctx env' body in
  List.fold_right
    (fun (_pn, v, ty, ir) acc -> IR.ELet (v, ty, ir, acc, sp))
    lets body_ir

and lower_call_named lctx env sx n h args =
  let sp = (sp_of sx) in
  let defref = match h.sx_node with SDefRef _ -> true | _ -> false in
  let local_entry = if defref then None else lookup env n in
  match local_entry with
  | Some (LTopFn ir_name) ->
      IR.ECall (ir_name, List.map (lower_expr lctx env) args, sp)
  | Some (LFun lf) ->
      let lets =
        List.map2
          (fun (pn, _pty) a ->
            let v = fresh_for lctx pn in
            (pn, v, wire_of_sx lctx a, lower_expr lctx env a))
          lf.lf_params args
      in
      let env' =
        List.fold_left
          (fun e (pn, v, ty, _) ->
            (pn, LVar { ty; ir = IR.EVar (v, sp); raw = None }) :: e)
          lf.lf_env lets
      in
      let body_ir = lower_body lctx env' lf.lf_body in
      List.fold_right
        (fun (_pn, v, ty, ir) acc -> IR.ELet (v, ty, ir, acc, sp))
        lets body_ir
  | Some (LVar _) | Some (LTopVal _) ->
      IR.EReject (wire_of_sx lctx sx, "lamada: calling non-function " ^ n, sp)
  | None ->
      if defref && is_top_fn lctx n then
        IR.ECall (fn_ir_name n, List.map (lower_expr lctx env) args, sp)
      else if args = [] && List.mem n Lamada_prelude.ledger_atoms then
        lower_0ary lctx sx n
      else if List.mem n [ "foldl"; "fold-range"; "fold-mint"; "fold-outputs";
                      "find-unique"; "any?"; "every?" ] then
        lower_combinator lctx env sx n args
      else if List.mem n builtin_dispatch_names_lower then
        lower_builtin lctx env sx n args
      else if is_accessor_name lctx n then
        lower_accessor lctx env sx n args
      else if is_conversion_name n then
        lower_conversion lctx env sx n args
      else if is_top_fn lctx n then
        IR.ECall (fn_ir_name n, List.map (lower_expr lctx env) args, sp)
      else if is_builtin_name_lower n then
        lower_builtin lctx env sx n args
      else
        IR.EReject (wire_of_sx lctx sx, "lamada: unbound function " ^ n, sp)

and is_top_fn lctx n =
  List.exists
    (fun f -> f.Lamada_check.fn_name = n && not (is_value_def_fn f))
    lctx.ck.Lamada_check.ck_fns

and builtin_dispatch_names_lower =
  (* Mirrors [builtin_dispatch_names] in lamada_check.ml exactly (NEW-HIGH-1):
     dispatch order must agree between checker and lowering. *)
  [
    "signed-by?"; "paid-to"; "paid-to-script";
    "starts-after?"; "starts-at-or-after?"; "ends-before?";
    "ends-strictly-before?"; "ends-at-or-before?";
    "own-policy"; "own-script-hash"; "own-tx-out-ref";
    "+"; "-"; "*"; "quotient"; "remainder"; "modulo"; "floor-quotient";
    "="; "/="; "<"; "<="; ">"; ">="; "not";
    "bytes=?"; "bytes-length"; "append-bytes"; "slice-bytes";
    "blake2b-256"; "sha2-256"; "blake2b-224"; "sha3-256"; "keccak-256";
    "ripemd160"; "verify-ed25519";
    "bls-g1-add"; "bls-g1-equal"; "bls-g1-scalar-mul"; "bls-g1-hash-to-group";
    "bls-g1-neg"; "bls-g1-compress"; "bls-g1-uncompress";
    "bls-g2-add"; "bls-g2-equal"; "bls-g2-scalar-mul"; "bls-g2-hash-to-group";
    "bls-g2-neg"; "bls-g2-compress"; "bls-g2-uncompress";
    "bls-miller-loop"; "bls-mul-ml-result"; "bls-final-verify";
    "mint-qty"; "value-qty"; "value-lovelace";
    "mint-entry-policy"; "mint-entry-token"; "mint-entry-quantity";
    "tx-out-lovelace"; "tx-out-pays-pkh?"; "tx-out-pays-script?";
    "tx-out-payment-pkh"; "tx-out-script-hash"; "tx-out-has-inline-datum?";
    "tx-out-inline-datum"; "tx-out-datum-hash"; "tx-out-value";
    "length"; "first"; "list-ref"; "cons"; "nil?";
    "encode-utf8"; "decode-utf8"; "serialise-data";
    "data-kind"; "unconstr-tag"; "unconstr-fields";
    "unidata"; "unbdata"; "listdata"; "mapdata"; "idata"; "bdata";
  ]

and is_conversion_name n =
  List.mem n Lamada_prelude.conversions

and is_builtin_name_lower n = Lamada_prelude.is_builtin_name n

and is_accessor_name lctx n =
  let rec fields = function
    | [] -> false
    | ri :: tl ->
        List.exists (fun f -> ri.ri_name ^ "-" ^ f.fi_name = n) ri.ri_fields
        || fields tl
  and ctors_rec = function
    | [] -> false
    | ri :: tl -> n = "make-" ^ ri.ri_name || ctors_rec tl
  and ctors_var = function
    | [] -> false
    | vi :: tl ->
        List.exists
          (fun a -> n = vi.vi_name ^ "-" ^ a.ai_name || n = "make-" ^ a.ai_name)
          vi.vi_arms
        || ctors_var tl
  and tests = function
    | [] -> false
    | vi :: tl ->
        List.exists (fun a -> n = a.ai_name ^ "?") vi.vi_arms || tests tl
  in
  fields (List.map snd lctx.ck.Lamada_check.ck_records)
  || ctors_rec (List.map snd lctx.ck.Lamada_check.ck_records)
  || ctors_var (List.map snd lctx.ck.Lamada_check.ck_variants)
  || tests (List.map snd lctx.ck.Lamada_check.ck_variants)

and lower_accessor lctx env sx n args =
  let sp = (sp_of sx) in
  let records = List.map snd lctx.ck.Lamada_check.ck_records in
  let variants = List.map snd lctx.ck.Lamada_check.ck_variants in
  let field_hit =
    List.find_map
      (fun ri ->
        List.find_map
          (fun f ->
            if ri.ri_name ^ "-" ^ f.fi_name = n then
              Some (ri, (let rec findi i = function [] -> 0 | x :: _ when x.fi_name = f.fi_name -> i | _ :: tl -> findi (i+1) tl in findi 0 ri.ri_fields), f)
            else None)
          ri.ri_fields)
      records
  in
  match field_hit with
  | Some (_ri, idx, _f) -> (
      match args with
      | [ a ] -> IR.EProject (lower_expr lctx env a, idx, sp)
      | _ -> reject_ir lctx sx)
  | None ->
      let ctor_rec =
        List.find_opt (fun ri -> n = "make-" ^ ri.ri_name) records
      in
      (match ctor_rec with
      | Some ri ->
          IR.EMakeRecord
            (wire lctx (TRecord_ref ri.ri_name),
             List.map (lower_expr lctx env) args, sp)
      | None ->
          let ctor_var =
            List.find_map
              (fun vi ->
                List.find_map
                  (fun a ->
                    if n = vi.vi_name ^ "-" ^ a.ai_name || n = "make-" ^ a.ai_name
                    then Some (vi, a)
                    else None)
                  vi.vi_arms)
              variants
          in
          (match ctor_var with
          | Some (vi, ai) ->
              IR.EMakeVariant
                (wire lctx (TVariant_ref vi.vi_name), ai.ai_tag,
                 List.map (lower_expr lctx env) args, sp)
          | None ->
              let test_hit =
                List.find_map
                  (fun vi ->
                    List.find_map
                      (fun a -> if n = a.ai_name ^ "?" then Some (vi, a) else None)
                      vi.vi_arms)
                  variants
              in
              (match test_hit with
              | Some (vi, ai) -> (
                  match args with
                  | [ a ] ->
                      let arms =
                        List.map
                          (fun arm ->
                            {
                              arm_tag = arm.ai_tag;
                              IR.binders =
                                List.map
                                  (fun f -> (fresh_for lctx f.fi_name, wire lctx f.fi_ty))
                                  arm.ai_fields;
                              IR.arm_body =
                                IR.EBool (arm.ai_tag = ai.ai_tag, sp);
                            })
                          vi.vi_arms
                      in
                      IR.EMatchVariant (lower_expr lctx env a, arms, sp)
                  | _ -> reject_ir lctx sx)
              | None -> reject_ir lctx sx)))

and callback_parts sx =
  match lambda_parts_x sx with
  | Some (params_sx, body) ->
      let params =
        match list_of params_sx with Some ps -> ps | None -> []
      in
      Some (params, body)
  | None -> None

and lower_combinator lctx env sx n args =
  let sp = (sp_of sx) in
  let result_wire = wire_of_sx lctx sx in
  match n with
  | "foldl" -> (
      match args with
      | [ lam; init; coll ] ->
          let (params, body) =
            match callback_parts lam with Some x -> x | None -> ([], [])
          in
          let elem_name = if params = [] then "e" else binder_name_of_x (List.nth params 0) in
          let acc_name = if List.length params < 2 then "acc" else binder_name_of_x (List.nth params 1) in
          let (coll_tag, _coll_ir) = collection_of lctx env coll in
          let elem_v = fresh_for lctx elem_name in
          let acc_v = fresh lctx "acc" in
          let idx_v = fresh lctx "idx" in
          let elem_wire =
            match prune (ty_of_sx_id lctx coll) with
            | TList e -> wire lctx e
            | _ -> IR.TOpaqueData
          in
          let env' =
            (acc_name, LVar { ty = result_wire; ir = IR.EVar (acc_v, sp); raw = None })
            :: (elem_name, LVar { ty = elem_wire; ir = IR.EVar (elem_v, sp); raw = None })
            :: (match params with
                | [ _; _; idx_p ] ->
                    [(binder_name_of_x idx_p,
                      LVar { ty = IR.TInt; ir = IR.EVar (idx_v, sp); raw = None })]
                | _ -> [])
            @ env
          in
          let body_ir = lower_body lctx env' body in
          IR.EFold
            (
              {
                IR.fold_coll = coll_tag;
                IR.fold_acc_ty = result_wire;
                IR.fold_acc_init = lower_expr lctx env init;
                IR.fold_acc = acc_v;
                IR.fold_elem = elem_v;
                IR.fold_index = idx_v;
                IR.fold_pred = None;
                IR.fold_body = body_ir;
              },
              sp
            )
      | _ -> reject_ir lctx sx)
  | "fold-mint" -> (
      match args with
      | [ lam; init ] ->
          let (params, body) =
            match callback_parts lam with Some x -> x | None -> ([], [])
          in
          let elem_name = if params = [] then "m" else binder_name_of_x (List.nth params 0) in
          let acc_name = if List.length params < 2 then "acc" else binder_name_of_x (List.nth params 1) in
          let elem_v = fresh_for lctx elem_name in
          let acc_v = fresh lctx "acc" in
          let idx_v = fresh lctx "idx" in
          let mint_wire = wire lctx (TRecord_ref "mint-entry") in
          let dec_v = fresh lctx "mintdec" in
          let env' =
            (acc_name, LVar { ty = result_wire; ir = IR.EVar (acc_v, sp); raw = None })
            :: (elem_name,
                LVar
                  {
                    ty = mint_wire;
                    ir = IR.EVar (dec_v, sp);
                    raw = Some (IR.EVar (elem_v, sp));
                  })
            :: env
          in
          let body_ir0 = lower_body lctx env' body in
          let body_ir =
            IR.ELet (dec_v, mint_wire, IR.EUnop (IR.DecodeData mint_wire, IR.EVar (elem_v, sp), sp), body_ir0, sp)
          in
          IR.EFold
            (
              {
                IR.fold_coll = IR.TxMintFlattened;
                IR.fold_acc_ty = result_wire;
                IR.fold_acc_init = lower_expr lctx env init;
                IR.fold_acc = acc_v;
                IR.fold_elem = elem_v;
                IR.fold_index = idx_v;
                IR.fold_pred = None;
                IR.fold_body = body_ir;
              },
              sp
            )
      | _ -> reject_ir lctx sx)
  | "fold-outputs" -> (
      match args with
      | [ lam; init ] ->
          let (params, body) =
            match callback_parts lam with Some x -> x | None -> ([], [])
          in
          let elem_name = if params = [] then "o" else binder_name_of_x (List.nth params 0) in
          let acc_name = if List.length params < 2 then "acc" else binder_name_of_x (List.nth params 1) in
          let elem_v = fresh_for lctx elem_name in
          let acc_v = fresh lctx "acc" in
          let idx_v = fresh lctx "idx" in
          let env' =
            (acc_name, LVar { ty = result_wire; ir = IR.EVar (acc_v, sp); raw = None })
            :: (elem_name,
                LVar { ty = IR.TOpaqueData; ir = IR.EVar (elem_v, sp); raw = None })
            :: env
          in
          let body_ir = lower_body lctx env' body in
          IR.EFold
            (
              {
                IR.fold_coll = IR.TxOutputs;
                IR.fold_acc_ty = result_wire;
                IR.fold_acc_init = lower_expr lctx env init;
                IR.fold_acc = acc_v;
                IR.fold_elem = elem_v;
                IR.fold_index = idx_v;
                IR.fold_pred = None;
                IR.fold_body = body_ir;
              },
              sp
            )
      | _ -> reject_ir lctx sx)
  | "fold-range" -> (
      match args with
      | [ lam; init; lo; hi ] ->
          let (params, body) =
            match callback_parts lam with Some x -> x | None -> ([], [])
          in
          let i_name = if params = [] then "i" else binder_name_of_x (List.nth params 0) in
          let acc_name = if List.length params < 2 then "acc" else binder_name_of_x (List.nth params 1) in
          let i_v = fresh_for lctx i_name in
          let acc_v = fresh lctx "acc" in
          let env' =
            (acc_name, LVar { ty = result_wire; ir = IR.EVar (acc_v, sp); raw = None })
            :: (i_name, LVar { ty = IR.TInt; ir = IR.EVar (i_v, sp); raw = None })
            :: env
          in
          IR.EForRange
            (
              {
                IR.for_lo = lower_expr lctx env lo;
                IR.for_hi = lower_expr lctx env hi;
                IR.for_bound = IR.max_for_range_bound;
                IR.for_acc_ty = result_wire;
                IR.for_acc_init = lower_expr lctx env init;
                IR.for_acc = acc_v;
                IR.for_index = i_v;
                IR.for_stop = None;
                IR.for_body = lower_body lctx env' body;
              },
              sp
            )
      | _ -> reject_ir lctx sx)
  | "find-unique" -> (
      match args with
      | [ f1; f2 ] ->
          let (pred, coll) =
            match callback_parts f1 with
            | Some _ -> (f1, f2)
            | None -> (f2, f1)
          in
          let (params, body) =
            match callback_parts pred with Some x -> x | None -> ([], [])
          in
          let elem_name = if params = [] then "e" else binder_name_of_x (List.nth params 0) in
          let elem_v = fresh_for lctx elem_name in
          let idx_v = fresh lctx "idx" in
          let elem_wire =
            match prune (ty_of_sx_id lctx sx) with t -> wire lctx t
          in
          let (coll_tag, _coll_ir) = collection_of lctx env coll in
          let env' =
            (elem_name,
             LVar { ty = elem_wire; ir = IR.EVar (elem_v, sp); raw = None })
            :: env
          in
          IR.EFindUnique
            (
              {
                IR.find_coll = coll_tag;
                IR.find_elem = elem_v;
                IR.find_index = idx_v;
                IR.find_pred = lower_body lctx env' body;
                IR.find_ty = elem_wire;
                IR.find_body = IR.EVar (elem_v, sp);
              },
              sp
            )
      | _ -> reject_ir lctx sx)
  | "any?" | "every?" -> (
      match args with
      | [ pred; coll ] ->
          let (params, body) =
            match callback_parts pred with Some x -> x | None -> ([], [])
          in
          let elem_name = if params = [] then "e" else binder_name_of_x (List.nth params 0) in
          let elem_v = fresh_for lctx elem_name in
          let acc_v = fresh lctx "acc" in
          let idx_v = fresh lctx "idx" in
          let elem_wire =
            match prune (ty_of_sx_id lctx coll) with
            | TList e -> wire lctx e
            | _ -> IR.TOpaqueData
          in
          let env' =
            (elem_name, LVar { ty = elem_wire; ir = IR.EVar (elem_v, sp); raw = None })
            :: env
          in
          let pred_ir = lower_body lctx env' body in
          let fold_body =
            if n = "any?" then
              IR.EBinop (IR.Or, IR.EVar (acc_v, sp), pred_ir, sp)
            else IR.EBinop (IR.And, IR.EVar (acc_v, sp), pred_ir, sp)
          in
          let (coll_tag, _coll_ir) = collection_of lctx env coll in
          IR.EFold
            (
              {
                IR.fold_coll = coll_tag;
                IR.fold_acc_ty = IR.TBool;
                IR.fold_acc_init = IR.EBool (n = "every?", sp);
                IR.fold_acc = acc_v;
                IR.fold_elem = elem_v;
                IR.fold_index = idx_v;
                IR.fold_pred = None;
                IR.fold_body;
              },
              sp
            )
      | _ -> reject_ir lctx sx)
  | _ -> reject_ir lctx sx

and lower_conversion lctx env sx n args =
  let sp = (sp_of sx) in
  match args with
  | [ a ] ->
      let ir = lower_expr lctx env a in
      let v = fresh lctx "conv" in
      let src_wire = wire_of_sx lctx a in
      let dst_wire = wire_of_sx lctx sx in
      let guarded rest =
        match n with
        | "int->lovelace" ->
            require_range lctx sp (IR.EVar (v, sp)) Z.zero Lamada_ast.lovelace_max rest
        | "int->bps" | "int->basis-points" ->
            require_range lctx sp (IR.EVar (v, sp)) Z.zero (Z.of_string "10000") rest
        | "bytes->pkh" | "bytes->policy-id" | "bytes->policy"
        | "bytes->script-hash" ->
            require_len_eq lctx sp (IR.EVar (v, sp)) 28 rest
        | "bytes->hash32" -> require_len_eq lctx sp (IR.EVar (v, sp)) 32 rest
        | "bytes->asset-name" -> require_len_le lctx sp (IR.EVar (v, sp)) 32 rest
        | _ -> rest
      in
      let converted =
        match (src_wire, dst_wire) with
        | IR.TBytes, IR.THash28 ->
            IR.EUnop (IR.DecodeData IR.THash28, IR.EUnop (IR.BData, IR.EVar (v, sp), sp), sp)
        | IR.TBytes, IR.THash32 ->
            IR.EUnop (IR.DecodeData IR.THash32, IR.EUnop (IR.BData, IR.EVar (v, sp), sp), sp)
        | IR.TBytes, IR.TAssetName ->
            IR.EUnop (IR.DecodeData IR.TAssetName, IR.EUnop (IR.BData, IR.EVar (v, sp), sp), sp)
        | (IR.THash28 | IR.THash32 | IR.TAssetName), IR.TBytes ->
            IR.EUnop (IR.UnBData, IR.EUnop (IR.BData, IR.EVar (v, sp), sp), sp)
        | _ -> IR.EVar (v, sp)
      in
      IR.ELet (v, src_wire, ir, guarded converted, sp)
  | _ -> reject_ir lctx sx

and lower_builtin lctx env sx n args =
  let sp = (sp_of sx) in
  let binop op a b = IR.EBinop (op, a, b, sp) in
  match n with
  | "signed-by?" -> (
      match args with
      | [ a ] ->
          let wv = fresh lctx "signer" in
          let acc = fresh lctx "signacc" and el = fresh lctx "signel" and ix = fresh lctx "signix" in
          let who_ir = lower_expr lctx env a in
          let body =
            binop IR.Or (IR.EVar (acc, sp))
              (binop IR.Eq (IR.EVar (el, sp)) (IR.EVar (wv, sp)))
          in
          let fold =
            IR.EFold
              ({
                 IR.fold_coll = IR.TxSignatories;
                 fold_acc_ty = IR.TBool;
                 fold_acc_init = IR.EBool (false, sp);
                 fold_acc = acc;
                 fold_elem = el;
                 fold_index = ix;
                 fold_pred = None;
                 fold_body = body;
               }, sp)
          in
          IR.ELet (wv, wire_of_sx lctx a, who_ir, fold, sp)
      | _ -> reject_ir lctx sx)
  | "paid-to" | "paid-to-script" -> (
      match args with
      | [ a ] ->
          let wv = fresh lctx "paywho" in
          let acc = fresh lctx "payacc" and el = fresh lctx "payel" and ix = fresh lctx "payix" in
          let proj =
            if n = "paid-to" then IR.OutPaysPkh (IR.EVar (wv, sp))
            else IR.OutPaysScript (IR.EVar (wv, sp))
          in
          let body =
            binop IR.Add (IR.EVar (acc, sp))
              (IR.EIf
                 (IR.ETxOutProj (proj, IR.EVar (el, sp), sp),
                  IR.ETxOutProj (IR.OutLovelace, IR.EVar (el, sp), sp),
                  IR.EInt (Z.zero, sp), sp))
          in
          let fold =
            IR.EFold
              ({
                 IR.fold_coll = IR.TxOutputs;
                 fold_acc_ty = IR.TInt;
                 fold_acc_init = IR.EInt (Z.zero, sp);
                 fold_acc = acc;
                 fold_elem = el;
                 fold_index = ix;
                 fold_pred = None;
                 fold_body = body;
               }, sp)
          in
          IR.ELet (wv, wire_of_sx lctx a, lower_expr lctx env a, fold, sp)
      | _ -> reject_ir lctx sx)
  | "starts-after?" -> fence1 lctx env sx args IR.StartsAfter
  | "starts-at-or-after?" -> fence1 lctx env sx args IR.StartsAtOrAfter
  | "ends-before?" | "ends-strictly-before?" ->
      fence1 lctx env sx args IR.EndsBefore
  | "ends-at-or-before?" -> fence1 lctx env sx args IR.EndsAtOrBefore
  | "own-policy" -> lower_0ary lctx sx n
  | "own-script-hash" -> lower_0ary lctx sx n
  | "own-tx-out-ref" -> lower_0ary lctx sx n
  | "+" -> fold_binop lctx env sx args IR.Add
  | "-" -> fold_binop lctx env sx args IR.Sub
  | "*" -> fold_binop lctx env sx args IR.Mul
  | "quotient" -> bin2 lctx env sx args IR.Quot
  | "remainder" -> bin2 lctx env sx args IR.Rem
  | "modulo" -> bin2 lctx env sx args IR.Mod
  | "floor-quotient" -> (
      match args with
      | [ a; b ] ->
          let va = fresh lctx "fq_a" in
          let vb = fresh lctx "fq_b" in
          let vq = fresh lctx "fq_q" in
          let vr = fresh lctx "fq_r" in
          let q_e = IR.EBinop (IR.Quot, IR.EVar (va, sp), IR.EVar (vb, sp), sp) in
          let r_e = IR.EBinop (IR.Rem, IR.EVar (va, sp), IR.EVar (vb, sp), sp) in
          let adjust =
            IR.EBinop (IR.And,
              IR.EBinop (IR.Neq, IR.EVar (vr, sp), IR.EInt (Z.zero, sp), sp),
              IR.EBinop (IR.Neq,
                IR.EBinop (IR.Lt, IR.EVar (va, sp), IR.EInt (Z.zero, sp), sp),
                IR.EBinop (IR.Lt, IR.EVar (vb, sp), IR.EInt (Z.zero, sp), sp), sp), sp)
          in
          let result =
            IR.EIf (adjust,
              IR.EBinop (IR.Sub, IR.EVar (vq, sp), IR.EInt (Z.one, sp), sp),
              IR.EVar (vq, sp), sp)
          in
          IR.ELet (va, IR.TInt, lower_expr lctx env a,
            IR.ELet (vb, IR.TInt, lower_expr lctx env b,
              IR.ELet (vq, IR.TInt, q_e,
                IR.ELet (vr, IR.TInt, r_e, result, sp), sp), sp), sp)
      | _ -> reject_ir lctx sx)
  | "=" -> bin2 lctx env sx args IR.Eq
  | "/=" -> bin2 lctx env sx args IR.Neq
  | "<" -> bin2 lctx env sx args IR.Lt
  | "<=" -> bin2 lctx env sx args IR.Lte
  | ">" -> bin2 lctx env sx args IR.Gt
  | ">=" -> bin2 lctx env sx args IR.Gte
  | "bytes=?" -> bin2 lctx env sx args IR.Eq
  | "bytes-length" -> (
      match args with
      | [ a ] -> IR.EUnop (IR.ByteLength, lower_expr lctx env a, sp)
      | _ -> reject_ir lctx sx)
  | "append-bytes" -> bin2 lctx env sx args IR.AppendBytes
  | "slice-bytes" -> (
      match args with
      | [ b; s; l ] ->
          (* permute: SliceBytes (start, len, bs) *)
          IR.ETernop
            (IR.SliceBytes, lower_expr lctx env s, lower_expr lctx env l,
             lower_expr lctx env b, sp)
      | _ -> reject_ir lctx sx)
  | "blake2b-256" -> un1 lctx env sx args IR.Blake2b_256
  | "sha2-256" -> un1 lctx env sx args IR.Sha2_256
  | "blake2b-224" -> un1 lctx env sx args IR.Blake2b_224
  | "sha3-256" -> un1 lctx env sx args IR.Sha3_256
  | "keccak-256" -> un1 lctx env sx args IR.Keccak_256
  | "ripemd160" -> un1 lctx env sx args IR.Ripemd160
  | "verify-ed25519" -> (
      match args with
      | [ k; m; s_ ] ->
          IR.ETernop
            (IR.VerifyEd25519, lower_expr lctx env k, lower_expr lctx env m,
             lower_expr lctx env s_, sp)
      | _ -> reject_ir lctx sx)
  | "bls-g1-add" -> bin2 lctx env sx args IR.BlsG1Add
  | "bls-g1-equal" -> bin2 lctx env sx args IR.BlsG1Equal
  | "bls-g1-scalar-mul" -> (
      match args with
      | [ _a; _b ] -> bin2 lctx env sx args IR.BlsG1ScalarMul
      | _ -> reject_ir lctx sx)
  | "bls-g2-add" -> bin2 lctx env sx args IR.BlsG2Add
  | "bls-g2-equal" -> bin2 lctx env sx args IR.BlsG2Equal
  | "bls-g2-scalar-mul" -> bin2 lctx env sx args IR.BlsG2ScalarMul
  | "bls-g1-hash-to-group" -> bin2 lctx env sx args IR.BlsG1HashToGroup
  | "bls-g2-hash-to-group" -> bin2 lctx env sx args IR.BlsG2HashToGroup
  | "bls-g1-neg" -> un1 lctx env sx args IR.BlsG1Neg
  | "bls-g2-neg" -> un1 lctx env sx args IR.BlsG2Neg
  | "bls-g1-compress" -> un1 lctx env sx args IR.BlsG1Compress
  | "bls-g2-compress" -> un1 lctx env sx args IR.BlsG2Compress
  | "bls-g1-uncompress" -> un1 lctx env sx args IR.BlsG1Uncompress
  | "bls-g2-uncompress" -> un1 lctx env sx args IR.BlsG2Uncompress
  | "bls-miller-loop" -> bin2 lctx env sx args IR.BlsMillerLoop
  | "bls-mul-ml-result" -> bin2 lctx env sx args IR.BlsMulMlResult
  | "bls-final-verify" -> bin2 lctx env sx args IR.BlsFinalVerify
  | "mint-qty" -> (
      match args with
      | [ p; t ] ->
          IR.EMintQty (lower_expr lctx env p, lower_expr lctx env t, sp)
      | _ -> reject_ir lctx sx)
  | "value-qty" -> (
      match args with
      | [ v; p; t ] ->
          IR.EValueQty
            (lower_expr lctx env v, lower_expr lctx env p, lower_expr lctx env t, sp)
      | _ -> reject_ir lctx sx)
  | "value-lovelace" -> (
      match args with
      | [ v ] -> IR.EValueLovelace (lower_expr lctx env v, sp)
      | _ -> reject_ir lctx sx)
  | "mint-entry-policy" -> proj1 lctx env sx args 0
  | "mint-entry-token" -> proj1 lctx env sx args 1
  | "mint-entry-quantity" -> proj1 lctx env sx args 2
  | "tx-out-lovelace" -> txout1 lctx env sx args IR.OutLovelace
  | "tx-out-pays-pkh?" -> (
      match args with
      | [ o; w ] ->
          IR.ETxOutProj
            (IR.OutPaysPkh (lower_expr lctx env w), lower_expr lctx env o, sp)
      | _ -> reject_ir lctx sx)
  | "tx-out-pays-script?" -> (
      match args with
      | [ o; w ] ->
          IR.ETxOutProj
            (IR.OutPaysScript (lower_expr lctx env w), lower_expr lctx env o, sp)
      | _ -> reject_ir lctx sx)
  | "tx-out-payment-pkh" -> (
      let raw = txout1 lctx env sx args IR.OutPaymentPkh in
      match wire_of_sx lctx sx with
      | IR.THash28 ->
          IR.EUnop (IR.DecodeData IR.THash28, IR.EUnop (IR.BData, raw, sp), sp)
      | IR.THash32 ->
          IR.EUnop (IR.DecodeData IR.THash32, IR.EUnop (IR.BData, raw, sp), sp)
      | IR.TAssetName ->
          IR.EUnop (IR.DecodeData IR.TAssetName, IR.EUnop (IR.BData, raw, sp), sp)
      | _ -> raw)
  | "tx-out-script-hash" -> txout1 lctx env sx args IR.OutScriptHash
  | "tx-out-has-inline-datum?" -> txout1 lctx env sx args IR.OutHasInlineDatum
  | "tx-out-inline-datum" -> txout1 lctx env sx args IR.OutInlineDatum
  | "tx-out-datum-hash" -> txout1 lctx env sx args IR.OutDatumHash
  | "tx-out-value" -> txout1 lctx env sx args IR.OutValueData
  | "length" -> (
      match args with
      | [ a ] -> IR.EListLen (lower_expr lctx env a, sp)
      | _ -> reject_ir lctx sx)
  | "first" -> (
      match args with
      | [ a ] ->
          let xs = lower_expr lctx env a in
          let hv = fresh lctx "head" and tv = fresh lctx "tail" in
          let elem_wire = wire_of_sx lctx sx in
          IR.EMatchList
            ({
               IR.ml_list = xs;
               ml_nil = IR.EReject (elem_wire, "lamada: first of empty list", sp);
               ml_head = hv;
               ml_tail = tv;
               ml_cons = IR.EVar (hv, sp);
             }, sp)
      | _ -> reject_ir lctx sx)
  | "list-ref" -> (
      match args with
      | [ a; i ] ->
          let xs = lower_expr lctx env a in
          let idx = lower_expr lctx env i in
          let elem_wire = wire_of_sx lctx sx in
          (match elem_wire with
          | IR.TInt | _ ->
              let hv = fresh lctx "head" in
              (* EListAt returns option; match on it via variant *)
              let opt_wire =
                IR.TOption { some_tag = 0; none_tag = 1; elem = elem_wire }
              in
              IR.EMatchVariant
                (IR.EListAt (xs, idx, sp),
                 [
                   { arm_tag = 0;
                     IR.binders = [ (hv, elem_wire) ];
                     IR.arm_body = IR.EVar (hv, sp) };
                   { arm_tag = 1;
                     IR.binders = [];
                     IR.arm_body = IR.EReject (elem_wire, "lamada: list-ref out of range", sp) };
                 ], sp)
              |> fun e -> ignore opt_wire; e)
      | _ -> reject_ir lctx sx)
  | "cons" -> (
      match args with
      | [ hd; tl ] ->
          IR.EListCons (lower_expr lctx env hd, lower_expr lctx env tl, sp)
      | _ -> reject_ir lctx sx)
  | "nil?" -> (
      match args with
      | [ a ] ->
          let hv = fresh lctx "head" and _tv = fresh lctx "tail" in
          IR.EMatchList
            ({
               IR.ml_list = lower_expr lctx env a;
               ml_nil = IR.EBool (true, sp);
               ml_head = hv;
               ml_tail = _tv;
               ml_cons = IR.EBool (false, sp);
             }, sp)
      | _ -> reject_ir lctx sx)
  | "encode-utf8" -> un1 lctx env sx args IR.EncodeUtf8
  | "decode-utf8" -> un1 lctx env sx args IR.DecodeUtf8
  | "serialise-data" -> un1 lctx env sx args IR.SerialiseData
  | "data-kind" -> (
      match args with
      | [ a ] -> IR.EDataKind (lower_expr lctx env a, sp)
      | _ -> reject_ir lctx sx)
  | "unconstr-tag" -> un1 lctx env sx args IR.UnConstrTag
  | "unconstr-fields" -> un1 lctx env sx args IR.UnConstrFields
  | "unidata" -> un1 lctx env sx args IR.UnIData
  | "unbdata" -> un1 lctx env sx args IR.UnBData
  | "idata" -> un1 lctx env sx args IR.IData
  | "bdata" -> un1 lctx env sx args IR.BData
  | "listdata" -> un1 lctx env sx args IR.ListData
  | "mapdata" -> un1 lctx env sx args IR.MapData
  | _ when args = [] && List.mem n Lamada_prelude.ledger_atoms ->
      lower_0ary lctx sx n
  | _ -> reject_ir lctx sx

and fence1 lctx env sx args fence =
  match args with
  | [ a ] -> IR.EFence (fence, lower_expr lctx env a, (sp_of sx))
  | _ -> reject_ir lctx sx

and txout1 lctx env sx args proj =
  match args with
  | [ a ] -> IR.ETxOutProj (proj, lower_expr lctx env a, (sp_of sx))
  | _ -> reject_ir lctx sx

and proj1 lctx env sx args idx =
  match args with
  | [ a ] -> IR.EProject (lower_expr lctx env a, idx, (sp_of sx))
  | _ -> reject_ir lctx sx

and bin2 lctx env sx args op =
  match args with
  | [ a; b ] ->
      IR.EBinop (op, lower_expr lctx env a, lower_expr lctx env b, (sp_of sx))
  | _ -> reject_ir lctx sx

and fold_binop lctx env sx args op =
  match args with
  | [] -> reject_ir lctx sx
  | a :: tl ->
      List.fold_left
        (fun acc b ->
          IR.EBinop (op, acc, lower_expr lctx env b, (sp_of sx)))
        (lower_expr lctx env a) tl

and un1 lctx env sx args op =
  match args with
  | [ a ] -> IR.EUnop (op, lower_expr lctx env a, (sp_of sx))
  | _ -> reject_ir lctx sx

(* ---------- program assembly ---------- *)

let build_fns lctx =
  let base_env = param_env lctx in
  let decls =
    List.map
      (fun (f : Lamada_check.fn_info) ->
        let params_ir =
          List.map
            (fun (pn, pt) -> (fresh_for lctx pn, wire lctx pt))
            f.Lamada_check.fn_params
        in
        let env =
          List.fold_left2
            (fun e (pn, _) (v, ty) ->
              (pn, LVar { ty; ir = IR.EVar (v, f.Lamada_check.fn_span); raw = None }) :: e)
            base_env f.Lamada_check.fn_params params_ir
        in
        let env =
          List.fold_left
            (fun e (g : Lamada_check.fn_info) ->
              if g.Lamada_check.fn_name = f.Lamada_check.fn_name then e
              else if is_value_def_fn g then e
              else (g.Lamada_check.fn_name, LTopFn (fn_ir_name g.Lamada_check.fn_name)) :: e)
            env lctx.ck.Lamada_check.ck_fns
        in
        let env =
          List.fold_left2
            (fun e (pn, _) (v, ty) ->
              (pn, LVar { ty; ir = IR.EVar (v, f.Lamada_check.fn_span); raw = None }) :: e)
            env f.Lamada_check.fn_params params_ir
        in
        let env = List.fold_left (fun e (n,entry) -> if List.mem_assoc n e then e else (n,entry)::e) env !(lctx.top_vals) in
        let body_ir = lower_body lctx env f.Lamada_check.fn_body in
        {
          IR.fn_name = fn_ir_name f.Lamada_check.fn_name;
          IR.fn_params = params_ir;
          IR.fn_return = wire lctx f.Lamada_check.fn_ret;
          IR.fn_body = body_ir;
          IR.fn_span = f.Lamada_check.fn_span;
        })
      (List.filter (fun f -> not (is_value_def_fn f)) lctx.ck.Lamada_check.ck_fns)
  in
  decls

let rec program_of_checked ?(guards_on = true) ck =
  let lctx = { ck; counter = ref 0; fns = ref []; top_vals = ref []; guards_on } in
  let v = ck.Lamada_check.ck_validator in
  let sp0 = ck.Lamada_check.ck_span in
  populate_top_vals lctx;
  let fns = build_fns lctx in
  let base_env = param_env lctx in
  let env_with_top =
    List.fold_left
      (fun e (pn, entry) -> if List.mem_assoc pn e then e else (pn, entry) :: e)
      (List.fold_left
         (fun e (g : Lamada_check.fn_info) ->
           if is_value_def_fn g then e
           else (g.Lamada_check.fn_name, LTopFn (fn_ir_name g.Lamada_check.fn_name)) :: e)
         base_env ck.Lamada_check.ck_fns)
      !(lctx.top_vals)
  in
  (* Build core with explicit datum/redeemer lets so ingress guards use
     atoms. *)
  let (datum_let, redeemer_let) =
    let d_let =
      match v.Lamada_check.v_datum_binder with
      | None -> None
      | Some dn ->
          let wire = wire lctx v.Lamada_check.v_datum_ty in
          Some (dn, fresh_for lctx dn, wire, IR.EDatum (wire, sp0))
    in
    let r_wire = wire lctx v.Lamada_check.v_redeemer_ty in
    let r_let =
      (v.Lamada_check.v_redeemer_binder,
       fresh_for lctx v.Lamada_check.v_redeemer_binder,
       r_wire, IR.ERedeemer (r_wire, sp0))
    in
    (d_let, r_let)
  in
  let env =
    let e1 =
      let (dn, dv, ty, _) = redeemer_let in
      (dn, LVar { ty; ir = IR.EVar (dv, sp0); raw = None }) :: env_with_top
    in
    match datum_let with
    | None -> e1
    | Some (dn, dv, ty, _) ->
        (dn, LVar { ty; ir = IR.EVar (dv, sp0); raw = None }) :: e1
  in
  let core0 = lower_body lctx env v.Lamada_check.v_body in
  let res_v = fresh lctx "vok" in
  let body_sp =
    match v.Lamada_check.v_body with
    | b :: _ -> (sp_of b)
    | [] -> sp0
  in
  let core_require =
    IR.ELet (res_v, IR.TBool, core0, IR.ERequire (IR.EVar (res_v, body_sp), body_sp), body_sp)
  in
  (* Recompute ingress correctly (datum/redeemer guards on atoms, all
     declared fields incl. unread). *)
  let core_full =
    let g1 =
      guard_value lctx v.Lamada_check.v_redeemer_ty
        (IR.EVar (snd3 redeemer_let, sp0)) core_require sp0 0 []
    in
    let g2 =
      match datum_let with
      | None -> g1
      | Some (_, dv, _ty, _) ->
          guard_value lctx v.Lamada_check.v_datum_ty (IR.EVar (dv, sp0)) g1 sp0 0 []
    in
    List.fold_left
      (fun acc (pn, pt, _ps) ->
        guard_value lctx pt (IR.EVar (pn, sp0)) acc sp0 0 [])
      g2 ck.Lamada_check.ck_params
  in
  let core =
    let c =
      match datum_let with
      | None -> core_full
      | Some (_, dv, ty, ir) -> IR.ELet (dv, ty, ir, core_full, sp0)
    in
    let (rn, rv, rty, rir) = redeemer_let in
    ignore rn;
    IR.ELet (rv, rty, rir, c, sp0)
  in
  let prog =
    {
      IR.prog_name = ck.Lamada_check.ck_name; language_id = Some "lamada";
      IR.purpose = Some v.Lamada_check.v_purpose;
      IR.script_params =
        List.map (fun (n, t, _) -> (n, wire lctx t)) ck.Lamada_check.ck_params;
      IR.check_policy = (if guards_on then IR.Strict_lengths else IR.Lenient_lengths);
      IR.source_path = sp0.filename;
      IR.fns;
      IR.body = core;
    }
  in
  match IR.validate prog with
  | Ok () -> Ok prog
  | Error ds -> Error ds

and snd3 (_, b, _, _) = b

let shape_of_wire = function
  | IR.THash28 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 28), "is declared pkh (28 bytes)")
  | IR.THash32 ->
      (Cabol_backend.Apply_params.Bytes_data (Some 32), "is declared hash32 (32 bytes)")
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
  let pipeline () =
    let prog_sx = Lamada_parse.parse_source ~path source in
    let expanded = Lamada_expand.expand_decls prog_sx.Lamada_ast.prog_decls in
    let ck =
      Lamada_check.check_program prog_sx.Lamada_ast.prog_name expanded
        prog_sx.Lamada_ast.prog_span
    in
    (ck, prog_sx)
  in
  try
    let (ck, _prog_sx) = pipeline () in
    let guards_on =
      Option.fold ~none:true
        ~some:(fun cp -> cp.Cabol_common.Check_policy.fault_guards)
        cabol_checks
    in
    match program_of_checked ~guards_on ck with
    | Error ds -> Error ds
    | Ok prog ->
        let params =
          match params_sidecar with
          | None -> Ok None
          | Some sc ->
              (match bind_sidecar prog ~sidecar:sc with
              | Ok p -> Ok (Some p)
              | Error ds -> Error ds)
        in
        (match params with
        | Error ds -> Error ds
        | Ok params ->
            let config =
              {
                (Cabol_backend.Backend_config.default ()) with
                Cabol_backend.Backend_config.language_id = "lamada";
                Cabol_backend.Backend_config.emit_source_map = true;
              }
            in
            let cabol_checks =
              Option.map
                (fun cp ->
                  Cabol_common.Check_policy.with_d2_for_level
                    (Option.value requested_optimization
                       ~default:(Cabol_backend.Backend_config.default ())
                             .Cabol_backend.Backend_config.optimization)
                    cp)
                cabol_checks
            in
            Cabol_backend.Cardano_ir_lower.compile ?requested_optimization
              ?params ?debug_labels ?cabol_checks config prog)
  with Refuse (_, _, _, _, _) as e ->
    (* Converted by facade; lower compile_source callers in tests use
       Lamada facade which catches Refuse. Re-raise as diagnostic. *)
    (match e with
    | Refuse (code, sp, msg, help, related) ->
        Error
          [
            D.error ~code ~message:msg ~primary:sp ?help ~related
              ~origin:D.Typing ~language_id:"lamada" ();
          ]
    | _ -> raise e)
