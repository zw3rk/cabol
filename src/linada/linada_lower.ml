(** LinAda lowering to [Cardano_ir]: structured TBool bodies wrapped
    once at the root in [ERequire] (zero [EHalt], zero [EListMem]).
    Linear capabilities erase to zero-overhead IR (own input =
    find-unique over [TxInputs] on [EOwnTxOutRef]). *)
open Linada_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let refuse code sp msg = raise (Refuse (code, sp, msg))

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
}

let fresh lctx prefix =
  incr lctx.counter;
  "ln_" ^ sanitize prefix ^ "_" ^ string_of_int !(lctx.counter)

type env_entry = {
  ir_name : string;
  lty : ty;
  own_base : string option;
}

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
  | TPosix -> IR.TPosixTime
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
  | TTuple ts -> IR.TTuple (List.map (wire_ty lctx) ts)
  | TBorrow t -> wire_ty lctx t
  | TNamed n -> (
      match n with
      | "OwnInput" | "MintAuth" -> IR.TOpaqueData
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

let rec alias_range lctx ty =
  match ty with
  | TNamed n -> (
      match Hashtbl.find_opt lctx.types n with
      | Some { d_kind = DAlias { range; _ }; _ } -> range
      | _ -> None)
  | TBorrow t -> alias_range lctx t
  | _ -> None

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

let require_range lctx sp expr lo hi rest =
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      ( IR.And,
        IR.EBinop (IR.Lte, IR.EInt (lo, sp), expr, sp),
        IR.EBinop (IR.Lte, expr, IR.EInt (hi, sp), sp),
        sp )
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)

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
        | Some { d_kind = DAlias { range = Some _; aliased; _ }; _ } ->
            ignore aliased;
            true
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
  if depth > 16 then rest
  else
    match alias_range lctx ty with
    | Some (lo, hi) -> require_range lctx sp expr lo hi rest
    | None -> (
        match resolve_named lctx ty with
        | TLovelace ->
            require_range lctx sp expr Z.zero lovelace_max rest
        | TBps -> require_range lctx sp expr Z.zero (Z.of_string "10000") rest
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

let own_policy_bytes sp =
  IR.EUnop (IR.UnBData, IR.EScriptSubject sp, sp)

let mint_count_expr lctx sp =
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

let mint_allneg_expr lctx sp =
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
  let raw = IR.EUnop (IR.EncodeUtf8, IR.EBytes (Bytes.of_string s, sp), sp) in
  match hint with
  | IR.THash28 | IR.THash32 | IR.TAssetName ->
      IR.EUnop (IR.DecodeData hint, IR.EUnop (IR.BData, raw, sp), sp)
  | IR.TOpaqueData -> IR.EUnop (IR.BData, raw, sp)
  | _ -> raw

let lookup_env env name = List.assoc_opt name env

let own_vars base =
  ("ln_" ^ base ^ "_in", "ln_" ^ base ^ "_out")

let base_of_env_entry (en : env_entry) =
  match en.own_base with
  | Some b -> b
  | None -> "own"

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
        (bytes_wrap hint b sp, IR.TBytes, TBytes)
      end
  | EStr s -> (string_wrap hint s sp, IR.TBytes, TBytes)
  | EBool b -> (IR.EBool (b, sp), IR.TBool, TBool)
  | ENone _ -> (
      let w =
        match hint with
        | IR.TOption _ as o -> o
        | _ -> IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData }
      in
      let none_tag =
        match w with IR.TOption { none_tag; _ } -> none_tag | _ -> 1
      in
      (IR.EMakeVariant (w, none_tag, [], sp), w, TOption TOpaque))
  | ESome x ->
      let (xi, _, _) = lower_expr lctx env x IR.TOpaqueData in
      let (xw, _, xl) = lower_expr lctx env x IR.TOpaqueData in
      ignore xw;
      let xw = wire_ty lctx xl in
      let w = IR.TOption { some_tag = 0; none_tag = 1; elem = xw } in
      (IR.EMakeVariant (w, 0, [ xi ], sp), w, TOption xl)
  | EVar n -> (
      match lookup_env env n with
      | Some en -> (IR.EVar (en.ir_name, sp), wire_ty lctx en.lty, en.lty)
      | None -> (
          match List.assoc_opt n lctx.consts with
          | Some cd -> lower_expr lctx env cd.c_value hint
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
              | _ -> (IR.EReject (hint, "linada: unbound variable", sp), hint, TInt)))))
  | EListLit xs ->
      let elem_wire =
        match hint with IR.TList et -> et | _ -> IR.TOpaqueData
      in
      let rec build = function
        | [] -> IR.EListNil (elem_wire, sp)
        | x :: rest ->
            let (xi, _, _) = lower_expr lctx env x elem_wire in
            IR.EListCons (xi, build rest, sp)
      in
      let elem_lty =
        match xs with
        | x :: _ ->
            let (_, _, lt) = lower_expr lctx env x elem_wire in
            lt
        | [] -> (match hint_lty_of_wire hint with Some t -> t | None -> TOpaque)
      in
      (build xs, IR.TList elem_wire, TList elem_lty)
  | ETupleLit [] -> (IR.EUnit sp, IR.TUnit, TUnit)
  | ETupleLit xs ->
      let parts = List.map (fun x -> lower_expr lctx env x IR.TOpaqueData) xs in
      let fields =
        List.mapi (fun i (_, w, _) -> ("ln_f" ^ string_of_int i, w)) parts
      in
      let w =
        IR.TRecord
          {
            name = "ln_tuple";
            constr_tag = 0;
            arity = IR.Exact_arity;
            fields;
          }
      in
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
      | None -> (IR.EReject (hint, "linada: bad record literal", sp), hint, TInt))
  | EField (base, fname) -> (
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
          if idx < 0 then (IR.EReject (hint, "linada: bad field", sp), hint, TInt)
          else begin
            let f = List.nth fields idx in
            (IR.EProject (bi, idx, sp), wire_ty lctx f.f_ty, f.f_ty)
          end)
      | None -> (IR.EReject (hint, "linada: field on non-record", sp), hint, TInt))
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
      let (ri, _, _) = lower_expr lctx env r lh in
      let li2 =
        if is_cmp && op <> Eq && op <> Neq then li else li
      in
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
      ( guard_value lctx t (IR.EVar (v, sp)) (IR.EVar (v, sp)) sp 0,
        w,
        t )
      |> ignore;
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
      let (ci, _, _) = lower_expr lctx env c IR.TBool in
      let base =
        if hint = IR.TUnit then IR.EUnit sp
        else IR.EReject (hint, "linada: if fallthrough", sp)
      in
      ( IR.EIf
          ( ci,
            lower_block lctx env t base hint,
            lower_block lctx env el base hint,
            sp ),
        hint,
        TBool )
  | ERange _ -> (IR.EReject (hint, "linada: range as value", sp), hint, TInt)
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
    (fun a h -> let (i, _, _) = lower_expr lctx env a h in i)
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
          | "fee" -> (IR.ETxFee sp, IR.TInt, TInt)
          | "tx_id" -> (IR.ETxId sp, IR.THash32, THash32)
          | "own_policy" ->
              (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp),
               IR.THash28,
               TPolicyId)
          | "minted_qty" ->
              let a = lower_args lctx env args [ IR.THash28; IR.TAssetName ] in
              (IR.EMintQty (List.nth a 0, List.nth a 1, sp), IR.TInt, TInt)
          | _ -> (IR.EReject (hint, "linada: unknown tx method", sp), hint, TInt))
      | _ -> (
          let eno =
            match base.e_kind with
            | EVar n -> lookup_env env n
            | EUnop (Borrow, { e_kind = EVar n; _ }) -> lookup_env env n
            | _ -> None
          in
          let (bi, bw, bl) = lower_expr lctx env base IR.TOpaqueData in
          ignore bw;
          match resolve_named lctx (unwrap_borrow_ty' bl) with
          | TNamed "OwnInput" ->
              let own_base =
                match eno with Some en -> base_of_env_entry en | None -> "own"
              in
              let (own_in, own_out) = own_vars own_base in
              (match m with
              | "lovelace" ->
                  (IR.ETxOutProj (IR.OutLovelace, IR.EVar (own_out, sp), sp), IR.TInt, TInt)
              | "out_ref" ->
                  (IR.ETxInProj (IR.InOutRef, IR.EVar (own_in, sp), sp),
                   IR.TOpaqueData,
                   TOpaque)
              | "datum" ->
                  (IR.ETxOutProj (IR.OutInlineDatum, IR.EVar (own_out, sp), sp),
                   IR.TOpaqueData,
                   TOpaque)
              | "value" ->
                  (IR.ETxOutProj (IR.OutValueData, IR.EVar (own_out, sp), sp),
                   IR.value_ty,
                   TNamed "LinearValue")
              | "token_qty" ->
                  let a = lower_args lctx env args [ IR.THash28; IR.TAssetName ] in
                  ( IR.ETxOutProj
                      (IR.OutAsset { policy = List.nth a 0; token = List.nth a 1 },
                       IR.EVar (own_out, sp),
                       sp),
                    IR.TInt,
                    TInt )
              | "own_script_input_count" ->
                  (own_script_input_count_expr lctx sp, IR.TInt, TInt)
              | _ -> (IR.EReject (hint, "linada: unknown accessor", sp), hint, TInt))
          | TNamed "LinearValue" -> (
              match m with
              | "lovelace" -> (IR.EValueLovelace (bi, sp), IR.TInt, TInt)
              | "token_qty" ->
                  let a = lower_args lctx env args [ IR.THash28; IR.TAssetName ] in
                  (IR.EValueQty (bi, List.nth a 0, List.nth a 1, sp), IR.TInt, TInt)
              | _ -> (IR.EReject (hint, "linada: unknown accessor", sp), hint, TInt))
          | _ -> (IR.EReject (hint, "linada: unknown method", sp), hint, TInt)))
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
          let (xi, _, xl) = lower_expr lctx env (List.hd args) IR.TOpaqueData in
          let w = IR.TOption { some_tag = 0; none_tag = 1; elem = wire_ty lctx xl } in
          (IR.EMakeVariant (w, 0, [ xi ], sp), w, TOption xl)
      | "own_policy" ->
          (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp),
           IR.THash28,
           TPolicyId)
      | ("settle_lovelace" | "settle_to" | "settle_to_tagged"
        | "settle_to_single_input" | "authorize_spend") as prim -> (
          let own_arg = List.hd args in
          let own_base =
            match own_arg.e_kind with
            | EVar n -> (
                match lookup_env env n with
                | Some en -> base_of_env_entry en
                | None -> "own")
            | EUnop (Borrow, { e_kind = EVar n; _ }) -> (
                match lookup_env env n with
                | Some en -> base_of_env_entry en
                | None -> "own")
            | _ -> "own"
          in
          let (own_in, _) = own_vars own_base in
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
      | "continue_state" -> (
          let own_in = "ln_own_in" in
          ignore own_in;
          let own_arg = List.hd args in
          let own_base =
            match own_arg.e_kind with
            | EVar n -> (
                match lookup_env env n with
                | Some en -> base_of_env_entry en
                | None -> "own")
            | _ -> "own"
          in
          let (_, own_out) = own_vars own_base in
          let (pol_ir, tok_ir, datum_ir, datum_lty) =
            if List.length args = 4 then begin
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
          let acc = fresh lctx "csacc" and el = fresh lctx "csel" in
          let ix = fresh lctx "csix" in
          let encoded =
            IR.EUnop (IR.EncodeData (wire_ty lctx datum_lty), datum_ir, sp)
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
                                  encoded,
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
                          ( IR.OutAsset { policy = pol_ir; token = tok_ir },
                            IR.EVar (own_out, sp),
                            sp ),
                        IR.EInt (Z.one, sp),
                        sp ),
                    IR.EBinop
                      ( IR.Eq,
                        IR.EMintQty (pol_ir, tok_ir, sp),
                        IR.EInt (Z.zero, sp),
                        sp ),
                    sp ),
                sp )
          in
          (IR.ERequire (cond, sp), IR.TUnit, TUnit))
      | "thread_token" -> (
          let recv = List.hd args in
          let own_base =
            match recv.e_kind with
            | EUnop (Borrow, { e_kind = EVar n; _ }) -> (
                match lookup_env env n with
                | Some en -> base_of_env_entry en
                | None -> "own")
            | EVar n -> (
                match lookup_env env n with
                | Some en -> base_of_env_entry en
                | None -> "own")
            | _ -> "own"
          in
          let (_, own_out) = own_vars own_base in
          let a =
            lower_args lctx env (List.tl args) [ IR.THash28; IR.TAssetName ]
          in
          let qty =
            IR.ETxOutProj
              ( IR.OutAsset { policy = List.nth a 0; token = List.nth a 1 },
                IR.EVar (own_out, sp),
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
                List.map (fun prm -> wire_ty lctx prm.p_ty) fd.fn_params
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
              | _ -> (IR.EReject (hint, "linada: unknown call", sp), hint, TInt))))
  | _ -> (IR.EReject (hint, "linada: not callable", sp), hint, TInt)

