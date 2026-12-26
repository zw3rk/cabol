(** SPADA -> Cardano_ir lowering. See [spada_lower.mli]. *)
open Spada_ast
open Spada_prelude
module Ck = Spada_check
module Vc = Spada_vc
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context

let lower_name = Spada_ast.lower

type mode = Vc.mode

type entry = { e_ir : IR.expr; e_ty : IR.ty; e_sty : string }
type env = (string * entry) list

type lctx = {
  ck : Ck.t;
  report : Vc.report;
  mode : Vc.mode;
  counter : int ref;
  const_cache : (string, entry) Hashtbl.t;
  emitted_exprs : expr list ref;
  diags : D.t list ref;
  built_fns : (string, IR.fn_decl) Hashtbl.t;
  building : (string, bool) Hashtbl.t;
  entry_sub : string;
  reads : string list ref;
  cur_sub : string ref;
  guards_on : bool;
  datum_var : string option ref;
  redeemer_var : string option ref;
}

let note_reads ctx names =
  List.iter (fun n -> if not (List.mem n !(ctx.reads)) then ctx.reads := n :: !(ctx.reads)) names

let diag ctx code msg sp =
  ctx.diags :=
    D.error ~code ~message:msg ~primary:sp ~origin:D.Typing ~language_id:"spada" ()
    :: !(ctx.diags)

let fresh ctx prefix =
  incr ctx.counter;
  "sp_" ^ prefix ^ "_" ^ string_of_int !(ctx.counter)

let sp_of (e : expr) : IR.span = e.e_span

let findi_opt f xs =
  let rec go i = function
    | [] -> None
    | x :: rest -> if f i x then Some i else go (i + 1) rest
  in
  go 0 xs

let rec wire_ty_of ck sty =
  if String.length sty >= 8 && String.sub sty 0 8 = "list_of_" then
    IR.TList (wire_ty_of ck (String.sub sty 8 (String.length sty - 8)))
  else
    match Ck.find_type ck sty with
    | Some i -> i.ti_wire
    | None -> IR.TOpaqueData

let purpose_of_sub si =
  match Ck.aspect_expr si.Ck.si_aspects "validator_entry" with
  | Some (A_named entries) ->
      (match List.find_opt (fun (k, _, _) -> lower_name k = "purpose") entries with
       | Some (_, A_expr { e_node = E_name n; _ }, _) ->
           (match lower_name n with
            | "spending" -> Some SC.Spending
            | "minting" -> Some SC.Minting
            | "rewarding" -> Some SC.Rewarding
            | "certifying" -> Some SC.Certifying
            | "voting" -> Some SC.Voting
            | "proposing" -> Some SC.Proposing
            | _ -> None)
       | _ -> None)
  | _ -> None

let is_entry_sub si = Option.is_some (purpose_of_sub si)

let rec default_expr ctx sty sp =
  let w = wire_ty_of ctx.ck sty in
  default_of_wire ctx w sp

and default_of_wire ctx w sp : IR.expr =
  match w with
  | IR.TInt | IR.TPosixTime -> IR.EInt (Z.zero, sp)
  | IR.TBool -> IR.EBool (false, sp)
  | IR.TBytes -> IR.EBytes (Bytes.empty, sp)
  | IR.THash28 -> IR.EBytes (Bytes.make 28 '\000', sp)
  | IR.THash32 -> IR.EBytes (Bytes.make 32 '\000', sp)
  | IR.TAssetName -> IR.EBytes (Bytes.empty, sp)
  | IR.TList elem -> IR.EListNil (elem, sp)
  | IR.TOption { some_tag = _; none_tag; elem = _ } ->
      IR.EMakeVariant (w, none_tag, [], sp)
  | IR.TRecord r ->
      IR.EMakeRecord (w, List.map (fun (_, ft) -> default_of_wire ctx ft sp) r.fields, sp)
  | IR.TVariant { arms; _ } ->
      (match arms with
       | a :: _ ->
           IR.EMakeVariant (w, a.arm_tag,
             List.map (fun (_, ft) -> default_of_wire ctx ft sp) a.arm_fields, sp)
       | [] -> IR.EReject (w, "spada: empty variant default", sp))
  | IR.TTuple _ -> IR.EReject (w, "spada: tuple default unavailable", sp)
  | IR.TUnit -> IR.EUnit sp
  | IR.TOpaqueData -> IR.EBytes (Bytes.empty, sp)
  | IR.TMap _ -> IR.EReject (w, "spada: map default unavailable", sp)
  | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      IR.EReject (w, "spada: BLS default unavailable", sp)

let env_find env ln = List.assoc_opt ln env
let env_add env ln en = (ln, en) :: List.remove_assoc ln env

let valid_hex_string s =
  let clean = String.concat "" (String.split_on_char '_' s) in
  let ishex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
  in
  String.length clean mod 2 = 0 && String.for_all ishex clean

let hex_decode s =
  let clean = String.map (fun c -> if c = '_' then ' ' else c) s in
  let clean = String.concat "" (String.split_on_char ' ' clean) in
  let hexval c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else 0
  in
  let n = String.length clean / 2 in
  Bytes.init n (fun i ->
    Char.chr (hexval clean.[i * 2] * 16 + hexval clean.[i * 2 + 1]))

let hex_decode_checked ctx s sp =
  if valid_hex_string s then hex_decode s
  else begin
    diag ctx "SPADA-E-HEX"
      (Printf.sprintf "invalid Hex literal %S: needs an even number of hexadecimal digits" s) sp;
    Bytes.empty
  end

(* Frontend guard emission (ingress/range/predicate/pre/post/cc/loop
   invariants) additionally requires the [fault_guards] check class:
   [--unchecked] (all classes off) strips them, exactly like the
   backend preamble classes.  Proof-mode erasure still applies on
   top via [Vc.emit_check]. *)
let emit_check ctx key =
  ctx.guards_on && Vc.emit_check ctx.mode ctx.report key

let emit_if ctx key (cond : IR.expr) (rest : IR.expr) (sp_expr : expr) : IR.expr =
  if emit_check ctx key then begin
    ctx.emitted_exprs := sp_expr :: !(ctx.emitted_exprs);
    let u = fresh ctx "chk" in
    IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp_expr.e_span), rest, sp_expr.e_span)
  end else rest

let range_cond_ir ctx sty (v : IR.expr) sp : IR.expr option =
  match Ck.find_type ctx.ck sty with
  | None -> None
  | Some i ->
      let parts = ref [] in
      (match i.ti_lo with
       | Some lo -> parts := IR.EBinop (IR.Gte, v, IR.EInt (lo, sp), sp) :: !parts
       | None -> ());
      (match i.ti_hi with
       | Some hi -> parts := IR.EBinop (IR.Lte, v, IR.EInt (hi, sp), sp) :: !parts
       | None -> ());
      (match !parts with
       | [] -> None
       | p :: rest ->
           Some (List.fold_left (fun acc x -> IR.EBinop (IR.And, acc, x, sp)) p rest))

let wrap_div0 ctx (divisor_ir : IR.expr) (divisor_expr : expr) (bin_span : span)
    (rest : IR.expr) : IR.expr =
  let cond = IR.EBinop (IR.Neq, divisor_ir, IR.EInt (Z.zero, bin_span), bin_span) in
  emit_if ctx (Vc.div0_key bin_span divisor_expr) cond rest divisor_expr

let ent ir ty sty : entry = { e_ir = ir; e_ty = ty; e_sty = sty }

let type_info ctx sty = Ck.find_type ctx.ck sty

let enum_literal_entry ctx ln sp =
  let found = ref None in
  Hashtbl.iter (fun tl (i : Spada_prelude.type_info) ->
    List.iter (fun (ll, _, tag) ->
      if ll = ln then found := Some (tl, tag)) i.ti_enum_lits) ctx.ck.Ck.ck_types;
  match !found with
  | None -> None
  | Some (tl, tag) ->
      let w = wire_ty_of ctx.ck tl in
      Some (ent (IR.EMakeVariant (w, tag, [], sp)) w tl)

let atom_list_expr ln sp =
  match ln with
  | "tx_inputs" -> Some (IR.ETxInputs sp, IR.TList IR.TOpaqueData, "tx_in")
  | "tx_ref_inputs" -> Some (IR.ETxRefInputs sp, IR.TList IR.TOpaqueData, "tx_in")
  | "tx_outputs" -> Some (IR.ETxOutputs sp, IR.TList IR.TOpaqueData, "tx_out")
  | "tx_signatories" -> Some (IR.ETxSignatories sp, IR.TList IR.TBytes, "pub_key_hash")
  | "tx_mint" -> Some (IR.ETxMintData sp, IR.value_ty, "mint_entry")
  | "tx_withdrawals" -> Some (IR.ETxWithdrawals sp, IR.TMap { key = IR.TOpaqueData; value = IR.TInt }, "opaque_data")
  | "tx_certs" -> Some (IR.ETxCerts sp, IR.TList IR.TOpaqueData, "opaque_data")
  | "tx_votes" -> Some (IR.ETxVotes sp, IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData }, "opaque_data")
  | "tx_proposals" -> Some (IR.ETxProposals sp, IR.TList IR.TOpaqueData, "opaque_data")
  | "tx_redeemers" -> Some (IR.ETxRedeemers sp, IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData }, "opaque_data")
  | "tx_datums" -> Some (IR.ETxDatums sp, IR.TMap { key = IR.THash32; value = IR.TOpaqueData }, "opaque_data")
  | _ -> None

let atom_scalar_entry ctx ln sp =
  match ln with
  | "tx_fee" -> note_reads ctx [ "tx_fee" ]; Some (ent (IR.ETxFee sp) IR.TInt "lovelace")
  | "tx_validity_range" ->
      note_reads ctx [ "tx_validity_range" ];
      let w = wire_ty_of ctx.ck "validity_range" in
      Some (ent (IR.EUnop (IR.DecodeData w, IR.EValidTime sp, sp)) w "validity_range")
  | "tx_id" -> note_reads ctx [ "tx_id" ]; Some (ent (IR.ETxId sp) IR.THash32 "tx_id")
  | "own_input" -> Some (ent (IR.EScriptSubject sp) IR.TOpaqueData "opaque_data")
  | "own_policy" ->
      Some (ent (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp)) IR.THash28 "policy_id")
  | "own_script_hash" ->
      note_reads ctx [ "own_script_hash" ];
      Some (ent (IR.EOwnScriptHash sp) IR.THash28 "script_hash")
  | "script_subject" -> Some (ent (IR.EScriptSubject sp) IR.TOpaqueData "opaque_data")
  | _ -> None

let collection_of_atom ln =
  match ln with
  | "tx_inputs" -> Some IR.TxInputs
  | "tx_ref_inputs" -> Some IR.TxRefInputs
  | "tx_outputs" -> Some IR.TxOutputs
  | "tx_signatories" -> Some IR.TxSignatories
  | "tx_mint" -> Some IR.TxMintFlattened
  | "tx_withdrawals" -> Some IR.TxWithdrawals
  | "tx_certs" -> Some IR.TxCerts
  | "tx_votes" -> Some IR.TxVotes
  | "tx_proposals" -> Some IR.TxProposals
  | "tx_redeemers" -> Some IR.TxRedeemers
  | "tx_datums" -> Some IR.TxDatums
  | _ -> None

let lower_expr_holder : (lctx -> env -> expr -> entry) ref =
  ref (fun _ _ _ -> failwith "spada_lower: lower_expr not initialised")

let const_entry ctx ln _sp =
  match Hashtbl.find_opt ctx.const_cache ln with
  | Some en -> Some en
  | None ->
      let decls = ctx.ck.Ck.ck_pkg.pkg_spec @ ctx.ck.Ck.ck_pkg.pkg_body_decls in
      let found = ref None in
      List.iter (fun d ->
        match d with
        | Const_decl { c_names; c_ty; c_init; _ } ->
            if List.exists (fun n -> lower_name n = ln) c_names then found := Some (c_ty, c_init)
        | _ -> ()) decls;
      (match !found with
       | None -> None
       | Some (cty, init) ->
           let en0 = !lower_expr_holder ctx [] init in
           let sty =
             match cty with
             | Some tn -> lower_name tn.tn_name
             | None -> en0.e_sty
           in
           let en = ent en0.e_ir en0.e_ty sty in
           Hashtbl.replace ctx.const_cache ln en;
           Some en)

let old_path_of_expr e =
  let rec go = function
    | { e_node = E_name n; _ } -> Some (lower_name n)
    | { e_node = E_field (b, f, _); _ } ->
        (match go b with Some p -> Some (p ^ "." ^ lower_name f) | None -> None)
    | _ -> None
  in
  go e

let lower_binary_holder : (lctx -> env -> string -> expr -> expr -> expr -> entry) ref =
  ref (fun _ _ _ _ _ _ -> failwith "spada_lower: lower_binary not initialised")
let lower_quant_holder : (lctx -> env -> quantifier -> expr -> entry) ref =
  ref (fun _ _ _ _ -> failwith "spada_lower: lower_quant not initialised")
let lower_attr_holder : (lctx -> env -> expr -> string -> span -> expr -> entry) ref =
  ref (fun _ _ _ _ _ _ -> failwith "spada_lower: lower_attr not initialised")
let lower_apply_holder : (lctx -> env -> expr -> arg list -> expr -> entry) ref =
  ref (fun _ _ _ _ _ -> failwith "spada_lower: lower_apply not initialised")
let lower_qagg_holder : (lctx -> env -> type_name -> arg list -> expr -> entry) ref =
  ref (fun _ _ _ _ _ -> failwith "spada_lower: lower_qualified_agg not initialised")

