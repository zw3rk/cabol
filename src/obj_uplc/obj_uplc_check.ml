(** Obj-uplC checker: types, purposes, definite initialization,
    exhaustive switch, for-in restrictions, helper DAG. *)
open Obj_uplc_ast

let builtin_names =
  [
    "Int"; "Bool"; "Bytes"; "Data"; "Pkh"; "PolicyId"; "ScriptHash";
    "Hash32"; "AssetName"; "TokenName"; "Lovelace"; "Bps"; "PosixTime";
    "void"; "Void"; "Unit"; "TxInfo"; "TxOut"; "TxIn"; "MintEntry";
    "TxOutRef"; "TxId"; "Self";
  ]

let purposes =
  [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ]

let normalize_purpose p =
  let lp = String.lowercase_ascii p in
  if List.mem lp purposes then Some lp else None

(** Canonical entry classification. Explicit validator purpose wins
    for the canonical entry selectors; otherwise [validate:redeeming:]
    is spending and [policy:]/[validateRedeeming:] is minting. *)
let entry_purpose_of (vpurpose : string option) m =
  let sel = selector_of_method m in
  match vpurpose with
  | Some p -> (
      match sel with
      | "validate:redeeming:" | "validate:" | "policy:" | "validateRedeeming:" ->
          Some (String.lowercase_ascii p)
      | _ -> None)
  | None -> (
      match sel with
      | "validate:redeeming:" -> Some "spending"
      | "policy:" | "validateRedeeming:" -> Some "minting"
      | _ -> None)

type checked = {
  ck_program : program;
  ck_types : type_decl list;
  ck_params : field_decl list;
  ck_validators : validator_decl list;
}

let refuse_at code sp msg ?help related =
  refuse ?help ~related code sp msg

(* ---------- definite-return analysis ---------- *)
let rec stmts_always_return ss = List.exists stmt_always_returns ss

and stmt_always_returns s =
  match s.s_kind with
  | SReturn _ -> true
  | SBlock ss -> stmts_always_return ss
  | SIf (_, t, Some e) -> stmts_always_return t && stmts_always_return e
  | SSwitch (_, arms, def) ->
      let arms_ok = List.for_all (fun a -> stmts_always_return a.sa_body) arms in
      let def_ok =
        match def with Some ds -> stmts_always_return ds | None -> arms_ok
      in
      arms_ok && def_ok
  | _ -> false

let rec collect_assigned_local s acc =
  match s.s_kind with
  | SAssign (name, _, _) ->
      let base =
        match String.split_on_char '\x00' name with b :: _ -> b | [] -> name
      in
      if List.mem base acc then acc else base :: acc
  | SDecl _ | SRequire _ | SReturn _ | SExpr _ | SBreak | SContinue -> acc
  | SBlock ss ->
      List.fold_left (fun a s -> collect_assigned_local s a) acc ss
  | SIf (_, t, e) ->
      let acc = List.fold_left (fun a s -> collect_assigned_local s a) acc t in
      (match e with
       | Some e -> List.fold_left (fun a s -> collect_assigned_local s a) acc e
       | None -> acc)
  | SSwitch (_, arms, def) ->
      let acc =
        List.fold_left
          (fun a arm ->
             List.fold_left (fun a s -> collect_assigned_local s a) a arm.sa_body)
          acc arms
      in
      (match def with
       | Some ds ->
           List.fold_left (fun a s -> collect_assigned_local s a) acc ds
       | None -> acc)
  | SForIn (_, v, _, body) ->
      let acc = List.fold_left (fun a s -> collect_assigned_local s a) acc body in
      List.filter (fun n -> not (String.equal n v)) acc

let assigned_in_stmts ss =
  List.fold_left (fun a s -> collect_assigned_local s a) [] ss

(* ---------- checker context ---------- *)
type ctx = {
  types : (string, type_decl) Hashtbl.t;
  params : field_decl list;
  helpers : (string, method_decl * validator_decl) Hashtbl.t;
  purposes : string list;
  ret_ty : ty;
  is_entry : bool;
  in_for : bool;
  in_switch : bool;
}

type env = (string * (ty * bool)) list

let lookup_var env name =
  match List.assoc_opt name env with
  | Some x -> Some x
  | None -> None

let ty_known ctx ty sp =
  let rec go = function
    | TNamed n ->
        if List.mem n builtin_names then ()
        else if Hashtbl.mem ctx.types n then ()
        else
          let (msg, help) =
            Cabol_backend.Diagnostic_suggest.format_unknown
              ~kind:"type name" ~max_candidates:8 ~name:n
              (builtin_names
               @ Hashtbl.fold (fun k _ acc -> k :: acc) ctx.types [])
          in
          refuse_at "OU-E-TYPE" sp msg ?help []
    | TListOf t | TOptionOf t -> go t
  in
  go ty

let rec ty_equal a b =
  match (a, b) with
  | TNamed x, TNamed y -> String.equal x y
  | TListOf x, TListOf y | TOptionOf x, TOptionOf y -> ty_equal x y
  | _ -> false

let rec compat ctx (dst : ty) (src : ty) (src_expr : expr) sp =
  let lit_ok () =
    match (dst, src_expr.e_kind) with
    | TNamed "Lovelace", EInt z ->
        if Z.compare z Z.zero < 0 || Z.compare z lovelace_max > 0 then
          refuse_at "OU-E-RANGE" sp
            (Printf.sprintf "Lovelace literal %s out of range 0..45000000000000000"
               (Z.to_string z)) [];
        true
    | TNamed "Bps", EInt z ->
        if Z.compare z Z.zero < 0 || Z.compare z bps_max > 0 then
          refuse_at "OU-E-RANGE" sp
            (Printf.sprintf "Bps literal %s out of range 0..10000" (Z.to_string z)) [];
        true
    | _ -> true
  in
  let _ = ctx in
  if ty_equal dst src then lit_ok ()
  else
    match (dst, src) with
    | TNamed d, TNamed s when is_int_like_name d && is_int_like_name s ->
        lit_ok ()
    | TNamed d, TNamed s when is_bytes_like_name d && is_bytes_like_name s ->
        true
    | TListOf d, TListOf s -> ty_equal d s || compat ctx d s src_expr sp
    | TOptionOf d, TOptionOf _ -> (
        match src_expr.e_kind with
        | EVariantLit ("None", _, []) -> true
        | _ -> ty_equal d (match src with TOptionOf s -> s | _ -> d))
    | TNamed "Data", TNamed "Data" -> true
    | _ ->
        refuse_at "OU-E-TYPE" sp
          (Printf.sprintf "type mismatch: expected %s, found %s"
             (string_of_ty dst) (string_of_ty src))
          ~help:"Lovelace/Bps/PosixTime narrow from Int with a range guard; Pkh/PolicyId/ScriptHash/AssetName are bytes-like"
          []

