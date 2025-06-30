(** CPS transformation for CABOL AST - Refactored Version
    
    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC. *)

open Cabol_common.Ast
open Cps_ast
module Error = Transform_error

(** Module for managing transformation context *)
module Context = struct
  type t = {
    (* Variable mappings *)
    vars : (identifier * var) list;
    (* Current continuation *)
    cont : cont option;
    (* Linkage record field mappings: record name -> (field name -> position) *)
    linkage_fields : (string * (identifier * int) list) list;
    (* Actual parameter names from LINKAGE SECTION in order *)
    linkage_param_names : string list;
    (* Condition name mappings: variable -> condition name -> value *)
    condition_values : (string * (string * string) list) list;
  }

  let empty =
    {
      vars = [];
      cont = None;
      linkage_fields = [];
      linkage_param_names = [];
      condition_values = [];
    }

  (** Look up a variable in context *)
  let lookup_var ctx id =
    try List.assoc id ctx.vars
    with Not_found -> id (* Use original name if not mapped *)

  (** Add variable binding to context *)
  let bind_var ctx id var = { ctx with vars = (id, var) :: ctx.vars }

  (** Find a field in linkage records *)
  let find_linkage_field ctx field_name =
    let rec search records params =
      match records, params with
      | (_, fields) :: rest_records, param :: rest_params ->
          (try
             let _ = List.assoc field_name fields in
             Some (mk_var param, field_name)
           with Not_found -> search rest_records rest_params)
      | _ -> None
    in
    search ctx.linkage_fields ctx.linkage_param_names

  (** Find condition value for a variable *)
  let find_condition ctx var_name cond_name =
    try
      let conditions = List.assoc var_name ctx.condition_values in
      Some (List.assoc cond_name conditions)
    with Not_found -> None

  (** Find which variable owns a condition name *)
  let find_condition_owner ctx cond_name =
    try
      Some (fst (List.find (fun (_, conds) -> 
        List.exists (fun (c, _) -> c = cond_name) conds
      ) ctx.condition_values))
    with Not_found -> None
end

(** Helper module for common list operations *)
module ListOps = struct
  (** Generate a contains check as a recursive function *)
  let generate_contains_check list_term item_term =
    let check_fn = fresh_var "check_contains" in
    let lst_param = fresh_var "lst" in
    let item_param = fresh_var "item" in
    
    (* Build the recursive check function *)
    let build_check_body =
      let k_length = fresh_cont "length" in
      let k_head = fresh_cont "head" in
      let k_eq = fresh_cont "eq" in
      let k_tail = fresh_cont "tail" in
      let len_val = fresh_var "len" in
      let head_val = fresh_var "head" in
      let is_eq = fresh_var "is_eq" in
      let tail_val = fresh_var "tail" in
      
      TLetCont
        ( k_length,
          [ len_val ],
          TIf
            ( (* Check if list is empty (length == 0) *)
              TPrimApp (PEq, [ TVar len_val; mk_value (VInt 0) ], fresh_cont "is_empty"),
              mk_value (VBool false),
              (* Non-empty - check head *)
              TLetCont
                ( k_head,
                  [ head_val ],
                  TLetCont
                    ( k_eq,
                      [ is_eq ],
                      TIf
                        ( TVar is_eq,
                          mk_value (VBool true),
                          (* Not found - recurse on tail *)
                          TLetCont
                            ( k_tail,
                              [ tail_val ],
                              TApp
                                ( TVar check_fn,
                                  [ TVar tail_val; TVar item_param ] ),
                              TPrimApp (PTailList, [ TVar lst_param ], k_tail) ) ),
                      TPrimApp (PEq, [ TVar head_val; TVar item_param ], k_eq) ),
                  TPrimApp (PHeadList, [ TVar lst_param ], k_head) ) ),
          TPrimApp (PListLength, [ TVar lst_param ], k_length) )
    in
    
    (* Create the fixed point *)
    TLet
      ( check_fn,
        TApp
          ( mk_value (VBuiltin "fix"),
            [ TApp
                ( mk_value (VBuiltin "lambda"),
                  [ TVar "self";
                    TApp
                      ( mk_value (VBuiltin "lambda"),
                        [ TVar lst_param;
                          TApp
                            ( mk_value (VBuiltin "lambda"),
                              [ TVar item_param;
                                TLet (check_fn, TVar "self", build_check_body) ] ) ] ) ] ) ] ),
        TApp (TApp (TVar check_fn, [ list_term ]), [ item_term ]) )

  (** Generate array access for multiple indices *)
  let generate_array_access arr_term indices =
    let rec apply_index term = function
      | [] -> term
      | OpInteger n :: rest ->
          (* For constant index, generate exact number of tail operations *)
          let rec apply_tails n term =
            if n <= 0 then
              let k = fresh_cont "head" in
              let result = fresh_var "elem" in
              TLetCont (k, [ result ], TVar result, TPrimApp (PHeadList, [ term ], k))
            else
              let k = fresh_cont "tail" in
              let tail_result = fresh_var "tail" in
              TLetCont
                ( k,
                  [ tail_result ],
                  apply_tails (n - 1) (TVar tail_result),
                  TPrimApp (PTailList, [ term ], k) )
          in
          apply_index (apply_tails n term) rest
      | idx :: rest ->
          (* Dynamic index - use ListNth primitive *)
          let k = fresh_cont "nth" in
          let idx_term = match idx with
            | OpIdentifier id -> mk_var id
            | OpInteger n -> mk_value (VInt n)
            | OpLiteral s -> mk_value (VString s)
            | _ -> Error.raise (UnsupportedPattern "Complex array index")
          in
          apply_index (TPrimApp (PListNth, [ term; idx_term ], k)) rest
    in
    apply_index arr_term indices
