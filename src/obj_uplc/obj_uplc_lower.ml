(** Obj-uplC lowering to [Cardano_ir] in direct TUnit continuation
    mode (validator entries) / value mode (helpers). All compiler
    binders carry the [ou_] prefix. *)
open Obj_uplc_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module Ck = Obj_uplc_check

let refuse code sp msg = Obj_uplc_ast.refuse code sp msg

let sanitize s =
  let buf = Buffer.create (String.length s * 2) in
  let hexdigit n = "0123456789abcdef".[n] in
  String.iter
    (fun c ->
       if
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
       then Buffer.add_char buf c
       else if c = '_' then Buffer.add_string buf "__"
       else begin
         let n = Char.code c in
         Buffer.add_char buf '_'; Buffer.add_char buf 'h';
         Buffer.add_char buf (hexdigit (n / 16));
         Buffer.add_char buf (hexdigit (n mod 16));
         Buffer.add_char buf '_'
       end)
    s;
  Buffer.contents buf

let ou_name n = "ou_" ^ sanitize n
let fn_ir_name sel = "ou_fn_" ^ sanitize sel

type lctx = {
  ck : Ck.checked;
  types : (string, type_decl) Hashtbl.t;
  counter : int ref;
  guards_on : bool;
  helpers : (string, method_decl * validator_decl) Hashtbl.t;
  (* W4B 3c: user script-parameter names the backend binds directly;
     generated binders must never reuse them. *)
  reserved : (string, unit) Hashtbl.t;
}

let fresh lctx prefix =
  let rec go () =
    incr lctx.counter;
    let n = "ou_" ^ sanitize prefix ^ "_" ^ string_of_int !(lctx.counter) in
    if Hashtbl.mem lctx.reserved n then go () else n
  in
  go ()

type entry = { ir_name : string; ety : ty }
type env = (string * entry) list

let lookup env name =
  match List.assoc_opt name env with
  | Some e -> e
  | None ->
      refuse "OU-E-INTERNAL" (dummy_span "") ("unknown variable at lowering: " ^ name)

let mint_entry_wire =
  IR.TRecord
    {
      name = "ou_mintentry";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        [
          ("ou_policy", IR.TBytes);
          ("ou_token", IR.TBytes);
          ("ou_qty", IR.TInt);
        ];
    }

let join_wire ws =
  IR.TRecord
    {
      name = "ou_join";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        List.mapi (fun i w -> ("ou_f" ^ string_of_int i, w)) ws;
    }

let rec wire_ty_depth lctx ty visiting =
  match ty with
  | TListOf t -> IR.TList (wire_ty_depth lctx t visiting)
  | TOptionOf t ->
      (* R2: Option wires as a two-arm TVariant (Some@0/None@1) —
         EMakeVariant refuses TOption-typed construction, so
         [@Some]/[@None] literals could not compile at all. *)
      IR.TVariant
        {
          name = "OuOption";
          arms =
            [
              {
                IR.arm_tag = 0;
                arm_name = "Some";
                arm_fields =
                  [ ("value", wire_ty_depth lctx t visiting) ];
              };
              { IR.arm_tag = 1; arm_name = "None"; arm_fields = [] };
            ];
        }
  | TNamed n -> (
      match n with
      | "Int" | "Lovelace" | "Bps" -> IR.TInt
      | "Bool" -> IR.TBool
      | "Bytes" -> IR.TBytes
      | "Data" -> IR.TOpaqueData
      | "Pkh" | "PolicyId" | "ScriptHash" -> IR.THash28
      | "Hash32" | "TxId" -> IR.THash32
      | "AssetName" | "TokenName" -> IR.TAssetName
      (* R2 representation change: PosixTime shares the integer wire
         (datum encoding and fence/decode paths already treat
         TInt/TPosixTime identically), so an integer literal bound to
         a PosixTime declaration type-checks instead of dying with
         CIR-E-TYPE on the strict ELet check. *)
      | "PosixTime" -> IR.TInt
      | "void" | "Void" | "Unit" | "TxInfo" | "Self" -> IR.TUnit
      | "TxOut" | "TxIn" | "TxOutRef" -> IR.TOpaqueData
      | "MintEntry" -> mint_entry_wire
      | _ -> (
          if List.mem n visiting then IR.TOpaqueData
          else
            match Hashtbl.find_opt lctx.types n with
            | Some { d_kind = DRecord { tag; fields; _ }; _ } ->
                IR.TRecord
                  {
                    name = ou_name n;
                    constr_tag = tag;
                    arity = IR.Exact_arity;
                    fields =
                      List.map
                        (fun f ->
                           (ou_name f.f_name, wire_ty_depth lctx f.f_ty (n :: visiting)))
                        fields;
                  }
            | Some { d_kind = DVariant { arms; _ }; _ } ->
                IR.TVariant
                  {
                    name = ou_name n;
                    arms =
                      List.map
                        (fun a ->
                           {
                             IR.arm_tag = a.a_tag;
                             arm_name = ou_name a.a_name;
                             arm_fields =
                               List.map
                                 (fun f ->
                                    ( ou_name f.f_name,
                                      wire_ty_depth lctx f.f_ty (n :: visiting) ))
                                 a.a_fields;
                           })
                        arms;
                  }
            | Some { d_kind = DOpaque; _ } -> IR.TOpaqueData
            | None -> IR.TOpaqueData))

let wire_ty lctx ty = wire_ty_depth lctx ty []

let rec ty_needs_guard lctx ty depth =
  (* R1-D2: past the depth-16 cap, answer conservatively [true] for
     EVERY constructor so callers recurse into [guard_value], whose
     depth check refuses with [OU-E-GUARD]. Answering [false] here
     short-circuited [List]/[Option] (and variant-arm) guards and
     silently admitted unguarded depth-17 ingress values. *)
  if depth > 16 then true
  else
    match ty with
    | TNamed ("Lovelace" | "Bps" | "Pkh" | "PolicyId" | "ScriptHash" | "Hash32"
              | "AssetName" | "TokenName") ->
        true
    | TNamed n -> (
        match Hashtbl.find_opt lctx.types n with
        | Some { d_kind = DRecord { fields; _ }; _ } ->
            List.exists
              (fun f -> ty_needs_guard lctx f.f_ty (depth + 1))
              fields
        | Some { d_kind = DVariant { arms; _ }; _ } ->
            List.exists
              (fun a ->
                 List.exists
                   (fun f -> ty_needs_guard lctx f.f_ty (depth + 1))
                   a.a_fields)
              arms
        | _ -> false)
    | TListOf t | TOptionOf t -> ty_needs_guard lctx t (depth + 1)

let require_range lctx sp w expr lo hi rest =
  let v = fresh lctx "gv" in
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      ( IR.And,
        IR.EBinop (IR.Lte, IR.EInt (lo, sp), IR.EVar (v, sp), sp),
        IR.EBinop (IR.Lte, IR.EVar (v, sp), IR.EInt (hi, sp), sp),
        sp )
  in
  IR.ELet
    (v, w, expr, IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp), sp)

let require_len_eq lctx sp expr want rest =
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      (IR.Eq, IR.EUnop (IR.ByteLength, expr, sp), IR.EInt (Z.of_int want, sp), sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)

