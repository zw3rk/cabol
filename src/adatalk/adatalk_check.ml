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

let refuse code sp msg = Adatalk_ast.refuse code sp msg
let refuse_ex ?help ?related code sp msg =
  Adatalk_ast.refuse ?help ?related code sp msg
let suggest = Cabol_backend.Diagnostic_suggest.format_unknown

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
  | TyPrim "OpaqueData" | TyPrim "TxMint" -> IR.TOpaqueData
  | TyPrim "Value" -> IR.value_ty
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
    "Boolean"; "Lovelace"; "Bps"; "OpaqueData"; "Symbol" ]

let canon_prim = function
  | "ByteString" -> "Bytes"
  | "Int" -> "Integer"
  | "Bool" -> "Boolean"
  | n -> n

let sym_arg code = function
  | { e_node = ESym s; _ } -> s
  | e -> refuse code e.e_span "expected a #Symbol literal in spec"

let int_arg code = function
  | { e_node = EInt n; e_span = sp; _ } ->
      if Z.compare n Z.zero < 0
         || Z.compare n (Z.of_string "1073741823") > 0
      then refuse code sp "spec tag out of range (0..2^30-1)";
      Z.to_int n
  | e -> refuse code e.e_span "expected an integer literal in spec"

let spec01 sp msg = refuse "TALK-E-SPEC01" sp msg

let is_ident_name s =
  let n = String.length s in
  let alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') in
  n > 0
  && (alpha s.[0] || s.[0] = '_')
  && (let rec go i =
        i >= n
        || ((alpha s.[i]
             || (s.[i] >= '0' && s.[i] <= '9')
             || s.[i] = '_')
            && go (i + 1))
      in
      go 1)

let spec_name_check sp what name =
  if not (is_ident_name name) then
    spec01 sp
      (Printf.sprintf "%s '%s' is not a plain identifier" what name);
  if is_reserved name then
    refuse "TALK-E-RESERVED" sp
      (Printf.sprintf "%s '%s' uses a reserved prefix" what name)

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
  spec_name_check sp "record" name;
  let fields =
    List.filter_map
      (fun (sel, args, msp) ->
        match sel, args with
        | "field:type:", [ f; t ] ->
            let fn = sym_arg code f in
            spec_name_check msp "field" fn;
            Some (fn, eval_spec_ty code t)
        | "yourself", [] -> None
        | _ -> spec01 msp "RecordSpec accepts only field:type: and yourself")
      (pair_msgs rest0)
  in
  let rec dup_field = function
    | [] -> None
    | (fn, _) :: rest ->
        if List.exists (fun (o, _) -> o = fn) rest then Some fn
        else dup_field rest
  in
  (match dup_field fields with
  | Some fn -> spec01 sp ("duplicate field #" ^ fn ^ " in RecordSpec")
  | None -> ());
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
          let an = sym_arg code a and fn = sym_arg code f in
          spec_name_check msp "arm" an;
          spec_name_check msp "field" fn;
          cur :=
            Some (an, int_arg code t, ref [ (fn, eval_spec_ty code ft) ])
      | "arm:tag:", [ a; t ] ->
          push ();
          let an = sym_arg code a in
          spec_name_check msp "arm" an;
          cur := Some (an, int_arg code t, ref [])
      | "arm:", [ a ] ->
          push ();
          let an = sym_arg code a in
          spec_name_check msp "arm" an;
          let tag = List.length !arms in
          cur := Some (an, tag, ref [])
      | "field:type:", [ f; t ] ->
          (match !cur with
          | None -> spec01 msp "field:type: before any arm: in VariantSpec"
          | Some (_, _, fs) ->
              let fn = sym_arg code f in
              spec_name_check msp "field" fn;
              fs := !fs @ [ (fn, eval_spec_ty code t) ])
      | "yourself", [] -> ()
      | _ -> spec01 msp "VariantSpec accepts arm:tag:, field:type:, yourself")
    msgs;
  push ();
  if !arms = [] then spec01 sp "VariantSpec needs at least one arm:";
  spec_name_check sp "variant" name;
  let rec dup_named = function
    | [] -> None
    | (an, _, _) :: rest ->
        if List.exists (fun (o, _, _) -> o = an) rest then Some an
        else dup_named rest
  in
  (match dup_named !arms with
  | Some an -> spec01 sp ("duplicate arm #" ^ an ^ " in VariantSpec")
  | None -> ());
  let rec dup_tag = function
    | [] -> None
    | (_, t, _) :: rest ->
        if List.exists (fun (_, t2, _) -> t2 = t) rest then Some t
        else dup_tag rest
  in
  (match dup_tag !arms with
  | Some t -> spec01 sp ("duplicate arm tag " ^ string_of_int t)
  | None -> ());
  List.iter
    (fun (an, _, fs) ->
      let rec dupf = function
        | [] -> None
        | (fn, _) :: rest ->
            if List.exists (fun (o, _) -> o = fn) rest then Some fn
            else dupf rest
      in
      match dupf fs with
      | Some fn ->
          spec01 sp (Printf.sprintf "duplicate field #%s in arm #%s" fn an)
      | None -> ())
    !arms;
  SVariant { sv_name = name; sv_arms = !arms }

