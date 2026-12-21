(** AdaTalk checker: nominal class/protocol typing over the prelude,
    closed-literal [datumSpec]/[redeemerSpec]/[paramsSpec] extraction
    ([TALK-E-SPEC01]), schema expansion caps ([TALK-E-CODEC]), block
    discipline ([TALK-E-BLK01..04]), purpose gating ([TALK-E-PURP01]),
    reserved-prefix hygiene ([TALK-E-RESERVED]), and monomorphization
    call-graph acyclicity ([TALK-E-MON01]). Inference raises
    [Refuse (code, span, msg)]; [check_program] collects diagnostics. *)
open Adatalk_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let refuse code sp msg = raise (Refuse (code, sp, msg))

(* ---------------- checker types ---------------- *)

type ty =
  | TyPrim of string
  | TyList of ty
  | TyOption of ty
  | TyMap of ty * ty
  | TyTuple of ty list
  | TyRecord of {
      tr_name : string;
      tr_tag : int;
      tr_fields : (string * ty) list;
    }
  | TyVariant of {
      tv_name : string;
      tv_arms : (string * int * (string * ty) list) list;
    }
  | TyBlock of ty list * ty
  | TyClass of string
  | TyAny

let prim n = TyPrim n
let bool_ty = prim "Boolean"
let int_ty = prim "Integer"
let opaque_ty = prim "OpaqueData"

let lovelace_max = Z.of_string "45000000000000000"
let bps_max = Z.of_string "10000"

let mint_entry_ty =
  TyRecord
    { tr_name = "MintEntry"; tr_tag = 0;
      tr_fields =
        [ ("policy", prim "PolicyId"); ("token", prim "AssetName");
          ("qty", int_ty) ] }

let is_int_like_ty = function
  | TyPrim ("Integer" | "Lovelace" | "Bps" | "PosixTime") -> true
  | TyAny -> true
  | _ -> false

let is_bytes_like_ty = function
  | TyPrim ("Bytes" | "String" | "Pkh" | "ScriptHash" | "PolicyId"
            | "Hash32" | "AssetName" | "Symbol") -> true
  | TyAny -> true
  | _ -> false

let is_bool_ty = function TyPrim "Boolean" | TyAny -> true | _ -> false

let compat a b =
  if a = TyAny || b = TyAny then true
  else if a = b then true
  else if is_int_like_ty a && is_int_like_ty b then true
  else if is_bytes_like_ty a && is_bytes_like_ty b then true
  else (match a, b with TyClass _, TyClass _ -> false | _ -> false)

let join_ty a b =
  if a = TyAny then b
  else if b = TyAny then a
  else if a = b then a
  else if is_int_like_ty a && is_int_like_ty b then int_ty
  else if is_bytes_like_ty a && is_bytes_like_ty b then prim "Bytes"
  else TyAny

let rec wire_ty = function
  | TyPrim "Pkh" | TyPrim "ScriptHash" | TyPrim "PolicyId" -> IR.THash28
  | TyPrim "Hash32" -> IR.THash32
  | TyPrim "AssetName" -> IR.TAssetName
  | TyPrim "Bytes" | TyPrim "String" | TyPrim "Symbol" -> IR.TBytes
  | TyPrim "Integer" | TyPrim "Lovelace" | TyPrim "Bps" -> IR.TInt
  | TyPrim "PosixTime" -> IR.TPosixTime
  | TyPrim "Boolean" -> IR.TBool
  | TyPrim "Tx" | TyPrim "TxOut" | TyPrim "TxIn" | TyPrim "ValidityRange"
  | TyPrim "OpaqueData" | TyPrim "Value" | TyPrim "TxMint" -> IR.TOpaqueData
  | TyPrim _ -> IR.TOpaqueData
  | TyList e -> IR.TList (wire_ty e)
  | TyOption e -> IR.TOption { some_tag = 0; none_tag = 1; elem = wire_ty e }
  | TyMap (k, v) -> IR.TMap { key = wire_ty k; value = wire_ty v }
  | TyTuple ts -> IR.TTuple (List.map wire_ty ts)
  | TyRecord { tr_name; tr_tag; tr_fields } ->
      IR.TRecord
        { name = tr_name; constr_tag = tr_tag; arity = IR.Exact_arity;
          fields = List.map (fun (n, t) -> (n, wire_ty t)) tr_fields }
  | TyVariant { tv_name; tv_arms } ->
      IR.TVariant
        { name = tv_name;
          arms =
            List.map
              (fun (n, tag, fs) ->
                { IR.arm_tag = tag; IR.arm_name = n;
                  IR.arm_fields = List.map (fun (fn, t) -> (fn, wire_ty t)) fs })
              tv_arms }
  | TyBlock _ | TyClass _ | TyAny -> IR.TInt

(* ---------------- purposes ---------------- *)

let entry_purpose_of_selector = function
  | "validate:redeeming:" -> Some Cabol_kernel.Script_context.Spending
  | "policy:" -> Some Cabol_kernel.Script_context.Minting
  | "reward:" -> Some Cabol_kernel.Script_context.Rewarding
  | "certify:" -> Some Cabol_kernel.Script_context.Certifying
  | "vote:" -> Some Cabol_kernel.Script_context.Voting
  | "propose:" -> Some Cabol_kernel.Script_context.Proposing
  | _ -> None

let purpose_name = function
  | Cabol_kernel.Script_context.Spending -> "Spending"
  | Cabol_kernel.Script_context.Minting -> "Minting"
  | Cabol_kernel.Script_context.Rewarding -> "Rewarding"
  | Cabol_kernel.Script_context.Certifying -> "Certifying"
  | Cabol_kernel.Script_context.Voting -> "Voting"
  | Cabol_kernel.Script_context.Proposing -> "Proposing"

(* ---------------- spec (schema) extraction ---------------- *)

type spec_ty =
  | SPrim of string
  | SList of spec_ty
  | SOption of spec_ty
  | SMap of spec_ty * spec_ty
  | SRecord of {
      sr_name : string;
      sr_tag : int;
      sr_fields : (string * spec_ty) list;
    }
  | SVariant of {
      sv_name : string;
      sv_arms : (string * int * (string * spec_ty) list) list;
    }
  | SOpaque of string
  | SRef of string

let known_prims =
  [ "Pkh"; "ScriptHash"; "PolicyId"; "Hash32"; "AssetName"; "Bytes";
    "ByteString"; "String"; "Int"; "Integer"; "PosixTime"; "Bool";
    "Boolean"; "Lovelace"; "Bps"; "OpaqueData"; "Symbol"; "TxOut";
    "ValidityRange"; "Value" ]

let canon_prim = function
  | "ByteString" -> "Bytes"
  | "Int" -> "Integer"
  | "Bool" -> "Boolean"
  | n -> n

let sym_arg code = function
  | { e_node = ESym s; _ } -> s
  | e -> refuse code e.e_span "expected a #Symbol literal in spec"

let int_arg code = function
  | { e_node = EInt n; e_span = sp } ->
      if Z.compare n Z.zero < 0
         || Z.compare n (Z.of_string "1073741823") > 0
      then refuse code sp "spec tag out of range (0..2^30-1)";
      Z.to_int n
  | e -> refuse code e.e_span "expected an integer literal in spec"

let spec01 sp msg = refuse "TALK-E-SPEC01" sp msg

(* Evaluate a closed literal spec expression. Anything computed,
   sent to a variable, or otherwise non-literal is [TALK-E-SPEC01]. *)
let rec eval_spec_ty code e =
  match e.e_node with
  | ESym s -> if List.mem s known_prims then SPrim (canon_prim s) else SRef s
  | EVar n ->
      if n <> "" && n.[0] >= 'A' && n.[0] <= 'Z' then SRef n
      else spec01 e.e_span "non-literal spec expression (computed value)"
  | ESend { recv = { e_node = EVar "ListSpec"; _ }; sel = "of:";
            args = [ a ] } ->
      SList (eval_spec_ty code a)
  | ESend { recv = { e_node = EVar "OptionSpec"; _ }; sel = "of:";
            args = [ a ] } ->
      SOption (eval_spec_ty code a)
  | ESend { recv = { e_node = EVar "MapSpec"; _ }; sel = "key:value:";
            args = [ k; v ] } ->
      SMap (eval_spec_ty code k, eval_spec_ty code v)
  | ECascade _ -> eval_builder code e
  | ESend _ ->
      (match root_builder e with
      | Some sty -> sty
      | None -> eval_builder code e)
  | _ -> spec01 e.e_span "non-literal spec expression"

