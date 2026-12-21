open Lamada_ast
module IR = Cabol_backend.Cardano_ir
module SC = Cabol_kernel.Script_context

type purpose = SC.purpose

let purpose_of_name = function
  | "spending" -> Some SC.Spending
  | "minting" -> Some SC.Minting
  | "rewarding" -> Some SC.Rewarding
  | "certifying" -> Some SC.Certifying
  | "voting" -> Some SC.Voting
  | "proposing" -> Some SC.Proposing
  | _ -> None

let purpose_name = function
  | SC.Spending -> "spending"
  | SC.Minting -> "minting"
  | SC.Rewarding -> "rewarding"
  | SC.Certifying -> "certifying"
  | SC.Voting -> "voting"
  | SC.Proposing -> "proposing"

type fn_info = {
  fn_name : string;
  fn_params : (string * ty) list;
  fn_ret : ty;
  fn_body : sx list;
  fn_span : span;
  fn_value_lambda : sx option;
}

type loop_desc =
  | Range_loop of {
      index_name : string;
      acc_names : string list;
      acc_tys : ty list;
      lo : sx;
      hi : sx;
      hi_plus_one : bool;
      inits : sx list;
      updates : sx list;
      result_ty : ty;
    }
  | List_loop of {
      coll : sx;
      elem_name : string;
      tail_name : string;
      acc_names : string list;
      acc_tys : ty list;
      inits : sx list;
      updates : sx list;
      result_ty : ty;
    }

type validator_info = {
  v_name : string;
  v_purpose : purpose;
  v_purpose_name : string;
  v_datum_binder : string option;
  v_datum_ty : ty;
  v_redeemer_binder : string;
  v_redeemer_ty : ty;
  v_body : sx list;
  v_span : span;
}

type binding =
  | BVar of ty
  | BFn of (string * ty) list * ty
  | BLocalFn of {
      lf_params : (string * ty) list;
      lf_body : sx list;
      lf_env : (string * binding) list;
      lf_ret : ty;
    }
  | BParam of ty

and env = (string * binding) list

type checked = {
  ck_name : string;
  ck_span : span;
  ck_records : (string * record_info) list;
  ck_variants : (string * variant_info) list;
  ck_params : (string * ty * span) list;
  ck_fns : fn_info list;
  ck_validator : validator_info;
  ck_invariants : (string * sx * span) list;
  ck_tys : (int, ty) Hashtbl.t;
  ck_loops : (int, loop_desc) Hashtbl.t;
  ck_decls : sx list;
}

(* Wave P1: innermost macro-template definition span for the
    expression currently being checked (set by [check_expr]). *)
let cur_macro_def : span option ref = ref None

let refuse_ex ?help ?related code sp msg =
  let related =
    match related with
    | Some _ as r -> r
    | None -> (
        match !cur_macro_def with
        | Some d when d <> sp ->
            Some [ { Cabol_backend.Diagnostic.loc = d;
                     message = "macro template defined here" } ]
        | _ -> None)
  in
  Lamada_ast.refuse ?help ?related code sp msg

let refuse code sp msg = refuse_ex code sp msg
let suggest = Cabol_backend.Diagnostic_suggest.format_unknown
let lovelace_max = Lamada_ast.lovelace_max

(* ---------- state ---------- *)

type ctx = {
  mutable records : (string * record_info) list;
  mutable variants : (string * variant_info) list;
  mutable params : (string * ty * span) list;
  mutable fns : fn_info list;
  mutable validator : validator_info option;
  mutable invariants : (string * sx * span) list;
  tys : (int, ty) Hashtbl.t;
  loops : (int, loop_desc) Hashtbl.t;
  mutable purpose : purpose option;
  mutable top_env : env;
}

let record_of_name ctx name = List.assoc_opt name ctx.records
let variant_of_name ctx name = List.assoc_opt name ctx.variants

let rec occurs id t =
  match prune t with
  | TVar (j, _) -> j = id
  | TList a -> occurs id a
  | TOption a -> occurs id a
  | TMap (a, b) -> occurs id a || occurs id b
  | TTuple ts -> List.exists (occurs id) ts
  | _ -> false

let rec unify sp a b =
  let a = prune a and b = prune b in
  match (a, b) with
  | TVar (i, _), TVar (j, _) when i = j -> ()
  | TVar (i, r), t -> if not (occurs i t) then r := t else refuse "LAMA-E-TYPE" sp "recursive type"
  | t, TVar (j, r) -> if not (occurs j t) then r := t else refuse "LAMA-E-TYPE" sp "recursive type"
  | TInt, TInt | TBool, TBool | TBytes, TBytes | THash32, THash32
  | TAssetName, TAssetName | TPosix, TPosix | TUnit, TUnit | TOpaque, TOpaque
  | TLovelace, TLovelace | TBps, TBps | TBls_g1, TBls_g1 | TBls_g2, TBls_g2
  | TBls_ml, TBls_ml ->
      ()
  | THash28_nom x, THash28_nom y when x = y -> ()
  | TList x, TList y -> unify sp x y
  | TOption x, TOption y -> unify sp x y
  | TMap (x1, y1), TMap (x2, y2) ->
      unify sp x1 x2;
      unify sp y1 y2
  | TTuple xs, TTuple ys when List.length xs = List.length ys ->
      List.iter2 (unify sp) xs ys
  | TRecord_ref x, TRecord_ref y when x = y -> ()
  | TVariant_ref x, TVariant_ref y when x = y -> ()
  | _ ->
      let conversion_help =
        match (prune a, prune b) with
        | TLovelace, TInt -> Some "convert with lovelace->int (or int->lovelace)"
        | TInt, TLovelace -> Some "convert with int->lovelace"
        | TBps, TInt -> Some "convert with bps->int (or int->bps)"
        | TInt, TBps -> Some "convert with int->bps"
        | TPosix, TInt -> Some "convert with posix->int (or int->posix)"
        | TInt, TPosix -> Some "convert with int->posix"
        | THash28_nom _, TBytes -> Some "convert with pkh->bytes / policy-id->bytes / script-hash->bytes"
        | TBytes, THash28_nom _ -> Some "convert with bytes->pkh / bytes->policy-id / bytes->script-hash"
        | TBytes, THash32 -> Some "convert with bytes->hash32"
        | THash32, TBytes -> Some "convert with hash32->bytes"
        | TAssetName, TBytes -> Some "convert with asset-name->bytes"
        | TBytes, TAssetName -> Some "convert with bytes->asset-name"
        | _ -> None in
      refuse_ex "LAMA-E-TYPE" sp
        (Printf.sprintf "type mismatch: expected %s, found %s"
           (string_of_ty a) (string_of_ty b))
        ?help:conversion_help

let rec ty_equal a b =
  let a = prune a and b = prune b in
  match (a, b) with
  | TVar _, _ -> false
  | _, TVar _ -> false
  | TInt, TInt | TBool, TBool | TBytes, TBytes | THash32, THash32
  | TAssetName, TAssetName | TPosix, TPosix | TUnit, TUnit | TOpaque, TOpaque
  | TLovelace, TLovelace | TBps, TBps | TBls_g1, TBls_g1 | TBls_g2, TBls_g2
    | TBls_ml, TBls_ml -> true
  | THash28_nom x, THash28_nom y -> x = y
  | TList x, TList y -> ty_equal x y
  | TOption x, TOption y -> ty_equal x y
  | TMap (x1, y1), TMap (x2, y2) -> ty_equal x1 x2 && ty_equal y1 y2
  | TTuple xs, TTuple ys -> List.length xs = List.length ys && List.for_all2 ty_equal xs ys
  | TRecord_ref x, TRecord_ref y -> x = y
  | TVariant_ref x, TVariant_ref y -> x = y
  | _ -> false

let is_unresolved = function TVar _ -> true | _ -> false

let range_check_literal sp ty n =
  match prune ty with
  | TLovelace ->
      if Z.compare n Z.zero < 0 || Z.compare n lovelace_max > 0 then
        refuse "LAMA-E-RANGE" sp
          (Printf.sprintf "lovelace literal %s out of range 0..%s" (Z.to_string n)
             (Z.to_string lovelace_max))
  | TBps ->
      if Z.compare n Z.zero < 0 || Z.compare n (Z.of_string "10000") > 0 then
        refuse "LAMA-E-RANGE" sp
          (Printf.sprintf "basis-points literal %s out of range 0..10000" (Z.to_string n))
  | _ -> ()

let len_check_literal sp ty b =
  let len = Bytes.length b in
  match prune ty with
  | THash28_nom nom ->
      if len <> 28 then
        refuse "LAMA-E-LEN" sp
          (Printf.sprintf "%s literal must be exactly 28 bytes (got %d)" nom len)
  | THash32 ->
      if len <> 32 then
        refuse "LAMA-E-LEN" sp
          (Printf.sprintf "hash32 literal must be exactly 32 bytes (got %d)" len)
  | TAssetName ->
      if len > 32 then
        refuse "LAMA-E-LEN" sp
          (Printf.sprintf "asset-name literal exceeds 32 bytes (got %d)" len)
  | _ -> ()

let rec contains_bls = function
  | TBls_g1 | TBls_g2 | TBls_ml -> true
  | TList t | TOption t -> contains_bls t
  | TMap (a, b) -> contains_bls a || contains_bls b
  | TTuple ts -> List.exists contains_bls ts
  | _ -> false

let reject_bls_data sp ty =
  if contains_bls (prune ty) then
    refuse "LAMA-E-CODEC" sp
      "BLS types have no Data encoding and are refused in Data positions"

let rec schema_depth_of ctx ty visited =
  match prune ty with
  | TList t | TOption t -> 1 + schema_depth_of ctx t visited
  | TMap (a, b) -> 1 + max (schema_depth_of ctx a visited) (schema_depth_of ctx b visited)
  | TTuple ts ->
      1 + (match ts with [] -> 0 | _ -> List.fold_left max 0 (List.map (fun t -> schema_depth_of ctx t visited) ts))
  | TRecord_ref n ->
      if List.mem n visited then 0
      else (match record_of_name ctx n with
        | Some ri -> 1 + (match ri.ri_fields with [] -> 0 | _ -> List.fold_left max 0 (List.map (fun f -> schema_depth_of ctx f.fi_ty (n :: visited)) ri.ri_fields))
        | None -> 0)
  | TVariant_ref n ->
      if List.mem n visited then 0
      else (match variant_of_name ctx n with
        | Some vi -> 1 + (match vi.vi_arms with [] -> 0 | _ -> List.fold_left max 0 (List.map (fun a -> match a.ai_fields with [] -> 0 | _ -> List.fold_left max 0 (List.map (fun f -> schema_depth_of ctx f.fi_ty (n :: visited)) a.ai_fields)) vi.vi_arms))
        | None -> 0)
  | _ -> 0

let reject_deep_schema ctx sp ty =
  if schema_depth_of ctx ty [] > 8 then
    refuse "LAMA-E-CODEC" sp "schema nesting depth exceeds 8"

(* ---------- type surface parsing ---------- *)

let rec parse_ty ctx sx =
  match sx.sx_node with
  | SIdent n | SDefRef n -> (
      match Lamada_prelude.scalar_ty n with
      | Some t -> t
      | None ->
          if record_of_name ctx n <> None then TRecord_ref n
          else if variant_of_name ctx n <> None then TVariant_ref n
          else
            let msg, help = suggest ~kind:"type" ~name:n Lamada_prelude.ty_names in
            refuse_ex "LAMA-E-NAME" sx.sx_span msg ?help)
  | SList (h :: args) -> (
      match name_of h with
      | Some "list" -> (match args with [ t ] -> TList (parse_ty ctx t) | _ -> refuse "LAMA-E-TYPE" sx.sx_span "(list T) takes one type argument")
      | Some "option" -> (match args with [ t ] -> TOption (parse_ty ctx t) | _ -> refuse "LAMA-E-TYPE" sx.sx_span "(option T) takes one type argument")
      | Some "map" -> (match args with [ k; v ] -> TMap (parse_ty ctx k, parse_ty ctx v) | _ -> refuse "LAMA-E-TYPE" sx.sx_span "(map K V) takes two type arguments")
      | Some "tuple" -> TTuple (List.map (parse_ty ctx) args)
      | Some "->" ->
          refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
            "first-class function types (-> ...) are not supported in LamAda v1"
      | _ -> refuse "LAMA-E-TYPE" sx.sx_span "malformed type form")
  | _ -> refuse "LAMA-E-TYPE" sx.sx_span "malformed type"

let parse_binder ctx = function
  | { sx_node = SIdent n; _ } | { sx_node = SDefRef n; _ } -> (n, None)
  | { sx_node = SList [ nm; t ]; _ } -> (
      match name_of nm with
      | Some n -> (n, Some (parse_ty ctx t))
      | None -> refuse "LAMA-E-PARSE" nm.sx_span "binder name must be an identifier")
  | { sx_node = SList [ nm; colon; t ]; _ } when is_ident colon ":" -> (
      match name_of nm with
      | Some n -> (n, Some (parse_ty ctx t))
      | None -> refuse "LAMA-E-PARSE" nm.sx_span "binder name must be an identifier")
  | sx -> refuse "LAMA-E-PARSE" sx.sx_span "malformed binder"

let binder_name_of = function
  | { sx_node = SIdent n; _ } | { sx_node = SDefRef n; _ } -> n
  | { sx_node = SList (({ sx_node = SIdent n; _ } | { sx_node = SDefRef n; _ }) :: _); _ } -> n
  | sx -> refuse "LAMA-E-PARSE" sx.sx_span "malformed binder"

let rec mentions_name name sx =
  match sx.sx_node with
  | SIdent n when n = name -> true
  | SDefRef n when n = name -> true
  | SList xs ->
      (* crude shadowing: lambda/let binders with same name shadow *)
      (match xs with
      | [] -> false
      | h :: _ -> (
          match name_of h with
          | Some "lambda" -> (
              match xs with
              | _ :: params :: body ->
                  if
                    (match list_of params with
                    | Some ps ->
                        List.exists
                          (fun p -> binder_name_of p = name) ps
                    | None -> false)
                  then false
                  else List.exists (mentions_name name) body
              | _ -> List.exists (mentions_name name) xs)
          | Some ("let" | "let*" | "letrec") -> (
              match xs with
              | _ :: binds :: _body ->
                  let bs = match list_of binds with Some b -> b | None -> [] in
                  let shadowed =
                    List.exists
                      (fun b ->
                        match list_of b with
                        | Some (nm :: _) -> binder_name_of nm = name
                        | _ -> false)
                      bs
                  in
                  if shadowed then List.exists (mentions_name name) bs
                  else List.exists (mentions_name name) xs
              | _ -> List.exists (mentions_name name) xs)
          | _ -> List.exists (mentions_name name) xs))
  | _ -> false

let count_mentions name sx =
  let rec go = function
    | s when mentions_name name s && (match s.sx_node with SIdent _ | SDefRef _ -> true | _ -> false) -> 1
    | { sx_node = SList xs; _ } -> List.fold_left (fun a x -> a + go x) 0 xs
    | _ -> 0
  in
  go sx

type lam_info = {
  lam_params : (string * ty) list;
  lam_ret : ty;
  lam_body : sx list;
}

type accessor =
  | Acc_field of record_info * field_info
  | Acc_ctor_record of record_info
  | Acc_ctor_variant of variant_info * arm_info
  | Acc_test of string