(* Type-aware enum literal resolution (R2 P1-7): when the expected
   type is an enumeration containing the literal, build the literal
   with that type's tag/wire instead of an arbitrary candidate. *)
let lower_expr_expected ctx env expected e =
  match e.e_node with
  | E_name n ->
      let ln = lower_name n in
      (match type_info ctx expected with
       | Some i when i.ti_kind = Enum ->
           (match List.find_opt (fun (ll, _, _) -> ll = ln) i.ti_enum_lits with
            | Some (_, _, tag) ->
                (match env_find env ln with
                 | Some en -> en
                 | None ->
                     let w = wire_ty_of ctx.ck expected in
                     (match w with
                      | IR.TVariant _ ->
                          ent (IR.EMakeVariant (w, tag, [], e.e_span)) w expected
                      | _ -> !lower_expr_holder ctx env e))
            | None -> !lower_expr_holder ctx env e)
       | _ -> !lower_expr_holder ctx env e)
  | _ -> !lower_expr_holder ctx env e



let rec lower_expr ctx env e : entry =
  let sp = sp_of e in
  match e.e_node with
  | E_int z -> ent (IR.EInt (z, sp)) IR.TInt "integer"
  | E_str s -> ent (IR.EBytes (Bytes.of_string s, sp)) IR.TBytes "byte_array"
  | E_hex s -> ent (IR.EBytes (hex_decode_checked ctx s sp, sp)) IR.TBytes "byte_array"
  | E_name n ->
      let ln = lower_name n in
      if ln = "true" then ent (IR.EBool (true, sp)) IR.TBool "boolean"
      else if ln = "false" then ent (IR.EBool (false, sp)) IR.TBool "boolean"
      else
        (match env_find env ln with
         | Some en -> en
         | None ->
             (match const_entry ctx ln sp with
              | Some en -> en
              | None ->
                  (match enum_literal_entry ctx ln sp with
                   | Some en -> en
                   | None ->
                       (match atom_list_expr ln sp with
                        | Some (ir, ty, elem) ->
                            note_reads ctx [ ln ];
                            ent ir ty ("list_of_" ^ elem)
                        | None ->
                            (match atom_scalar_entry ctx ln sp with
                             | Some en -> en
                             | None ->
                                 diag ctx "SPADA-E-NAME"
                                   (Printf.sprintf "unknown name %s in lowering" n) sp;
                                 ent (IR.EReject (IR.TOpaqueData, "spada: unknown name", sp))
                                   IR.TOpaqueData "unknown")))))
  | E_field (base, fname, _fsp) -> lower_field ctx env base fname e
  | E_unary (op, x) ->
      let xe = lower_expr ctx env x in
      (match op with
       | "not" -> ent (IR.EUnop (IR.Not, xe.e_ir, sp)) IR.TBool "boolean"
       | "-" -> ent (IR.EUnop (IR.Neg, xe.e_ir, sp)) xe.e_ty xe.e_sty
       | "+" -> xe
       | "abs" ->
           let v = fresh ctx "abs" in
           let body =
             IR.EIf (IR.EBinop (IR.Lt, IR.EVar (v, sp), IR.EInt (Z.zero, sp), sp),
               IR.EUnop (IR.Neg, IR.EVar (v, sp), sp), IR.EVar (v, sp), sp)
           in
           ent (IR.ELet (v, xe.e_ty, xe.e_ir, body, sp)) xe.e_ty xe.e_sty
       | _ -> diag ctx "SPADA-E-TYPE" ("unsupported unary " ^ op) sp; xe)
  | E_binary (op, l, r) -> !lower_binary_holder ctx env op l r e
  | E_if_expr (bs, els) ->
      let else_en = lower_expr ctx env els in
      let rec chain = function
        | [] -> else_en.e_ir
        | (c, v) :: rest ->
            let ce = lower_expr ctx env c in
            let ve = lower_expr ctx env v in
            IR.EIf (ce.e_ir, ve.e_ir, rest_ir rest, sp)
      and rest_ir = function
        | [] -> else_en.e_ir
        | (c, v) :: rest ->
            let ce = lower_expr ctx env c in
            let ve = lower_expr ctx env v in
            IR.EIf (ce.e_ir, ve.e_ir, rest_ir rest, sp)
      in
      ignore chain;
      let first_ty =
        match bs with (_, v) :: _ -> (lower_expr ctx env v).e_ty | [] -> else_en.e_ty
      in
      let rec go = function
        | [] -> else_en.e_ir
        | (c, v) :: rest ->
            let ce = lower_expr ctx env c in
            let ve = lower_expr ctx env v in
            IR.EIf (ce.e_ir, ve.e_ir, go rest, sp)
      in
      ent (go bs) first_ty else_en.e_sty
  | E_membership { m_expr; m_neg; m_choices } ->
      let me = lower_expr ctx env m_expr in
      let v = fresh ctx "mem" in
      let ve = ent (IR.EVar (v, sp)) me.e_ty me.e_sty in
      let env' = env_add env "__mem" ve in
      ignore env';
      let conds =
        List.map (fun ch ->
          match ch with
          | M_expr c ->
              let ce = lower_expr ctx env c in
              IR.EBinop (IR.Eq, me.e_ir, ce.e_ir, sp)
          | M_range (lo, hi) ->
              let loe = lower_expr ctx env lo and hie = lower_expr ctx env hi in
              IR.EBinop (IR.And,
                IR.EBinop (IR.Lte, loe.e_ir, me.e_ir, sp),
                IR.EBinop (IR.Lte, me.e_ir, hie.e_ir, sp), sp)) m_choices
      in
      let disj =
        match conds with
        | [] -> IR.EBool (false, sp)
        | c :: rest -> List.fold_left (fun a x -> IR.EBinop (IR.Or, a, x, sp)) c rest
      in
      let fin = if m_neg then IR.EUnop (IR.Not, disj, sp) else disj in
      ent fin IR.TBool "boolean"
  | E_case_expr { ce_scrut; ce_arms } ->
      let se = lower_expr ctx env ce_scrut in
      let first_ty =
        match ce_arms with (_, v, _) :: _ -> (lower_expr ctx env v).e_ty | [] -> IR.TOpaqueData
      in
      let sty =
        match ce_arms with (_, v, _) :: _ -> (lower_expr ctx env v).e_sty | [] -> "unknown"
      in
      let rec go = function
        | [] -> IR.EReject (first_ty, "spada: case expression has no matching arm", sp)
        | (chs, v, _) :: rest ->
            let ve = lower_expr ctx env v in
            let cond = choice_cond_ir ctx env se.e_ir se.e_ty chs sp in
            IR.EIf (cond, ve.e_ir, go rest, sp)
      in
      ent (go ce_arms) first_ty sty
  | E_quant q -> !lower_quant_holder ctx env q e
  | E_attr { at_base; at_attr; at_span } -> !lower_attr_holder ctx env at_base at_attr at_span e
  | E_apply (prefix, args) -> !lower_apply_holder ctx env prefix args e
  | E_qualified_agg { q_ty; q_args } -> !lower_qagg_holder ctx env q_ty q_args e
  | E_aggregate args ->
      (match args with
       | [] -> ent (IR.EListNil (IR.TOpaqueData, sp)) (IR.TList IR.TOpaqueData) "unknown"
       | _ ->
           let elem_entries = List.map (fun a -> lower_expr ctx env a.arg_expr) args in
           let elem_ty = (List.hd elem_entries).e_ty in
           let elem_sty = (List.hd elem_entries).e_sty in
           let rec cons = function
             | [] -> IR.EListNil (elem_ty, sp)
             | en :: rest -> IR.EListCons (en.e_ir, cons rest, sp)
           in
           ent (cons elem_entries) (IR.TList elem_ty) ("list_of_" ^ elem_sty))

and case_lit_entry ctx env sty n nsp =
  (* Numeric case choices are integer literals (R2 P1-2). *)
  (match (try Some (Z.of_string n) with _ -> None) with
   | Some z -> ent (IR.EInt (z, nsp)) IR.TInt sty
   | None ->
       lower_expr_expected ctx env sty { e_node = E_name n; e_span = nsp })

and choice_cond_ir ctx env scrut_ir scrut_ty chs sp =
  let one = function
    | M_expr c ->
        let ce = lower_expr ctx env c in
        IR.EBinop (IR.Eq, scrut_ir, ce.e_ir, sp)
    | M_range (lo, hi) ->
        let loe = lower_expr ctx env lo and hie = lower_expr ctx env hi in
        IR.EBinop (IR.And,
          IR.EBinop (IR.Lte, loe.e_ir, scrut_ir, sp),
          IR.EBinop (IR.Lte, scrut_ir, hie.e_ir, sp), sp)
  in
  ignore scrut_ty;
  match List.map one chs with
  | [] -> IR.EBool (false, sp)
  | c :: rest -> List.fold_left (fun a x -> IR.EBinop (IR.Or, a, x, sp)) c rest

and lower_field ctx env base fname whole =
  let sp = sp_of whole in
  let bent = lower_expr ctx env base in
  let fl = lower_name fname in
  match type_info ctx bent.e_sty with
  | Some i when i.ti_kind = Discriminated ->
            (match i.ti_disc with
       | Some (dn, dty) when dn = fl ->
           let disc_w = wire_ty_of ctx.ck dty in
           let disc_i = type_info ctx dty in
           let tag_of lit =
             match disc_i with
             | Some di ->
                 (match List.find_opt (fun (ll, _, _) -> ll = lit) di.ti_enum_lits with
                  | Some (_, _, t) -> t | None -> 0)
             | None -> 0
           in
           let arms =
             List.map (fun arm ->
               let binders =
                 List.map (fun f -> (fresh ctx f.fi_lower, wire_ty_of ctx.ck f.fi_ty_lower)) arm.ai_fields
               in
               { IR.arm_tag = arm.ai_tag; IR.binders;
                 arm_body = IR.EMakeVariant (disc_w, tag_of arm.ai_lower, [], sp) }) i.ti_arms
           in
           ent (IR.EMatchVariant (bent.e_ir, arms, sp)) disc_w dty
       | _ ->
           let fty = field_ty_of ctx bent.e_sty fl in
           let fw = wire_ty_of ctx.ck fty in
           let arms =
             List.map (fun arm ->
               let binders =
                 List.map (fun f -> (fresh ctx f.fi_lower, wire_ty_of ctx.ck f.fi_ty_lower)) arm.ai_fields
               in
               let body =
                 match findi_opt (fun _ f -> f.fi_lower = fl) arm.ai_fields with
                 | Some idx -> IR.EVar (fst (List.nth binders idx), sp)
                 | None -> IR.EReject (fw, "spada: discriminant mismatch", sp)
               in
               { IR.arm_tag = arm.ai_tag; IR.binders; arm_body = body }) i.ti_arms
           in
           ent (IR.EMatchVariant (bent.e_ir, arms, sp)) fw fty)
  | Some i when i.ti_kind = Record && bent.e_sty <> "tx_out" ->
      let rec_ir =
        if IR.equal_ty bent.e_ty i.ti_wire then bent.e_ir
        else IR.EUnop (IR.DecodeData i.ti_wire, bent.e_ir, sp)
      in
      (match findi_opt (fun _ f -> f.fi_lower = fl) i.ti_fields with
       | Some idx ->
           let f = List.nth i.ti_fields idx in
           ent (IR.EProject (rec_ir, idx, sp)) (wire_ty_of ctx.ck f.fi_ty_lower) f.fi_ty_lower
       | None ->
           diag ctx "SPADA-E-FIELD" (Printf.sprintf "%s has no field %s" i.ti_name fname) sp;
           ent (IR.EReject (IR.TOpaqueData, "spada: bad field", sp)) IR.TOpaqueData "unknown")
  | _ ->
      (match bent.e_sty with
       | "tx_out" ->
           (match fl with
            | "payment_pkh" -> ent (IR.ETxOutProj (IR.OutPaymentPkh, bent.e_ir, sp)) IR.TBytes "pub_key_hash"
            | "script_hash" -> ent (IR.ETxOutProj (IR.OutScriptHash, bent.e_ir, sp)) IR.THash28 "script_hash"
            | "lovelace" -> ent (IR.ETxOutProj (IR.OutLovelace, bent.e_ir, sp)) IR.TInt "lovelace"
            | "inline_datum" -> ent (IR.ETxOutProj (IR.OutInlineDatum, bent.e_ir, sp)) IR.TOpaqueData "opaque_data"
            | _ -> diag ctx "SPADA-E-FIELD" ("Tx_Out has no field " ^ fname) sp;
                   ent (IR.EReject (IR.TOpaqueData, "spada: bad tx_out field", sp)) IR.TOpaqueData "unknown")
       | "tx_in" ->
           (match fl with
            | "out" -> ent (IR.ETxInProj (IR.InOutput, bent.e_ir, sp)) IR.TOpaqueData "tx_out"
            | "ref" -> ent (IR.ETxInProj (IR.InOutRef, bent.e_ir, sp)) IR.TOpaqueData "opaque_data"
            | _ -> diag ctx "SPADA-E-FIELD" ("Tx_In has no field " ^ fname) sp;
                   ent (IR.EReject (IR.TOpaqueData, "spada: bad tx_in field", sp)) IR.TOpaqueData "unknown")
       | "validity_range" ->
           (* bent is DecodeData record when from atom; sty kind is Record
              normally, so this is a fallback *)
           ent (IR.EReject (IR.TPosixTime, "spada: validity field", sp)) IR.TPosixTime "posix_time"
       | _ ->
           diag ctx "SPADA-E-FIELD"
             (Printf.sprintf "field access .%s on %s in lowering" fname bent.e_sty) sp;
           ent (IR.EReject (IR.TOpaqueData, "spada: bad field access", sp)) IR.TOpaqueData "unknown")

and field_ty_of ctx sty fl =
  match type_info ctx sty with
  | Some i when i.ti_kind = Record ->
      (match List.find_opt (fun f -> f.fi_lower = fl) i.ti_fields with
       | Some f -> f.fi_ty_lower | None -> "unknown")
  | Some i when i.ti_kind = Discriminated ->
      let all = List.concat (i.ti_common :: List.map (fun a -> a.ai_fields) i.ti_arms) in
      (match List.find_opt (fun f -> f.fi_lower = fl) all with
       | Some f -> f.fi_ty_lower | None -> "unknown")
  | _ -> "unknown"


let () = lower_expr_holder := lower_expr

let pred_aspects_of ctx ty_lower =
  let decls = ctx.ck.Ck.ck_pkg.pkg_spec @ ctx.ck.Ck.ck_pkg.pkg_body_decls in
  let rec chain ty =
    match type_info ctx ty with
    | None -> []
    | Some i -> ty :: (match i.ti_base_lower with Some b when b <> ty -> chain b | _ -> [])
  in
  List.concat_map (fun ty ->
    let aspects =
      List.concat_map (fun d ->
        match d with
        | Type_decl { t_name; t_aspects; _ } when lower_name t_name = ty -> t_aspects
        | Subtype_decl { s_name; s_aspects; _ } when lower_name s_name = ty -> s_aspects
        | _ -> []) decls
    in
    List.filter_map (fun (a : aspect) ->
      let klass =
        match a.asp_name_lower with
        | "static_predicate" | "static_precondition" -> Some Vc.Static_Pred
        | "dynamic_predicate" | "dynamic_precondition" -> Some Vc.Dynamic_Pred
        | "type_invariant" | "invariant" -> Some Vc.Type_Invariant
        | _ -> None
      in
      match klass, a.asp_value with
      | Some k, A_expr e -> Some (k, e)
      | _ -> None) aspects) (chain ty_lower)

let expr_names e =
  let acc = ref [] in
  let rec go e =
    (match e.e_node with
     | E_name n -> let ln = lower_name n in if not (List.mem ln !acc) then acc := ln :: !acc
     | _ -> ());
    match e.e_node with
    | E_binary (_, a, b) -> go a; go b
    | E_unary (_, x) -> go x
    | E_field (b, _, _) -> go b
    | E_apply (p, args) -> go p; List.iter (fun a -> go a.arg_expr) args
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> go c; go v) bs; go els
    | E_membership { m_expr; m_choices; _ } ->
        go m_expr; List.iter (function M_range (a, b) -> go a; go b | M_expr c -> go c) m_choices
    | E_attr { at_base; _ } -> go at_base
    | E_quant q -> go q.q_body
    | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> go a.arg_expr) q_args
    | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut; List.iter (fun (_, v, _) -> go v) ce_arms
    | _ -> ()
  in
  go e;
  !acc

let param_rooted_var ctx env e =
  let rec root e =
    match e.e_node with
    | E_name n -> Some (lower_name n)
    | E_field (b, _, _) -> root b
    | E_attr { at_base; _ } -> root at_base
    | _ -> None
  in
  match root e with
  | None -> false
  | Some ln ->
      (match env_find env ln with
       | Some en ->
           (match en.e_ir with
            | IR.EVar (v, _) ->
                Some v = !(ctx.datum_var) || Some v = !(ctx.redeemer_var)
            | _ -> false)
       | None -> false)

let wrap_boundary ctx env ty_lower (value_expr : expr) (rest : IR.expr) : IR.expr =
  let sp = value_expr.e_span in
  (* Datum/redeemer-rooted values were deep-ingress-checked where
     the entry binds them (that wrap dominates the whole validator
     body), so per-call boundary re-checks of the same fields are
     redundant and skipped. *)
  if param_rooted_var ctx env value_expr then rest
  else begin
  let rest =
    match range_cond_ir ctx ty_lower (lower_expr ctx env value_expr).e_ir sp with
    | None -> rest
    | Some cond -> emit_if ctx (Vc.range_key ty_lower value_expr) cond rest value_expr
  in
  List.fold_left (fun rest (klass, pexpr) ->
    let binder =
      List.find_opt (fun n ->
        env_find env n = None
        && not (Hashtbl.mem ctx.ck.Ck.ck_consts n)
        && not (Hashtbl.mem ctx.ck.Ck.ck_subs n)
        && (match type_info ctx n with Some _ -> false | None -> true)
        && Option.is_none (find_builtin n)
        && not (is_atom n)) (expr_names pexpr)
    in
    match binder with
    | None -> rest
    | Some b ->
        let goal = Vc.subst_expr [ (b, value_expr) ] pexpr in
        let key = Vc.pred_key klass ty_lower value_expr in
        if emit_check ctx key then begin
          ctx.emitted_exprs := goal :: !(ctx.emitted_exprs);
          let cond = (lower_expr ctx env goal).e_ir in
          let u = fresh ctx "pred" in
          IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)
        end else rest) rest (pred_aspects_of ctx ty_lower)
  end

let checked_let ctx env sty_lower (value : entry) (value_expr : expr)
    (body : entry -> IR.expr) : IR.expr =
  let v = fresh ctx "val" in
  let wire = wire_ty_of ctx.ck sty_lower in
  let en = ent (IR.EVar (v, value_expr.e_span)) wire sty_lower in
  let rest = wrap_boundary ctx env sty_lower value_expr (body en) in
  IR.ELet (v, wire, value.e_ir, rest, value_expr.e_span)