let expect_bool ctx ty sp what =
  ignore ctx;
  if is_bool ty then ()
  else
    refuse_at "OU-E-TYPE" sp
      (Printf.sprintf "%s must be Bool, found %s" what (string_of_ty ty)) []

let selector_string parts args =
  match parts with
  | [] -> ""
  | [ p ] when args = [] -> p
  | parts -> String.concat ":" parts ^ ":"

let find_variant_arm ctx arm_name =
  let acc = ref [] in
  Hashtbl.iter
    (fun tname d ->
       match d.d_kind with
       | DVariant { arms; _ } ->
           List.iter
             (fun a ->
                if String.equal a.a_name arm_name then
                  acc := (tname, d, a) :: !acc)
             arms
       | _ -> ())
    ctx.types;
  match !acc with
  | [ x ] -> Some x
  | [] -> None
  | _ -> None

let unknown_selector ctx sp recv_desc sel known =
  let (msg, help) =
    Cabol_backend.Diagnostic_suggest.format_unknown
      ~kind:(Printf.sprintf "selector %s on %s" sel recv_desc) ~name:sel known
  in
  ignore ctx;
  refuse_at "OU-E-SEL" sp msg
    ?help:(match help with
           | Some h ->
               Some
                 (Printf.sprintf
                    "%s; selectors are keyed by full canonical form (e.g. \
                     \"paidAssetTo:policy:token:\")" h)
           | None -> None)
    []

(* R1-D4: SINGLE source for builtin receiver selectors:
   [(receiver type, selector, argument types, return type)]. The
   checker ([typeof_builtin] below), the lowerer's [typeof_lower]
   guard ([builtin_selector_returns], aliased from this table), and
   the lowerer's message-send dispatch all derive from these exact
   [(receiver, selector)] pairs. The checker previously hand-copied
   the list per receiver and omitted [TxIn inlineDatum] /
   [hasInlineDatum], so checked programs using them failed to
   compile; there is now one table to keep in lockstep. *)
let builtin_selector_table : (string * string * ty list * ty) list =
  let pkh = TNamed "Pkh" and pol = TNamed "PolicyId" in
  let tok = TNamed "AssetName" and tm = TNamed "PosixTime" in
  let sh = TNamed "ScriptHash" in
  [
    ("TxInfo", "isSignedBy:", [ pkh ], TNamed "Bool");
    ("TxInfo", "paidLovelaceTo:", [ pkh ], TNamed "Int");
    ("TxInfo", "paidAssetTo:policy:token:", [ pkh; pol; tok ], TNamed "Int");
    ("TxInfo", "mintedQty:policy:token:", [ pol; tok ], TNamed "Int");
    ("TxInfo", "mintQty:policy:token:", [ pol; tok ], TNamed "Int");
    ("TxInfo", "uniqueOutputAtScript:", [ sh ], TNamed "Data");
    ("TxInfo", "validityStartsAfter:", [ tm ], TNamed "Bool");
    ("TxInfo", "validityStartsAtOrAfter:", [ tm ], TNamed "Bool");
    ("TxInfo", "validityEndsBefore:", [ tm ], TNamed "Bool");
    ("TxInfo", "validityEndsAtOrBefore:", [ tm ], TNamed "Bool");
    ("TxInfo", "fee", [], TNamed "Int");
    ("TxInfo", "txId", [], TNamed "Hash32");
    ("TxOut", "paysPkh:", [ pkh ], TNamed "Bool");
    ("TxOut", "paysScript:", [ sh ], TNamed "Bool");
    ("TxOut", "lovelace", [], TNamed "Int");
    ("TxOut", "assetPolicy:token:", [ pol; tok ], TNamed "Int");
    ("TxOut", "inlineDatum", [], TNamed "Data");
    ("TxOut", "hasInlineDatum", [], TNamed "Bool");
    ("TxOut", "datumHash", [], TNamed "Hash32");
    ("TxOut", "scriptHash", [], sh);
    ("TxOut", "paymentPkh", [], pkh);
    ("TxIn", "outRef", [], TNamed "TxOutRef");
    ("TxIn", "txId", [], TNamed "Hash32");
    ("TxIn", "index", [], TNamed "Int");
    ("TxIn", "output", [], TNamed "TxOut");
    ("TxIn", "paysScript:", [ sh ], TNamed "Bool");
    ("TxIn", "lovelace", [], TNamed "Int");
    ("TxIn", "assetPolicy:token:", [ pol; tok ], TNamed "Int");
    ("TxIn", "inlineDatum", [], TNamed "Data");
    ("TxIn", "hasInlineDatum", [], TNamed "Bool");
    ("MintEntry", "policy", [], pol);
    ("MintEntry", "token", [], tok);
    ("MintEntry", "qty", [], TNamed "Int");
  ]

let builtin_selector_returns : (string * string * ty) list =
  List.map (fun (r, s, _, t) -> (r, s, t)) builtin_selector_table

let builtin_known_selectors recv =
  let from_table =
    List.filter_map
      (fun (r, s, _, _) -> if String.equal r recv then Some s else None)
      builtin_selector_table
  in
  if String.equal recv "TxInfo" then
    from_table @ [ "outputs"; "inputs"; "mintFlattened"; "signatories" ]
  else from_table