(* ---------- checker core ---------- *)

let fail_loop_none () = raise_notrace Not_found

let rec check_expr ctx env ~expected ~lambda_ok sx : ty =
  let saved_def = !cur_macro_def in
  (match sx.sx_def_span with Some d -> cur_macro_def := Some d | None -> ());
  Fun.protect ~finally:(fun () -> cur_macro_def := saved_def) (fun () ->
  let result =
    match sx.sx_node with
    | SInt n -> (
        let exp = match expected with Some t -> prune t | None -> TInt in
        if is_int_like exp then begin
          range_check_literal sx.sx_span exp n;
          exp
        end else if is_unresolved exp then begin
          unify sx.sx_span exp TInt;
          TInt
        end else TInt)
    | SBool _ -> TBool
    | SStr _ -> TBytes
    | SBytes b -> (
        (match expected with
        | Some t -> len_check_literal sx.sx_span t b
        | None -> ());
        match expected with
        | Some t when is_bytes_like (prune t) -> prune t
        | _ -> TBytes)
    | SIdent n -> check_ident ctx env ~lambda_ok sx n false
    | SDefRef n -> check_ident ctx env ~lambda_ok sx n true
    | SList [] -> refuse "LAMA-E-PARSE" sx.sx_span "empty expression ()"
    | SList (h :: args) -> check_form ctx env ~expected ~lambda_ok sx h args
  in
  let result =
    match (expected, prune result) with
    | Some exp, TVar _ -> unify sx.sx_span exp result; prune result
    | _ -> result
  in
  Hashtbl.replace ctx.tys sx.sx_id result;
  result)

and check_ident ctx env ~lambda_ok sx n is_defref =
  ignore lambda_ok;
  let lookup_env =
    if is_defref then ctx.top_env else env
  in
  match List.assoc_opt n lookup_env with
  | Some (BVar t) -> t
  | Some (BParam t) -> t
  | Some (BFn _) ->
      refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
        ("function " ^ n ^ " used as a value; LamAda functions are second-class")
  | Some (BLocalFn _) ->
      refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
        ("local function " ^ n ^ " escapes its direct-call position")
  | None ->
      (match (is_defref, ary0_builtin_ty ctx sx.sx_span n) with
      | _, Some t -> t
      | _ ->
          if n = "signed-by?" || Lamada_prelude.is_builtin_name n then
            refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
              ("builtin " ^ n ^ " used as a value; builtins are not first-class")
          else
            let known = List.map fst lookup_env
              @ List.map (fun f -> f.fn_name) ctx.fns
              @ Lamada_prelude.builtin_names in
            let msg, help = suggest ~kind:"identifier" ~name:n known in
            refuse_ex "LAMA-E-NAME" sx.sx_span msg ?help)

and ary0_builtin_ty ctx sp n =
  match n with
  | "tx/signatories" -> Some (TList TBytes)
  | "tx/inputs" | "tx/ref-inputs" | "tx/outputs" | "tx/certs" | "tx/proposals" ->
      Some (TList TOpaque)
  | "tx/withdrawals" -> Some (TMap (TOpaque, TInt))
  | "tx/votes" -> Some (TMap (TOpaque, TOpaque))
  | "tx/redeemers" -> Some (TMap (TOpaque, TOpaque))
  | "tx/datums" -> Some (TMap (THash32, TOpaque))
  | "tx/mint" -> Some (TMap (TBytes, TMap (TBytes, TInt)))
  | "tx/fee" -> Some TLovelace
  | "tx/id" -> Some THash32
  | "tx/validity-range" -> Some TOpaque
  | "own-policy" ->
      purpose_gate ctx sp n SC.Minting;
      Some (THash28_nom "policy-id")
  | "own-script-hash" ->
      purpose_gate ctx sp n SC.Spending;
      Some (THash28_nom "script-hash")
  | "own-tx-out-ref" ->
      purpose_gate ctx sp n SC.Spending;
      Some TOpaque
  | _ -> None

and purpose_gate ctx sp name want =
  match ctx.purpose with
  | Some p when p = want -> ()
  | Some p ->
      refuse "LAMA-E-PURPOSE" sp
        (Printf.sprintf "%s requires %s purpose (this validator is %s)" name
           (purpose_name want) (purpose_name p))
  | None ->
      refuse "LAMA-E-PURPOSE" sp
        (Printf.sprintf "%s requires %s purpose" name (purpose_name want))

and check_form ctx env ~expected ~lambda_ok sx h args =
  let head = name_of h in
  match head with
  | Some "lambda" -> check_lambda_form ctx env ~lambda_ok sx args
  | Some "let" -> check_let ctx env ~expected ~mode:`Let sx args
  | Some "let*" -> check_let ctx env ~expected ~mode:`LetStar sx args
  | Some "letrec" -> check_letrec ctx env ~expected sx args
  | Some "if" -> check_if ctx env ~expected sx args
  | Some "begin" -> check_body ctx env ~expected sx args
  | Some "and" | Some "or" ->
      List.iter
        (fun a ->
          let t = check_expr ctx env ~expected:(Some TBool) ~lambda_ok:false a in
          unify sx.sx_span t TBool)
        args;
      TBool
  | Some "not" ->
      (match args with
      | [ a ] ->
          let t = check_expr ctx env ~expected:(Some TBool) ~lambda_ok:false a in
          unify sx.sx_span t TBool;
          TBool
      | _ -> arity_error sx 1 (List.length args))
  | Some "match" -> check_match ctx env ~expected sx args
  | Some "match-list" -> check_match_list ctx env ~expected sx args
  | Some "ann" -> check_ann ctx env sx args
  | Some "decode" -> check_decode ctx env sx args
  | Some "require!" -> check_require ctx env sx args
  | Some "error" -> check_error ctx env ~expected sx args
  | Some "quote" | Some "quasiquote" ->
      refuse_ex
        ~help:
          "quote/quasiquote are compile-time forms: use them inside a defmacro \
           body (or as 'x / `x sugar there); they cannot appear in validator \
           runtime code"
        "LAMA-E-PARSE" sx.sx_span
        (Option.get head ^ " is not a validator expression")
  | Some "unquote" | Some "unquote-splicing" ->
      refuse_ex
        ~help:
          "unquote/unquote-splicing are only valid inside a quasiquote \
           template in a defmacro body, e.g. `(f ,x ,@xs); a bare ,x / ,@x \
           escaped to runtime"
        "LAMA-E-PARSE" sx.sx_span
        (Option.get head ^ " escaped quasiquote: not a validator expression")
  | Some "defmacro" ->
      refuse_ex
        ~help:
          "defmacro defines a compile-time macro and is only allowed at \
           top level; it cannot appear inside a validator body"
        "LAMA-E-PARSE" sx.sx_span
        "defmacro is not a validator expression"
  | Some "set!" | Some "set-car!" | Some "set-cdr!" ->
      refuse "LAMA-E-NAME" sx.sx_span
        ("mutation (" ^ Option.get head ^ ") is not supported: validators are pure")
  | Some "apply" ->
      refuse "LAMA-E-NAME" sx.sx_span "apply is banned (would defeat arity and acyclicity)"
  | _ -> check_call ctx env ~expected sx h args ~lambda_ok

and arity_error sx want got =
  refuse "LAMA-E-ARITY" sx.sx_span
    (Printf.sprintf "expected %d argument(s), got %d" want got)

and check_error ctx env ~expected sx args =
  (match args with
  | [ msg ] ->
      let t = check_expr ctx env ~expected:(Some TBytes) ~lambda_ok:false msg in
      (match prune t with
      | TBytes -> ()
      | TVar _ -> unify sx.sx_span t TBytes
      | _ ->
          refuse "LAMA-E-TYPE" sx.sx_span "(error msg): msg must be a string/bytes literal")
  | _ -> ignore (arity_error sx 1 (List.length args)));
  (match expected with Some t -> t | None -> ty_var ())

and check_require ctx env sx args =
  match args with
  | [ cond; msg ] ->
      let ct = check_expr ctx env ~expected:(Some TBool) ~lambda_ok:false cond in
      unify sx.sx_span ct TBool;
      let mt = check_expr ctx env ~expected:(Some TBytes) ~lambda_ok:false msg in
      (match prune mt with
      | TBytes -> ()
      | TVar _ -> unify sx.sx_span mt TBytes
      | _ -> refuse "LAMA-E-TYPE" sx.sx_span "(require! cond msg): msg must be a string");
      TUnit
  | _ -> arity_error sx 2 (List.length args)

and check_body ctx env ~expected sx exprs =
  match exprs with
  | [] -> refuse "LAMA-E-PARSE" sx.sx_span "empty body"
  | [ e ] -> check_expr ctx env ~expected ~lambda_ok:false e
  | e :: rest ->
      let t = check_expr ctx env ~expected:(Some TUnit) ~lambda_ok:false e in
      (match prune t with
      | TUnit -> ()
      | TVar _ -> unify sx.sx_span t TUnit
      | _ ->
          refuse "LAMA-E-TYPE" e.sx_span
            (Printf.sprintf
               "non-final begin expression must have type unit (got %s); \
                use (require! cond msg) for checks" (string_of_ty t)));
      check_body ctx env ~expected sx rest

and check_lambda_form ctx env ~lambda_ok sx args =
  if not lambda_ok then
    refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
      "lambda escapes: lambdas are second-class (define, immediate call, \
       builtin combinators, or direct local calls only)";
  match args with
  | params_sx :: body ->
      let binding = check_lambda ctx env params_sx body sx.sx_span in
      binding.lam_ret
  | _ -> refuse "LAMA-E-PARSE" sx.sx_span "(lambda (params) body+) expected"

(* check a lambda form; returns params+body info, body checked *)
and check_lambda ctx env params_sx body sp =
  let param_sxs = match list_of params_sx with Some ps -> ps | None -> refuse "LAMA-E-PARSE" params_sx.sx_span "lambda params must be a list" in
  let params =
    List.map
      (fun p ->
        let (n, tyn) = parse_binder ctx p in
        (n, (match tyn with Some t -> t | None -> ty_var ()), p))
      param_sxs
  in
  List.iter (fun (_, ty, p) -> Hashtbl.replace ctx.tys p.sx_id ty) params;
  let names = List.map (fun (n, _, _) -> n) params in
  if_has_dups names sp;
  let env' =
    List.fold_left
      (fun e (n, t, _) -> (n, BVar t) :: e)
      env params
  in
  let ret = check_body ctx env' ~expected:None (sx_dummy sp) body in
  { lam_params = List.map (fun (n, t, _) -> (n, t)) params; lam_ret = ret; lam_body = body }

and if_has_dups names sp =
  let rec go seen = function
    | [] -> ()
    | n :: tl ->
        if List.mem n seen then
          refuse "LAMA-E-DUP" sp ("duplicate binder " ^ n)
        else go (n :: seen) tl
  in
  go [] names

and sx_dummy sp =
  {
    sx_id = node_counter ();
    sx_node = SList [];
    sx_span = sp;
    sx_scopes = [];
    sx_def_span = None;
  }

and check_if ctx env ~expected sx args =
  (match args with
  | [ c; t; e ] ->
      let ct = check_expr ctx env ~expected:(Some TBool) ~lambda_ok:false c in
      unify sx.sx_span ct TBool;
      let tt = check_expr ctx env ~expected ~lambda_ok:false t in
      let et =
        check_expr ctx env
          ~expected:(match expected with Some _ -> expected | None -> Some tt)
          ~lambda_ok:false e
      in
      unify sx.sx_span tt et;
      tt
  | [ c; t ] ->
      let ct = check_expr ctx env ~expected:(Some TBool) ~lambda_ok:false c in
      unify sx.sx_span ct TBool;
      let tt = check_expr ctx env ~expected ~lambda_ok:false t in
      (match prune tt with
      | TBool -> TBool
      | TUnit -> TUnit
      | _ ->
          refuse "LAMA-E-ARITY" sx.sx_span
            "(if c t) without else is only allowed for bool/unit results")
  | _ -> arity_error sx 3 (List.length args))

and check_let_bind_rhs_ann ctx env sx name ann rhs =
  (* Binding for a let binding; lambda RHS becomes BLocalFn. [ann] is
     the optional binder type annotation, enforced by unification. *)
  ignore sx;
  match rhs.sx_node with
  | SList (h :: rargs) when name_of h = Some "lambda" -> (
      match rargs with
      | params_sx :: body ->
          (match ann with
          | Some aty ->
              refuse "LAMA-E-TYPE" rhs.sx_span
                (Printf.sprintf "annotated let binder %s: %s cannot annotate a lambda binding"
                   name (string_of_ty aty))
          | None -> ());
          let info = check_lambda ctx env params_sx body rhs.sx_span in
          BLocalFn
            {
              lf_params = info.lam_params;
              lf_body = body;
              lf_env = env;
              lf_ret = info.lam_ret;
            }
      | _ -> refuse "LAMA-E-PARSE" rhs.sx_span "malformed lambda in let")
  | _ ->
      let t = check_expr ctx env ~expected:ann ~lambda_ok:false rhs in
      (match ann with
      | Some aty -> unify rhs.sx_span t aty
      | None -> ());
      BVar t