let lower_binary ctx env op l r whole =
  let sp = sp_of whole in
  let le = lower_expr ctx env l and re = lower_expr ctx env r in
  (* Type-aware enum literals (R2 P1-7): an enumeration literal
     operand resolves against the other operand's enumeration type. *)
  let hinted sty e en =
    match e.e_node with
    | E_name _ when en.e_sty <> sty ->
        (match type_info ctx sty with
         | Some i when i.ti_kind = Enum -> lower_expr_expected ctx env sty e
         | _ -> en)
    | _ -> en
  in
  let (le, re) =
    if List.mem op [ "="; "/="; "<"; "<="; ">"; ">=" ] then
      let le = if re.e_sty <> le.e_sty then hinted re.e_sty l le else le in
      let re = if le.e_sty <> re.e_sty then hinted le.e_sty r re else re in
      (le, re)
    else (le, re)
  in
  let binop_entry ir op_sty =
    ent ir (match op with
      | "<" | "<=" | ">" | ">=" | "=" | "/=" | "and" | "or" | "xor" | "and then" | "or else" -> IR.TBool
      | "&" -> IR.TBytes
      | _ -> le.e_ty) op_sty
  in
  (match op with
   | "+" -> binop_entry (IR.EBinop (IR.Add, le.e_ir, re.e_ir, sp)) le.e_sty
   | "-" -> binop_entry (IR.EBinop (IR.Sub, le.e_ir, re.e_ir, sp)) le.e_sty
   | "*" -> binop_entry (IR.EBinop (IR.Mul, le.e_ir, re.e_ir, sp)) le.e_sty
   | "/" | "rem" | "mod" ->
       let irop = match op with "/" -> IR.Quot | "rem" -> IR.Rem | _ -> IR.Mod in
       let dv = fresh ctx "divisor" in
       let body = IR.EBinop (irop, le.e_ir, IR.EVar (dv, sp), sp) in
       let guarded = wrap_div0 ctx (IR.EVar (dv, sp)) r sp body in
       binop_entry (IR.ELet (dv, re.e_ty, re.e_ir, guarded, sp)) le.e_sty
   | "**" ->
       let bv = fresh ctx "powbase" and xv = fresh ctx "powexp" in
       let acc = fresh ctx "powacc" and ix = fresh ctx "powix" in
       let bound =
         match Ck.eval_int ctx.ck r with
         | Some z -> Z.to_int (Z.max Z.one (Z.min (Z.of_int 4096) z))
         | None -> 4096
       in
       let loop =
         IR.EForRange
           ({ IR.for_lo = IR.EInt (Z.zero, sp); for_hi = IR.EVar (xv, sp);
              for_bound = bound; for_acc_ty = IR.TInt;
              for_acc_init = IR.EInt (Z.one, sp); for_acc = acc; for_index = ix;
              for_stop = None;
              for_body = IR.EBinop (IR.Mul, IR.EVar (acc, sp), IR.EVar (bv, sp), sp) }, sp)
       in
       (* Negative exponents trap (Ada/SPARK Constraint_Error); the
          raw loop would silently return 1.  Erase_proven erases this
          guard only when exp >= 0 is proved for every VC at the key. *)
       let guarded =
         emit_if ctx (Vc.pow_key sp r)
           (IR.EBinop (IR.Gte, IR.EVar (xv, sp), IR.EInt (Z.zero, sp), sp))
           loop r
       in
       binop_entry
         (IR.ELet (bv, le.e_ty, le.e_ir, IR.ELet (xv, re.e_ty, re.e_ir, guarded, sp), sp))
         le.e_sty
   | "<" -> binop_entry (IR.EBinop (IR.Lt, le.e_ir, re.e_ir, sp)) "boolean"
   | "<=" -> binop_entry (IR.EBinop (IR.Lte, le.e_ir, re.e_ir, sp)) "boolean"
   | ">" -> binop_entry (IR.EBinop (IR.Gt, le.e_ir, re.e_ir, sp)) "boolean"
   | ">=" -> binop_entry (IR.EBinop (IR.Gte, le.e_ir, re.e_ir, sp)) "boolean"
   | "=" -> binop_entry (IR.EBinop (IR.Eq, le.e_ir, re.e_ir, sp)) "boolean"
   | "/=" -> binop_entry (IR.EBinop (IR.Neq, le.e_ir, re.e_ir, sp)) "boolean"
   | "and then" -> binop_entry (IR.EBinop (IR.And, le.e_ir, re.e_ir, sp)) "boolean"
   | "or else" -> binop_entry (IR.EBinop (IR.Or, le.e_ir, re.e_ir, sp)) "boolean"
   | "and" | "or" ->
       let av = fresh ctx "lhs" and bv = fresh ctx "rhs" in
       let irop = if op = "and" then IR.And else IR.Or in
       binop_entry
         (IR.ELet (av, IR.TBool, le.e_ir,
            IR.ELet (bv, IR.TBool, re.e_ir,
              IR.EBinop (irop, IR.EVar (av, sp), IR.EVar (bv, sp), sp), sp), sp))
         "boolean"
   | "xor" ->
       let av = fresh ctx "lhs" and bv = fresh ctx "rhs" in
       binop_entry
         (IR.ELet (av, IR.TBool, le.e_ir,
            IR.ELet (bv, IR.TBool, re.e_ir,
              IR.EIf (IR.EVar (av, sp), IR.EUnop (IR.Not, IR.EVar (bv, sp), sp),
                IR.EVar (bv, sp), sp), sp), sp))
         "boolean"
   | "&" -> binop_entry (IR.EBinop (IR.AppendBytes, le.e_ir, re.e_ir, sp)) "byte_array"
   | _ ->
       diag ctx "SPADA-E-TYPE" ("unsupported binary operator " ^ op) sp;
       le)

let for_bound_of ctx lo hi sp =
  match Ck.eval_int ctx.ck lo, Ck.eval_int ctx.ck hi with
  | Some a, Some b ->
      let width = Z.to_int (Z.sub b a) + 1 in
      if width > 4096 then begin
        diag ctx "SPADA-E-RANGE" "range exceeds the static bound 4096" sp;
        4096
      end else max 1 width
  | _ -> 4096

let rec lower_quant ctx env q whole =
  let sp = sp_of whole in
  match q.q_range with
  | Some (lo, hi) ->
      let loe = lower_expr ctx env lo and hie = lower_expr ctx env hi in
      let acc = fresh ctx "qacc" and ix = fresh ctx "qix" in
      let venv = env_add env (lower_name q.q_var) (ent (IR.EVar (ix, sp)) IR.TInt "integer") in
      let body_en = lower_expr ctx venv q.q_body in
      let combined =
        if q.q_all then IR.EBinop (IR.And, IR.EVar (acc, sp), body_en.e_ir, sp)
        else IR.EBinop (IR.Or, IR.EVar (acc, sp), body_en.e_ir, sp)
      in
      let loop =
        IR.EForRange
          ({ IR.for_lo = loe.e_ir;
             for_hi = IR.EBinop (IR.Add, hie.e_ir, IR.EInt (Z.one, sp), sp);
             for_bound = for_bound_of ctx lo hi sp;
             for_acc_ty = IR.TBool;
             for_acc_init = IR.EBool (q.q_all, sp);
             for_acc = acc; for_index = ix; for_stop = None; for_body = combined }, sp)
      in
      ent loop IR.TBool "boolean"
  | None ->
      let coll_expr = match q.q_coll with Some c -> c | None -> whole in
      let (coll, elem_sty, elem_ty) =
        match coll_expr.e_node with
        | E_name n ->
            let ln = lower_name n in
            (match collection_of_atom ln with
             | Some c ->
                 note_reads ctx [ ln ];
                 let sty = match atom_type_lower ln with Some t -> t | None -> "unknown" in
                 (c, sty, IR.collection_elem_ty c)
             | None ->
                 let ce = lower_expr ctx env coll_expr in
                 (IR.UserList ce.e_ir, elem_sty_of_entry ce, elem_ty_of_entry ce))
        | _ ->
            let ce = lower_expr ctx env coll_expr in
            (IR.UserList ce.e_ir, elem_sty_of_entry ce, elem_ty_of_entry ce)
      in
      (* simple membership optimisation for signatory existence *)
      let mem_opt =
        if not q.q_all then
          match q.q_body.e_node, coll_expr.e_node with
          | E_binary ("=", l, r), E_name n
            when lower_name n = "tx_signatories" ->
              let other =
                match l.e_node, r.e_node with
                | E_name vn, _ when lower_name vn = lower_name q.q_var -> Some r
                | _, E_name vn when lower_name vn = lower_name q.q_var -> Some l
                | _ -> None
              in
              (match other with
               | Some o ->
                   let oe = lower_expr ctx env o in
                   note_reads ctx [ "tx_signatories" ];
                   let accv = fresh ctx "memacc" and elv = fresh ctx "memel" and ixv = fresh ctx "memix" in
                   let wv = fresh ctx "memwho" in
                   let body =
                     IR.EBinop (IR.Or, IR.EVar (accv, sp),
                       IR.EBinop (IR.Eq, IR.EVar (elv, sp), IR.EVar (wv, sp), sp), sp)
                   in
                   let foldm =
                     IR.EFold ({ IR.fold_coll = IR.TxSignatories; fold_acc_ty = IR.TBool;
                                 fold_acc_init = IR.EBool (false, sp); fold_acc = accv;
                                 fold_elem = elv; fold_index = ixv; fold_pred = None;
                                 fold_body = body }, sp)
                   in
                   Some (ent (IR.ELet (wv, oe.e_ty, oe.e_ir, foldm, sp)) IR.TBool "boolean")
               | None -> None)
          | _ -> None
        else None
      in
      (match mem_opt with
       | Some en -> en
       | None ->
           let acc = fresh ctx "cacc" and el = fresh ctx "cel" and ix = fresh ctx "cix" in
           ignore ix;
           let venv = env_add env (lower_name q.q_var) (ent (IR.EVar (el, sp)) elem_ty elem_sty) in
           let body_en = lower_expr ctx venv q.q_body in
           let combined =
             if q.q_all then IR.EBinop (IR.And, IR.EVar (acc, sp), body_en.e_ir, sp)
             else IR.EBinop (IR.Or, IR.EVar (acc, sp), body_en.e_ir, sp)
           in
           let fold =
             IR.EFold
               ({ IR.fold_coll = coll; fold_acc_ty = IR.TBool;
                  fold_acc_init = IR.EBool (q.q_all, sp);
                  fold_acc = acc; fold_elem = el; fold_index = ix;
                  fold_pred = None; fold_body = combined }, sp)
           in
           ent fold IR.TBool "boolean")

and elem_sty_of_entry (en : entry) =
  if String.length en.e_sty >= 8 && String.sub en.e_sty 0 8 = "list_of_" then
    String.sub en.e_sty 8 (String.length en.e_sty - 8)
  else en.e_sty

and elem_ty_of_entry (en : entry) =
  match en.e_ty with
  | IR.TList t -> t
  | IR.TMap { key; value } -> IR.TTuple [ key; value ]
  | t -> t

let lower_attr ctx env at_base at_attr at_span whole =
  let sp = sp_of whole in
  let la = lower_name at_attr in
  if la = "old" then
    (match old_path_of_expr at_base with
     | Some path ->
         (match env_find env ("old:" ^ path) with
          | Some en -> en
          | None -> lower_expr ctx env at_base)
     | None -> lower_expr ctx env at_base)
  else if la = "result" then
    (match env_find env "result" with
     | Some en -> en
     | None -> ent (IR.EBool (true, sp)) IR.TBool "boolean")
  else if la = "first" || la = "min" || la = "last" || la = "max" then
    (match at_base.e_node with
     | E_name n ->
         let ln = lower_name n in
         let is_first = la = "first" || la = "min" in
         let ty =
           if type_info ctx ln <> None then ln
           else (match env_find env ln with Some en -> en.e_sty | None -> ln)
         in
         (match type_info ctx ty with
          | Some i when i.ti_kind = Enum ->
              (match i.ti_enum_lits with
               | [] -> ent (IR.EInt (Z.zero, sp)) IR.TInt ty
               | lits ->
                   let tags = List.map (fun (_, _, tg) -> tg) lits in
                   let tag =
                     if la = "first" then List.hd tags
                     else if la = "last" then List.nth tags (List.length tags - 1)
                     else if is_first then List.fold_left min (List.hd tags) tags
                     else List.fold_left max (List.hd tags) tags
                   in
                   let w = wire_ty_of ctx.ck ty in
                   ent (IR.EMakeVariant (w, tag, [], sp)) w ty)
          | Some i when i.ti_kind = Array_ty ->
              let b = if is_first then i.ti_index_lo else i.ti_index_hi in
              let sty = Option.value i.ti_base_lower ~default:"integer" in
              (match b with
               | Some z -> ent (IR.EInt (z, sp)) IR.TInt sty
               | None -> ent (IR.EInt (Z.zero, sp)) IR.TInt sty)
          | Some i ->
              let b = if is_first then i.ti_lo else i.ti_hi in
              (match b with
               | Some z -> ent (IR.EInt (z, sp)) IR.TInt ty
               | None -> ent (IR.EInt (Z.zero, sp)) IR.TInt ty)
          | None -> ent (IR.EInt (Z.zero, sp)) IR.TInt "integer")
     | _ -> lower_expr ctx env at_base)
  else if la = "valid" then
    let _ = lower_expr ctx env at_base in
    ent (IR.EBool (true, sp)) IR.TBool "boolean"
  else if la = "length" then
    let be = lower_expr ctx env at_base in
    (match be.e_ty with
     | IR.TList _ | IR.TOpaqueData | IR.TMap _ ->
         ent (IR.EListLen (be.e_ir, sp)) IR.TInt "integer"
     | _ -> ent (IR.EUnop (IR.ByteLength, be.e_ir, sp)) IR.TInt "integer")
  else begin
    diag ctx "SPADA-E-ATTR" (Printf.sprintf "unknown attribute '%s'" at_attr) at_span;
    ent (IR.EReject (IR.TOpaqueData, "spada: bad attribute", sp)) IR.TOpaqueData "unknown"
  end

let build_fn_holder : (lctx -> Ck.sub_info -> IR.fn_decl) ref =
  ref (fun _ _ -> failwith "spada_lower: build_fn not initialised")

let fn_name_of si = "spfn_" ^ si.Ck.si_lower

let map_args params args =
  let pos = ref 0 in
  let filled = Hashtbl.create 8 in
  List.iter (fun a ->
    let target =
      match a.arg_name with
      | Some nm -> Some (lower_name nm)
      | None ->
          (match List.nth_opt params !pos with
           | Some (pn, _, _) -> incr pos; Some (lower_name pn)
           | None -> None)
    in
    match target with Some tl -> Hashtbl.replace filled tl a | None -> ()) args;
  filled

let collect_return_exprs = function
  | None -> []
  | Some stmts ->
      let rec go_stmts ss = List.concat_map go_stmt ss
      and go_stmt s =
        match s.s_node with
        | S_return (Some e) -> [ e ]
        | S_return None -> []
        | S_if { branches; else_body } ->
            List.concat_map (fun (_, b) -> go_stmts b) branches
            @ (match else_body with Some b -> go_stmts b | None -> [])
        | S_case { arms; _ } -> List.concat_map (fun a -> go_stmts a.ca_body) arms
        | S_for_range { body; _ } | S_for_of { body; _ } -> go_stmts body
        | _ -> []
      in
      go_stmts stmts

let ghost_expand ctx env si args (_whole : expr) : entry option =
  match si.Ck.si_body with
  | None -> None
  | Some body ->
      (match collect_return_exprs body.sp_body with
       | [ rex ] ->
           let filled = map_args si.Ck.si_params args in
           let subst =
             List.filter_map (fun (pn, _, _) ->
               match Hashtbl.find_opt filled (lower_name pn) with
               | Some a -> Some (lower_name pn, a.arg_expr)
               | None ->
                   (match Ck.param_default ctx.ck si.Ck.si_lower (lower_name pn) with
                    | Some d -> Some (lower_name pn, d)
                    | None -> None)) si.Ck.si_params
           in
           Some (lower_expr ctx env (Vc.subst_expr subst rex))
       | _ -> None)

let out_record_ty ctx si =
  let outs =
    List.filter (fun (_, _, m) -> m <> In) si.Ck.si_params
  in
  let fields =
    ("result",
     match si.Ck.si_return with
     | Some r when si.Ck.si_kind = `Function -> wire_ty_of ctx.ck r
     | _ -> IR.TUnit)
    :: List.map (fun (pn, pty, _) -> (lower_name pn, wire_ty_of ctx.ck pty)) outs
  in
  IR.TRecord { name = "SPADA_Out_" ^ si.Ck.si_name; constr_tag = 0;
               arity = IR.Exact_arity; fields }

let fn_return_ty ctx si =
  let has_outs = List.exists (fun (_, _, m) -> m <> In) si.Ck.si_params in
  if has_outs || si.Ck.si_kind = `Procedure then out_record_ty ctx si
  else
    match si.Ck.si_return with
    | Some r -> wire_ty_of ctx.ck r
    | None -> IR.TUnit

let lower_user_call ctx env si args whole =
  let sp = sp_of whole in
  let filled = map_args si.Ck.si_params args in
  let caller = !(ctx.cur_sub) in
  (* argument lets with boundary checks, in parameter order *)
  let arg_en_by_param = Hashtbl.create 8 in
  let lets =
    List.fold_left (fun (acc_env, acc_lets) (pn, pty, mode) ->
      let pl = lower_name pn in
      let (aexpr, en) =
        match Hashtbl.find_opt filled pl with
        | Some a -> (a.arg_expr, lower_expr_expected ctx acc_env pty a.arg_expr)
        | None ->
            (match Ck.param_default ctx.ck si.Ck.si_lower pl with
             | Some d ->
                 (d, lower_expr_expected ctx acc_env pty d)
             | None ->
                 let de = default_expr ctx pty sp in
                 ({ e_node = E_int Z.zero; e_span = sp }, ent de (wire_ty_of ctx.ck pty) pty))
      in
      let v = fresh ctx "arg" in
      let wire = wire_ty_of ctx.ck pty in
      let en' = ent (IR.EVar (v, sp)) wire pty in
      Hashtbl.replace arg_en_by_param pl en';
      let body_marker = (v, wire, en.e_ir, aexpr, pty, mode) in
      ignore body_marker;
      (env_add acc_env pl en', (v, wire, en.e_ir, aexpr, pty, mode) :: acc_lets)) (env, []) si.Ck.si_params
  in
  let (call_env, arg_lets_rev) = lets in
  ignore call_env;
  let arg_lets = List.rev arg_lets_rev in
  let arg_ir_list = List.map (fun (_, _, _, _, _, _) -> ()) arg_lets |> fun _ ->
    List.map (fun (pn, _, _) ->
      let pl = lower_name pn in
      (Hashtbl.find arg_en_by_param pl).e_ir) si.Ck.si_params in
  let _decl = !build_fn_holder ctx si in
  let call_ir = IR.ECall (fn_name_of si, arg_ir_list, sp) in
  (* assemble: lets (outermost first) -> boundary checks -> Pre -> call *)
  let assembled =
    List.fold_right (fun (v, wire, ir, aexpr, pty, mode) rest ->
      let checked =
        if mode <> Out then wrap_boundary ctx env pty aexpr rest else rest
      in
      IR.ELet (v, wire, ir, checked, sp)) arg_lets call_ir
  in
  let assembled =
    match Ck.aspect_expr si.Ck.si_aspects "pre" with
    | Some (A_expr pre) ->
        let key = Vc.pre_key si.Ck.si_lower caller in
        if emit_check ctx key then begin
          let subst =
            List.filter_map (fun (pn, _, _) ->
              match Hashtbl.find_opt filled (lower_name pn) with
              | Some a -> Some (lower_name pn, a.arg_expr)
              | None ->
                  (match Ck.param_default ctx.ck si.Ck.si_lower (lower_name pn) with
                   | Some d -> Some (lower_name pn, d)
                   | None -> None)) si.Ck.si_params
          in
          let goal = Vc.subst_expr subst pre in
          ctx.emitted_exprs := goal :: !(ctx.emitted_exprs);
          let cond = (lower_expr ctx env goal).e_ir in
          let u = fresh ctx "pre" in
          IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), assembled, sp)
        end else assembled
    | _ -> assembled
  in
  let has_outs = List.exists (fun (_, _, m) -> m <> In) si.Ck.si_params in
  if has_outs || si.Ck.si_kind = `Procedure then
    ent assembled (fn_return_ty ctx si) "unknown"
  else
    ent assembled (fn_return_ty ctx si) (Option.value si.Ck.si_return ~default:"unknown")

let lower_builtin ctx env (b : Spada_prelude.builtin) args whole =
  let sp = sp_of whole in
  note_reads ctx b.b_reads;
  let filled = map_args (List.map (fun (pn, pty) -> (pn, pty, In)) b.b_params) args in
  let arg_en pl =
    match Hashtbl.find_opt filled pl with
    | Some a -> lower_expr ctx env a.arg_expr
    | None -> ent (IR.EInt (Z.zero, sp)) IR.TInt "integer"
  in
  (match b.b_lower with
   | "signed_by" ->
       let who = arg_en "who" in
       let wv = fresh ctx "signer" in
       let acc = fresh ctx "signacc" and el = fresh ctx "signel" and ix = fresh ctx "signix" in
       let body =
         IR.EBinop (IR.Or, IR.EVar (acc, sp),
           IR.EBinop (IR.Eq, IR.EVar (el, sp), IR.EVar (wv, sp), sp), sp)
       in
       let fold =
         IR.EFold ({ IR.fold_coll = IR.TxSignatories; fold_acc_ty = IR.TBool;
                     fold_acc_init = IR.EBool (false, sp); fold_acc = acc;
                     fold_elem = el; fold_index = ix; fold_pred = None;
                     fold_body = body }, sp)
       in
       ent (IR.ELet (wv, who.e_ty, who.e_ir, fold, sp)) IR.TBool "boolean"
   | "starts_after" ->
       let t = arg_en "t" in
       ent (IR.EFence (IR.StartsAfter, t.e_ir, sp)) IR.TBool "boolean"
   | "starts_at_or_after" ->
       let t = arg_en "t" in
       ent (IR.EFence (IR.StartsAtOrAfter, t.e_ir, sp)) IR.TBool "boolean"
   | "ends_before" ->
       let t = arg_en "t" in
       ent (IR.EFence (IR.EndsBefore, t.e_ir, sp)) IR.TBool "boolean"
   | "ends_at_or_before" ->
       let t = arg_en "t" in
       ent (IR.EFence (IR.EndsAtOrBefore, t.e_ir, sp)) IR.TBool "boolean"
   | "paid_to" | "paid_to_script" ->
       let who = arg_en "who" in
       let wv = fresh ctx "paywho" in
       let acc = fresh ctx "payacc" and el = fresh ctx "payel" and ix = fresh ctx "payix" in
       let proj = if b.b_lower = "paid_to" then IR.OutPaysPkh (IR.EVar (wv, sp)) else IR.OutPaysScript (IR.EVar (wv, sp)) in
       let body =
         IR.EBinop (IR.Add, IR.EVar (acc, sp),
           IR.EIf (IR.ETxOutProj (proj, IR.EVar (el, sp), sp),
             IR.ETxOutProj (IR.OutLovelace, IR.EVar (el, sp), sp),
             IR.EInt (Z.zero, sp), sp), sp)
       in
       let fold =
         IR.EFold ({ IR.fold_coll = IR.TxOutputs; fold_acc_ty = IR.TInt;
                     fold_acc_init = IR.EInt (Z.zero, sp); fold_acc = acc;
                     fold_elem = el; fold_index = ix; fold_pred = None;
                     fold_body = body }, sp)
       in
       ent (IR.ELet (wv, who.e_ty, who.e_ir, fold, sp)) IR.TInt "lovelace"
   | "paid_asset" ->
       let who = arg_en "who" and pol = arg_en "pol" and tok = arg_en "tok" in
       let wv = fresh ctx "pawho" and pv = fresh ctx "papol" and tv = fresh ctx "patok" in
       let acc = fresh ctx "paacc" and el = fresh ctx "pael" and ix = fresh ctx "paix" in
       let body =
         IR.EBinop (IR.Add, IR.EVar (acc, sp),
           IR.EIf (IR.ETxOutProj (IR.OutPaysPkh (IR.EVar (wv, sp)), IR.EVar (el, sp), sp),
             IR.ETxOutProj (IR.OutAsset { policy = IR.EVar (pv, sp); token = IR.EVar (tv, sp) }, IR.EVar (el, sp), sp),
             IR.EInt (Z.zero, sp), sp), sp)
       in
       let fold =
         IR.EFold ({ IR.fold_coll = IR.TxOutputs; fold_acc_ty = IR.TInt;
                     fold_acc_init = IR.EInt (Z.zero, sp); fold_acc = acc;
                     fold_elem = el; fold_index = ix; fold_pred = None;
                     fold_body = body }, sp)
       in
       ent (IR.ELet (wv, who.e_ty, who.e_ir,
              IR.ELet (pv, pol.e_ty, pol.e_ir,
                IR.ELet (tv, tok.e_ty, tok.e_ir, fold, sp), sp), sp)) IR.TInt "integer"
   | "output_asset" ->
       let out = arg_en "out" and pol = arg_en "pol" and tok = arg_en "tok" in
       ent (IR.ETxOutProj (IR.OutAsset { policy = pol.e_ir; token = tok.e_ir }, out.e_ir, sp)) IR.TInt "integer"
   | "output_pays_script" ->
       let out = arg_en "out" and who = arg_en "who" in
       ent (IR.ETxOutProj (IR.OutPaysScript who.e_ir, out.e_ir, sp)) IR.TBool "boolean"
   | "value_of" ->
       let pol = arg_en "pol" and tok = arg_en "tok" in
       ent (IR.EMintQty (pol.e_ir, tok.e_ir, sp)) IR.TInt "integer"
   | "mint_count" ->
       let pol = arg_en "pol" in
       let pv = fresh ctx "mintpol" in
       let acc = fresh ctx "mintacc" and el = fresh ctx "mintel" and ix = fresh ctx "mintix" in
       let entry_w = wire_ty_of ctx.ck "mint_entry" in
       let decoded = IR.EUnop (IR.DecodeData entry_w, IR.EVar (el, sp), sp) in
       let body =
         IR.EIf (IR.EBinop (IR.Eq, IR.EProject (decoded, 0, sp), IR.EVar (pv, sp), sp),
           IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
           IR.EVar (acc, sp), sp)
       in
       let fold =
         IR.EFold ({ IR.fold_coll = IR.TxMintFlattened; fold_acc_ty = IR.TInt;
                     fold_acc_init = IR.EInt (Z.zero, sp); fold_acc = acc;
                     fold_elem = el; fold_index = ix; fold_pred = None;
                     fold_body = body }, sp)
       in
       ent (IR.ELet (pv, pol.e_ty, pol.e_ir, fold, sp)) IR.TInt "integer"
   | "tx_fee_amount" ->
       ent (IR.ETxFee sp) IR.TInt "lovelace"
   | _ ->
       diag ctx "SPADA-E-TYPE" ("unsupported builtin " ^ b.b_name) sp;
       ent (IR.EBool (false, sp)) IR.TBool "boolean")

let rec ingress_wrap ctx env si ~param_lower ~ty_lower ~field_expr ~path ~rest ~depth =
  if depth > 16 then rest
  else
    match type_info ctx ty_lower with
    | None -> rest
    | Some i ->
        let sp = field_expr.e_span in
        let rest = ingress_preds ctx env ty_lower field_expr rest in
        let rest =
          match hash_len ty_lower with
          | Some want ->
              let fe = (lower_expr ctx env field_expr).e_ir in
              let cond =
                IR.EBinop (IR.Eq, IR.EUnop (IR.ByteLength, fe, sp),
                  IR.EInt (Z.of_int want, sp), sp)
              in
              emit_if ctx (Vc.ingress_key param_lower (path ^ ":length")) cond rest field_expr
          | None -> rest
        in
        (match i.ti_kind with
         | Scalar ->
             (match range_cond_ir ctx ty_lower (lower_expr ctx env field_expr).e_ir sp with
              | Some cond ->
                  emit_if ctx (Vc.ingress_key param_lower (path ^ ":range")) cond rest field_expr
              | None -> rest)
         | Record ->
             List.fold_right (fun f rest ->
               ingress_wrap ctx env si ~param_lower ~ty_lower:f.fi_ty_lower
                 ~field_expr:{ e_node = E_field (field_expr, f.fi_name, sp); e_span = sp }
                 ~path:(path ^ "." ^ f.fi_lower) ~rest ~depth:(depth + 1)) i.ti_fields rest
         | Discriminated ->
             let (_dn, _dty) = match i.ti_disc with Some x -> x | None -> ("kind", "") in
             let with_common =
               List.fold_right (fun f rest ->
                 ingress_wrap ctx env si ~param_lower ~ty_lower:f.fi_ty_lower
                   ~field_expr:{ e_node = E_field (field_expr, f.fi_name, sp); e_span = sp }
                   ~path:(path ^ "." ^ f.fi_lower) ~rest ~depth:(depth + 1)) i.ti_common rest
             in
             let param_en = lower_expr ctx env field_expr in
             let arms =
               List.map (fun arm ->
                 let binders =
                   List.map (fun f -> (fresh ctx f.fi_lower, wire_ty_of ctx.ck f.fi_ty_lower)) arm.ai_fields
                 in
                 let specific =
                   List.filter (fun f ->
                     not (List.exists (fun cf -> cf.fi_lower = f.fi_lower) i.ti_common)) arm.ai_fields
                 in
                 let body =
                   List.fold_right (fun f rest ->
                     ingress_wrap ctx env si ~param_lower ~ty_lower:f.fi_ty_lower
                       ~field_expr:{ e_node = E_field (field_expr, f.fi_name, sp); e_span = sp }
                       ~path:(path ^ "." ^ f.fi_lower ^ "@" ^ arm.ai_lower)
                       ~rest ~depth:(depth + 1)) specific with_common
                 in
                 { IR.arm_tag = arm.ai_tag; IR.binders; arm_body = body }) i.ti_arms
             in
             (* Materialise the match when some arm field needs a
                check or the tag-validity check itself is emitted
                (R1-A5): an out-of-range tag then traps in the match
                instead of flowing unchecked into arm fields. *)
             let any_arm_check =
               List.exists (fun arm ->
                 List.exists (fun f ->
                   not (List.exists (fun cf -> cf.fi_lower = f.fi_lower) i.ti_common)
                   && field_needs_ingress ctx f.fi_ty_lower) arm.ai_fields) i.ti_arms
             in
             if any_arm_check
                || emit_check ctx (Vc.ingress_key param_lower (path ^ ":tag"))
             then IR.EMatchVariant (param_en.e_ir, arms, sp)
             else with_common
         | Array_ty ->
             let rest =
               (match i.ti_index_lo, i.ti_index_hi with
                | Some lo, Some hi ->
                    let want = Z.add (Z.sub hi lo) Z.one in
                    let fen = lower_expr ctx env field_expr in
                    let len_ir =
                      match fen.e_ty with
                      | IR.TList _ -> IR.EListLen (fen.e_ir, sp)
                      | _ -> IR.EUnop (IR.ByteLength, fen.e_ir, sp)
                    in
                    let cond =
                      IR.EBinop (IR.Eq, len_ir, IR.EInt (want, sp), sp)
                    in
                    emit_if ctx (Vc.ingress_key param_lower (path ^ ":length")) cond rest field_expr
                | _ -> rest)
             in
             (* per-element deep ingress (R1-A5): fold the list,
                running the element ingress checks on each item *)
             (match i.ti_elem_lower with
              | Some ety when field_needs_ingress ctx ety ->
                  let fen = lower_expr ctx env field_expr in
                  let acc = fresh ctx "acc" and el = fresh ctx "el"
                  and ix = fresh ctx "ix" in
                  let ename = fresh ctx "elemv" in
                  let ew = wire_ty_of ctx.ck ety in
                  let env_e =
                    env_add env (lower_name ename)
                      (ent (IR.EVar (el, sp)) ew ety) in
                  let body =
                    ingress_wrap ctx env_e si ~param_lower
                      ~ty_lower:ety
                      ~field_expr:{ e_node = E_name ename; e_span = sp }
                      ~path:(path ^ ":elem") ~rest:(IR.EUnit sp)
                      ~depth:(depth + 1) in
                  let fold =
                    IR.EFold ({ IR.fold_coll = IR.UserList fen.e_ir;
                                fold_acc_ty = IR.TUnit;
                                fold_acc_init = IR.EUnit sp;
                                fold_acc = acc; fold_elem = el;
                                fold_index = ix; fold_pred = None;
                                fold_body = body }, sp) in
                  IR.ELet (acc, IR.TUnit, fold, rest, sp)
              | _ -> rest)
         | Enum ->
             (* enum tag validity (R1-A5): match only valid tags;
                an invalid tag traps.  Gated by the tag ingress VC. *)
             if emit_check ctx (Vc.ingress_key param_lower (path ^ ":tag"))
             then
               let param_en = lower_expr ctx env field_expr in
               let tags =
                 List.fold_left
                   (fun acc (_, _, tg) ->
                     if List.mem tg acc then acc else tg :: acc)
                   [] i.ti_enum_lits in
               (match tags with
                | [] -> rest
                | _ ->
                    let arms =
                      List.map (fun tg ->
                        { IR.arm_tag = tg; IR.binders = []; arm_body = rest })
                        tags in
                    IR.EMatchVariant (param_en.e_ir, arms, sp))
             else rest)

and field_needs_ingress ctx ty_lower =
  match type_info ctx ty_lower with
  | None -> false
  | Some i ->
      (match hash_len ty_lower with Some _ -> true | None -> false)
      || i.ti_lo <> None || i.ti_hi <> None
      || pred_aspects_of ctx ty_lower <> []
      || (match i.ti_kind with
          | Enum | Discriminated -> true
          | Array_ty ->
              (i.ti_index_lo <> None && i.ti_index_hi <> None)
              || (match i.ti_elem_lower with
                  | Some et -> field_needs_ingress ctx et | None -> false)
          | Record ->
              List.exists (fun f -> field_needs_ingress ctx f.fi_ty_lower) i.ti_fields
          | _ -> false)

and ingress_preds ctx env ty_lower field_expr rest =
  List.fold_left (fun rest (klass, pexpr) ->
    let binder =
      List.find_opt (fun n ->
        env_find env n = None
        && not (Hashtbl.mem ctx.ck.Ck.ck_consts n)
        && not (Hashtbl.mem ctx.ck.Ck.ck_subs n)
        && (match type_info ctx n with Some _ -> false | None -> true)
        && Option.is_none (find_builtin n)
        && not (is_atom n)) (expr_names pexpr)
    in
    match binder with
    | None -> rest
    | Some b ->
        let goal = Vc.subst_expr [ (b, field_expr) ] pexpr in
        let key = Vc.pred_key klass ty_lower field_expr in
        if emit_check ctx key then begin
          ctx.emitted_exprs := goal :: !(ctx.emitted_exprs);
          let cond = (lower_expr ctx env goal).e_ir in
          let u = fresh ctx "ipred" in
          IR.ELet (u, IR.TUnit, IR.ERequire (cond, field_expr.e_span), rest, field_expr.e_span)
        end else rest) rest (pred_aspects_of ctx ty_lower)

let rec lower_apply ctx env prefix args whole =
  let sp = sp_of whole in
  match prefix.e_node with
  | E_name n ->
      let ln = lower_name n in
      if ln = "hex" then
        (match args with
         | [ a ] ->
             (match a.arg_expr.e_node with
              | E_str s -> ent (IR.EBytes (hex_decode_checked ctx s sp, sp)) IR.TBytes "byte_array"
              | _ -> lower_expr ctx env a.arg_expr)
         | _ -> ent (IR.EBytes (Bytes.empty, sp)) IR.TBytes "byte_array")
      else if (match type_info ctx ln with Some _ -> true | None -> false) then (
        (* explicit conversion *)
        (match args with
         | [ a ] ->
             let ae = lower_expr_expected ctx env ln a.arg_expr in
             let decode_needed =
               match type_info ctx ln with
               | Some i ->
                   ae.e_ty = IR.TOpaqueData
                   && wire_ty_of ctx.ck ln <> IR.TOpaqueData
                   && (i.ti_kind = Record || i.ti_kind = Discriminated
                       || i.ti_kind = Enum || i.ti_kind = Array_ty
                       || i.ti_kind = Scalar)
               | None -> false
             in
             if decode_needed then
               let w = wire_ty_of ctx.ck ln in
               let v = fresh ctx "conv" in
               let rest =
                 (match type_info ctx ln with
                  | Some i when i.ti_kind = Scalar ->
                      wrap_boundary ctx env ln a.arg_expr (IR.EVar (v, sp))
                  | Some _ ->
                      (* Deep per-field/element/tag checks on the
                         decoded value (R1-A5), gated by the
                         conversion ingress VCs keyed on the
                         argument expression *)
                      let cur_si =
                        match Hashtbl.find_opt ctx.ck.Ck.ck_subs !(ctx.cur_sub) with
                        | Some si -> si
                        | None ->
                            let any = ref None in
                            Hashtbl.iter
                              (fun _ si -> if !any = None then any := Some si)
                              ctx.ck.Ck.ck_subs;
                            Option.get !any
                      in
                      let env' =
                        env_add env (lower_name v)
                          (ent (IR.EVar (v, sp)) w ln) in
                      ingress_wrap ctx env' cur_si
                        ~param_lower:(Vc.key_of_expr a.arg_expr)
                        ~ty_lower:ln
                        ~field_expr:{ e_node = E_name v; e_span = sp }
                        ~path:(Vc.key_of_expr a.arg_expr)
                        ~rest:(IR.EVar (v, sp)) ~depth:0
                  | None -> IR.EVar (v, sp))
               in
               ent (IR.ELet (v, w, IR.EUnop (IR.DecodeData w, ae.e_ir, sp), rest, sp)) w ln
             else begin
               let v = fresh ctx "conv" in
               let rest = wrap_boundary ctx env ln a.arg_expr (IR.EVar (v, sp)) in
               ent (IR.ELet (v, ae.e_ty, ae.e_ir, rest, sp)) ae.e_ty ln
             end
         | _ ->
             diag ctx "SPADA-E-CONVERT" "type conversion takes one argument" sp;
             ent (IR.EReject (IR.TInt, "spada: bad conversion", sp)) IR.TInt ln))
      else
        (match Hashtbl.find_opt ctx.ck.Ck.ck_subs ln with
         | Some si ->
             if si.Ck.si_ghost then
               (match ghost_expand ctx env si args whole with
                | Some en -> en
                | None ->
                    diag ctx "SPADA-E-GHOST" ("Ghost function " ^ n ^ " cannot be expanded") sp;
                    let w = fn_return_ty ctx si in
                    ent (IR.EReject (w, "spada: ghost call", sp)) w "unknown")
             else if si.Ck.si_kind = `Procedure then
               lower_user_call ctx env si args whole
             else lower_user_call ctx env si args whole
         | None ->
             (match find_builtin ln with
              | Some b -> lower_builtin ctx env b args whole
              | None ->
                  (* indexing *)
                  let pen = lower_expr ctx env prefix in
                  (match args with
                   | [] -> pen
                   | a :: _ ->
                       let ie = lower_expr ctx env a.arg_expr in
                       lower_index ctx env pen ie a.arg_expr whole)))
  | _ ->
      let pen = lower_expr ctx env prefix in
      (match args with
       | [] -> pen
       | a :: _ ->
           let ie = lower_expr ctx env a.arg_expr in
           lower_index ctx env pen ie a.arg_expr whole)

and lower_index ctx env pen ie idx_expr whole =
  let sp = sp_of whole in
  if pen.e_sty = "byte_array" || pen.e_ty = IR.TBytes then
    ent (IR.EBinop (IR.IndexByte, pen.e_ir, ie.e_ir, sp)) IR.TInt "integer"
  else
    let (elem_ty, elem_sty) =
      if String.length pen.e_sty >= 8 && String.sub pen.e_sty 0 8 = "list_of_" then
        let es = String.sub pen.e_sty 8 (String.length pen.e_sty - 8) in
        (wire_ty_of ctx.ck es, es)
      else
        match type_info ctx pen.e_sty with
        | Some i when i.ti_kind = Array_ty ->
            let es = Option.value i.ti_elem_lower ~default:"unknown" in
            (wire_ty_of ctx.ck es, es)
        | _ -> (IR.TOpaqueData, "opaque_data")
    in
    let opt_ty = IR.TOption { some_tag = 0; none_tag = 1; elem = elem_ty } in
    let v = fresh ctx "elem" in
    (* Backend [EListAt] is 0-based; a declared array index range
       [lo..hi] is Ada-indexed from [lo], so offset by [lo]. *)
    let idx_ir =
      match type_info ctx pen.e_sty with
      | Some i when i.ti_kind = Array_ty ->
          (match i.ti_index_lo with
           | Some lo ->
               IR.EBinop (IR.Sub, ie.e_ir, IR.EInt (lo, sp), sp)
           | None -> ie.e_ir)
      | _ -> ie.e_ir
    in
    let unwrapped =
      IR.EMatchVariant (IR.EListAt (pen.e_ir, idx_ir, sp),
        [ { IR.arm_tag = 0; binders = [ (v, elem_ty) ]; arm_body = IR.EVar (v, sp) };
          { IR.arm_tag = 1; binders = []; arm_body = IR.EReject (elem_ty, "spada: index out of bounds", sp) } ],
        sp)
    in
    let index_ty =
      match type_info ctx pen.e_sty with
      | Some i when i.ti_kind = Array_ty -> i.ti_base_lower
      | _ -> None
    in
    let guarded =
      match index_ty with
      | Some ity -> wrap_boundary ctx env ity idx_expr unwrapped
      | None -> unwrapped
    in
    (* Declared array index bounds [array (T range lo..hi)] guard in
       addition to the index type's own range; gated by the same
       range key the VC used, so Erase_proven drops it only when
       every VC for that key is proved. *)
    let guarded =
      match type_info ctx pen.e_sty, index_ty with
      | (Some i, Some ity) when i.ti_kind = Array_ty
                    && (i.ti_index_lo <> None || i.ti_index_hi <> None) ->
          let parts = ref [] in
          (match i.ti_index_lo with
           | Some lo ->
               parts := IR.EBinop (IR.Gte, ie.e_ir, IR.EInt (lo, sp), sp) :: !parts
           | None -> ());
          (match i.ti_index_hi with
           | Some hi ->
               parts := IR.EBinop (IR.Lte, ie.e_ir, IR.EInt (hi, sp), sp) :: !parts
           | None -> ());
          (match !parts with
           | [] -> guarded
           | p :: rest ->
               let cond =
                 List.fold_left (fun acc x -> IR.EBinop (IR.And, acc, x, sp)) p rest
               in
               emit_if ctx (Vc.range_key ity idx_expr) cond guarded idx_expr)
      | _ -> guarded
    in
    ignore opt_ty;
    ent guarded elem_ty elem_sty

let lower_qualified_agg ctx env (q_ty : type_name) q_args whole =
  let sp = sp_of whole in
  let ty_lower = lower_name q_ty.tn_name in
  match type_info ctx ty_lower with
  | Some i when i.ti_kind = Record ->
      let fields =
        List.mapi (fun idx f ->
          let a =
            match List.find_opt (fun a -> (match a.arg_name with Some nm -> lower_name nm = f.fi_lower | None -> false)) q_args with
            | Some a -> Some a
            | None -> List.nth_opt q_args idx
          in
          match a with
          | Some a ->
              let ae = lower_expr_expected ctx env f.fi_ty_lower a.arg_expr in
              let v = fresh ctx "fld" in
              let wire = wire_ty_of ctx.ck f.fi_ty_lower in
              let rest = wrap_boundary ctx env f.fi_ty_lower a.arg_expr (IR.EVar (v, sp)) in
              IR.ELet (v, wire, ae.e_ir, rest, sp)
          | None ->
              (match f.fi_default with
               | Some d -> (lower_expr_expected ctx env f.fi_ty_lower d).e_ir
               | None -> default_expr ctx f.fi_ty_lower sp)) i.ti_fields
      in
      ent (IR.EMakeRecord (i.ti_wire, fields, sp)) i.ti_wire ty_lower
  | Some i when i.ti_kind = Discriminated ->
      let dn = match i.ti_disc with Some (d, _) -> d | None -> "" in
      let disc_arg = List.find_opt (fun a -> (match a.arg_name with Some nm -> lower_name nm = dn | None -> false)) q_args in
      let arm =
        match disc_arg with
        | Some da ->
            (match da.arg_expr.e_node with
             | E_name lit -> List.find_opt (fun arm -> arm.ai_lower = lower_name lit) i.ti_arms
             | _ -> None)
        | None -> None
      in
      (match arm with
       | Some arm ->
           let fields =
             List.map (fun f ->
               match List.find_opt (fun a -> (match a.arg_name with Some nm -> lower_name nm = f.fi_lower | None -> false)) q_args with
               | Some a ->
                   let ae = lower_expr_expected ctx env f.fi_ty_lower a.arg_expr in
                   let v = fresh ctx "fld" in
                   let wire = wire_ty_of ctx.ck f.fi_ty_lower in
                   let rest = wrap_boundary ctx env f.fi_ty_lower a.arg_expr (IR.EVar (v, sp)) in
                   IR.ELet (v, wire, ae.e_ir, rest, sp)
               | None ->
                   (match f.fi_default with
                    | Some d -> (lower_expr_expected ctx env f.fi_ty_lower d).e_ir
                    | None -> default_expr ctx f.fi_ty_lower sp)) arm.ai_fields
           in
           ent (IR.EMakeVariant (i.ti_wire, arm.ai_tag, fields, sp)) i.ti_wire ty_lower
       | None ->
           diag ctx "SPADA-E-FIELD" "discriminated aggregate without discriminant" sp;
           ent (IR.EReject (i.ti_wire, "spada: bad aggregate", sp)) i.ti_wire ty_lower)
  | Some i when i.ti_kind = Array_ty ->
      let eln = Option.value i.ti_elem_lower ~default:"unknown" in
      let elem_entries =
        List.map (fun a -> lower_expr_expected ctx env eln a.arg_expr) q_args
      in
      let elem_wire = wire_ty_of ctx.ck eln in
      let rec cons = function
        | [] -> IR.EListNil (elem_wire, sp)
        | en :: rest -> IR.EListCons (en.e_ir, cons rest, sp)
      in
      ent (cons elem_entries) (wire_ty_of ctx.ck ty_lower) ty_lower
  | Some _ ->
      (match q_args with
       | [ a ] ->
           let ae = lower_expr ctx env a.arg_expr in
           ent ae.e_ir (wire_ty_of ctx.ck ty_lower) ty_lower
       | _ ->
           diag ctx "SPADA-E-TYPE" "qualified aggregate for scalar takes one component" sp;
           ent (IR.EReject (IR.TInt, "spada: bad aggregate", sp)) IR.TInt ty_lower)
  | None ->
      diag ctx "SPADA-E-UNKNOWN-TY" ("unknown type " ^ q_ty.tn_name) sp;
      ent (IR.EReject (IR.TOpaqueData, "spada: bad aggregate", sp)) IR.TOpaqueData ty_lower

let () =
  lower_binary_holder := lower_binary;
  lower_quant_holder := lower_quant;
  lower_attr_holder := lower_attr;
  lower_apply_holder := lower_apply;
  lower_qagg_holder := lower_qualified_agg

(* ---------- statements ---------- *)

let assigned_roots ctx stmts =
  let rec root_of e =
    match e.e_node with
    | E_name n -> [ lower_name n ]
    | E_field (b, _, _) -> root_of b
    | _ -> []
  and expr_out_roots e =
    (* [out]/[in out] actual roots of calls nested in [e]: a branch
       that only calls a procedure with an out actual must still
       join that variable at the merge, or the call's update is
       silently dropped from the continuation environment. *)
    let from_apply callee args =
      (match callee.e_node with
       | E_name n ->
           (match Hashtbl.find_opt ctx.ck.Ck.ck_subs (lower_name n) with
            | Some callee ->
                let filled = map_args callee.Ck.si_params args in
                List.concat_map
                  (fun (pn, _, m) ->
                    match m with
                    | Out | InOut ->
                        (match Hashtbl.find_opt filled (lower_name pn) with
                         | Some a -> root_of a.arg_expr
                         | None -> [])
                    | In -> [])
                  callee.Ck.si_params
            | None -> [])
       | _ -> [])
    in
    match e.e_node with
    | E_binary (_, a, b) -> expr_out_roots a @ expr_out_roots b
    | E_unary (_, x) -> expr_out_roots x
    | E_field (b, _, _) -> expr_out_roots b
    | E_apply (p, args) ->
        from_apply p args @ expr_out_roots p
        @ List.concat_map (fun a -> expr_out_roots a.arg_expr) args
    | E_if_expr (bs, els) ->
        List.concat_map (fun (c, v) -> expr_out_roots c @ expr_out_roots v) bs
        @ expr_out_roots els
    | E_quant q -> expr_out_roots q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        expr_out_roots m_expr
        @ List.concat_map
            (function
              | M_range (a, b) -> expr_out_roots a @ expr_out_roots b
              | M_expr c -> expr_out_roots c)
            m_choices
    | E_attr { at_base; _ } -> expr_out_roots at_base
    | E_case_expr { ce_scrut; ce_arms } ->
        expr_out_roots ce_scrut
        @ List.concat_map (fun (_, v, _) -> expr_out_roots v) ce_arms
    | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
        List.concat_map (fun a -> expr_out_roots a.arg_expr) q_args
    | _ -> []
  and go s =
    match s.s_node with
    | S_assign { target; value } -> root_of target @ expr_out_roots value
    | S_call e -> expr_out_roots e
    | S_return (Some e) -> expr_out_roots e
    | S_if { branches; else_body } ->
        List.concat_map (fun (c, b) -> expr_out_roots c @ List.concat_map go b) branches
        @ (match else_body with Some b -> List.concat_map go b | None -> [])
    | S_case { scrut; arms } ->
        expr_out_roots scrut
        @ List.concat_map (fun a -> List.concat_map go a.ca_body) arms
    | S_for_range { lo; hi; body; _ } ->
        expr_out_roots lo @ expr_out_roots hi @ List.concat_map go body
    | S_for_of { coll; body; _ } ->
        expr_out_roots coll @ List.concat_map go body
    | _ -> []
  in
  let all = List.concat_map go stmts in
  List.fold_left (fun acc x -> if List.mem x acc then acc else acc @ [ x ]) [] all

(* Phi-join pack for [S_if]/[S_case] fallthrough (same [SPADA_Join]
   record the loop lowerings use for their accumulators): each branch
   packs its modified variables once and the continuation is lowered
   exactly once over the join record.  The naive form duplicated the
   continuation into every branch, doubling emitted code per
   sequential [if ... Ok := False] and exploding compile time. *)
let join_ty_of ctx env mods =
  match mods with
  | [] -> IR.TUnit
  | _ ->
      IR.TRecord { name = "SPADA_Join"; constr_tag = 0; arity = IR.Exact_arity;
                   fields = List.map (fun m ->
                     let sty = (match env_find env m with Some en -> en.e_sty | None -> "integer") in
                     (m, wire_ty_of ctx.ck sty)) mods }

let build_join_of ctx sp env' mods join_ty =
  match mods with
  | [] -> IR.EUnit sp
  | _ ->
      IR.EMakeRecord (join_ty,
        List.map (fun m ->
          match env_find env' m with Some en -> en.e_ir | None -> default_expr ctx "integer" sp) mods, sp)

let rec stmts_contain_return ss =
  List.exists (fun s ->
    match s.s_node with
    | S_return _ -> true
    | S_if { branches; else_body } ->
        List.exists (fun (_, b) -> stmts_contain_return b) branches
        || (match else_body with Some b -> stmts_contain_return b | None -> false)
    | S_case { arms; _ } ->
        List.exists (fun a -> stmts_contain_return a.ca_body) arms
    | S_for_range { body; _ } | S_for_of { body; _ } ->
        stmts_contain_return body
    | _ -> false) ss

let env_of_join ctx env mods jv sp =
  List.fold_left (fun acc (idx, m) ->
    let sty = (match env_find env m with Some en -> en.e_sty | None -> "integer") in
    env_add acc m
      (ent (IR.EProject (IR.EVar (jv, sp), idx, sp)) (wire_ty_of ctx.ck sty) sty)
  ) env (List.mapi (fun i m -> (i, m)) mods)

let rec cc_cases_of si =
  match Ck.aspect_expr si.Ck.si_aspects "contract_cases" with
  | Some (A_named entries) ->
      let parsed =
        List.filter_map (fun (name, v, esp) ->
          match v with
          | A_expr e ->
              let (g, c) = Vc.split_cc_entry e in
              Some (lower_name name, g, c, esp)
          | _ -> None) entries
      in
      let real_guards =
        List.filter_map (fun (n, g, _, _) -> if n = "others" then None else Some g) parsed
      in
      List.map (fun (n, g, c, esp) ->
        if n = "others" then begin
          let neg =
            match real_guards with
            | [] -> mk_name_expr_spada "False" esp
            | g0 :: rest ->
                let disj = List.fold_left (fun a x -> mk_binary_spada "or else" a x) g0 rest in
                { disj with e_node = E_unary ("not", disj) }
          in
          (n, neg, c, esp)
        end else (n, g, c, esp)) parsed
  | _ -> []

and mk_name_expr_spada n sp : expr = { e_node = E_name n; e_span = sp }
and mk_binary_spada op l r : expr = { e_node = E_binary (op, l, r); e_span = l.e_span }

let cc_needed ctx si =
  ctx.guards_on
  && (ctx.mode = Vc.Audit
  || List.exists (fun v ->
       (v.Vc.vc_klass = Vc.CC_Disjoint || v.Vc.vc_klass = Vc.CC_Complete)
       && v.Vc.vc_sub = si.Ck.si_lower && v.Vc.vc_status = Vc.Unproved) ctx.report.Vc.vcs)

let collect_old_paths e =
  let acc = ref [] in
  let rec go e =
    (match e.e_node with
     | E_attr { at_base; at_attr; _ } when lower_name at_attr = "old" ->
         (match old_path_of_expr at_base with
          | Some p -> if not (List.mem p !acc) then acc := p :: !acc
          | None -> ())
     | _ -> ());
    match e.e_node with
    | E_binary (_, a, b) -> go a; go b
    | E_unary (_, x) -> go x
    | E_field (b, _, _) -> go b
    | E_apply (p, args) -> go p; List.iter (fun a -> go a.arg_expr) args
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> go c; go v) bs; go els
    | E_attr { at_base; _ } -> go at_base
    | E_quant q -> go q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        go m_expr; List.iter (function M_range (a, b) -> go a; go b | M_expr c -> go c) m_choices
    | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> go a.arg_expr) q_args
    | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut; List.iter (fun (_, v, _) -> go v) ce_arms
    | _ -> ()
  in
  go e;
  !acc

let expr_of_path path sp =
  let parts = String.split_on_char '.' path in
  match parts with
  | [] -> mk_name_expr_spada "True" sp
  | p0 :: rest ->
      List.fold_left (fun acc f ->
        { e_node = E_field (acc, f, sp); e_span = sp }) (mk_name_expr_spada p0 sp) rest

let old_safe ctx env path =
  (* bind only paths whose evaluation at entry cannot fault on a
     discriminant: bare params and record-typed fields *)
  let parts = String.split_on_char '.' path in
  match parts with
  | [ p ] -> env_find env p <> None
  | p :: _ ->
      (match env_find env p with
       | None -> false
       | Some en ->
           let rec ty_of sty fields =
             match fields with
             | [] -> true
             | f :: rest ->
                 (match type_info ctx sty with
                  | Some i when i.ti_kind = Record ->
                      (match List.find_opt (fun ff -> ff.fi_lower = f) i.ti_fields with
                       | Some ff -> ty_of ff.fi_ty_lower rest
                       | None -> false)
                  | _ -> false)
           in
           ty_of en.e_sty (List.tl parts))
  | [] -> false

let with_old_bindings ctx si env rest_fn =
  let contract_exprs =
    List.filter_map (fun n ->
      match Ck.aspect_expr si.Ck.si_aspects n with Some (A_expr e) -> Some e | _ -> None)
      [ "pre"; "post" ]
    @ List.map (fun (_, _, c, _) -> c) (cc_cases_of si)
    @ List.map (fun (_, g, _, _) -> g) (cc_cases_of si)
  in
  let needs =
    ctx.mode = Vc.Audit
    || List.exists (fun v ->
         v.Vc.vc_sub = si.Ck.si_lower
         && (v.Vc.vc_klass = Vc.Post || v.Vc.vc_klass = Vc.CC_Disjoint
             || v.Vc.vc_klass = Vc.CC_Complete || v.Vc.vc_klass = Vc.Pre)
         && v.Vc.vc_status = Vc.Unproved) ctx.report.Vc.vcs
  in
  if not needs then rest_fn env
  else begin
    let paths =
      List.concat_map collect_old_paths contract_exprs
      |> List.filter (fun pth -> old_safe ctx env pth)
    in
    let sp = si.Ck.si_spec_span in
    let (env', lets) =
      List.fold_left (fun (env_acc, lets) path ->
        let base_expr = expr_of_path path sp in
        let be = lower_expr ctx env_acc base_expr in
        let v = fresh ctx "old" in
        let en = ent (IR.EVar (v, sp)) be.e_ty be.e_sty in
        (env_add env_acc ("old:" ^ path) en, (v, be.e_ty, be.e_ir) :: lets)) (env, []) paths
    in
    let body = rest_fn env' in
    List.fold_left (fun acc (v, ty, ir) -> IR.ELet (v, ty, ir, acc, sp)) body lets
  end

let make_return_ir ctx si env ~result_en ~post_result_expr ~stmt_span =
  let ret_ty = fn_return_ty ctx si in
  let outs = List.filter (fun (_, _, m) -> m <> In) si.Ck.si_params in
  let base_ir =
    if outs <> [] || si.Ck.si_kind = `Procedure then begin
      let result_ir =
        if si.Ck.si_kind = `Function then result_en.e_ir else IR.EUnit stmt_span
      in
      let out_irs =
        List.map (fun (pn, pty, _) ->
          match env_find env (lower_name pn) with
          | Some en -> en.e_ir
          | None -> default_expr ctx pty stmt_span) outs
      in
      IR.EMakeRecord (ret_ty, result_ir :: out_irs, stmt_span)
    end else result_en.e_ir
  in
  let env_r = env_add env "result" result_en in
  let after_cc =
    if cc_needed ctx si then begin
      List.fold_left (fun rest (_, guard, conseq, esp) ->
        let g_en = lower_expr ctx env guard in
        let c_en = lower_expr ctx env_r conseq in
        ctx.emitted_exprs := conseq :: !(ctx.emitted_exprs);
        let u = fresh ctx "cc" in
        IR.EIf (g_en.e_ir,
          IR.ELet (u, IR.TUnit, IR.ERequire (c_en.e_ir, esp), rest, esp),
          rest, esp)) base_ir (cc_cases_of si)
    end else base_ir
  in
  (match Ck.aspect_expr si.Ck.si_aspects "post", post_result_expr with
   | Some (A_expr post), Some rexpr ->
       let key = Vc.post_key si.Ck.si_lower stmt_span in
       if emit_check ctx key then begin
         let goal = Vc.replace_result si.Ck.si_lower rexpr post in
         ctx.emitted_exprs := goal :: !(ctx.emitted_exprs);
         let cond_en = lower_expr ctx env_r goal in
         let u = fresh ctx "post" in
         IR.ELet (u, IR.TUnit, IR.ERequire (cond_en.e_ir, stmt_span), after_cc, stmt_span)
       end else after_cc
   | _ -> after_cc)

let rec lower_stmts ctx si ~ret_ty env stmts k =
  match stmts with
  | [] -> k env
  | s :: rest -> lower_stmt ctx si ~ret_ty env s (fun env' -> lower_stmts ctx si ~ret_ty env' rest k)

and lower_stmt ctx si ~ret_ty env s k =
  let sp = s.s_span in
  match s.s_node with
  | S_null -> k env
  | S_pragma _ -> k env
  | S_return None ->
      let den = ent (default_expr ctx
                       (Option.value si.Ck.si_return ~default:"boolean") sp)
                    (wire_ty_of ctx.ck (Option.value si.Ck.si_return ~default:"boolean"))
                    (Option.value si.Ck.si_return ~default:"boolean") in
      let rexpr =
        (* A bare return yields the default result [den], bound as
           [Result] in [make_return_ir]'s env -- not [True]. *)
        match si.Ck.si_kind with
        | `Function -> Some { e_node = E_name "Result"; e_span = sp }
        | `Procedure -> Some { e_node = E_name "True"; e_span = sp }
      in
      make_return_ir ctx si env ~result_en:den ~post_result_expr:rexpr ~stmt_span:sp
  | S_return (Some e) ->
      let ret_sty = Option.value si.Ck.si_return ~default:"unknown" in
      let ve = lower_expr_expected ctx env ret_sty e in
      let body_fn ven =
        make_return_ir ctx si env ~result_en:ven ~post_result_expr:(Some e) ~stmt_span:sp
      in
      if si.Ck.si_kind = `Function && ret_sty <> "unknown" then
        checked_let ctx env ret_sty ve e body_fn
      else body_fn ve
  | S_assign { target; value } ->
      let ve = lower_expr ctx env value in
      (match target.e_node with
       | E_name n ->
           let ln = lower_name n in
           let sty =
             match env_find env ln with
             | Some en -> en.e_sty
             | None ->
                 (match Hashtbl.find_opt ctx.ck.Ck.ck_consts ln with
                  | Some t -> t | None -> ve.e_sty)
           in
           let ve =
             if ve.e_sty = sty then ve
             else lower_expr_expected ctx env sty value
           in
           let v = fresh ctx ln in
           let wire = wire_ty_of ctx.ck sty in
           let env' = env_add env ln (ent (IR.EVar (v, sp)) wire sty) in
           let rest = wrap_boundary ctx env sty value (k env') in
           IR.ELet (v, wire, ve.e_ir, rest, sp)
       | E_field ({ e_node = E_name bn; _ }, fname, _) ->
           let bln = lower_name bn in
           (match env_find env bln with
            | None ->
                diag ctx "SPADA-E-NAME" ("unknown " ^ bn) sp;
                k env
            | Some ben ->
                let bty = ben.e_sty in
                let fl = lower_name fname in
                let fty = field_ty_of ctx bty fl in
                (match type_info ctx bty with
                 | Some i when i.ti_kind = Record ->
                     let fields =
                       List.mapi (fun idx f ->
                         if f.fi_lower = fl then ve.e_ir
                         else IR.EProject (ben.e_ir, idx, sp)) i.ti_fields
                     in
                     let nv = fresh ctx bln in
                     let env' = env_add env bln (ent (IR.EVar (nv, sp)) ben.e_ty bty) in
                     let rest = wrap_boundary ctx env fty value (k env') in
                     IR.ELet (nv, ben.e_ty, IR.EMakeRecord (ben.e_ty, fields, sp), rest, sp)
                 | _ ->
                     diag ctx "SPADA-E-REFUSE" "field assignment needs a record variable" sp;
                     k env))
       | _ -> diag ctx "SPADA-E-REFUSE" "unsupported assignment target" sp; k env)
  | S_if { branches; else_body } when
      not (List.exists stmts_contain_return
             (List.map snd branches
              @ (match else_body with Some b -> [ b ] | None -> []))) ->
      let bodies =
        List.map snd branches
        @ (match else_body with Some b -> [ b ] | None -> [])
      in
      let mods =
        List.sort_uniq String.compare (List.concat_map (assigned_roots ctx) bodies)
      in
      let join_ty = join_ty_of ctx env mods in
      let build env' = build_join_of ctx sp env' mods join_ty in
      let pack body =
        lower_stmts ctx si ~ret_ty env body (fun env' -> build env')
      in
      let else_ir =
        match else_body with
        | Some body -> pack body
        | None -> build env
      in
      let chain =
        List.fold_right (fun (c, body) rest ->
          let ce = lower_expr ctx env c in
          IR.EIf (ce.e_ir, pack body, rest, sp)) branches else_ir
      in
      let jv = fresh ctx "join" in
      let env_out = env_of_join ctx env mods jv sp in
      IR.ELet (jv, join_ty, chain, k env_out, sp)
  | S_if { branches; else_body } ->
      (* A branch returns: the continuation type is the validator
         result there, so the pack join cannot apply.  The naive
         form duplicates [k] only into fallthrough branches (return
         branches ignore it), which stays linear for the usual
         [if not C then return False] guards. *)
      let else_ir =
        match else_body with
        | Some body -> lower_stmts ctx si ~ret_ty env body k
        | None -> k env
      in
      List.fold_right (fun (c, body) rest ->
        let ce = lower_expr ctx env c in
        IR.EIf (ce.e_ir, lower_stmts ctx si ~ret_ty env body k, rest, sp)) branches else_ir
  | S_case { scrut; arms } when
      not (List.exists (fun a -> stmts_contain_return a.ca_body) arms) ->
      let se = lower_expr ctx env scrut in
      let sv = fresh ctx "case" in
      let senv = env_add env "__scrut" (ent (IR.EVar (sv, sp)) se.e_ty se.e_sty) in
      let scrut_var = (match env_find senv "__scrut" with Some en -> en | None -> se) in
      let others_body =
        List.find_opt (fun a -> List.exists (function C_others _ -> true | _ -> false) a.ca_choices) arms
      in
      let mods =
        List.sort_uniq String.compare
          (List.concat_map (fun a -> assigned_roots ctx a.ca_body) arms)
      in
      let join_ty = join_ty_of ctx env mods in
      let build env' = build_join_of ctx sp env' mods join_ty in
      let pack body =
        lower_stmts ctx si ~ret_ty senv body (fun env' -> build env')
      in
      let default_ir =
        match others_body with
        | Some a -> pack a.ca_body
        | None -> IR.EReject (join_ty, "spada: no case arm matches", sp)
      in
      let real_arms =
        List.filter (fun a -> not (List.exists (function C_others _ -> true | _ -> false) a.ca_choices)) arms
      in
      let folded =
        List.fold_right (fun a rest ->
          let cond =
            let one = function
              | C_lit (n, nsp) ->
                  let le = case_lit_entry ctx senv se.e_sty n nsp in
                  IR.EBinop (IR.Eq, scrut_var.e_ir, le.e_ir, sp)
              | C_range (lo, hi) ->
                  let loe = lower_expr ctx senv lo and hie = lower_expr ctx senv hi in
                  IR.EBinop (IR.And,
                    IR.EBinop (IR.Lte, loe.e_ir, scrut_var.e_ir, sp),
                    IR.EBinop (IR.Lte, scrut_var.e_ir, hie.e_ir, sp), sp)
              | C_others _ -> IR.EBool (true, sp)
            in
            (match List.map one a.ca_choices with
             | [] -> IR.EBool (false, sp)
             | c :: cs -> List.fold_left (fun acc x -> IR.EBinop (IR.Or, acc, x, sp)) c cs)
          in
          IR.EIf (cond, pack a.ca_body, rest, sp)) real_arms default_ir
      in
      let jv = fresh ctx "join" in
      let env_out = env_of_join ctx env mods jv sp in
      IR.ELet (sv, se.e_ty, se.e_ir,
        IR.ELet (jv, join_ty, folded, k env_out, sp), sp)
  | S_case { scrut; arms } ->
      let se = lower_expr ctx env scrut in
      let sv = fresh ctx "case" in
      let senv = env_add env "__scrut" (ent (IR.EVar (sv, sp)) se.e_ty se.e_sty) in
      let scrut_var = (match env_find senv "__scrut" with Some en -> en | None -> se) in
      let others_body =
        List.find_opt (fun a -> List.exists (function C_others _ -> true | _ -> false) a.ca_choices) arms
      in
      let default_ir =
        match others_body with
        | Some a -> lower_stmts ctx si ~ret_ty senv a.ca_body k
        | None -> IR.EReject (ret_ty, "spada: no case arm matches", sp)
      in
      let real_arms =
        List.filter (fun a -> not (List.exists (function C_others _ -> true | _ -> false) a.ca_choices)) arms
      in
      let folded =
        List.fold_right (fun a rest ->
          let cond =
            let one = function
              | C_lit (n, nsp) ->
                  let le = case_lit_entry ctx senv se.e_sty n nsp in
                  IR.EBinop (IR.Eq, scrut_var.e_ir, le.e_ir, sp)
              | C_range (lo, hi) ->
                  let loe = lower_expr ctx senv lo and hie = lower_expr ctx senv hi in
                  IR.EBinop (IR.And,
                    IR.EBinop (IR.Lte, loe.e_ir, scrut_var.e_ir, sp),
                    IR.EBinop (IR.Lte, scrut_var.e_ir, hie.e_ir, sp), sp)
              | C_others _ -> IR.EBool (true, sp)
            in
            (match List.map one a.ca_choices with
             | [] -> IR.EBool (false, sp)
             | c :: cs -> List.fold_left (fun acc x -> IR.EBinop (IR.Or, acc, x, sp)) c cs)
          in
          IR.EIf (cond, lower_stmts ctx si ~ret_ty senv a.ca_body k, rest, sp)) real_arms default_ir
      in
      IR.ELet (sv, se.e_ty, se.e_ir, folded, sp)
  | S_for_range { var; var_span = _; lo; hi; body; reverse } ->
      lower_for_range ctx si ~ret_ty env var lo hi body reverse sp k
  | S_for_of { var; coll; body; _ } ->
      lower_for_of ctx si ~ret_ty env var coll body sp k
  | S_call e -> lower_call_stmt ctx si ~ret_ty env e sp k

and lower_for_range ctx si ~ret_ty env var lo hi body reverse sp k =
  ignore ret_ty;
  let loe = lower_expr ctx env lo and hie = lower_expr ctx env hi in
  let mods = List.filter (fun m -> m <> lower_name var) (assigned_roots ctx body) in
  let env1 =
    List.fold_left (fun acc m ->
      if env_find acc m <> None then acc
      else
        let sty = match env_find env m with Some en -> en.e_sty | None -> "integer" in
        env_add acc m (ent (default_expr ctx sty sp) (wire_ty_of ctx.ck sty) sty)) env mods
  in
  let join_ty =
    match mods with
    | [] -> IR.TUnit
    | _ ->
        IR.TRecord { name = "SPADA_Join"; constr_tag = 0; arity = IR.Exact_arity;
                     fields = List.map (fun m ->
                       let sty = (match env_find env1 m with Some en -> en.e_sty | None -> "integer") in
                       (m, wire_ty_of ctx.ck sty)) mods }
  in
  let build_join env' =
    match mods with
    | [] -> IR.EUnit sp
    | _ ->
        IR.EMakeRecord (join_ty,
          List.map (fun m ->
            match env_find env' m with Some en -> en.e_ir | None -> default_expr ctx "integer" sp) mods, sp)
  in
  let acc = fresh ctx "acc" and ix = fresh ctx "ix" in
  let var_ty = loe.e_sty in
  let body_env =
    (* [reverse] iterates Hi down to Lo: the ascending EForRange
       counter [ix] runs 0..(Hi-Lo) and the loop variable seen by
       the body is [Hi - ix] (forward loops see [ix] directly,
       where the range itself starts at Lo via for_lo). *)
    let var_ir =
      if reverse then
        IR.EBinop (IR.Sub, hie.e_ir, IR.EVar (ix, sp), sp)
      else IR.EVar (ix, sp)
    in
    let e0 = env_add env1 (lower_name var) (ent var_ir IR.TInt var_ty) in
    if mods = [] then e0
    else
      List.fold_left (fun acc_env (idx, m) ->
        let sty = (match env_find env1 m with Some en -> en.e_sty | None -> "integer") in
        env_add acc_env m
          (ent (IR.EProject (IR.EVar (acc, sp), idx, sp)) (wire_ty_of ctx.ck sty) sty)
      ) e0 (List.mapi (fun i m -> (i, m)) mods)
  in
  let invs = loop_invariants body in
  let body_ir0 =
    lower_stmts ctx si ~ret_ty:join_ty body_env body (fun env' -> build_join env')
  in
  let body_ir =
    List.fold_left (fun rest (a, sspan) ->
      if emit_check ctx (Vc.loop_inv_key sspan) then begin
        ctx.emitted_exprs := a :: !(ctx.emitted_exprs);
        let cond = (lower_expr ctx body_env a).e_ir in
        let u = fresh ctx "inv" in
        IR.ELet (u, IR.TUnit, IR.ERequire (cond, sspan), rest, sspan)
      end else rest) body_ir0 invs
  in
  let loop_ir =
    if reverse then
      IR.EForRange
        ({ IR.for_lo = IR.EInt (Z.zero, sp);
           for_hi = IR.EBinop (IR.Add,
             IR.EBinop (IR.Sub, hie.e_ir, loe.e_ir, sp),
             IR.EInt (Z.one, sp), sp);
           for_bound = for_bound_of ctx lo hi sp;
           for_acc_ty = join_ty; for_acc_init = build_join env1;
           for_acc = acc; for_index = ix; for_stop = None; for_body = body_ir }, sp)
    else
      IR.EForRange
        ({ IR.for_lo = loe.e_ir;
           for_hi = IR.EBinop (IR.Add, hie.e_ir, IR.EInt (Z.one, sp), sp);
           for_bound = for_bound_of ctx lo hi sp;
           for_acc_ty = join_ty; for_acc_init = build_join env1;
           for_acc = acc; for_index = ix; for_stop = None; for_body = body_ir }, sp)
  in
  let loop_ir =
    List.fold_left (fun rest (a, sspan) ->
      if emit_check ctx (Vc.loop_inv_key sspan)
         && not (mentions_name a (lower_name var)) then begin
        let cond = (lower_expr ctx env1 a).e_ir in
        let u = fresh ctx "inv0" in
        IR.ELet (u, IR.TUnit, IR.ERequire (cond, sspan), rest, sspan)
      end else rest) loop_ir invs
  in
  let jv = fresh ctx "join" in
  let env_out =
    if mods = [] then env1
    else
      List.fold_left (fun acc_env (idx, m) ->
        let sty = (match env_find env1 m with Some en -> en.e_sty | None -> "integer") in
        env_add acc_env m
          (ent (IR.EProject (IR.EVar (jv, sp), idx, sp)) (wire_ty_of ctx.ck sty) sty)
      ) env1 (List.mapi (fun i m -> (i, m)) mods)
  in
  let exit_ir =
    List.fold_left (fun rest (a, sspan) ->
      if emit_check ctx (Vc.loop_inv_key sspan)
         && not (mentions_name a (lower_name var)) then begin
        ctx.emitted_exprs := a :: !(ctx.emitted_exprs);
        let cond = (lower_expr ctx env_out a).e_ir in
        let u = fresh ctx "invx" in
        IR.ELet (u, IR.TUnit, IR.ERequire (cond, sspan), rest, sspan)
      end else rest) (k env_out) invs
  in
  IR.ELet (jv, join_ty, loop_ir, exit_ir, sp)

and lower_for_of ctx si ~ret_ty env var coll body sp k =
  ignore ret_ty;
  let (coll_ir, elem_sty, elem_ty) =
    match coll.e_node with
    | E_name n ->
        let ln = lower_name n in
        (match collection_of_atom ln with
         | Some c ->
             note_reads ctx [ ln ];
             let sty = match atom_type_lower ln with Some t -> t | None -> "unknown" in
             (c, sty, IR.collection_elem_ty c)
         | None ->
             let ce = lower_expr ctx env coll in
             (IR.UserList ce.e_ir, elem_sty_of_entry ce, elem_ty_of_entry ce))
    | _ ->
        let ce = lower_expr ctx env coll in
        (IR.UserList ce.e_ir, elem_sty_of_entry ce, elem_ty_of_entry ce)
  in
  let mods = List.filter (fun m -> m <> lower_name var) (assigned_roots ctx body) in
  let env1 =
    List.fold_left (fun acc m ->
      if env_find acc m <> None then acc
      else
        let sty = match env_find env m with Some en -> en.e_sty | None -> "integer" in
        env_add acc m (ent (default_expr ctx sty sp) (wire_ty_of ctx.ck sty) sty)) env mods
  in
  let join_ty =
    match mods with
    | [] -> IR.TUnit
    | _ ->
        IR.TRecord { name = "SPADA_Join"; constr_tag = 0; arity = IR.Exact_arity;
                     fields = List.map (fun m ->
                       let sty = (match env_find env1 m with Some en -> en.e_sty | None -> "integer") in
                       (m, wire_ty_of ctx.ck sty)) mods }
  in
  let build_join env' =
    match mods with
    | [] -> IR.EUnit sp
    | _ ->
        IR.EMakeRecord (join_ty,
          List.map (fun m ->
            match env_find env' m with Some en -> en.e_ir | None -> default_expr ctx "integer" sp) mods, sp)
  in
  let acc = fresh ctx "acc" and el = fresh ctx "el" and ix = fresh ctx "ix" in
  let body_env =
    let e0 = env_add env1 (lower_name var) (ent (IR.EVar (el, sp)) elem_ty elem_sty) in
    if mods = [] then e0
    else
      List.fold_left (fun acc_env (idx, m) ->
        let sty = (match env_find env1 m with Some en -> en.e_sty | None -> "integer") in
        env_add acc_env m
          (ent (IR.EProject (IR.EVar (acc, sp), idx, sp)) (wire_ty_of ctx.ck sty) sty)
      ) e0 (List.mapi (fun i m -> (i, m)) mods)
  in
  let invs = loop_invariants body in
  let body_ir0 =
    lower_stmts ctx si ~ret_ty:join_ty body_env body (fun env' -> build_join env')
  in
  let body_ir =
    List.fold_left (fun rest (a, sspan) ->
      if emit_check ctx (Vc.loop_inv_key sspan) then begin
        ctx.emitted_exprs := a :: !(ctx.emitted_exprs);
        let cond = (lower_expr ctx body_env a).e_ir in
        let u = fresh ctx "inv" in
        IR.ELet (u, IR.TUnit, IR.ERequire (cond, sspan), rest, sspan)
      end else rest) body_ir0 invs
  in
  let fold_ir =
    IR.EFold
      ({ IR.fold_coll = coll_ir; fold_acc_ty = join_ty;
         fold_acc_init = build_join env1; fold_acc = acc;
         fold_elem = el; fold_index = ix; fold_pred = None;
         fold_body = body_ir }, sp)
  in
  let fold_ir =
    List.fold_left (fun rest (a, sspan) ->
      if emit_check ctx (Vc.loop_inv_key sspan)
         && not (mentions_name a (lower_name var)) then begin
        let cond = (lower_expr ctx env1 a).e_ir in
        let u = fresh ctx "inv0" in
        IR.ELet (u, IR.TUnit, IR.ERequire (cond, sspan), rest, sspan)
      end else rest) fold_ir invs
  in
  let jv = fresh ctx "join" in
  let env_out =
    if mods = [] then env1
    else
      List.fold_left (fun acc_env (idx, m) ->
        let sty = (match env_find env1 m with Some en -> en.e_sty | None -> "integer") in
        env_add acc_env m
          (ent (IR.EProject (IR.EVar (jv, sp), idx, sp)) (wire_ty_of ctx.ck sty) sty)
      ) env1 (List.mapi (fun i m -> (i, m)) mods)
  in
  let exit_ir =
    List.fold_left (fun rest (a, sspan) ->
      if emit_check ctx (Vc.loop_inv_key sspan)
         && not (mentions_name a (lower_name var)) then begin
        ctx.emitted_exprs := a :: !(ctx.emitted_exprs);
        let cond = (lower_expr ctx env_out a).e_ir in
        let u = fresh ctx "invx" in
        IR.ELet (u, IR.TUnit, IR.ERequire (cond, sspan), rest, sspan)
      end else rest) (k env_out) invs
  in
  IR.ELet (jv, join_ty, fold_ir, exit_ir, sp)

and loop_invariants body =
  List.concat_map (fun s ->
    match s.s_node with
    | S_pragma (name, args, _) when lower_name name = "loop_invariant" ->
        List.map (fun a -> (a, s.s_span)) args
    | _ -> []) body

and mentions_name e ln =
  List.mem ln (expr_names e)

and lower_call_stmt ctx _si ~ret_ty env e sp k =
  ignore ret_ty;
  match e.e_node with
  | E_apply (prefix, args) ->
      (match prefix.e_node with
       | E_name n ->
           let ln = lower_name n in
           (match Hashtbl.find_opt ctx.ck.Ck.ck_subs ln with
            | Some callee when not callee.Ck.si_ghost ->
                let call_en = lower_user_call ctx env callee args e in
                let outs = List.filter (fun (_, _, m) -> m <> In) callee.Ck.si_params in
                if outs = [] && callee.Ck.si_kind = `Function then begin
                  let u = fresh ctx "callret" in
                  IR.ELet (u, call_en.e_ty, call_en.e_ir, k env, sp)
                end else begin
                  let cv = fresh ctx "callrec" in
                  let filled = map_args callee.Ck.si_params args in
                  let (env', lets) =
                    List.fold_left (fun (acc_env, lets) (idx, (pn, _pty, _m)) ->
                      match Hashtbl.find_opt filled (lower_name pn) with
                      | None -> (acc_env, lets)
                      | Some a ->
                          (match a.arg_expr.e_node with
                           | E_name rn ->
                               let rln = lower_name rn in
                               let sty = match env_find acc_env rln with Some en -> en.e_sty | None -> "unknown" in
                               let proj = ent (IR.EProject (IR.EVar (cv, sp), idx + 1, sp))
                                                (wire_ty_of ctx.ck sty) sty in
                               (env_add acc_env rln proj, lets)
                           | E_field ({ e_node = E_name bn; _ }, fname, _) ->
                               let bln = lower_name bn in
                               let fl = lower_name fname in
                               (match env_find acc_env bln with
                                | Some ben ->
                                    (match type_info ctx ben.e_sty with
                                     | Some i when i.ti_kind = Record ->
                                         let val_ir = IR.EProject (IR.EVar (cv, sp), idx + 1, sp) in
                                         let fields =
                                           List.mapi (fun j f ->
                                             if f.fi_lower = fl then val_ir
                                             else IR.EProject (ben.e_ir, j, sp)) i.ti_fields
                                         in
                                         let nv = fresh ctx bln in
                                         (env_add acc_env bln (ent (IR.EVar (nv, sp)) ben.e_ty ben.e_sty),
                                          lets @ [ (nv, ben.e_ty, IR.EMakeRecord (ben.e_ty, fields, sp)) ])
                                     | _ -> (acc_env, lets))
                                | None -> (acc_env, lets))
                           | _ -> (acc_env, lets))) (env, [])
                      (List.mapi (fun i x -> (i, x)) outs)
                  in
                  let rest = k env' in
                  let rest =
                    List.fold_right (fun (nv, ty, ir) acc -> IR.ELet (nv, ty, ir, acc, sp)) lets rest
                  in
                  IR.ELet (cv, call_en.e_ty, call_en.e_ir, rest, sp)
                end
            | _ ->
                let en = lower_expr ctx env e in
                let u = fresh ctx "callret" in
                IR.ELet (u, en.e_ty, en.e_ir, k env, sp))
       | _ ->
           let en = lower_expr ctx env e in
           let u = fresh ctx "callret" in
           IR.ELet (u, en.e_ty, en.e_ir, k env, sp))
  | _ ->
      diag ctx "SPADA-E-TYPE" "statement is not a call" sp;
      k env

(* ---------- function building ---------- *)

let decls_wrap ctx env decls rest_fn =
  let rec go env decls =
    match decls with
    | [] -> rest_fn env
    | d :: rest ->
        (match d with
         | Var_decl { v_names; v_ty; v_init; v_span } ->
             let ty = lower_name v_ty.tn_name in
             let sp = v_span in
             let wire = wire_ty_of ctx.ck ty in
             let rec go_names env names =
               match names with
               | [] -> go env rest
               | n :: ns ->
                   let ln = lower_name n in
                   (match v_init with
                    | Some init ->
                        let ie = lower_expr_expected ctx env ty init in
                        let v = fresh ctx ln in
                        let env' = env_add env ln (ent (IR.EVar (v, sp)) wire ty) in
                        let checked =
                          wrap_boundary ctx env ty init (go_names env' ns)
                        in
                        IR.ELet (v, wire, ie.e_ir, checked, sp)
                    | None ->
                        let env' = env_add env ln
                            (ent (default_expr ctx ty sp) wire ty) in
                        go_names env' ns)
             in
             go_names env v_names
         | Const_decl { c_names; c_ty; c_init; c_span } ->
             let sty =
               match c_ty with
               | Some tn -> lower_name tn.tn_name
               | None -> (lower_expr ctx env c_init).e_sty
             in
             let ie = lower_expr_expected ctx env sty c_init in
             let env' =
               List.fold_left (fun acc n ->
                 env_add acc (lower_name n) (ent ie.e_ir (wire_ty_of ctx.ck sty) sty)) env c_names
             in
             let rest = wrap_boundary ctx env sty c_init (go env' rest) in
             ignore c_span;
             rest
         | _ -> go env rest)
  in
  go env decls

let build_fn ctx si =
  let name = fn_name_of si in
  match Hashtbl.find_opt ctx.built_fns name with
  | Some d when not (Hashtbl.mem ctx.building name) -> d
  | Some d -> d
  | None ->
      let sp = si.Ck.si_spec_span in
      let placeholder =
        { IR.fn_name = name; fn_params = [];
          fn_return = fn_return_ty ctx si;
          fn_body = IR.EReject (fn_return_ty ctx si, "spada: cyclic helper", sp);
          fn_span = sp }
      in
      Hashtbl.replace ctx.built_fns name placeholder;
      Hashtbl.replace ctx.building name true;
      let saved_cur = !(ctx.cur_sub) in
      ctx.cur_sub := si.Ck.si_lower;
      let ir_params =
        List.map (fun (pn, pty, _) ->
          (fresh ctx (lower_name pn), wire_ty_of ctx.ck pty)) si.Ck.si_params
      in
      let env0 =
        List.fold_left (fun acc ((pn, pty, mode), (v, wire)) ->
          ignore mode;
          env_add acc (lower_name pn) (ent (IR.EVar (v, sp)) wire pty))
          [] (List.combine si.Ck.si_params ir_params)
      in
      let env0 =
        List.fold_left (fun acc (pn, pty, mode) ->
          if mode = Out then
            env_add acc (lower_name pn)
              (ent (default_expr ctx pty sp) (wire_ty_of ctx.ck pty) pty)
          else acc) env0 si.Ck.si_params
      in
      let ret_ty = fn_return_ty ctx si in
      let body_ir =
        with_old_bindings ctx si env0 (fun env0' ->
          (match si.Ck.si_body with
           | None -> IR.EReject (ret_ty, "spada: missing body", sp)
           | Some body_sub ->
               let pre_wrapped rest =
                 match Ck.aspect_expr si.Ck.si_aspects "pre" with
                 | Some (A_expr pre) ->
                     let key = Vc.pre_key si.Ck.si_lower !(ctx.cur_sub) in
                     ignore key;
                     let ekey = Vc.pre_key si.Ck.si_lower si.Ck.si_lower in
                     if emit_check ctx ekey
                        || emit_check ctx key then begin
                       ctx.emitted_exprs := pre :: !(ctx.emitted_exprs);
                       let cond = (lower_expr ctx env0' pre).e_ir in
                       let u = fresh ctx "pre" in
                       IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)
                     end else rest
                 | _ -> rest
               in
               let core =
                 decls_wrap ctx env0' body_sub.sp_decls (fun env1 ->
                   match body_sub.sp_body with
                   | Some stmts ->
                       lower_stmts ctx si ~ret_ty env1 stmts
                         (fun env2 ->
                            let den =
                              match si.Ck.si_return with
                              | Some r ->
                                  ent (default_expr ctx r sp) (wire_ty_of ctx.ck r) r
                              | None ->
                                  ent (IR.EUnit sp) IR.TUnit "unknown"
                            in
                            (* Fallthrough returns the default
                               result: check Post there too, modelling
                               Fn'Result by the [Result] binding (the
                               default just computed) for functions
                               and by [True] for procedures.  The
                               span is the spec span, matching the
                               VC fallthrough post_key. *)
                            let rexpr =
                              match si.Ck.si_kind with
                              | `Function ->
                                  Some { e_node = E_name "Result"; e_span = sp }
                              | `Procedure ->
                                  Some { e_node = E_name "True"; e_span = sp }
                            in
                            make_return_ir ctx si env2 ~result_en:den
                              ~post_result_expr:rexpr ~stmt_span:sp)
                   | None -> IR.EReject (ret_ty, "spada: missing body", sp))
               in
               pre_wrapped core))
      in
      let decl =
        { IR.fn_name = name; fn_params = ir_params; fn_return = ret_ty;
          fn_body = body_ir; fn_span = sp }
      in
      Hashtbl.replace ctx.built_fns name decl;
      Hashtbl.remove ctx.building name;
      ctx.cur_sub := saved_cur;
      decl

let () = build_fn_holder := build_fn

(* ---------- deep ingress validation ---------- *)

let cc_entry_wrap ctx si env rest =
  if cc_needed ctx si then begin
    let cases = cc_cases_of si in
    if cases = [] then rest
    else begin
      let terms =
        List.map (fun (_, guard, _, esp) ->
          let g = (lower_expr ctx env guard).e_ir in
          ctx.emitted_exprs := guard :: !(ctx.emitted_exprs);
          IR.EIf (g, IR.EInt (Z.one, esp), IR.EInt (Z.zero, esp), esp)) cases
      in
      let sum =
        List.fold_left (fun acc t -> IR.EBinop (IR.Add, acc, t, si.Ck.si_spec_span)) (IR.EInt (Z.zero, si.Ck.si_spec_span)) terms
      in
      let cond = IR.EBinop (IR.Eq, sum, IR.EInt (Z.one, si.Ck.si_spec_span), si.Ck.si_spec_span) in
      let u = fresh ctx "ccentry" in
      IR.ELet (u, IR.TUnit, IR.ERequire (cond, si.Ck.si_spec_span), rest, si.Ck.si_spec_span)
    end
  end else rest

(* ---------- program assembly ---------- *)

let mk_ctx ?(guards_on = true) ck report mode entry_sub =
  { ck; report; mode; counter = ref 0;
    const_cache = Hashtbl.create 8; emitted_exprs = ref [];
    diags = ref []; built_fns = Hashtbl.create 16;
    building = Hashtbl.create 8; entry_sub; reads = ref [];
    cur_sub = ref entry_sub; guards_on;
    datum_var = ref None; redeemer_var = ref None }

let find_entry_sub ck =
  let found = ref None in
  Hashtbl.iter (fun _ si -> if is_entry_sub si then found := Some si) ck.Ck.ck_subs;
  !found

let build_program ctx =
  let ck = ctx.ck in
  match find_entry_sub ck with
  | None ->
      diag ctx "SPADA-E-PURPOSE" "no Validator_Entry found" ck.Ck.ck_pkg.pkg_span;
      None
  | Some entry_si ->
      let purpose = purpose_of_sub entry_si in
      let sp0 = ck.Ck.ck_pkg.pkg_span in
      ctx.cur_sub := entry_si.Ck.si_lower;
      let (datum_p, redeemer_p) = Vc.validator_params entry_si in
      (* Bind datum/redeemer once: entries below read the variables,
         and [core] is wrapped in the defining lets at the end.  The
         previous form stored the raw [EDatum]/[ERedeemer] node in
         the env, so every field access re-emitted the full decode. *)
      let datum_var = fresh ctx "datum" and redeemer_var = fresh ctx "redeemer" in
      ctx.datum_var := Some datum_var;
      ctx.redeemer_var := Some redeemer_var;
      let env0 =
        List.fold_left (fun acc (pn, pty, _m) ->
          let pl = lower_name pn in
          let wire = wire_ty_of ck pty in
          let en =
            if Some pn = datum_p && purpose = Some SC.Spending then
              ent (IR.EVar (datum_var, sp0)) wire pty
            else if Some pn = redeemer_p then
              ent (IR.EVar (redeemer_var, sp0)) wire pty
            else
              ent (default_expr ctx pty sp0) wire pty
          in
          env_add acc pl en) [] entry_si.Ck.si_params
      in
      let ret_wire =
        match entry_si.Ck.si_return with
        | Some r -> wire_ty_of ck r
        | None -> IR.TUnit
      in
      let body_sub =
        match entry_si.Ck.si_body with
        | Some b -> b
        | None ->
            { sp_kind = entry_si.Ck.si_kind; sp_name = entry_si.Ck.si_name;
              sp_params = [];
              sp_return = (match entry_si.Ck.si_return with
                           | Some r -> Some { tn_name = r; tn_span = sp0 }
                           | None -> None);
              sp_aspects = []; sp_span = sp0; sp_decls = [];
              sp_body = Some []; sp_end_name = None }
      in
      let core =
        with_old_bindings ctx entry_si env0 (fun env0' ->
          decls_wrap ctx env0' body_sub.sp_decls (fun env1 ->
            match body_sub.sp_body with
            | Some stmts ->
                let result_ir =
                  lower_stmts ctx entry_si ~ret_ty:ret_wire env1 stmts
                    (fun _env2 -> IR.EReject (ret_wire, "spada: validator fell through", sp0))
                in
                (match entry_si.Ck.si_kind with
                 | `Function ->
                     let rv = fresh ctx "vres" in
                     IR.ELet (rv, ret_wire, result_ir,
                       IR.ERequire (IR.EVar (rv, sp0), sp0), sp0)
                 | `Procedure -> result_ir)
            | None -> IR.EReject (IR.TUnit, "spada: missing body", sp0)))
      in
      let core = cc_entry_wrap ctx entry_si env0 core in
      let core =
        match Ck.aspect_expr entry_si.Ck.si_aspects "pre" with
        | Some (A_expr pre) ->
            let key = Vc.pre_key entry_si.Ck.si_lower "entry" in
            if emit_check ctx key then begin
              ctx.emitted_exprs := pre :: !(ctx.emitted_exprs);
              let cond = (lower_expr ctx env0 pre).e_ir in
              let u = fresh ctx "pre" in
              IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp0), core, sp0)
            end else core
        | _ -> core
      in
      let core =
        let do_param rest pn_opt =
          match pn_opt with
          | None -> rest
          | Some pn ->
              let pl = lower_name pn in
              let pty =
                match List.find_opt (fun (n, _, _) -> lower_name n = pl) entry_si.Ck.si_params with
                | Some (_, t, _) -> t | None -> "unknown"
              in
              ingress_wrap ctx env0 entry_si ~param_lower:pl ~ty_lower:pty
                ~field_expr:(mk_name_expr_spada pn sp0) ~path:pl ~rest ~depth:0
        in
        let core = do_param core datum_p in
        let core = do_param core redeemer_p in
        let bind_param core pn_opt var mk =
          match pn_opt with
          | None -> core
          | Some pn ->
              let pl = lower_name pn in
              let pty =
                match List.find_opt (fun (n, _, _) -> lower_name n = pl) entry_si.Ck.si_params with
                | Some (_, t, _) -> t | None -> "unknown"
              in
              let wire = wire_ty_of ck pty in
              IR.ELet (var, wire, mk wire, core, sp0)
        in
        let core =
          if purpose = Some SC.Spending then
            bind_param core datum_p datum_var (fun wire -> IR.EDatum (wire, sp0))
          else core
        in
        bind_param core redeemer_p redeemer_var (fun wire -> IR.ERedeemer (wire, sp0))
      in
      let fns = Hashtbl.fold (fun _ d acc -> d :: acc) ctx.built_fns [] in
      let fns = List.sort (fun a b -> String.compare a.IR.fn_name b.IR.fn_name) fns in
      Some
        { IR.prog_name = ck.Ck.ck_pkg.pkg_name; language_id = Some "spada";
          purpose; script_params = [];
          check_policy =
            (if ctx.guards_on then IR.Strict_lengths else IR.Lenient_lengths);
          source_path = ck.Ck.ck_pkg.pkg_span.filename; fns; body = core }