let builtin_ret_of recv sel =
  List.find_opt
    (fun (r, s, _) -> String.equal r recv && String.equal s sel)
    builtin_selector_returns
  |> Option.map (fun (_, _, t) -> t)

let typeof_builtin ctx sp recv sel check_args =
  match
    List.find_opt
      (fun (r, s, _, _) -> String.equal r recv && String.equal s sel)
      builtin_selector_table
  with
  | Some (_, _, arg_tys, ret) ->
      check_args (List.map (fun t -> Some t) arg_tys);
      ret
  | None ->
      unknown_selector ctx sp recv sel (builtin_known_selectors recv)
      |> fun _ -> TNamed "Int"

let rec typeof ctx env (e : expr) : ty =
  let sp = e.e_span in
  match e.e_kind with
  | EInt _ -> TNamed "Int"
  | EHex h ->
      if String.length h mod 2 = 0 then TNamed "Bytes" else TNamed "Int"
  | EStr _ -> TNamed "Bytes"
  | EBool _ -> TNamed "Bool"
  | EVar name -> (
      match lookup_var env name with
      | Some (ty, _) -> ty
      | None ->
          let names = List.map fst env @ List.map (fun f -> f.f_name) ctx.params in
          let (msg, help) =
            Cabol_backend.Diagnostic_suggest.format_unknown
              ~kind:"variable" ~name:name names
          in
          refuse_at "OU-E-NAME" sp msg ?help [] |> fun _ -> TNamed "Int")
  | EField (root, fname) -> (
      let rt = typeof ctx env root in
      match rt with
      | TNamed "MintEntry" -> (
          match fname with
          | "policy" -> TNamed "PolicyId"
          | "token" -> TNamed "AssetName"
          | "qty" -> TNamed "Int"
          | _ ->
              refuse_at "OU-E-SEL" sp
                (Printf.sprintf "unknown MintEntry field '%s'" fname)
                ~help:"MintEntry fields: policy, token, qty" []
              |> fun _ -> TNamed "Int")
      | TNamed n -> (
          match Hashtbl.find_opt ctx.types n with
          | Some { d_kind = DRecord { fields; _ }; _ } -> (
              match List.find_opt (fun f -> String.equal f.f_name fname) fields with
              | Some f -> f.f_ty
              | None ->
                  let (msg, help) =
                    Cabol_backend.Diagnostic_suggest.format_unknown
                      ~kind:"field" ~name:fname (List.map (fun f -> f.f_name) fields)
                  in
                  refuse_at "OU-E-FIELD" sp msg ?help [] |> fun _ -> TNamed "Int")
          | _ ->
              refuse_at "OU-E-FIELD" sp
                (Printf.sprintf "field access '.%s' on %s: not a record" fname
                   (string_of_ty rt)) [] |> fun _ -> TNamed "Int")
      | _ ->
          refuse_at "OU-E-FIELD" sp
            (Printf.sprintf "field access '.%s' on %s" fname (string_of_ty rt)) []
          |> fun _ -> TNamed "Int")
  | EEncode sub -> (
      let st = typeof ctx env sub in
      (match st with
       | TNamed ("TxInfo" | "TxOut" | "TxIn" | "MintEntry") ->
           refuse_at "OU-E-ENCODE" sp
             "@encode of a ledger handle has no Data encoding" []
       | _ -> ());
      TNamed "Data")
  | EDecode (ty, sub) -> (
      ty_known ctx ty sp;
      let st = typeof ctx env sub in
      (match st with
       | TNamed "Data" | TNamed "Bytes" -> ()
       | _ ->
           refuse_at "OU-E-DECODE" sp
             (Printf.sprintf "@decode needs Data, found %s" (string_of_ty st)) []);
      ty)
  | ERecordLit (name, fields) -> (
      match Hashtbl.find_opt ctx.types name with
      | Some { d_kind = DRecord { fields = decls; _ }; _ } ->
          List.iter
            (fun (fname, fexpr) ->
               match List.find_opt (fun d -> String.equal d.f_name fname) decls with
               | None ->
                   refuse_at "OU-E-FIELD" sp
                     (Printf.sprintf "record %s has no field '%s'" name fname) []
               | Some d ->
                   let ft = typeof ctx env fexpr in
                   compat ctx d.f_ty ft fexpr sp |> ignore)
            fields;
          let given = List.map (fun (n, _) -> n) fields in
          (match
             List.find_opt
               (fun d -> not (List.mem d.f_name given))
               decls
           with
           | Some d ->
               refuse_at "OU-E-FIELD" sp
                 (Printf.sprintf "record literal for %s is missing field '%s'"
                    name d.f_name) []
               |> fun _ -> ()
           | None -> ());
          if
            List.length given
            <> List.length (List.sort_uniq String.compare given)
          then
            refuse_at "OU-E-FIELD" sp
              (Printf.sprintf "duplicate field in %s literal" name) [];
          TNamed name
      | Some _ ->
          refuse_at "OU-E-TYPE" sp
            (Printf.sprintf "'%s' is not a record type" name) [] |> fun _ -> TNamed name
      | None ->
          refuse_at "OU-E-TYPE" sp
            (Printf.sprintf "unknown record type '%s'" name) [] |> fun _ -> TNamed name)
  | EVariantLit (name, _, args) ->
      if String.equal name "Some" then begin
        match args with
        | [ a ] -> TOptionOf (typeof ctx env a)
        | _ ->
            refuse_at "OU-E-TYPE" sp "@Some takes exactly one payload" []
            |> fun _ -> TOptionOf (TNamed "Int")
      end else if String.equal name "None" then begin
        (match args with
         | [] -> ()
         | _ -> refuse_at "OU-E-TYPE" sp "@None takes no payload" []);
        TOptionOf (TNamed "Int")
      end else (
        match find_variant_arm ctx name with
        | Some (tname, _d, arm) ->
            if List.length args <> List.length arm.a_fields then
              refuse_at "OU-E-TYPE" sp
                (Printf.sprintf "variant arm @%s takes %d payload(s), found %d"
                   name (List.length arm.a_fields) (List.length args)) [];
            List.iter2
              (fun a f ->
                 let at = typeof ctx env a in
                 compat ctx f.f_ty at a sp |> ignore)
              args arm.a_fields;
            TNamed tname
        | None ->
            refuse_at "OU-E-TYPE" sp
              (Printf.sprintf "unknown variant constructor '@%s'" name)
              ~help:"declare it with @variant Name { Arm(args) = tag, ... }"
              [] |> fun _ -> TNamed name)
  | EUnop (Neg, sub) -> (
      let st = typeof ctx env sub in
      if is_int_like st then TNamed "Int"
      else
        refuse_at "OU-E-TYPE" sp "unary '-' needs an integer operand" []
        |> fun _ -> TNamed "Int")
  | EUnop (Not, sub) -> (
      let st = typeof ctx env sub in
      expect_bool ctx st sp "operand of '!'";
      TNamed "Bool")
  | EBinop (op, a, b) -> (
      let at = typeof ctx env a and bt = typeof ctx env b in
      let int_pair what =
        if is_int_like at && is_int_like bt then TNamed "Int"
        else
          refuse_at "OU-E-TYPE" sp
            (Printf.sprintf "%s needs integer operands, found %s and %s" what
               (string_of_ty at) (string_of_ty bt)) [] |> fun _ -> TNamed "Int"
      in
      match op with
      | Add | Sub | Mul | Div | Mod -> int_pair "arithmetic"
      | Lt | Lte | Gt | Gte ->
          if is_int_like at && is_int_like bt then TNamed "Bool"
          else if is_bytes_like at && is_bytes_like bt then TNamed "Bool"
          else
            refuse_at "OU-E-TYPE" sp "comparison needs two integers or two byte strings" []
            |> fun _ -> TNamed "Bool"
      | Eq | Neq ->
          let ok =
            ty_equal at bt
            || (is_int_like at && is_int_like bt)
            || (is_bytes_like at && is_bytes_like bt)
            || (match (at, bt) with
                | TOptionOf _, TOptionOf _ -> true
                | _ -> false)
          in
          if ok then TNamed "Bool"
          else
            refuse_at "OU-E-TYPE" sp
              (Printf.sprintf "equality between %s and %s" (string_of_ty at)
                 (string_of_ty bt)) [] |> fun _ -> TNamed "Bool"
      | And | Or ->
          expect_bool ctx at sp "&&/|| operand";
          expect_bool ctx bt sp "&&/|| operand";
          TNamed "Bool")
  | EMsgSend (recv, parts, args, _spans) -> typeof_msg_send ctx env sp recv parts args

