(** LinAda lowering to [Cardano_ir]: structured TBool bodies wrapped
    once at the root in [ERequire] (zero [EHalt], zero [EListMem]).
    Linear capabilities erase to zero-overhead IR (own input =
    find-unique over [TxInputs] on [EOwnTxOutRef]). *)
open Linada_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let refuse code sp msg = Linada_ast.refuse code sp msg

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

let ln_name n = "ln_" ^ sanitize n
let fn_ir_name n = "ln_fn_" ^ sanitize n

type lctx = {
  ck : Linada_check.checked;
  types : (string, type_decl) Hashtbl.t;
  counter : int ref;
  built_fns : (string, IR.fn_decl) Hashtbl.t;
  building : string list ref;
  consts : (string * const_decl) list;
  const_visiting : string list ref;
  guards_on : bool;
  own_insp : (string * int, bool) Hashtbl.t;
  mint_count_var : string option ref;
  mint_allneg_var : string option ref;
}

let tuple_wire ws =
  IR.TRecord
    {
      name = "ln_tuple";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = List.mapi (fun i w -> ("ln_f" ^ string_of_int i, w)) ws;
    }

let fresh lctx prefix =
  incr lctx.counter;
  "ln_" ^ sanitize prefix ^ "_" ^ string_of_int !(lctx.counter)

(** N4: [oid] is the unique binder identity of an [env] entry.
    [:=] preserves it, a fresh [let]/binder gets a new one, so a
    shadowed inner binding can never be confused with the outer
    binding it shadows when packing outer muts at block exit. *)
let oid_counter = ref 0
let fresh_oid () = incr oid_counter; !oid_counter

type env_entry = {
  ir_name : string;
  lty : ty;
  own_base : string option;
  oid : int;
}

let mk_entry ir_name lty = { ir_name; lty; own_base = None; oid = fresh_oid () } 

type env = (string * env_entry) list

let dummy_span lctx = lctx.ck.ck_program.prog_span

let thread_token_wire =
  IR.TRecord
    {
      name = "ln_thread_token";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        [
          ("ln_policy", IR.THash28);
          ("ln_token", IR.TAssetName);
          ("ln_qty", IR.TInt);
        ];
    }

let mint_entry_wire =
  IR.TRecord
    {
      name = "ln_mintentry";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("ln_policy", IR.TBytes); ("ln_token", IR.TBytes); ("ln_qty", IR.TInt) ];
    }

let rec wire_ty lctx ty =
  match ty with
  | TInt -> IR.TInt
  | TBool -> IR.TBool
  | TBytes -> IR.TBytes
  | TPkh | TPolicyId | TScriptHash -> IR.THash28
  | THash32 -> IR.THash32
  | TAssetName | TTokenName -> IR.TAssetName
  | TPosix -> IR.TInt (* H2: PosixTime is an integer at runtime; EFence accepts int-like *)
  | TLovelace | TBps -> IR.TInt
  | TUnit -> IR.TUnit
  | TOpaque -> IR.TOpaqueData
  | TBlsG1 -> IR.TBlsG1
  | TBlsG2 -> IR.TBlsG2
  | TBlsMl -> IR.TBlsMlResult
  | TList t -> IR.TList (wire_ty lctx t)
  | TOption t ->
      IR.TOption { some_tag = 0; none_tag = 1; elem = wire_ty lctx t }
  | TMap (k, v) -> IR.TMap { key = wire_ty lctx k; value = wire_ty lctx v }
  | TTuple ts -> tuple_wire (List.map (wire_ty lctx) ts)
  | TBorrow t -> wire_ty lctx t
  | TNamed n -> (
      match n with
      | "OwnInput" -> IR.TOpaqueData
      | "MintAuth" -> IR.TUnit
      | "ThreadToken" -> thread_token_wire
      | "LinearValue" -> IR.value_ty
      | "__never" -> IR.TUnit
      | _ -> (
          match Hashtbl.find_opt lctx.types n with
          | Some { d_kind = DRecord { tag; fields; _ }; _ } ->
              IR.TRecord
                {
                  name = ln_name n;
                  constr_tag = tag;
                  arity = IR.Exact_arity;
                  fields = List.map (fun f -> (ln_name f.f_name, wire_ty lctx f.f_ty)) fields;
                }
          | Some { d_kind = DVariant { arms; _ }; _ } ->
              IR.TVariant
                {
                  name = ln_name n;
                  arms =
                    List.map
                      (fun a ->
                        {
                          IR.arm_tag = a.a_tag;
                          arm_name = ln_name a.a_name;
                          arm_fields =
                            List.map
                              (fun f -> (ln_name f.f_name, wire_ty lctx f.f_ty))
                              a.a_fields;
                        })
                      arms;
                }
          | Some { d_kind = DAlias { aliased; _ }; _ } -> wire_ty lctx aliased
          | Some { d_kind = DOpaque; _ } -> IR.TOpaqueData
          | None -> IR.TOpaqueData))

let rec resolve_named lctx ty =
  match ty with
  | TNamed n -> (
      match Hashtbl.find_opt lctx.types n with
      | Some ({ d_kind = DAlias { aliased; _ }; _ } as _d) ->
          resolve_named lctx aliased
      | _ -> ty)
  | TBorrow t -> resolve_named lctx t
  | t -> t

let is_owninput_ty lctx ty = resolve_named lctx ty = TNamed "OwnInput"

let own_param_inspected lctx fn_name idx =
  Option.value (Hashtbl.find_opt lctx.own_insp (fn_name, idx)) ~default:false

let own_param_erased lctx fn_name idx prm =
  is_owninput_ty lctx prm.p_ty && not (own_param_inspected lctx fn_name idx)

let record_fields lctx ty =
  match resolve_named lctx ty with
  | TNamed n -> (
      match Hashtbl.find_opt lctx.types n with
      | Some { d_kind = DRecord { fields; tag; _ }; _ } -> Some (n, tag, fields)
      | _ -> None)
  | _ -> None

let variant_decl lctx ty =
  match resolve_named lctx ty with
  | TNamed n -> (
      match Hashtbl.find_opt lctx.types n with
      | Some { d_kind = DVariant { arms; _ }; _ } -> Some (n, arms)
      | _ -> None)
  | _ -> None

let rec direct_aliased lctx ty =
  match ty with
  | TNamed n -> (
      match Hashtbl.find_opt lctx.types n with
      | Some { d_kind = DAlias { aliased; _ }; _ } -> aliased
      | _ -> ty)
  | TBorrow t -> direct_aliased lctx t
  | t -> t

let bytes_of_hex s =
  let n = String.length s / 2 in
  let b = Bytes.create n in
  let v c =
    match c with
    | '0'..'9' -> Char.code c - Char.code '0'
    | 'a'..'f' -> 10 + Char.code c - Char.code 'a'
    | 'A'..'F' -> 10 + Char.code c - Char.code 'A'
    | _ -> 0
  in
  for i = 0 to n - 1 do
    Bytes.set b i (Char.chr ((v s.[2 * i] * 16) + v s.[(2 * i) + 1]))
  done;
  b

(* ---------- ingress guards (FAM-2, sequenced ONCE via ELet) ---------- *)

let require_range lctx sp w expr lo hi rest =
  (* L2: bind the guarded expression once instead of evaluating twice *)
  let v = fresh lctx "gv" in
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      ( IR.And,
        IR.EBinop (IR.Lte, IR.EInt (lo, sp), IR.EVar (v, sp), sp),
        IR.EBinop (IR.Lte, IR.EVar (v, sp), IR.EInt (hi, sp), sp),
        sp )
  in
  IR.ELet (v, w, expr, IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp), sp)

let require_len_eq lctx sp expr want rest =
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop (IR.Eq, IR.EUnop (IR.ByteLength, expr, sp), IR.EInt (Z.of_int want, sp), sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)

let require_len_le lctx sp expr want rest =
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop (IR.Lte, IR.EUnop (IR.ByteLength, expr, sp), IR.EInt (Z.of_int want, sp), sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)

let rec ty_needs_guard lctx ty depth =
  if depth > 16 then false
  else
    match ty with
    | TLovelace | TBps | TPkh | TPolicyId | TScriptHash | THash32 | TAssetName
    | TTokenName ->
        true
    | TNamed n -> (
        match Hashtbl.find_opt lctx.types n with
        | Some { d_kind = DAlias { range = Some _; _ }; _ } -> true
        | Some { d_kind = DAlias { range = None; aliased }; _ } ->
            ty_needs_guard lctx aliased (depth + 1)
        | Some { d_kind = DRecord { fields; _ }; _ } ->
            List.exists (fun f -> ty_needs_guard lctx f.f_ty (depth + 1)) fields
        | Some { d_kind = DVariant { arms; _ }; _ } ->
            List.exists
              (fun a -> List.exists (fun f -> ty_needs_guard lctx f.f_ty (depth + 1)) a.a_fields)
              arms
        | _ -> false)
    | TList t | TOption t | TBorrow t -> ty_needs_guard lctx t (depth + 1)
    | TMap (a, b) ->
        ty_needs_guard lctx a (depth + 1) || ty_needs_guard lctx b (depth + 1)
    | TTuple ts -> List.exists (fun t -> ty_needs_guard lctx t (depth + 1)) ts
    | _ -> false