let atom_txinfo_index = function
  | "tx_inputs" -> Some 0
  | "tx_ref_inputs" -> Some 1
  | "tx_outputs" -> Some 2
  | "tx_fee" -> Some 3
  | "tx_mint" -> Some 4
  | "tx_certs" -> Some 5
  | "tx_withdrawals" -> Some 6
  | "tx_validity_range" -> Some 7
  | "tx_signatories" -> Some 8
  | "tx_redeemers" -> Some 9
  | "tx_datums" -> Some 10
  | "tx_id" -> Some 11
  | "tx_votes" -> Some 12
  | "tx_proposals" -> Some 13
  | "own_script_hash" -> Some 0
  | _ -> None

let expected_of_reads reads =
  let idxs =
    List.filter_map (fun r -> atom_txinfo_index r) reads
    |> List.sort_uniq compare
  in
  idxs

let program_of_ck ?guards_on mode report ck =
  let entry_sub =
    match find_entry_sub ck with Some si -> si.Ck.si_lower | None -> ""
  in
  let ctx = mk_ctx ?guards_on ck report mode entry_sub in
  match build_program ctx with
  | None -> Error (List.rev !(ctx.diags))
  | Some prog ->
      let validate_diags =
        match IR.validate prog with Ok () -> [] | Error ds -> ds
      in
      let expected = expected_of_reads !(ctx.reads) in
      let needed = Cabol_backend.Cardano_ir_lower.needed_txinfo_fields prog in
      let xcheck_diags =
        if expected = needed then [] else
          [ D.error ~code:"SPADA-E-FLOW-XCHECK"
              ~message:(Printf.sprintf
                          "needed_txinfo_fields cross-check failed: backend=%s expected=%s"
                          (String.concat "," (List.map string_of_int needed))
                          (String.concat "," (List.map string_of_int expected)))
              ~primary:ck.Ck.ck_pkg.pkg_span ~origin:D.Typing ~language_id:"spada" () ]
      in
      let all = List.rev !(ctx.diags) @ validate_diags @ xcheck_diags in
      if D.has_error all then Error all
      else Ok prog