and lower_block lctx env stmts base ctx_wire =
  match stmts with
  | [] -> base
  | stmt :: rest -> (
      let sp = stmt.s_span in
      match stmt.s_kind with
      | SLet { name; annot; value; _ } ->
          let hint =
            match annot with Some t -> wire_ty lctx t | None -> ctx_wire
          in
          let (vi, vw, vl) = lower_expr lctx env value hint in
          let fv = fresh lctx name in
          let own_base =
            match value.e_kind with
            | EUnop (Borrow, { e_kind = EVar n; _ }) -> (
                match lookup_env env n with
                | Some en -> en.own_base
                | None -> None)
            | EVar n -> (
                match lookup_env env n with
                | Some en -> en.own_base
                | None -> None)
            | _ -> None
          in
          let lty =
            match annot with Some t -> t | None -> unwrap_borrow_ty' vl
          in
          let env' =
            (name, { ir_name = fv; lty; own_base }) :: List.remove_assoc name env
          in
          IR.ELet (fv, vw, vi, lower_block lctx env' rest base ctx_wire, sp)
      | SDestructure { binders; value; _ } ->
          let (vi, vw, vl) = lower_expr lctx env value IR.TOpaqueData in
          let tmp = fresh lctx "destr" in
          let (_, _, fields) =
            match record_fields lctx vl with
            | Some x -> x
            | None -> ("", 0, [])
          in
          let rec go env' = function
            | [] -> lower_block lctx env' rest base ctx_wire
            | (fname, binder) :: tl ->
                let idx =
                  let rec find i = function
                    | [] -> 0
                    | f :: r -> if f.f_name = fname then i else find (i + 1) r
                  in
                  find 0 fields
                in
                let f = List.nth fields idx in
                let fv = fresh lctx binder in
                let env' =
                  (binder, { ir_name = fv; lty = f.f_ty; own_base = None })
                  :: List.remove_assoc binder env'
                in
                IR.ELet
                  ( fv,
                    wire_ty lctx f.f_ty,
                    IR.EProject (IR.EVar (tmp, sp), idx, sp),
                    go env' tl,
                    sp )
          in
          IR.ELet (tmp, vw, vi, go env binders, sp)
      | SRequire e ->
          let (ei, _, _) = lower_expr lctx env e IR.TBool in
          let u = fresh lctx "req" in
          IR.ELet
            (u, IR.TUnit, IR.ERequire (ei, sp), lower_block lctx env rest base ctx_wire, sp)
      | SReturn e ->
          let (ei, _, _) = lower_expr lctx env e ctx_wire in
          ei
      | SExpr e ->
          if is_reject_expr e then
            let (ei, _, _) = lower_expr lctx env e ctx_wire in
            ei
          else begin
            let (ei, _, _) = lower_expr lctx env e IR.TUnit in
            let u = fresh lctx "stmt" in
            IR.ELet
              (u, IR.TUnit, ei, lower_block lctx env rest base ctx_wire, sp)
          end
      | SAssign (name, e) ->
          let en =
            match lookup_env env name with
            | Some en -> en
            | None -> { ir_name = fresh lctx name; lty = TInt; own_base = None }
          in
          let (ei, ew, _) = lower_expr lctx env e (wire_ty lctx en.lty) in
          let fv = fresh lctx name in
          let env' =
            (name, { en with ir_name = fv }) :: List.remove_assoc name env
          in
          IR.ELet (fv, ew, ei, lower_block lctx env' rest base ctx_wire, sp)
      | SIf (c, t, el) ->
          let (ci, _, _) = lower_expr lctx env c IR.TBool in
          let el = Option.value el ~default:[] in
          IR.EIf
            ( ci,
              lower_block lctx env (t @ rest) base ctx_wire,
              lower_block lctx env (el @ rest) base ctx_wire,
              sp )
      | SMatch (scrut, arms) ->
          let (si, sw, sl) = lower_expr lctx env scrut IR.TOpaqueData in
          ignore sw;
          (match resolve_named lctx (unwrap_borrow_ty' sl) with
          | TOption elem -> (
              let find_arm name =
                List.find (fun a -> a.ma_name = name) arms
              in
              let some_arm = find_arm "Some" in
              let none_arm = find_arm "None" in
              let fv = fresh lctx (List.hd some_arm.ma_binders) in
              let env_some =
                (List.hd some_arm.ma_binders,
                 { ir_name = fv; lty = elem; own_base = None })
                :: env
              in
              IR.EMatchVariant
                ( si,
                  [
                    {
                      IR.arm_tag = 0;
                      IR.binders = [ (fv, wire_ty lctx elem) ];
                      arm_body =
                        lower_block lctx env_some (some_arm.ma_body @ rest) base ctx_wire;
                    };
                    {
                      IR.arm_tag = 1;
                      IR.binders = [];
                      arm_body =
                        lower_block lctx env (none_arm.ma_body @ rest) base ctx_wire;
                    };
                  ],
                  sp ))
          | _ ->
          let decl_arms =
            match variant_decl lctx sl with Some (_, a) -> a | None -> []
          in
          let ir_arms =
            List.map
              (fun arm ->
                let da =
                  List.find (fun a -> a.a_name = arm.ma_name) decl_arms
                in
                let binders =
                  List.map
                    (fun f -> (fresh lctx f.f_name, wire_ty lctx f.f_ty))
                    da.a_fields
                in
                let env' =
                  let rec zip3 acc bs vs fs =
                    match (bs, vs, fs) with
                    | [], _, _ -> acc
                    | b :: bs, (fv, _) :: vs, f :: fs ->
                        zip3
                          ((b, { ir_name = fv; lty = f.f_ty; own_base = None }) :: acc)
                          bs vs fs
                    | _ -> acc
                  in
                  zip3 env arm.ma_binders binders da.a_fields
                in
                {
                  IR.arm_tag = da.a_tag;
                  IR.binders;
                  arm_body = lower_block lctx env' (arm.ma_body @ rest) base ctx_wire;
                })
              arms
          in
          IR.EMatchVariant (si, ir_arms, sp))
      | SFor (var, coll, body) -> (
          let u = fresh lctx "for" in
          match coll.e_kind with
          | ERange (lo, hi, incl) ->
              let (loi, _, _) = lower_expr lctx env lo IR.TInt in
              let (hii, _, _) = lower_expr lctx env hi IR.TInt in
              let hii =
                if incl then IR.EBinop (IR.Add, hii, IR.EInt (Z.one, sp), sp)
                else hii
              in
              let bound =
                match (lo.e_kind, hi.e_kind) with
                | EInt lz, EInt hz ->
                    let w = Z.to_int (Z.sub hz lz) + (if incl then 1 else 0) in
                    max 1 (min 4096 w)
                | _ -> 4096
              in
              let acc = fresh lctx "fracc" and ix = fresh lctx var in
              let env' =
                (var, { ir_name = ix; lty = TInt; own_base = None })
                :: List.remove_assoc var env
              in
              let loop =
                IR.EForRange (
                  {
                    IR.for_lo = loi;
                    for_hi = hii;
                    for_bound = bound;
                    for_acc_ty = IR.TUnit;
                    for_acc_init = IR.EUnit sp;
                    for_acc = acc;
                    for_index = ix;
                    for_stop = None;
                    for_body = lower_block lctx env' body (IR.EUnit sp) IR.TUnit;
                  }, sp)
              in
              IR.ELet
                (u, IR.TUnit, loop, lower_block lctx env rest base ctx_wire, sp)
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
                match fname with
                | "signatories" -> TBytes
                | _ -> TOpaque
              in
              let (loop, _) = fold_loop lctx env sp var coll_ir elem_lty body in
              IR.ELet
                (u, IR.TUnit, loop, lower_block lctx env rest base ctx_wire, sp)
          | _ ->
              let (ci, _, cl) = lower_expr lctx env coll IR.TOpaqueData in
              let elem_lty =
                match resolve_named lctx (unwrap_borrow_ty' cl) with
                | TList et -> et
                | _ -> TOpaque
              in
              let (loop, _) =
                fold_loop lctx env sp var (IR.UserList ci) elem_lty body
              in
              IR.ELet
                (u, IR.TUnit, loop, lower_block lctx env rest base ctx_wire, sp)))

and is_reject_expr = function
  | { e_kind = ECall ({ e_kind = EVar "reject"; _ }, _); _ } -> true
  | _ -> false

and fold_loop lctx env sp var coll elem_lty body =
  let acc = fresh lctx "facc" and el = fresh lctx var and ix = fresh lctx "fix" in
  let env' =
    (var, { ir_name = el; lty = elem_lty; own_base = None })
    :: List.remove_assoc var env
  in
  ( IR.EFold (
      {
        IR.fold_coll = coll;
        fold_acc_ty = IR.TUnit;
        fold_acc_init = IR.EUnit sp;
        fold_acc = acc;
        fold_elem = el;
        fold_index = ix;
        fold_pred = None;
        fold_body = lower_block lctx env' body (IR.EUnit sp) IR.TUnit;
      }, sp),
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

let script_param_env v =
  List.map
    (fun prm ->
      (prm.p_name, { ir_name = prm.p_name; lty = prm.p_ty; own_base = None }))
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
          (fun prm fv ->
            (prm.p_name,
             { ir_name = fv; lty = unwrap_borrow_ty' prm.p_ty; own_base = None }))
          fd.fn_params fvs
    in
    let ret_lty = Option.value fd.fn_return ~default:TUnit in
    let ret_wire = wire_ty lctx ret_lty in
    let base =
      if ret_wire = IR.TUnit then IR.EUnit fd.fn_span
      else IR.EReject (ret_wire, "linada: fn fallthrough", fd.fn_span)
    in
    let body = lower_block lctx env_list fd.fn_body base ret_wire in
    let decl =
      {
        IR.fn_name = fn_ir_name fd.fn_name;
        fn_params =
          List.map2 (fun prm fv -> (fv, wire_ty lctx prm.p_ty)) fd.fn_params fvs;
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
  let failthrough_base = IR.EReject (IR.TBool, "linada: entry fallthrough", sp0) in
  match e.e_purpose with
  | "spending" -> (
      match e.e_params with
      | [ own; datum; redeemer ] ->
          let own_base = sanitize own.p_name in
          let (own_in, own_out) = own_vars own_base in
          let datum_var = fresh lctx datum.p_name in
          let redeemer_var = fresh lctx redeemer.p_name in
          let env =
            script_param_env v
            @ [
              (own.p_name,
               { ir_name = own_in; lty = TNamed "OwnInput"; own_base = Some own_base });
              (datum.p_name,
               { ir_name = datum_var; lty = datum.p_ty; own_base = None });
              (redeemer.p_name,
               { ir_name = redeemer_var; lty = redeemer.p_ty; own_base = None });
            ]
          in
          let core = lower_block lctx env e.e_body failthrough_base IR.TBool in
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
          let core =
            IR.ELet
              ( own_out,
                IR.TOpaqueData,
                IR.ETxInProj (IR.InOutput, IR.EVar (own_in, sp0), sp0),
                core,
                sp0 )
          in
          IR.ELet (own_in, IR.TOpaqueData, findunique, core, sp0)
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
               { ir_name = auth_var; lty = TNamed "MintAuth"; own_base = None });
              (redeemer.p_name,
               { ir_name = redeemer_var; lty = redeemer.p_ty; own_base = None });
            ]
          in
          let core = lower_block lctx env e.e_body failthrough_base IR.TBool in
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
          IR.ELet (auth_var, IR.TUnit, IR.EUnit sp0, core, sp0)
      | _ -> refuse "LINA-E-LIN06" sp0 "bad minting params at lowering")
  | _ ->
      (* generic purposes: first param = decoded ScriptInfo subject,
         second = redeemer, extras = unit dummies *)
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
            let src =
              if idx = 0 then
                IR.EUnop (IR.DecodeData w, IR.EScriptInfoArg (subj_arg, sp0), sp0)
              else if idx = 1 then IR.ERedeemer (w, sp0)
              else IR.EUnit sp0
            in
            let src_ty = if idx >= 2 then IR.TUnit else w in
            let env' =
              (prm.p_name, { ir_name = fv; lty = prm.p_ty; own_base = None }) :: env
            in
            build_env (idx + 1) rest env' ((fv, src_ty, src) :: lets)
      in
      let (env, lets) = build_env 0 e.e_params (script_param_env v) [] in
      let core = lower_block lctx env e.e_body failthrough_base IR.TBool in
      let core =
        List.fold_left
          (fun acc prm ->
            match List.assoc_opt prm.p_name env with
            | Some en -> guard_value lctx prm.p_ty (IR.EVar (en.ir_name, sp0)) acc sp0 0
            | None -> acc)
          core e.e_params
      in
      let _ = v in
      List.fold_left
        (fun acc (fv, ty, src) -> IR.ELet (fv, ty, src, acc, sp0))
        core lets

let program_of_checked ck =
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
      IR.prog_name = ln_name prog_name;
      purpose;
      script_params;
      check_policy = IR.Strict_lengths;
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
    (match program_of_checked ck with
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
  with Refuse (code, sp, msg) ->
    Error
      [
        D.error ~code ~message:msg ~primary:sp ~origin:D.Typing
          ~language_id:"linada" ();
      ]