and check_let ctx env ~expected ~mode sx args =
  match args with
  | binds_sx :: body -> (
      let binds =
        match list_of binds_sx with
        | Some bs -> bs
        | None -> refuse "LAMA-E-PARSE" binds_sx.sx_span "let bindings must be a list"
      in
      let rec collect_names acc = function
        | [] -> acc
        | b :: tl -> (
            match list_of b with
            | Some (nm :: rhs) ->
                let n = binder_name_of nm in
                ignore rhs;
                collect_names (n :: acc) tl
            | _ -> refuse "LAMA-E-PARSE" b.sx_span "malformed let binding")
      in
      let names = collect_names [] binds in
      if_has_dups names sx.sx_span;
      let rec go_bind env' = function
        | [] -> env'
        | b :: tl -> (
            match list_of b with
            | Some (nm :: rhs) ->
                let (n, ann) = parse_binder ctx nm in
                (match (mode, rhs) with
                | `Let, [ fn_sx ] when is_fn_shorthand fn_sx ->
                    let binding = shorthand_binding ctx env' fn_sx in
                    go_bind ((n, binding) :: env') tl
                | _, [ r ] ->
                    let binding = check_let_bind_rhs_ann ctx env' sx n ann r in
                    go_bind ((n, binding) :: env') tl
                | _ -> refuse "LAMA-E-PARSE" b.sx_span "let binding takes one value expression")
            | _ -> refuse "LAMA-E-PARSE" b.sx_span "malformed let binding")
      in
      let env2 =
        match mode with
        | `Let ->
            let env_acc =
              List.fold_left
                (fun e b ->
                  match list_of b with
                  | Some (nm :: rhs) ->
                      let (n, ann) = parse_binder ctx nm in
                      (match rhs with
                      | [ fn_sx ] when is_fn_shorthand fn_sx ->
                          (n, shorthand_binding ctx env fn_sx) :: e
                      | [ r ] -> (n, check_let_bind_rhs_ann ctx env sx n ann r) :: e
                      | _ -> refuse "LAMA-E-PARSE" b.sx_span "let binding takes one value")
                  | _ -> refuse "LAMA-E-PARSE" b.sx_span "malformed let binding")
                env binds
            in
            env_acc
        | `LetStar -> go_bind env binds
      in
      check_body ctx env2 ~expected sx body)
  | _ -> refuse "LAMA-E-PARSE" sx.sx_span "(let bindings body+) expected"

and is_fn_shorthand sx =
  match sx.sx_node with
  | SList (_ :: _ :: _) -> false (* a call expr is not shorthand *)
  | _ -> false

and shorthand_binding _ctx _env _sx =
  refuse "LAMA-E-PARSE" _sx.sx_span "internal shorthand error"

and check_letrec ctx env ~expected sx args =
  ignore expected;
  match args with
  | binds_sx :: body -> (
      let binds =
        match list_of binds_sx with Some bs -> bs | None -> []
      in
      match (try try_loop ctx env sx binds body with Not_found -> None) with
      | Some desc ->
          Hashtbl.replace ctx.loops sx.sx_id desc;
          loop_result_ty desc
      | None ->
          (* classify refusal *)
          let self_names =
            List.filter_map
              (fun b ->
                match list_of b with Some (nm :: _) -> Some (binder_name_of nm) | _ -> None)
              binds
          in
          let mentions_self =
            List.exists
              (fun b ->
                match list_of b with
                | Some (_ :: rhs) ->
                    List.exists
                      (fun n -> List.exists (fun r -> mentions_name n r) rhs)
                      self_names
                | _ -> false)
              binds
          in
          if mentions_self then
            refuse "LAMA-E-RECURSION" sx.sx_span
              "non-tail or unrecognised letrec recursion is refused in LamAda v1; \
               use foldl / fold-range / fold-mint / fold-outputs or a bounded tail loop"
          else
            refuse "LAMA-E-UNBOUNDED" sx.sx_span
              "letrec without a bounded tail-loop shape is refused (LAMA-E-UNBOUNDED)")
  | _ -> refuse "LAMA-E-PARSE" sx.sx_span "(letrec bindings body+) expected"

and loop_result_ty = function
  | Range_loop { result_ty; _ } -> result_ty
  | List_loop { result_ty; _ } -> result_ty

and try_loop ctx env sx binds body =
  match binds with
  | [ b ] -> (
      match list_of b with
      | Some (nm :: [ lam ]) ->
          let loop_name = binder_name_of nm in
          (match
             (try try_range_loop ctx env sx loop_name lam body
              with Not_found -> None)
           with
          | Some d -> Some d
          | None -> try_list_loop ctx env sx loop_name lam body)
      | _ -> None)
  | _ -> None

and lambda_parts lam =
  match lam.sx_node with
  | SList (h :: params_sx :: body) when name_of h = Some "lambda" ->
      Some (params_sx, body)
  | _ -> None

and call_parts sx =
  match sx.sx_node with
  | SList (h :: args) -> Some (h, args)
  | _ -> None

and try_range_loop ctx env sx loop_name lam body =
  let (params_sx, lam_body) =
    match lambda_parts lam with Some x -> x | None -> (fail_loop_none ())
  in
  let params =
    match list_of params_sx with Some ps -> ps | None -> fail_loop_none ()
  in
  if List.length params <> 2 then fail_loop_none ();
  let index_sx = List.nth params 0 in
  let (index_name, index_ann) = parse_binder ctx index_sx in
  let acc_sxs = List.tl params in
  let acc_binders = List.map (parse_binder ctx) acc_sxs in
  let acc_names = List.map fst acc_binders in
  let acc_anns = List.map snd acc_binders in
  if_has_dups (index_name :: acc_names) sx.sx_span;
  if index_name = List.hd acc_names then fail_loop_none ();
  (* body must be a single call (loop lo init...) as final expr; preceding
     exprs checked as unit via check_body on the whole letrec? We check
     only when body is exactly one call, else not a loop shape. *)
  (match body with
  | [ call ] -> (
      match call_parts call with
      | Some (h, init_args) when name_of h = Some loop_name -> (
          if List.length init_args <> List.length params then fail_loop_none ();
          let lo = List.hd init_args in
          let inits = List.tl init_args in
          (* lambda body: single if *)
          match lam_body with
          | [ if_sx ] -> (
              match list_of if_sx with
              | Some (hh :: [ cond; then_e; else_e ]) when name_of hh = Some "if" -> (
                  (* count loop mentions in lam body *)
                  if count_mentions loop_name if_sx <> 1 then fail_loop_none ();
                  match call_parts then_e with
                  | Some (th, targs) when name_of th = Some loop_name -> (
                      if List.length targs <> List.length params then fail_loop_none ();
                      let step = List.nth targs 0 in
                      let updates = List.tl targs in
                      (* step must be (+ index 1) or (+ 1 index) *)
                      (match is_plus_one_step index_name step with
                      | false -> fail_loop_none ()
                      | true -> ());
                      (* cond: (< index hi) or (<= index hi) *)
                      let (hi, hi_plus_one) =
                        match cond_parts index_name cond with
                        | Some x -> x
                        | None -> fail_loop_none ()
                      in
                      (* hi loop-invariant *)
                      if
                        mentions_name index_name hi
                        || List.exists (fun a -> mentions_name a hi) acc_names
                        || mentions_name loop_name hi
                      then fail_loop_none ();
                      (* type accs *)
                      let index_ty = ty_var () in
                      (match index_ann with Some aty -> unify sx.sx_span aty TInt | None -> ());
                      let acc_tys = List.map (fun _ -> ty_var ()) acc_names in
                      List.iter2
                        (fun aty_opt aty ->
                          match aty_opt with Some at -> unify sx.sx_span at aty | None -> ())
                        acc_anns acc_tys;
                      let lam_env =
                        (index_name, BVar index_ty)
                        :: List.fold_left2
                             (fun e n t -> (n, BVar t) :: e)
                             env acc_names acc_tys
                      in
                      let lo_ty = check_expr ctx env ~expected:None ~lambda_ok:false lo in
                      unify sx.sx_span lo_ty TInt;
                      unify sx.sx_span index_ty TInt;
                      let hi_ty = check_expr ctx env ~expected:None ~lambda_ok:false hi in
                      unify sx.sx_span hi_ty TInt;
                      List.iter2
                        (fun init aty ->
                          let t = check_expr ctx env ~expected:(Some aty) ~lambda_ok:false init in
                          unify sx.sx_span t aty)
                        inits acc_tys;
                      List.iter2
                        (fun upd aty ->
                          let t = check_expr ctx lam_env ~expected:(Some aty) ~lambda_ok:false upd in
                          unify sx.sx_span t aty)
                        updates acc_tys;
                      (* single accumulator (v1): else must be literally the acc *)
                      (match else_e.sx_node with
                      | SIdent en when en = List.hd acc_names -> ()
                      | _ -> fail_loop_none ());
                      let result_ty = List.hd acc_tys in
                      let else_ty =
                        check_expr ctx lam_env ~expected:(Some result_ty) ~lambda_ok:false else_e
                      in
                      unify sx.sx_span else_ty result_ty;
                      Hashtbl.replace ctx.tys if_sx.sx_id TBool;
                      Some
                        (Range_loop
                           {
                             index_name;
                             acc_names;
                             acc_tys;
                             lo;
                             hi;
                             hi_plus_one;
                             inits;
                             updates;
                             result_ty;
                           }))
                  | _ -> fail_loop_none ())
              | _ -> fail_loop_none ())
          | _ -> fail_loop_none ())
      | _ -> fail_loop_none ())
  | _ -> fail_loop_none ())


and is_plus_one_step index_name step =
  match list_of step with
  | Some (h :: args) when name_of h = Some "+" -> (
      match args with
      | [ a; b ] ->
          (name_of a = Some index_name && is_int_lit b 1)
          || (name_of b = Some index_name && is_int_lit a 1)
      | _ -> false)
  | _ -> false

and is_int_lit sx n =
  match sx.sx_node with SInt m -> Z.equal m (Z.of_int n) | _ -> false

and cond_parts index_name cond =
  match list_of cond with
  | Some (h :: [ a; b ]) -> (
      match name_of h with
      | Some "<" when name_of a = Some index_name -> Some (b, false)
      | Some "<=" when name_of a = Some index_name -> Some (b, true)
      | _ -> None)
  | _ -> None

and try_list_loop ctx env sx loop_name lam body =
  let (params_sx, lam_body) =
    match lambda_parts lam with Some x -> x | None -> fail_loop_none ()
  in
  let params =
    match list_of params_sx with Some ps -> ps | None -> fail_loop_none ()
  in
  if List.length params <> 2 then fail_loop_none ();
  let (xs_name, xs_ann) = parse_binder ctx (List.nth params 0) in
  let acc_sxs = List.tl params in
  let acc_binders = List.map (parse_binder ctx) acc_sxs in
  let acc_names = List.map fst acc_binders in
  let acc_anns = List.map snd acc_binders in
  if_has_dups (xs_name :: acc_names) sx.sx_span;
  (match body with
  | [ call ] -> (
      match call_parts call with
      | Some (h, init_args) when name_of h = Some loop_name -> (
          if List.length init_args <> List.length params then fail_loop_none ();
          let coll = List.hd init_args in
          let inits = List.tl init_args in
          match lam_body with
          | [ ml ] -> (
              match list_of ml with
              | Some (hh :: scrut :: arms) when name_of hh = Some "match-list" -> (
                  if name_of scrut <> Some xs_name then fail_loop_none ();
                  if count_mentions loop_name ml <> 1 then fail_loop_none ();
                  if List.length arms <> 2 then fail_loop_none ();
                  let arm_parts arm =
                    match list_of arm with
                    | Some (pat :: body) -> (
                        match list_of pat with
                        | Some (h :: binders) -> Some (h, binders, body)
                        | _ -> None)
                    | _ -> None
                  in
                  let parts = List.map arm_parts arms in
                  let find_arm want =
                    List.find_opt
                      (fun pr -> match pr with Some (h, _, _) -> name_of h = Some want | None -> false)
                      parts
                  in
                  let (nil_body, cons_pat, cons_body, cons_binders) =
                    match (find_arm "nil", find_arm "cons") with
                    | Some (Some (_, [], nil_b)), Some (Some (ch, cb, cons_b)) ->
                        (nil_b, ch, cons_b, cb)
                    | _ -> fail_loop_none ()
                  in
                  ignore cons_pat;
                  let (head_name, tail_name, head_ann, tail_ann) =
                    match cons_binders with
                    | [ hd; tl ] ->
                        let (hn, ha) = parse_binder ctx hd in
                        let (tn, ta) = parse_binder ctx tl in
                        if hn = tn then fail_loop_none ();
                        (hn, tn, ha, ta)
                    | _ -> fail_loop_none ()
                  in
                  if_has_dups [ head_name; tail_name ] sx.sx_span;
                  (match nil_body with
                  | [ e ] -> (match e.sx_node with SIdent en when en = List.hd acc_names -> () | _ -> fail_loop_none ())
                  | _ -> fail_loop_none ());
                  
                  (* cons body: single tail loop call; tail used once *)
                  (match cons_body with
                  | [ loop_call ] -> (
                      match call_parts loop_call with
                      | Some (lh, largs) when name_of lh = Some loop_name -> (
                          if List.length largs <> List.length params then
                            fail_loop_none ();
                          if name_of (List.hd largs) <> Some tail_name then
                            fail_loop_none ();
                          if count_mentions tail_name loop_call <> 1 then
                            fail_loop_none ();
                          let updates = List.tl largs in
                          let coll_ty =
                            check_expr ctx env ~expected:None ~lambda_ok:false coll
                          in
                          let elem_ty =
                            match prune coll_ty with
                            | TList e -> e
                            | TOpaque -> TOpaque
                            | TVar _ -> TOpaque
                            | _ ->
                                refuse "LAMA-E-TYPE" coll.sx_span
                                  "list tail loop requires a list collection"
                          in
                          (match xs_ann with Some aty -> unify sx.sx_span aty coll_ty | None -> ());
                          (match head_ann with Some aty -> unify sx.sx_span aty elem_ty | None -> ());
                          (match tail_ann with Some aty -> unify sx.sx_span aty coll_ty | None -> ());
                          let acc_tys = List.map (fun _ -> ty_var ()) acc_names in
                          List.iter2
                            (fun aty_opt aty ->
                              match aty_opt with Some at -> unify sx.sx_span at aty | None -> ())
                            acc_anns acc_tys;
                          List.iter (fun upd -> if mentions_name xs_name upd then fail_loop_none ()) updates;
                          let lam_env =
                            (head_name, BVar elem_ty)
                            :: (tail_name, BVar coll_ty)
                            :: List.fold_left2
                                 (fun e n t -> (n, BVar t) :: e)
                                 env acc_names acc_tys
                          in
                          List.iter2
                            (fun init aty ->
                              let t =
                                check_expr ctx env ~expected:(Some aty)
                                  ~lambda_ok:false init
                              in
                              unify sx.sx_span t aty)
                            inits acc_tys;
                          List.iter2
                            (fun upd aty ->
                              let t =
                                check_expr ctx lam_env ~expected:(Some aty)
                                  ~lambda_ok:false upd
                              in
                              unify sx.sx_span t aty)
                            updates acc_tys;
                          let result_ty = List.hd acc_tys in
                          (match nil_body with
                          | [ e ] ->
                              let t =
                                check_expr ctx lam_env ~expected:(Some result_ty)
                                  ~lambda_ok:false e
                              in
                              unify sx.sx_span t result_ty
                          | _ -> fail_loop_none ());
                          Some
                            (List_loop
                               {
                                 coll;
                                 elem_name = head_name;
                                 tail_name;
                                 acc_names;
                                 acc_tys;
                                 inits;
                                 updates;
                                 result_ty;
                               }))
                      | _ -> fail_loop_none ())
                  | _ -> fail_loop_none ()))
              | _ -> fail_loop_none ())
          | _ -> fail_loop_none ())
      | _ -> fail_loop_none ())
  | _ -> fail_loop_none ())

and check_ann ctx env sx args =
  match args with
  | [ e; ty_sx ] ->
      let t = parse_ty ctx ty_sx in
      let et = check_expr ctx env ~expected:(Some t) ~lambda_ok:false e in
      (match prune et with
      | TVar _ -> unify sx.sx_span et t
      | _ ->
          if not (ty_equal et t) then
            refuse "LAMA-E-TYPE" sx.sx_span
              (Printf.sprintf "(ann e %s): expression has type %s"
                 (string_of_ty t) (string_of_ty et)));
      t
  | _ -> arity_error sx 2 (List.length args)

and check_decode ctx env sx args =
  match args with
  | [ ty_sx; e ] ->
      let t = parse_ty ctx ty_sx in
      reject_bls_data sx.sx_span t;
      reject_deep_schema ctx sx.sx_span t;
      let et = check_expr ctx env ~expected:(Some TOpaque) ~lambda_ok:false e in
      (match prune et with
      | TOpaque -> ()
      | TVar _ -> unify sx.sx_span et TOpaque
      | _ ->
          refuse "LAMA-E-TYPE" sx.sx_span
            "(decode T e) requires e : data (opaque Plutus Data)");
      t
  | _ -> arity_error sx 2 (List.length args)

and check_match ctx env ~expected sx args =
  match args with
  | scrut :: arms ->
      let st = check_expr ctx env ~expected:None ~lambda_ok:false scrut in
      let vty =
        match prune st with
        | TVariant_ref n -> n
        | TVar _ ->
            refuse "LAMA-E-TYPE" scrut.sx_span
              "cannot match on an unannotated value; decode/ann to a variant type first"
        | TOpaque ->
            refuse "LAMA-E-CODEC" scrut.sx_span
              "match on opaque data refused: use (decode VariantType e) first"
        | _ ->
            refuse "LAMA-E-MATCH" scrut.sx_span
              (Printf.sprintf "match scrutinee must be a variant (got %s)" (string_of_ty st))
      in
      let vi =
        match variant_of_name ctx vty with
        | Some v -> v
        | None -> refuse "LAMA-E-CODEC" scrut.sx_span ("unknown variant " ^ vty)
      in
      let result = ty_var () in
      let seen = ref [] in
      let has_wildcard = ref false in
      List.iter
        (fun arm ->
          match list_of arm with
          | Some (pat :: body) -> (
              match list_of pat with
              | Some (head :: binders) -> (
                  match name_of head with
                  | Some "_" ->
                      has_wildcard := true;
                      let env' =
                        match binders with
                        | [ b ] -> (binder_name_of b, BVar (TVariant_ref vty)) :: env
                        | [] -> env
                        | _ ->
                            refuse "LAMA-E-MATCH" arm.sx_span
                              "wildcard match arm takes at most one binder"
                      in
                      let t = check_body ctx env' ~expected:(Some result) arm body in
                      unify arm.sx_span t result
                  | Some arm_name -> (
                      if List.mem arm_name !seen then
                        refuse "LAMA-E-MATCH" arm.sx_span
                          ("duplicate match arm " ^ arm_name);
                      seen := arm_name :: !seen;
                      let ai =
                        match List.find_opt (fun a -> a.ai_name = arm_name) vi.vi_arms with
                        | Some a -> a
                        | None ->
                            refuse "LAMA-E-MATCH" arm.sx_span
                              ("unknown variant arm " ^ arm_name ^ " for " ^ vty)
                      in
                      if List.length binders <> List.length ai.ai_fields then
                        refuse "LAMA-E-MATCH" arm.sx_span
                          (Printf.sprintf "arm %s expects %d binder(s), got %d"
                             arm_name (List.length ai.ai_fields) (List.length binders));
                      let env' =
                        List.fold_left2
                          (fun e b f ->
                            let (bn, btyn) = parse_binder ctx b in
                            (match btyn with
                            | Some t -> unify b.sx_span t f.fi_ty
                            | None -> ());
                            (bn, BVar f.fi_ty) :: e)
                          env binders ai.ai_fields
                      in
                      let t = check_body ctx env' ~expected:(Some result) arm body in
                      unify arm.sx_span t result)
                  | None ->
                      refuse "LAMA-E-MATCH" arm.sx_span "malformed match arm pattern")
              | _ -> refuse "LAMA-E-MATCH" arm.sx_span "malformed match arm")
          | _ -> refuse "LAMA-E-MATCH" arm.sx_span "malformed match arm")
        arms;
      if not !has_wildcard then begin
        let missing =
          List.filter
            (fun a -> not (List.mem a.ai_name !seen))
            vi.vi_arms
        in
        match missing with
        | a :: _ ->
            refuse "LAMA-E-MATCH" sx.sx_span
              ("non-exhaustive match on " ^ vty ^ ": missing arm " ^ a.ai_name)
        | [] -> ()
      end;
      (match expected with
      | Some t -> unify sx.sx_span result t
      | None -> ());
      prune result
  | _ -> refuse "LAMA-E-PARSE" sx.sx_span "(match e arm+) expected"

and check_match_list ctx env ~expected sx args =
  match args with
  | scrut :: arms ->
      let st = check_expr ctx env ~expected:None ~lambda_ok:false scrut in
      let elem_ty =
        match prune st with
        | TList e -> e
        | TOpaque -> TOpaque
        | TVar _ -> TOpaque
        | _ ->
            refuse "LAMA-E-TYPE" scrut.sx_span
              (Printf.sprintf "match-list scrutinee must be a list (got %s)" (string_of_ty st))
      in
      let result = ty_var () in
      let seen_nil = ref false and seen_cons = ref false in
      List.iter
        (fun arm ->
          match list_of arm with
          | Some (pat :: body) -> (
              match list_of pat with
              | Some (head :: binders) -> (
                  match name_of head with
                  | Some "nil" ->
                      if !seen_nil then
                        refuse "LAMA-E-MATCH" arm.sx_span "duplicate nil arm";
                      seen_nil := true;
                      if binders <> [] then
                        refuse "LAMA-E-MATCH" arm.sx_span "nil arm takes no binders";
                      let t = check_body ctx env ~expected:(Some result) arm body in
                      unify arm.sx_span t result
                  | Some "cons" ->
                      if !seen_cons then
                        refuse "LAMA-E-MATCH" arm.sx_span "duplicate cons arm";
                      seen_cons := true;
                      (match binders with
                      | [ hd; tl ] ->
                          let env' =
                            (binder_name_of tl, BVar (TList elem_ty))
                            :: (binder_name_of hd, BVar elem_ty)
                            :: env
                          in
                          let t =
                            check_body ctx env' ~expected:(Some result) arm body
                          in
                          unify arm.sx_span t result
                      | _ ->
                          refuse "LAMA-E-MATCH" arm.sx_span
                            "cons arm takes exactly (head tail) binders")
                  | Some other ->
                      refuse "LAMA-E-MATCH" arm.sx_span
                        ("unknown list arm " ^ other ^ " (expected nil/cons)")
                  | None ->
                      refuse "LAMA-E-MATCH" arm.sx_span "malformed list arm pattern")
              | _ -> refuse "LAMA-E-MATCH" arm.sx_span "malformed list arm")
          | _ -> refuse "LAMA-E-MATCH" arm.sx_span "malformed list arm")
        arms;
      if not (!seen_nil && !seen_cons) then
        refuse "LAMA-E-MATCH" sx.sx_span
          "match-list requires both nil and cons arms";
      (match expected with Some t -> unify sx.sx_span result t | None -> ());
      prune result
  | _ -> refuse "LAMA-E-PARSE" sx.sx_span "(match-list e arm+) expected"

and check_call ctx env ~expected sx h args ~lambda_ok =
  ignore lambda_ok;
  match h.sx_node with
  | SList _ -> (
      (* immediate application of a lambda form *)
      match h.sx_node with
      | SList (hh :: _) when name_of hh = Some "lambda" ->
          let ct = check_expr ctx env ~expected:None ~lambda_ok:true h in
          (match prune ct with
          | _ ->
              (* params were checked inside lambda; re-derive via check_lambda
                 is not possible here (already checked) -- use stored info
                 by checking args against fresh vars is wrong, so instead
                 handle immediate lambdas directly in check_call0 below.
                 This branch is reached only when check_lambda_form ran;
                 param tys live in ctx.tys of param sx nodes. *)
              check_immediate ctx env sx h args)
      | _ ->
          refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
            "calling a computed function value is refused (second-class lambdas)")
  | _ -> check_call_named ctx env ~expected sx h args

and check_immediate ctx env sx lam args =
  match list_of lam with
  | Some (_ :: params_sx :: _body) ->
      let param_sxs =
        match list_of params_sx with Some ps -> ps | None -> []
      in
      if List.length param_sxs <> List.length args then
        refuse "LAMA-E-ARITY" sx.sx_span
          (Printf.sprintf "lambda expects %d argument(s), got %d"
             (List.length param_sxs) (List.length args));
      List.iter
        (fun (p, a) ->
          let pt =
            match Hashtbl.find_opt ctx.tys p.sx_id with
            | Some t -> t
            | None -> (
                let (_n, tyn) = parse_binder ctx p in
                match tyn with Some t -> t | None -> ty_var ())
          in
          let at = check_expr ctx env ~expected:(Some pt) ~lambda_ok:false a in
          unify a.sx_span at pt)
        (List.combine param_sxs args);
      (match Hashtbl.find_opt ctx.tys lam.sx_id with
      | Some t -> t
      | None -> ty_var ())
  | _ -> refuse "LAMA-E-PARSE" lam.sx_span "malformed immediate lambda"

and is_defref_node sx =
  match sx.sx_node with SDefRef _ -> true | _ -> false

and check_call_named ctx env ~expected sx h args =
  let n =
    match name_of h with
    | Some n -> n
    | None -> refuse "LAMA-E-PARSE" h.sx_span "call head must be a name"
  in
  let defref = is_defref_node h in
  (* Lexical precedence (identical in lowering): local binding first,
     then (for SDefRef) top-level binding, then combinators/builtins,
     accessors, conversions. A local lambda therefore shadows a builtin
     consistently in both checker and lowering. *)
  let local_b = if defref then None else List.assoc_opt n env in
  let top_b = List.assoc_opt n ctx.top_env in
(match local_b with
  | Some (BFn (params, ret)) ->
      check_fn_args ctx env sx n params args;
      ret
  | Some (BLocalFn lf) ->
      check_fn_args ctx env sx n lf.lf_params args;
      lf.lf_ret
  | Some (BParam _) ->
      refuse "LAMA-E-TYPE" sx.sx_span ("calling a non-function value " ^ n)
  | Some (BVar ty) ->
      (match prune ty with
      | TVar _ ->
          refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
            ("calling value " ^ n ^ ": functions are second-class")
      | _ ->
          refuse "LAMA-E-TYPE" sx.sx_span ("calling a non-function value " ^ n))
  | None ->
      (match top_b with
      | Some (BFn (params, ret)) when defref ->
          check_fn_args ctx env sx n params args;
          ret
      | Some (BLocalFn lf) when defref ->
          check_fn_args ctx env sx n lf.lf_params args;
          lf.lf_ret
      | Some (BParam _) when defref ->
          refuse "LAMA-E-TYPE" sx.sx_span ("calling a non-function value " ^ n)
      | Some (BVar _) when defref ->
          refuse "LAMA-E-TYPE" sx.sx_span ("calling a non-function value " ^ n)
      | _ ->
          if args = [] && (match ary0_builtin_ty ctx sx.sx_span n with Some _ -> true | None -> false) then
            (match ary0_builtin_ty ctx sx.sx_span n with Some ty -> ty | None -> assert false)
          else if List.mem n Lamada_prelude.combinators then
            check_combinator ctx env ~expected sx n args
          else if List.mem n builtin_dispatch_names then
            check_builtin ctx env ~expected sx n args
          else if accessor_result_ty ctx n <> None && check_accessor ctx env sx n args then
            (match accessor_result_ty ctx n with Some ty -> ty | None -> TBool)
          else if List.mem n Lamada_prelude.conversions then
            check_conversion ctx env sx n args
          else if top_b <> None then
            (match top_b with
            | Some (BFn (params, ret)) ->
                check_fn_args ctx env sx n params args;
                ret
            | Some (BLocalFn lf) ->
                check_fn_args ctx env sx n lf.lf_params args;
                lf.lf_ret
            | _ -> refuse "LAMA-E-TYPE" sx.sx_span ("calling a non-function value " ^ n))
          else if Lamada_prelude.is_builtin_name n then
            refuse "LAMA-E-HIGHER-ORDER" sx.sx_span
              ("builtin " ^ n ^ " is not callable in this position")
          else
            refuse "LAMA-E-NAME" sx.sx_span ("unbound function " ^ n)))

and builtin_dispatch_names =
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

and check_fn_args ctx env sx name params args =
  if List.length params <> List.length args then
    refuse "LAMA-E-ARITY" sx.sx_span
      (Printf.sprintf "%s expects %d argument(s), got %d" name
         (List.length params) (List.length args));
  List.iter2
    (fun (_pn, pt) a ->
      let at = check_expr ctx env ~expected:(Some pt) ~lambda_ok:false a in
      unify a.sx_span at pt)
    params args

and check_accessor ctx env _sx n args =
  (* Returns true if [n] was an accessor/constructor/test and checked.
     (Return type is recovered by the caller via ctx.tys of the call
     node when needed; constructors are the only value-returning case
     and they are handled specially below.) *)
  match find_accessor ctx n with
  | Some (Acc_field (ri, fi)) ->
      (match args with
      | [ a ] ->
          let at = check_expr ctx env ~expected:(Some (TRecord_ref ri.ri_name)) ~lambda_ok:false a in
          (match prune at with
          | TRecord_ref r when r = ri.ri_name -> ()
          | TOpaque ->
              refuse "LAMA-E-CODEC" a.sx_span
                (Printf.sprintf
                   "projecting %s from opaque data refused: \
                    (decode %s e) first"
                   fi.fi_name ri.ri_name)
          | TVar _ -> unify a.sx_span at (TRecord_ref ri.ri_name)
          | _ ->
              refuse "LAMA-E-TYPE" a.sx_span
                (Printf.sprintf "%s expects %s (got %s)" n ri.ri_name (string_of_ty at)));
          true
      | _ -> false)
  | Some (Acc_ctor_record ri) ->
      if List.length args <> List.length ri.ri_fields then
        refuse "LAMA-E-ARITY" _sx.sx_span
          (Printf.sprintf "%s expects %d field(s)" n (List.length ri.ri_fields));
      List.iter2
        (fun a f ->
          let at = check_expr ctx env ~expected:(Some f.fi_ty) ~lambda_ok:false a in
          unify a.sx_span at f.fi_ty)
        args ri.ri_fields;
      true
  | Some (Acc_ctor_variant (vi, ai)) ->
      if List.length args <> List.length ai.ai_fields then
        refuse "LAMA-E-ARITY" _sx.sx_span
          (Printf.sprintf "%s expects %d field(s)" n (List.length ai.ai_fields));
      List.iter2
        (fun a f ->
          let at = check_expr ctx env ~expected:(Some f.fi_ty) ~lambda_ok:false a in
          unify a.sx_span at f.fi_ty)
        args ai.ai_fields;
      ignore vi;
      true
  | Some (Acc_test vn) ->
      (match args with
      | [ a ] ->
          let at = check_expr ctx env ~expected:(Some (TVariant_ref vn)) ~lambda_ok:false a in
          (match prune at with
          | TVariant_ref r when r = vn -> ()
          | TVariant_ref r ->
              refuse "LAMA-E-TYPE" a.sx_span
                (Printf.sprintf "%s expects variant %s (got %s)" n vn r)
          | TVar _ -> unify a.sx_span at (TVariant_ref vn)
          | TOpaque ->
              refuse "LAMA-E-CODEC" a.sx_span
                "variant test on opaque data refused: decode first"
          | _ -> refuse "LAMA-E-TYPE" a.sx_span (n ^ " expects a variant value"));
          true
      | _ -> false)
  | None -> false

and find_accessor ctx n =
  let rec fields = function
    | [] -> None
    | ri :: tl -> (
        match List.find_opt (fun f -> (ri.ri_name ^ "-" ^ f.fi_name) = n) ri.ri_fields with
        | Some fi -> Some (Acc_field (ri, fi))
        | None -> fields tl)
  and ctors_rec = function
    | [] -> None
    | ri :: tl ->
        if n = "make-" ^ ri.ri_name then Some (Acc_ctor_record ri) else ctors_rec tl
  and ctors_var = function
    | [] -> None
    | vi :: tl -> (
        match
          List.find_opt
            (fun a -> n = vi.vi_name ^ "-" ^ a.ai_name || n = "make-" ^ a.ai_name)
            vi.vi_arms
        with
        | Some ai -> Some (Acc_ctor_variant (vi, ai))
        | None -> ctors_var tl)
  and tests = function
    | [] -> None
    | vi :: tl -> (
        match List.find_opt (fun a -> n = a.ai_name ^ "?") vi.vi_arms with
        | Some _ -> Some (Acc_test vi.vi_name)
        | None -> tests tl)
  in
  match fields (List.map snd ctx.records) with
  | Some _ as x -> x
  | None -> (
      match ctors_rec (List.map snd ctx.records) with
      | Some _ as x -> x
      | None -> (
          match ctors_var (List.map snd ctx.variants) with
          | Some _ as x -> x
          | None -> tests (List.map snd ctx.variants)))

and accessor_result_ty ctx n =
  match find_accessor ctx n with
  | Some (Acc_field (_, fi)) -> Some fi.fi_ty
  | Some (Acc_ctor_record ri) -> Some (TRecord_ref ri.ri_name)
  | Some (Acc_ctor_variant (vi, _)) -> Some (TVariant_ref vi.vi_name)
  | Some (Acc_test _) -> Some TBool
  | None -> None

and numeric_cat = function
  | TInt -> Some "int"
  | TLovelace -> Some "lovelace"
  | TBps -> Some "bps"
  | TPosix -> Some "posix"
  | _ -> None

and cat_ty = function
  | "lovelace" -> TLovelace
  | "bps" -> TBps
  | "posix" -> TPosix
  | _ -> TInt

and is_int_literal_sx sx =
  match sx.sx_node with SInt _ -> true | _ -> false

and int_lit_value sx =
  match sx.sx_node with SInt n -> Some n | _ -> None

and range_check_if_literal sp ty sx =
  match int_lit_value sx with
  | Some n -> range_check_literal sp ty n
  | None -> ()

and check_two_numeric ctx env sx args ~op_name ~allow_mixed =
  let sp = sx.sx_span in
  match args with
  | [ a; b ] ->
      let ta = check_expr ctx env ~expected:None ~lambda_ok:false a in
      let tb = check_expr ctx env ~expected:None ~lambda_ok:false b in
      let ca = numeric_cat (prune ta) and cb = numeric_cat (prune tb) in
      (match (ca, cb) with
      | Some x, Some y ->
          range_check_if_literal sp (cat_ty y) a;
          range_check_if_literal sp (cat_ty x) b;
          if x = y then cat_ty x
          else if allow_mixed && (is_int_literal_sx a || is_int_literal_sx b) then
            cat_ty (if is_int_literal_sx a then y else x)
          else if is_int_literal_sx a || is_int_literal_sx b then
            cat_ty (if is_int_literal_sx a then y else x)
          else
            refuse "LAMA-E-TYPE" sx.sx_span
              (Printf.sprintf "%s: nominal type mismatch %s vs %s (use explicit conversions)"
                 op_name (string_of_ty ta) (string_of_ty tb))
      | _ ->
          refuse "LAMA-E-TYPE" sx.sx_span
            (Printf.sprintf "%s expects integer operands (got %s and %s)"
               op_name (string_of_ty ta) (string_of_ty tb)))
  | _ -> arity_error sx 2 (List.length args)

and check_builtin ctx env ~expected sx n args =
  ignore expected;
  let sp = sx.sx_span in
  let one ty a =
    let t = check_expr ctx env ~expected:(Some ty) ~lambda_ok:false a in
    unify sp t ty;
    t
  in
  let bytes_like a =
    let t = check_expr ctx env ~expected:None ~lambda_ok:false a in
    match prune t with
    | TBytes | THash28_nom _ | THash32 | TAssetName -> t
    | TVar _ -> t
    | _ ->
        refuse "LAMA-E-TYPE" sp
          (Printf.sprintf "%s expects a bytes-like argument (got %s)" n (string_of_ty t))
  in
  match n with
  | "signed-by?" ->
      (match args with
      | [ a ] -> ignore (one (THash28_nom "pkh") a); TBool
      | _ -> arity_error sx 1 (List.length args))
  | "paid-to" ->
      (match args with
      | [ a ] -> ignore (one (THash28_nom "pkh") a); TLovelace
      | _ -> arity_error sx 1 (List.length args))
  | "paid-to-script" ->
      (match args with
      | [ a ] ->
          (* script-hash: THash28, 28 bytes (L-H2) *)
          let t = one (THash28_nom "script-hash") a in
          (match prune t with
          | THash28_nom "script-hash" -> ()
          | TVar _ -> unify sp t (THash28_nom "script-hash")
          | _ ->
              refuse "LAMA-E-TYPE" sp
                "(paid-to-script h): h must have type script-hash (28 bytes)");
          TLovelace
      | _ -> arity_error sx 1 (List.length args))
  | "starts-after?" | "starts-at-or-after?" | "ends-before?"
  | "ends-strictly-before?" | "ends-at-or-before?" ->
      (match args with
      | [ a ] -> ignore (one TPosix a); TBool
      | _ -> arity_error sx 1 (List.length args))
  | "own-policy" ->
      purpose_gate ctx sp n SC.Minting;
      (match args with [] -> THash28_nom "policy-id" | _ -> arity_error sx 0 (List.length args))
  | "own-script-hash" ->
      purpose_gate ctx sp n SC.Spending;
      (match args with
      | [] -> THash28_nom "script-hash"
      | _ -> arity_error sx 0 (List.length args))
  | "own-tx-out-ref" ->
      purpose_gate ctx sp n SC.Spending;
      (match args with [] -> TOpaque | _ -> arity_error sx 0 (List.length args))
  | "+" | "-" | "*" ->
      if args = [] then arity_error sx 2 0
      else if List.length args = 1 then
        refuse "LAMA-E-ARITY" sx.sx_span (n ^ " expects at least 2 arguments")
      else begin
        let tys =
          List.map
            (fun a -> check_expr ctx env ~expected:None ~lambda_ok:false a)
            args
        in
        let tys =
          List.map
            (fun ty ->
              match prune ty with
              | TVar _ ->
                  unify sx.sx_span ty TInt;
                  TInt
              | _ -> ty)
            tys
        in
        (* cat0 from first non-literal operand *)
        let cat0 =
          let rec find2 pairs =
            match pairs with
            | [] -> None
            | (a, t) :: tl ->
                if is_int_literal_sx a then find2 tl else numeric_cat (prune t)
          in
          match find2 (List.combine args tys) with
          | Some c -> c
          | None ->
              if List.for_all is_int_literal_sx args then "int"
              else
                refuse "LAMA-E-TYPE" sx.sx_span
                  (Printf.sprintf "%s expects integer operands" n)
        in
        List.iter2
          (fun a t ->
            if is_int_literal_sx a then
              range_check_if_literal sx.sx_span (cat_ty cat0) a
            else
              (match numeric_cat (prune t) with
              | Some c when c = cat0 -> ()
              | _ ->
                  refuse "LAMA-E-TYPE" sx.sx_span
                    (Printf.sprintf "%s: nominal type mismatch %s vs %s"
                       n (string_of_ty (cat_ty cat0)) (string_of_ty t))))
          args tys;
        cat_ty cat0
      end
  | "quotient" | "remainder" | "modulo" | "floor-quotient" ->
      let r = check_two_numeric ctx env sx args ~op_name:n ~allow_mixed:false in
      (match prune r with
      | TInt -> TInt
      | _ ->
          (* operands were lovelace etc: require int disposal *)
          refuse "LAMA-E-TYPE" sx.sx_span
            (Printf.sprintf "%s expects plain int operands; convert with lovelace->int / bps->int" n))
  | "=" | "/=" | "<" | "<=" | ">" | ">=" ->
      (match args with
      | [ a; b ] ->
          let ta = check_expr ctx env ~expected:None ~lambda_ok:false a in
          let tb = check_expr ctx env ~expected:None ~lambda_ok:false b in
          let pa, pb = (prune ta, prune tb) in
          let is_ordering = n = "<" || n = "<=" || n = ">" || n = ">=" in
          if is_ordering then begin
            if is_unresolved pa || is_unresolved pb then begin
              if is_unresolved pa && is_unresolved pb then begin
                unify sp ta TInt;
                unify sp tb TInt
              end else if is_unresolved pa && is_int_like pb then
                unify sp ta tb
              else if is_unresolved pb && is_int_like pa then
                unify sp tb ta;
              if not (is_int_like (prune ta) && is_int_like (prune tb)) then
                refuse "LAMA-E-TYPE" sp
                  (Printf.sprintf "%s is only defined on integer-like values (got %s and %s)" n (string_of_ty ta) (string_of_ty tb));
              range_check_if_literal sp (prune tb) a;
              range_check_if_literal sp (prune ta) b
            end else if is_int_like pa && is_int_like pb then begin
              range_check_if_literal sp tb a;
              range_check_if_literal sp ta b;
              (match (numeric_cat pa, numeric_cat pb) with
              | Some x, Some y when x = y -> ()
              | Some _, Some _ ->
                  if is_int_literal_sx a || is_int_literal_sx b then ()
                  else refuse "LAMA-E-TYPE" sp (Printf.sprintf "%s: nominal mismatch %s vs %s" n (string_of_ty ta) (string_of_ty tb))
              | _ -> ())
            end else
              refuse "LAMA-E-TYPE" sp
                (Printf.sprintf "%s is only defined on integer-like values (got %s and %s)" n (string_of_ty ta) (string_of_ty tb))
          end else if is_int_like pa && is_int_like pb then begin
            range_check_if_literal sp tb a;
            range_check_if_literal sp ta b;
            (match (numeric_cat pa, numeric_cat pb) with
            | Some x, Some y when x = y -> ()
            | Some _, Some _ ->
                if is_int_literal_sx a || is_int_literal_sx b then ()
                else refuse "LAMA-E-TYPE" sp (Printf.sprintf "%s: nominal mismatch %s vs %s" n (string_of_ty ta) (string_of_ty tb))
            | _ -> ())
          end else if is_bytes_like pa && is_bytes_like pb then begin
            let bytes_lit sx = match sx.sx_node with SBytes _ -> true | _ -> false in
            if ty_equal ta tb then ()
            else if bytes_lit a && not (bytes_lit b) then len_check_literal sp pb (match a.sx_node with SBytes bb -> bb | _ -> Bytes.empty)
            else if bytes_lit b && not (bytes_lit a) then len_check_literal sp pa (match b.sx_node with SBytes bb -> bb | _ -> Bytes.empty)
            else
              refuse "LAMA-E-TYPE" sp
                (Printf.sprintf "%s: nominal bytes mismatch %s vs %s" n (string_of_ty ta) (string_of_ty tb))
          end else if (match (pa, pb) with TBls_ml, _ | _, TBls_ml -> true | _ -> false) then
            refuse "LAMA-E-TYPE" sp
              (Printf.sprintf "%s on bls-ml-result is not supported; use bls-final-verify to compare BLS results" n)
          else if ty_equal ta tb then ()
          else if is_unresolved pa || is_unresolved pb then unify sp ta tb
          else
            refuse "LAMA-E-TYPE" sp
              (Printf.sprintf "%s: type mismatch %s vs %s" n
                 (string_of_ty ta) (string_of_ty tb));
          TBool
      | _ -> arity_error sx 2 (List.length args))
  | "bytes=?" ->
      (match args with
      | [ a; b ] ->
          let ta = bytes_like a and tb = bytes_like b in
          let bytes_lit sx = match sx.sx_node with SBytes _ -> true | _ -> false in
          if ty_equal ta tb then ()
          else if bytes_lit a && not (bytes_lit b) then
            len_check_literal sp (prune tb) (match a.sx_node with SBytes bb -> bb | _ -> Bytes.empty)
          else if bytes_lit b && not (bytes_lit a) then
            len_check_literal sp (prune ta) (match b.sx_node with SBytes bb -> bb | _ -> Bytes.empty)
          else if is_unresolved (prune ta) || is_unresolved (prune tb) then unify sp ta tb
          else
            refuse "LAMA-E-TYPE" sp
              (Printf.sprintf "bytes=?: type mismatch %s vs %s" (string_of_ty ta) (string_of_ty tb));
          TBool
      | _ -> arity_error sx 2 (List.length args))
  | "bytes-length" ->
      (match args with
      | [ a ] ->
          (match prune (bytes_like a) with
          | TBytes -> TInt
          | _ ->
              refuse "LAMA-E-TYPE" sp
                "(bytes-length b): b must have type bytes (hash types are opaque; use ->bytes first)")
      | _ -> arity_error sx 1 (List.length args))
  | "append-bytes" ->
      (match args with
      | [ a; b ] -> ignore (bytes_like a); ignore (bytes_like b); TBytes
      | _ -> arity_error sx 2 (List.length args))
  | "slice-bytes" ->
      (match args with
      | [ b; s; l ] ->
          ignore (bytes_like b);
          ignore (one TInt s);
          ignore (one TInt l);
          TBytes
      | _ -> arity_error sx 3 (List.length args))
  | "blake2b-256" | "sha2-256" | "blake2b-224" | "sha3-256" | "keccak-256"
  | "ripemd160" ->
      (match args with
      | [ a ] -> ignore (bytes_like a); TBytes
      | _ -> arity_error sx 1 (List.length args))
  | "verify-ed25519" ->
      (match args with
      | [ k; m; s_ ] ->
          ignore (bytes_like k);
          ignore (bytes_like m);
          ignore (bytes_like s_);
          TBool
      | _ -> arity_error sx 3 (List.length args))
  | "bls-g1-add" | "bls-g2-add" ->
      (match args with
      | [ a; b ] ->
          let t = if n = "bls-g1-add" then TBls_g1 else TBls_g2 in
          ignore (one t a);
          ignore (one t b);
          t
      | _ -> arity_error sx 2 (List.length args))
  | "bls-g1-equal" | "bls-g2-equal" ->
      (match args with
      | [ a; b ] ->
          let t = if n = "bls-g1-equal" then TBls_g1 else TBls_g2 in
          ignore (one t a);
          ignore (one t b);
          TBool
      | _ -> arity_error sx 2 (List.length args))
  | "bls-g1-scalar-mul" | "bls-g2-scalar-mul" ->
      (match args with
      | [ a; b ] ->
          let t = if n = "bls-g1-scalar-mul" then TBls_g1 else TBls_g2 in
          ignore (one TInt a);
          ignore (one t b);
          t
      | _ -> arity_error sx 2 (List.length args))
  | "bls-g1-hash-to-group" | "bls-g2-hash-to-group" ->
      (match args with
      | [ a; b ] ->
          ignore (bytes_like a);
          ignore (bytes_like b);
          if n = "bls-g1-hash-to-group" then TBls_g1 else TBls_g2
      | _ -> arity_error sx 2 (List.length args))
  | "bls-g1-neg" | "bls-g2-neg" ->
      (match args with
      | [ a ] ->
          let t = if n = "bls-g1-neg" then TBls_g1 else TBls_g2 in
          ignore (one t a);
          t
      | _ -> arity_error sx 1 (List.length args))
  | "bls-g1-compress" | "bls-g2-compress" ->
      (match args with
      | [ a ] ->
          let t = if n = "bls-g1-compress" then TBls_g1 else TBls_g2 in
          ignore (one t a);
          TBytes
      | _ -> arity_error sx 1 (List.length args))
  | "bls-g1-uncompress" | "bls-g2-uncompress" ->
      (match args with
      | [ a ] ->
          ignore (bytes_like a);
          if n = "bls-g1-uncompress" then TBls_g1 else TBls_g2
      | _ -> arity_error sx 1 (List.length args))
  | "bls-miller-loop" ->
      (match args with
      | [ a; b ] -> ignore (one TBls_g1 a); ignore (one TBls_g2 b); TBls_ml
      | _ -> arity_error sx 2 (List.length args))
  | "bls-mul-ml-result" ->
      (match args with
      | [ a; b ] -> ignore (one TBls_ml a); ignore (one TBls_ml b); TBls_ml
      | _ -> arity_error sx 2 (List.length args))
  | "bls-final-verify" ->
      (match args with
      | [ a; b ] -> ignore (one TBls_ml a); ignore (one TBls_ml b); TBool
      | _ -> arity_error sx 2 (List.length args))
  | "mint-qty" ->
      (match args with
      | [ p; t ] ->
          ignore (one (THash28_nom "policy-id") p);
          ignore (one TAssetName t);
          TInt
      | _ -> arity_error sx 2 (List.length args))
  | "value-qty" ->
      (match args with
      | [ v; p; t ] ->
          ignore (one (TMap (TBytes, TMap (TBytes, TInt))) v);
          ignore (bytes_like p);
          ignore (bytes_like t);
          TInt
      | _ -> arity_error sx 3 (List.length args))
  | "value-lovelace" ->
      (match args with
      | [ v ] -> ignore (one (TMap (TBytes, TMap (TBytes, TInt))) v); TLovelace
      | _ -> arity_error sx 1 (List.length args))
  | "mint-entry-policy" ->
      (match args with
      | [ a ] -> ignore (one (TRecord_ref "mint-entry") a); THash28_nom "policy-id"
      | _ -> arity_error sx 1 (List.length args))
  | "mint-entry-token" ->
      (match args with
      | [ a ] -> ignore (one (TRecord_ref "mint-entry") a); TAssetName
      | _ -> arity_error sx 1 (List.length args))
  | "mint-entry-quantity" ->
      (match args with
      | [ a ] -> ignore (one (TRecord_ref "mint-entry") a); TInt
      | _ -> arity_error sx 1 (List.length args))
  | "tx-out-lovelace" ->
      (match args with [ a ] -> ignore (one TOpaque a); TLovelace | _ -> arity_error sx 1 (List.length args))
  | "tx-out-pays-pkh?" ->
      (match args with
      | [ o; w ] -> ignore (one TOpaque o); ignore (one (THash28_nom "pkh") w); TBool
      | _ -> arity_error sx 2 (List.length args))
  | "tx-out-pays-script?" ->
      (match args with
      | [ o; w ] ->
          ignore (one TOpaque o);
          ignore (one (THash28_nom "script-hash") w);
          TBool
      | _ -> arity_error sx 2 (List.length args))
  | "tx-out-payment-pkh" ->
      (match args with [ a ] -> ignore (one TOpaque a); THash28_nom "pkh" | _ -> arity_error sx 1 (List.length args))
  | "tx-out-script-hash" ->
      (match args with [ a ] -> ignore (one TOpaque a); THash28_nom "script-hash" | _ -> arity_error sx 1 (List.length args))
  | "tx-out-has-inline-datum?" ->
      (match args with [ a ] -> ignore (one TOpaque a); TBool | _ -> arity_error sx 1 (List.length args))
  | "tx-out-inline-datum" ->
      (match args with [ a ] -> ignore (one TOpaque a); TOpaque | _ -> arity_error sx 1 (List.length args))
  | "tx-out-datum-hash" ->
      (match args with [ a ] -> ignore (one TOpaque a); THash32 | _ -> arity_error sx 1 (List.length args))
  | "tx-out-value" ->
      (match args with
      | [ a ] -> ignore (one TOpaque a); TMap (TBytes, TMap (TBytes, TInt))
      | _ -> arity_error sx 1 (List.length args))
  | "length" ->
      (match args with
      | [ a ] ->
          let t = check_expr ctx env ~expected:None ~lambda_ok:false a in
          (match prune t with
          | TList _ -> TInt
          | TVar _ -> TInt
          | _ ->
              refuse "LAMA-E-TYPE" sp "(length xs) requires a list value")
      | _ -> arity_error sx 1 (List.length args))
  | "first" ->
      (match args with
      | [ a ] ->
          let t = check_expr ctx env ~expected:None ~lambda_ok:false a in
          (match prune t with
          | TList e -> e
          | TVar _ -> ty_var ()
          | _ -> refuse "LAMA-E-TYPE" sp "(first xs) requires a list value")
      | _ -> arity_error sx 1 (List.length args))
  | "list-ref" ->
      (match args with
      | [ a; i ] ->
          ignore (one TInt i);
          let t = check_expr ctx env ~expected:None ~lambda_ok:false a in
          (match prune t with
          | TList e -> e
          | TVar _ -> ty_var ()
          | _ -> refuse "LAMA-E-TYPE" sp "(list-ref xs i) requires a list value")
      | _ -> arity_error sx 2 (List.length args))
  | "cons" ->
      (match args with
      | [ hd; tl ] ->
          let tt = check_expr ctx env ~expected:None ~lambda_ok:false hd in
          let lt = check_expr ctx env ~expected:(Some (TList tt)) ~lambda_ok:false tl in
          unify sp lt (TList tt);
          TList tt
      | _ -> arity_error sx 2 (List.length args))
  | "nil?" ->
      (match args with
      | [ a ] ->
          let t = check_expr ctx env ~expected:None ~lambda_ok:false a in
          (match prune t with
          | TList _ -> TBool
          | TVar _ -> TBool
          | _ -> refuse "LAMA-E-TYPE" sp "(nil? xs) requires a list")
      | _ -> arity_error sx 1 (List.length args))
  | "encode-utf8" ->
      (match args with [ a ] -> ignore (bytes_like a); TBytes | _ -> arity_error sx 1 (List.length args))
  | "decode-utf8" ->
      (match args with [ a ] -> ignore (bytes_like a); TBytes | _ -> arity_error sx 1 (List.length args))
  | "serialise-data" ->
      (match args with [ a ] -> ignore (one TOpaque a); TBytes | _ -> arity_error sx 1 (List.length args))
  | "data-kind" ->
      (match args with [ a ] -> ignore (one TOpaque a); TInt | _ -> arity_error sx 1 (List.length args))
  | "unconstr-tag" ->
      (match args with [ a ] -> ignore (one TOpaque a); TInt | _ -> arity_error sx 1 (List.length args))
  | "unconstr-fields" ->
      (match args with [ a ] -> ignore (one TOpaque a); TList TOpaque | _ -> arity_error sx 1 (List.length args))
  | "unidata" ->
      (match args with [ a ] -> ignore (one TOpaque a); TInt | _ -> arity_error sx 1 (List.length args))
  | "unbdata" ->
      (match args with [ a ] -> ignore (one TOpaque a); TBytes | _ -> arity_error sx 1 (List.length args))
  | "idata" ->
      (match args with [ a ] -> ignore (one TInt a); TOpaque | _ -> arity_error sx 1 (List.length args))
  | "bdata" ->
      (match args with [ a ] -> ignore (bytes_like a); TOpaque | _ -> arity_error sx 1 (List.length args))
  | "listdata" ->
      (match args with [ a ] -> ignore (one (TList TOpaque) a); TOpaque | _ -> arity_error sx 1 (List.length args))
  | "mapdata" ->
      (match args with
      | [ a ] -> ignore (one (TList (TTuple [ TOpaque; TOpaque ])) a); TOpaque
      | _ -> arity_error sx 1 (List.length args))
  | _ ->
      let msg, help = suggest ~kind:"builtin" ~name:n Lamada_prelude.builtin_names in
      refuse_ex "LAMA-E-NAME" sp msg ?help

and check_conversion ctx env sx n args =
  let (from_ty, to_ty, guard) = conversion_spec n sx in
  (match args with
  | [ a ] ->
      let t = check_expr ctx env ~expected:None ~lambda_ok:false a in
      (match prune t with
      | _ when ty_equal t from_ty -> ()
      | TVar _ -> unify sx.sx_span t from_ty
      | _ ->
          if is_int_literal_sx a && ty_equal (prune from_ty) TInt then ()
          else
            refuse "LAMA-E-TYPE" sx.sx_span
              (Printf.sprintf "%s expects %s (got %s)" n (string_of_ty from_ty) (string_of_ty t)));
      ignore guard;
      to_ty
  | _ -> arity_error sx 1 (List.length args))

and conversion_spec n sx =
  match n with
  | "lovelace->int" -> (TLovelace, TInt, "none")
  | "int->lovelace" -> (TInt, TLovelace, "lovelace")
  | "bps->int" | "basis-points->int" -> (TBps, TInt, "none")
  | "int->bps" | "int->basis-points" -> (TInt, TBps, "bps")
  | "posix->int" | "posix-time->int" -> (TPosix, TInt, "none")
  | "int->posix" | "int->posix-time" -> (TInt, TPosix, "none")
  | "pkh->bytes" -> (THash28_nom "pkh", TBytes, "none")
  | "bytes->pkh" -> (TBytes, THash28_nom "pkh", "len28")
  | "policy-id->bytes" | "policy->bytes" -> (THash28_nom "policy-id", TBytes, "none")
  | "bytes->policy-id" | "bytes->policy" -> (TBytes, THash28_nom "policy-id", "len28")
  | "script-hash->bytes" -> (THash28_nom "script-hash", TBytes, "none")
  | "bytes->script-hash" -> (TBytes, THash28_nom "script-hash", "len28")
  | "asset-name->bytes" -> (TAssetName, TBytes, "none")
  | "bytes->asset-name" -> (TBytes, TAssetName, "len32le")
  | "hash32->bytes" -> (THash32, TBytes, "none")
  | "bytes->hash32" -> (TBytes, THash32, "len32")
  | _ ->
      let msg, help = suggest ~kind:"conversion" ~name:n Lamada_prelude.conversions in
      refuse_ex "LAMA-E-NAME" sx.sx_span msg ?help

and check_combinator ctx env ~expected sx n args =
  ignore expected;
  let sp = sx.sx_span in
  match n with
  | "foldl" -> (
      match args with
      | [ lam; init; coll ] ->
          let elem = collection_elem_of_coll ctx env coll in
          let acc = ty_var () in
          let ret = check_callbackN ~optional_last:true ctx env sx lam [ elem; acc; TInt ] in
          unify sp ret acc;
          let it = check_expr ctx env ~expected:(Some acc) ~lambda_ok:false init in
          unify sp it acc;
          acc
      | _ -> arity_error sx 3 (List.length args))
  | "fold-mint" -> (
      match args with
      | [ lam; init ] ->
          let acc = ty_var () in
          let ret = check_callback2 ctx env sx lam [ TRecord_ref "mint-entry"; acc ] in
          unify sp ret acc;
          let it = check_expr ctx env ~expected:(Some acc) ~lambda_ok:false init in
          unify sp it acc;
          acc
      | _ -> arity_error sx 2 (List.length args))
  | "fold-outputs" -> (
      match args with
      | [ lam; init ] ->
          let acc = ty_var () in
          let ret = check_callback2 ctx env sx lam [ TOpaque; acc ] in
          unify sp ret acc;
          let it = check_expr ctx env ~expected:(Some acc) ~lambda_ok:false init in
          unify sp it acc;
          acc
      | _ -> arity_error sx 2 (List.length args))
  | "fold-range" -> (
      match args with
      | [ lam; init; lo; hi ] ->
          let acc = ty_var () in
          let ret = check_callback2 ctx env sx lam [ TInt; acc ] in
          unify sp ret acc;
          let it = check_expr ctx env ~expected:(Some acc) ~lambda_ok:false init in
          unify sp it acc;
          let lot = check_expr ctx env ~expected:(Some TInt) ~lambda_ok:false lo in
          unify sp lot TInt;
          let hit = check_expr ctx env ~expected:(Some TInt) ~lambda_ok:false hi in
          unify sp hit TInt;
          acc
      | _ -> arity_error sx 4 (List.length args))
  | "find-unique" -> (
      match args with
      | [ f1; f2 ] ->
          let (pred, coll) =
            match f1.sx_node with
            | SList (h :: _ :: _) when name_of h = Some "lambda" -> (f1, f2)
            | _ -> (f2, f1)
          in
          let elem = collection_elem_of_coll ctx env coll in
          let r = check_callback1 ctx env sx pred [ elem ] in
          unify sp r TBool;
          elem
      | _ -> arity_error sx 2 (List.length args))
  | "any?" | "every?" -> (
      match args with
      | [ pred; coll ] ->
          let elem = collection_elem_of_coll ctx env coll in
          let r = check_callback1 ctx env sx pred [ elem ] in
          unify sp r TBool;
          TBool
      | _ -> arity_error sx 2 (List.length args))
  | "filter" ->
      refuse "LAMA-E-TYPE" sp
        "(filter ...) materialises lists and is not supported in LamAda v1; \
         use foldl / any? / every? / find-unique"
  | _ ->
      let msg, help = suggest ~kind:"combinator" ~name:n Lamada_prelude.combinators in
      refuse_ex "LAMA-E-NAME" sp msg ?help

and collection_elem_of_coll ctx env coll =
  let coll_name =
    match coll.sx_node with
    | SIdent n | SDefRef n -> Some n
    | SList [ x ] -> name_of x
    | _ -> None
  in
  match coll_name with
  | Some "tx/mint" ->
      refuse "LAMA-E-TYPE" coll.sx_span
        "(tx/mint) is a Value map, not a list: use (fold-mint f init) or (mint-qty p t)"
  | Some ("tx/withdrawals" | "tx/votes" | "tx/redeemers" | "tx/datums") ->
      refuse "LAMA-E-TYPE" coll.sx_span
        (Printf.sprintf "%s is a map, not a list: ledger map entries have no \
exposed tuple projections in LamAda; foldl/any?/every?/find-unique over map \
ledger fields is refused" (Option.get coll_name))
  | Some ("tx/outputs" | "tx/inputs" | "tx/ref-inputs" | "tx/certs"
         | "tx/proposals") ->
      ignore (check_expr ctx env ~expected:None ~lambda_ok:false coll);
      TOpaque
  | Some "tx/signatories" ->
      ignore (check_expr ctx env ~expected:None ~lambda_ok:false coll);
      TBytes
  | _ ->
      let t = check_expr ctx env ~expected:None ~lambda_ok:false coll in
      (match prune t with
      | TList e -> e
      | TOpaque -> TOpaque
      | TVar _ -> TOpaque
      | TMap _ ->
          refuse "LAMA-E-TYPE" coll.sx_span
            "fold collection must be a list (got a map); use fold-mint for (tx/mint)"
      | _ ->
          refuse "LAMA-E-TYPE" coll.sx_span
            (Printf.sprintf "fold collection must be a list (got %s)" (string_of_ty t)))

and check_callback1 ctx env sx lam param_tys =
  check_callbackN ~optional_last:false ctx env sx lam param_tys

and check_callback2 ctx env sx lam param_tys =
  check_callbackN ~optional_last:false ctx env sx lam param_tys

and check_callbackN ~optional_last ctx env sx lam_sx param_tys =
  match lam_sx.sx_node with
  | SList (h :: params_sx :: body) when name_of h = Some "lambda" ->
      let info = check_lambda ctx env params_sx body lam_sx.sx_span in
      let np = List.length info.lam_params in
      let nt = List.length param_tys in
      if np <> nt && not (optional_last && np = nt - 1) then
        refuse "LAMA-E-ARITY" lam_sx.sx_span
          (Printf.sprintf "callback expects %d argument(s), got %d" nt np);
      let first_n n xs =
        let rec go i acc = function
          | [] -> List.rev acc
          | x :: tl -> if i <= 0 then List.rev acc else go (i - 1) (x :: acc) tl
        in
        go n [] xs
      in
      List.iter
        (fun ((_n, pt), expected) -> unify sx.sx_span pt expected)
        (List.combine info.lam_params (first_n np param_tys));
      info.lam_ret
  | SIdent _ | SDefRef _ ->
      refuse "LAMA-E-HIGHER-ORDER" lam_sx.sx_span
        "passing a named function as a callback value is not supported; \
         pass an immediate (lambda ...) to the builtin combinator"
  | _ ->
      refuse "LAMA-E-HIGHER-ORDER" lam_sx.sx_span
        "combinator callback must be an immediate (lambda ...)"

(* foldl uses callbackN too; patch foldl branch via wrapper below *)
(* ---------- declarations ---------- *)

let dummy_span () =
  {
    Cabol_backend.Diagnostic.filename = "lamada";
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 0;
  }

let mint_entry_record =
  {
    ri_name = "mint-entry";
    ri_tag = 0;
    ri_fields =
      [
        { fi_name = "policy"; fi_ty = THash28_nom "policy-id"; fi_span = dummy_span () };
        { fi_name = "token"; fi_ty = TAssetName; fi_span = dummy_span () };
        { fi_name = "quantity"; fi_ty = TInt; fi_span = dummy_span () };
      ];
    ri_span = dummy_span ();
  }


let tag_of_int sx =
  match sx.sx_node with
  | SInt n ->
      if Z.compare n Z.zero < 0 || Z.compare n (Z.of_string "1000000") > 0 then
        refuse "LAMA-E-CODEC" sx.sx_span "constructor tag out of range";
      Z.to_int n
  | _ -> refuse "LAMA-E-CODEC" sx.sx_span "constructor tag must be an integer literal"

let field_decl ctx f =
  match list_of f with
  | Some [ nm; t ] -> (
      match name_of nm with
      | Some n ->
          let ty = parse_ty ctx t in
          reject_bls_data f.sx_span ty;
          { fi_name = n; fi_ty = ty; fi_span = f.sx_span }
      | None -> refuse "LAMA-E-CODEC" f.sx_span "field name must be an identifier")
  | _ -> refuse "LAMA-E-CODEC" f.sx_span "field must be (name type)"

let collect_type_names ctx decls =
  List.iter
    (fun d ->
      match list_of d with
      | Some (h :: name :: _) -> (
          match name_of h with
          | Some ("define-record" | "define-variant" | "define-enum") -> (
              match name_of name with
              | Some n ->
                  if List.mem_assoc n ctx.records || List.mem_assoc n ctx.variants then
                    refuse "LAMA-E-DUP" d.sx_span ("duplicate type " ^ n);
                  if Lamada_prelude.scalar_ty n <> None then
                    refuse "LAMA-E-DUP" d.sx_span
                      ("type " ^ n ^ " collides with a prelude type");
                  (match name_of h with
                  | Some "define-record" ->
                      ctx.records <-
                        (n, { ri_name = n; ri_tag = 0; ri_fields = []; ri_span = d.sx_span })
                        :: ctx.records
                  | _ ->
                      ctx.variants <-
                        (n, { vi_name = n; vi_arms = []; vi_span = d.sx_span })
                        :: ctx.variants)
              | None -> refuse "LAMA-E-PARSE" name.sx_span "type name must be an identifier")
          | _ -> ())
      | _ -> ())
    decls;
  ctx.records <-
    List.filter (fun (n, _) -> n <> "mint-entry") ctx.records
    @ [ ("mint-entry", mint_entry_record) ]

let reject_accessor_collision sp gen_name =
  if Lamada_prelude.is_builtin_name gen_name || gen_name = "not" then
    refuse "LAMA-E-NAME" sp
      (Printf.sprintf "generated name %s collides with a LamAda builtin" gen_name)

let rec fill_type_bodies ctx decls =
  List.iter
    (fun d ->
      match list_of d with
      | Some (h :: name :: rest) -> (
          let tname = match name_of name with Some n -> n | None -> "" in
          match name_of h with
          | Some "define-record" -> (
              match rest with
              | tag_sx :: field_sxs ->
                  let tag = tag_of_int tag_sx in
                  let fields = List.map (field_decl ctx) field_sxs in
                  let names = List.map (fun f -> f.fi_name) fields in
                  (match duplicates names with
                  | Some dn ->
                      refuse "LAMA-E-DUP" d.sx_span ("duplicate field " ^ dn)
                  | None -> ());
                  List.iter
                    (fun f ->
                      reject_accessor_collision f.fi_span (tname ^ "-" ^ f.fi_name))
                    fields;
                  reject_accessor_collision d.sx_span ("make-" ^ tname);
                  ctx.records <-
                    (tname,
                     { ri_name = tname; ri_tag = tag; ri_fields = fields; ri_span = d.sx_span })
                    :: List.remove_assoc tname ctx.records
              | _ -> refuse "LAMA-E-PARSE" d.sx_span "(define-record name tag (field type)*) expected")
          | Some "define-variant" ->
              let check_variant_collisions arms =
                List.iter
                  (fun a ->
                    reject_accessor_collision a.ai_span (tname ^ "-" ^ a.ai_name);
                    reject_accessor_collision a.ai_span ("make-" ^ a.ai_name);
                    reject_accessor_collision a.ai_span (a.ai_name ^ "?"))
                  arms
              in
              let arms =
                List.map
                  (fun arm ->
                    match list_of arm with
                    | Some (an :: tag_sx :: field_sxs) -> (
                        let aname =
                          match name_of an with
                          | Some n -> n
                          | None -> refuse "LAMA-E-CODEC" arm.sx_span "arm name must be an identifier"
                        in
                        let tag = tag_of_int tag_sx in
                        let is_type_ctor f =
                          match list_of f with
                          | Some (hh :: _) -> (
                              match name_of hh with
                              | Some ("list" | "option" | "map" | "tuple" | "->") -> true
                              | _ -> false)
                          | _ -> false
                        in
                        let fields =
                          List.mapi
                            (fun i f ->
                              if is_type_ctor f then
                                let ty = parse_ty ctx f in
                                reject_bls_data f.sx_span ty;
                                {
                                  fi_name = "field" ^ string_of_int i;
                                  fi_ty = ty;
                                  fi_span = f.sx_span;
                                }
                              else
                                (match list_of f with
                                | Some _ -> field_decl ctx f
                                | None ->
                                    let ty = parse_ty ctx f in
                                    reject_bls_data f.sx_span ty;
                                    {
                                      fi_name = "field" ^ string_of_int i;
                                      fi_ty = ty;
                                      fi_span = f.sx_span;
                                    }))
                            field_sxs
                        in
                        { ai_name = aname; ai_tag = tag; ai_fields = fields; ai_span = arm.sx_span })
                    | _ ->
                        refuse "LAMA-E-CODEC" arm.sx_span
                          "variant arm must be (arm tag (field type)*)")
                  rest
              in
              check_variant_collisions arms;
              check_dup_tags d arms;
              ctx.variants <-
                (tname, { vi_name = tname; vi_arms = arms; vi_span = d.sx_span })
                :: List.remove_assoc tname ctx.variants
          | Some "define-enum" ->
              let arms =
                List.map
                  (fun arm ->
                    match list_of arm with
                    | Some [ an; tag_sx ] -> (
                        let aname =
                          match name_of an with
                          | Some n -> n
                          | None -> refuse "LAMA-E-CODEC" arm.sx_span "arm name must be an identifier"
                        in
                        {
                          ai_name = aname;
                          ai_tag = tag_of_int tag_sx;
                          ai_fields = [];
                          ai_span = arm.sx_span;
                        })
                    | _ ->
                        refuse "LAMA-E-CODEC" arm.sx_span
                          "enum arm must be (arm tag)")
                  rest
              in
              List.iter
                (fun a ->
                  reject_accessor_collision a.ai_span (tname ^ "-" ^ a.ai_name);
                  reject_accessor_collision a.ai_span ("make-" ^ a.ai_name);
                  reject_accessor_collision a.ai_span (a.ai_name ^ "?"))
                arms;
              check_dup_tags d arms;
              ctx.variants <-
                (tname, { vi_name = tname; vi_arms = arms; vi_span = d.sx_span })
                :: List.remove_assoc tname ctx.variants
          | _ -> ())
      | _ -> ())
    decls;
    (* DFS cycle detection over record/variant references (HIGH-3) and
       schema depth enforcement (CRIT-4). *)
    let refs_of_ty ty =
      let rec go acc = function
        | TList t | TOption t -> go acc t
        | TMap (a, b) -> go (go acc a) b
        | TTuple ts -> List.fold_left go acc ts
        | TRecord_ref n -> n :: acc
        | TVariant_ref n -> n :: acc
        | _ -> acc
      in
      go [] (prune ty)
    in
    let edges name =
      let from_ty = refs_of_ty in
      match List.assoc_opt name ctx.records with
      | Some ri -> List.concat_map (fun f -> from_ty f.fi_ty) ri.ri_fields
      | None -> (
          match List.assoc_opt name ctx.variants with
          | Some vi ->
              List.concat_map
                (fun a -> List.concat_map (fun f -> from_ty f.fi_ty) a.ai_fields)
                vi.vi_arms
          | None -> [])
    in
    let nodes =
      List.map fst ctx.records @ List.map fst ctx.variants
    in
    let color = Hashtbl.create 16 in
    let span_of_type_name n =
      match List.assoc_opt n ctx.records with
      | Some ri -> ri.ri_span
      | None -> (
          match List.assoc_opt n ctx.variants with
          | Some vi -> vi.vi_span
          | None -> dummy_span ())
    in
    let rec dfs n =
      match Hashtbl.find_opt color n with
      | Some `Gray ->
          refuse "LAMA-E-CODEC" (span_of_type_name n)
            ("recursive type definition involving " ^ n)
      | Some `Black -> ()
      | _ ->
          Hashtbl.replace color n `Gray;
          List.iter dfs (edges n);
          Hashtbl.replace color n `Black
    in
    List.iter dfs nodes;
    List.iter (fun (_, ri) ->
      List.iter (fun f -> reject_deep_schema ctx f.fi_span f.fi_ty) ri.ri_fields) ctx.records;
    List.iter (fun (_, vi) ->
      List.iter (fun a -> List.iter (fun f -> reject_deep_schema ctx f.fi_span f.fi_ty) a.ai_fields) vi.vi_arms) ctx.variants

and duplicates lst =
  let rec go seen = function
    | [] -> None
    | x :: tl -> if List.mem x seen then Some x else go (x :: seen) tl
  in
  go [] lst

and check_dup_tags d arms =
  let tags = List.map (fun a -> a.ai_tag) arms in
  (match duplicates (List.map string_of_int tags) with
  | Some t -> refuse "LAMA-E-CODEC" d.sx_span ("duplicate constructor tag " ^ t)
  | None -> ());
  let names = List.map (fun a -> a.ai_name) arms in
  (match duplicates names with
  | Some n -> refuse "LAMA-E-DUP" d.sx_span ("duplicate variant arm " ^ n)
  | None -> ())

let collect_params ctx decls =
  List.iter
    (fun d ->
      match list_of d with
      | Some (h :: name :: rest) when name_of h = Some "define-param" -> (
          let pname =
            match name_of name with
            | Some n -> n
            | None -> refuse "LAMA-E-SUBPARAM" name.sx_span "param name must be an identifier"
          in
          if List.exists (fun (n, _, _) -> n = pname) ctx.params then
            refuse "LAMA-E-DUP" d.sx_span ("duplicate param " ^ pname);
          match rest with
          | [ ty_sx ] ->
              let t = parse_ty ctx ty_sx in
              reject_bls_data d.sx_span t;
              reject_deep_schema ctx d.sx_span t;
              ctx.params <- ctx.params @ [ (pname, t, d.sx_span) ]
          | _ ->
              refuse "LAMA-E-SUBPARAM" d.sx_span
                "(define-param name type) takes no value (SUB-PARAM-1 sidecar supplies it)")
      | _ -> ())
    decls

let collect_fns ctx decls =
  let infos =
    List.filter_map
      (fun d ->
        match list_of d with
        | Some (h :: name :: rest) when name_of h = Some "define" -> (
            match name.sx_node with
            | SList (hn :: params_sx) -> (
                let fname =
                  match name_of hn with
                  | Some n -> n
                  | None -> refuse "LAMA-E-PARSE" name.sx_span "function name must be an identifier"
                in
                let params =
                  List.map
                    (fun p ->
                      let (pn, pty) = parse_binder ctx p in
                      (pn, (match pty with Some t -> t | None -> ty_var ())))
                    params_sx
                in
                Some
                  {
                    fn_name = fname;
                    fn_params = params;
                    fn_ret = ty_var ();
                    fn_body = rest;
                    fn_span = d.sx_span;
                    fn_value_lambda = None;
                  })
            | _ -> (
                let fname =
                  match name_of name with
                  | Some n -> n
                  | None -> refuse "LAMA-E-PARSE" name.sx_span "define name must be an identifier"
                in
                match rest with
                | [ rhs ] -> (
                    match rhs.sx_node with
                    | SList (hh :: params_sx :: body) when name_of hh = Some "lambda" ->
                        let params =
                          List.map
                            (fun p ->
                              let (pn, pty) = parse_binder ctx p in
                              (pn, (match pty with Some t -> t | None -> ty_var ())))
                            (match list_of params_sx with Some ps -> ps | None -> [])
                        in
                        Some
                          {
                            fn_name = fname;
                            fn_params = params;
                            fn_ret = ty_var ();
                            fn_body = body;
                            fn_span = d.sx_span;
                            fn_value_lambda = Some rhs;
                          }
                    | _ ->
                        Some
                          {
                            fn_name = fname;
                            fn_params = [];
                            fn_ret = ty_var ();
                            fn_body = rest;
                            fn_span = d.sx_span;
                            fn_value_lambda = Some rhs;
                          })
                | _ ->
                    refuse "LAMA-E-PARSE" d.sx_span
                      "(define name expr) or (define (name params) body+) expected"))
        | _ -> None)
      decls
  in
  let names = List.map (fun f -> f.fn_name) infos in
  (match duplicates names with
  | Some n ->
      let dup_span =
        match List.filter (fun f -> f.fn_name = n) infos with
        | _ :: (f :: _) -> f.fn_span
        | [ f ] -> f.fn_span
        | [] -> dummy_span () in
      let first_span =
        match List.find_opt (fun f -> f.fn_name = n) infos with
        | Some f -> f.fn_span
        | None -> dup_span in
      refuse_ex "LAMA-E-DUP" dup_span ("duplicate define " ^ n)
        ~related:[ { Cabol_backend.Diagnostic.loc = first_span;
                     message = "first defined here" } ]
  | None -> ());
  ctx.fns <- infos;
  (* cycle check over top-level call graph (approximate scan) *)
  let fn_names = names in
  List.iter
    (fun f ->
      let rec scan sx =
        match sx.sx_node with
        | SIdent n when List.mem n fn_names -> [ n ]
        | SDefRef n when List.mem n fn_names -> [ n ]
        | SList xs -> List.concat_map scan xs
        | _ -> []
      in
      let callees = List.concat_map scan f.fn_body in
      let visited = ref [] in
      let rec dfs node path =
        if List.mem node path then
          refuse "LAMA-E-RECURSION" f.fn_span
            (Printf.sprintf "cyclic top-level call graph: %s"
               (String.concat " -> " (List.rev (node :: path))));
        if List.mem node !visited then ()
        else begin
          visited := node :: !visited;
          let nf =
            match List.find_opt (fun x -> x.fn_name = node) infos with
            | Some x -> x
            | None -> refuse "LAMA-E-RECURSION" f.fn_span "missing fn in cycle scan"
          in
          List.iter (fun c -> dfs c (node :: path)) (List.concat_map scan nf.fn_body)
        end
      in
      List.iter (fun c -> dfs c [ f.fn_name ]) callees)
    infos

let is_value_lambda rhs =
  match rhs.sx_node with
  | SList (hh :: _ :: _) when name_of hh = Some "lambda" -> false
  | _ -> true

let top_env_of ctx =
  let param_bindings =
    List.map (fun (n, t, _) -> (n, BParam t)) ctx.params
  in
  let fn_bindings =
    List.map
      (fun f ->
        let binding =
          match f.fn_value_lambda with
          | Some rhs when is_value_lambda rhs && f.fn_params = [] -> BVar f.fn_ret
          | _ -> BFn (f.fn_params, f.fn_ret)
        in
        (f.fn_name, binding))
      ctx.fns
  in
  param_bindings @ fn_bindings

let check_fns ctx =
  List.iter
    (fun f ->
      (match f.fn_value_lambda with
      | Some rhs -> (
          match rhs.sx_node with
          | SList (hh :: _params_sx :: body) when name_of hh = Some "lambda" ->
              let env =
                List.fold_left
                  (fun e (pn, pt) -> (pn, BVar pt) :: e)
                  ctx.top_env f.fn_params
              in
              let t = check_body ctx env ~expected:(Some f.fn_ret) rhs body in
              unify f.fn_span t f.fn_ret
          | _ ->
              let t =
                check_expr ctx ctx.top_env ~expected:(Some f.fn_ret)
                  ~lambda_ok:true rhs
              in
              unify f.fn_span t f.fn_ret)
      | None ->
          let env =
            List.fold_left
              (fun e (pn, pt) -> (pn, BVar pt) :: e)
              ctx.top_env f.fn_params
          in
          let t = check_body ctx env ~expected:(Some f.fn_ret) (sx_dummy f.fn_span) f.fn_body in
          unify f.fn_span t f.fn_ret);
      List.iter
        (fun (pn, pt) ->
          match prune pt with
          | TVar _ ->
              refuse "LAMA-E-TYPE" f.fn_span
                (Printf.sprintf
                   "parameter %s of %s has an ambiguous type; annotate the binder" pn f.fn_name)
          | _ -> ())
        f.fn_params)
    ctx.fns

let parse_validator ctx prog_name decls validator_decls =
  match validator_decls with
  | [] ->
      let sp = match decls with d :: _ -> d.sx_span | [] -> dummy_span () in
      refuse_ex "LAMA-E-ENTRY" sp
        "no (define-validator ...) found: exactly one validator per file in LamAda v1"
  | _ :: _ :: _ ->
      refuse "LAMA-E-ENTRY" (List.hd (List.tl validator_decls)).sx_span
        "multiple define-validator forms refused in LamAda v1 (one purpose per file)"
  | [ d ] -> (
      match list_of d with
      | Some (h :: rest) when name_of h = Some "define-validator" -> (
          let (vname, purpose_sx, binders_sx, body) =
            let first_is_purpose =
              match rest with
              | f :: _ -> (
                  match name_of f with
                  | Some s -> purpose_of_name (String.lowercase_ascii s) <> None
                  | None -> false)
              | [] -> false
            in
            if first_is_purpose then
              (match rest with
              | p :: binders :: _body ->
                  (prog_name, p, binders, _body)
              | _ -> refuse "LAMA-E-ENTRY" d.sx_span "malformed define-validator")
            else
              (match rest with
              | name_sx :: p :: binders :: _body ->
                  let n =
                    match name_of name_sx with Some n -> n | None -> prog_name
                  in
                  (n, p, binders, _body)
              | _ -> refuse "LAMA-E-ENTRY" d.sx_span "malformed define-validator")
          in
          let purpose_name_s =
            match purpose_of_name (match name_of purpose_sx with Some s -> String.lowercase_ascii s | None -> "") with
            | Some _p -> String.lowercase_ascii (Option.get (name_of purpose_sx))
            | None ->
                refuse "LAMA-E-ENTRY" purpose_sx.sx_span
                  "validator purpose must be one of spending/minting/certifying/rewarding/voting/proposing"
          in
          let purpose = Option.get (purpose_of_name purpose_name_s) in
          let (binders_sx2, body2) =
            match list_of binders_sx with
            | Some (hh :: params_sx :: lam_body) when name_of hh = Some "lambda" ->
                (params_sx, lam_body)
            | _ -> (binders_sx, body)
          in
          let binder_sxs =
            match list_of binders_sx2 with
            | Some bs -> bs
            | None -> refuse "LAMA-E-ENTRY" binders_sx2.sx_span "validator binders must be a list"
          in
          let expected_n =
            match purpose with
            | SC.Spending -> [ 2; 3 ]
            | _ -> [ 1; 2 ]
          in
          if not (List.mem (List.length binder_sxs) expected_n) then
            refuse "LAMA-E-ENTRY" d.sx_span
              (Printf.sprintf "%s validator expects %s binder(s), got %d"
                 purpose_name_s
                 (String.concat "/" (List.map string_of_int expected_n))
                 (List.length binder_sxs));
          ctx.purpose <- Some purpose;
          let spending = purpose = SC.Spending in
          let datum_binder_sx = if spending then Some (List.nth binder_sxs 0) else None in
          let redeemer_binder_sx =
            List.nth binder_sxs (if spending then 1 else 0)
          in
          let (datum_name, datum_ty) =
            match datum_binder_sx with
            | None -> (None, TOpaque)
            | Some b ->
                let (n, tyn) = parse_binder ctx b in
                (Some n, (match tyn with Some t -> reject_bls_data b.sx_span t; reject_deep_schema ctx b.sx_span t; t | None -> TOpaque))
          in
          let (redeemer_name, redeemer_ty) =
            let (n, tyn) = parse_binder ctx redeemer_binder_sx in
            (n, (match tyn with Some t -> reject_bls_data redeemer_binder_sx.sx_span t; reject_deep_schema ctx redeemer_binder_sx.sx_span t; t | None -> TOpaque))
          in
          let env =
            (match datum_name with
            | Some dn -> (dn, BVar datum_ty) :: ctx.top_env
            | None -> ctx.top_env)
            @ []
          in
          let env = (redeemer_name, BVar redeemer_ty) :: env in
          (match binder_sxs with
          | _ :: _ :: ctx_binder :: _ ->
              let (cn, _) = parse_binder ctx ctx_binder in
              ignore cn
          | _ -> ());
          let t =
            check_body ctx env ~expected:(Some TBool) d body2
          in
          unify d.sx_span t TBool;
          {
            v_name = vname;
            v_purpose = purpose;
            v_purpose_name = purpose_name_s;
            v_datum_binder = datum_name;
            v_datum_ty = datum_ty;
            v_redeemer_binder = redeemer_name;
            v_redeemer_ty = redeemer_ty;
            v_body = body2;
            v_span = d.sx_span;
          })
      | _ -> refuse "LAMA-E-ENTRY" d.sx_span "malformed define-validator")

let wire_ty_of_checked ck ty =
  let rec go = function
    | TInt -> IR.TInt
    | TBool -> IR.TBool
    | TBytes -> IR.TBytes
    | THash28_nom _ -> IR.THash28
    | THash32 -> IR.THash32
    | TAssetName -> IR.TAssetName
    | TPosix -> IR.TInt
    | TUnit -> IR.TUnit
    | TOpaque -> IR.TOpaqueData
    | TLovelace | TBps -> IR.TInt
    | TList e -> IR.TList (go e)
    | TOption e -> IR.TOption { some_tag = 0; none_tag = 1; elem = go e }
    | TMap (k, v) -> IR.TMap { key = go k; value = go v }
    | TTuple ts -> IR.TTuple (List.map go ts)
    | TRecord_ref n -> (
        match List.assoc_opt n ck.ck_records with
        | Some ri ->
            IR.TRecord
              {
                name = ri.ri_name;
                constr_tag = ri.ri_tag;
                arity = IR.Exact_arity;
                fields = List.map (fun f -> (f.fi_name, go f.fi_ty)) ri.ri_fields;
              }
        | None -> IR.TOpaqueData)
    | TVariant_ref n -> (
        match List.assoc_opt n ck.ck_variants with
        | Some vi ->
            IR.TVariant
              {
                name = vi.vi_name;
                arms =
                  List.map
                    (fun a ->
                      {
                        IR.arm_tag = a.ai_tag;
                        arm_name = a.ai_name;
                        arm_fields =
                          List.map (fun f -> (f.fi_name, go f.fi_ty)) a.ai_fields;
                      })
                    vi.vi_arms;
              }
        | None -> IR.TOpaqueData)
    | TBls_g1 -> IR.TBlsG1
    | TBls_g2 -> IR.TBlsG2
    | TBls_ml -> IR.TBlsMlResult
    | TVar _ ->
        let sp =
          match ck.ck_decls with d :: _ -> d.sx_span | [] -> dummy_span () in
        refuse_ex "LAMA-E-TYPE" sp
          "unresolved type variable: annotate the value with an explicit type"
  in
  go (prune ty)

let wire_ty ck ty = wire_ty_of_checked ck ty

let record_of ck name = List.assoc_opt name ck.ck_records
let variant_of ck name = List.assoc_opt name ck.ck_variants

let known_top_form = function
  | "define-record" | "define-variant" | "define-enum" | "define-param"
  | "define" | "define-validator" | "define-invariant" | "define-syntax"
  | "define-syntax-rule" ->
      true
  | _ -> false

let check_program prog_name decls prog_span =
  let ctx =
    {
      records = [];
      variants = [];
      params = [];
      fns = [];
      validator = None;
      invariants = [];
      tys = Hashtbl.create 64;
      loops = Hashtbl.create 8;
      purpose = None;
      top_env = [];
    }
  in
  List.iter
    (fun d ->
      match list_of d with
      | Some (h :: _) -> (
          match name_of h with
          | Some n when known_top_form n -> ()
          | Some n ->
              refuse "LAMA-E-PARSE" d.sx_span ("unknown top-level form " ^ n)
          | None ->
              refuse "LAMA-E-PARSE" d.sx_span "malformed top-level form")
      | _ -> refuse "LAMA-E-PARSE" d.sx_span "malformed top-level form")
    decls;
  collect_type_names ctx decls;
  fill_type_bodies ctx decls;
  collect_params ctx decls;
  collect_fns ctx decls;
  ctx.top_env <- top_env_of ctx;
  (* invariants collected early (stored for Blaster Wave 3) *)
  List.iter
    (fun d ->
      match list_of d with
      | Some (h :: name :: rest) when name_of h = Some "define-invariant" -> (
          match name_of name with
          | Some n ->
              ctx.invariants <-
                ctx.invariants
                @ [ (n, (match rest with [] -> d | r :: _ -> r), d.sx_span) ]
          | None -> ())
      | _ -> ())
    decls;
  (* validator drives purpose before fn checking *)
  let validator_decls =
    List.filter
      (fun d ->
        match list_of d with
        | Some (h :: _) -> name_of h = Some "define-validator"
        | _ -> false)
      decls
  in
  (match validator_decls with
  | [ d ] -> (
      match list_of d with
      | Some (_ :: rest) ->
          let p_sx =
            match rest with
            | f :: (p :: _ as _tl) ->
                (match name_of f with
                | Some s when purpose_of_name (String.lowercase_ascii s) <> None ->
                    f
                | _ -> p)
            | [ p ] -> p
            | _ -> d
          in
          (match purpose_of_name
                   (match name_of p_sx with
                   | Some s -> String.lowercase_ascii s
                   | None -> "") with
          | Some p -> ctx.purpose <- Some p
          | None -> ())
      | _ -> ())
  | _ -> ());
  check_fns ctx;
  (* define-invariant bodies must typecheck as Bool (LOW-1) *)
  List.iter
    (fun (n, expr, sp) ->
      if expr.sx_id <> 0 then begin
        let (_nm, ety) =
          match list_of expr with
          | Some (h :: name_sx :: rest) when name_of h = Some "define-invariant" ->
              (ignore name_sx; ignore rest; (n, TBool))
          | _ -> (n, TBool)
        in
        ignore ety;
        (match list_of expr with
        | Some (h :: _name :: rest) when name_of h = Some "define-invariant" ->
            (match rest with
            | [ e ] ->
                let t = check_expr ctx ctx.top_env ~expected:(Some TBool) ~lambda_ok:false e in
                unify sp t TBool
            | [] -> refuse "LAMA-E-PARSE" sp "define-invariant needs a body expression"
            | _ ->
                let t = check_body ctx ctx.top_env ~expected:(Some TBool) expr rest in
                unify sp t TBool)
        | _ ->
            let t = check_expr ctx ctx.top_env ~expected:(Some TBool) ~lambda_ok:false expr in
            unify sp t TBool)
      end)
    ctx.invariants;
  let validator = parse_validator ctx prog_name decls validator_decls in
  ctx.validator <- Some validator;
  (* reject unresolved type variables in declared positions *)
  List.iter (fun (_, t, sp) -> match prune t with TVar _ -> refuse "LAMA-E-TYPE" sp "unresolved (ambiguous) param type" | _ -> ()) ctx.params;
  List.iter (fun f ->
    (match prune f.fn_ret with TVar _ -> refuse "LAMA-E-TYPE" f.fn_span ("unresolved return type of " ^ f.fn_name) | _ -> ());
    List.iter (fun (pn, pt) -> match prune pt with TVar _ -> refuse "LAMA-E-TYPE" f.fn_span ("unresolved type of param " ^ pn ^ " of " ^ f.fn_name) | _ -> ()) f.fn_params) ctx.fns;
  (match prune validator.v_datum_ty with TVar _ -> refuse "LAMA-E-TYPE" validator.v_span "unresolved datum type" | _ -> ());
  (match prune validator.v_redeemer_ty with TVar _ -> refuse "LAMA-E-TYPE" validator.v_span "unresolved redeemer type" | _ -> ());
  {
    ck_name = prog_name;
    ck_span = prog_span;
    ck_records = ctx.records;
    ck_variants = ctx.variants;
    ck_params = ctx.params;
    ck_fns = ctx.fns;
    ck_validator = validator;
    ck_invariants = ctx.invariants;
    ck_tys = ctx.tys;
    ck_loops = ctx.loops;
    ck_decls = decls;
  }