end

(** Transform an identifier that might be a field access *)
let transform_identifier ctx id =
  match Context.find_linkage_field ctx id with
  | Some (record_term, field_name) -> TSelect (record_term, field_name)
  | None -> mk_var (Context.lookup_var ctx id)

(** Transform operand to CPS term *)
let rec transform_operand ctx = function
  | OpIdentifier id -> transform_identifier ctx id
  | OpLiteral s -> mk_value (VString s)
  | OpInteger n -> mk_value (VInt n)
  | OpArrayAccess (arr, indices) ->
      let arr_term = transform_identifier ctx arr in
      ListOps.generate_array_access arr_term indices
  | OpQualified (field, record) ->
      TSelect (transform_identifier ctx record, field)
  | OpQualifiedMulti (field, records) ->
      transform_qualified_multi ctx field records
  | OpQualifiedArray (field, record, indices) ->
      let field_term = TSelect (transform_identifier ctx record, field) in
      ListOps.generate_array_access field_term indices
  | OpFunctionCall (fname, args) ->
      transform_function_call ctx fname args

(** Transform nested qualified field access *)
and transform_qualified_multi ctx field records =
  match List.rev records with
  | [] -> Error.raise EmptyQualifierList
  | base_record :: field_names ->
      let base_term = mk_var (Context.lookup_var ctx base_record) in
      let result = List.fold_left 
        (fun acc field_name -> TSelect (acc, field_name)) 
        base_term 
        field_names 
      in
      TSelect (result, field)

(** Transform function calls to UPLC builtins *)
and transform_function_call ctx fname args =
  let arg_terms = List.map (transform_operand ctx) args in
  let k = fresh_cont fname in
  match fname with
  | "SHA2-256" | "SHA2_256" -> TPrimApp (PSha256, arg_terms, k)
  | "SHA3-256" | "SHA3_256" -> TPrimApp (PSha3_256, arg_terms, k)
  | "BLAKE2B-256" | "BLAKE2B_256" -> TPrimApp (PBlake2b_256, arg_terms, k)
  | "VERIFY-ED25519" | "VERIFY_ED25519" ->
      TPrimApp (PVerifyEd25519Signature, arg_terms, k)
  | "APPEND-BYTESTRING" | "APPEND_BYTESTRING" ->
      TPrimApp (PAppendByteString, arg_terms, k)
  | "SLICE-BYTESTRING" | "SLICE_BYTESTRING" ->
      TPrimApp (PSliceByteString, arg_terms, k)
  | "LENGTH-BYTESTRING" | "LENGTH_BYTESTRING" ->
      TPrimApp (PLengthOfByteString, arg_terms, k)
  | "EQ-BYTESTRING" | "EQ_BYTESTRING" ->
      TPrimApp (PEqualsByteString, arg_terms, k)
  | "LT-BYTESTRING" | "LT_BYTESTRING" ->
      TPrimApp (PLessThanByteString, arg_terms, k)
  | _ ->
      (* Unknown function - treat as application *)
      TApp (mk_value (VBuiltin fname), arg_terms)

