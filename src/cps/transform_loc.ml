(** CPS transformation with source location tracking *)

open Cabol_common
open Cabol_common.Ast
open Cps_ast
open Cps_ast_loc

type context = {
  (* Variable mappings *)
  vars : (identifier * var) list;
  (* Current continuation *)
  cont : cont option;
  (* Data record field mappings with positions *)
  datum_fields : (identifier * int) list; (* field name -> position *)
  redeemer_fields : (identifier * int) list;
  context_fields : (identifier * int) list;
  (* Actual parameter names from LINKAGE SECTION *)
  datum_param_name : string option;
  redeemer_param_name : string option;
  context_param_name : string option;
}

let empty_context =
  {
    vars = [];
    cont = None;
    datum_fields = [];
    redeemer_fields = [];
    context_fields = [];
    datum_param_name = None;
    redeemer_param_name = None;
    context_param_name = None;
  }

(** Look up a variable in context *)
let lookup_var ctx id =
  try List.assoc id ctx.vars
  with Not_found -> id (* Use original name if not mapped *)

(** Create source info from AST node *)
let source_info_of_node_opt name context node =
  let loc = node.loc in
  Some (source_info_of_loc ~name ~context loc)

(** Create source info from AST node with context *)
let source_info_of_node ~context node =
  let loc = node.loc in
  Some (source_info_of_loc ~context:(Some context) loc)

(** Transform an identifier with location tracking *)
let transform_identifier ctx id_node =
  let id = id_node.node in
  let source = source_info_of_node_opt (Some id) None id_node in
  (* Check if this is a field access *)
  try
    let _ = List.assoc id ctx.datum_fields in
    let param_name = Option.value ctx.datum_param_name ~default:"datum" in
    mk_loc ?source (TSelect (mk_loc (TVar param_name), id))
  with Not_found -> (
    try
      let _ = List.assoc id ctx.redeemer_fields in
      let param_name = Option.value ctx.redeemer_param_name ~default:"redeemer" in
      mk_loc ?source (TSelect (mk_loc (TVar param_name), id))
    with Not_found -> (
      try
        let _ = List.assoc id ctx.context_fields in
        let param_name = Option.value ctx.context_param_name ~default:"scriptContext" in
        mk_loc ?source (TSelect (mk_loc (TVar param_name), id))
      with Not_found ->
        (* Regular variable *)
        mk_loc ?source (TVar (lookup_var ctx id))))

(** Forward declaration for mutual recursion *)
let rec transform_operand ctx op =
  let source = source_info_of_node ~context:"operand" op in
  match op.node with
  | OpLiteral lit -> mk_loc ?source (transform_literal lit)
  | OpIdentifier id -> transform_identifier ctx id
  | OpArithmetic expr -> transform_arith_expr ctx expr
  | OpFunctionCall (fname, args) -> transform_function_call ctx source fname args
  | OpQualified (field, record) -> transform_qualified ctx source field record
  | OpQualifiedMulti (field, records) -> transform_qualified_multi ctx source field records
  | OpQualifiedArray (field, record, indices) -> transform_qualified_array ctx source field record indices
  | OpArrayAccess (arr, indices) -> transform_array_access ctx source arr indices

and transform_literal lit =
  match lit.node with
  | LitString s -> TValue (VString s)
  | LitNumber n -> TValue (VInt n)
  | LitTrue -> TValue (VBool true)
  | LitFalse -> TValue (VBool false)

and transform_function_call ctx source fname args =
  let arg_terms = List.map (transform_operand ctx) args in
  let k = fresh_cont fname in
  let primop = match fname with
    | "SHA2-256" | "SHA2_256" -> Some PSha256
    | "SHA3-256" | "SHA3_256" -> Some PSha3_256
    | "BLAKE2B-256" | "BLAKE2B_256" -> Some PBlake2b_256
    | "VERIFY-ED25519" | "VERIFY_ED25519" -> Some PVerifyEd25519Signature
    | "APPEND-BYTESTRING" | "APPEND_BYTESTRING" -> Some PAppendByteString
    | "SLICE-BYTESTRING" | "SLICE_BYTESTRING" -> Some PSliceByteString
    | "LENGTH-BYTESTRING" | "LENGTH_BYTESTRING" -> Some PLengthOfByteString
    | "EQ-BYTESTRING" | "EQ_BYTESTRING" -> Some PEqualsByteString
    | "LT-BYTESTRING" | "LT_BYTESTRING" -> Some PLessThanByteString
    | _ -> None
  in
  match primop with
  | Some op -> mk_loc ?source (TPrimApp (op, arg_terms, k))
  | None -> mk_loc ?source (TApp (mk_loc (TValue (VBuiltin fname)), arg_terms))