and root_builder e =
  match e.e_node with
  | ESend { recv = { e_node = EVar "OpaqueSpec"; _ }; sel = "named:";
            args = [ n ] } ->
      Some (SOpaque (sym_arg "TALK-E-SPEC01" n))
  | _ -> None

and split_keyword_msgs sel args sp =
  let parts = String.split_on_char ':' sel |> List.filter (fun x -> x <> "") in
  let rec go ps xs =
    match ps, xs with
    | [], [] -> []
    | [ p ], [ x ] -> [ (p ^ ":", [ x ], sp) ]
    | p :: ps', x :: xs' -> (p ^ ":", [ x ], sp) :: go ps' xs'
    | _ -> spec01 sp "builder keyword/argument mismatch"
  in
  go parts args

and eval_builder code e =
  let sp = e.e_span in
  let dispatch builder msgs =
    match builder with
    | "RecordSpec" -> eval_record code sp msgs
    | "VariantSpec" -> eval_variant code sp msgs
    | "OpaqueSpec" -> eval_opaque code sp msgs
    | _ -> spec01 sp ("unknown spec builder " ^ builder)
  in
  match e.e_node with
  | ECascade { recv; first_sel; first_args; rest } ->
      (match recv.e_node with
      | EVar b ->
          let msgs =
            (if first_sel = "" then [] else split_keyword_msgs first_sel first_args sp)
            @ rest
          in
          dispatch b msgs
      | ESend { recv = { e_node = EVar b; _ }; sel = s0; args = a0 } ->
          (* parenthesised head send: (RecordSpec named: #X tag: 0) field:... *)
          let msgs =
            split_keyword_msgs s0 a0 sp
            @ (if first_sel = "" then [] else split_keyword_msgs first_sel first_args sp)
            @ rest
          in
          dispatch b msgs
      | _ -> spec01 sp "spec builder expected")
  | ESend { recv = { e_node = EVar b; _ }; sel; args } ->
      dispatch b (split_keyword_msgs sel args sp)
  | _ -> spec01 sp "spec expression must be a builder cascade"

and pair_msgs msgs =
  let rec go = function
    | ("field:", [ f ], sp1) :: ("type:", [ t ], _) :: rest ->
        ("field:type:", [ f; t ], sp1) :: go rest
    | ("param:", [ f ], sp1) :: ("type:", [ t ], _) :: rest ->
        ("param:type:", [ f; t ], sp1) :: go rest
    | ("arm:", [ a ], sp1) :: ("tag:", [ t ], _) :: rest ->
        ("arm:tag:", [ a; t ], sp1) :: go rest
    | m :: rest -> m :: go rest
    | [] -> []
  in
  go msgs

and eval_record code sp msgs =
  let (name, tag, rest0) =
    match msgs with
    | ("named:", [ n ], _) :: ("tag:", [ t ], _) :: rest ->
        (sym_arg code n, int_arg code t, rest)
    | ("named:tag:", [ n; t ], _) :: rest ->
        (sym_arg code n, int_arg code t, rest)
    | _ -> spec01 sp "RecordSpec needs named: #Name tag: INT first"
  in
  let fields =
    List.filter_map
      (fun (sel, args, msp) ->
        match sel, args with
        | "field:type:", [ f; t ] ->
            Some (sym_arg code f, eval_spec_ty code t)
        | "yourself", [] -> None
        | _ -> spec01 msp "RecordSpec accepts only field:type: and yourself")
      (pair_msgs rest0)
  in
  SRecord { sr_name = name; sr_tag = tag; sr_fields = fields }

and eval_variant code sp msgs =
  let name =
    match msgs with
    | ("named:", [ n ], _) :: _ -> sym_arg code n
    | ("named:tag:", [ n; _ ], _) :: _ -> sym_arg code n
    | _ -> spec01 sp "VariantSpec needs named: #Name first"
  in
  let msgs = pair_msgs msgs in
  let arms = ref [] in
  let cur : (string * int * (string * spec_ty) list ref) option ref = ref None in
  let push () =
    match !cur with
    | None -> ()
    | Some (an, tag, fs) -> arms := !arms @ [ (an, tag, !fs) ]
  in
  List.iter
    (fun (sel, args, msp) ->
      match sel, args with
      | "named:", _ -> ()
      | "named:tag:", _ -> ()
      | "tag:", _ -> ()
      | "arm:tag:field:type:", [ a; t; f; ft ] ->
          push ();
          cur :=
            Some
              ( sym_arg code a, int_arg code t,
                ref [ (sym_arg code f, eval_spec_ty code ft) ] )
      | "arm:tag:", [ a; t ] ->
          push ();
          cur := Some (sym_arg code a, int_arg code t, ref [])
      | "arm:", [ a ] ->
          push ();
          let tag = List.length !arms in
          cur := Some (sym_arg code a, tag, ref [])
      | "field:type:", [ f; t ] ->
          (match !cur with
          | None -> spec01 msp "field:type: before any arm: in VariantSpec"
          | Some (_, _, fs) ->
              fs := !fs @ [ (sym_arg code f, eval_spec_ty code t) ])
      | "yourself", [] -> ()
      | _ -> spec01 msp "VariantSpec accepts arm:tag:, field:type:, yourself")
    msgs;
  push ();
  if !arms = [] then spec01 sp "VariantSpec needs at least one arm:";
  SVariant { sv_name = name; sv_arms = !arms }

and eval_opaque code sp msgs =
  let name =
    match msgs with
    | ("named:", [ n ], _) :: _ -> sym_arg code n
    | _ -> spec01 sp "OpaqueSpec needs named: #Name"
  in
  List.iter
    (fun (sel, _, msp) ->
      if sel <> "named:" && sel <> "yourself" then
        spec01 msp "OpaqueSpec accepts only named: and yourself")
    msgs;
  SOpaque name

let eval_params_spec code e =
  let sp = e.e_span in
  let msgs =
    match e.e_node with
    | ECascade { recv = { e_node = EVar "ParamSpec"; _ }; first_sel;
                 first_args; rest } ->
        (if first_sel = "" then [] else split_keyword_msgs first_sel first_args sp)
        @ rest
    | ECascade { recv = { e_node = ESend { recv = { e_node = EVar "ParamSpec"; _ }; sel = s0; args = a0 }; _ };
                 first_sel; first_args; rest } ->
        split_keyword_msgs s0 a0 sp
        @ (if first_sel = "" then [] else split_keyword_msgs first_sel first_args sp)
        @ rest
    | _ -> spec01 sp "paramsSpec must return a ParamSpec builder cascade"
  in
  let msgs = pair_msgs msgs in
  List.filter_map
    (fun (sel, args, msp) ->
      match sel, args with
      | "named:", _ -> None
      | "named:tag:", _ -> None
      | "tag:", _ -> None
      | "param:type:", [ n; t ] ->
          Some (sym_arg code n, eval_spec_ty code t, msp)
      | "yourself", [] -> None
      | _ -> spec01 msp "ParamSpec accepts only param:type: and yourself")
    msgs

let spec_root_expr m =
  match m.m_body with
  | [ { e_node = EReturn e; _ } ] -> Some e
  | [ e ] -> Some e
  | _ -> None

let is_spec_method m =
  let s = m.m_selector in
  let n = String.length s in
  n > 4 && String.sub s (n - 4) 4 = "Spec"

(* Expand a [spec_ty] against the named-type registry with DFS cycle
   detection, depth cap 16, and expanded-node cap 1024. *)
let expand_spec ~sp registry =
  let nodes = ref 0 in
  let rec go visiting depth sty =
    incr nodes;
    if !nodes > 1024 then
      refuse "TALK-E-CODEC" sp
        "expanded schema exceeds 1024 nodes";
    if depth > 16 then
      refuse "TALK-E-CODEC" sp
        "schema nesting depth exceeds 16";
    match sty with
    | SPrim n -> prim n
    | SOpaque _ -> opaque_ty
    | SList e -> TyList (go visiting (depth + 1) e)
    | SOption e -> TyOption (go visiting (depth + 1) e)
    | SMap (k, v) -> TyMap (go visiting (depth + 1) k, go visiting (depth + 1) v)
    | SRecord { sr_name; sr_tag; sr_fields } ->
        TyRecord
          { tr_name = sr_name; tr_tag = sr_tag;
            tr_fields =
              List.map
                (fun (fn, ft) -> (fn, go visiting (depth + 1) ft)) sr_fields }
    | SVariant { sv_name; sv_arms } ->
        TyVariant
          { tv_name = sv_name;
            tv_arms =
              List.map
                (fun (an, tag, fs) ->
                  ( an, tag,
                    List.map (fun (fn, ft) -> (fn, go visiting (depth + 1) ft)) fs ))
                sv_arms }
    | SRef name ->
        if List.mem name visiting then
          refuse "TALK-E-CODEC" sp
            ("cyclic schema reference #" ^ name);
        (match List.assoc_opt name registry with
        | None ->
            refuse "TALK-E-CODEC" sp
              ("unknown schema type #" ^ name)
        | Some def ->
            if name = "BLS" || name = "BlsG1" || name = "BlsG2" then
              refuse "TALK-E-CODEC" sp
                "BLS types are refused in Data positions";
            go (name :: visiting) (depth + 1) def)
  in
  go [] 0

let bls_in_spec registry =
  let rec go visiting = function
    | SPrim ("BlsG1" | "BlsG2" | "BLS") -> true
    | SPrim _ | SOpaque _ -> false
    | SList e | SOption e -> go visiting e
    | SMap (k, v) -> go visiting k || go visiting v
    | SRecord { sr_fields; _ } -> List.exists (fun (_, t) -> go visiting t) sr_fields
    | SVariant { sv_arms; _ } ->
        List.exists
          (fun (_, _, fs) -> List.exists (fun (_, t) -> go visiting t) fs) sv_arms
    | SRef n ->
        if List.mem n visiting then false
        else
          (match List.assoc_opt n registry with
          | None -> false
          | Some d -> go (n :: visiting) d)
  in
  go []
(* ---------------- checked program ---------------- *)

type checked = {
  ck_prog : program;
  ck_class_tbl : (string * class_def) list;
  ck_methods : (string * string, method_def) Hashtbl.t;
  ck_returns : (string * string, ty) Hashtbl.t;
  ck_param_tys : (string * string, ty list) Hashtbl.t;
  ck_inferring : (string * string, unit) Hashtbl.t;
  ck_datum : ty option;
  ck_redeemer : ty option;
  ck_params : (string * ty * span) list;
  ck_param_ty_of : (string * ty) list;
  ck_entries : (method_def * Cabol_kernel.Script_context.purpose) list;
  ck_entry_class : string option;
  ck_warns : D.t list ref;
  ck_phase : [ `Check | `Lower ] ref;
}

let find_class ck name = List.assoc_opt name ck.ck_class_tbl

let class_chain ck name =
  let rec go seen = function
    | None -> []
    | Some n ->
        if List.mem n seen then []
        else
          (match find_class ck n with
          | None -> []
          | Some c -> c :: go (n :: seen) (Some c.c_super))
  in
  go [] (Some name)

let all_ivars ck cls =
  List.concat_map (fun c -> List.map (fun n -> (n, c.c_name)) c.c_ivars)
    (class_chain ck cls)

let lookup_method ck cls sel =
  let rec go = function
    | [] -> None
    | c :: rest ->
        (match Hashtbl.find_opt ck.ck_methods (c.c_name, sel) with
        | Some _ as m -> m
        | None -> go rest)
  in
  go (class_chain ck cls)

let find_method ck cls sel = Hashtbl.find_opt ck.ck_methods (cls, sel)

let class_purpose ck cls =
  let ps =
    List.filter_map
      (fun (mm, p) -> if mm.m_class = cls then Some p else None)
      ck.ck_entries
  in
  match ps with [ p ] -> Some p | _ -> None

type blk_kind = BTop | BIf | BColl | BAnd | BCase

type ictx = {
  ic_class : string;
  ic_purpose : Cabol_kernel.Script_context.purpose option;
  ic_block : blk_kind;
  ic_entry : bool;
  ic_sel : string;
}

let type_error code sp msg = refuse code sp msg

let lookup_var env sp name =
  match List.assoc_opt name env with
  | Some t -> t
  | None ->
      type_error "TALK-E-TYPE01" sp
        ("unbound variable or unknown method receiver '" ^ name ^ "'")

let expect_arg_compat sp want got what =
  if not (compat want got) then
    type_error "TALK-E-TYPE01" sp
      (Printf.sprintf "%s: argument type mismatch" what)

let is_block_lit e = match e.e_node with EBlockLit _ -> true | _ -> false

let block_parts _sp = function
  | EBlockLit blk -> blk
  | _ -> failwith "block_parts: not a block (checker bug)"

let rec infer_block ck ctx env blk binder_tys kind =
  let param_tys =
    List.map2 (fun _ bt -> bt) blk.blk_params binder_tys
  in
  let env' =
    List.fold_left2 (fun acc n t -> (n, t) :: acc) env blk.blk_params param_tys
  in
  let ctx' = { ctx with ic_block = kind } in
  let (result, _) = infer_stmts ck ctx' env' blk.blk_body in
  result

and infer_stmts ck ctx env stmts =
  let rec go env = function
    | [] -> (TyAny, env)
    | { e_node = EAssign (name, rhs); e_span = sp } :: rest ->
        let rhs_ty = infer_expr ck ctx env rhs in
        (match rhs_ty with
        | TyBlock _ ->
            type_error "TALK-E-BLK01" sp
              "blocks may not be stored in temporaries (block escape)"
        | _ -> ());
        (if ctx.ic_block <> BTop then
           type_error "TALK-E-BLK03" sp
             "':=' writes to outer bindings inside blocks are banned (TALK-E-BLK03)");
        let cur_ty = lookup_var env sp name in
        expect_arg_compat sp cur_ty rhs_ty "assignment";
        let new_ty = if cur_ty = TyAny then rhs_ty else cur_ty in
        let env' = (name, new_ty) :: env in
        (match rest with
        | [] -> (new_ty, env')
        | _ -> go env' rest)
    | s :: rest ->
        let sty = infer_stmt ck ctx env s in
        (match rest with [] -> (sty, env) | _ -> go env rest)
  in
  go env stmts

and infer_stmt ck ctx env s = infer_expr ck ctx env s
and infer_expr ck ctx env e =
  match e.e_node with
  | EInt _ -> int_ty
  | EStr _ -> prim "Bytes"
  | ESym _ -> prim "Symbol"
  | EBool _ -> bool_ty
  | ENil -> TyOption opaque_ty
  | EChar _ -> int_ty
  | EVar name ->
      (match List.assoc_opt name env with
      | Some t ->
          t
      | None ->
          if find_class ck name <> None then TyClass name
          else lookup_var env e.e_span name)
  | ESelf -> TyClass ctx.ic_class
  | ESuper -> TyClass ctx.ic_class
  | EBlockLit blk ->
      let binder_tys =
        List.map
          (fun n -> match List.assoc_opt n env with Some t -> t | None -> TyAny)
          blk.blk_params
      in
      let result = infer_block ck ctx env blk binder_tys BColl in
      TyBlock (binder_tys, result)
  | EArrayLit xs -> List.iter (fun x -> ignore (infer_expr ck ctx env x)) xs; TyList TyAny
  | EAssign (name, rhs) ->
      if ctx.ic_block <> BTop then
        type_error "TALK-E-BLK03" e.e_span
          "':=' writes inside blocks are banned (TALK-E-BLK03)";
      let rhs_ty = infer_expr ck ctx env rhs in
      (match rhs_ty with
      | TyBlock _ ->
          type_error "TALK-E-BLK01" e.e_span
            "blocks may not be stored in temporaries (block escape)"
      | _ -> ());
      let cur = lookup_var env e.e_span name in
      expect_arg_compat e.e_span cur rhs_ty "assignment";
      if cur = TyAny then rhs_ty else cur
  | EReturn inner ->
      (match ctx.ic_block with
      | BColl | BAnd | BCase ->
          type_error "TALK-E-BLK02" e.e_span
            "'^' inside a collection/and/case block is banned (TALK-E-BLK02)"
      | BIf ->
          if not ctx.ic_entry then
            type_error "TALK-E-BLK02" e.e_span
              "'^' in a block is confined to validator entry methods (TALK-E-BLK02)"
      | BTop -> ());
      let t = infer_expr ck ctx env inner in
      (match t with
      | TyBlock _ ->
          type_error "TALK-E-BLK01" e.e_span
            "blocks may not be returned from methods (block escape)"
      | _ -> ());
      t
  | ESend { recv; sel; args } -> infer_send ck ctx env recv sel args e.e_span
  | ECascade { recv; first_sel; first_args; rest } ->
      let recv_ty = infer_expr ck ctx env recv in
      let result = ref recv_ty in
      let msgs =
        (if first_sel = "" then [] else [ (first_sel, first_args, e.e_span) ])
        @ rest
      in
      List.iter
        (fun (sel, args, msp) ->
          result := infer_send_on ck ctx env recv recv_ty sel args msp)
        msgs;
      !result

and infer_send ck ctx env recv sel args sp =
  let recv_ty = infer_expr ck ctx env recv in
  infer_send_on ck ctx env recv recv_ty sel args sp

and block_arg ck ctx env sp binder_tys kind arg =
  let blk = block_parts sp arg.e_node in
  if List.length blk.blk_params <> List.length binder_tys then
    type_error "TALK-E-TYPE01" arg.e_span
      (Printf.sprintf "block arity mismatch: expected %d parameter(s)"
         (List.length binder_tys));
  infer_block ck ctx env blk binder_tys kind

and arg_tys ck ctx env args =
  List.map
    (fun a ->
      let t = infer_expr ck ctx env a in
      match t with
      | TyBlock _ ->
          type_error "TALK-E-BLK01" a.e_span
            "blocks may only flow to whitelisted selectors (block escape)"
      | _ -> t)
    args

and arity sp sel want got =
  if want <> got then
    type_error "TALK-E-TYPE01" sp
      (Printf.sprintf "selector %s takes %d argument(s), got %d" sel want got)

and infer_send_on ck ctx env recv recv_ty sel args sp =
  (* banned dynamic/unbounded forms *)
  (match sel with
  | "perform:" | "perform:with:" | "become:" | "doesNotUnderstand:" ->
      type_error "TALK-E-SEL02" sp
        (sel ^ " would defeat static monomorphization (TALK-E-SEL02)")
  | "whileTrue:" | "whileFalse:" | "timesRepeat:" ->
      type_error "TALK-E-PARSE02" sp
        (sel ^ " is refused: iteration is collection-protocol folds only")
  | _ -> ());
  (* eager and:/or: block value *)
  (match sel, args with
  | ("and:" | "or:"), [ { e_node = ESend { recv = r; sel = "value"; _ }; _ } ]
    when is_block_lit r ->
      type_error "TALK-E-BLK04" sp
        "and:/or: take the block directly; '[ ... ] value' evaluates eagerly (TALK-E-BLK04)"
  | _ -> ());
  let is_mult = List.mem sel [ "*"; "//"; "\\"; "/" ] in
  let is_add = List.mem sel [ "+"; "-" ] in
  if (is_mult || is_add) && !(ck.ck_phase) = `Check then
    (match recv.e_node with
    | ESend { sel = rsel; _ } ->
        let rcl = List.mem rsel [ "+"; "-" ] in
        let rmu = List.mem rsel [ "*"; "//"; "\\"; "/" ] in
        if (is_mult && rcl) || (is_add && rmu) then
          ck.ck_warns :=
            D.warning ~code:"TALK-W-PREC01"
              ~message:
                "mixed binary precedence trap: Smalltalk-80 is strictly \
                 left-to-right; parenthesise to make grouping explicit"
              ~primary:sp ~origin:D.Typing ~language_id:"adatalk" ()
            :: !(ck.ck_warns)
    | _ -> ());
  (* caseOf: exhaustive variant dispatch *)
  if sel = "caseOf:" then begin
    let arms_ty =
      match recv_ty with
      | TyVariant { tv_name; tv_arms } -> (tv_name, tv_arms)
      | _ ->
          type_error "TALK-E-TYPE01" sp
            "caseOf: receiver must be a variant redeemer/datum"
    in
    let (vname, varms) = arms_ty in
    arity sp sel 1 (List.length args);
    let elems =
      match (List.hd args).e_node with
      | EArrayLit xs -> xs
      | _ ->
          type_error "TALK-E-TYPE01" sp
            "caseOf: argument must be { [ #Arm ] -> [ ... ] . ... }"
    in
    let seen = ref [] in
    let result =
      List.fold_left
        (fun acc elem ->
          let (pat, body) =
            match elem.e_node with
            | ESend { recv = p; sel = "->"; args = [ b ] } -> (p, b)
            | _ ->
                type_error "TALK-E-TYPE01" elem.e_span
                  "caseOf: arms look like [ #Arm ] -> [ :binders | body ]"
          in
          let arm_name =
            let blk = block_parts sp pat.e_node in
            match blk.blk_body with
            | [ { e_node = ESym s; _ } ] -> s
            | _ ->
                type_error "TALK-E-TYPE01" pat.e_span
                  "caseOf: arm pattern must be [ #ArmName ]"
          in
          (match List.find_opt (fun (n, _, _) -> n = arm_name) varms with
          | None ->
              type_error "TALK-E-TYPE01" pat.e_span
                (Printf.sprintf "caseOf: unknown arm #%s for %s" arm_name vname)
          | Some _ -> ());
          seen := arm_name :: !seen;
          let (_, _, fields) =
            List.find (fun (n, _, _) -> n = arm_name) varms
          in
          let binder_tys = List.map snd fields in
          let bt = block_arg ck ctx env sp binder_tys BCase body in
          (match acc with None -> Some bt | Some prev -> Some (join_ty prev bt)))
        None elems
    in
    let missing =
      List.filter_map
        (fun (n, _, _) -> if List.mem n !seen then None else Some n) varms
    in
    (match missing with
    | [] -> ()
    | ms ->
        type_error "TALK-E-TYPE01" sp
          (Printf.sprintf
             "caseOf: is non-exhaustive on %s; missing arm(s): %s" vname
             (String.concat ", " ms)));
    (match List.length elems = List.length varms with
    | true -> ()
    | false ->
        type_error "TALK-E-TYPE01" sp "caseOf: duplicate or missing arms");
    (match result with Some t -> t | None -> TyAny)
  end
  else if sel = "and:" || sel = "or:" then begin
    arity sp sel 1 (List.length args);
    if not (is_bool_ty recv_ty) then
      type_error "TALK-E-TYPE01" sp (sel ^ " receiver must be Boolean");
    let bt = block_arg ck ctx env sp [] BAnd (List.hd args) in
    if not (is_bool_ty bt) then
      type_error "TALK-E-TYPE01" sp (sel ^ " block must answer Boolean");
    bool_ty
  end
  else if sel = "ifTrue:ifFalse:" then begin
    arity sp sel 2 (List.length args);
    if not (is_bool_ty recv_ty) then
      type_error "TALK-E-TYPE01" sp "ifTrue:ifFalse: receiver must be Boolean";
    let t1 = block_arg ck ctx env sp [] BIf (List.nth args 0) in
    let t2 = block_arg ck ctx env sp [] BIf (List.nth args 1) in
    if not (compat t1 t2) then
      type_error "TALK-E-TYPE02" sp
        "ifTrue:ifFalse: branches must have identical concrete class (TALK-E-TYPE02)";
    join_ty t1 t2
  end
  else if sel = "ifTrue:" || sel = "ifFalse:" then begin
    arity sp sel 1 (List.length args);
    if not (is_bool_ty recv_ty) then
      type_error "TALK-E-TYPE01" sp (sel ^ " receiver must be Boolean");
    block_arg ck ctx env sp [] BIf (List.hd args)
  end
  else if sel = "value" then begin
    match recv_ty with
    | TyBlock (params, result) ->
        arity sp sel (List.length params) (List.length args);
        let _ = arg_tys ck ctx env args in
        result
    | _ ->
        type_error "TALK-E-BLK01" sp
          "value sent to a non-block (blocks are zero-cost syntax only)"
  end
  else infer_send_general ck ctx env recv recv_ty sel args sp

and infer_send_general ck ctx env recv recv_ty sel args sp =
  (* ----- self / super ambient + user methods ----- *)
  let self_class =
    match recv.e_node with
    | ESelf -> Some ctx.ic_class
    | ESuper ->
        (match class_chain ck ctx.ic_class with
        | _ :: c2 :: _ -> Some c2.c_name
        | _ -> Some ctx.ic_class)
    | _ -> None
  in
  (match self_class with
  | Some _cls when sel = "txInfo" -> arity sp sel 0 (List.length args); prim "Tx"
  | Some _ when sel = "datum" ->
      arity sp sel 0 (List.length args);
      (match ctx.ic_purpose with
      | Some Cabol_kernel.Script_context.Spending -> ()
      | _ ->
          type_error "TALK-E-PURP01" sp
            "self datum is Spending-only (TALK-E-PURP01)");
      (match ck.ck_datum with Some t -> t | None -> opaque_ty)
  | Some _ when sel = "redeemer" ->
      arity sp sel 0 (List.length args);
      (match ck.ck_redeemer with Some t -> t | None -> opaque_ty)
  | Some _ when sel = "ownScriptHash" ->
      arity sp sel 0 (List.length args);
      (match ctx.ic_purpose with
      | Some Cabol_kernel.Script_context.Spending -> ()
      | _ ->
          type_error "TALK-E-PURP01" sp
            "self ownScriptHash is Spending-only (TALK-E-PURP01)");
      prim "ScriptHash"
  | Some _ when sel = "ownPolicy" || sel = "policyId" ->
      arity sp sel 0 (List.length args);
      (match ctx.ic_purpose with
      | Some Cabol_kernel.Script_context.Minting -> ()
      | _ ->
          type_error "TALK-E-PURP01" sp
            (sel ^ " is Minting-only (TALK-E-PURP01)"));
      prim "PolicyId"
  | Some cls ->
      (match infer_user_send ck ctx env cls sel args sp with
      | Some t -> t
      | None ->
          type_error "TALK-E-SEL01" sp
            (Printf.sprintf "unknown selector %s for %s (zero doesNotUnderstand:)"
               sel cls))
  | None -> infer_send_general2 ck ctx env recv recv_ty sel args sp)

and infer_user_send ck ctx env cls sel args sp =
  match lookup_method ck cls sel with
  | None -> None
  | Some m ->
      let key = (m.m_class, sel) in
      if List.length args <> List.length m.m_params then
        type_error "TALK-E-TYPE01" sp
          (Printf.sprintf "selector %s takes %d argument(s), got %d" sel
             (List.length m.m_params) (List.length args));
      let ats = arg_tys ck ctx env args in
      (* recursion / cycle detection *)
      if Hashtbl.mem ck.ck_inferring key then
        type_error "TALK-E-MON01" sp
          (Printf.sprintf "recursive send cycle through %s (TALK-E-MON01)" sel);
      (match Hashtbl.find_opt ck.ck_param_tys key with
      | None -> Hashtbl.replace ck.ck_param_tys key ats
      | Some known ->
          List.iter2
            (fun w g -> expect_arg_compat sp w g ("send " ^ sel)) known ats);
      (match Hashtbl.find_opt ck.ck_returns key with
      | Some t -> Some t
      | None ->
          let t = infer_method ck m in
          Some t)

and infer_send_general2 ck ctx env recv recv_ty sel args sp =
  (* ----- collections ----- *)
  (match recv_ty with
  | TyList elem ->
      let block1 () = block_arg ck ctx env sp [ elem ] BColl (List.hd args) in
      (match sel with
      | "select:" ->
          arity sp sel 1 (List.length args);
          let bt = block1 () in
          if not (is_bool_ty bt) then
            type_error "TALK-E-TYPE01" sp "select: block must answer Boolean";
          recv_ty
      | "reject:" ->
          arity sp sel 1 (List.length args);
          let bt = block1 () in
          if not (is_bool_ty bt) then
            type_error "TALK-E-TYPE01" sp "reject: block must answer Boolean";
          recv_ty
      | "collect:" ->
          arity sp sel 1 (List.length args);
          let bt = block1 () in TyList bt
      | "flattenCollect:" ->
          arity sp sel 1 (List.length args);
          (match block1 () with
          | TyList t -> TyList t
          | _ ->
              type_error "TALK-E-TYPE01" sp
                "flattenCollect: block must answer an OrderedCollection")
      | "anySatisfy:" | "allSatisfy:" ->
          arity sp sel 1 (List.length args);
          let bt = block1 () in
          if not (is_bool_ty bt) then
            type_error "TALK-E-TYPE01" sp
              (sel ^ " block must answer Boolean");
          bool_ty
      | "detect:ifNone:" ->
          arity sp sel 2 (List.length args);
          let bt =
            block_arg ck ctx env sp [ elem ] BColl (List.nth args 0)
          in
          if not (is_bool_ty bt) then
            type_error "TALK-E-TYPE01" sp "detect: block must answer Boolean";
          let nt = block_arg ck ctx env sp [] BColl (List.nth args 1) in
          if not (compat elem nt) then
            type_error "TALK-E-TYPE02" sp
              "detect:ifNone: ifNone: result must match element class";
          elem
      | "detectUnique:" ->
          arity sp sel 1 (List.length args);
          let bt = block1 () in
          if not (is_bool_ty bt) then
            type_error "TALK-E-TYPE01" sp "detectUnique: block must answer Boolean";
          elem
      | "inject:into:" ->
          arity sp sel 2 (List.length args);
          let init_ty = infer_expr ck ctx env (List.nth args 0) in
          (match init_ty with
          | TyBlock _ ->
              type_error "TALK-E-BLK01" sp "inject:into: init may not be a block"
          | _ -> ());
          let bt =
            block_arg ck ctx env sp [ init_ty; elem ] BColl
              (List.nth args 1)
          in
          if not (compat init_ty bt) then
            type_error "TALK-E-TYPE01" sp
              "inject:into: block result must match accumulator class";
          init_ty
      | "do:" ->
          arity sp sel 1 (List.length args);
          let _ = block1 () in
          recv_ty
      | "includes:" ->
          arity sp sel 1 (List.length args);
          let at = infer_expr ck ctx env (List.hd args) in
          expect_arg_compat sp elem at "includes:";
          bool_ty
      | "size" -> arity sp sel 0 (List.length args); int_ty
      | "isEmpty" -> arity sp sel 0 (List.length args); bool_ty
      | "reverse" -> arity sp sel 0 (List.length args); recv_ty
      | _ -> infer_record_or_prim ck ctx env recv recv_ty sel args sp)
  | TyMap (k, v) ->
      (match sel with
      | "keys" -> arity sp sel 0 (List.length args); TyList k
      | "values" -> arity sp sel 0 (List.length args); TyList v
      | "entries" ->
          arity sp sel 0 (List.length args); TyList (TyTuple [ k; v ])
      | "at:" ->
          arity sp sel 1 (List.length args);
          let at = infer_expr ck ctx env (List.hd args) in
          expect_arg_compat sp k at "at:";
          TyOption v
      | "includesKey:" ->
          arity sp sel 1 (List.length args);
          let at = infer_expr ck ctx env (List.hd args) in
          expect_arg_compat sp k at "includesKey:";
          bool_ty
      | "inject:into:" ->
          arity sp sel 2 (List.length args);
          let init_ty = infer_expr ck ctx env (List.nth args 0) in
          let bt =
            block_arg ck ctx env sp [ init_ty; TyTuple [ k; v ] ] BColl
              (List.nth args 1)
          in
          if not (compat init_ty bt) then
            type_error "TALK-E-TYPE01" sp
              "inject:into: block result must match accumulator class";
          init_ty
      | "size" -> arity sp sel 0 (List.length args); int_ty
      | "isEmpty" -> arity sp sel 0 (List.length args); bool_ty
      | _ -> infer_record_or_prim ck ctx env recv recv_ty sel args sp)
  | TyOption elem ->
      (match sel with
      | "ifSome:ifNone:" ->
          arity sp sel 2 (List.length args);
          let t1 = block_arg ck ctx env sp [ elem ] BColl (List.nth args 0) in
          let t2 = block_arg ck ctx env sp [] BColl (List.nth args 1) in
          if not (compat t1 t2) then
            type_error "TALK-E-TYPE02" sp
              "ifSome:ifNone: branches must have identical concrete class";
          join_ty t1 t2
      | "ifNone:" ->
          arity sp sel 1 (List.length args);
          let t = block_arg ck ctx env sp [] BColl (List.hd args) in
          if not (compat elem t) then
            type_error "TALK-E-TYPE02" sp
              "ifNone: result must match element class";
          elem
      | "isNil" -> arity sp sel 0 (List.length args); bool_ty
      | "isNotNil" -> arity sp sel 0 (List.length args); bool_ty
      | _ -> infer_record_or_prim ck ctx env recv recv_ty sel args sp)
  | _ -> infer_record_or_prim ck ctx env recv recv_ty sel args sp)

and infer_record_or_prim ck ctx env recv recv_ty sel args sp =
  (* ----- record field access ----- *)
  (match recv_ty with
  | TyRecord { tr_fields; tr_name; _ } when args = [] ->
      (match List.assoc_opt sel tr_fields with
      | Some t -> t
      | None ->
          if sel = "mint" || sel = "mintFlattened" then prim "Tx"
          else
            type_error "TALK-E-SEL01" sp
              (Printf.sprintf "unknown selector %s for %s record" sel tr_name))
  | TyVariant { tv_arms; tv_name } ->
      ignore tv_arms;
      type_error "TALK-E-TYPE01" sp
        (Printf.sprintf
           "variant %s fields are only accessible inside caseOf: arms (got %s)"
           tv_name sel)
  | _ -> infer_prim_or_binary ck ctx env recv recv_ty sel args sp)

and infer_prim_or_binary ck ctx env recv recv_ty sel args sp =
  (* ----- binary operators (Smalltalk-80: one precedence, left-to-right) ----- *)
  let arith = [ "+"; "-"; "*"; "//"; "\\"; "/" ] in
  let compare_ops = [ "<"; "<="; ">"; ">="; "="; "~=" ] in
  if List.mem sel arith then begin
    arity sp sel 1 (List.length args);
    let at = infer_expr ck ctx env (List.hd args) in
    if not (is_int_like_ty recv_ty && is_int_like_ty at) then
      type_error "TALK-E-SEL03" sp
        (Printf.sprintf "binary %s needs integer-like operands (ambiguous overload)" sel);
    int_ty
  end
  else if List.mem sel compare_ops then begin
    arity sp sel 1 (List.length args);
    let at = infer_expr ck ctx env (List.hd args) in
    let ok =
      compat recv_ty at
      || (is_bool_ty recv_ty && is_bool_ty at)
      || recv_ty = at
    in
    if not ok then
      type_error "TALK-E-SEL03" sp
        (Printf.sprintf "comparison %s on incomparable types (ambiguous overload)" sel);
    bool_ty
  end
  else if sel = "&" then begin
    arity sp sel 1 (List.length args);
    let at = infer_expr ck ctx env (List.hd args) in
    if is_bytes_like_ty recv_ty && is_bytes_like_ty at then prim "Bytes"
    else if is_bool_ty recv_ty && is_bool_ty at then bool_ty
    else type_error "TALK-E-SEL03" sp "& needs bytes-like or Boolean operands"
  end
  else if sel = "|" then begin
    arity sp sel 1 (List.length args);
    let at = infer_expr ck ctx env (List.hd args) in
    if is_bool_ty recv_ty && is_bool_ty at then bool_ty
    else type_error "TALK-E-SEL03" sp "| needs Boolean operands"
  end
  else infer_prelude_send ck ctx env recv recv_ty sel args sp

and infer_prelude_send ck ctx env recv recv_ty sel args sp =
  let arg_expect name want =
    arity sp sel (List.length want) (List.length args);
    let ats = List.map (fun a -> infer_expr ck ctx env a) args in
    List.iter2
      (fun w g ->
        match w with
        | TyAny -> ()
        | _ -> expect_arg_compat sp w g name)
      want ats
  in
  let pkh = prim "Pkh" in
  let scripth = prim "ScriptHash" in
  let policy = prim "PolicyId" in
  let asset = prim "AssetName" in
  let posix = prim "PosixTime" in
  let integerlike = prim "Integer" in
  (match recv_ty with
  | TyPrim "Tx" ->
      (match sel with
      | "signatories" -> arity sp sel 0 (List.length args); TyList pkh
      | "outputs" -> arity sp sel 0 (List.length args); TyList (prim "TxOut")
      | "inputs" -> arity sp sel 0 (List.length args); TyList (prim "TxIn")
      | "refInputs" -> arity sp sel 0 (List.length args); TyList (prim "TxIn")
      | "mint" | "mintFlattened" ->
          arity sp sel 0 (List.length args); TyList mint_entry_ty
      | "validityRange" ->
          arity sp sel 0 (List.length args); prim "ValidityRange"
      | "fee" -> arity sp sel 0 (List.length args); prim "Lovelace"
      | "txId" -> arity sp sel 0 (List.length args); prim "Hash32"
      | "signedBy:" -> arg_expect sel [ pkh ]; bool_ty
      | "includesSigner:" -> arg_expect sel [ pkh ]; bool_ty
      | "checkSigner:" -> arg_expect sel [ pkh ]; bool_ty
      | "checkPaidTo:atLeast:" -> arg_expect sel [ pkh; integerlike ]; bool_ty
      | "paidTo:atLeast:" -> arg_expect sel [ pkh; integerlike ]; bool_ty
      | "checkPaidToScript:atLeast:" ->
          arg_expect sel [ scripth; integerlike ]; bool_ty
      | "paidLovelaceTo:" -> arg_expect sel [ pkh ]; int_ty
      | "paidLovelaceToScript:" -> arg_expect sel [ scripth ]; int_ty
      | "checkStartsAtOrAfter:" -> arg_expect sel [ posix ]; bool_ty
      | "checkStartsStrictlyAfter:" -> arg_expect sel [ posix ]; bool_ty
      | "checkEndsStrictlyBefore:" -> arg_expect sel [ posix ]; bool_ty
      | "checkEndsAtOrBefore:" -> arg_expect sel [ posix ]; bool_ty
      | "checkContinuingDatum:" -> arg_expect sel [ TyAny ]; bool_ty
      | "continuesWith:" -> arg_expect sel [ TyAny ]; bool_ty
      | "checkContinuing:" -> arg_expect sel [ TyAny ]; bool_ty
      | "mintAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | "mintQty:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | _ ->
          type_error "TALK-E-SEL01" sp
            ("unknown selector " ^ sel ^ " for Tx"))
  | TyPrim "TxOut" ->
      (match sel with
      | "lovelace" -> arity sp sel 0 (List.length args); int_ty
      | "paysPkh:" -> arg_expect sel [ pkh ]; bool_ty
      | "paysScript:" -> arg_expect sel [ scripth ]; bool_ty
      | "hasInlineDatum" -> arity sp sel 0 (List.length args); bool_ty
      | "inlineDatum" -> arity sp sel 0 (List.length args); opaque_ty
      | "paymentPkh" -> arity sp sel 0 (List.length args); pkh
      | "scriptHash" -> arity sp sel 0 (List.length args); scripth
      | "assetAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | "qtyAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | _ ->
          type_error "TALK-E-SEL01" sp
            ("unknown selector " ^ sel ^ " for TxOut"))
  | TyPrim "TxIn" ->
      (match sel with
      | "out" -> arity sp sel 0 (List.length args); prim "TxOut"
      | "lovelace" -> arity sp sel 0 (List.length args); int_ty
      | _ ->
          type_error "TALK-E-SEL01" sp
            ("unknown selector " ^ sel ^ " for TxIn"))
  | TyPrim "ValidityRange" ->
      (match sel with
      | "startsAtOrAfter:" -> arg_expect sel [ posix ]; bool_ty
      | "startsStrictlyAfter:" -> arg_expect sel [ posix ]; bool_ty
      | "endsStrictlyBefore:" -> arg_expect sel [ posix ]; bool_ty
      | "endsAtOrBefore:" -> arg_expect sel [ posix ]; bool_ty
      | "startsAfter:" | "endsAfter:" | "startsBefore:" | "endsBefore:" ->
          type_error "TALK-E-SEL01" sp
            (sel
             ^ " is ambiguous; use startsAtOrAfter: / startsStrictlyAfter: / \
                endsStrictlyBefore: / endsAtOrBefore:")
      | _ ->
          type_error "TALK-E-SEL01" sp
            ("unknown selector " ^ sel ^ " for ValidityRange"))
  | TyPrim "Value" ->
      (match sel with
      | "lovelace" -> arity sp sel 0 (List.length args); int_ty
      | "qtyAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | "assetAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | _ ->
          type_error "TALK-E-SEL01" sp
            ("unknown selector " ^ sel ^ " for Value"))
  | TyPrim p when is_int_like_ty (TyPrim p) ->
      (match sel with
      | "quo:" | "rem:" | "div:" | "mod:" | "min:" | "max:" ->
          arg_expect sel [ integerlike ]; int_ty
      | "negated" -> arity sp sel 0 (List.length args); int_ty
      | "abs" -> arity sp sel 0 (List.length args); int_ty
      | _ -> infer_prim_fallback ck ctx env recv recv_ty sel args sp)
  | TyPrim p when is_bytes_like_ty (TyPrim p) ->
      (match sel with
      | "size" -> arity sp sel 0 (List.length args); int_ty
      | "appendBytes:" -> arg_expect sel [ prim "Bytes" ]; prim "Bytes"
      | _ -> infer_prim_fallback ck ctx env recv recv_ty sel args sp)
  | TyPrim "Boolean" ->
      (match sel with
      | "not" -> arity sp sel 0 (List.length args); bool_ty
      | _ -> infer_prim_fallback ck ctx env recv recv_ty sel args sp)
  | _ -> infer_prim_fallback ck ctx env recv recv_ty sel args sp)

and infer_prim_fallback ck ctx env recv recv_ty sel args sp =
  ignore (recv, env);
  (* user class receivers *)
  let cls_opt =
    match recv_ty with
    | TyClass c -> Some c
    | TyPrim p when find_class ck p <> None -> Some p
    | _ -> None
  in
  (match cls_opt with
  | Some cls when sel = "new" ->
      type_error "TALK-E-SEL01" sp
        (Printf.sprintf
           "constructors are unsupported in AdaTalk v1 (no %s new); \
            use datumSpec/redeemerSpec types" cls)
  | Some cls ->
      (match infer_user_send ck ctx env cls sel args sp with
      | Some t -> t
      | None ->
          type_error "TALK-E-SEL01" sp
            (Printf.sprintf "unknown selector %s for %s (zero doesNotUnderstand:)"
               sel cls))
  | None ->
      let what =
        match recv_ty with
        | TyPrim p -> p
        | TyList _ -> "OrderedCollection"
        | TyMap _ -> "Dictionary"
        | TyRecord { tr_name; _ } -> tr_name
        | TyVariant { tv_name; _ } -> tv_name
        | TyOption _ -> "Option"
        | TyBlock _ -> "Block"
        | TyClass c -> c
        | TyTuple _ -> "Tuple"
        | TyAny -> "?"
      in
      type_error "TALK-E-SEL01" sp
        (Printf.sprintf "unknown selector %s for %s (zero doesNotUnderstand:)"
           sel what))

and infer_method ck m =
  let key = (m.m_class, m.m_selector) in
  match Hashtbl.find_opt ck.ck_returns key with
  | Some t -> t
  | None ->
      if Hashtbl.mem ck.ck_inferring key then
        type_error "TALK-E-MON01" m.m_span
          (Printf.sprintf "recursive send cycle through %s (TALK-E-MON01)"
             m.m_selector);
      Hashtbl.replace ck.ck_inferring key ();
      let param_tys =
        match Hashtbl.find_opt ck.ck_param_tys key with
        | Some ts -> ts
        | None -> List.map (fun _ -> TyAny) m.m_params
      in
      let ivar_env =
        List.filter_map
          (fun (n, owner) ->
            let ty =
              if Some owner = ck.ck_entry_class then
                (match List.assoc_opt n ck.ck_param_ty_of with
                | Some t -> t
                | None -> int_ty)
              else int_ty
            in
            if List.mem n m.m_params || List.mem n m.m_temps then None
            else Some (n, ty))
          (all_ivars ck m.m_class)
      in
      let env0 =
        List.fold_left2 (fun acc n t -> (n, t) :: acc) ivar_env m.m_params
          param_tys
        |> (fun acc ->
             List.fold_left (fun a n -> (n, TyAny) :: a) acc m.m_temps)
      in
      let entry = entry_purpose_of_selector m.m_selector <> None in
      let ctx =
        { ic_class = m.m_class;
          ic_purpose = class_purpose ck m.m_class;
          ic_block = BTop; ic_entry = entry; ic_sel = m.m_selector }
      in
      let (result, _) =
        (try infer_stmts ck ctx env0 m.m_body
         with Refuse (_, _, _) as e ->
           Hashtbl.remove ck.ck_inferring key; raise e)
      in
      Hashtbl.remove ck.ck_inferring key;
      Hashtbl.replace ck.ck_returns key result;
      result

(* Public inference used by lowering: re-derive a type under a
   caller-supplied nominal environment in [ck]'s class context. *)
let infer_in ck ~cls ~purpose ~entry env e =
  let ctx =
    { ic_class = cls; ic_purpose = purpose; ic_block = BTop;
      ic_entry = entry; ic_sel = "" }
  in
  infer_expr ck ctx env e

(* ---------------- program checking ---------------- *)

let diag_of_code code sp msg =
  let origin =
    match code with
    | "TALK-E-PARSE01" | "TALK-E-PARSE02" | "TALK-E-LEX" -> D.Parser
    | "TALK-E-SPEC01" | "TALK-E-CODEC" | "TALK-E-RESERVED" | "TALK-E-CLS01"
    | "TALK-E-PRO01" -> D.Resolver
    | _ -> D.Typing
  in
  D.error ~code ~message:msg ~primary:sp ~origin ~language_id:"adatalk" ()

let reserved_check diags name sp what =
  if is_reserved name then
    diags :=
      diag_of_code "TALK-E-RESERVED" sp
        (Printf.sprintf
           "%s '%s' uses a reserved prefix (cir_/cirjoin_/at_/adatalk$/talk$)"
           what name)
      :: !diags

let find_class_at tbl name = List.assoc_opt name tbl


let class_chain_names tbl name =
  let rec go seen = function
    | None -> []
    | Some n ->
        if List.mem n seen then []
        else
          (match List.assoc_opt n tbl with
          | None -> []
          | Some c -> c :: go (n :: seen) (Some c.c_super))
  in
  go [] (Some name)

let rec string_of_ty = function
  | TyPrim p -> p
  | TyList t -> "OrderedCollection of " ^ string_of_ty t
  | TyOption t -> "Option of " ^ string_of_ty t
  | TyMap (k, v) -> "Dictionary(" ^ string_of_ty k ^ "->" ^ string_of_ty v ^ ")"
  | TyTuple ts -> "Tuple(" ^ String.concat "," (List.map string_of_ty ts) ^ ")"
  | TyRecord { tr_name; _ } -> tr_name
  | TyVariant { tv_name; _ } -> tv_name
  | TyBlock (ps, r) ->
      "Block(" ^ String.concat "," (List.map string_of_ty ps) ^ "->"
      ^ string_of_ty r ^ ")"
  | TyClass c -> c
  | TyAny -> "Any"

let check_program prog =
  let diags = ref [] in
  let add code sp msg = diags := diag_of_code code sp msg :: !diags in
  (* classes *)
  let class_tbl : (string * class_def) list ref = ref [] in
  List.iter
    (fun c ->
      reserved_check diags c.c_name c.c_span "class";
      List.iter (fun v -> reserved_check diags v c.c_span "instance variable")
        c.c_ivars;
      if List.mem_assoc c.c_name !class_tbl then
        add "TALK-E-CLS01" c.c_span ("duplicate class #" ^ c.c_name)
      else class_tbl := (c.c_name, c) :: !class_tbl)
    prog.prog_classes;
  List.iter
    (fun c ->
      let ok_super =
        List.mem c.c_super [ "Object"; "Validator" ]
        || List.mem_assoc c.c_super !class_tbl
      in
      if not ok_super then
        add "TALK-E-CLS01" c.c_span
          ("unknown superclass " ^ c.c_super ^ " for #" ^ c.c_name);
      (* cycle walk *)
      let rec walk seen cur =
        if List.mem cur seen then
          add "TALK-E-CLS01" c.c_span
            ("inheritance cycle through #" ^ cur);
        match List.assoc_opt cur !class_tbl with
        | None -> ()
        | Some cc -> walk (cur :: seen) cc.c_super
      in
      walk [] c.c_name)
    prog.prog_classes;
  (* methods *)
  let methods_tbl : (string * string, method_def) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (fun m ->
      reserved_check diags m.m_selector m.m_span "selector";
      List.iter (fun p -> reserved_check diags p m.m_span "parameter") m.m_params;
      List.iter (fun t -> reserved_check diags t m.m_span "temporary") m.m_temps;
      if find_class_at !class_tbl m.m_class = None && m.m_class <> "Object" then
        add "TALK-E-CLS01" m.m_span
          ("methodsFor: unknown class #" ^ m.m_class);
      let key = (m.m_class, m.m_selector) in
      (* spec builders (RecordSpec etc.) are class-side names, not
         reserved; user selectors starting with at_ are refused above *)
      if Hashtbl.mem methods_tbl key then
        add "TALK-E-CLS01" m.m_span
          (Printf.sprintf "duplicate method %s in #%s" m.m_selector m.m_class)
      else Hashtbl.replace methods_tbl key m)
    (all_methods prog);
  (* entries *)
  let entries =
    List.filter_map
      (fun (m : method_def) ->
        match entry_purpose_of_selector m.m_selector with
        | Some p -> Some (m, p)
        | None -> None)
      (all_methods prog)
  in
  let entry_class =
    match entries with
    | [] -> None
    | (m, _) :: _ ->
        let cls = m.m_class in
        if List.exists (fun (mm, _) -> mm.m_class <> cls) entries then begin
          add "TALK-E-TYPE01" prog.prog_span
            "multiple validator classes with entry methods are unsupported";
          Some cls
        end
        else Some cls
  in
  if entries = [] then
    add "TALK-E-TYPE01" prog.prog_span
      "no validator entry method (validate:redeeming: / policy: / reward: / \
       certify: / vote: / propose:)";
  (* specs *)
  let registry : (string * spec_ty) list ref = ref [] in
  let datum_spec = ref None and redeemer_spec = ref None in
  let params_list : (string * spec_ty * span) list ref = ref [] in
  List.iter
    (fun m ->
      if is_spec_method m then begin
        match spec_root_expr m with
        | None ->
            add "TALK-E-SPEC01" m.m_span
              (m.m_selector ^ " must be a single literal builder expression")
        | Some root ->
            (try
               if m.m_selector = "paramsSpec" then
                 params_list :=
                   eval_params_spec "TALK-E-SPEC01" root
                   |> List.map (fun (n, t, s) -> (n, t, s))
               else begin
                 let sty = eval_spec_ty "TALK-E-SPEC01" root in
                 let name =
                   match sty with
                   | SRecord { sr_name; _ } -> sr_name
                   | SVariant { sv_name; _ } -> sv_name
                   | SOpaque n -> n
                   | SRef n -> n
                   | _ -> m.m_selector
                 in
                 if bls_in_spec !registry sty then
                   add "TALK-E-CODEC" m.m_span
                     "BLS types are refused in Data positions";
                 registry := (name, sty) :: !registry;
                 if m.m_selector = "datumSpec" then datum_spec := Some (m, sty);
                 if m.m_selector = "redeemerSpec" then
                   redeemer_spec := Some (m, sty)
               end
             with
            | Refuse (code, sp, msg) -> add code sp msg)
      end)
    (all_methods prog);
  let expand_for (m, sty) =
    try Some (expand_spec ~sp:m.m_span !registry sty)
    with Refuse (code, sp, msg) -> add code sp msg; None
  in
  let datum_ty =
    match !datum_spec with None -> None | Some ds -> expand_for ds
  in
  let redeemer_ty =
    match !redeemer_spec with None -> None | Some ds -> expand_for ds
  in
  let params_checked : (string * ty * span) list =
    List.filter_map
      (fun (n, sty, sp) ->
        reserved_check diags n sp "parameter";
        if bls_in_spec !registry sty then begin
          add "TALK-E-CODEC" sp "BLS types are refused in Data positions";
          None
        end
        else
          (try
             let t = expand_spec ~sp !registry sty in
             (match t with
             | TyPrim _ -> ()
             | _ ->
                 add "TALK-E-PARAM01" sp
                   (Printf.sprintf
                      "script parameter '%s' must be a scalar (non-scalar \
                       SUB-PARAM-1 params are refused)" n));
             Some (n, t, sp)
           with Refuse (code, esp, msg) -> add code esp msg; None))
      !params_list
  in
  (match entry_class with
  | None -> ()
  | Some cls ->
      (match find_class_at !class_tbl cls with
      | None -> ()
      | Some c ->
          List.iter
            (fun u ->
              (match List.find_opt (fun p -> p.p_name = u) prog.prog_protocols with
              | None ->
                  add "TALK-E-PRO01" c.c_span
                    ("uses: unknown protocol #" ^ u)
              | Some proto ->
                  List.iter
                    (fun sel ->
                      let rec has_cls = function
                        | [] -> false
                        | cc :: rest ->
                            Hashtbl.mem methods_tbl (cc.c_name, sel)
                            || has_cls rest
                      in
                      if not (has_cls (class_chain_names !class_tbl cls)) then
                        add "TALK-E-PRO01" c.c_span
                          (Printf.sprintf
                             "protocol #%s requires %s, not implemented by #%s"
                             u sel cls))
                    proto.p_selectors))
            c.c_uses));
  let ck =
    { ck_prog = prog;
      ck_class_tbl = !class_tbl;
      ck_methods = methods_tbl;
      ck_returns = Hashtbl.create 32;
      ck_param_tys = Hashtbl.create 32;
      ck_inferring = Hashtbl.create 32;
      ck_datum = datum_ty;
      ck_redeemer = redeemer_ty;
      ck_params = params_checked;
      ck_param_ty_of = List.map (fun (n, t, _) -> (n, t)) params_checked;
      ck_entries = entries;
      ck_entry_class = entry_class;
      ck_warns = ref [];
      ck_phase = ref `Check }
  in
  (* entry parameter types *)
  List.iter
    (fun (m, purpose) ->
      let tys =
        match m.m_selector, purpose with
        | "validate:redeeming:", _ ->
            [ Option.value datum_ty ~default:opaque_ty;
              Option.value redeemer_ty ~default:opaque_ty ]
        | ("policy:" | "reward:" | "certify:" | "vote:" | "propose:"), _ ->
            [ Option.value redeemer_ty ~default:opaque_ty ]
        | _ -> []
      in
      let tys =
        if List.length tys = List.length m.m_params then tys
        else List.map (fun _ -> opaque_ty) m.m_params
      in
      Hashtbl.replace ck.ck_param_tys (m.m_class, m.m_selector) tys)
    entries;
  (* infer every method (spec methods excluded: closed literals) *)
  List.iter
    (fun m ->
      if not (is_spec_method m) then
        (try
           let result = infer_method ck m in
           let is_entry =
             entry_purpose_of_selector m.m_selector <> None
           in
           if is_entry && not (is_bool_ty result) then
             add "TALK-E-TYPE01" m.m_span
               (Printf.sprintf
                  "validator entry %s must answer Boolean, got %s"
                  m.m_selector (string_of_ty result));
           if m.m_category = "invariants" && not (is_bool_ty result) then
             add "TALK-E-TYPE01" m.m_span
               "methodsFor: 'invariants' methods must answer Boolean"
         with
        | Refuse (code, sp, msg) -> add code sp msg
        | Invalid_argument msg ->
            add "TALK-E-TYPE01" m.m_span ("arity mismatch: " ^ msg)))
    (all_methods prog);
  let all_diags = List.rev !diags @ !(ck.ck_warns) in
  (all_diags, Some ck)

let check_source ~path source =
  try
    let prog = Adatalk_parse.parse_source ~path source in
    check_program prog
  with
  | Refuse (code, sp, msg) ->
      let origin =
        if code = "TALK-E-LEX" || code = "TALK-E-PARSE01" then D.Parser
        else D.Typing
      in
      ( [ D.error ~code ~message:msg ~primary:sp ~origin
            ~language_id:"adatalk" () ],
        None )

(* accessors for lowering *)
let datum_ty ck = ck.ck_datum
let redeemer_ty ck = ck.ck_redeemer
let params_of ck = ck.ck_params
let entries_of ck = ck.ck_entries
let entry_class_of ck = ck.ck_entry_class
let returns_of ck = ck.ck_returns
let param_tys_of ck = ck.ck_param_tys
let set_phase_lower ck = ck.ck_phase := `Lower