(** Transform arithmetic operator *)
let transform_arith_op = function
  | Add -> PAdd
  | Subtract -> PSub
  | Multiply -> PMul
  | Divide -> PDiv

(** Transform arithmetic expression *)
let rec transform_arith_expr ctx expr =
  match expr.node with
  | AEOperand op -> transform_operand ctx op
  | AEBinary (left, op, right) ->
      let k = fresh_cont "arith" in
      let result_var = fresh_var "result" in
      let left_term = transform_arith_expr ctx left in
      let right_term = transform_arith_expr ctx right in
      TLetCont
        ( k,
          [ result_var ],
          TVar result_var,
          TPrimApp (transform_arith_op op, [ left_term; right_term ], k) )

(** Helper to transform comparison operators *)
let transform_comparison ctx op left right =
  let x = fresh_var "x" in
  let y = fresh_var "y" in
  let k = fresh_cont "cmp" in
  
  let compare_expr x_term y_term = match op with
    | Equal -> TPrimApp (PEq, [ x_term; y_term ], k)
    | NotEqual ->
        let eq_result = fresh_var "eq_result" in
        TLet
          ( eq_result,
            TPrimApp (PEq, [ x_term; y_term ], k),
            TIf (TVar eq_result, mk_value (VBool false), mk_value (VBool true)) )
    | LessThan -> TPrimApp (PLt, [ x_term; y_term ], k)
    | NotLessThan ->
        let lt_result = fresh_var "lt_result" in
        TLet
          ( lt_result,
            TPrimApp (PLt, [ x_term; y_term ], k),
            TIf (TVar lt_result, mk_value (VBool false), mk_value (VBool true)) )
    | GreaterThan -> TPrimApp (PLt, [ y_term; x_term ], k)
    | NotGreaterThan ->
        let gt_result = fresh_var "gt_result" in
        TLet
          ( gt_result,
            TPrimApp (PLt, [ y_term; x_term ], k),
            TIf (TVar gt_result, mk_value (VBool false), mk_value (VBool true)) )
  in
  
  TLet
    ( x,
      transform_arith_expr ctx left,
      TLet (y, transform_arith_expr ctx right, compare_expr (TVar x) (TVar y)) )

(** Transform condition name check *)
let transform_condition_name ctx cond_name var_name =
  (* Resolve the variable and condition *)
  let (resolved_var_term, var_for_conditions) =
    if var_name = "" then
      (* Single identifier condition - find owner *)
      match Context.find_condition_owner ctx cond_name with
      | Some owner -> (transform_identifier ctx owner, owner)
      | None -> Error.raise (UndefinedCondition ("<unknown>", cond_name))
    else
      (transform_identifier ctx var_name, var_name)
  in
  
  (* Look up condition value *)
  match Context.find_condition ctx var_for_conditions cond_name with
  | Some cond_value ->
      let value_term = 
        try mk_value (VInt (int_of_string cond_value))
        with Failure _ -> mk_value (VString cond_value)
      in
      let k = fresh_cont "cond_check" in
      TPrimApp (PEq, [ resolved_var_term; value_term ], k)
  | None ->
      Error.raise (UndefinedCondition (var_for_conditions, cond_name))