and typeof_msg_send ctx env sp recv parts args =
  let sel = selector_string parts args in
  let arg_tys = List.map (typeof ctx env) args in
  let check_args specs =
    if List.length specs <> List.length arg_tys then
      refuse_at "OU-E-SEL" sp
        (Printf.sprintf "selector '%s' takes %d argument(s), found %d" sel
           (List.length specs) (List.length arg_tys)) [];
    List.iter2
      (fun spec (aty, aexpr) ->
         match spec with
         | None -> ()
         | Some want -> compat ctx want aty aexpr sp |> ignore)
      specs (List.combine arg_tys args)
  in
  let is_self =
    match recv.e_kind with EVar "self" -> true | _ -> false
  in
  if is_self then begin
    match sel with
    | "txInfo" ->
        check_args [];
        TNamed "TxInfo"
    | "ownPolicy" ->
        (if List.mem "minting" ctx.purposes then ()
         else
           refuse_at "OU-E-PURP" sp
             "[self ownPolicy] is Minting-only (the minting policy subject)"
             ~help:"ownPolicy lowers to DecodeData THash28 of the ScriptInfo subject; use ownScriptHash under Spending" []);
        check_args [];
        TNamed "PolicyId"
    | "ownScriptHash" ->
        (if List.mem "spending" ctx.purposes then ()
         else
           refuse_at "OU-E-PURP" sp
             "[self ownScriptHash] is Spending-only"
             ~help:"use ownPolicy under Minting" []);
        check_args [];
        TNamed "ScriptHash"
    | "ownTxOutRef" ->
        (if List.mem "spending" ctx.purposes then ()
         else refuse_at "OU-E-PURP" sp "[self ownTxOutRef] is Spending-only" []);
        check_args [];
        TNamed "TxOutRef"
    | "write:value:" ->
        refuse_at "OU-E-TARGET" sp
          "[self write:value:] is a Midnight ZKIR write"
          ~help:"compile with: objuplc midnight FILE" []
        |> fun _ -> TNamed "void"
    | _ -> (
        match Hashtbl.find_opt ctx.helpers sel with
        | Some (m, _v) ->
            if List.length m.m_params <> List.length args then
              refuse_at "OU-E-SEL" sp
                (Printf.sprintf "helper '%s' takes %d argument(s), found %d" sel
                   (List.length m.m_params) (List.length args)) [];
            List.iter2
              (fun (pty, _, _) (aty, aexpr) ->
                 compat ctx pty aty aexpr sp |> ignore)
              m.m_params (List.combine arg_tys args);
            m.m_ret
        | None ->
            let known =
              "txInfo" :: "ownPolicy" :: "ownScriptHash" :: "ownTxOutRef"
              :: Hashtbl.fold (fun k _ acc -> k :: acc) ctx.helpers []
            in
            unknown_selector ctx sp "self" sel known |> fun _ -> TNamed "Int")
  end else begin
    let rt = typeof ctx env recv in
    match rt with
    | TNamed "TxInfo" -> typeof_tx ctx sp sel arg_tys args check_args
    | TNamed "TxOut" -> typeof_txout ctx sp sel arg_tys args check_args
    | TNamed "TxIn" -> typeof_txin ctx sp sel arg_tys args check_args
    | TNamed "MintEntry" -> typeof_mint_entry ctx sp sel check_args
    | _ ->
        refuse_at "OU-E-SEL" sp
          (Printf.sprintf "message send '%s' to %s: no such receiver builtins" sel
             (string_of_ty rt))
          ~help:"receivers: self, a TxInfo (from [self txInfo]), TxOut/TxIn/MintEntry loop variables"
          [] |> fun _ -> TNamed "Int"
  end