and transform_qualified ctx source field record =
  mk_loc ?source (TSelect (transform_identifier ctx record, field))

and transform_qualified_multi ctx source field records =
  let rec build_nested_select = function
    | [] -> failwith "Empty qualifier list"
    | [ record ] -> transform_identifier ctx record
    | record :: rest -> mk_loc (TSelect (build_nested_select rest, record))
  in
  mk_loc ?source (TSelect (build_nested_select (List.rev records), field))

and transform_qualified_array ctx source field record indices =
  let field_term = mk_loc (TSelect (transform_identifier ctx record, field)) in
  List.fold_left
    (fun acc_term idx ->
      let k = fresh_cont "array" in
      let idx_term = transform_operand ctx idx in
      mk_loc ?source (TPrimApp (PListNth, [ acc_term; idx_term ], k)))
    field_term indices

and transform_array_access ctx source arr indices =
  let arr_term = transform_identifier ctx arr in
  let rec generate_list_access list_term idx =
    match idx.node with
    | OpLiteral { node = LitNumber n; _ } ->
        (* For literal indices, generate nested tail/head operations *)
        let rec apply_tails n term =
          if n = 0 then
            let k = fresh_cont "head" in
            let result = fresh_var "elem" in
            mk_loc (TLetCont
              ( k,
                [ result ],
                mk_loc (TVar result),
                mk_loc (TPrimApp (PHeadList, [ term ], k)) ))
          else
            let k_tail = fresh_cont "tail" in
            let tail_result = fresh_var "tail" in
            mk_loc (TLetCont
              ( k_tail,
                [ tail_result ],
                apply_tails (n - 1) (mk_loc (TVar tail_result)),
                mk_loc (TPrimApp (PTailList, [ term ], k_tail)) ))
        in
        apply_tails n list_term
    | _ ->
        (* For dynamic indices, use PListNth *)
        let k = fresh_cont "nth" in
        let result = fresh_var "elem" in
        let idx_term = transform_operand ctx idx in
        mk_loc (TLetCont
          ( k,
            [ result ],
            mk_loc (TVar result),
            mk_loc (TPrimApp (PListNth, [ list_term; idx_term ], k)) ))
  in
  match indices with
  | [ idx ] -> generate_list_access arr_term idx
  | _ ->
      List.fold_left
        (fun acc_term idx -> generate_list_access acc_term idx)
        arr_term indices

(** Transform arithmetic operator *)
and transform_arith_op = function
  | Add -> PAdd
  | Subtract -> PSub
  | Multiply -> PMul
  | Divide -> PDiv

(** Transform arithmetic expression *)
and transform_arith_expr ctx expr =
  let source = source_info_of_node ~context:"arithmetic" expr in
  match expr.node with
  | AEOperand op -> transform_operand ctx op
  | AEBinary (left, op, right) ->
      let k = fresh_cont "arith" in
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let result_var = fresh_var "result" in
      (* Create source info specifically for the operator *)
      let op_name = match op with
        | Add -> "addInteger"
        | Subtract -> "subtractInteger"
        | Multiply -> "multiplyInteger"
        | Divide -> "divideInteger"
      in
      let op_source = match source with
        | Some src -> Some { src with original_name = Some op_name }
        | None -> None
      in
      mk_loc ?source (TLetCont
        ( k,
          [ result_var ],
          mk_loc (TVar result_var),
          mk_loc (TLet
            ( x,
              transform_arith_expr ctx left,
              mk_loc (TLet
                ( y,
                  transform_arith_expr ctx right,
                  mk_loc ?op_source (TPrimApp (transform_arith_op op, [ mk_loc (TVar x); mk_loc (TVar y) ], k)) )) )) ))

(** Transform comparison operator *)
let transform_comp_op = function
  | Equal -> PEq
  | NotEqual -> PNeq
  | Greater -> PGt
  | GreaterOrEqual -> PGte
  | Less -> PLt
  | LessOrEqual -> PLte

(** Transform condition *)
let rec transform_condition ctx cond =
  let source = source_info_of_node ~context:"condition" cond in
  match cond.node with
  | CondComparison (left, op, right) ->
      let k = fresh_cont "cmp" in
      let result_var = fresh_var "cmp_result" in
      mk_loc ?source (TLetCont
        ( k,
          [ result_var ],
          mk_loc (TVar result_var),
          mk_loc (TPrimApp
            ( transform_comp_op op,
              [ transform_operand ctx left; transform_operand ctx right ],
              k )) ))
  | CondAnd (left, right) ->
      let left_term = transform_condition ctx left in
      let right_term = transform_condition ctx right in
      mk_loc ?source (TIf
        ( left_term,
          right_term,
          mk_loc (TValue (VBool false)) ))
  | CondOr (left, right) ->
      let left_term = transform_condition ctx left in
      let right_term = transform_condition ctx right in
      mk_loc ?source (TIf
        ( left_term,
          mk_loc (TValue (VBool true)),
          right_term ))
  | CondNot cond ->
      let cond_term = transform_condition ctx cond in
      mk_loc ?source (TIf
        ( cond_term,
          mk_loc (TValue (VBool false)),
          mk_loc (TValue (VBool true)) ))
  | CondValidRange (range_type, op) ->
      transform_valid_range ctx source range_type op
  | CondContains (elem, list) ->
      let elem_term = transform_operand ctx elem in
      let list_term = transform_operand ctx list in
      let k = fresh_cont "contains" in
      mk_loc ?source (TPrimApp (PListContains, [ elem_term; list_term ], k))