(** Transform condition *)
let rec transform_condition ctx cond =
  match cond.node with
  | CondCompare (left, op, right) ->
      transform_comparison ctx op left right
  | CondIdentifier (cond_name, var_name) ->
      transform_condition_name ctx cond_name var_name
  | CondContains (list_id, item_id) ->
      let list_term = transform_identifier ctx list_id in
      let item_term = transform_identifier ctx item_id in
      ListOps.generate_contains_check list_term item_term
  | CondContainsOp (list_id, item_op) ->
      let list_term = transform_identifier ctx list_id in
      let item_term = transform_operand ctx item_op in
      ListOps.generate_contains_check list_term item_term
  | CondIn (item_op, arr_id) ->
      let k = fresh_cont "in" in
      TPrimApp
        ( PListContains,
          [ transform_identifier ctx arr_id; transform_operand ctx item_op ],
          k )
  | CondNot cond ->
      let inner = transform_condition ctx cond in
      let result = fresh_var "not_result" in
      TLet
        ( result,
          inner,
          TIf (TVar result, mk_value (VBool false), mk_value (VBool true)) )
  | CondAnd (c1, c2) ->
      let left = transform_condition ctx c1 in
      let right = transform_condition ctx c2 in
      let left_result = fresh_var "and_left" in
      TLet
        ( left_result,
          left,
          TIf (TVar left_result, right, mk_value (VBool false)) )
  | CondOr (c1, c2) ->
      let left = transform_condition ctx c1 in
      let right = transform_condition ctx c2 in
      let left_result = fresh_var "or_left" in
      TLet
        (left_result, left, TIf (TVar left_result, mk_value (VBool true), right))
  | CondTrue -> mk_value (VBool true)
  | CondFalse -> mk_value (VBool false)
  | CondQualified (cond_name, field, record) ->
      let field_term = TSelect (transform_identifier ctx record, field) in
      TApp
        ( mk_value (VBuiltin "hasCondition"),
          [ field_term; mk_value (VString cond_name) ] )