let require_len_le lctx sp expr want rest =
  let u = fresh lctx "guard" in
  let cond =
    IR.EBinop
      (IR.Lte, IR.EUnop (IR.ByteLength, expr, sp), IR.EInt (Z.of_int want, sp), sp)
  in
  IR.ELet (u, IR.TUnit, IR.ERequire (cond, sp), rest, sp)

let rec guard_value lctx ty expr rest sp depth =
  if depth > 16 then
    (* R2: refuse loudly instead of silently skipping guards past the
       depth-16 cap (which would admit unguarded values). *)
    refuse "OU-E-GUARD" sp
      "ingress guard depth exceeds 16: type is nested too deeply to \
       guard soundly"
  else if not lctx.guards_on then rest
  else
    match ty with
    | TNamed "Lovelace" ->
        require_range lctx sp IR.TInt expr Z.zero lovelace_max rest
    | TNamed "Bps" ->
        require_range lctx sp IR.TInt expr Z.zero bps_max rest
    | TNamed ("Pkh" | "PolicyId" | "ScriptHash") ->
        require_len_eq lctx sp expr 28 rest
    | TNamed "Hash32" -> require_len_eq lctx sp expr 32 rest
    | TNamed ("AssetName" | "TokenName") -> require_len_le lctx sp expr 32 rest
    | TNamed n -> (
        match Hashtbl.find_opt lctx.types n with
        | Some { d_kind = DRecord { fields; _ }; _ } ->
            List.fold_left
              (fun acc (i, f) ->
                 guard_value lctx f.f_ty (IR.EProject (expr, i, sp)) acc sp
                   (depth + 1))
              rest
              (List.mapi (fun i f -> (i, f)) fields)
        | Some { d_kind = DVariant { arms; _ }; _ } ->
            if
              not
                (List.exists
                   (fun a ->
                      List.exists
                        (fun f -> ty_needs_guard lctx f.f_ty (depth + 1))
                        a.a_fields)
                   arms)
            then rest
            else begin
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
                            guard_value lctx f.f_ty (IR.EVar (v, sp)) acc sp
                              (depth + 1))
                         (IR.EUnit sp) binders a.a_fields
                     in
                     { IR.arm_tag = a.a_tag; IR.binders; arm_body = body })
                  arms
              in
              let u = fresh lctx "vguard" in
              IR.ELet (u, IR.TUnit, IR.EMatchVariant (expr, ir_arms, sp), rest, sp)
            end
        | _ -> rest)
    | TOptionOf t ->
        if not (ty_needs_guard lctx t (depth + 1)) then rest
        else begin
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
                    {
                      arm_tag = 0;
                      IR.binders = [ (v, wire_ty lctx t) ];
                      arm_body = some_body;
                    };
                    { arm_tag = 1; IR.binders = []; arm_body = IR.EUnit sp };
                  ],
                  sp ),
              rest,
              sp )
        end
    | TListOf t ->
        if not (ty_needs_guard lctx t (depth + 1)) then rest
        else begin
          let ev = fresh lctx "lelem" and av = fresh lctx "lacc" in
          let iv = fresh lctx "lidx" in
          let body =
            guard_value lctx t (IR.EVar (ev, sp)) (IR.EUnit sp) sp (depth + 1)
          in
          let u = fresh lctx "lguard" in
          IR.ELet
            ( u,
              IR.TUnit,
              IR.EFold
                ({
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
        end

let bytes_of_hex s =
  let n = String.length s / 2 in
  let b = Bytes.create n in
  let v c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> 10 + Char.code c - Char.code 'a'
    | 'A' .. 'F' -> 10 + Char.code c - Char.code 'A'
    | _ -> 0
  in
  for i = 0 to n - 1 do
    Bytes.set b i (Char.chr ((v s.[2 * i] * 16) + v s.[(2 * i) + 1]))
  done;
  b

(* ---------- expression lowering ---------- *)
let find_variant_arm_l lctx arm_name =
  let acc = ref [] in
  Hashtbl.iter
    (fun tname d ->
       match d.d_kind with
       | DVariant { arms; _ } ->
           List.iter
             (fun a ->
                if String.equal a.a_name arm_name then
                  acc := (tname, a) :: !acc)
             arms
       | _ -> ())
    lctx.types;
  match !acc with
  | [ x ] -> x
  | _ ->
      refuse "OU-E-INTERNAL"
        (dummy_span lctx.ck.ck_program.prog_span.filename)
        ("variant arm not unique: " ^ arm_name)

let record_field_index lctx ty field =
  match ty with
  | TNamed "MintEntry" -> (
      match field with "policy" -> 0 | "token" -> 1 | "qty" -> 2 | _ -> 9)
  | TNamed n -> (
      match Hashtbl.find_opt lctx.types n with
      | Some { d_kind = DRecord { fields; _ }; _ } ->
          let rec go i = function
            | [] -> refuse "OU-E-INTERNAL" (dummy_span "") ("no field " ^ field)
            | f :: rest ->
                if String.equal f.f_name field then i else go (i + 1) rest
          in
          go 0 fields
      | _ -> refuse "OU-E-INTERNAL" (dummy_span "") "field on non-record")
  | TListOf _ | TOptionOf _ -> 9

(* R1-D4: the SINGLE builtin-selector table lives in the checker
   ([Obj_uplc_check.builtin_selector_table]); this alias is the
   lowerer's view of it. [typeof_lower] derives its guard from this
   table, and message-send lowering below dispatches on exactly
   these [(receiver, selector)] pairs. (R1-5a: the old hand-copied
   whitelist rejected implemented selectors such as [TxInfo fee],
   so [tx fee] failed to compile; R1-D4 extends the same lockstep
   to the checker, which had omitted [TxIn inlineDatum] /
   [hasInlineDatum].) *)
let builtin_selector_returns : (string * string * ty) list =
  Ck.builtin_selector_returns

let rec typeof_lower lctx env e =
  match e.e_kind with
  | EVar n -> (lookup env n).ety
  | ERecordLit (n, _) -> TNamed n
  | EVariantLit ("Some", _, [ a ]) -> TOptionOf (typeof_lower lctx env a)
  | EVariantLit ("None", _, _) -> TOptionOf (TNamed "Int")
  | EVariantLit (name, _, _) ->
      let (tname, _) = find_variant_arm_l lctx name in
      TNamed tname
  | EField (root, f) -> (
      match typeof_lower lctx env root with
      | TNamed "MintEntry" -> (
          match f with
          | "policy" -> TNamed "PolicyId"
          | "token" -> TNamed "AssetName"
          | _ -> TNamed "Int")
      | TNamed n -> (
          match Hashtbl.find_opt lctx.types n with
          | Some { d_kind = DRecord { fields; _ }; _ } ->
              (List.find (fun fd -> String.equal fd.f_name f) fields).f_ty
          | _ -> TNamed "Int")
      | t -> t)
  | EBinop (op, _, _) -> (
      match op with
      | Eq | Neq | Lt | Lte | Gt | Gte | And | Or -> TNamed "Bool"
      | _ -> TNamed "Int")
  | EUnop (Not, _) -> TNamed "Bool"
  | EUnop (Neg, _) -> TNamed "Int"
  | EInt _ -> TNamed "Int"
  | EHex h -> if String.length h mod 2 = 0 then TNamed "Bytes" else TNamed "Int"
  | EEncode _ -> TNamed "Data"
  | EDecode (t, _) -> t
  | EStr _ -> TNamed "Bytes"
  | EBool _ -> TNamed "Bool"
  | EMsgSend (recv, parts, args, _) ->
      let sel = Ck.selector_string parts args in
      let recv_is_self =
        match recv.e_kind with EVar "self" -> true | _ -> false
      in
      if recv_is_self then
        match sel with
        | "txInfo" -> TNamed "TxInfo"
        | "ownPolicy" -> TNamed "PolicyId"
        | "ownScriptHash" -> TNamed "ScriptHash"
        | "ownTxOutRef" -> TNamed "TxOutRef"
        | _ -> (
            match Hashtbl.find_opt lctx.helpers sel with
            | Some (m, _) -> m.m_ret
            (* W4B 3g: unknown sends are refused here too, never
               silently typed as Int. *)
            | None ->
                refuse "OU-E-SEL" e.e_span
                  (Printf.sprintf "unknown self selector '%s'" sel))
      else
        let rt = typeof_lower lctx env recv in
        (match rt with
         | TNamed recv_ty -> (
             match
               List.find_opt
                 (fun (t, s, _) -> String.equal t recv_ty && String.equal s sel)
                 builtin_selector_returns
             with
             | Some (_, _, ret) -> ret
             (* W4B 3g: unknown receiver sends refuse, never default
                to Int. The guard derives from the single dispatch
                table [builtin_selector_returns]. *)
             | None ->
                 refuse "OU-E-SEL" e.e_span
                   (Printf.sprintf "unknown selector '%s'" sel))
         | _ ->
             refuse "OU-E-SEL" e.e_span
               (Printf.sprintf "unknown selector '%s'" sel))

let signed_by_expr lctx sp h =
  let acc = fresh lctx "sgacc" and el = fresh lctx "sgel" and ix = fresh lctx "sgix" in
  IR.EFold
    ({
      IR.fold_coll = IR.TxSignatories;
      fold_acc_ty = IR.TBool;
      fold_acc_init = IR.EBool (false, sp);
      fold_acc = acc;
      fold_elem = el;
      fold_index = ix;
      fold_pred = None;
      fold_body =
        IR.EBinop
          (IR.Or, IR.EVar (acc, sp), IR.EBinop (IR.Eq, IR.EVar (el, sp), h, sp), sp);
    }, sp)

let paid_lovelace_expr lctx sp pkh =
  let acc = fresh lctx "pdacc" and el = fresh lctx "pdel" and ix = fresh lctx "pdix" in
  IR.EFold
    ({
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
  IR.EFold
    ({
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
                  (IR.OutAsset { policy = pol; token = tok }, IR.EVar (el, sp), sp),
                sp ),
            IR.EVar (acc, sp),
            sp );
    }, sp)

(* R2 representation coercion: a bytes-like initializer (e.g. a hex
   or string literal, wire TBytes) bound to a bytes-like declaration
   (Pkh/Hash32/PolicyId/…, wire THash28/THash32/…) otherwise dies at
   the strict IR ELet/ECall checks with CIR-E-TYPE. Coerce through
   EncodeData/DecodeData, which retypes and keeps the declared
   wire's runtime length check. Int-like types already share the
   TInt wire (PosixTime fix), so no coercion fires there. *)
let is_bytes_like_wire = function
  | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName -> true
  | _ -> false

let coerce_to_ty lctx sp to_ty from_ty e =
  let dw = wire_ty lctx to_ty and aw = wire_ty lctx from_ty in
  if IR.equal_ty dw aw then e
  else if is_bytes_like_wire dw && is_bytes_like_wire aw then
    IR.EUnop (IR.DecodeData dw, IR.EUnop (IR.EncodeData aw, e, sp), sp)
  else e

let rec lower_expr lctx env (e : expr) =
  let sp = e.e_span in
  match e.e_kind with
  | EInt z -> IR.EInt (z, sp)
  | EHex h ->
      if String.length h mod 2 = 0 then IR.EBytes (bytes_of_hex h, sp)
      else IR.EInt (Z.of_string_base 16 h, sp)
  | EStr s -> IR.EBytes (Bytes.of_string s, sp)
  | EBool b -> IR.EBool (b, sp)
  | EVar n -> IR.EVar ((lookup env n).ir_name, sp)
  | EField (root, f) ->
      let idx = record_field_index lctx (typeof_lower lctx env root) f in
      IR.EProject (lower_expr lctx env root, idx, sp)
  | EEncode sub ->
      let w = wire_ty lctx (typeof_lower lctx env sub) in
      IR.EUnop (IR.EncodeData w, lower_expr lctx env sub, sp)
  | EDecode (ty, sub) ->
      IR.EUnop (IR.DecodeData (wire_ty lctx ty), lower_expr lctx env sub, sp)
  | ERecordLit (name, fields) -> (
      match Hashtbl.find_opt lctx.types name with
      | Some { d_kind = DRecord { fields = decls; _ }; _ } ->
          let args =
            List.map
              (fun d ->
                 let (_fn, fe) =
                   List.find (fun (fn, _) -> String.equal fn d.f_name) fields
                 in
                 coerce_to_ty lctx sp d.f_ty (typeof_lower lctx env fe)
                   (lower_expr_as lctx env fe (Some d.f_ty)))
              decls
          in
          IR.EMakeRecord (wire_ty lctx (TNamed name), args, sp)
      | _ -> refuse "OU-E-INTERNAL" sp "record literal at lowering")
  | EVariantLit ("Some", _, [ a ]) ->
      IR.EMakeVariant
        ( wire_ty lctx (TOptionOf (typeof_lower lctx env a)),
          0,
          [ lower_expr lctx env a ],
          sp )
  | EVariantLit ("None", _, _) ->
      IR.EMakeVariant
        (wire_ty lctx (TOptionOf (TNamed "Int")), 1, [], sp)
  | EVariantLit (name, _, args) ->
      let (tname, arm) = find_variant_arm_l lctx name in
      IR.EMakeVariant
        ( wire_ty lctx (TNamed tname),
          arm.a_tag,
          List.map2
            (fun f a ->
              coerce_to_ty lctx sp f.f_ty (typeof_lower lctx env a)
                (lower_expr_as lctx env a (Some f.f_ty)))
            arm.a_fields args,
          sp )
  | EUnop (Neg, sub) -> IR.EUnop (IR.Neg, lower_expr lctx env sub, sp)
  | EUnop (Not, sub) -> IR.EUnop (IR.Not, lower_expr lctx env sub, sp)
  | EBinop (op, a, b) ->
      let iop =
        match op with
        | Add -> IR.Add
        | Sub -> IR.Sub
        | Mul -> IR.Mul
        | Div -> IR.Div
        | Mod -> IR.Mod
        | Eq -> IR.Eq
        | Neq -> IR.Neq
        | Lt -> IR.Lt
        | Lte -> IR.Lte
        | Gt -> IR.Gt
        | Gte -> IR.Gte
        | And -> IR.And
        | Or -> IR.Or
      in
      IR.EBinop (iop, lower_expr lctx env a, lower_expr lctx env b, sp)
  | EMsgSend (recv, parts, args, _) ->
      lower_msg_send lctx env sp recv parts args

and lower_msg_send lctx env sp recv parts args =
  let sel = Ck.selector_string parts args in
  let arg i = lower_expr lctx env (List.nth args i) in
  let recv_is_self =
    match recv.e_kind with EVar "self" -> true | _ -> false
  in
  if recv_is_self then
    match sel with
    | "txInfo" -> IR.EUnit sp
    | "ownPolicy" ->
        IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp)
    | "ownScriptHash" -> IR.EOwnScriptHash sp
    | "ownTxOutRef" -> IR.EOwnTxOutRef sp
    | _ ->
        (* W4B 3g: an unknown self-send is a located refusal, never
           a call to a nonexistent helper fn. *)
        if Hashtbl.mem lctx.helpers sel then
          let (m, _) = Hashtbl.find lctx.helpers sel in
          IR.ECall
            ( fn_ir_name sel,
              List.map2
                (fun (pty, _, _) a ->
                  coerce_to_ty lctx sp pty (typeof_lower lctx env a)
                    (lower_expr_as lctx env a (Some pty)))
                m.m_params args,
              sp )
        else
          refuse "OU-E-SEL" sp
            (Printf.sprintf "unknown self selector '%s'" sel)
  else begin
    let rt = typeof_lower lctx env recv in
    let rir = lower_expr lctx env recv in
    match (rt, sel) with
    | TNamed "TxInfo", "isSignedBy:" -> signed_by_expr lctx sp (arg 0)
    | TNamed "TxInfo", "paidLovelaceTo:" -> paid_lovelace_expr lctx sp (arg 0)
    | TNamed "TxInfo", "paidAssetTo:policy:token:" ->
        paid_asset_expr lctx sp (arg 0) (arg 1) (arg 2)
    | TNamed "TxInfo", ("mintedQty:policy:token:" | "mintQty:policy:token:") ->
        IR.EMintQty (arg 0, arg 1, sp)
    | TNamed "TxInfo", "uniqueOutputAtScript:" ->
        let el = fresh lctx "uela" and ix = fresh lctx "uix" in
        IR.EFindUnique
          ({
            IR.find_coll = IR.TxOutputs;
            find_elem = el;
            find_index = ix;
            find_pred =
              IR.ETxOutProj (IR.OutPaysScript (arg 0), IR.EVar (el, sp), sp);
            find_ty = IR.TOpaqueData;
            find_body = IR.EVar (el, sp);
          }, sp)
    | TNamed "TxInfo", "validityStartsAfter:" ->
        IR.EFence (IR.StartsAfter, arg 0, sp)
    | TNamed "TxInfo", "validityStartsAtOrAfter:" ->
        IR.EFence (IR.StartsAtOrAfter, arg 0, sp)
    | TNamed "TxInfo", "validityEndsBefore:" ->
        IR.EFence (IR.EndsBefore, arg 0, sp)
    | TNamed "TxInfo", "validityEndsAtOrBefore:" ->
        IR.EFence (IR.EndsAtOrBefore, arg 0, sp)
    | TNamed "TxInfo", "fee" -> IR.ETxFee sp
    | TNamed "TxInfo", "txId" -> IR.ETxId sp
    | TNamed "TxOut", "paysPkh:" ->
        IR.ETxOutProj (IR.OutPaysPkh (arg 0), rir, sp)
    | TNamed "TxOut", "paysScript:" ->
        IR.ETxOutProj (IR.OutPaysScript (arg 0), rir, sp)
    | TNamed "TxOut", "lovelace" -> IR.ETxOutProj (IR.OutLovelace, rir, sp)
    | TNamed "TxOut", "assetPolicy:token:" ->
        IR.ETxOutProj (IR.OutAsset { policy = arg 0; token = arg 1 }, rir, sp)
    | TNamed "TxOut", "inlineDatum" ->
        IR.ETxOutProj (IR.OutInlineDatum, rir, sp)
    | TNamed "TxOut", "hasInlineDatum" ->
        IR.ETxOutProj (IR.OutHasInlineDatum, rir, sp)
    | TNamed "TxOut", "datumHash" -> IR.ETxOutProj (IR.OutDatumHash, rir, sp)
    | TNamed "TxOut", "scriptHash" -> IR.ETxOutProj (IR.OutScriptHash, rir, sp)
    | TNamed "TxOut", "paymentPkh" -> IR.ETxOutProj (IR.OutPaymentPkh, rir, sp)
    | TNamed "TxIn", "outRef" -> IR.ETxInProj (IR.InOutRef, rir, sp)
    | TNamed "TxIn", "txId" -> IR.ETxInProj (IR.InOutRefTxId, rir, sp)
    | TNamed "TxIn", "index" -> IR.ETxInProj (IR.InOutRefIdx, rir, sp)
    | TNamed "TxIn", "output" -> IR.ETxInProj (IR.InOutput, rir, sp)
    | TNamed "TxIn", "paysScript:" ->
        IR.ETxInProj (IR.InTxOut (IR.OutPaysScript (arg 0)), rir, sp)
    | TNamed "TxIn", "lovelace" ->
        IR.ETxInProj (IR.InTxOut IR.OutLovelace, rir, sp)
    | TNamed "TxIn", "assetPolicy:token:" ->
        IR.ETxInProj
          (IR.InTxOut (IR.OutAsset { policy = arg 0; token = arg 1 }), rir, sp)
    | TNamed "TxIn", "inlineDatum" ->
        IR.ETxInProj (IR.InTxOut IR.OutInlineDatum, rir, sp)
    | TNamed "TxIn", "hasInlineDatum" ->
        IR.ETxInProj (IR.InTxOut IR.OutHasInlineDatum, rir, sp)
    | TNamed "MintEntry", "policy" -> IR.EProject (rir, 0, sp)
    | TNamed "MintEntry", "token" -> IR.EProject (rir, 1, sp)
    | TNamed "MintEntry", "qty" -> IR.EProject (rir, 2, sp)
    | _ -> refuse "OU-E-INTERNAL" sp ("unlowerable message send: " ^ sel)
  end

(* R1-D6: expected-type lowering. A generic [@None] has no element
   type of its own ([typeof_lower] defaults it to [Option<Int>]), so
   at every expected-type site (decl, assign, return, call arg,
   record/variant literal field) it must lower with the DESTINATION
   [Option<T>] wire — otherwise [Option<Pkh> x = @None;] dies at the
   strict IR checks. All other shapes lower exactly as [lower_expr]. *)
and lower_expr_as lctx env e expected =
  let sp = e.e_span in
  match (expected, e.e_kind) with
  | Some (TOptionOf t), EVariantLit ("None", _, _) ->
      IR.EMakeVariant (wire_ty lctx (TOptionOf t), 1, [], sp)
  | _ -> lower_expr lctx env e

(* ---------- statement lowering (continuation mode) ---------- *)
(* R1-D5: [RValue] carries the helper's source return type so a
   value-mode [SReturn] can [coerce_to_ty] bytes-like results (hex
   literals) to the declared return wire instead of dying at the
   strict IR checks with [CIR-E-TYPE]. *)
type ret_kind = RUnit | RValue of ty

let rec contains_return_stmts ss =
  List.exists contains_return_stmt ss

and contains_return_stmt s =
  match s.s_kind with
  | SReturn _ -> true
  (* R1-5b: a nested [break] exits the enclosing branch construct the
     same way a return does — counting it here keeps [if]/[switch]
     joins from packing a branch-local environment for a path that
     jumps straight to the break continuation with the wrong pack. *)
  | SBreak -> true
  | SContinue -> true
  | SIf (_, t, e) ->
      contains_return_stmts t
      || (match e with Some e -> contains_return_stmts e | None -> false)
  | SSwitch (_, arms, def) ->
      List.exists (fun a -> contains_return_stmts a.sa_body) arms
      || (match def with Some ds -> contains_return_stmts ds | None -> false)
  | SForIn (_, _, _, body) -> contains_return_stmts body
  | SBlock ss -> contains_return_stmts ss
  | _ -> false

let rec expr_var_names e acc =
  match e.e_kind with
  | EVar n -> n :: acc
  | EField (a, _) -> expr_var_names a acc
  | EEncode a | EDecode (_, a) | EUnop (_, a) -> expr_var_names a acc
  | ERecordLit (_, fs) ->
      List.fold_left (fun a (_, e2) -> expr_var_names e2 a) acc fs
  | EVariantLit (_, _, args) ->
      List.fold_left (fun a e2 -> expr_var_names e2 a) acc args
  | EBinop (_, a, b) -> expr_var_names b (expr_var_names a acc)
  | EMsgSend (r, _, args, _) ->
      List.fold_left (fun a e2 -> expr_var_names e2 a) (expr_var_names r acc) args
  | _ -> acc

let modified_vars env ss =
  List.filter
    (fun n -> List.mem_assoc n env)
    (Ck.assigned_in_stmts ss)

let pack_join lctx env vars sp =
  match vars with
  | [ v ] -> IR.EVar ((lookup env v).ir_name, sp)
  | _ ->
      let jty = join_wire (List.map (fun v -> wire_ty lctx (lookup env v).ety) vars) in
      IR.EMakeRecord
        (jty, List.map (fun v -> IR.EVar ((lookup env v).ir_name, sp)) vars, sp)

let join_ty_of lctx env vars =
  match vars with
  | [ v ] -> wire_ty lctx (lookup env v).ety
  | _ -> join_wire (List.map (fun v -> wire_ty lctx (lookup env v).ety) vars)

(* W4B 3a: names declared by [SDecl] anywhere inside a branch/arm/
   loop body. When a branch finishes, its continuation must see the
   *outer* bindings for those names (the checker scopes branch
   declarations to the branch), never the branch-local shadow. *)
let rec declared_names_stmts ss =
  List.concat_map declared_name_stmt ss

and declared_name_stmt s =
  match s.s_kind with
  | SDecl (_, n, _) -> [ n ]
  | SIf (_, t, e) ->
      declared_names_stmts t
      @ (match e with Some e -> declared_names_stmts e | None -> [])
  | SSwitch (_, arms, def) ->
      List.concat_map (fun a -> declared_names_stmts a.sa_body) arms
      @ (match def with Some d -> declared_names_stmts d | None -> [])
  | SForIn (_, _, _, body) -> declared_names_stmts body
  | SBlock ss -> declared_names_stmts ss
  | _ -> []

let strip_declared outer_env env' declared =
  List.filter (fun (n, _) -> not (List.mem n declared)) env'
  @ List.filter (fun (n, _) -> List.mem n declared) outer_env

let rec lower_stmts lctx rk brk env ss kont =
  match ss with
  | [] -> kont env
  | s :: rest ->
      let sp = s.s_span in
      let kont_rest env' = lower_stmts lctx rk brk env' rest kont in
      (match s.s_kind with
       | SDecl (ty, name, e) ->
           let v = fresh lctx name in
           let w = wire_ty lctx ty in
           let env' = (name, { ir_name = v; ety = ty }) :: env in
           let body = guard_value lctx ty (IR.EVar (v, sp)) (kont_rest env') sp 0 in
           IR.ELet
             ( v,
               w,
               coerce_to_ty lctx sp ty (typeof_lower lctx env e)
                 (lower_expr_as lctx env e (Some ty)),
               body, sp )
       | SAssign (lhs, rhs, _lsp) -> (
           match String.split_on_char '\x00' lhs with
           | [ name ] ->
               let ent = lookup env name in
               let v = fresh lctx name in
               let env' = (name, { ent with ir_name = v }) :: env in
               let body =
                 guard_value lctx ent.ety (IR.EVar (v, sp)) (kont_rest env') sp 0
               in
               IR.ELet
                 ( v,
                   wire_ty lctx ent.ety,
                   coerce_to_ty lctx sp ent.ety (typeof_lower lctx env rhs)
                     (lower_expr_as lctx env rhs (Some ent.ety)),
                   body, sp )
           | [ name; field ] ->
               let ent = lookup env name in
               let v = fresh lctx name in
               let env' = (name, { ent with ir_name = v }) :: env in
               let (fields, _tag) =
                 match Hashtbl.find_opt lctx.types (match ent.ety with TNamed n -> n | _ -> "") with
                 | Some { d_kind = DRecord { fields; tag }; _ } -> (fields, tag)
                 | _ -> refuse "OU-E-INTERNAL" sp "field assign at lowering"
               in
               let idx = record_field_index lctx ent.ety field in
               ignore idx;
               let new_fields =
                 List.mapi
                   (fun i f ->
                      if String.equal f.f_name field then
                        coerce_to_ty lctx sp f.f_ty (typeof_lower lctx env rhs)
                          (lower_expr_as lctx env rhs (Some f.f_ty))
                      else IR.EProject (IR.EVar (ent.ir_name, sp), i, sp))
                   fields
               in
               let rec_ir =
                 IR.EMakeRecord (wire_ty lctx ent.ety, new_fields, sp)
               in
               let body =
                 guard_value lctx ent.ety (IR.EVar (v, sp)) (kont_rest env') sp 0
               in
               IR.ELet (v, wire_ty lctx ent.ety, rec_ir, body, sp)
           | _ -> refuse "OU-E-INTERNAL" sp "bad assignment at lowering")
       | SRequire e ->
           let seq = fresh lctx "seq" in
           IR.ELet
             (seq, IR.TUnit, IR.ERequire (lower_expr lctx env e, sp), kont_rest env, sp)
       | SReturn None -> (
           match rk with
           | RUnit -> IR.EUnit sp
           | RValue _ -> IR.EReject (IR.TUnit, "ou_void_return", sp))
       | SReturn (Some e) -> (
           match rk with
           | RUnit -> (
               match e.e_kind with
               | EBool true -> IR.EUnit sp
               | EBool false -> IR.EReject (IR.TUnit, "ou_reject", sp)
               | _ -> IR.ERequire (lower_expr lctx env e, sp))
           | RValue ret_ty ->
               coerce_to_ty lctx sp ret_ty (typeof_lower lctx env e)
                 (lower_expr_as lctx env e (Some ret_ty)))
       | SExpr e ->
           let seq = fresh lctx "seq" in
           let w = wire_ty lctx (typeof_lower lctx env e) in
           let w = if w = IR.TUnit then IR.TUnit else w in
           IR.ELet (seq, w, lower_expr lctx env e, kont_rest env, sp)
       | SBreak -> brk env
       | SContinue -> refuse "OU-E-INTERNAL" sp "continue at lowering"
       | SIf (cond, t, els) ->
           let else_ss = match els with Some x -> x | None -> [] in
           let cond_ir = lower_expr lctx env cond in
           let has_ret =
             contains_return_stmts t || contains_return_stmts else_ss
           in
           let modified =
             let m =
               modified_vars env t @ modified_vars env else_ss
             in
             List.fold_left
               (fun acc x -> if List.mem x acc then acc else acc @ [ x ])
               [] m
           in
           if (not has_ret) && modified <> [] then begin
             (* W4B 3a: branch-declared shadows are stripped before
                packing so the join only carries outer bindings. *)
             let pack_t env' =
               pack_join lctx
                 (strip_declared env env' (declared_names_stmts t))
                 modified sp
             in
             let pack_e env' =
               pack_join lctx
                 (strip_declared env env' (declared_names_stmts else_ss))
                 modified sp
             in
             let join_expr =
               IR.EIf
                 ( cond_ir,
                   lower_stmts lctx rk brk env t pack_t,
                   lower_stmts lctx rk brk env else_ss pack_e,
                   sp )
             in
             let jty = join_ty_of lctx env modified in
             let jv = fresh lctx "join" in
             let (env'', unpack_lets) =
               List.fold_left
                 (fun (env'', lets) (i, name) ->
                    let ent = lookup env name in
                    let fv = fresh lctx name in
                    let proj =
                      match modified with
                      | [ _ ] -> IR.EVar (jv, sp)
                      | _ -> IR.EProject (IR.EVar (jv, sp), i, sp)
                    in
                    ( (name, { ir_name = fv; ety = ent.ety }) :: env'',
                      lets @ [ (fv, wire_ty lctx ent.ety, proj) ] ))
                 (env, [])
                 (List.mapi (fun i n -> (i, n)) modified)
             in
             let body =
               List.fold_right
                 (fun (fv, w, proj) acc -> IR.ELet (fv, w, proj, acc, sp))
                 unpack_lets (kont_rest env'')
             in
             IR.ELet (jv, jty, join_expr, body, sp)
           end else begin
             (* W4B 3a: the duplicated continuation in each branch must
                resolve branch-declared names to the outer bindings. *)
             let kont_t env' =
               kont_rest (strip_declared env env' (declared_names_stmts t))
             in
             let kont_e env' =
               kont_rest
                 (strip_declared env env' (declared_names_stmts else_ss))
             in
             IR.EIf
               ( cond_ir,
                 lower_stmts lctx rk brk env t kont_t,
                 lower_stmts lctx rk brk env else_ss kont_e,
                 sp )
           end
       | SSwitch (scrut, arms, def) ->
           lower_switch lctx rk brk env sp scrut arms def kont_rest
       | SBlock ss ->
           (* R2: scoped block — assignments to outer variables flow
              out, declarations made inside are stripped back to the
              outer bindings at the continuation. *)
           lower_stmts lctx rk brk env ss (fun env' ->
               kont_rest
                 (strip_declared env env' (declared_names_stmts ss)))
       | SForIn (ty, name, coll, body) ->
           lower_for_in lctx rk brk env sp ty name coll body kont_rest)

and lower_switch lctx rk _brk env sp scrut arms def kont_rest =
  let st = typeof_lower lctx env scrut in
  let (vname, varms) =
    match st with
    | TNamed n -> (
        match Hashtbl.find_opt lctx.types n with
        | Some { d_kind = DVariant { arms; _ }; _ } -> (n, arms)
        | _ -> refuse "OU-E-INTERNAL" sp "switch on non-variant at lowering")
    | _ -> refuse "OU-E-INTERNAL" sp "switch scrutinee at lowering"
  in
  ignore vname;
  let covered = List.map (fun a -> a.sa_name) arms in
  let missing =
    List.filter (fun a -> not (List.mem a.a_name covered)) varms
  in
  let def_ss = match def with Some ds -> ds | None -> [] in
  let expanded_missing =
    match def with
    | None -> []
    | Some _ ->
        List.map
          (fun a ->
             {
               sa_name = a.a_name;
               sa_binders =
                 List.map
                   (fun ffac ->
                      {
                        sb_ty = Some ffac.f_ty;
                        sb_name = fresh lctx "dummy";
                        sb_span = sp;
                      })
                   a.a_fields;
               sa_body = def_ss;
               sa_span = sp;
             })
          missing
  in
  let all_arms = arms @ expanded_missing in
  let has_ret =
    List.exists (fun a -> contains_return_stmts a.sa_body) all_arms
  in
  let modified =
    List.fold_left
      (fun acc a -> acc @ modified_vars env a.sa_body)
      [] all_arms
    |> List.fold_left
         (fun acc x -> if List.mem x acc then acc else acc @ [ x ])
         []
  in
  let scrut_ir = lower_expr lctx env scrut in
  let mk_arm (use_join : bool) (a : switch_arm) =
    let decl =
      List.find (fun d -> String.equal d.a_name a.sa_name) varms
    in
    let binder_specs =
      List.map2
        (fun b f ->
           let bt = match b.sb_ty with Some t -> t | None -> f.f_ty in
           (fresh lctx b.sb_name, bt, b.sb_name))
        a.sa_binders decl.a_fields
    in
    let env' =
      List.fold_left
        (fun env (fv, bt, orig) -> (orig, { ir_name = fv; ety = bt }) :: env)
        env binder_specs
    in
    (* W4B 3a/3b: arm-declared shadows are stripped at the arm
       continuation, and [break] jumps to that same continuation
       (the post-switch join/rest) instead of falling through. *)
    let kont_arm env'' =
      (* R1-5d: strip against the PRE-SWITCH [env], not [env'] — and
         include the case binders themselves. Stripping against
         [env'] restored a case binder over an outer variable of
         the same name in the post-switch continuation. *)
      let binder_names = List.map (fun (_, _, orig) -> orig) binder_specs in
      let env'' =
        strip_declared env env''
          (binder_names @ declared_names_stmts a.sa_body)
      in
      if use_join then pack_join lctx env'' modified sp else kont_rest env''
    in
    let body = lower_stmts lctx rk kont_arm env' a.sa_body kont_arm in
    {
      IR.arm_tag = decl.a_tag;
      IR.binders =
        List.map (fun (fv, bt, _) -> (fv, wire_ty lctx bt)) binder_specs;
      arm_body = body;
    }
  in
  if (not has_ret) && modified <> [] then begin
    let ir_arms = List.map (mk_arm true) all_arms in
    let jty = join_ty_of lctx env modified in
    let jv = fresh lctx "join" in
    let (env'', unpack_lets) =
      List.fold_left
        (fun (env'', lets) (i, name) ->
           let ent = lookup env name in
           let fv = fresh lctx name in
           let proj =
             match modified with
             | [ _ ] -> IR.EVar (jv, sp)
             | _ -> IR.EProject (IR.EVar (jv, sp), i, sp)
           in
           ( (name, { ir_name = fv; ety = ent.ety }) :: env'',
             lets @ [ (fv, wire_ty lctx ent.ety, proj) ] ))
        (env, [])
        (List.mapi (fun i n -> (i, n)) modified)
    in
    let body =
      List.fold_right
        (fun (fv, w, proj) acc -> IR.ELet (fv, w, proj, acc, sp))
        unpack_lets (kont_rest env'')
    in
    IR.ELet (jv, jty, IR.EMatchVariant (scrut_ir, ir_arms, sp), body, sp)
  end else begin
    let ir_arms = List.map (mk_arm false) all_arms in
    IR.EMatchVariant (scrut_ir, ir_arms, sp)
  end

and lower_for_in lctx rk brk env sp ty name coll body kont_rest =
  let (coll_ir, _elem_wire, decode_mint) =
    match coll.e_kind with
    | EMsgSend (_, parts, args, _) ->
        let sel = Ck.selector_string parts args in
        (match sel with
         | "outputs" -> (IR.TxOutputs, IR.TOpaqueData, false)
         | "inputs" -> (IR.TxInputs, IR.TOpaqueData, false)
         | "mintFlattened" -> (IR.TxMintFlattened, IR.TOpaqueData, true)
         | "signatories" -> (IR.TxSignatories, IR.TBytes, false)
         | _ -> refuse "OU-E-INTERNAL" sp "for-in collection at lowering")
    | _ -> refuse "OU-E-INTERNAL" sp "for-in collection shape at lowering"
  in
  let modified =
    List.filter
      (fun n -> not (String.equal n name))
      (modified_vars env body)
  in
  let acc = fresh lctx "facc" in
  let el = fresh lctx "fel" in
  let ix = fresh lctx "fix" in
  (* fold_pred fusion: single top-level if whose condition does not
     read loop-mutated variables (and the element needs no decode) *)
  let (pred, body_ss) =
    match (decode_mint, body) with
    | false, [ s ] -> (
        match s.s_kind with
        | SIf (cond, then_ss, None) ->
            let cvars = expr_var_names cond [] in
            if List.exists (fun v -> List.mem v modified) cvars then (None, body)
            else begin
              let env_pred = (name, { ir_name = el; ety = ty }) :: env in
              (Some (lower_expr lctx env_pred cond), then_ss)
            end
        | _ -> (None, body))
    | _ -> (None, body)
  in
  let (acc_ty, acc_init, pack_of_env) =
    match modified with
    | [] -> (IR.TUnit, IR.EUnit sp, fun _ -> IR.EVar (acc, sp))
    | [ v ] ->
        let ent = lookup env v in
        ( wire_ty lctx ent.ety,
          IR.EVar (ent.ir_name, sp),
          fun env' -> IR.EVar ((lookup env' v).ir_name, sp) )
    | _ ->
        let ws = List.map (fun v -> wire_ty lctx (lookup env v).ety) modified in
        let jty = join_wire ws in
        ( jty,
          IR.EMakeRecord
            ( jty,
              List.map (fun v -> IR.EVar ((lookup env v).ir_name, sp)) modified,
              sp ),
          fun env' -> pack_join lctx env' modified sp )
  in
  (* W4B 3a: loop-body-declared shadows never pack into the
     accumulator-out environment. *)
  let pack_of_env =
    let pack0 = pack_of_env in
    fun env' -> pack0 (strip_declared env env' (declared_names_stmts body))
  in
  (* body-entry environment: element (+ one-time MintEntry decode)
     and unpacked accumulators for the multi-scalar case *)
  let body_with_entrylets (env0 : env) (kont_body : env -> IR.expr) =
    let elem_ent_ir =
      if decode_mint then fresh lctx "ment" else el
    in
    let env1 =
      (name, { ir_name = elem_ent_ir; ety = ty })
      :: (match modified with
          | [ v ] ->
              let ent = lookup env0 v in
              [ (v, { ir_name = acc; ety = ent.ety }) ]
          | _ -> [])
      @ env0
    in
    let multi_lets =
      match modified with
      | _ :: _ :: _ ->
          List.mapi
            (fun i v ->
               let ent = lookup env v in
               let fv = fresh lctx v in
               (fv, wire_ty lctx ent.ety, IR.EProject (IR.EVar (acc, sp), i, sp), v, ent.ety))
            modified
      | _ -> []
    in
    let env2 =
      List.fold_left
        (fun e (fv, _w, _p, v, ety) -> (v, { ir_name = fv; ety }) :: e)
        env1 multi_lets
    in
    let core0 = kont_body env2 in
    let core =
      List.fold_right
        (fun (fv, w, proj, _, _) body -> IR.ELet (fv, w, proj, body, sp))
        multi_lets core0
    in
    if decode_mint then
      IR.ELet
        ( elem_ent_ir,
          mint_entry_wire,
          IR.EUnop (IR.DecodeData mint_entry_wire, IR.EVar (el, sp), sp),
          core,
          sp )
    else core
  in
  let fold_body =
    body_with_entrylets env (fun env_body ->
        lower_stmts lctx rk brk env_body body_ss pack_of_env)
  in
  let fold_expr =
    IR.EFold
      ({
        IR.fold_coll = coll_ir;
        fold_acc_ty = acc_ty;
        fold_acc_init = acc_init;
        fold_acc = acc;
        fold_elem = el;
        fold_index = ix;
        fold_pred = pred;
        fold_body;
      }, sp)
  in
  match modified with
  | [] ->
      let seq = fresh lctx "seq" in
      IR.ELet (seq, IR.TUnit, fold_expr, kont_rest env, sp)
  | [ v ] ->
      let ent = lookup env v in
      let rv = fresh lctx v in
      IR.ELet
        ( rv,
          wire_ty lctx ent.ety,
          fold_expr,
          kont_rest ((v, { ir_name = rv; ety = ent.ety }) :: env),
          sp )
  | _ ->
      let jv = fresh lctx "fres" in
      let (env'', lets) =
        List.fold_left
          (fun (env'', lets) (i, v) ->
             let ent = lookup env v in
             let fv = fresh lctx v in
             ( (v, { ir_name = fv; ety = ent.ety }) :: env'',
               lets
               @ [ (fv, wire_ty lctx ent.ety, IR.EProject (IR.EVar (jv, sp), i, sp)) ] ))
        (env, [])
        (List.mapi (fun i n -> (i, n)) modified)
      in
      let body =
        List.fold_right
          (fun (fv, w, proj) acc -> IR.ELet (fv, w, proj, acc, sp))
          lets (kont_rest env'')
      in
      IR.ELet (jv, acc_ty, fold_expr, body, sp)


(* ---------- program assembly ---------- *)
let purpose_of_string = function
  | "spending" -> Cabol_kernel.Script_context.Spending
  | "minting" -> Cabol_kernel.Script_context.Minting
  | "certifying" -> Cabol_kernel.Script_context.Certifying
  | "rewarding" -> Cabol_kernel.Script_context.Rewarding
  | "voting" -> Cabol_kernel.Script_context.Voting
  | "proposing" -> Cabol_kernel.Script_context.Proposing
  | other ->
      refuse "OU-E-PURP" (dummy_span "") ("unknown purpose " ^ other)

let scriptinfo_arg_of = function
  | "certifying" -> IR.SICert
  | "proposing" -> IR.SIProposal
  | "voting" -> IR.SIVoter
  | "rewarding" -> IR.SIRewardCred
  | _ -> IR.SICert

let build_helpers lctx script_env =
  let built = ref [] in
  let done_set = Hashtbl.create 8 in
  let rec build sel =
    if Hashtbl.mem done_set sel then ()
    else begin
      Hashtbl.replace done_set sel ();
      match Hashtbl.find_opt lctx.helpers sel with
      | None -> ()
      | Some (m, _v) ->
          List.iter
            (fun callee ->
               if Hashtbl.mem lctx.helpers callee then build callee)
            (Ck.collect_calls_stmts m.m_body []);
          let param_specs =
            List.map
              (fun (pty, pname, _psp) -> (fresh lctx pname, pty, pname))
              m.m_params
          in
          let env =
            script_env
            @ List.map
                (fun (fv, pty, pname) -> (pname, { ir_name = fv; ety = pty }))
                param_specs
          in
          let sp = m.m_span in
          (* W4B 3e: void helpers lower in unit mode (bare [return;]
             and fallthrough produce unit, never a reject). W4B 3f:
             helper parameters carry the same ingress guards as
             entry parameters, applied before the body runs. *)
          (* R1-5c: void-ness is a SOURCE property. [TxInfo]/[Self]
             helpers share the TUnit wire but are value helpers, not
             void ones — test the source return type. *)
          let is_unit =
            match m.m_ret with TNamed ("void" | "Void" | "Unit") -> true | _ -> false
          in
          let missing =
            if is_unit then IR.EUnit sp
            else IR.EReject (wire_ty lctx m.m_ret, "ou_missing_return", sp)
          in
          let body =
            lower_stmts lctx (if is_unit then RUnit else RValue m.m_ret)
              (fun _env -> missing) env m.m_body (fun _env -> missing)
          in
          let body =
            List.fold_left
              (fun acc (fv, pty, _) ->
                guard_value lctx pty (IR.EVar (fv, sp)) acc sp 0)
              body param_specs
          in
          built :=
            {
              IR.fn_name = fn_ir_name sel;
              fn_params =
                List.map (fun (fv, pty, _) -> (fv, wire_ty lctx pty)) param_specs;
              fn_return = wire_ty lctx m.m_ret;
              fn_body = body;
              fn_span = sp;
            }
            :: !built
    end
  in
  Hashtbl.iter (fun sel _ -> build sel) lctx.helpers;
  !built

let lower_entry lctx script_env (_v : validator_decl) (m : method_decl) pur =
  let sp = m.m_span in
  let param_list = m.m_params in
  let specs =
    let mk i (pty, pname, _) =
      let fv = fresh lctx pname in
      let src =
        match pur with
        | "spending" ->
            if i = 0 then IR.EDatum (wire_ty lctx pty, sp)
            else IR.ERedeemer (wire_ty lctx pty, sp)
        | "minting" ->
            if List.length param_list = 1 then IR.ERedeemer (wire_ty lctx pty, sp)
            else if i = 0 then
              IR.EUnop
                (IR.DecodeData (wire_ty lctx pty), IR.EScriptSubject sp, sp)
            else IR.ERedeemer (wire_ty lctx pty, sp)
        | _ ->
            (* W4B 3d: a one-argument non-minting entry takes the
               redeemer alone (checker convention); only the
               two-argument form reads the script-info subject. *)
            if List.length param_list = 1 || i = 1 then
              IR.ERedeemer (wire_ty lctx pty, sp)
            else
              IR.EUnop
                ( IR.DecodeData (wire_ty lctx pty),
                  IR.EScriptInfoArg (scriptinfo_arg_of pur, sp),
                  sp )
      in
      (fv, pty, pname, src)
    in
    List.mapi mk param_list
  in
  let env =
    script_env
    @ List.map
        (fun (fv, pty, pname, _) -> (pname, { ir_name = fv; ety = pty }))
        specs
  in
  let core =
    lower_stmts lctx RUnit (fun _ -> IR.EUnit sp) env m.m_body
      (fun _ -> IR.EUnit sp)
  in
  let guarded =
    List.fold_left
      (fun acc (fv, pty, _pname, _src) ->
         guard_value lctx pty (IR.EVar (fv, sp)) acc sp 0)
      core specs
  in
  let guarded =
    List.fold_left
      (fun acc f ->
         let irn = f.f_name in
         guard_value lctx f.f_ty (IR.EVar (irn, sp)) acc sp 0)
      guarded lctx.ck.Ck.ck_params
  in
  List.fold_right
    (fun (fv, pty, _pn, src) acc ->
       IR.ELet (fv, wire_ty lctx pty, src, acc, sp))
    specs guarded

let program_of_checked ?(guards_on = true) (ck : Ck.checked) =
  let types = Hashtbl.create 32 in
  List.iter (fun d -> Hashtbl.replace types d.d_name d) ck.Ck.ck_types;
  let helpers = Hashtbl.create 16 in
  List.iter
    (fun v ->
       List.iter
         (fun m ->
            match Ck.entry_purpose_of v.v_purpose m with
            | None -> (
                let sel = selector_of_method m in
                (* R2: helper selectors are validator-local (checker
                   scopes them per validator); the same selector in
                   two validators would silently share one lowered
                   fn_decl, so refuse instead of first-wins. *)
                match Hashtbl.find_opt helpers sel with
                | None -> Hashtbl.replace helpers sel (m, v)
                | Some _ ->
                    refuse "OU-E-SEL" m.m_span
                      (Printf.sprintf
                         "duplicate helper selector '%s' across validators"
                         sel))
            | Some _ -> ())
         v.v_methods)
    ck.Ck.ck_validators;
  let reserved = Hashtbl.create 16 in
  List.iter (fun f -> Hashtbl.replace reserved f.f_name ()) ck.Ck.ck_params;
  let lctx =
    {
      ck;
      types;
      counter = ref 0;
      guards_on;
      helpers;
      reserved;
    }
  in
  let script_params =
    List.map (fun f -> (f.f_name, wire_ty lctx f.f_ty)) ck.Ck.ck_params
  in
  (* W4B 3c: the backend binds script parameters by their declared
     name, so [ir_name] stays [f.f_name]; the reserved-name fresh
     generator above guarantees no generated binder ever reuses one
     (a user parameter literally named [ou_d_1] can no longer be
     captured by the generated datum binder). *)
  let script_env =
    List.map
      (fun f -> (f.f_name, { ir_name = f.f_name; ety = f.f_ty }))
      ck.Ck.ck_params
  in
  let fns = build_helpers lctx script_env in
  let entries =
    List.concat_map
      (fun v ->
         List.filter_map
           (fun m ->
              match Ck.entry_purpose_of v.v_purpose m with
              | Some pur -> Some (v, m, pur)
              | None -> None)
           v.v_methods)
      ck.Ck.ck_validators
  in
  if entries = [] then
    refuse "OU-E-PURP01" ck.Ck.ck_program.prog_span
      "no entrypoint declared (need validate:redeeming: or policy:)";
  let prog_name =
    match ck.Ck.ck_validators with
    | v :: _ -> ou_name v.v_name
    | [] -> ou_name "objuplc"
  in
  let (purpose, body) =
    match entries with
    | [ (v, m, pur) ] ->
        (Some (purpose_of_string pur), lower_entry lctx script_env v m pur)
    | _ ->
        let seen = ref [] in
        let arms =
          List.map
            (fun (v, m, pur) ->
               if List.mem pur !seen then
                 refuse "OU-E-PURP01" m.m_span "duplicate entrypoint purpose";
               seen := pur :: !seen;
               {
                 IR.dispatch_purpose = purpose_of_string pur;
                 dispatch_body = lower_entry lctx script_env v m pur;
               })
            entries
        in
        (None, IR.EDispatch (arms, ck.Ck.ck_program.prog_span))
  in
  let prog =
    {
      IR.prog_name;
      language_id = Some "obj-uplc";
      purpose;
      script_params;
      check_policy = (if guards_on then IR.Strict_lengths else IR.Lenient_lengths);
      source_path = ck.Ck.ck_program.prog_span.filename;
      fns;
      body;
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
    let prog_sx = Obj_uplc_parse.parse_source ~path source in
    let ck = Obj_uplc_check.check_program prog_sx in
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
                 Cabol_backend.Backend_config.language_id = "obj-uplc";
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
          ~origin:(origin_of_code code) ~language_id:"obj-uplc" ();
      ]