and typeof_tx ctx sp sel _arg_tys _args check_args =
  (* R1-D4: dispatch and return types come from the single
     [builtin_selector_table]; only the ledger-collection refusal is
     receiver-specific and stays here. *)
  match sel with
  | "outputs" | "inputs" | "mintFlattened" | "signatories" ->
      refuse_at "OU-E-COLL" sp
        (Printf.sprintf "[tx %s] is a ledger collection; use it in a for-in loop" sel) []
      |> fun _ -> TNamed "Int"
  | _ -> typeof_builtin ctx sp "TxInfo" sel check_args

and typeof_txout ctx sp sel _arg_tys _args check_args =
  typeof_builtin ctx sp "TxOut" sel check_args

and typeof_txin ctx sp sel _arg_tys _args check_args =
  (* R1-D4: [TxIn inlineDatum] / [hasInlineDatum] were missing from
     this hand-copied checker list while the lowerer implemented
     them; the shared table now carries both receivers' pairs. *)
  typeof_builtin ctx sp "TxIn" sel check_args

and typeof_mint_entry ctx sp sel check_args =
  typeof_builtin ctx sp "MintEntry" sel check_args

let rec check_stmts ctx (env : env) ss =
  List.fold_left (fun env s -> check_stmt ctx env s) env ss

and check_stmt ctx env (s : stmt) =
  let sp = s.s_span in
  match s.s_kind with
  | SDecl (ty, name, e) ->
      ty_known ctx ty sp;
      let vt = typeof ctx env e in
      compat ctx ty vt e sp |> ignore;
      (name, (ty, true)) :: env
  | SAssign (lhs, rhs, _lsp) -> (
      let rt = typeof ctx env rhs in
      match String.split_on_char '\x00' lhs with
      | [ name ] -> (
          match lookup_var env name with
          | Some (ty, true) ->
              compat ctx ty rt rhs sp |> ignore;
              env
          | Some (_, false) ->
              refuse_at "OU-E-ASSIGN" sp
                (Printf.sprintf "cannot assign to parameter/binder '%s'" name) []
              |> fun _ -> env
          | None ->
              refuse_at "OU-E-NAME" sp
                (Printf.sprintf "assignment to unknown variable '%s'" name) []
              |> fun _ -> env)
      | [ name; field ] -> (
          match lookup_var env name with
          | Some (ty, true) -> (
              match ty with
              | TNamed n -> (
                  match Hashtbl.find_opt ctx.types n with
                  | Some { d_kind = DRecord { fields; _ }; _ } -> (
                      match
                        List.find_opt (fun f -> String.equal f.f_name field) fields
                      with
                      | Some f ->
                          compat ctx f.f_ty rt rhs sp |> ignore;
                          env
                      | None ->
                          refuse_at "OU-E-FIELD" sp
                            (Printf.sprintf "record %s has no field '%s'" n field) []
                          |> fun _ -> env)
                  | _ ->
                      refuse_at "OU-E-FIELD" sp
                        (Printf.sprintf "field assignment on non-record %s" n) []
                      |> fun _ -> env)
              | _ ->
                  refuse_at "OU-E-FIELD" sp "field assignment needs a record variable" []
                  |> fun _ -> env)
          | Some (_, false) ->
              refuse_at "OU-E-ASSIGN" sp
                (Printf.sprintf "cannot assign to parameter/binder '%s'" name) []
              |> fun _ -> env
          | None ->
              refuse_at "OU-E-NAME" sp
                (Printf.sprintf "assignment to unknown variable '%s'" name) []
              |> fun _ -> env)
      | _ ->
          refuse_at "OU-E-PARSE" sp "bad assignment target" [] |> fun _ -> env)
  | SRequire e ->
      let t = typeof ctx env e in
      expect_bool ctx t e.e_span "require argument";
      env
  | SReturn None ->
      if ctx.in_for then
        refuse_at "OU-E-LOOP" sp "'return' is forbidden inside a for-in loop" []
        |> fun _ -> env
      else if is_void ctx.ret_ty then env
      else if ctx.is_entry then
        refuse_at "OU-E-RET" sp "entrypoint must return a Bool value" []
        |> fun _ -> env
      else
        refuse_at "OU-E-RET" sp
          (Printf.sprintf "helper must return %s" (string_of_ty ctx.ret_ty)) []
        |> fun _ -> env
  | SReturn (Some e) ->
      if ctx.in_for then
        refuse_at "OU-E-LOOP" sp "'return' is forbidden inside a for-in loop" []
        |> fun _ -> env
      else begin
        let t = typeof ctx env e in
        if is_void ctx.ret_ty then
          refuse_at "OU-E-RET" sp "void method cannot return a value" []
          |> fun _ -> env
        else begin
          compat ctx ctx.ret_ty t e sp |> ignore;
          env
        end
      end
  | SExpr e ->
      ignore (typeof ctx env e);
      env
  | SBreak ->
      if ctx.in_for then
        refuse_at "OU-E-LOOP" sp "'break' is forbidden inside a for-in loop" []
        |> fun _ -> env
      else if ctx.in_switch then env
      else
        refuse_at "OU-E-BREAK" sp "'break' is only allowed (optionally) in a switch arm" []
        |> fun _ -> env
  | SContinue ->
      refuse_at "OU-E-LOOP" sp
        (Printf.sprintf "'continue' is not supported%s" (if ctx.in_for then " inside for-in loops" else ""))
        ~help:"fold guards into the for-in body with if" [] |> fun _ -> env
  | SIf (cond, t, e) ->
      let ct = typeof ctx env cond in
      expect_bool ctx ct cond.e_span "if condition";
      ignore (check_stmts ctx env t);
      (match e with
       | Some e -> ignore (check_stmts ctx env e)
       | None -> ());
      env
  | SSwitch (scrut, arms, def) ->
      let st = typeof ctx env scrut in
      let (vname, varms) =
        match st with
        | TNamed n -> (
            match Hashtbl.find_opt ctx.types n with
            | Some { d_kind = DVariant { arms; _ }; _ } -> (n, arms)
            | _ ->
                refuse_at "OU-E-SWITCH" sp
                  (Printf.sprintf "switch scrutinee of type %s is not a variant"
                     (string_of_ty st)) [] |> fun _ -> (n, []))
        | _ ->
            refuse_at "OU-E-SWITCH" sp "switch scrutinee must be a variant value" []
            |> fun _ -> ("", [])
      in
      let seen = ref [] in
      List.iter
        (fun arm ->
           if List.mem arm.sa_name !seen then
             refuse_at "OU-E-SWITCH" arm.sa_span
               (Printf.sprintf "duplicate case @%s" arm.sa_name) [];
           seen := arm.sa_name :: !seen;
           match
             List.find_opt (fun a -> String.equal a.a_name arm.sa_name) varms
           with
           | None ->
               refuse_at "OU-E-SWITCH" arm.sa_span
                 (Printf.sprintf "variant %s has no arm @%s" vname arm.sa_name) []
           | Some decl ->
               if List.length arm.sa_binders <> List.length decl.a_fields then
                 refuse_at "OU-E-SWITCH" arm.sa_span
                   (Printf.sprintf "case @%s binds %d value(s); the arm carries %d"
                      arm.sa_name (List.length arm.sa_binders)
                      (List.length decl.a_fields)) [];
               let env' =
                 List.fold_left2
                   (fun env b f ->
                      let bt =
                        match b.sb_ty with
                        | None -> f.f_ty
                        | Some declared ->
                            if ty_equal declared f.f_ty then declared
                            else
                              refuse_at "OU-E-SWITCH" b.sb_span
                                (Printf.sprintf
                                   "case binder type %s does not match arm field %s (%s)"
                                   (string_of_ty declared) f.f_name
                                   (string_of_ty f.f_ty)) []
                              |> fun _ -> f.f_ty
                      in
                      (b.sb_name, (bt, false)) :: env)
                   env arm.sa_binders decl.a_fields
               in
               let ctx' = { ctx with in_switch = true } in
               ignore (check_stmts ctx' env' arm.sa_body))
        arms;
      (match def with
       | Some ds ->
           let ctx' = { ctx with in_switch = true } in
           ignore (check_stmts ctx' env ds)
       | None ->
           let covered =
             List.filter
               (fun a -> List.mem a.a_name !seen)
               varms
           in
           if List.length covered <> List.length varms then
             refuse_at "OU-E-SWITCH" sp
               (Printf.sprintf
                  "switch on %s is not exhaustive (missing: %s); add the cases or a controlling default"
                  vname
                  (String.concat ", "
                     (List.filter_map
                        (fun a ->
                           if List.mem a.a_name !seen then None
                           else Some ("@" ^ a.a_name))
                        varms)))
                 ~help:"switch arms are non-fall-through and must cover every variant arm"
                 []);
      env
  | SForIn (ty, name, coll, body) ->
      let (expected, coll_ty) = for_in_target ctx env sp coll in
      (match (ty, expected) with
       | TNamed a, TNamed b when String.equal a b -> ()
       | _ ->
           refuse_at "OU-E-FORIN" sp
             (Printf.sprintf "for-in element type %s does not match collection element %s"
                (string_of_ty ty) (string_of_ty expected)) []);
      let env' = (name, (coll_ty, false)) :: env in
      let ctx' = { ctx with in_for = true } in
      ignore (check_stmts ctx' env' body);
      env
  | SBlock ss ->
      (* R2: standalone brace scope — declarations inside do not
         leak into the enclosing environment. *)
      ignore (check_stmts ctx env ss);
      env

and for_in_target _ctx env sp e =
  match e.e_kind with
  | EMsgSend (recv, parts, args, _spans) when args = [] -> (
      let sel = selector_string parts args in
      let recv_is_tx =
        match recv.e_kind with
        | EMsgSend (r2, p2, a2, _) ->
            (match r2.e_kind with EVar "self" -> true | _ -> false)
            && String.equal (selector_string p2 a2) "txInfo"
        | EVar n -> (
            match lookup_var env n with
            | Some (TNamed "TxInfo", _) -> true
            | _ -> false)
        | _ -> false
      in
      match sel with
      | "outputs" ->
          if recv_is_tx then (TNamed "TxOut", TNamed "TxOut") else
            refuse_at "OU-E-FORIN" sp "for-in collection must be [tx outputs]" []
            |> fun _ -> (TNamed "TxOut", TNamed "TxOut")
      | "inputs" ->
          if recv_is_tx then (TNamed "TxIn", TNamed "TxIn") else
            refuse_at "OU-E-FORIN" sp "for-in collection must be [tx inputs]" []
            |> fun _ -> (TNamed "TxIn", TNamed "TxIn")
      | "mintFlattened" ->
          if recv_is_tx then (TNamed "MintEntry", TNamed "MintEntry") else
            refuse_at "OU-E-FORIN" sp "for-in collection must be [tx mintFlattened]" []
            |> fun _ -> (TNamed "MintEntry", TNamed "MintEntry")
      | "signatories" ->
          if recv_is_tx then (TNamed "Bytes", TNamed "Bytes") else
            refuse_at "OU-E-FORIN" sp "for-in collection must be [tx signatories]" []
            |> fun _ -> (TNamed "Bytes", TNamed "Bytes")
      | _ ->
          refuse_at "OU-E-FORIN" sp
            (Printf.sprintf "unsupported for-in collection '[tx %s]' (outputs/inputs/mintFlattened/signatories)"
               sel) [] |> fun _ -> (TNamed "TxOut", TNamed "TxOut"))
  | _ ->
      refuse_at "OU-E-FORIN" sp
        "for-in iterates a ledger collection: [tx outputs], [tx inputs], [tx mintFlattened] or [tx signatories]"
        [] |> fun _ -> (TNamed "TxOut", TNamed "TxOut")

(* ---------- program assembly ---------- *)
let rec collect_calls_expr e acc =
  match e.e_kind with
  | EMsgSend (recv, parts, args, _) ->
      let acc = collect_calls_expr recv acc in
      let sel = selector_string parts args in
      let acc =
        match recv.e_kind with
        | EVar "self" -> sel :: acc
        | _ -> acc
      in
      List.fold_left (fun a a2 -> collect_calls_expr a2 a) acc args
  | EInt _ | EHex _ | EStr _ | EBool _ | EVar _ -> acc
  | EField (a, _) -> collect_calls_expr a acc
  | EEncode a | EDecode (_, a) | EUnop (_, a) -> collect_calls_expr a acc
  | ERecordLit (_, fs) ->
      List.fold_left (fun a (_, e2) -> collect_calls_expr e2 a) acc fs
  | EVariantLit (_, _, args) ->
      List.fold_left (fun a e2 -> collect_calls_expr e2 a) acc args
  | EBinop (_, a, b) -> collect_calls_expr b (collect_calls_expr a acc)

let rec collect_calls_stmts ss acc =
  List.fold_left
    (fun acc s ->
       match s.s_kind with
       | SDecl (_, _, e) | SRequire e | SExpr e -> collect_calls_expr e acc
       | SAssign (_, e, _) -> collect_calls_expr e acc
       | SReturn (Some e) -> collect_calls_expr e acc
       | SReturn None | SBreak | SContinue -> acc
       | SIf (c, t, e) ->
           let acc = collect_calls_stmts t (collect_calls_expr c acc) in
           (match e with Some e -> collect_calls_stmts e acc | None -> acc)
       | SSwitch (c, arms, def) ->
           let acc =
             List.fold_left
               (fun a arm -> collect_calls_stmts arm.sa_body a)
               (collect_calls_expr c acc) arms
           in
           (match def with Some ds -> collect_calls_stmts ds acc | None -> acc)
       | SForIn (_, _, c, body) ->
           collect_calls_stmts body (collect_calls_expr c acc)
       | SBlock ss -> collect_calls_stmts ss acc)
    acc ss

let check_program (prog : program) : checked =
  let types = Hashtbl.create 16 in
  let type_list = ref [] in
  let params = ref [] in
  let validators = ref [] in
  let base_ctx0 =
    {
      types;
      params = [];
      helpers = Hashtbl.create 4;
      purposes = [];
      ret_ty = TNamed "Bool";
      is_entry = true;
      in_for = false;
      in_switch = false;
    }
  in
  List.iter
    (fun d ->
       match d with
       | TType td ->
           if Hashtbl.mem types td.d_name then
             refuse_at "OU-E-TYPE" td.d_span
               (Printf.sprintf "duplicate type name '%s'" td.d_name) [];
           Hashtbl.replace types td.d_name td;
           type_list := td :: !type_list
       | TParams (fs, _sp) -> params := !params @ fs
       | TValidator v -> validators := !validators @ [ v ]
       | TImpl _ -> ())
    prog.prog_decls;
  (* validate type declarations *)
  List.iter
    (fun td ->
       let check_fields what fs =
         let seen = ref [] in
         List.iter
           (fun f ->
              if List.mem f.f_name !seen then
                refuse_at "OU-E-TYPE" f.f_span
                  (Printf.sprintf "duplicate field '%s' in %s" f.f_name what) [];
              seen := f.f_name :: !seen;
              ty_known base_ctx0 f.f_ty f.f_span)
           fs
       in
       match td.d_kind with
       | DRecord { tag; fields } ->
           if tag < 0 then
             refuse_at "OU-E-TYPE" td.d_span "record constr tag must be >= 0" [];
           check_fields td.d_name fields
       | DVariant { arms } ->
           let tags = ref [] and names = ref [] in
           List.iter
             (fun a ->
                if List.mem a.a_tag !tags then
                  refuse_at "OU-E-TYPE" a.a_span
                    (Printf.sprintf "duplicate variant tag %d in %s" a.a_tag td.d_name) [];
                if List.mem a.a_name !names then
                  refuse_at "OU-E-TYPE" a.a_span
                    (Printf.sprintf "duplicate variant arm '%s' in %s" a.a_name td.d_name) [];
                tags := a.a_tag :: !tags;
                names := a.a_name :: !names;
                check_fields a.a_name a.a_fields)
             arms
       | DOpaque -> ())
    (List.rev !type_list);
  (* params *)
  let param_names = ref [] in
  List.iter
    (fun f ->
       if List.mem f.f_name !param_names then
         refuse_at "OU-E-PARAM" f.f_span
           (Printf.sprintf "duplicate @params field '%s'" f.f_name) [];
       param_names := f.f_name :: !param_names;
       ty_known base_ctx0 f.f_ty f.f_span)
    !params;
  (* merge implementations *)
  let validators =
    let acc = ref !validators in
    List.iter
      (fun d ->
         match d with
         | TImpl (name, ms, sp) -> (
             match List.find_opt (fun v -> String.equal v.v_name name) !acc with
             | Some _ ->
                 acc :=
                   List.map
                     (fun v ->
                        if String.equal v.v_name name then
                          { v with v_methods = v.v_methods @ ms }
                        else v)
                     !acc
             | None ->
                 acc :=
                   !acc
                   @ [ { v_name = name; v_purpose = None; v_methods = ms; v_span = sp } ])
         | _ -> ())
      prog.prog_decls;
    !acc
  in
  (* validator purposes + entry classification *)
  List.iter
    (fun v ->
       (match v.v_purpose with
        | Some p ->
            if normalize_purpose p = None then
              refuse_at "OU-E-PURP" v.v_span
                (Printf.sprintf "unknown validator purpose '%s'" p)
                ~help:"purposes: spending minting certifying rewarding voting proposing" []
        | None -> ());
       let seen = ref [] in
       List.iter
         (fun m ->
            let sel = selector_of_method m in
            if List.mem sel !seen then
              refuse_at "OU-E-SEL" m.m_span
                (Printf.sprintf "duplicate method '%s' in %s" sel v.v_name) [];
            seen := sel :: !seen;
            match entry_purpose_of v.v_purpose m with
            | Some pur ->
                if not (is_bool m.m_ret) then
                  refuse_at "OU-E-PURP" m.m_span
                    (Printf.sprintf "entrypoint '%s' must return Bool" sel) [];
                let n = List.length m.m_params in
                let bad =
                  match pur with
                  | "spending" -> n <> 2
                  | _ -> n < 1 || n > 2
                in
                if bad then
                  refuse_at "OU-E-PURP" m.m_span
                    (Printf.sprintf
                       "entrypoint '%s' (%s) has %d parameter(s); spending takes \
                        (datum, redeemer), other purposes take (redeemer) or (subject, redeemer)"
                       sel pur n) []
            | None -> ())
         v.v_methods)
    validators;
  (* helpers tables (validator-local selectors, R2: a helper of one
     validator is not callable from another — the previous single
     program-wide table leaked selectors across validators despite
     the local-scoping comment). *)
  let helpers_of v =
    let helpers = Hashtbl.create 16 in
    List.iter
      (fun m ->
        match entry_purpose_of v.v_purpose m with
        | None ->
            let sel = selector_of_method m in
            if Hashtbl.mem helpers sel then
              refuse_at "OU-E-SEL" m.m_span
                (Printf.sprintf "duplicate helper selector '%s'" sel) [];
            Hashtbl.replace helpers sel (m, v)
        | Some _ -> ())
      v.v_methods;
    helpers
  in
  (* R1-D3: helper selectors are validator-local for CALLS (each
     validator's [helpers_of] above), but the lowerer emits ONE
     program-wide [fn_decl] per selector, so two validators defining
     the same helper selector would collide there. Refuse the
     duplicate HERE as well as in the lowerer, so [check] and
     [compile] agree exactly instead of check accepting a program
     compile refuses. *)
  let seen_helper_sels = Hashtbl.create 16 in
  List.iter
    (fun v ->
       List.iter
         (fun m ->
            match entry_purpose_of v.v_purpose m with
            | None ->
                let sel = selector_of_method m in
                (match Hashtbl.find_opt seen_helper_sels sel with
                 | Some first_v ->
                     refuse_at "OU-E-SEL" m.m_span
                       (Printf.sprintf
                          "duplicate helper selector '%s' across validators \
                           (%s and %s)" sel first_v v.v_name)
                       []
                 | None -> Hashtbl.replace seen_helper_sels sel v.v_name)
            | Some _ -> ())
         v.v_methods)
    validators;
  let purposes_of_validator v =
    let from_explicit =
      match v.v_purpose with
      | Some p -> [ String.lowercase_ascii p ]
      | None -> []
    in
    let from_entries =
      List.filter_map (entry_purpose_of v.v_purpose) v.v_methods
    in
    from_explicit @ from_entries
  in
  (* walk every method *)
  List.iter
    (fun v ->
       List.iter
         (fun m ->
            let entry_pur = entry_purpose_of v.v_purpose m in
            let ctx =
              {
                types;
                params = !params;
                helpers = helpers_of v;
                purposes =
                  (match entry_pur with
                   | Some p -> p :: purposes_of_validator v
                   | None -> purposes_of_validator v);
                ret_ty = m.m_ret;
                is_entry = entry_pur <> None;
                in_for = false;
                in_switch = false;
              }
            in
            let mut_ty = TNamed "Int" in
            ignore mut_ty;
            (* R2: a method parameter colliding with a script
               parameter is ambiguous (which binding a use refers
               to) — diagnose instead of silently shadowing. *)
            List.iter
              (fun (_, n, sp) ->
                if List.exists (fun f -> String.equal f.f_name n) !params then
                  refuse_at "OU-E-PARAM" sp
                    (Printf.sprintf
                       "method parameter '%s' collides with script \
                        parameter of the same name"
                       n)
                    [])
              m.m_params;
            let env0 =
              (List.map (fun f -> (f.f_name, (f.f_ty, false))) !params)
              @ List.map (fun (ty, n, _sp) -> (n, (ty, false))) m.m_params
            in
            List.iter (fun (ty, _, sp) -> ty_known ctx ty sp) m.m_params;
            ty_known ctx m.m_ret m.m_span;
            ignore (check_stmts ctx env0 m.m_body);
            if not (is_void m.m_ret) && not (stmts_always_return m.m_body) then
              refuse_at "OU-E-RET" m.m_span
                (Printf.sprintf "method '%s' does not return on every path"
                   (selector_of_method m)) [])
         v.v_methods)
    validators;
  (* helper DAG acyclicity (per validator, matching the scoped
     helper tables above) *)
  List.iter
    (fun v ->
      let helpers = helpers_of v in
      let state = Hashtbl.create 16 in
      let rec visit sel sp =
        match Hashtbl.find_opt state sel with
        | Some 2 -> ()
        | Some 1 ->
            refuse_at "OU-E-CYCLE" sp
              (Printf.sprintf "recursive helper call chain through '%s' (helpers must form a DAG)" sel) []
        | _ ->
            Hashtbl.replace state sel 1;
            (match Hashtbl.find_opt helpers sel with
             | Some (m, _v) ->
                 List.iter
                   (fun callee ->
                      if Hashtbl.mem helpers callee then visit callee m.m_span)
                   (collect_calls_stmts m.m_body [])
             | None -> ());
            Hashtbl.replace state sel 2
      in
      Hashtbl.iter (fun sel (m, _v) -> visit sel m.m_span) helpers)
    validators;
  {
    ck_program = prog;
    ck_types = List.rev !type_list;
    ck_params = !params;
    ck_validators = validators;
  }