(** Helper to find time range fields in linkage records *)
let find_time_field ctx field_names default_name =
  let rec find_field = function
    | [] -> None
    | field_name :: rest ->
        match Context.find_linkage_field ctx field_name with
        | Some (record_term, _) -> Some (TSelect (record_term, field_name))
        | None -> find_field rest
  in
  match find_field field_names with
  | Some term -> term
  | None ->
      (* Default: assume it's in the first linkage record *)
      match ctx.linkage_param_names with
      | param :: _ -> TSelect (mk_var param, default_name)
      | [] -> Error.raise (FieldNotFound default_name)

(** Transform VALIDATE statement *)
let transform_validate ctx = function
  | ValidateSignature id ->
      let k = fresh_cont "validate_sig" in
      TPrimApp (PValidateSignature, [ transform_identifier ctx id ], k)
  | ValidateTimeAfter id ->
      let deadline_timestamp = transform_identifier ctx id in
      let range_start_term = find_time_field ctx ["RANGE-START"; "SCR-RANGE-START"] "RANGE-START" in
      let k = fresh_cont "validate_time" in
      let cond_var = fresh_var "time_valid" in
      TLet
        ( cond_var,
          TPrimApp (PLt, [ deadline_timestamp; range_start_term ], k),
          TIf (TVar cond_var, mk_value VUnit, TError "Transaction not valid yet") )
  | ValidateTimeBefore id ->
      let expiry_timestamp = transform_identifier ctx id in
      let range_end_term = find_time_field ctx ["RANGE-END"; "SCR-RANGE-END"] "RANGE-END" in
      let k = fresh_cont "validate_time" in
      let cond_var = fresh_var "time_valid" in
      TLet
        ( cond_var,
          TPrimApp (PLt, [ range_end_term; expiry_timestamp ], k),
          TIf (TVar cond_var, mk_value VUnit, TError "Transaction expired") )

(** Transform ASSERT statement *)
let transform_assert ctx = function
  | AssertOutputHasValue (n, id) ->
      let k = fresh_cont "assert" in
      TPrimApp
        ( PAssertOutputHasValue,
          [ mk_value (VInt n); mk_var (Context.lookup_var ctx id) ],
          k )
  | AssertOutputHasDatum (n, id) ->
      let k = fresh_cont "assert" in
      TPrimApp
        ( PAssertOutputHasDatum,
          [ mk_value (VInt n); mk_var (Context.lookup_var ctx id) ],
          k )
  | AssertOutputMatches (n, id) ->
      let k = fresh_cont "assert" in
      TPrimApp
        ( PAssertOutputMatches,
          [ mk_value (VInt n); mk_var (Context.lookup_var ctx id) ],
          k )
  | AssertMintedValue id ->
      let k = fresh_cont "assert" in
      TPrimApp (PAssertMintedValue, [ mk_var (Context.lookup_var ctx id) ], k)

(** Transform statement *)
let rec transform_stmt ctx stmt =
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      let test = transform_condition ctx condition in
      let then_branch = transform_stmts ctx then_stmts in
      let else_branch =
        match else_stmts with
        | Some stmts -> transform_stmts ctx stmts
        | None -> mk_value VUnit
      in
      TIf (test, then_branch, else_branch)
  | MoveStmt (src, dest) ->
      let src_term = transform_operand ctx src.node in
      (match dest with
       | OpIdentifier id ->
           TLet (id, src_term, mk_value VUnit)
       | _ ->
           Error.raise (UnsupportedPattern "Complex destination in MOVE not yet implemented"))
  | AddStmt (src, dest) ->
      (match dest with
       | OpIdentifier id ->
           let k = fresh_cont "add" in
           let result = fresh_var "add_result" in
           TLetCont
             ( k,
               [ result ],
               TLet (id, TVar result, mk_value VUnit),
               TPrimApp
                 ( PAdd,
                   [ transform_identifier ctx id; transform_operand ctx src.node ],
                   k ) )
       | _ ->
           Error.raise (UnsupportedPattern "Complex destination in ADD not yet implemented"))
  | SubtractStmt (src, dest) ->
      (match dest with
       | OpIdentifier id ->
           let k = fresh_cont "sub" in
           let result = fresh_var "sub_result" in
           TLetCont
             ( k,
               [ result ],
               TLet (id, TVar result, mk_value VUnit),
               TPrimApp
                 ( PSub,
                   [ transform_identifier ctx id; transform_operand ctx src.node ],
                   k ) )
       | _ ->
           Error.raise (UnsupportedPattern "Complex destination in SUBTRACT not yet implemented"))
  | ComputeStmt (dest, expr) ->
      TLet (dest, transform_arith_expr ctx expr, mk_value VUnit)
  | ValidateStmt vtype -> transform_validate ctx vtype
  | AssertStmt atype -> transform_assert ctx atype
  | RejectStmt reason ->
      let msg = Option.value reason ~default:"Transaction rejected" in
      TError msg
  | EvaluateStmt { expr; when_clauses; when_other } ->
      transform_evaluate ctx expr when_clauses when_other
  | PerformStmt perform ->
      transform_perform_stmt ctx perform
  | InspectStmt { target; tallying; for_what } ->
      transform_inspect ctx target tallying for_what
  | GobackStmt ret -> (
      match ret with
      | Some op -> THalt (transform_operand ctx op)
      | None -> THalt (mk_value VUnit))  (* GOBACK without RETURNING is valid *)
  | AcceptStmt -> THalt (mk_value VUnit)
  | DisplayStmt op ->
      let value = transform_operand ctx op in
      let k = fresh_cont "display" in
      let result = fresh_var "trace_result" in
      TLetCont
        ( k,
          [ result ],
          mk_value VUnit,
          TPrimApp (PTrace, [ value ], k) )

(** Transform multiple statements *)
and transform_stmts ctx stmts =
  match stmts with
  | [] -> mk_value VUnit
  | [ stmt ] -> transform_stmt ctx stmt
  | stmt :: rest -> (
      let first = transform_stmt ctx stmt in
      let rest_term = transform_stmts ctx rest in
      match first with
      | TLet (x, e1, _) -> TLet (x, e1, rest_term)
      | TError _ | THalt _ -> first (* Error and Halt short-circuit *)
      | _ -> TLet (fresh_var "ignore", first, rest_term))

(** Transform EVALUATE statement *)
and transform_evaluate ctx expr when_clauses when_other =
  if expr = "TRUE" then
    (* EVALUATE TRUE - build if-then-else chain *)
    let rec build_if_chain clauses =
      match clauses with
      | [] -> (
          match when_other with
          | Some stmts -> transform_stmts ctx stmts
          | None -> mk_value VUnit)
      | (value_or_cond, stmts) :: rest -> (
          match value_or_cond.node with
          | Condition cond ->
              TIf
                ( transform_condition ctx cond,
                  transform_stmts ctx stmts,
                  build_if_chain rest )
          | ValueCond _ ->
              Error.raise InvalidEvaluateTrueValue)
    in
    build_if_chain when_clauses
  else
    (* Normal EVALUATE on a variable *)
    let expr_var = Context.lookup_var ctx expr in
    let cases =
      List.map
        (fun (value_or_cond, stmts) ->
          match value_or_cond.node with
          | ValueCond op ->
              let pattern =
                match op with
                | OpIdentifier id -> PVar (fresh_var id)
                | OpLiteral s -> PValue (VString s)
                | OpInteger n -> PValue (VInt n)
                | _ -> Error.raise (UnsupportedPattern "Complex pattern in EVALUATE")
              in
              (pattern, transform_stmts ctx stmts)
          | Condition cond ->
              ( PWildcard,
                TIf
                  ( transform_condition ctx cond,
                    transform_stmts ctx stmts,
                    mk_value VUnit ) ))
        when_clauses
    in
    let default = Option.map (transform_stmts ctx) when_other in
    TCase (TVar expr_var, cases, default)

(** Transform PERFORM statement *)
and transform_perform_stmt ctx = function
  | PerformParagraph para -> TApp (mk_var para, [])
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying ctx varying from by until body

and transform_perform_varying ctx varying from by until body =
  let loop_var = fresh_var "loop" in
  let counter_var = Context.lookup_var ctx varying in
  let from_term = transform_operand ctx from.node in
  let by_term = transform_operand ctx by.node in
  let until_cond = transform_condition ctx until in
  let body_term = transform_stmts ctx body in

  TLet
    ( loop_var,
      TApp
        ( mk_value (VBuiltin "fix"),
          [
            TApp
              ( mk_value (VBuiltin "lambda"),
                [
                  mk_var "self";
                  TApp
                    ( mk_value (VBuiltin "lambda"),
                      [
                        mk_var counter_var;
                        TIf
                          ( until_cond,
                            mk_value VUnit,
                            TLet
                              ( fresh_var "body_result",
                                body_term,
                                TLet
                                  ( counter_var,
                                    TPrimApp
                                      ( PAdd,
                                        [ mk_var counter_var; by_term ],
                                        fresh_cont "inc" ),
                                    TApp (mk_var "self", [ mk_var counter_var ])
                                  ) ) );
                      ] );
                ] );
          ] ),
      TApp (mk_var loop_var, [ from_term ]) )

(** Generate counting function for INSPECT *)
let generate_count_function target_var item_var =
  let count_fn = fresh_var "count_items" in
  let lst_param = fresh_var "lst" in
  let acc_param = fresh_var "acc" in
  
  let count_body =
    let k_length = fresh_cont "length" in
    let k_head = fresh_cont "head" in
    let k_eq = fresh_cont "eq" in
    let k_tail = fresh_cont "tail" in
    let k_inc = fresh_cont "inc" in
    let len_val = fresh_var "len" in
    let head_val = fresh_var "head" in
    let is_eq = fresh_var "is_eq" in
    let tail_val = fresh_var "tail" in
    let new_acc = fresh_var "new_acc" in
    
    TLetCont
      ( k_length,
        [ len_val ],
        TIf
          ( TPrimApp (PEq, [ TVar len_val; mk_value (VInt 0) ], fresh_cont "is_empty"),
            TVar acc_param,
            TLetCont
              ( k_head,
                [ head_val ],
                TLetCont
                  ( k_eq,
                    [ is_eq ],
                    TLetCont
                      ( k_tail,
                        [ tail_val ],
                        TIf
                          ( TVar is_eq,
                            TLetCont
                              ( k_inc,
                                [ new_acc ],
                                TApp
                                  ( TApp (TVar count_fn, [ TVar tail_val ]),
                                    [ TVar new_acc ] ),
                                TPrimApp
                                  ( PAdd,
                                    [ TVar acc_param; mk_value (VInt 1) ],
                                    k_inc ) ),
                            TApp
                              ( TApp (TVar count_fn, [ TVar tail_val ]),
                                [ TVar acc_param ] ) ),
                        TPrimApp (PTailList, [ TVar lst_param ], k_tail) ),
                    TPrimApp (PEq, [ TVar head_val; mk_var item_var ], k_eq) ),
                TPrimApp (PHeadList, [ TVar lst_param ], k_head) ) ),
        TPrimApp (PListLength, [ TVar lst_param ], k_length) )
  in
  
  TLet
    ( count_fn,
      TApp
        ( mk_value (VBuiltin "fix"),
          [ TApp
              ( mk_value (VBuiltin "lambda"),
                [ TVar "self";
                  TApp
                    ( mk_value (VBuiltin "lambda"),
                      [ TVar lst_param;
                        TApp
                          ( mk_value (VBuiltin "lambda"),
                            [ TVar acc_param;
                              TLet (count_fn, TVar "self", count_body) ] ) ] ) ] ) ] ),
      TApp
        ( TApp (TVar count_fn, [ mk_var target_var ]),
          [ mk_value (VInt 0) ] ) )

(** Transform INSPECT statement *)
and transform_inspect ctx target tallying for_what =
  let target_var = Context.lookup_var ctx target in
  let tally_var = Context.lookup_var ctx tallying in
  match for_what with
  | InspectIdentifier id ->
      let item_var = Context.lookup_var ctx id in
      let count_result = generate_count_function target_var item_var in
      TLet (tally_var, count_result, mk_value VUnit)
  | InspectAnyAsset _id ->
      (* Simplified implementation *)
      TLet (tally_var, mk_value (VInt 1), mk_value VUnit)
  | InspectAll id ->
      let item_var = Context.lookup_var ctx id in
      let count_result = generate_count_function target_var item_var in
      TLet (tally_var, count_result, mk_value VUnit)

(** Process data division entries *)
let process_data_division data_div =
  let process_entries_with_positions entries =
    let rec assign_positions pos entries =
      match entries with
      | [] -> []
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
              (desc.name, pos) :: assign_positions (pos + 1) rest
          | ConditionName _ ->
              assign_positions pos rest)
    in
    assign_positions 0 entries
  in
  
  let collect_condition_names entries =
    let rec collect current_var acc entries =
      match entries with
      | [] -> acc
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
              collect desc.name acc rest
          | ConditionName cond ->
              let conditions = 
                try List.assoc current_var acc
                with Not_found -> []
              in
              let updated_conditions = (cond.name, cond.value) :: conditions in
              let acc' = (current_var, updated_conditions) :: 
                        List.remove_assoc current_var acc in
              collect current_var acc' rest)
    in
    collect "" [] entries
  in

  let ws_vars =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let initial_value =
              match desc.usage with
              | Some Binary -> mk_value (VString "")
              | _ -> (
                  match desc.value with
                  | Some (OpInteger n) -> mk_value (VInt n)
                  | Some (OpLiteral s) -> mk_value (VString s)
                  | Some _ -> mk_value (VInt 0)
                  | None -> (
                      match desc.picture with
                      | Some pic when String.contains pic '9' -> mk_value (VInt 0)
                      | _ -> mk_value (VString "")))
            in
            (desc.name, initial_value) :: acc
        | ConditionName _ -> acc)
      [] data_div.node.working_storage
  in

  let linkage_fields =
    List.map
      (fun (name, _loc, entries) ->
        (name, process_entries_with_positions entries))
      data_div.node.linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) data_div.node.linkage_records in
  
  let ws_conditions = collect_condition_names data_div.node.working_storage in
  let linkage_conditions = 
    List.fold_left
      (fun acc (name, _loc, entries) ->
        let record_conditions = collect_condition_names entries in
        List.fold_left
          (fun acc' (var, conds) ->
            let existing = try List.assoc var acc' with Not_found -> [] in
            (var, conds @ existing) :: List.remove_assoc var acc'
          )
          acc
          record_conditions
      )
      []
      data_div.node.linkage_records
  in
  
  let condition_values = ws_conditions @ linkage_conditions in
  
  let ctx =
    { Context.empty with
      linkage_fields;
      linkage_param_names;
      condition_values;
    }
  in

  (ctx, ws_vars)

(** Transform procedure division *)
let transform_procedure ctx proc_div =
  let paragraphs = proc_div.node.paragraphs in
  let all_stmts =
    List.concat_map (fun para -> List.concat para.node.sentences) paragraphs
  in
  transform_stmts ctx all_stmts

(** Main transformation function *)
let transform_program (prog : Cabol_common.Ast.program) : Cps_ast.program =
  reset_fresh_vars ();
  reset_fresh_conts ();

  let ctx, ws_vars = process_data_division prog.data in
  let body = transform_procedure ctx prog.procedure in

  let body_with_ws =
    List.fold_left
      (fun acc_body (var_name, init_val) -> TLet (var_name, init_val, acc_body))
      body ws_vars
  in

  {
    name = prog.identification.node.contract_id;
    params = ctx.linkage_param_names;
    body = body_with_ws;
  }