and eval_opaque code sp msgs =
  let name =
    match msgs with
    | ("named:", [ n ], _) :: _ -> sym_arg code n
    | _ -> spec01 sp "OpaqueSpec needs named: #Name"
  in
  spec_name_check sp "opaque spec" name;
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
    | SPrim ("BLS" | "BlsG1" | "BlsG2") ->
        refuse "TALK-E-CODEC" sp "BLS types are refused in Data positions"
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
  ck_registry : (string * spec_ty) list;
  ck_purposes : (string * string, Cabol_kernel.Script_context.purpose option)
    Hashtbl.t;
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

type ictx = {
  ic_class : string;
  ic_purpose : Cabol_kernel.Script_context.purpose option;
  (* Monotone: true only for direct statement-position ifTrue:/ifFalse:/
     ifTrue:ifFalse: blocks in an entry method. Once false (collection,
     and:, caseOf:, expression position, inside any block), nested
     blocks never re-enable it. *)
  ic_can_return : bool;
  ic_in_block : bool;
  ic_entry : bool;
  ic_sel : string;
  (* Ephemeral: this very expr node is a direct method-body statement
     (set by infer_stmts, consumed by the ESend/EAssign arms). *)
  ic_stmt_if : bool;
  ic_assign_ok : bool;
  ic_temps : string list;
  ic_params_ro : string list;
}

let clear_stmt_flags ctx =
  { ctx with ic_stmt_if = false; ic_assign_ok = false }

let type_error code sp msg = refuse code sp msg

let lookup_var env sp name =
  match List.assoc_opt name env with
  | Some t -> t
  | None ->
      type_error "TALK-E-TYPE01" sp
        ("unbound variable or unknown method receiver '" ^ name ^ "'")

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

let expect_arg_compat sp want got what =
  if not (compat want got) then
    refuse_ex "TALK-E-TYPE01" sp
      (Printf.sprintf "%s: expected %s, found %s" what
         (string_of_ty want) (string_of_ty got))
      ~help:(Printf.sprintf "expected %s, found %s; convert the argument explicitly"
               (string_of_ty want) (string_of_ty got))

let is_block_lit e = match e.e_node with EBlockLit _ -> true | _ -> false

let block_parts sp = function
  | EBlockLit blk -> blk
  | _ -> refuse "TALK-E-TYPE01" sp "expected a block [ ... ] literal"

let assign_target_ty ck ctx env sp name rhs_ty =
  ignore ck;
  if List.mem name ctx.ic_params_ro then
    type_error "TALK-E-TYPE01" sp
      (Printf.sprintf
         "cannot assign to parameter/instance variable '%s' (read-only)" name);
  match List.assoc_opt name env with
  | Some cur ->
      expect_arg_compat sp cur rhs_ty "assignment";
      if cur = TyAny then rhs_ty else cur
  | None ->
      if List.mem name ctx.ic_temps then rhs_ty
      else lookup_var env sp name

let rec infer_block ck ctx env blk binder_tys can_return =
  List.iter
    (fun n ->
      if is_reserved n then
        type_error "TALK-E-RESERVED" blk.blk_span
          (Printf.sprintf "block parameter '%s' uses a reserved prefix" n))
    blk.blk_params;
  let param_tys =
    List.map2 (fun _ bt -> bt) blk.blk_params binder_tys
  in
  let env' =
    List.fold_left2 (fun acc n t -> (n, t) :: acc) env blk.blk_params param_tys
  in
  let ctx' =
    { ctx with
      ic_in_block = true;
      ic_can_return = can_return;
      ic_stmt_if = false;
      ic_assign_ok = false }
  in
  let (result, _) = infer_stmts ck ctx' env' blk.blk_body in
  result