let expected_txinfo_fields mode report ck =
  let entry_sub =
    match find_entry_sub ck with Some si -> si.Ck.si_lower | None -> ""
  in
  let ctx = mk_ctx ck report mode entry_sub in
  (match build_program ctx with
   | Some _ -> expected_of_reads !(ctx.reads)
   | None -> [])

let compile_ck mode report ?requested_optimization ?debug_labels ?cabol_checks
    ?(source_path = "") ck =
  ignore source_path;
  let guards_on =
    Option.fold ~none:true
      ~some:(fun cp -> cp.Cabol_common.Check_policy.fault_guards)
      cabol_checks
  in
  match program_of_ck ~guards_on mode report ck with
  | Error ds -> Error ds
  | Ok prog ->
      let level =
        Option.value requested_optimization
          ~default:Cabol_common.Optimization_level.default
      in
      let cabol_checks =
        Option.map (Cabol_common.Check_policy.with_d2_for_level level) cabol_checks
      in
      (* An all-on policy forwards as [None]: the backend keeps its
         default (slimmer) preamble bytes, matching the Pascard
         route.  Any suppressed class forwards the explicit policy. *)
      let cabol_checks =
        match cabol_checks with
        | Some cp when cp.Cabol_common.Check_policy.suppressed = [] -> None
        | x -> x
      in
      let config =
        { (Cabol_backend.Backend_config.default ()) with
          Cabol_backend.Backend_config.language_id = "spada" }
      in
      (match
         Cabol_backend.Cardano_ir_lower.compile ?requested_optimization ?debug_labels
           ?cabol_checks config prog with
       | Ok outcome -> Ok outcome
       | Error ds -> Error ds)

let compile_source ?mode ?checked_all ?requested_optimization ?debug_labels
    ?cabol_checks ~path source =
  let mode = Vc.effective_mode ~checked_all:(Option.value checked_all ~default:false)
               (Option.value mode ~default:Vc.Erase_proven) in
  let (check_ds, ck_opt) = Ck.check_source ~path source in
  match ck_opt with
  | None -> Error check_ds
  | Some ck ->
      let flow_ds =
        if D.has_error check_ds then [] else Spada_flow.check_flow ck
      in
      let report = Vc.generate_and_prove ck in
      let mode_ds = Vc.mode_diags mode report in
      let all_pre = check_ds @ flow_ds @ report.Vc.diags @ mode_ds in
      if D.has_error all_pre then Error all_pre
      else
        (match compile_ck mode report ?requested_optimization ?debug_labels
                 ?cabol_checks ~source_path:path ck with
         | Error ds -> Error (all_pre @ ds)
         | Ok outcome ->
             Ok { outcome with
                  Cabol_backend.Compile.diagnostics =
                    all_pre @ outcome.Cabol_backend.Compile.diagnostics })