and transform_valid_range ctx source range_type op =
  let context_name = Option.value ctx.context_param_name ~default:"scriptContext" in
  let tx_info = mk_loc (TSelect (mk_loc (TVar context_name), "txInfo")) in
  let valid_range = mk_loc (TSelect (tx_info, "validRange")) in
  
  let time_term = transform_operand ctx op in
  let k = fresh_cont "validate" in
  
  match range_type with
  | ValidAfter ->
      mk_loc ?source (TPrimApp (PValidateTimeAfter, [ valid_range; time_term ], k))
  | ValidBefore ->
      mk_loc ?source (TPrimApp (PValidateTimeBefore, [ valid_range; time_term ], k))
  | ValidFrom ->
      let range_start = mk_loc (TSelect (valid_range, "from")) in
      mk_loc ?source (TPrimApp (PGte, [ range_start; time_term ], k))
  | ValidTo ->
      let range_end = mk_loc (TSelect (valid_range, "to")) in
      mk_loc ?source (TPrimApp (PLte, [ range_end; time_term ], k))

(** Transform statement *)
let rec transform_statement ctx stmt =
  let source = source_info_of_node ~context:"statement" stmt in
  match stmt.node with
  | StmtCompute (lhs, rhs) ->
      let var_name = lookup_var ctx lhs in
      let rhs_term = transform_arith_expr ctx rhs in
      let ctx' = { ctx with vars = (lhs, var_name) :: ctx.vars } in
      (ctx', mk_loc ?source (TLet (var_name, rhs_term, mk_loc (TValue VUnit))))
  
  | StmtMove (src, dst) ->
      let src_term = transform_operand ctx src in
      let dst_name = lookup_var ctx dst in
      let ctx' = { ctx with vars = (dst, dst_name) :: ctx.vars } in
      (ctx', mk_loc ?source (TLet (dst_name, src_term, mk_loc (TValue VUnit))))
  
  | StmtIf (cond, then_stmts, else_stmts) ->
      let cond_term = transform_condition ctx cond in
      let _, then_term = transform_statements ctx then_stmts in
      let _, else_term = transform_statements ctx else_stmts in
      (ctx, mk_loc ?source (TIf (cond_term, then_term, else_term)))
  
  | StmtValidate validation ->
      transform_validation ctx source validation
  
  | StmtReject msg ->
      (ctx, mk_loc ?source (TError msg))
  
  | StmtGoback ret_val ->
      let return_term = match ret_val with
        | Some op -> transform_operand ctx op
        | None -> failwith "GOBACK must have RETURNING clause"
      in
      (ctx, return_term)
  
  | StmtDisplay (op, _) ->
      let msg_term = transform_operand ctx op in
      let k = fresh_cont "trace" in
      let result = fresh_var "trace_result" in
      (ctx, mk_loc ?source (TLetCont
        ( k,
          [ result ],
          mk_loc (TValue VUnit),
          mk_loc (TPrimApp (PTrace, [ msg_term; mk_loc (TValue VUnit) ], k)) )))
  
  | StmtInspect (_, _) | StmtCall _ | StmtPerform _ ->
      failwith "Not implemented yet"

and transform_validation ctx source = function
  | ValidateSignature (key, msg, sig_) ->
      let key_term = transform_operand ctx key in
      let msg_term = transform_operand ctx msg in
      let sig_term = transform_operand ctx sig_ in
      let k = fresh_cont "validate" in
      let result = fresh_var "valid" in
      (ctx, mk_loc ?source (TLetCont
        ( k,
          [ result ],
          mk_loc (TIf
            ( mk_loc (TVar result),
              mk_loc (TValue VUnit),
              mk_loc (TError "Invalid signature") )),
          mk_loc (TPrimApp (PVerifyEd25519Signature, [ key_term; msg_term; sig_term ], k)) )))
  
  | ValidateTime (range_type, time) ->
      let context_name = Option.value ctx.context_param_name ~default:"scriptContext" in
      let valid_range = mk_loc (TSelect (mk_loc (TSelect (mk_loc (TVar context_name), "txInfo")), "validRange")) in
      let time_term = transform_operand ctx time in
      let k = fresh_cont "validate" in
      let result = fresh_var "valid" in
      let primop = match range_type with
        | TimeAfter -> PValidateTimeAfter
        | TimeBefore -> PValidateTimeBefore
      in
      (ctx, mk_loc ?source (TLetCont
        ( k,
          [ result ],
          mk_loc (TIf
            ( mk_loc (TVar result),
              mk_loc (TValue VUnit),
              mk_loc (TError "Time validation failed") )),
          mk_loc (TPrimApp (primop, [ valid_range; time_term ], k)) )))

and transform_statements ctx stmts =
  match stmts with
  | [] -> (ctx, mk_loc (TValue VUnit))
  | [ stmt ] -> transform_statement ctx stmt
  | stmt :: rest ->
      let ctx', stmt_term = transform_statement ctx stmt in
      let ctx'', rest_term = transform_statements ctx' rest in
      match stmt_term.node with
      | TValue VUnit -> (ctx'', rest_term)
      | TLet (x, e1, _) -> (ctx'', mk_loc (TLet (x, e1, rest_term)))
      | TLetCont (k, params, body, _) ->
          (ctx'', mk_loc (TLetCont (k, params, body, rest_term)))
      | _ ->
          let tmp = fresh_var "tmp" in
          (ctx'', mk_loc (TLet (tmp, stmt_term, rest_term)))

(** Extract field definitions from data items *)
let rec extract_fields prefix items =
  List.concat_map
    (fun item ->
      match item.node with
      | { name; data_type = Some _; _ } ->
          let field_name = if prefix = "" then name else prefix ^ "_" ^ name in
          [ field_name ]
      | { name; sub_items = Some subs; _ } ->
          let new_prefix = if prefix = "" then name else prefix ^ "_" ^ name in
          extract_fields new_prefix subs
      | _ -> [])
    items

(** Create field position mappings *)
let create_field_mappings items =
  let fields = extract_fields "" items in
  List.mapi (fun i field -> (field, i)) fields

(** Transform program *)
let transform_program prog =
  (* Reset fresh name counters *)
  reset_fresh_vars ();
  reset_fresh_conts ();

  (* Extract parameter information from linkage section *)
  let param_info =
    match prog.linkage_section with
    | None -> (None, None, None, [], [], [])
    | Some linkage ->
        if List.length linkage.records > 3 then
          failwith "LINKAGE SECTION can have at most 3 records";
        
        let get_nth n lst = try Some (List.nth lst n) with _ -> None in
        
        let datum_rec = get_nth 0 linkage.records in
        let redeemer_rec = get_nth 1 linkage.records in
        let context_rec = get_nth 2 linkage.records in
        
        let datum_name = Option.map (fun r -> r.name) datum_rec in
        let redeemer_name = Option.map (fun r -> r.name) redeemer_rec in
        let context_name = Option.map (fun r -> r.name) context_rec in
        
        let datum_fields =
          match datum_rec with
          | Some r -> create_field_mappings r.items
          | None -> []
        in
        let redeemer_fields =
          match redeemer_rec with
          | Some r -> create_field_mappings r.items
          | None -> []
        in
        let context_fields =
          match context_rec with
          | Some r -> create_field_mappings r.items
          | None -> []
        in
        
        (datum_name, redeemer_name, context_name, datum_fields, redeemer_fields, context_fields)
  in
  
  let datum_name, redeemer_name, context_name, datum_fields, redeemer_fields, context_fields = param_info in
  
  (* Create initial context with parameter bindings *)
  let params = List.filter_map (fun x -> x) [datum_name; redeemer_name; context_name] in
  
  let initial_vars =
    List.filter_map
      (fun (opt_name, default) ->
        Option.map (fun name -> (name, name)) opt_name)
      [ (datum_name, "datum"); (redeemer_name, "redeemer"); (context_name, "scriptContext") ]
  in
  
  let ctx =
    {
      empty_context with
      vars = initial_vars;
      datum_fields;
      redeemer_fields;
      context_fields;
      datum_param_name = datum_name;
      redeemer_param_name = redeemer_name;
      context_param_name = context_name;
    }
  in
  
  (* Transform the main procedure *)
  let main_proc =
    match prog.procedure_division with
    | None -> failwith "No PROCEDURE DIVISION found"
    | Some proc -> proc
  in
  
  let _, body = transform_statements ctx main_proc.statements in
  
  (* Strip locations for now - we'll update this later *)
  let body_stripped = strip_locs body in
  
  { name = prog.program_id; params; body = body_stripped }