and infer_stmts ck ctx env stmts =
  let rec go env = function
    | [] -> (TyAny, env)
    | { e_node = EAssign (name, rhs); e_span = sp; _ } :: rest ->
        let rhs_ty = infer_expr ck (clear_stmt_flags ctx) env rhs in
        (match rhs_ty with
        | TyBlock _ ->
            type_error "TALK-E-BLK01" sp
              "blocks may not be stored in temporaries (block escape)"
        | _ -> ());
        (if ctx.ic_in_block then
           type_error "TALK-E-BLK03" sp
             "':=' writes to outer bindings inside blocks are banned (TALK-E-BLK03)");
        let new_ty = assign_target_ty ck ctx env sp name rhs_ty in
        let env' = (name, new_ty) :: env in
        (match rest with
        | [] -> (new_ty, env')
        | _ -> go env' rest)
    | ({ e_node = EReturn _; e_span = rsp; _ } as s) :: ((_ :: _) as _rest) ->
        ignore (infer_stmt ck ctx env s);
        type_error "TALK-E-TYPE01" rsp
          "unreachable statement(s) after '^' (TALK-E-TYPE01)" 
    | s :: rest ->
        let sty = infer_stmt ck ctx env s in
        (match rest with [] -> (sty, env) | _ -> go env rest)
  in
  go env stmts

and infer_stmt ck ctx env s =
  let is_if_send =
    match s.e_node with
    | ESend { sel = ("ifTrue:" | "ifFalse:" | "ifTrue:ifFalse:"); _ } -> true
    | _ -> false
  in
  let ctx' =
    { ctx with
      ic_assign_ok = true;
      ic_stmt_if = is_if_send && not ctx.ic_in_block }
  in
  infer_expr ck ctx' env s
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
      let result = infer_block ck ctx env blk binder_tys false in
      TyBlock (binder_tys, result)
  | EArrayLit xs ->
      List.iter
        (fun x -> ignore (infer_expr ck (clear_stmt_flags ctx) env x)) xs;
      TyList TyAny
  | EAssign (name, rhs) ->
      if ctx.ic_in_block then
        type_error "TALK-E-BLK03" e.e_span
          "':=' writes inside blocks are banned (TALK-E-BLK03)";
      if not ctx.ic_assign_ok then
        type_error "TALK-E-TYPE01" e.e_span
          "assignment in expression position is refused; use a statement assignment (TALK-E-TYPE01)";
      let rhs_ty = infer_expr ck (clear_stmt_flags ctx) env rhs in
      (match rhs_ty with
      | TyBlock _ ->
          type_error "TALK-E-BLK01" e.e_span
            "blocks may not be stored in temporaries (block escape)"
      | _ -> ());
      assign_target_ty ck ctx env e.e_span name rhs_ty
  | EReturn inner ->
      let t = infer_expr ck (clear_stmt_flags ctx) env inner in
      (match t with
      | TyBlock _ ->
          type_error "TALK-E-BLK01" e.e_span
            "blocks may not be returned from methods (block escape)"
      | _ -> ());
      if ctx.ic_can_return then begin
        if not ctx.ic_entry then
          type_error "TALK-E-BLK02" e.e_span
            "'^' in a block is confined to validator entry methods (TALK-E-BLK02)";
        if not (compat t bool_ty) then
          type_error "TALK-E-TYPE01" e.e_span
            "'^' result in an entry if-block must answer Boolean (the entry return class)"
      end
      else if ctx.ic_in_block then
        type_error "TALK-E-BLK02" e.e_span
          "'^' inside a collection/and/case or expression-position block is banned (TALK-E-BLK02)";
      t
  | ESend { recv; sel; args } ->
      let was_stmt_if = ctx.ic_stmt_if in
      let ctx' = clear_stmt_flags ctx in
      let recv_ty = infer_expr ck ctx' env recv in
      infer_send_on ck { ctx' with ic_stmt_if = was_stmt_if } env recv recv_ty
        sel args e.e_span
  | ECascade { recv; first_sel; first_args; rest } ->
      let ctx' = clear_stmt_flags ctx in
      let recv_ty = infer_expr ck ctx' env recv in
      let result = ref recv_ty in
      let msgs =
        (if first_sel = "" then [] else [ (first_sel, first_args, e.e_span) ])
        @ rest
      in
      List.iter
        (fun (sel, args, msp) ->
          result := infer_send_on ck ctx' env recv recv_ty sel args msp)
        msgs;
      !result

and infer_send ck ctx env recv sel args sp =
  let recv_ty = infer_expr ck ctx env recv in
  infer_send_on ck ctx env recv recv_ty sel args sp

and block_arg ck ctx env _sp binder_tys can_return arg =
  let blk = block_parts arg.e_span arg.e_node in
  if List.length blk.blk_params <> List.length binder_tys then
    type_error "TALK-E-TYPE01" arg.e_span
      (Printf.sprintf
         "block arity mismatch: expected %d parameter(s), found %d"
         (List.length binder_tys) (List.length blk.blk_params));
  infer_block ck ctx env blk binder_tys can_return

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
  let stmt_if = ctx.ic_stmt_if in
  let ctx = clear_stmt_flags ctx in
  let can_if = stmt_if && ctx.ic_entry && not ctx.ic_in_block in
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
  let is_mult = List.mem sel [ "*"; "//"; "\\\\"; "/" ] in
  let is_add = List.mem sel [ "+"; "-" ] in
  if (is_mult || is_add) && !(ck.ck_phase) = `Check then
    (match recv.e_node with
    | ESend { sel = rsel; _ } ->
        let rcl = List.mem rsel [ "+"; "-" ] in
        let rmu = List.mem rsel [ "*"; "//"; "\\\\"; "/" ] in
        if ((is_mult && rcl) || (is_add && rmu)) && not recv.e_paren then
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
            match pat.e_node with
            | ESym s -> s
            | EVar s -> s
            | EBlockLit blk -> (
                match blk.blk_body with
                | [ { e_node = ESym s; _ } ] -> s
                | [ { e_node = EVar s; _ } ] -> s
                | _ ->
                    type_error "TALK-E-TYPE01" pat.e_span
                      "caseOf: arm pattern must be #ArmName or [ #ArmName ]")
            | _ ->
                (* Fall back to the shared block-parts validation so
                   diagnostics for exotic patterns stay precise. *)
                let blk = block_parts pat.e_span pat.e_node in
                (match blk.blk_body with
                | [ { e_node = ESym s; _ } ] -> s
                | _ ->
                    type_error "TALK-E-TYPE01" pat.e_span
                      "caseOf: arm pattern must be #ArmName or [ #ArmName ]")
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
          let bt = block_arg ck ctx env sp binder_tys false body in
          (match acc with
          | None -> Some bt
          | Some prev ->
              if not (compat prev bt) then
                type_error "TALK-E-TYPE02" sp
                  "caseOf: arms must have identical concrete class (TALK-E-TYPE02)";
              Some (join_ty prev bt)))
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
    let bt = block_arg ck ctx env sp [] false (List.hd args) in
    if not (is_bool_ty bt) then
      type_error "TALK-E-TYPE01" sp (sel ^ " block must answer Boolean");
    bool_ty
  end
  else if sel = "ifTrue:ifFalse:" then begin
    arity sp sel 2 (List.length args);
    if not (is_bool_ty recv_ty) then
      type_error "TALK-E-TYPE01" sp "ifTrue:ifFalse: receiver must be Boolean";
    let t1 = block_arg ck ctx env sp [] can_if (List.nth args 0) in
    let t2 = block_arg ck ctx env sp [] can_if (List.nth args 1) in
    if not (compat t1 t2) then
      type_error "TALK-E-TYPE02" sp
        "ifTrue:ifFalse: branches must have identical concrete class (TALK-E-TYPE02)";
    join_ty t1 t2
  end
  else if sel = "ifTrue:" || sel = "ifFalse:" then begin
    arity sp sel 1 (List.length args);
    if not (is_bool_ty recv_ty) then
      type_error "TALK-E-TYPE01" sp (sel ^ " receiver must be Boolean");
    block_arg ck ctx env sp [] can_if (List.hd args)
  end
  else if sel = "yourself" then begin
    arity sp sel 0 (List.length args);
    recv_ty
  end
  else if
    (sel = "key" || sel = "first" || sel = "value" || sel = "second")
    && (match recv_ty with TyTuple _ -> true | _ -> false)
  then begin
    arity sp sel 0 (List.length args);
    (match recv_ty, sel with
    | TyTuple [ k; _ ], ("key" | "first") -> k
    | TyTuple [ _; v ], ("value" | "second") -> v
    | _ ->
        unknown_sel_for sel "Tuple" [ "key"; "first"; "value"; "second" ] sp)
  end
  else if sel = "value" && (match recv_ty with TyBlock _ -> true | _ -> false) then begin
    match recv_ty with
    | TyBlock (params, result) ->
        arity sp sel (List.length params) (List.length args);
        let _ = arg_tys ck ctx env args in
        result
    | _ -> assert false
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
      | None -> unknown_selector ck cls sel sp)
  | None -> infer_send_general2 ck ctx env recv recv_ty sel args sp)

and unknown_sel_for sel receiver legal sp =
  let msg, help = suggest ~kind:"selector" ~name:sel legal in
  let help = match help with Some h -> Some h
    | None -> Some (Printf.sprintf "legal selectors: %s" (String.concat ", " legal)) in
  refuse_ex "TALK-E-SEL01" sp
    (Printf.sprintf "%s for %s" msg receiver) ?help

and unknown_selector ck cls sel sp =
  let legal =
    Hashtbl.fold (fun (c, s) _ acc -> if c = cls then s :: acc else acc)
      ck.ck_methods [] in
  let msg, help = suggest ~kind:"selector" ~name:sel legal in
  let help = match help with Some h -> Some h
    | None -> Some (Printf.sprintf "receiver class %s has no selectors" cls) in
  refuse_ex "TALK-E-SEL01" sp msg ?help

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
      let cached_params = Hashtbl.find_opt ck.ck_param_tys key in
      let cached_return = Hashtbl.find_opt ck.ck_returns key in
      let recorded_purpose = Hashtbl.find_opt ck.ck_purposes key in
      let purpose_changed =
        match recorded_purpose, ctx.ic_purpose with
        | Some (Some p1), Some p2 -> p1 <> p2
        | _ -> false
      in
      let any_refined =
        match cached_params with
        | None -> false
        | Some ps ->
            List.exists2 (fun pp a -> pp = TyAny && a <> TyAny) ps ats
      in
      if cached_return <> None && not (any_refined || purpose_changed) then
        cached_return
      else begin
        (* Specialize per call site: never keep a TyAny (declaration
           order) inference when concrete argument types are known. *)
        if any_refined || purpose_changed then begin
          Hashtbl.replace ck.ck_param_tys key ats;
          Hashtbl.remove ck.ck_returns key
        end;
        let t = infer_method ck ctx.ic_purpose m in
        Some t
      end

and infer_send_general2 ck ctx env recv recv_ty sel args sp =
  (* ----- collections ----- *)
  (match recv_ty with
  | TyList elem ->
      let block1 () = block_arg ck ctx env sp [ elem ] false (List.hd args) in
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
            block_arg ck ctx env sp [ elem ] false (List.nth args 0)
          in
          if not (is_bool_ty bt) then
            type_error "TALK-E-TYPE01" sp "detect: block must answer Boolean";
          let nt = block_arg ck ctx env sp [] false (List.nth args 1) in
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
            block_arg ck ctx env sp [ init_ty; elem ] false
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
          (match init_ty with
          | TyBlock _ ->
              type_error "TALK-E-BLK01" sp "inject:into: init may not be a block"
          | _ -> ());
          let bt =
            block_arg ck ctx env sp [ init_ty; TyTuple [ k; v ] ] false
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
          let t1 = block_arg ck ctx env sp [ elem ] false (List.nth args 0) in
          let t2 = block_arg ck ctx env sp [] false (List.nth args 1) in
          if not (compat t1 t2) then
            type_error "TALK-E-TYPE02" sp
              "ifSome:ifNone: branches must have identical concrete class";
          join_ty t1 t2
      | "ifNone:" ->
          arity sp sel 1 (List.length args);
          let t = block_arg ck ctx env sp [] false (List.hd args) in
          if not (compat elem t) then
            type_error "TALK-E-TYPE02" sp
              "ifNone: result must match element class";
          elem
      | "isNil" -> arity sp sel 0 (List.length args); bool_ty
      | "isNotNil" -> arity sp sel 0 (List.length args); bool_ty
      | _ -> infer_record_or_prim ck ctx env recv recv_ty sel args sp)
  | TyTuple [ k; v ] ->
      (* N8: =/~= on tuples go through the generic comparison path;
         key/first/value/second are the only arity-0 selectors. *)
      if sel = "=" || sel = "~=" then
        infer_prim_or_binary ck ctx env recv recv_ty sel args sp
      else begin
        arity sp sel 0 (List.length args);
        (match sel with
        | "key" | "first" -> k
        | "value" | "second" -> v
        | _ ->
            unknown_sel_for sel "Tuple" [ "key"; "first"; "value"; "second" ] sp)
      end
  | _ -> infer_record_or_prim ck ctx env recv recv_ty sel args sp)

and infer_record_or_prim ck ctx env recv recv_ty sel args sp =
  (* ----- record field access ----- *)
  (match recv_ty with
  | TyRecord { tr_fields; tr_name; _ } when args = [] ->
      (match List.assoc_opt sel tr_fields with
      | Some t -> t
      | None ->
          unknown_sel_for sel (tr_name ^ " record") (List.map fst tr_fields) sp)
  | TyVariant { tv_arms; tv_name } when args = [] ->
      ignore tv_arms;
      type_error "TALK-E-TYPE01" sp
        (Printf.sprintf
           "variant %s fields are only accessible inside caseOf: arms (got %s)"
           tv_name sel)
  | _ -> infer_prim_or_binary ck ctx env recv recv_ty sel args sp)

and infer_prim_or_binary ck ctx env recv recv_ty sel args sp =
  (* ----- binary operators (Smalltalk-80: one precedence, left-to-right) ----- *)
  let arith = [ "+"; "-"; "*"; "//"; "\\\\"; "/" ] in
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
          unknown_sel_for sel "Tx"
            [ "signatories"; "outputs"; "inputs"; "refInputs"; "mint";
              "mintFlattened"; "validityRange"; "fee"; "txId"; "signedBy:";
              "includesSigner:"; "checkSigner:"; "checkPaidTo:atLeast:";
              "paidTo:atLeast:"; "checkPaidToScript:atLeast:";
              "paidLovelaceTo:"; "paidLovelaceToScript:";
              "checkStartsAtOrAfter:"; "checkStartsStrictlyAfter:";
              "checkEndsStrictlyBefore:"; "checkEndsAtOrBefore:";
              "checkContinuingDatum:"; "continuesWith:"; "checkContinuing:";
              "mintAt:token:"; "mintQty:token:" ] sp)
  | TyPrim "TxOut" ->
      (match sel with
      | "lovelace" -> arity sp sel 0 (List.length args); int_ty
      | "paysPkh:" -> arg_expect sel [ pkh ]; bool_ty
      | "paysScript:" -> arg_expect sel [ scripth ]; bool_ty
      | "hasInlineDatum" -> arity sp sel 0 (List.length args); bool_ty
      | "inlineDatum" -> arity sp sel 0 (List.length args); opaque_ty
      | "paymentPkh" -> arity sp sel 0 (List.length args); pkh
      | "value" -> arity sp sel 0 (List.length args); prim "Value"
      | "scriptHash" -> arity sp sel 0 (List.length args); scripth
      | "assetAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | "qtyAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | _ ->
          unknown_sel_for sel "TxOut"
            [ "lovelace"; "paysPkh:"; "paysScript:"; "hasInlineDatum";
              "inlineDatum"; "paymentPkh"; "value"; "scriptHash";
              "assetAt:token:"; "qtyAt:token:" ] sp)
  | TyPrim "TxIn" ->
      (match sel with
      | "out" -> arity sp sel 0 (List.length args); prim "TxOut"
      | "lovelace" -> arity sp sel 0 (List.length args); int_ty
      | _ ->
          unknown_sel_for sel "TxIn" [ "out"; "lovelace" ] sp)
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
          unknown_sel_for sel "ValidityRange"
            [ "startsAtOrAfter:"; "startsStrictlyAfter:";
              "endsStrictlyBefore:"; "endsAtOrBefore:" ] sp)
  | TyPrim "Value" ->
      (match sel with
      | "lovelace" -> arity sp sel 0 (List.length args); int_ty
      | "qtyAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | "assetAt:token:" -> arg_expect sel [ policy; asset ]; int_ty
      | _ ->
          unknown_sel_for sel "Value"
            [ "lovelace"; "qtyAt:token:"; "assetAt:token:" ] sp)
  | TyPrim "OpaqueData" ->
      (match sel with
      | "decodeAs:" ->
          arity sp sel 1 (List.length args);
          (match List.hd args with
          | { e_node = ESym name; e_span = asp; _ } ->
              (match List.assoc_opt name ck.ck_registry with
              | None ->
                  type_error "TALK-E-CODEC" asp
                    ("decodeAs: unknown spec #" ^ name)
              | Some sty -> expand_spec ~sp:asp ck.ck_registry sty)
          | a ->
              type_error "TALK-E-TYPE01" a.e_span
                "decodeAs: needs a #SpecName symbol")
      | _ -> infer_prim_fallback ck ctx env recv recv_ty sel args sp)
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
      | "blake2b224" -> arity sp sel 0 (List.length args); prim "Bytes"
      | "blake2b256" -> arity sp sel 0 (List.length args); prim "Bytes"
      | "sha256" -> arity sp sel 0 (List.length args); prim "Bytes"
      | "sha3_256" -> arity sp sel 0 (List.length args); prim "Bytes"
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
      | None -> unknown_selector ck cls sel sp)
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
      unknown_selector ck what sel sp)

and infer_method ck caller_purpose m =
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
      (* Temps are NOT pre-seeded: read-before-assign is an error. *)
      let env0 =
        List.fold_left2 (fun acc n t -> (n, t) :: acc) ivar_env m.m_params
          param_tys
      in
      let entry = entry_purpose_of_selector m.m_selector <> None in
      let eff_purpose =
        match entry_purpose_of_selector m.m_selector with
        | Some p -> Some p
        | None ->
            (match caller_purpose with
            | Some _ as cp -> cp
            | None -> class_purpose ck m.m_class)
      in
      let ivar_names = List.map fst (all_ivars ck m.m_class) in
      let ctx =
        { ic_class = m.m_class;
          ic_purpose = eff_purpose;
          ic_can_return = false;
          ic_in_block = false;
          ic_entry = entry;
          ic_sel = m.m_selector;
          ic_stmt_if = false;
          ic_assign_ok = false;
          ic_temps = m.m_temps;
          ic_params_ro = m.m_params @ ivar_names }
      in
      let (result, _) =
        (try infer_stmts ck ctx env0 m.m_body
         with Refuse (_, _, _, _, _) as e ->
           Hashtbl.remove ck.ck_inferring key; raise e)
      in
      (match result with
      | TyBlock _ ->
          Hashtbl.remove ck.ck_inferring key;
          type_error "TALK-E-BLK01" m.m_span
            "blocks may not escape as a method result (TALK-E-BLK01)"
      | _ -> ());
      Hashtbl.remove ck.ck_inferring key;
      Hashtbl.replace ck.ck_returns key result;
      Hashtbl.replace ck.ck_purposes key eff_purpose;
      result

(* Public inference used by lowering: re-derive a type under a
   caller-supplied nominal environment in [ck]'s class context. *)
let infer_in ck ~cls ~purpose ~entry env e =
  let ctx =
    { ic_class = cls;
      ic_purpose = purpose;
      ic_can_return = false;
      ic_in_block = false;
      ic_entry = entry;
      ic_sel = "";
      ic_stmt_if = false;
      ic_assign_ok = false;
      ic_temps = [];
      ic_params_ro = [] }
  in
  infer_expr ck ctx env e

(* ---------------- program checking ---------------- *)

let diag_of_code ?help ?related code sp msg =
  let origin =
    match code with
    | "TALK-E-PARSE01" | "TALK-E-PARSE02" | "TALK-E-LEX" -> D.Parser
    | "TALK-E-SPEC01" | "TALK-E-CODEC" | "TALK-E-RESERVED" | "TALK-E-CLS01"
    | "TALK-E-PRO01" -> D.Resolver
    | _ -> D.Typing
  in
  D.error ~code ~message:msg ~primary:sp ?help ?related ~origin
    ~language_id:"adatalk" ()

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


let check_program prog =
  let diags = ref [] in
  let add code sp msg = diags := diag_of_code code sp msg :: !diags in
  let add_refuse (code, sp, msg, help, related) =
    diags := diag_of_code ?help ~related code sp msg :: !diags in
  (* classes *)
  let class_tbl : (string * class_def) list ref = ref [] in
  List.iter
    (fun proto ->
      reserved_check diags proto.p_name proto.p_span "protocol")
    prog.prog_protocols;
  List.iter
    (fun c ->
      reserved_check diags c.c_name c.c_span "class";
      if not (is_ident_name c.c_name) then
        add "TALK-E-CLS01" c.c_span
          ("class name '" ^ c.c_name ^ "' is not a plain identifier");
      List.iter
        (fun v ->
          reserved_check diags v c.c_span "instance variable";
          if not (is_ident_name v) then
            add "TALK-E-CLS01" c.c_span
              ("instance variable '" ^ v ^ "' is not a plain identifier"))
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
            ("inheritance cycle through #" ^ cur)
        else
          (match List.assoc_opt cur !class_tbl with
          | None -> ()
          | Some cc -> walk (cur :: seen) cc.c_super)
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
                 registry := (name, sty) :: !registry;
                 if m.m_selector = "datumSpec" then datum_spec := Some (m, sty);
                 if m.m_selector = "redeemerSpec" then
                   redeemer_spec := Some (m, sty)
               end
             with
            | Refuse (code, sp, msg, help, related) -> add_refuse (code, sp, msg, help, related))
      end)
    (all_methods prog);
  let expand_for (m, sty) =
    try Some (expand_spec ~sp:m.m_span !registry sty)
    with Refuse (code, sp, msg, help, related) -> add_refuse (code, sp, msg, help, related); None
  in
  let datum_ty =
    match !datum_spec with None -> None | Some ds -> expand_for ds
  in
  let redeemer_ty =
    match !redeemer_spec with None -> None | Some ds -> expand_for ds
  in
  let scalar_whitelist =
    [ "Pkh"; "ScriptHash"; "PolicyId"; "Hash32"; "AssetName"; "Bytes";
      "String"; "Integer"; "Lovelace"; "Bps"; "PosixTime"; "Boolean" ]
  in
  let params_checked : (string * ty * span) list =
    let seen_names = ref [] in
    List.filter_map
      (fun (n, sty, sp) ->
        reserved_check diags n sp "parameter";
        let finite =
          if not (is_ident_name n) then begin
            add "TALK-E-PARAM01" sp
              (Printf.sprintf
                 "script parameter '%s' is not a plain ASCII identifier" n);
            false
          end
          else if List.mem n !seen_names then begin
            add "TALK-E-PARAM01" sp
              (Printf.sprintf "duplicate script parameter '%s'" n);
            false
          end
          else begin
            seen_names := n :: !seen_names;
            true
          end
        in
        if not finite then None
        else
          (* N7: only whitelisted SPrim scalars pass; every other spec
             (SRef, SOpaque/OpaqueSpec, records, containers) is refused. *)
          (match sty with
          | SPrim pn ->
              if List.mem pn scalar_whitelist then
                (try Some (n, expand_spec ~sp !registry sty, sp)
                 with Refuse (code, sp, msg, help, related) -> add_refuse (code, sp, msg, help, related); None)
              else begin
                add "TALK-E-PARAM01" sp
                  (Printf.sprintf
                     "script parameter '%s' type #%s is not a scalar SUB-PARAM-1 type" n pn);
                None
              end
          | _ ->
              add "TALK-E-PARAM01" sp
                (Printf.sprintf
                   "script parameter '%s' must be a scalar SUB-PARAM-1 type (non-scalar SUB-PARAM-1 params are refused)" n);
              None))
      !params_list
  in
  List.iter
    (fun (cls, c) ->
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
        c.c_uses)
    !class_tbl;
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
      ck_phase = ref `Check;
      ck_registry = !registry;
      ck_purposes = Hashtbl.create 32 }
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
  (* Infer entry methods first so helpers specialize per concrete
     call-site types, then every remaining method. Spec methods are
     closed literals and excluded. *)
  let is_entry_key m =
    List.exists
      (fun (em, _) -> em.m_selector = m.m_selector && em.m_class = m.m_class)
      entries
  in
  let infer_order =
    List.map fst entries
    @ List.filter (fun m -> not (is_entry_key m)) (all_methods prog)
  in
  List.iter
    (fun m ->
      if not (is_spec_method m) then
        (try
           let result =
             infer_method ck
               (match entry_purpose_of_selector m.m_selector with
               | Some p -> Some p
               | None -> None)
               m
           in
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
        | Refuse (code, sp, msg, help, related) -> add_refuse (code, sp, msg, help, related)
        | Invalid_argument msg ->
            add "TALK-E-TYPE01" m.m_span ("arity mismatch: " ^ msg)))
    infer_order;
  let all_diags = List.rev !diags @ !(ck.ck_warns) in
  (all_diags, if D.has_error all_diags then None else Some ck)

let check_source ~path source =
  try
    let prog = Adatalk_parse.parse_source ~path source in
    check_program prog
  with
  | Failure _msg ->
      ( [ D.error ~code:"TALK-E-INTERNAL"
            ~message:"internal checker failure (please report)"
            ~primary:(dummy_span ~path) ~origin:D.Typing
            ~help:"this is a compiler bug, not a source error — please report it"
            ~language_id:"adatalk" () ],
        None )
  | Refuse (code, sp, msg, help, related) ->
      let origin =
        if code = "TALK-E-LEX" || code = "TALK-E-PARSE01" then D.Parser
        else D.Typing
      in
      ( [ D.error ~code ~message:msg ~primary:sp ?help ~related ~origin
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