and guard_value lctx ty expr rest sp depth =
  if depth > 16 || not lctx.guards_on then rest
  else
    (* N10: step [DAlias] one hop at a time, emitting each hop's
       own range exactly once (a k-hop chain must not re-emit the
       deepest range k times). *)
    (match ty with
    | TBorrow t -> guard_value lctx t expr rest sp depth
    | TNamed n -> (
        match Hashtbl.find_opt lctx.types n with
        | Some { d_kind = DAlias { aliased; range }; _ } ->
            let rest' = guard_value lctx aliased expr rest sp (depth + 1) in
            (match range with
            | Some (lo, hi) -> require_range lctx sp IR.TInt expr lo hi rest'
            | None -> rest')
        | _ -> guard_value_non_alias lctx ty expr rest sp depth)
    | _ -> guard_value_non_alias lctx ty expr rest sp depth)

and guard_value_non_alias lctx ty expr rest sp depth =
  if depth > 16 then rest
  else
    (
        match resolve_named lctx ty with
        | TLovelace ->
            require_range lctx sp IR.TInt expr Z.zero lovelace_max rest
        | TBps ->
            require_range lctx sp IR.TInt expr Z.zero (Z.of_string "10000") rest
        | TPkh | TPolicyId | TScriptHash -> require_len_eq lctx sp expr 28 rest
        | THash32 -> require_len_eq lctx sp expr 32 rest
        | TAssetName | TTokenName -> require_len_le lctx sp expr 32 rest
        | TBorrow t -> guard_value lctx t expr rest sp depth
        | TNamed n -> (
            match Hashtbl.find_opt lctx.types n with
            | Some { d_kind = DRecord { fields; _ }; _ } ->
                List.fold_left
                  (fun acc (i, f) ->
                    guard_value lctx f.f_ty (IR.EProject (expr, i, sp)) acc sp (depth + 1))
                  rest
                  (List.mapi (fun i f -> (i, f)) fields)
            | Some { d_kind = DVariant { arms; _ }; _ } ->
                if
                  List.exists
                    (fun a ->
                      List.exists
                        (fun f -> ty_needs_guard lctx f.f_ty (depth + 1))
                        a.a_fields)
                    arms
                then begin
                  let ir_arms =
                    List.map
                      (fun a ->
                        let binders =
                          List.map
                            (fun f -> (fresh lctx f.f_name, wire_ty lctx f.f_ty))
                            a.a_fields
                        in
                        let body =
                          List.fold_left2
                            (fun acc (v, _) f ->
                              guard_value lctx f.f_ty (IR.EVar (v, sp)) acc sp (depth + 1))
                            (IR.EUnit sp) binders a.a_fields
                        in
                        { IR.arm_tag = a.a_tag; IR.binders; arm_body = body })
                      arms
                  in
                  let u = fresh lctx "vguard" in
                  IR.ELet (u, IR.TUnit, IR.EMatchVariant (expr, ir_arms, sp), rest, sp)
                end else rest
            | _ -> rest)
        | TOption t ->
            if ty_needs_guard lctx t (depth + 1) then begin
              let v = fresh lctx "optv" in
              let some_body =
                guard_value lctx t (IR.EVar (v, sp)) (IR.EUnit sp) sp (depth + 1)
              in
              let u = fresh lctx "oguard" in
              IR.ELet
                ( u,
                  IR.TUnit,
                  IR.EMatchVariant
                    ( expr,
                      [
                        { arm_tag = 0; IR.binders = [ (v, wire_ty lctx t) ]; arm_body = some_body };
                        { arm_tag = 1; IR.binders = []; arm_body = IR.EUnit sp };
                      ],
                      sp ),
                  rest,
                  sp )
            end else rest
        | TList t ->
            if ty_needs_guard lctx t (depth + 1) then begin
              let ev = fresh lctx "lelem" and av = fresh lctx "lacc" in
              let iv = fresh lctx "lidx" in
              let body = guard_value lctx t (IR.EVar (ev, sp)) (IR.EUnit sp) sp (depth + 1) in
              let u = fresh lctx "lguard" in
              IR.ELet
                ( u,
                  IR.TUnit,
                  IR.EFold (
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
                  rest,
                  sp )
            end else rest
        | TMap (k, v) ->
            if
              ty_needs_guard lctx k (depth + 1)
              || ty_needs_guard lctx v (depth + 1)
            then begin
              let kv = fresh lctx "mkey" and vv = fresh lctx "mval" in
              let av = fresh lctx "macc" in
              let body_v = guard_value lctx v (IR.EVar (vv, sp)) (IR.EUnit sp) sp (depth + 1) in
              let body = guard_value lctx k (IR.EVar (kv, sp)) body_v sp (depth + 1) in
              let u = fresh lctx "mguard" in
              IR.ELet
                ( u,
                  IR.TUnit,
                  IR.EMapFold (
                    {
                      IR.map_fold_map = expr;
                      map_fold_acc_ty = IR.TUnit;
                      map_fold_acc_init = IR.EUnit sp;
                      map_fold_acc = av;
                      map_fold_key = kv;
                      map_fold_value = vv;
                      map_fold_body = body;
                    }, sp),
                  rest,
                  sp )
            end else rest
        | TTuple ts ->
            List.fold_left
              (fun acc (i, t) ->
                guard_value lctx t (IR.EProject (expr, i, sp)) acc sp (depth + 1))
              rest
              (List.mapi (fun i t -> (i, t)) ts)
        | _ -> rest)

(* ---------- ledger folds ---------- *)

let signed_by_expr lctx sp h =
  let acc = fresh lctx "sgacc" and el = fresh lctx "sgel" and ix = fresh lctx "sgix" in
  IR.EFold (
    {
      IR.fold_coll = IR.TxSignatories;
      fold_acc_ty = IR.TBool;
      fold_acc_init = IR.EBool (false, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.EBinop (IR.Or, IR.EVar (acc, sp), IR.EBinop (IR.Eq, IR.EVar (el, sp), h, sp), sp);
    }, sp)

let paid_to_expr lctx sp pkh =
  let acc = fresh lctx "pdacc" and el = fresh lctx "pdel" and ix = fresh lctx "pdix" in
  IR.EFold (
    {
      IR.fold_coll = IR.TxOutputs;
      fold_acc_ty = IR.TInt;
      fold_acc_init = IR.EInt (Z.zero, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.EIf
          ( IR.ETxOutProj (IR.OutPaysPkh pkh, IR.EVar (el, sp), sp),
            IR.EBinop
              ( IR.Add,
                IR.EVar (acc, sp),
                IR.ETxOutProj (IR.OutLovelace, IR.EVar (el, sp), sp),
                sp ),
            IR.EVar (acc, sp),
            sp );
    }, sp)

let paid_asset_expr lctx sp pkh pol tok =
  let acc = fresh lctx "paacc" and el = fresh lctx "pael" and ix = fresh lctx "paix" in
  IR.EFold (
    {
      IR.fold_coll = IR.TxOutputs;
      fold_acc_ty = IR.TInt;
      fold_acc_init = IR.EInt (Z.zero, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.EIf
          ( IR.ETxOutProj (IR.OutPaysPkh pkh, IR.EVar (el, sp), sp),
            IR.EBinop
              ( IR.Add,
                IR.EVar (acc, sp),
                IR.ETxOutProj
                  ( IR.OutAsset { policy = pol; token = tok }, IR.EVar (el, sp), sp ),
                sp ),
            IR.EVar (acc, sp),
            sp );
    }, sp)

let own_policy_bytes sp =
  IR.EUnop (IR.UnBData, IR.EScriptSubject sp, sp)

let rec mint_count_expr lctx sp =
  match !(lctx.mint_count_var) with
  | Some v -> IR.EVar (v, sp)
  | None -> mint_count_fold lctx sp

and mint_count_fold lctx sp =
  let acc = fresh lctx "mcacc" and el = fresh lctx "mcel" and ix = fresh lctx "mcix" in
  let dec = fresh lctx "mcdec" in
  IR.EFold (
    {
      IR.fold_coll = IR.TxMintFlattened;
      fold_acc_ty = IR.TInt;
      fold_acc_init = IR.EInt (Z.zero, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.ELet
          ( dec,
            mint_entry_wire,
            IR.EUnop (IR.DecodeData mint_entry_wire, IR.EVar (el, sp), sp),
            IR.EIf
              ( IR.EBinop
                  ( IR.Eq,
                    IR.EProject (IR.EVar (dec, sp), 0, sp),
                    own_policy_bytes sp,
                    sp ),
                IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
                IR.EVar (acc, sp),
                sp ),
            sp );
    }, sp)

let rec mint_allneg_expr lctx sp =
  match !(lctx.mint_allneg_var) with
  | Some v -> IR.EVar (v, sp)
  | None -> mint_allneg_fold lctx sp

and mint_allneg_fold lctx sp =
  let acc = fresh lctx "mnacc" and el = fresh lctx "mnel" and ix = fresh lctx "mnix" in
  let dec = fresh lctx "mndec" in
  IR.EFold (
    {
      IR.fold_coll = IR.TxMintFlattened;
      fold_acc_ty = IR.TBool;
      fold_acc_init = IR.EBool (true, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.ELet
          ( dec,
            mint_entry_wire,
            IR.EUnop (IR.DecodeData mint_entry_wire, IR.EVar (el, sp), sp),
            IR.EBinop
              ( IR.And,
                IR.EVar (acc, sp),
                IR.EBinop
                  ( IR.Or,
                    IR.EBinop
                      ( IR.Neq,
                        IR.EProject (IR.EVar (dec, sp), 0, sp),
                        own_policy_bytes sp,
                        sp ),
                    IR.EBinop
                      (IR.Lt, IR.EProject (IR.EVar (dec, sp), 2, sp), IR.EInt (Z.zero, sp), sp),
                    sp ),
                sp ),
            sp );
    }, sp)

let mint_fused_fold lctx sp =
  (* One fold computing (own-policy count, all-own-negative) *)
  let acc = fresh lctx "mbacc" and el = fresh lctx "mbel" and ix = fresh lctx "mbix" in
  let dec = fresh lctx "mbdec" in
  let acc_wire =
    IR.TRecord
      {
        name = "ln_mintacc";
        constr_tag = 0;
        arity = IR.Exact_arity;
        fields = [ ("ln_count", IR.TInt); ("ln_allneg", IR.TBool) ];
      }
  in
  IR.EFold (
    {
      IR.fold_coll = IR.TxMintFlattened;
      fold_acc_ty = acc_wire;
      fold_acc_init =
        IR.EMakeRecord (acc_wire, [ IR.EInt (Z.zero, sp); IR.EBool (true, sp) ], sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.ELet
          ( dec,
            mint_entry_wire,
            IR.EUnop (IR.DecodeData mint_entry_wire, IR.EVar (el, sp), sp),
            IR.EIf
              ( IR.EBinop
                  ( IR.Eq,
                    IR.EProject (IR.EVar (dec, sp), 0, sp),
                    own_policy_bytes sp,
                    sp ),
                IR.EMakeRecord
                  ( acc_wire,
                    [
                      IR.EBinop
                        ( IR.Add,
                          IR.EProject (IR.EVar (acc, sp), 0, sp),
                          IR.EInt (Z.one, sp),
                          sp );
                      IR.EBinop
                        ( IR.And,
                          IR.EProject (IR.EVar (acc, sp), 1, sp),
                          IR.EBinop
                            ( IR.Lt,
                              IR.EProject (IR.EVar (dec, sp), 2, sp),
                              IR.EInt (Z.zero, sp),
                              sp ),
                          sp );
                    ],
                    sp ),
                IR.EVar (acc, sp),
                sp ),
            sp );
    }, sp)

let mint_fused_wire =
  IR.TRecord
    {
      name = "ln_mintacc";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("ln_count", IR.TInt); ("ln_allneg", IR.TBool) ];
    }

let own_script_input_count_expr lctx sp =
  let acc = fresh lctx "ocacc" and el = fresh lctx "ocel" and ix = fresh lctx "ocix" in
  IR.EFold (
    {
      IR.fold_coll = IR.TxInputs;
      fold_acc_ty = IR.TInt;
      fold_acc_init = IR.EInt (Z.zero, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.EIf
          ( IR.ETxInProj
              (IR.InTxOut (IR.OutPaysScript (IR.EOwnScriptHash sp)), IR.EVar (el, sp), sp),
            IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
            IR.EVar (acc, sp),
            sp );
    }, sp)

let bytes_wrap hint b sp =
  match hint with
  | IR.THash28 | IR.THash32 | IR.TAssetName ->
      IR.EUnop (IR.DecodeData hint, IR.EUnop (IR.BData, IR.EBytes (b, sp), sp), sp)
  | IR.TOpaqueData -> IR.EUnop (IR.BData, IR.EBytes (b, sp), sp)
  | _ -> IR.EBytes (b, sp)

let string_wrap hint s sp =
  (* M2: emit the constant bytes directly; no runtime UTF-8 round-trip
     (which crashes on raw \xHH escapes and wastes ExBudget) *)
  let raw = IR.EBytes (Bytes.of_string s, sp) in
  match hint with
  | IR.THash28 | IR.THash32 | IR.TAssetName ->
      IR.EUnop (IR.DecodeData hint, IR.EUnop (IR.BData, raw, sp), sp)
  | IR.TOpaqueData -> IR.EUnop (IR.BData, raw, sp)
  | _ -> raw

let lookup_env env name = List.assoc_opt name env

(** N4: first entry with binder identity [oid] (genuine outer
    binding, skipping any inner shadow with the same name). *)
let lookup_oid env oid =
  List.find_map (fun (_, en) -> if en.oid = oid then Some en else None) env

(** H2: an [OwnInput] variable's IR name *is* its TxInInfo
    [TOpaqueData] value; projections read it directly (no fragile
    [<base>_in]/[<base>_out] side channel). *)
let own_ir_of_arg _lctx env arg sp =
  match arg.e_kind with
  | EVar n -> (
      match lookup_env env n with
      | Some en -> en.ir_name
      | None -> refuse "LINA-E-TYPE01" sp ("unbound OwnInput variable '" ^ n ^ "'"))
  | EUnop (Borrow, { e_kind = EVar n; _ }) -> (
      match lookup_env env n with
      | Some en -> en.ir_name
      | None -> refuse "LINA-E-TYPE01" sp ("unbound OwnInput variable '" ^ n ^ "'"))
  | _ -> refuse "LINA-E-INTERNAL" sp "OwnInput argument must be a variable"

let own_output_ir lctx env arg sp =
  IR.ETxInProj (IR.InOutput, IR.EVar (own_ir_of_arg lctx env arg sp, sp), sp)

(** H2: [TOption] has no [EMakeVariant] constructor in Cardano_ir;
    build it as [DecodeData (TOption ..)] of a [ConstrData] cell. *)
let make_option sp elem_wire tag fields =
  let opt_w = IR.TOption { some_tag = 0; none_tag = 1; elem = elem_wire } in
  let dl =
    List.fold_right
      (fun f acc ->
        IR.EListCons (IR.EUnop (IR.EncodeData elem_wire, f, sp), acc, sp))
      fields
      (IR.EListNil (IR.TOpaqueData, sp))
  in
  ( IR.EUnop
      ( IR.DecodeData opt_w,
        IR.EBinop (IR.ConstrData, IR.EInt (Z.of_int tag, sp), dl, sp),
        sp ),
    opt_w )

(** H2: clean coercion inside the bytes family at call/comparison
    boundaries (runtime representation is identical byte strings). *)
let is_bytes_family = function
  | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName -> true
  | _ -> false

let bytes_coerce sp from_w to_w ir =
  if from_w = to_w || not (is_bytes_family from_w && is_bytes_family to_w) then ir
  else
    match to_w with
    | IR.TBytes -> IR.EUnop (IR.UnBData, IR.EUnop (IR.BData, ir, sp), sp)
    | hash -> IR.EUnop (IR.DecodeData hash, IR.EUnop (IR.BData, ir, sp), sp)

let bytes_actual hint =
  match hint with
  | IR.THash28 -> (IR.THash28, TPkh)
  | IR.THash32 -> (IR.THash32, THash32)
  | IR.TAssetName -> (IR.TAssetName, TAssetName)
  | IR.TOpaqueData -> (IR.TOpaqueData, TOpaque)
  | _ -> (IR.TBytes, TBytes)

type for_plan = {
  fp_acc_ty : IR.ty;
  fp_acc_init : IR.expr;
  fp_acc_name : string;
  fp_body_env : env;
  fp_body_wrap : IR.expr -> IR.expr;
  fp_body_base : env -> IR.expr;
  fp_after_env : string -> env;
  fp_after_wrap : string -> IR.expr -> IR.expr;
}

let reject_msg_of = function
  | { e_kind = EStr s; _ } -> s
  | _ -> "linada reject"

let rec lower_expr lctx env (e : expr) hint =
  let sp = e.e_span in
  match e.e_kind with
  | EInt z -> (IR.EInt (z, sp), IR.TInt, TInt)
  | EHex s ->
      if String.length s mod 2 = 1 then
        (IR.EInt (Z.of_string_base 16 s, sp), IR.TInt, TInt)
      else begin
        let b = bytes_of_hex s in
        let (aw, al) = bytes_actual hint in
        (bytes_wrap hint b sp, aw, al)
      end
  | EStr s ->
      let (aw, al) = bytes_actual hint in
      (string_wrap hint s sp, aw, al)
  | EBool b -> (IR.EBool (b, sp), IR.TBool, TBool)
  | ENone _ -> (
      let (elem_wire, elem_lty) =
        match hint with
        | IR.TOption { elem; _ } ->
            (elem, Option.value (hint_lty_of_wire elem) ~default:TOpaque)
        | _ -> (IR.TOpaqueData, TOpaque)
      in
      let (ir, w) = make_option sp elem_wire 1 [] in
      (ir, w, TOption elem_lty))
  | ESome x ->
      (* N7(1): lower the payload at the option's element wire type,
         not as opaque Data *)
      let hint_elem =
        match hint with IR.TOption { elem; _ } -> elem | _ -> IR.TOpaqueData
      in
      let (xi, _, xl) = lower_expr lctx env x hint_elem in
      let elem_wire =
        match hint with
        | IR.TOption { elem; _ } -> elem
        | _ -> wire_ty lctx xl
      in
      let (ir, w) = make_option sp elem_wire 0 [ xi ] in
      (ir, w, TOption xl)
  | EVar n -> (
      match lookup_env env n with
      | Some en -> (IR.EVar (en.ir_name, sp), wire_ty lctx en.lty, en.lty)
      | None -> (
          match List.assoc_opt n lctx.consts with
          | Some cd ->
              if List.mem n !(lctx.const_visiting) then
                refuse "LINA-E-INTERNAL" sp
                  ("cyclic const unfolding through '" ^ n ^ "'");
              lctx.const_visiting := n :: !(lctx.const_visiting);
              let r = lower_expr lctx env cd.c_value hint in
              lctx.const_visiting :=
                List.filter (( <> ) n) !(lctx.const_visiting);
              r
          | None -> (
              (* zero-field variant arm constructor *)
              let hits =
                Hashtbl.fold
                  (fun vn d acc ->
                    match d.d_kind with
                    | DVariant { arms; _ } ->
                        List.filter_map
                          (fun a ->
                            if a.a_name = n && a.a_fields = [] then Some (vn, a.a_tag) else None)
                          arms
                        @ acc
                    | _ -> acc)
                  lctx.types []
              in
              (match hits with
              | [ (vn, tag) ] ->
                  ( IR.EMakeVariant (wire_ty lctx (TNamed vn), tag, [], sp),
                    wire_ty lctx (TNamed vn),
                    TNamed vn )
              | _ ->
                  refuse "LINA-E-INTERNAL" sp
                    ("unbound variable '" ^ n ^ "' at lowering")))))
  | EListLit xs -> (
      (* H2: infer the element wire from the elements when the caller
         hint does not already provide a list type; each element is
         lowered exactly once (L2). *)
      let hint_elem =
        match hint with IR.TList et -> Some et | _ -> None
      in
      match xs with
      | [] ->
          let elem_wire = Option.value hint_elem ~default:IR.TOpaqueData in
          let elem_lty =
            match hint_elem with
            | Some et -> Option.value (hint_lty_of_wire et) ~default:TOpaque
            | None -> TOpaque
          in
          (IR.EListNil (elem_wire, sp), IR.TList elem_wire, TList elem_lty)
      | first :: rest ->
          let first_hint =
            match hint_elem with
            | Some et -> et
            | None -> (
                match first.e_kind with
                | EHex _ | EStr _ -> IR.TBytes
                | _ -> IR.TOpaqueData)
          in
          let (fir, fw, flt) = lower_expr lctx env first first_hint in
          let elem_wire = Option.value hint_elem ~default:fw in
          let rest_parts =
            List.map (fun x -> lower_expr lctx env x elem_wire) rest
          in
          let tail =
            List.fold_right
              (fun (xi, _, _) acc -> IR.EListCons (xi, acc, sp))
              rest_parts
              (IR.EListNil (elem_wire, sp))
          in
          (IR.EListCons (fir, tail, sp), IR.TList elem_wire, TList flt))
  | ETupleLit [] -> (IR.EUnit sp, IR.TUnit, TUnit)
  | ETupleLit xs ->
      (* N7(2): per-field hints from a TRecord hint (tuple wire).
         R2 low note: without such a hint (e.g. unannotated
         [let p = ("abc", 1);]) derive each element's wire directly
         from its inferred type instead of defaulting to opaque Data
         (which wraps bytes literals as Data and mismatches the
         declared tuple wire at use sites). *)
      let field_hints =
        match hint with
        | IR.TRecord { fields; _ } -> List.map snd fields
        | _ -> []
      in
      let rec infer_hint e =
        match e.e_kind with
        | EStr _ -> IR.TBytes
        | EHex s -> if String.length s mod 2 = 1 then IR.TInt else IR.TBytes
        | EInt _ -> IR.TInt
        | EBool _ -> IR.TBool
        | EVar n -> (
            match lookup_env env n with
            | Some en -> wire_ty lctx en.lty
            | None -> (
                match List.assoc_opt n lctx.consts with
                | Some cd -> (
                    match cd.c_ty with
                    | Some t -> wire_ty lctx t
                    | None -> infer_hint cd.c_value)
                | None -> IR.TOpaqueData))
        | ESome x ->
            IR.TOption { some_tag = 0; none_tag = 1; elem = infer_hint x }
        | ENone (Some t) -> wire_ty lctx (TOption t)
        | EListLit (x :: _) -> IR.TList (infer_hint x)
        | ETupleLit ys -> tuple_wire (List.map infer_hint ys)
        | ERecordLit (name, _) -> wire_ty lctx (TNamed name)
        | EDecode (t, _) -> wire_ty lctx t
        | EBinop (op, a, _) -> (
            match op with
            | Eq | Neq | Lt | Lte | Gt | Gte | And | Or -> IR.TBool
            | _ -> infer_hint a)
        | EUnop (Not, _) -> IR.TBool
        | EUnop (_, a) -> infer_hint a
        | _ -> IR.TOpaqueData
      in
      let parts =
        List.mapi
          (fun i x ->
            let h =
              if i < List.length field_hints then List.nth field_hints i
              else infer_hint x
            in
            lower_expr lctx env x h)
          xs
      in
      let w = tuple_wire (List.map (fun (_, ww, _) -> ww) parts) in
      ( IR.EMakeRecord (w, List.map (fun (i, _, _) -> i) parts, sp),
        w,
        TTuple (List.map (fun (_, _, l) -> l) parts) )
  | ERecordLit (name, fields) -> (
      match record_fields lctx (TNamed name) with
      | Some (_, _, decl_fields) ->
          let w = wire_ty lctx (TNamed name) in
          let by_name = fields in
          let irs =
            List.map
              (fun f ->
                let fx = List.assoc f.f_name by_name in
                let (xi, _, _) = lower_expr lctx env fx (wire_ty lctx f.f_ty) in
                xi)
              decl_fields
          in
          let _ = List.assoc_opt name [] in
          (IR.EMakeRecord (w, irs, sp), w, TNamed name)
      | None ->
          refuse "LINA-E-INTERNAL" sp
            ("bad record literal '" ^ name ^ "' at lowering"))
  | EField (base, fname) -> (
      match base.e_kind with
      | EVar "tx" when lookup_env env "tx" = None -> (
          (* H2: first-class tx collections *)
          match fname with
          | "inputs" -> (IR.ETxInputs sp, IR.TList IR.TOpaqueData, TList TOpaque)
          | "outputs" -> (IR.ETxOutputs sp, IR.TList IR.TOpaqueData, TList TOpaque)
          | "signatories" ->
              (IR.ETxSignatories sp, IR.TList IR.TBytes, TList TBytes)
          | "mint" -> (IR.ETxMintData sp, IR.value_ty, TNamed "LinearValue")
          | _ ->
              refuse "LINA-E-INTERNAL" sp
                ("unknown tx field '" ^ fname ^ "' at lowering"))
      | _ -> (
          let (bi, _, bl) = lower_expr lctx env base IR.TOpaqueData in
          match record_fields lctx bl with
          | Some (_, _, fields) -> (
              let idx =
                let rec find i = function
                  | [] -> -1
                  | f :: rest -> if f.f_name = fname then i else find (i + 1) rest
                in
                find 0 fields
              in
              if idx < 0 then
                refuse "LINA-E-INTERNAL" sp
                  ("bad field '" ^ fname ^ "' at lowering")
              else begin
                let f = List.nth fields idx in
                (IR.EProject (bi, idx, sp), wire_ty lctx f.f_ty, f.f_ty)
              end)
          | None ->
              refuse "LINA-E-INTERNAL" sp
                "field access on non-record at lowering"))
  | EUnop (Borrow, x) -> lower_expr lctx env x hint
  | EUnop (Neg, x) ->
      let (xi, xw, xl) = lower_expr lctx env x IR.TInt in
      (IR.EUnop (IR.Neg, xi, sp), xw, xl)
  | EUnop (Not, x) ->
      let (xi, _, _) = lower_expr lctx env x IR.TBool in
      (IR.EUnop (IR.Not, xi, sp), IR.TBool, TBool)
  | EBinop ((And | Or) as op, l, r) ->
      let (li, _, _) = lower_expr lctx env l IR.TBool in
      let (ri, _, _) = lower_expr lctx env r IR.TBool in
      let iop = if op = And then IR.And else IR.Or in
      (IR.EBinop (iop, li, ri, sp), IR.TBool, TBool)
  | EBinop (op, l, r) -> (
      let is_cmp =
        match op with
        | Eq | Neq | Lt | Lte | Gt | Gte -> true
        | _ -> false
      in
      let (li, lw, ll) = lower_expr lctx env l IR.TInt in
      let lh = if is_cmp && op <> Eq && op <> Neq then IR.TInt else lw in
      let (ri0, rw, _) = lower_expr lctx env r lh in
      let ri = bytes_coerce sp rw lw ri0 in
      let li2 = li in
      let iop =
        match op with
        | Add -> IR.Add | Sub -> IR.Sub | Mul -> IR.Mul | Div -> IR.Quot
        | Mod -> IR.Rem | Eq -> IR.Eq | Neq -> IR.Neq | Lt -> IR.Lt
        | Lte -> IR.Lte | Gt -> IR.Gt | Gte -> IR.Gte | And | Or -> IR.And
      in
      let (w, lt) =
        if is_cmp then (IR.TBool, TBool) else (lw, unwrap_borrow_ty' ll)
      in
      (IR.EBinop (iop, li2, ri, sp), w, lt))
  | EDecode (t, x) ->
      let (xi, _, _) = lower_expr lctx env x IR.TOpaqueData in
      let v = fresh lctx "dec" in
      let w = wire_ty lctx t in
      let decoded = IR.EUnop (IR.DecodeData w, xi, sp) in
      let expr =
        IR.ELet
          ( v,
            w,
            decoded,
            guard_value lctx t (IR.EVar (v, sp)) (IR.EVar (v, sp)) sp 0,
            sp )
      in
      (expr, w, t)
  | EIf (c, t, el) ->
      (* H4: derive the result wire/type from the branches (falling
         branches yield the checker Fell type, here always TUnit;
         fully-diverging ifs yield the returned type), never blindly
         from the caller's hint. *)
      let (ci, _, _) = lower_expr lctx env c IR.TBool in
      let basef (_env : env) = IR.EUnit sp in
      let t_def = block_definitely_exits t in
      let e_def = block_definitely_exits el in
      if t_def && e_def then
        (* R2: both branches diverge (reject only; SReturn is banned
           by N3), lowered at [hint] — return [hint] so the declared
           result wire matches the branches, not [block_result]. *)
        ( IR.EIf
            (ci, lower_block lctx env t basef hint (fun x -> x),
             lower_block lctx env el basef hint (fun x -> x), sp),
          hint,
          TNamed "__never" )
      else begin
        (* R2: all other cases fall through (SReturn banned by N3, so
           the fallthrough value is always unit via [basef]); lower
           both branches at TUnit and return TUnit. *)
        ( IR.EIf
            ( ci, lower_block lctx env t basef IR.TUnit (fun x -> x),
              lower_block lctx env el basef IR.TUnit (fun x -> x), sp ),
          IR.TUnit,
          TUnit )
      end
  | ERange _ -> refuse "LINA-E-INTERNAL" sp "range expression as a value"
  | ECall (f, args) -> lower_call lctx env e sp hint f args

and hint_lty_of_wire = function
  | IR.TInt -> Some TInt
  | IR.TBool -> Some TBool
  | IR.TBytes -> Some TBytes
  | IR.THash28 -> Some TPkh
  | IR.THash32 -> Some THash32
  | IR.TAssetName -> Some TAssetName
  | IR.TPosixTime -> Some TPosix
  | IR.TUnit -> Some TUnit
  | IR.TList et ->
      Option.map (fun t -> TList t) (hint_lty_of_wire et)
  | _ -> None

and unwrap_borrow_ty' = function TBorrow t -> t | t -> t

and lower_args lctx env args hints =
  List.map2
    (fun a h ->
      let (i, w, _) = lower_expr lctx env a h in
      bytes_coerce a.e_span w h i)
    args hints

and lower_call lctx env _e sp hint f args =
  let arg_sp i = (List.nth args i).e_span in
  ignore arg_sp;
  match f.e_kind with
  | EField (base, m) -> (
      match base.e_kind with
      | EVar "tx" when lookup_env env "tx" = None -> (
          match m with
          | "signed_by" ->
              let h = lower_args lctx env args [ IR.THash28 ] in
              (signed_by_expr lctx sp (List.hd h), IR.TBool, TBool)
          | "starts_strictly_after" ->
              let a = lower_args lctx env args [ IR.TPosixTime ] in
              (IR.EFence (IR.StartsAfter, List.hd a, sp), IR.TBool, TBool)
          | "starts_at_or_after" ->
              let a = lower_args lctx env args [ IR.TPosixTime ] in
              (IR.EFence (IR.StartsAtOrAfter, List.hd a, sp), IR.TBool, TBool)
          | "ends_before" ->
              let a = lower_args lctx env args [ IR.TPosixTime ] in
              (IR.EFence (IR.EndsBefore, List.hd a, sp), IR.TBool, TBool)
          | "ends_at_or_before" ->
              let a = lower_args lctx env args [ IR.TPosixTime ] in
              (IR.EFence (IR.EndsAtOrBefore, List.hd a, sp), IR.TBool, TBool)
          | "paid_to" ->
              let a = lower_args lctx env args [ IR.THash28 ] in
              (paid_to_expr lctx sp (List.hd a), IR.TInt, TInt)
          | "paid_asset" ->
              let a =
                lower_args lctx env args [ IR.THash28; IR.THash28; IR.TAssetName ]
              in
              ( paid_asset_expr lctx sp (List.nth a 0) (List.nth a 1)
                  (List.nth a 2),
                IR.TInt,
                TInt )
          | "fee" -> (IR.ETxFee sp, IR.TInt, TInt)
          | "tx_id" -> (IR.ETxId sp, IR.THash32, THash32)
          | "own_policy" ->
              (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp),
               IR.THash28,
               TPolicyId)
          | "minted_qty" ->
              let a = lower_args lctx env args [ IR.THash28; IR.TAssetName ] in
              (IR.EMintQty (List.nth a 0, List.nth a 1, sp), IR.TInt, TInt)
          | _ -> refuse "LINA-E-TYPE01" sp ("unknown tx method '" ^ m ^ "'"))
      | _ -> (
          let (bi, bw, bl) = lower_expr lctx env base IR.TOpaqueData in
          ignore bw;
          match resolve_named lctx (unwrap_borrow_ty' bl) with
          | TNamed "OwnInput" ->
              let own_out = own_output_ir lctx env base sp in
              let own_in_ir = IR.EVar (own_ir_of_arg lctx env base sp, sp) in
              (match m with
              | "lovelace" ->
                  (IR.ETxOutProj (IR.OutLovelace, own_out, sp), IR.TInt, TInt)
              | "out_ref" ->
                  (IR.ETxInProj (IR.InOutRef, own_in_ir, sp),
                   IR.TOpaqueData,
                   TOpaque)
              | "datum" ->
                  (IR.ETxOutProj (IR.OutInlineDatum, own_out, sp),
                   IR.TOpaqueData,
                   TOpaque)
              | "value" ->
                  (IR.ETxOutProj (IR.OutValueData, own_out, sp),
                   IR.value_ty,
                   TNamed "LinearValue")
              | "token_qty" ->
                  let a = lower_args lctx env args [ IR.THash28; IR.TAssetName ] in
                  ( IR.ETxOutProj
                      (IR.OutAsset { policy = List.nth a 0; token = List.nth a 1 },
                       own_out,
                       sp),
                    IR.TInt,
                    TInt )
              | "own_script_input_count" ->
                  (own_script_input_count_expr lctx sp, IR.TInt, TInt)
              | _ -> refuse "LINA-E-TYPE01" sp ("unknown accessor '" ^ m ^ "'"))
          | TNamed "LinearValue" -> (
              match m with
              | "lovelace" -> (IR.EValueLovelace (bi, sp), IR.TInt, TInt)
              | "token_qty" ->
                  let a = lower_args lctx env args [ IR.THash28; IR.TAssetName ] in
                  (IR.EValueQty (bi, List.nth a 0, List.nth a 1, sp), IR.TInt, TInt)
              | _ -> refuse "LINA-E-TYPE01" sp ("unknown accessor '" ^ m ^ "'"))
          | _ -> refuse "LINA-E-TYPE01" sp ("unknown method '" ^ m ^ "'")))
  | EVar name -> (
      match name with
      | "reject" ->
          let msg =
            match List.rev args with
            | last :: _ -> reject_msg_of last
            | [] -> "linada reject"
          in
          (IR.EReject (hint, msg, sp), hint, TNamed "__never")
      | "Some" ->
          let hint_elem =
            match hint with IR.TOption { elem; _ } -> elem | _ -> IR.TOpaqueData
          in
          let (xi, _, xl) = lower_expr lctx env (List.hd args) hint_elem in
          let elem_wire =
            match hint with
            | IR.TOption { elem; _ } -> elem
            | _ -> wire_ty lctx xl
          in
          let (ir, w) = make_option sp elem_wire 0 [ xi ] in
          (ir, w, TOption xl)
      | "own_policy" ->
          (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp),
           IR.THash28,
           TPolicyId)
      | ("settle_lovelace" | "settle_to" | "settle_to_tagged"
        | "settle_to_single_input" | "authorize_spend") as prim -> (
          let own_arg = List.hd args in
          let own_in = own_ir_of_arg lctx env own_arg sp in
          let cond =
            match prim with
            | "authorize_spend" ->
                let a = lower_args lctx env (List.tl args) [ IR.THash28 ] in
                signed_by_expr lctx sp (List.hd a)
            | "settle_to_tagged" ->
                let a =
                  lower_args lctx env (List.tl args) [ IR.THash28; IR.TInt ]
                in
                let acc = fresh lctx "tgacc" and el = fresh lctx "tgel" in
                let ix = fresh lctx "tgix" in
                IR.EFold (
                  {
                    IR.fold_coll = IR.TxOutputs;
                    fold_acc_ty = IR.TBool;
                    fold_acc_init = IR.EBool (false, sp);
                    fold_acc = acc;
                    fold_elem = el;
                    fold_index = ix;
                    fold_pred = None;
                    fold_body =
                      IR.EBinop
                        ( IR.Or,
                          IR.EVar (acc, sp),
                          IR.EBinop
                            ( IR.And,
                              IR.ETxOutProj
                                (IR.OutPaysPkh (List.nth a 0), IR.EVar (el, sp), sp),
                              IR.EBinop
                                ( IR.And,
                                  IR.ETxOutProj
                                    (IR.OutHasInlineDatum, IR.EVar (el, sp), sp),
                                  IR.EBinop
                                    ( IR.And,
                                      IR.EBinop
                                        ( IR.Eq,
                                          IR.ETxOutProj
                                            (IR.OutInlineDatum, IR.EVar (el, sp), sp),
                                          IR.ETxInProj
                                            (IR.InOutRef, IR.EVar (own_in, sp), sp),
                                          sp ),
                                      IR.EBinop
                                        ( IR.Gte,
                                          IR.ETxOutProj
                                            (IR.OutLovelace, IR.EVar (el, sp), sp),
                                          List.nth a 1,
                                          sp ),
                                      sp ),
                                  sp ),
                              sp ),
                          sp );
                  }, sp)
            | "settle_to_single_input" ->
                let a =
                  lower_args lctx env (List.tl args) [ IR.THash28; IR.TInt ]
                in
                IR.EBinop
                  ( IR.And,
                    IR.EBinop
                      ( IR.Eq,
                        own_script_input_count_expr lctx sp,
                        IR.EInt (Z.one, sp),
                        sp ),
                    IR.EBinop
                      ( IR.Gte,
                        paid_to_expr lctx sp (List.nth a 0),
                        List.nth a 1,
                        sp ),
                    sp )
            | _ ->
                let a =
                  lower_args lctx env (List.tl args) [ IR.THash28; IR.TInt ]
                in
                IR.EBinop
                  ( IR.Gte,
                    paid_to_expr lctx sp (List.nth a 0),
                    List.nth a 1,
                    sp )
          in
          (IR.ERequire (cond, sp), IR.TUnit, TUnit))
      | ("continue_state" | "continue_state_funded") as prim -> (
          let own_arg = List.hd args in
          let own_out = own_output_ir lctx env own_arg sp in
          let (pol_ir, tok_ir, datum_ir, datum_lty) =
            if List.length args = 4 || List.length args = 5 then begin
              let rest = List.tl args in
              let (pi, _, _) = lower_expr lctx env (List.nth rest 0) IR.THash28 in
              let (ti, _, _) = lower_expr lctx env (List.nth rest 1) IR.TAssetName in
              let (di, _, dl) = lower_expr lctx env (List.nth rest 2) IR.TOpaqueData in
              (pi, ti, di, dl)
            end else begin
              let rest = List.tl args in
              let (tti, _, _) = lower_expr lctx env (List.nth rest 0) thread_token_wire in
              let (di, _, dl) = lower_expr lctx env (List.nth rest 1) IR.TOpaqueData in
              ( IR.EProject (tti, 0, sp),
                IR.EProject (tti, 1, sp),
                di,
                dl )
            end
          in
          (* C4: bind policy/token/encoded ONCE, and require the
             continuing output itself to carry exactly 1 of the
             Thread NFT (otherwise the NFT can be stolen to an
             attacker output while the state output carries none) *)
          let pol_v = fresh lctx "cspol" in
          let tok_v = fresh lctx "cstok" in
          let enc_v = fresh lctx "csenc" in
          let acc = fresh lctx "csacc" and el = fresh lctx "csel" in
          let ix = fresh lctx "csix" in
          let encoded =
            IR.EUnop (IR.EncodeData (wire_ty lctx datum_lty), datum_ir, sp)
          in
          let has_nft =
            IR.EBinop
              ( IR.Eq,
                IR.ETxOutProj
                  ( IR.OutAsset
                      { policy = IR.EVar (pol_v, sp); token = IR.EVar (tok_v, sp) },
                    IR.EVar (el, sp),
                    sp ),
                IR.EInt (Z.one, sp),
                sp )
          in
          let min_ir =
            if prim = "continue_state_funded" then
              let (mi, _, _) = lower_expr lctx env (List.nth args 4) IR.TInt in
              Some mi
            else None
          in
          let min_v = fresh lctx "csmin" in
          let funded_ok =
            match min_ir with
            | None -> IR.EBool (true, sp)
            | Some _ ->
                IR.EBinop
                  ( IR.Gte,
                    IR.ETxOutProj (IR.OutLovelace, IR.EVar (el, sp), sp),
                    IR.EVar (min_v, sp),
                    sp )
          in
          let count =
            IR.EFold (
              {
                IR.fold_coll = IR.TxOutputs;
                fold_acc_ty = IR.TInt;
                fold_acc_init = IR.EInt (Z.zero, sp);
                fold_acc = acc;
                fold_elem = el;
                fold_index = ix;
                fold_pred = None;
                fold_body =
                  IR.EIf
                    ( IR.EBinop
                        ( IR.And,
                          funded_ok,
                          IR.EBinop
                            ( IR.And,
                              has_nft,
                          IR.EBinop
                            ( IR.And,
                              IR.ETxOutProj
                                ( IR.OutPaysScript (IR.EOwnScriptHash sp),
                                  IR.EVar (el, sp),
                                  sp ),
                              IR.EBinop
                                ( IR.And,
                                  IR.ETxOutProj
                                    (IR.OutHasInlineDatum, IR.EVar (el, sp), sp),
                                  IR.EBinop
                                    ( IR.Eq,
                                      IR.ETxOutProj
                                        (IR.OutInlineDatum, IR.EVar (el, sp), sp),
                                      IR.EVar (enc_v, sp),
                                      sp ),
                                  sp ),
                              sp ),
                          sp ),
                        sp ),
                      IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
                      IR.EVar (acc, sp),
                      sp );
              }, sp)
          in
          let cond =
            IR.EBinop
              ( IR.And,
                IR.EBinop (IR.Eq, count, IR.EInt (Z.one, sp), sp),
                IR.EBinop
                  ( IR.And,
                    IR.EBinop
                      ( IR.Eq,
                        IR.ETxOutProj
                          ( IR.OutAsset
                              { policy = IR.EVar (pol_v, sp);
                                token = IR.EVar (tok_v, sp) },
                            own_out,
                            sp ),
                        IR.EInt (Z.one, sp),
                        sp ),
                    IR.EBinop
                      ( IR.Eq,
                        IR.EMintQty (IR.EVar (pol_v, sp), IR.EVar (tok_v, sp), sp),
                        IR.EInt (Z.zero, sp),
                        sp ),
                    sp ),
                sp )
          in
          let req = IR.ERequire (cond, sp) in
          let bound =
            let inner =
              match min_ir with
              | None -> IR.ELet (enc_v, IR.TOpaqueData, encoded, req, sp)
              | Some mi -> IR.ELet (enc_v, IR.TOpaqueData, encoded, IR.ELet (min_v, IR.TInt, mi, req, sp), sp)
            in
            IR.ELet
              ( pol_v,
                IR.THash28,
                pol_ir,
                IR.ELet (tok_v, IR.TAssetName, tok_ir, inner, sp),
                sp )
          in
          (bound, IR.TUnit, TUnit))
      | "thread_token" -> (
          let recv = List.hd args in
          let own_out = own_output_ir lctx env recv sp in
          let a =
            lower_args lctx env (List.tl args) [ IR.THash28; IR.TAssetName ]
          in
          let qty =
            IR.ETxOutProj
              ( IR.OutAsset { policy = List.nth a 0; token = List.nth a 1 },
                own_out,
                sp )
          in
          ( IR.EMakeRecord
              (thread_token_wire, [ List.nth a 0; List.nth a 1; qty ], sp),
            thread_token_wire,
            TNamed "ThreadToken" ))
      | ("mint_single_token" | "authorize_mint" | "burn_only" | "consume_mint")
        as prim -> (
          let cond =
            match prim with
            | "burn_only" ->
                IR.EBinop
                  ( IR.And,
                    IR.EBinop
                      (IR.Gte, mint_count_expr lctx sp, IR.EInt (Z.one, sp), sp),
                    mint_allneg_expr lctx sp,
                    sp )
            | "consume_mint" ->
                IR.EBinop
                  (IR.Gte, mint_count_expr lctx sp, IR.EInt (Z.one, sp), sp)
            | "mint_single_token" ->
                let a =
                  lower_args lctx env (List.tl args) [ IR.TAssetName; IR.TInt ]
                in
                IR.EBinop
                  ( IR.And,
                    IR.EBinop
                      (IR.Eq, mint_count_expr lctx sp, IR.EInt (Z.one, sp), sp),
                    IR.EBinop
                      ( IR.And,
                        IR.EBinop (IR.Gt, List.nth a 1, IR.EInt (Z.zero, sp), sp),
                        IR.EBinop
                          ( IR.Eq,
                            IR.EMintQty (own_policy_bytes sp, List.nth a 0, sp),
                            List.nth a 1,
                            sp ),
                        sp ),
                    sp )
            | _ ->
                let a =
                  lower_args lctx env (List.tl args) [ IR.TAssetName; IR.TInt ]
                in
                let mqty = IR.EMintQty (own_policy_bytes sp, List.nth a 0, sp) in
                IR.EBinop
                  ( IR.And,
                    IR.EBinop
                      (IR.Eq, mint_count_expr lctx sp, IR.EInt (Z.one, sp), sp),
                    IR.EBinop
                      ( IR.And,
                        IR.EBinop (IR.Gt, mqty, IR.EInt (Z.zero, sp), sp),
                        IR.EBinop (IR.Lte, mqty, List.nth a 1, sp),
                        sp ),
                    sp )
          in
          (IR.ERequire (cond, sp), IR.TUnit, TUnit))
      | _ -> (
          match List.assoc_opt name lctx.ck.Linada_check.ck_fns with
          | Some fd -> (
              let hints =
                List.mapi
                  (fun i prm ->
                    if own_param_erased lctx name i prm then IR.TUnit
                    else wire_ty lctx prm.p_ty)
                  fd.fn_params
              in
              let irs = lower_args lctx env args hints in
              let ret_lty = Option.value fd.fn_return ~default:TUnit in
              (IR.ECall (fn_ir_name name, irs, sp), wire_ty lctx ret_lty, ret_lty))
          | None -> (
              let hits =
                Hashtbl.fold
                  (fun vn d acc ->
                    match d.d_kind with
                    | DVariant { arms; _ } ->
                        List.filter_map
                          (fun a ->
                            if a.a_name = name then Some (vn, a.a_tag, a.a_fields)
                            else None)
                          arms
                        @ acc
                    | _ -> acc)
                  lctx.types []
              in
              match hits with
              | [ (vn, tag, fields) ] ->
                  let hints = List.map (fun f -> wire_ty lctx f.f_ty) fields in
                  let irs = lower_args lctx env args hints in
                  ( IR.EMakeVariant (wire_ty lctx (TNamed vn), tag, irs, sp),
                    wire_ty lctx (TNamed vn),
                    TNamed vn )
              | _ -> refuse "LINA-E-TYPE01" sp ("unknown call to '" ^ name ^ "'"))))
  | _ -> refuse "LINA-E-TYPE01" sp "expression is not callable"

and is_reject_expr = function
  | { e_kind = ECall ({ e_kind = EVar "reject"; _ }, _); _ } -> true
  | _ -> false

and expr_definitely_exits e =
  (* N7(4): a diverging EIf (both arms exit) exits wherever it
     appears as a subexpression, not only a bare reject call *)
  match e.e_kind with
  | ECall _ when is_reject_expr e -> true
  | EIf (c, t, el) ->
      expr_definitely_exits c
      || (block_definitely_exits t && block_definitely_exits el)
  | EBinop ((And | Or), a, _) ->
      (* W4B 1a: short-circuit operators evaluate the RHS only when
         the LHS selects it, so a diverging RHS does not make the
         whole expression definitely exit. The LHS always runs. *)
      expr_definitely_exits a
  | EBinop (_, a, b) -> expr_definitely_exits a || expr_definitely_exits b
  | EUnop (_, a) | EField (a, _) | ESome a | EDecode (_, a) ->
      expr_definitely_exits a
  | ECall (f, args) ->
      expr_definitely_exits f || List.exists expr_definitely_exits args
  | EListLit xs | ETupleLit xs -> List.exists expr_definitely_exits xs
  | ERecordLit (_, fs) ->
      List.exists (fun (_, x) -> expr_definitely_exits x) fs
  | _ -> false

and stmt_definitely_exits s =
  match s.s_kind with
  | SReturn _ -> true
  | SExpr e -> is_reject_expr e || expr_definitely_exits e
  | SLet { value; _ } | SDestructure { value; _ } | SRequire value
  | SAssign (_, value) ->
      expr_definitely_exits value
  | SIf (_, t, Some el) ->
      block_definitely_exits t && block_definitely_exits el
  | SMatch (_, arms) ->
      arms <> [] && List.for_all (fun a -> block_definitely_exits a.ma_body) arms
  | _ -> false

and block_definitely_exits = function
  | [] -> false
  | s :: r -> stmt_definitely_exits s || block_definitely_exits r

and stmt_may_exit s =
  match s.s_kind with
  | SReturn _ -> true
  | SExpr e -> is_reject_expr e || expr_may_exit e
  | SLet { value; _ } | SDestructure { value; _ } | SRequire value
  | SAssign (_, value) ->
      expr_may_exit value
  | SIf (c, t, el) ->
      expr_may_exit c || block_may_exit t
      || (match el with Some el -> block_may_exit el | None -> false)
  | SMatch (scrut, arms) ->
      expr_may_exit scrut
      || List.exists (fun a -> block_may_exit a.ma_body) arms
  | SFor (_, coll, body) -> expr_may_exit coll || block_may_exit body

and block_may_exit stmts = List.exists stmt_may_exit stmts

and expr_may_exit e =
  match e.e_kind with
  | EIf (c, t, el) ->
      expr_may_exit c || block_may_exit t || block_may_exit el
  | EBinop (_, a, b) -> expr_may_exit a || expr_may_exit b
  | EUnop (_, a) -> expr_may_exit a
  | EField (b, _) -> expr_may_exit b
  | ECall (f, args) ->
      is_reject_expr e || expr_may_exit f
      || List.exists expr_may_exit args
  | EListLit xs | ETupleLit xs -> List.exists expr_may_exit xs
  | ERecordLit (_, fs) -> List.exists (fun (_, x) -> expr_may_exit x) fs
  | ESome x | EDecode (_, x) -> expr_may_exit x
  | _ -> false

(** Result wire/lty of a block whose last statement returns (used to
    type fully-diverging [EIf] branches). Falls back to Unit. *)
and block_result lctx env stmts =
  match List.rev stmts with
  | [] -> (IR.TUnit, TUnit)
  | s :: _ -> (
      match s.s_kind with
      | SReturn e ->
          let (_, w, l) = lower_expr lctx env e w_dummy in
          (w, l)
      | SExpr e when is_reject_expr e -> (IR.TUnit, TNamed "__never")
      | _ -> (IR.TUnit, TUnit))

and w_dummy = IR.TOpaqueData

(** Syntactic collection of [:=] targets in a block (recursive).
    N4: [shadowed] tracks names bound by an inner
    [SLet]/[SDestructure]/match binder/[SFor] variable earlier in
    the enclosing block; an [SAssign] to a shadowed name targets
    the inner binding and must never be collected as an outer
    mut update. *)
and assigns_block shadowed stmts acc =
  List.fold_left
    (fun (acc, sh) s ->
      let (acc, sh) = assigns_in_stmt sh s acc in
      (acc, sh))
    (acc, shadowed) stmts
  |> fst

and assigns_in_expr shadowed e acc =
  match e.e_kind with
  | EIf (c, t, el) ->
      let acc = assigns_in_expr shadowed c acc in
      let acc = assigns_block shadowed t acc in
      assigns_block shadowed el acc
  | EBinop (_, a, b) ->
      assigns_in_expr shadowed b (assigns_in_expr shadowed a acc)
  | EUnop (_, a) -> assigns_in_expr shadowed a acc
  | EField (b, _) -> assigns_in_expr shadowed b acc
  | ECall (f, args) ->
      List.fold_left
        (fun a x -> assigns_in_expr shadowed x a)
        (assigns_in_expr shadowed f acc) args
  | EListLit xs | ETupleLit xs ->
      List.fold_left (fun a x -> assigns_in_expr shadowed x a) acc xs
  | ERecordLit (_, fs) ->
      List.fold_left (fun a (_, x) -> assigns_in_expr shadowed x a) acc fs
  | ESome x | EDecode (_, x) -> assigns_in_expr shadowed x acc
  | _ -> acc

(** Returns [(names, shadowed')] threading lexical shadowing
    sequentially through one block. *)
and assigns_in_stmt shadowed s acc : string list * string list =
  match s.s_kind with
  | SAssign (n, e) ->
      let acc = assigns_in_expr shadowed e acc in
      if List.mem n shadowed then (acc, shadowed) else (n :: acc, shadowed)
  | SLet { name; value; _ } ->
      (assigns_in_expr shadowed value acc, name :: shadowed)
  | SDestructure { binders; value; _ } ->
      ( assigns_in_expr shadowed value acc,
        List.map snd binders @ shadowed )
  | SRequire value | SReturn value | SExpr value ->
      (assigns_in_expr shadowed value acc, shadowed)
  | SIf (c, t, el) ->
      let acc = assigns_in_expr shadowed c acc in
      let acc = assigns_block shadowed t acc in
      let acc =
        match el with
        | Some el -> assigns_block shadowed el acc
        | None -> acc
      in
      (acc, shadowed)
  | SMatch (scrut, arms) ->
      let acc = assigns_in_expr shadowed scrut acc in
      let acc =
        List.fold_left
          (fun a arm ->
            assigns_block (arm.ma_binders @ shadowed) arm.ma_body a)
          acc arms
      in
      (acc, shadowed)
  | SFor (var, coll, body) ->
      let acc = assigns_in_expr shadowed coll acc in
      (assigns_block (var :: shadowed) body acc, shadowed)

and assigns_in_blocks blocks =
  List.fold_left
    (fun acc b -> assigns_block [] b acc)
    [] blocks

(** Outer variables (present in [env]) assigned inside [blocks], in
    first-assignment order, with their env entries. *)
and assigned_muts env blocks =
  let names = assigns_in_blocks blocks in
  let names =
    List.fold_left
      (fun acc n ->
        if List.mem n acc || lookup_env env n = None then acc else acc @ [ n ])
      [] names
  in
  List.filter_map
    (fun n ->
      match lookup_env env n with
      | Some en -> Some (n, en.lty, en)
      | None -> None)
    names

(** Pack the current values of [muts] from an environment into a
    join/accumulator value: Unit (0 muts), the single var (1 mut),
    or a synthetic record (>=2 muts). *)
and pack_var snapshot sp en0 env' =
  (* N4: read only the genuine outer binding (by oid), falling
     back to the outer-env snapshot; an inner shadowed binding
     with the same name is never read *)
  match lookup_oid env' en0.oid with
  | Some en -> IR.EVar (en.ir_name, sp)
  | None -> (
      match lookup_oid snapshot en0.oid with
      | Some en -> IR.EVar (en.ir_name, sp)
      | None -> IR.EVar (en0.ir_name, sp))

and pack_muts lctx sp muts snapshot =
  match muts with
  | [] -> (IR.TUnit, fun _ -> IR.EUnit sp)
  | [ (_name, _lty, _en) ] ->
      ( wire_ty lctx _lty, fun env' -> pack_var snapshot sp _en env')
  | _ ->
      let w =
        IR.TRecord
          {
            name = "ln_join";
            constr_tag = 0;
            arity = IR.Exact_arity;
            fields =
              List.mapi
                (fun i (_, lt, _) -> ("ln_f" ^ string_of_int i, wire_ty lctx lt))
                muts;
          }
      in
      ( w,
        fun env' ->
          IR.EMakeRecord
            ( w,
              List.map
                (fun (_, _, en0) -> pack_var snapshot sp en0 env')
                muts,
              sp ) )

(** Unpack a join/accumulator result var into [muts], binding fresh
    names and returning the updated env for the continuation. *)
and unpack_muts lctx sp muts result_var env =
  match muts with
  | [] -> (env, fun rest -> rest)
  | [ (name, _lt, en0) ] ->
      ( (name, { en0 with ir_name = result_var }) :: List.remove_assoc name env,
        fun rest -> rest )
  | _ ->
      let fresh_vars = List.map (fun (n, _, _) -> fresh lctx n) muts in
      let env' =
        List.fold_left2
          (fun acc (name, _lt, en0) fv ->
            (name, { en0 with ir_name = fv }) :: List.remove_assoc name acc)
          env muts fresh_vars
      in
      let wrap2 rest =
        let rec go i acc =
          if i < 0 then acc
          else
            let (fv, (_, lt, _)) = (List.nth fresh_vars i, List.nth muts i) in
            go (i - 1)
              (IR.ELet
                 (fv, wire_ty lctx lt,
                  IR.EProject (IR.EVar (result_var, sp), i, sp), acc, sp))
        in
        go (List.length muts - 1) rest
      in
      (env', wrap2)

(** C5: plan a for-loop accumulator threading outer [let mut] vars
    assigned in the body through the loop. *)
and for_plan lctx sp env body body_env =
  let muts = assigned_muts env [ body ] in
  match muts with
  | [] ->
      {
        fp_acc_ty = IR.TUnit;
        fp_acc_init = IR.EUnit sp;
        fp_acc_name = fresh lctx "facc";
        fp_body_env = body_env;
        fp_body_wrap = (fun x -> x);
        fp_body_base = (fun _ -> IR.EUnit sp);
        fp_after_env = (fun _ -> env);
        fp_after_wrap = (fun _rv x -> x);
      }
  | [ (name, lt, en0) ] ->
      let acc = fresh lctx name in
      {
        fp_acc_ty = wire_ty lctx lt;
        fp_acc_init = IR.EVar (en0.ir_name, sp);
        fp_acc_name = acc;
        fp_body_env =
          (name, { en0 with ir_name = acc })
          :: List.remove_assoc name body_env;
        fp_body_wrap = (fun x -> x);
        fp_body_base =
          (fun env' ->
            match lookup_oid env' en0.oid with
            | Some en -> IR.EVar (en.ir_name, sp)
            | None -> IR.EVar (acc, sp));
        fp_after_env =
          (fun rv ->
            (name, { en0 with ir_name = rv }) :: List.remove_assoc name env);
        fp_after_wrap = (fun _rv x -> x);
      }
  | _ ->
      let acc = fresh lctx "facc" in
      let unpack_vars = List.map (fun (n, _, _) -> fresh lctx n) muts in
      let body_env =
        List.fold_left2
          (fun accenv (name, _lt, en0) fv ->
            (name, { en0 with ir_name = fv })
            :: List.remove_assoc name accenv)
          body_env muts unpack_vars
      in
      (* N4: snapshot is the body env (accumulator unpack vars);
         inner shadows can never overwrite the outer accumulator *)
      let pack_w, pack_f = pack_muts lctx sp muts body_env in
      let wrap_from src_var vars body =
        let rec go i acc =
          if i < 0 then acc
          else
            let (_, lt, _) = List.nth muts i in
            go (i - 1)
              (IR.ELet
                 (List.nth vars i, wire_ty lctx lt,
                  IR.EProject (IR.EVar (src_var, sp), i, sp), acc, sp))
        in
        go (List.length muts - 1) body
      in
      let after_vars = List.map (fun (n, _, _) -> fresh lctx n) muts in
      let after_env =
        List.fold_left2
          (fun accenv (name, _lt, en0) fv ->
            (name, { en0 with ir_name = fv })
            :: List.remove_assoc name accenv)
          env muts after_vars
      in
      {
        fp_acc_ty = pack_w;
        fp_acc_init = pack_f env;
        fp_acc_name = acc;
        fp_body_env = body_env;
        fp_body_wrap = (fun body -> wrap_from acc unpack_vars body);
        fp_body_base = pack_f;
        fp_after_env = (fun _ -> after_env);
        fp_after_wrap = (fun rv rest -> wrap_from rv after_vars rest);
      }

(* N8/N4: Either join wire for partial-return statement branches:
   arm 0 = exited with a [ctx_wire] return value, arm 1 = fell
   through carrying the packed genuine outer muts. The continuation
   ([rest]) is lowered once after the join, never duplicated. *)
and either_wire ret_w join_w =
  IR.TVariant
    {
      name = "ln_either";
      arms =
        [
          { IR.arm_tag = 0; IR.arm_name = "ln_exit"; arm_fields = [ ("ln_r", ret_w) ] };
          {
            IR.arm_tag = 1;
            IR.arm_name = "ln_fall";
            arm_fields =
              (match join_w with IR.TUnit -> [] | w -> [ ("ln_j", w) ]);
          };
        ];
    }

(** Lower [stmts] with continuation [base] (outer env -> result).
    [ctx_wire] is the type of [return]/[reject] values in this
    block; [ret_wrap] converts such a value to the continuation's
    result type (identity at entry/fn roots, an Either-tagging
    wrap inside a partial-return join). *)
and lower_block lctx env stmts base ctx_wire ret_wrap =
  match stmts with
  | [] -> base env
  | stmt :: rest -> (
      let sp = stmt.s_span in
      match stmt.s_kind with
      | SLet { name; annot; value; _ } ->
          let hint =
            match annot with Some t -> wire_ty lctx t | None -> ctx_wire
          in
          let (vi, vw, vl) = lower_expr lctx env value hint in
          let fv = fresh lctx name in
          let lty =
            match annot with Some t -> t | None -> unwrap_borrow_ty' vl
          in
          (* N4: cons only — an outer binding of the same name stays
             below in the env list, findable by oid when packing *)
          let env' =
            (name, { ir_name = fv; lty; own_base = None; oid = fresh_oid () })
            :: env
          in
          IR.ELet (fv, vw, vi, lower_block lctx env' rest base ctx_wire ret_wrap, sp)
      | SDestructure { binders; value; _ } ->
          let (vi, vw, vl) = lower_expr lctx env value IR.TOpaqueData in
          let tmp = fresh lctx "destr" in
          let (_, _, fields) =
            match record_fields lctx vl with
            | Some x -> x
            | None -> ("", 0, [])
          in
          let rec go env' = function
            | [] -> lower_block lctx env' rest base ctx_wire ret_wrap
            | (fname, binder) :: tl ->
                let idx =
                  let rec find i = function
                    | [] -> -1
                    | f :: r -> if f.f_name = fname then i else find (i + 1) r
                  in
                  find 0 fields
                in
                if idx < 0 then
                  refuse "LINA-E-INTERNAL" sp
                    ("destructure of unknown field '" ^ fname ^ "'")
                else begin
                  let f = List.nth fields idx in
                  let fv = fresh lctx binder in
                  let env' =
                    (binder, { ir_name = fv; lty = f.f_ty; own_base = None; oid = fresh_oid () })
                    :: env'
                  in
                  IR.ELet
                    ( fv,
                      wire_ty lctx f.f_ty,
                      IR.EProject (IR.EVar (tmp, sp), idx, sp),
                      go env' tl,
                      sp )
                end
          in
          IR.ELet (tmp, vw, vi, go env binders, sp)
      | SRequire e ->
          let (ei, _, _) = lower_expr lctx env e IR.TBool in
          let u = fresh lctx "req" in
          IR.ELet
            (u, IR.TUnit, IR.ERequire (ei, sp), lower_block lctx env rest base ctx_wire ret_wrap, sp)
      | SReturn e ->
          let (ei, _, _) = lower_expr lctx env e ctx_wire in
          ret_wrap ei
      | SExpr e ->
          (* R2 low note: a definitely-exiting expression (reject or a
             diverging EIf) never reaches [rest]; skip dead statements
             after it instead of lowering them. *)
          if expr_definitely_exits e then
            let (ei, _, _) = lower_expr lctx env e ctx_wire in
            ret_wrap ei
          else begin
            let (ei, _, _) = lower_expr lctx env e IR.TUnit in
            let u = fresh lctx "stmt" in
            IR.ELet
              (u, IR.TUnit, ei, lower_block lctx env rest base ctx_wire ret_wrap, sp)
          end
      | SAssign (name, e) ->
          let en =
            match lookup_env env name with
            | Some en -> en
            | None ->
                refuse "LINA-E-INTERNAL" sp
                  ("assignment to unbound variable '" ^ name ^ "'")
          in
          let (ei, ew, _) = lower_expr lctx env e (wire_ty lctx en.lty) in
          let fv = fresh lctx name in
          (* cons only: preserves [en.oid] below for oid packing *)
          let env' = (name, { en with ir_name = fv }) :: env in
          IR.ELet (fv, ew, ei, lower_block lctx env' rest base ctx_wire ret_wrap, sp)
      | SIf (c, t, el) ->
          let (ci, _, _) = lower_expr lctx env c IR.TBool in
          let el = Option.value el ~default:[] in
          let t_def = block_definitely_exits t in
          let e_def = block_definitely_exits el in
          let t_may = block_may_exit t in
          let e_may = block_may_exit el in
          if t_def && e_def then
            IR.EIf
              ( ci,
                lower_block lctx env t base ctx_wire ret_wrap,
                lower_block lctx env el base ctx_wire ret_wrap,
                sp )
          else if (not t_may) && (not e_may) then
            (* both arms fall through: join muts once, rest once,
               rest lowered in the restored outer env *)
            let muts = assigned_muts env [ t; el ] in
            let (join_w, pack_f) = pack_muts lctx sp muts env in
            let joined =
              IR.EIf
                ( ci,
                  lower_block lctx env t pack_f ctx_wire (fun x -> x),
                  lower_block lctx env el pack_f ctx_wire (fun x -> x),
                  sp )
            in
            let rv = fresh lctx "join" in
            let (env', wrap) = unpack_muts lctx sp muts rv env in
            IR.ELet
              (rv, join_w, joined,
               wrap (lower_block lctx env' rest base ctx_wire ret_wrap),
               sp)
          else begin
            (* N4/N8: partial return — Either-join the branches
               (exit value | fallthrough pack), then run [rest]
               once in the restored outer env. Never [body @ rest]
               inside a branch env, never duplicated. *)
            let muts = assigned_muts env [ t; el ] in
            let (join_w, pack_f) = pack_muts lctx sp muts env in
            let ew = either_wire ctx_wire join_w in
            let fall_base env' =
              IR.EMakeVariant
                (ew, 1, (match muts with [] -> [] | _ -> [ pack_f env' ]), sp)
            in
            let ret_wrap_e ei =
              let u = fresh lctx "eret" in
              IR.ELet (u, ctx_wire, ei, IR.EMakeVariant (ew, 0, [ IR.EVar (u, sp) ], sp), sp)
            in
            let t_ir = lower_block lctx env t fall_base ctx_wire ret_wrap_e in
            let e_ir = lower_block lctx env el fall_base ctx_wire ret_wrap_e in
            let rv = fresh lctx "either" in
            let ev = fresh lctx "eexit" in
            let jv = fresh lctx "efall" in
            let (env', wrap) = unpack_muts lctx sp muts jv env in
            let fall_body =
              wrap (lower_block lctx env' rest base ctx_wire ret_wrap)
            in
            let arms =
              [
                { IR.arm_tag = 0; IR.binders = [ (ev, ctx_wire) ];
                  arm_body = ret_wrap (IR.EVar (ev, sp)) };
                { IR.arm_tag = 1;
                  binders = (match muts with [] -> [] | _ -> [ (jv, join_w) ]);
                  arm_body = fall_body };
              ]
            in
            IR.ELet
              ( rv, ew, IR.EIf (ci, t_ir, e_ir, sp),
                IR.EMatchVariant (IR.EVar (rv, sp), arms, sp), sp )
          end
      | SMatch (scrut, arms) ->
          lower_match lctx env sp scrut arms rest base ctx_wire ret_wrap
      | SFor (var, coll, body) ->
          lower_for lctx env sp var coll body rest base ctx_wire ret_wrap)

and lower_match lctx env sp scrut arms rest base ctx_wire ret_wrap =
  let (si, sw, sl) = lower_expr lctx env scrut IR.TOpaqueData in
  ignore sw;
  let arm_defs = List.map (fun a -> block_definitely_exits a.ma_body) arms in
  let arm_mays = List.map (fun a -> block_may_exit a.ma_body) arms in
  let all_def = List.for_all (fun d -> d) arm_defs && arms <> [] in
  let none_may = List.for_all (fun m -> not m) arm_mays in
  (* Build one IR arm; [body] is lowered with continuation [basef]
     and return conversion [wrapf] *)
  let build_arm arm body =
    match resolve_named lctx (unwrap_borrow_ty' sl) with
    | TOption elem ->
        if arm.ma_name = "Some" then begin
          let binder = List.hd arm.ma_binders in
          let fv = fresh lctx binder in
          let env_some =
            (binder, { ir_name = fv; lty = elem; own_base = None; oid = fresh_oid () })
            :: env
          in
          (0, [ (fv, wire_ty lctx elem) ],
           fun basef wrapf -> lower_block lctx env_some body basef ctx_wire wrapf)
        end else
          (1, [], fun basef wrapf -> lower_block lctx env body basef ctx_wire wrapf)
    | _ ->
        let decl_arms =
          match variant_decl lctx sl with Some (_, a) -> a | None -> []
        in
        let da =
          match List.find_opt (fun a -> a.a_name = arm.ma_name) decl_arms with
          | Some da -> da
          | None ->
              refuse "LINA-E-INTERNAL" sp
                ("match arm '" ^ arm.ma_name ^ "' not in variant")
        in
        let binders =
          List.map2
            (fun b f -> (fresh lctx b, wire_ty lctx f.f_ty))
            arm.ma_binders da.a_fields
        in
        let env'' =
          let rec zip3 acc bs bs2 fs =
            match (bs, bs2, fs) with
            | [], _, _ -> acc
            | b :: bs, (fv, _) :: bs2, f :: fs ->
                zip3
                  ((b, { ir_name = fv; lty = f.f_ty; own_base = None; oid = fresh_oid () })
                   :: acc)
                  bs bs2 fs
            | _ -> acc
          in
          zip3 env arm.ma_binders binders da.a_fields
        in
        (da.a_tag, binders, fun basef wrapf -> lower_block lctx env'' body basef ctx_wire wrapf)
  in
  if all_def then begin
    let ir_arms =
      List.map
        (fun arm ->
          let (tag, binders, build) = build_arm arm arm.ma_body in
          { IR.arm_tag = tag; IR.binders; arm_body = build base ret_wrap })
        arms
    in
    IR.EMatchVariant (si, ir_arms, sp)
  end else if none_may then begin
    (* all arms fall through: join muts once, rest once in outer env *)
    let muts =
      assigned_muts env (List.map (fun a -> a.ma_body) arms)
    in
    let (join_w, pack_f) = pack_muts lctx sp muts env in
    let ir_arms =
      List.map
        (fun arm ->
          let (tag, binders, build) = build_arm arm arm.ma_body in
          { IR.arm_tag = tag; IR.binders; arm_body = build pack_f (fun x -> x) })
        arms
    in
    let rv = fresh lctx "mjoin" in
    let (env', wrap) = unpack_muts lctx sp muts rv env in
    IR.ELet
      ( rv,
        join_w,
        IR.EMatchVariant (si, ir_arms, sp),
        wrap (lower_block lctx env' rest base ctx_wire ret_wrap),
        sp )
  end else begin
    (* N4/N8: Either-join arms (exit | fallthrough pack); rest once
       in restored outer env — never [arm_body @ rest] in arm env *)
    let muts =
      assigned_muts env (List.map (fun a -> a.ma_body) arms)
    in
    let (join_w, pack_f) = pack_muts lctx sp muts env in
    let ew = either_wire ctx_wire join_w in
    let fall_base env' =
      IR.EMakeVariant (ew, 1, (match muts with [] -> [] | _ -> [ pack_f env' ]), sp)
    in
    let ret_wrap_e ei =
      let u = fresh lctx "eret" in
      IR.ELet (u, ctx_wire, ei, IR.EMakeVariant (ew, 0, [ IR.EVar (u, sp) ], sp), sp)
    in
    let ir_arms =
      List.map
        (fun arm ->
          let (tag, binders, build) = build_arm arm arm.ma_body in
          { IR.arm_tag = tag; IR.binders; arm_body = build fall_base ret_wrap_e })
        arms
    in
    let rv = fresh lctx "meither" in
    let ev = fresh lctx "meexit" in
    let jv = fresh lctx "mefall" in
    let (env', wrap) = unpack_muts lctx sp muts jv env in
    let fall_body = wrap (lower_block lctx env' rest base ctx_wire ret_wrap) in
    let arms2 =
      [
        { IR.arm_tag = 0; IR.binders = [ (ev, ctx_wire) ];
          arm_body = ret_wrap (IR.EVar (ev, sp)) };
        { IR.arm_tag = 1;
          binders = (match muts with [] -> [] | _ -> [ (jv, join_w) ]);
          arm_body = fall_body };
      ]
    in
    IR.ELet
      ( rv, ew, IR.EMatchVariant (si, ir_arms, sp),
        IR.EMatchVariant (IR.EVar (rv, sp), arms2, sp), sp )
  end

and lower_for lctx env sp var coll body rest base ctx_wire ret_wrap =
  match coll.e_kind with
  | ERange (lo, hi, incl) ->
      let (loi, _, _) = lower_expr lctx env lo IR.TInt in
      let (hii, _, _) = lower_expr lctx env hi IR.TInt in
      let hii =
        if incl then IR.EBinop (IR.Add, hii, IR.EInt (Z.one, sp), sp) else hii
      in
      let bound =
        match (lo.e_kind, hi.e_kind) with
        | EInt lz, EInt hz ->
            (* compare in Z before any Z.to_int (zero overflow) *)
            let d = Z.sub hz lz in
            if Z.compare d (Z.of_int 4096) > 0 || Z.compare d (Z.of_int (-4096)) < 0 then
              4096
            else max 1 (min 4096 (Z.to_int d + (if incl then 1 else 0)))
        | _ -> 4096
      in
      let ix = fresh lctx var in
      let body_env0 =
        (var, { ir_name = ix; lty = TInt; own_base = None; oid = fresh_oid () })
        :: env
      in
      let plan = for_plan lctx sp env body body_env0 in
      let body_ir =
        plan.fp_body_wrap
          (* N7(3): reject inside the body is typed at the
             accumulator type, matching the loop result type *)
          (lower_block lctx plan.fp_body_env body plan.fp_body_base
             plan.fp_acc_ty (fun x -> x))
      in
      let loop =
        IR.EForRange (
          {
            IR.for_lo = loi;
            for_hi = hii;
            for_bound = bound;
            for_acc_ty = plan.fp_acc_ty;
            for_acc_init = plan.fp_acc_init;
            for_acc = plan.fp_acc_name;
            for_index = ix;
            for_stop = None;
            for_body = body_ir;
          }, sp)
      in
      let rv = fresh lctx "forres" in
      IR.ELet
        ( rv,
          plan.fp_acc_ty,
          loop,
          plan.fp_after_wrap rv
            (lower_block lctx (plan.fp_after_env rv) rest base ctx_wire ret_wrap),
          sp )
  | _ ->
      let (coll_ir, elem_lty) =
        match coll.e_kind with
        | EField ({ e_kind = EVar "tx"; _ }, fname)
          when lookup_env env "tx" = None ->
            let coll_ir =
              match fname with
              | "inputs" -> IR.TxInputs
              | "outputs" -> IR.TxOutputs
              | "signatories" -> IR.TxSignatories
              | "mint" -> IR.TxMintFlattened
              | _ -> IR.TxOutputs
            in
            let elem_lty =
              match fname with "signatories" -> TBytes | _ -> TOpaque
            in
            (coll_ir, elem_lty)
        | _ ->
            let (ci, _, cl) = lower_expr lctx env coll IR.TOpaqueData in
            let elem_lty =
              match resolve_named lctx (unwrap_borrow_ty' cl) with
              | TList et -> et
              | _ -> TOpaque
            in
            (IR.UserList ci, elem_lty)
      in
      let el = fresh lctx var and ix = fresh lctx "fix" in
      let body_env0 =
        (var, { ir_name = el; lty = elem_lty; own_base = None; oid = fresh_oid () })
        :: env
      in
      let plan = for_plan lctx sp env body body_env0 in
      let body_ir =
        plan.fp_body_wrap
          (lower_block lctx plan.fp_body_env body plan.fp_body_base
             plan.fp_acc_ty (fun x -> x))
      in
      let loop =
        IR.EFold (
          {
            IR.fold_coll = coll_ir;
            fold_acc_ty = plan.fp_acc_ty;
            fold_acc_init = plan.fp_acc_init;
            fold_acc = plan.fp_acc_name;
            fold_elem = el;
            fold_index = ix;
            fold_pred = None;
            fold_body = body_ir;
          }, sp)
      in
      let rv = fresh lctx "forres" in
      IR.ELet
        ( rv,
          plan.fp_acc_ty,
          loop,
          plan.fp_after_wrap rv
            (lower_block lctx (plan.fp_after_env rv) rest base ctx_wire ret_wrap),
          sp )

(* ---------- program assembly ---------- *)

let rec purpose_of_string = function
  | "spending" -> Cabol_kernel.Script_context.Spending
  | "minting" -> Cabol_kernel.Script_context.Minting
  | "certifying" -> Cabol_kernel.Script_context.Certifying
  | "rewarding" -> Cabol_kernel.Script_context.Rewarding
  | "voting" -> Cabol_kernel.Script_context.Voting
  | "proposing" -> Cabol_kernel.Script_context.Proposing
  | other -> refuse "LINA-E-PURP01" (dummy_span_fake ()) ("unknown purpose " ^ other)

and dummy_span_fake () =
  {
    Cabol_backend.Diagnostic.filename = "linada";
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 0;
  }

(** OwnInput runtime-inspection analysis: an [OwnInput] used only as
    a linear capability token (discharge prims [authorize_spend],
    [settle_lovelace], [settle_to], [settle_to_single_input],
    [reject], or passed to a helper that itself only discharges it)
    erases to [TUnit] like [MintAuth], skipping the entry
    [EFindUnique] over [TxInputs]. Any runtime read (own methods
    [lovelace]/[out_ref]/[datum]/[value]/[token_qty],
    [settle_to_tagged], [continue_state*], [thread_token], or any
    other mention) keeps the materialized [TxInInfo]. *)
let own_capability_prims =
  [ "authorize_spend"; "settle_lovelace"; "settle_to";
    "settle_to_single_input"; "reject" ]

let own_runtime_prims =
  [ "settle_to_tagged"; "continue_state"; "continue_state_funded";
    "thread_token" ]

let own_runtime_methods =
  [ "lovelace"; "out_ref"; "datum"; "value"; "token_qty" ]

let is_plain_own name e =
  match e.e_kind with
  | EVar n -> n = name
  | EUnop (Borrow, x) -> (match x.e_kind with EVar n -> n = name | _ -> false)
  | _ -> false

let rec own_expr_inspects insp fns name e =
  match e.e_kind with
  | EVar n -> n = name
  | EUnop (_, x) -> own_expr_inspects insp fns name x
  | EField (base, m) ->
      if is_plain_own name base then begin
        (* field access not via a call: conservatively inspecting *)
        ignore m; true
      end else own_expr_inspects insp fns name base
  | ECall (f, args) -> own_call_inspects insp fns name f args
  | EIf (c, t, el) ->
      own_expr_inspects insp fns name c
      || own_block_inspects insp fns name t
      || own_block_inspects insp fns name el
  | EBinop (_, a, b) ->
      own_expr_inspects insp fns name a || own_expr_inspects insp fns name b
  | ESome x | EDecode (_, x) -> own_expr_inspects insp fns name x
  | EListLit xs | ETupleLit xs ->
      List.exists (own_expr_inspects insp fns name) xs
  | ERecordLit (_, fs) ->
      List.exists (fun (_, x) -> own_expr_inspects insp fns name x) fs
  | _ -> false

and own_call_inspects insp fns name f args =
  match f.e_kind with
  | EField (base, m) ->
      if is_plain_own name base then
        (List.mem m own_runtime_methods)
        || (m <> "own_script_input_count"
            && not (List.mem m own_capability_prims)
            && not (List.mem m own_runtime_prims))
        || List.exists (own_expr_inspects insp fns name) args
      else
        own_expr_inspects insp fns name base
        || List.exists (own_expr_inspects insp fns name) args
  | EVar prim ->
      if List.mem prim own_capability_prims then
        (match args with
         | first :: rest ->
             (not (is_plain_own name first)
              && own_expr_inspects insp fns name first)
             || List.exists (own_expr_inspects insp fns name) rest
         | [] -> List.exists (own_expr_inspects insp fns name) args)
      else if List.mem prim own_runtime_prims then
        (match args with
         | first :: _ when is_plain_own name first -> true
         | _ -> List.exists (own_expr_inspects insp fns name) args)
      else (
        match List.find_opt (fun (n, _) -> n = prim) fns with
        | Some _ ->
            List.exists snd
              (List.mapi
                 (fun i a ->
                   ( i,
                     if is_plain_own name a then
                       Option.value
                         (Hashtbl.find_opt insp (prim, i)) ~default:false
                     else own_expr_inspects insp fns name a ))
                 args)
        | None -> List.exists (own_expr_inspects insp fns name) args)
  | _ ->
      own_expr_inspects insp fns name f
      || List.exists (own_expr_inspects insp fns name) args

and own_block_inspects insp fns name stmts =
  List.exists (own_stmt_inspects insp fns name) stmts

and own_stmt_inspects insp fns name s =
  match s.s_kind with
  | SLet { value; _ } -> own_expr_inspects insp fns name value
  | SDestructure { value; _ } -> own_expr_inspects insp fns name value
  | SRequire e | SReturn e | SExpr e -> own_expr_inspects insp fns name e
  | SAssign (n, e) -> n = name || own_expr_inspects insp fns name e
  | SIf (c, t, el) ->
      own_expr_inspects insp fns name c
      || own_block_inspects insp fns name t
      || (match el with Some el -> own_block_inspects insp fns name el | None -> false)
  | SMatch (scrut, arms) ->
      own_expr_inspects insp fns name scrut
      || List.exists (fun a -> own_block_inspects insp fns name a.ma_body) arms
  | SFor (_, coll, body) ->
      own_expr_inspects insp fns name coll
      || own_block_inspects insp fns name body

let rec ast_expr_calls names e =
  match e.e_kind with
  | ECall (f, args) ->
      (match f.e_kind with EVar n -> List.mem n names | _ -> false)
      || ast_expr_calls names f
      || List.exists (ast_expr_calls names) args
  | EIf (c, t, el) ->
      ast_expr_calls names c || ast_block_calls names t || ast_block_calls names el
  | EBinop (_, a, b) -> ast_expr_calls names a || ast_expr_calls names b
  | EUnop (_, a) | ESome a | EDecode (_, a) -> ast_expr_calls names a
  | EField (a, _) -> ast_expr_calls names a
  | EListLit xs | ETupleLit xs -> List.exists (ast_expr_calls names) xs
  | ERecordLit (_, fs) -> List.exists (fun (_, x) -> ast_expr_calls names x) fs
  | _ -> false

and ast_block_calls names stmts = List.exists (ast_stmt_calls names) stmts

and ast_stmt_calls names s =
  match s.s_kind with
  | SLet { value; _ } | SDestructure { value; _ } | SRequire value
  | SReturn value | SExpr value | SAssign (_, value) ->
      ast_expr_calls names value
  | SIf (c, t, el) ->
      ast_expr_calls names c || ast_block_calls names t
      || (match el with Some el -> ast_block_calls names el | None -> false)
  | SMatch (scrut, arms) ->
      ast_expr_calls names scrut
      || List.exists (fun a -> ast_block_calls names a.ma_body) arms
  | SFor (_, coll, body) ->
      ast_expr_calls names coll || ast_block_calls names body

let compute_own_inspecting ck =
  let insp : (string * int, bool) Hashtbl.t = Hashtbl.create 16 in
  let types = Hashtbl.create 32 in
  List.iter (fun (n, d) -> Hashtbl.replace types n d) ck.Linada_check.ck_types;
  let is_own ty =
    let rec go ty =
      match ty with
      | TBorrow t -> go t
      | TNamed "OwnInput" -> true
      | TNamed n -> (
          match Hashtbl.find_opt types n with
          | Some { d_kind = DAlias { aliased; _ }; _ } -> go aliased
          | _ -> false)
      | _ -> false
    in
    go ty
  in
  let changed = ref true in
  while !changed do
    changed := false;
    List.iter
      (fun (_, (fd : fn_decl)) ->
        List.iteri
          (fun i prm ->
            if is_own prm.p_ty
               && not (Option.value (Hashtbl.find_opt insp (fd.fn_name, i)) ~default:false)
               && own_block_inspects insp ck.Linada_check.ck_fns prm.p_name fd.fn_body
            then begin
              Hashtbl.replace insp (fd.fn_name, i) true;
              changed := true
            end)
          fd.fn_params)
      ck.Linada_check.ck_fns
  done;
  insp

let script_param_env v =
  List.map
    (fun prm ->
      (prm.p_name, { ir_name = prm.p_name; lty = prm.p_ty; own_base = None; oid = fresh_oid () }))
    v.v_params

let build_fn lctx (_name, fd) =
  if Hashtbl.mem lctx.built_fns fd.fn_name then ()
  else if List.mem fd.fn_name !(lctx.building) then ()
  else begin
    lctx.building := fd.fn_name :: !(lctx.building);
    let fvs = List.map (fun prm -> fresh lctx prm.p_name) fd.fn_params in
    let owner_params =
      match
        List.find_opt
          (fun v -> List.exists (fun g -> g.fn_name = fd.fn_name) v.v_fns)
          lctx.ck.Linada_check.ck_validators
      with
      | Some v -> script_param_env v
      | None -> []
    in
    let env_list =
      owner_params
      @ List.map2
          (fun (i, prm) fv ->
            let lty =
              if own_param_erased lctx fd.fn_name i prm then TNamed "__never"
              else unwrap_borrow_ty' prm.p_ty
            in
            (prm.p_name,
             { ir_name = fv; lty; own_base = None; oid = fresh_oid () }))
          (List.mapi (fun i prm -> (i, prm)) fd.fn_params) fvs
    in
    let ret_lty = Option.value fd.fn_return ~default:TUnit in
    let ret_wire = wire_ty lctx ret_lty in
    let base_ir =
      if ret_wire = IR.TUnit then IR.EUnit fd.fn_span
      else if block_definitely_exits fd.fn_body then
        (* placeholder only: checker proved every path returns *)
        IR.EReject (ret_wire, "unreachable fn fallthrough", fd.fn_span)
      else
        refuse "LINA-E-INTERNAL" fd.fn_span
          "fn may fall through without producing its declared return type"
    in
    let body = lower_block lctx env_list fd.fn_body (fun _ -> base_ir) ret_wire (fun x -> x) in
    let decl =
      {
        IR.fn_name = fn_ir_name fd.fn_name;
        fn_params =
          List.map2
            (fun (i, prm) fv ->
              ( fv,
                if own_param_erased lctx fd.fn_name i prm then IR.TUnit
                else wire_ty lctx prm.p_ty ))
            (List.mapi (fun i prm -> (i, prm)) fd.fn_params) fvs;
        fn_return = ret_wire;
        fn_body = body;
        fn_span = fd.fn_span;
      }
    in
    Hashtbl.replace lctx.built_fns fd.fn_name decl;
    lctx.building := List.filter (( <> ) fd.fn_name) !(lctx.building)
  end

let lower_entry lctx v e =
  let sp0 = e.e_span in
  let failthrough_base =
    if block_definitely_exits e.e_body then
      (* placeholder only: checker requires every path to return/reject *)
      IR.EReject (IR.TBool, "unreachable entry fallthrough", sp0)
    else
      refuse "LINA-E-INTERNAL" sp0
        "entrypoint may fall through without return/reject"
  in
  let basef (_env : env) = failthrough_base in
  match e.e_purpose with
  | "spending" -> (
      match e.e_params with
      | [ own; datum; redeemer ] ->
          let own_in = fresh lctx own.p_name in
          let datum_var = fresh lctx datum.p_name in
          let redeemer_var = fresh lctx redeemer.p_name in
          let own_erased =
            not
              (own_block_inspects lctx.own_insp
                 lctx.ck.Linada_check.ck_fns own.p_name e.e_body)
          in
          let env =
            script_param_env v
            @ [
              (own.p_name,
               { ir_name = own_in;
                 lty = (if own_erased then TNamed "__never" else TNamed "OwnInput");
                 own_base = None; oid = fresh_oid () });
              (datum.p_name,
               { ir_name = datum_var; lty = datum.p_ty; own_base = None; oid = fresh_oid () });
              (redeemer.p_name,
               { ir_name = redeemer_var; lty = redeemer.p_ty; own_base = None; oid = fresh_oid () });
            ]
          in
          let core = lower_block lctx env e.e_body basef IR.TBool (fun x -> x) in
          (* C6: script params get the same FAM-2 ingress guards *)
          let core =
            List.fold_left
              (fun acc prm ->
                guard_value lctx prm.p_ty (IR.EVar (prm.p_name, sp0)) acc sp0 0)
              core v.v_params
          in
          let core =
            guard_value lctx datum.p_ty (IR.EVar (datum_var, sp0)) core sp0 0
          in
          let core =
            guard_value lctx redeemer.p_ty (IR.EVar (redeemer_var, sp0)) core sp0 0
          in
          let elem = fresh lctx "ownelem" and ix = fresh lctx "ownix" in
          let findunique =
            IR.EFindUnique (
              {
                IR.find_coll = IR.TxInputs;
                find_elem = elem;
                find_index = ix;
                find_pred =
                  IR.EBinop
                    ( IR.Eq,
                      IR.ETxInProj (IR.InOutRef, IR.EVar (elem, sp0), sp0),
                      IR.EOwnTxOutRef sp0,
                      sp0 );
                find_ty = IR.TOpaqueData;
                find_body = IR.EVar (elem, sp0);
              }, sp0)
          in
          let core =
            IR.ELet
              ( redeemer_var,
                wire_ty lctx redeemer.p_ty,
                IR.ERedeemer (wire_ty lctx redeemer.p_ty, sp0),
                core,
                sp0 )
          in
          let core =
            IR.ELet
              ( datum_var,
                wire_ty lctx datum.p_ty,
                IR.EDatum (wire_ty lctx datum.p_ty, sp0),
                core,
                sp0 )
          in
          if own_erased then IR.ELet (own_in, IR.TUnit, IR.EUnit sp0, core, sp0)
          else IR.ELet (own_in, IR.TOpaqueData, findunique, core, sp0)
      | _ -> refuse "LINA-E-LIN06" sp0 "bad spending params at lowering")
  | "minting" -> (
      match e.e_params with
      | [ auth; redeemer ] ->
          let auth_var = fresh lctx auth.p_name in
          let redeemer_var = fresh lctx redeemer.p_name in
          let env =
            script_param_env v
            @ [
              (auth.p_name,
               { ir_name = auth_var; lty = TNamed "MintAuth"; own_base = None; oid = fresh_oid () });
              (redeemer.p_name,
               { ir_name = redeemer_var; lty = redeemer.p_ty; own_base = None; oid = fresh_oid () });
            ]
          in
          (* Share the mint folds across arms: bind count/allneg once
             at the entry when the body uses the mint prims, instead
             of duplicating a TxMintFlattened fold per arm. Both folds
             are pure and decode-fail exactly where the per-arm folds
             did, so accept/reject parity is preserved. *)
          let uses_count =
            ast_block_calls
              [ "mint_single_token"; "authorize_mint"; "burn_only";
                "consume_mint" ]
              e.e_body
          in
          let uses_allneg = ast_block_calls [ "burn_only" ] e.e_body in
          let fused = uses_count && uses_allneg in
          let count_fold =
            if uses_count && not fused then Some (mint_count_fold lctx sp0) else None
          in
          let allneg_fold =
            if uses_allneg && not fused then Some (mint_allneg_fold lctx sp0) else None
          in
          let res_var = if fused then Some (fresh lctx "mintres") else None in
          let count_var =
            if fused then Some (fresh lctx "mintcount")
            else Option.map (fun _ -> fresh lctx "mintcount") count_fold
          in
          let allneg_var =
            if fused then Some (fresh lctx "mintallneg")
            else Option.map (fun _ -> fresh lctx "mintallneg") allneg_fold
          in
          let prev_count = !(lctx.mint_count_var) in
          let prev_allneg = !(lctx.mint_allneg_var) in
          lctx.mint_count_var := count_var;
          lctx.mint_allneg_var := allneg_var;
          let core = lower_block lctx env e.e_body basef IR.TBool (fun x -> x) in
          lctx.mint_count_var := prev_count;
          lctx.mint_allneg_var := prev_allneg;
          let core =
            List.fold_left
              (fun acc prm ->
                guard_value lctx prm.p_ty (IR.EVar (prm.p_name, sp0)) acc sp0 0)
              core v.v_params
          in
          let core =
            guard_value lctx redeemer.p_ty (IR.EVar (redeemer_var, sp0)) core sp0 0
          in
          let core =
            IR.ELet
              ( redeemer_var,
                wire_ty lctx redeemer.p_ty,
                IR.ERedeemer (wire_ty lctx redeemer.p_ty, sp0),
                core,
                sp0 )
          in
          let core = IR.ELet (auth_var, IR.TUnit, IR.EUnit sp0, core, sp0) in
          if fused then begin
            match res_var, count_var, allneg_var with
            | Some rv, Some cv, Some av ->
                IR.ELet
                  ( rv, mint_fused_wire, mint_fused_fold lctx sp0,
                    IR.ELet
                      ( cv, IR.TInt, IR.EProject (IR.EVar (rv, sp0), 0, sp0),
                        IR.ELet
                          ( av, IR.TBool, IR.EProject (IR.EVar (rv, sp0), 1, sp0),
                            core, sp0 ),
                        sp0 ),
                    sp0 )
            | _ -> core
          end else begin
            let core =
              match allneg_var, allneg_fold with
              | Some av, Some af -> IR.ELet (av, IR.TBool, af, core, sp0)
              | _ -> core
            in
            match count_var, count_fold with
            | Some cv, Some cf -> IR.ELet (cv, IR.TInt, cf, core, sp0)
            | _ -> core
          end
      | _ -> refuse "LINA-E-LIN06" sp0 "bad minting params at lowering")
  | _ ->
      (* generic purposes: first param = decoded ScriptInfo subject,
         second = redeemer; >=3 params refused by the checker *)
      let subj_arg =
        match e.e_purpose with
        | "certifying" -> IR.SICert
        | "proposing" -> IR.SIProposal
        | "voting" -> IR.SIVoter
        | "rewarding" -> IR.SIRewardCred
        | _ -> IR.SICert
      in
      let rec build_env idx params env lets =
        match params with
        | [] -> (env, lets)
        | prm :: rest ->
            let fv = fresh lctx prm.p_name in
            let w = wire_ty lctx prm.p_ty in
            if idx >= 2 then
              refuse "LINA-E-INTERNAL" sp0
                "generic-purpose entrypoint with >=3 parameters";
            let src =
              if idx = 0 then
                IR.EUnop (IR.DecodeData w, IR.EScriptInfoArg (subj_arg, sp0), sp0)
              else IR.ERedeemer (w, sp0)
            in
            let src_ty = w in
            let env' =
              (prm.p_name, { ir_name = fv; lty = prm.p_ty; own_base = None; oid = fresh_oid () }) :: env
            in
            build_env (idx + 1) rest env' ((fv, src_ty, src) :: lets)
      in
      let (env, lets) = build_env 0 e.e_params (script_param_env v) [] in
      let core = lower_block lctx env e.e_body basef IR.TBool (fun x -> x) in
      let core =
        List.fold_left
          (fun acc prm ->
            guard_value lctx prm.p_ty (IR.EVar (prm.p_name, sp0)) acc sp0 0)
          core v.v_params
      in
      let core =
        List.fold_left
          (fun acc prm ->
            match List.assoc_opt prm.p_name env with
            | Some en -> guard_value lctx prm.p_ty (IR.EVar (en.ir_name, sp0)) acc sp0 0
            | None -> acc)
          core e.e_params
      in
      List.fold_left
        (fun acc (fv, ty, src) -> IR.ELet (fv, ty, src, acc, sp0))
        core lets

let program_of_checked ?(guards_on = true) ck =
  let types = Hashtbl.create 32 in
  List.iter (fun (n, d) -> Hashtbl.replace types n d) ck.Linada_check.ck_types;
  let lctx =
    {
      ck;
      types;
      counter = ref 0;
      built_fns = Hashtbl.create 16;
      building = ref [];
      consts = ck.Linada_check.ck_consts;
      const_visiting = ref [];
      guards_on;
      own_insp = compute_own_inspecting ck;
      mint_count_var = ref None;
      mint_allneg_var = ref None;
    }
  in
  List.iter (build_fn lctx) ck.Linada_check.ck_fns;
  let fns = Hashtbl.fold (fun _ d acc -> d :: acc) lctx.built_fns [] in
  let script_params =
    let acc = ref [] in
    List.iter
      (fun v ->
        List.iter
          (fun prm ->
            if List.exists (fun (n, _) -> n = prm.p_name) !acc then
              refuse "LINA-E-PARAM01" prm.p_span
                "duplicate script param name across validators";
            acc := (prm.p_name, wire_ty lctx prm.p_ty) :: !acc)
          v.v_params)
      ck.Linada_check.ck_validators;
    List.rev !acc
  in
  let entries =
    List.concat_map
      (fun v -> List.map (fun e -> (v, e)) v.v_entries)
      ck.Linada_check.ck_validators
  in
  if entries = [] then
    refuse "LINA-E-PURP01" ck.ck_program.prog_span
      "no entrypoint declared (need spending/minting/... validate)";
  let prog_name =
    match ck.Linada_check.ck_validators with
    | v :: _ -> v.v_name
    | [] -> ln_name "linada"
  in
  let (purpose, body) =
    match entries with
    | [ (v, e) ] ->
        (Some (purpose_of_string e.e_purpose), lower_entry lctx v e)
    | _ ->
        let seen = ref [] in
        let arms =
          List.map
            (fun (v, e) ->
              if List.mem e.e_purpose !seen then
                refuse "LINA-E-PURP01" e.e_span
                  "duplicate entrypoint purpose";
              seen := e.e_purpose :: !seen;
              {
                IR.dispatch_purpose = purpose_of_string e.e_purpose;
                dispatch_body = lower_entry lctx v e;
              })
            entries
        in
        (None, IR.EDispatch (arms, ck.ck_program.prog_span))
  in
  let prog =
    {
      IR.prog_name = ln_name prog_name; language_id = Some "linada";
      purpose;
      script_params;
      check_policy = (if guards_on then IR.Strict_lengths else IR.Lenient_lengths);
      source_path = ck.ck_program.prog_span.filename;
      fns;
      body = IR.ERequire (body, ck.ck_program.prog_span);
    }
  in
  match IR.validate prog with Ok () -> Ok prog | Error ds -> Error ds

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
            { AP.pe_name = n; AP.pe_shape = shape; pe_label = label })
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
  try
    let prog_sx = Linada_parse.parse_source ~path source in
    let ck = Linada_check.check_program prog_sx in
    let guards_on =
      Option.fold ~none:true
        ~some:(fun cp -> cp.Cabol_common.Check_policy.fault_guards)
        cabol_checks
    in
    (match program_of_checked ~guards_on ck with
    | Error ds -> Error ds
    | Ok prog -> (
        let params =
          match params_sidecar with
          | None -> Ok None
          | Some sc -> (
              match bind_sidecar prog ~sidecar:sc with
              | Ok p -> Ok (Some p)
              | Error ds -> Error ds)
        in
        match params with
        | Error ds -> Error ds
        | Ok params ->
            let config =
              {
                (Cabol_backend.Backend_config.default ()) with
                Cabol_backend.Backend_config.language_id = "linada";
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
              ?params ?debug_labels ?cabol_checks config prog))
  with Refuse (code, sp, msg, help, related) ->
    Error
      [
        D.error ~code ~message:msg ~primary:sp ?help ~related
          ~origin:(origin_of_code code) ~language_id:"linada" ();
      ]
