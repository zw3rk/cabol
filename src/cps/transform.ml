(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC. *)

open Cabol_common.Ast
open Cps_ast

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
(** Transformation context *)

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

(** Transform an identifier that might be a field access *)
let transform_identifier ctx id =
  (* Check if this is a field access *)
  try
    let _ = List.assoc id ctx.datum_fields in
    let param_name = Option.value ctx.datum_param_name ~default:"datum" in
    TSelect (mk_var param_name, id)
  with Not_found -> (
    try
      let _ = List.assoc id ctx.redeemer_fields in
      let param_name =
        Option.value ctx.redeemer_param_name ~default:"redeemer"
      in
      TSelect (mk_var param_name, id)
    with Not_found -> (
      try
        let _ = List.assoc id ctx.context_fields in
        let param_name =
          Option.value ctx.context_param_name ~default:"scriptContext"
        in
        TSelect (mk_var param_name, id)
      with Not_found -> mk_var (lookup_var ctx id)))

(** Add variable binding to context *)
let _bind_var ctx id var = { ctx with vars = (id, var) :: ctx.vars }

(** Transform operand to CPS term *)
let rec transform_operand ctx = function
  | OpIdentifier id -> transform_identifier ctx id
  | OpLiteral s -> mk_value (VString s)
  | OpInteger n -> mk_value (VInt n)
  | OpArrayAccess (arr, indices) -> (
      (* Transform array access to list indexing *)
      (* For UPLC, we need to implement indexing as repeated tail operations *)
      let arr_term = transform_identifier ctx arr in

      (* Helper to generate list access for a single index *)
      let generate_list_access list_term idx =
        match idx with
        | OpInteger n ->
            (* For constant indices, we can generate the exact number of tails *)
            let rec apply_tails n term =
              if n <= 0 then
                (* Get the head of the list *)
                let k = fresh_cont "head" in
                let result = fresh_var "elem" in
                TLetCont
                  (k, [ result ], TVar result, TPrimApp (PHeadList, [ term ], k))
              else
                (* Apply tail and recurse *)
                let k = fresh_cont "tail" in
                let tail_result = fresh_var "tail" in
                TLetCont
                  ( k,
                    [ tail_result ],
                    apply_tails (n - 1) (TVar tail_result),
                    TPrimApp (PTailList, [ term ], k) )
            in
            apply_tails n list_term
        | _ ->
            (* For dynamic indices, we need a loop *)
            (* For now, just get the first element *)
            let k = fresh_cont "head" in
            let result = fresh_var "elem" in
            TLetCont
              ( k,
                [ result ],
                TVar result,
                TPrimApp (PHeadList, [ list_term ], k) )
      in

      (* Apply indexing for each dimension *)
      match indices with
      | [ idx ] -> generate_list_access arr_term idx
      | _ ->
          (* Multi-dimensional arrays - apply indexing recursively *)
          List.fold_left
            (fun acc_term idx -> generate_list_access acc_term idx)
            arr_term indices)
  | OpQualified (field, record) ->
      (* Transform qualified field access: field OF record *)
      TSelect (transform_identifier ctx record, field)
  | OpQualifiedMulti (field, records) ->
      (* Transform nested qualified field access: field OF group OF record *)
      (* Build nested TSelect from right to left *)
      let rec build_nested_select = function
        | [] -> failwith "Empty qualifier list"
        | [ record ] -> transform_identifier ctx record
        | record :: rest -> TSelect (build_nested_select rest, record)
      in
      TSelect (build_nested_select (List.rev records), field)
  | OpQualifiedArray (field, record, indices) -> (
      (* Transform qualified array access: field OF record(idx1, idx2) *)
      let field_term = TSelect (transform_identifier ctx record, field) in
      (* Now apply array indexing *)
      match indices with
      | [ idx ] ->
          let k = fresh_cont "array" in
          let idx_term = transform_operand ctx idx in
          TPrimApp (PListNth, [ field_term; idx_term ], k)
      | _ ->
          List.fold_left
            (fun acc_term idx ->
              let k = fresh_cont "array" in
              let idx_term = transform_operand ctx idx in
              TPrimApp (PListNth, [ acc_term; idx_term ], k))
            field_term indices)
  | OpFunctionCall (fname, args) -> (
      (* Transform function calls - map to UPLC builtins *)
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
          TApp (mk_value (VBuiltin fname), arg_terms))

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
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let result_var = fresh_var "result" in
      TLetCont
        ( k,
          [ result_var ],
          TVar result_var,
          TLet
            ( x,
              transform_arith_expr ctx left,
              TLet
                ( y,
                  transform_arith_expr ctx right,
                  TPrimApp (transform_arith_op op, [ TVar x; TVar y ], k) ) ) )

(** Transform condition *)
let rec transform_condition ctx cond =
  match cond.node with
  | CondCompare (left, op, right) ->
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let k = fresh_cont "cmp" in
      TLet
        ( x,
          transform_arith_expr ctx left,
          TLet
            ( y,
              transform_arith_expr ctx right,
              match op with
              | Equal -> TPrimApp (PEq, [ TVar x; TVar y ], k)
              | NotEqual ->
                  (* not equal = not (equal) *)
                  let eq_result = fresh_var "eq_result" in
                  TLet
                    ( eq_result,
                      TPrimApp (PEq, [ TVar x; TVar y ], k),
                      TIf
                        ( TVar eq_result,
                          mk_value (VBool false),
                          mk_value (VBool true) ) )
              | LessThan -> TPrimApp (PLt, [ TVar x; TVar y ], k)
              | NotLessThan ->
                  (* not less than = greater or equal = not (less than) *)
                  let lt_result = fresh_var "lt_result" in
                  TLet
                    ( lt_result,
                      TPrimApp (PLt, [ TVar x; TVar y ], k),
                      TIf
                        ( TVar lt_result,
                          mk_value (VBool false),
                          mk_value (VBool true) ) )
              | GreaterThan ->
                  (* greater than = less than with swapped operands *)
                  TPrimApp (PLt, [ TVar y; TVar x ], k)
              | NotGreaterThan ->
                  (* not greater than = less or equal = not (greater than) *)
                  let gt_result = fresh_var "gt_result" in
                  TLet
                    ( gt_result,
                      TPrimApp (PLt, [ TVar y; TVar x ], k),
                      TIf
                        ( TVar gt_result,
                          mk_value (VBool false),
                          mk_value (VBool true) ) ) ) )
  | CondIdentifier (id1, id2) ->
      (* Check if id1 has condition-name id2 *)
      TApp
        ( mk_value (VBuiltin "hasCondition"),
          [ mk_var (lookup_var ctx id1); mk_value (VString id2) ] )
  | CondContains (list_id, item_id) ->
      (* Check if list contains item - implement as recursive function *)
      (* We'll generate: fix (\f lst -> if null lst then false else if head lst == item then true else f (tail lst)) *)
      let list_var = lookup_var ctx list_id in
      let item_var = lookup_var ctx item_id in
      let check_fn = fresh_var "check_contains" in
      let lst_param = fresh_var "lst" in
      let k_null = fresh_cont "null_check" in
      let k_head = fresh_cont "head_check" in
      let k_eq = fresh_cont "eq_check" in
      let k_tail = fresh_cont "tail_check" in
      let is_null = fresh_var "is_null" in
      let head_val = fresh_var "head" in
      let is_eq = fresh_var "is_eq" in
      let tail_val = fresh_var "tail" in

      (* The recursive function body *)
      let check_body =
        TLet
          ( is_null,
            TPrimApp (PListLength, [ TVar lst_param ], k_null),
            TIf
              ( (* Check if length is 0 *)
                TLet
                  ( "zero",
                    mk_value (VInt 0),
                    TPrimApp (PEq, [ TVar is_null; TVar "zero" ], k_null) ),
                (* Empty list - return false *)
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
                            (* Found it - return true *)
                            mk_value (VBool true),
                            (* Not found - recurse on tail *)
                            TLetCont
                              ( k_tail,
                                [ tail_val ],
                                TApp (TVar check_fn, [ TVar tail_val ]),
                                TPrimApp (PTailList, [ TVar lst_param ], k_tail)
                              ) ),
                        TPrimApp (PEq, [ TVar head_val; mk_var item_var ], k_eq)
                      ),
                    TPrimApp (PHeadList, [ TVar lst_param ], k_head) ) ) )
      in

      (* Create the fixed point *)
      TLet
        ( check_fn,
          TApp
            ( mk_value (VBuiltin "fix"),
              [
                TApp
                  ( mk_value (VBuiltin "lambda"),
                    [
                      TVar "self";
                      TApp
                        ( mk_value (VBuiltin "lambda"),
                          [
                            TVar lst_param;
                            TLet (check_fn, TVar "self", check_body);
                          ] );
                    ] );
              ] ),
          TApp (TVar check_fn, [ mk_var list_var ]) )
  | CondContainsOp (list_id, item_op) ->
      (* Check if list contains item (with operand) - same as CondContains but with operand *)
      let list_term = transform_identifier ctx list_id in
      let item_term = transform_operand ctx item_op in
      let check_fn = fresh_var "check_contains" in
      let lst_param = fresh_var "lst" in
      let item_param = fresh_var "item" in
      let k_null = fresh_cont "null_check" in
      let k_head = fresh_cont "head_check" in
      let k_eq = fresh_cont "eq_check" in
      let k_tail = fresh_cont "tail_check" in
      let is_null = fresh_var "is_null" in
      let head_val = fresh_var "head" in
      let is_eq = fresh_var "is_eq" in
      let tail_val = fresh_var "tail" in

      (* The recursive function body *)
      let check_body =
        TLet
          ( is_null,
            TPrimApp (PListLength, [ TVar lst_param ], k_null),
            TIf
              ( (* Check if length is 0 *)
                TLet
                  ( "zero",
                    mk_value (VInt 0),
                    TPrimApp (PEq, [ TVar is_null; TVar "zero" ], k_null) ),
                (* Empty list - return false *)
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
                            (* Found it - return true *)
                            mk_value (VBool true),
                            (* Not found - recurse on tail *)
                            TLetCont
                              ( k_tail,
                                [ tail_val ],
                                TApp
                                  ( TVar check_fn,
                                    [ TVar tail_val; TVar item_param ] ),
                                TPrimApp (PTailList, [ TVar lst_param ], k_tail)
                              ) ),
                        TPrimApp (PEq, [ TVar head_val; TVar item_param ], k_eq)
                      ),
                    TPrimApp (PHeadList, [ TVar lst_param ], k_head) ) ) )
      in

      (* Create the fixed point *)
      TLet
        ( check_fn,
          TApp
            ( mk_value (VBuiltin "fix"),
              [
                TApp
                  ( mk_value (VBuiltin "lambda"),
                    [
                      TVar "self";
                      TApp
                        ( mk_value (VBuiltin "lambda"),
                          [
                            TVar lst_param;
                            TApp
                              ( mk_value (VBuiltin "lambda"),
                                [
                                  TVar item_param;
                                  TLet (check_fn, TVar "self", check_body);
                                ] );
                          ] );
                    ] );
              ] ),
          TApp (TApp (TVar check_fn, [ list_term ]), [ item_term ]) )
  | CondIn (item_op, arr_id) ->
      (* Check if item is in array *)
      let k = fresh_cont "in" in
      TPrimApp
        ( PListContains,
          [ transform_identifier ctx arr_id; transform_operand ctx item_op ],
          k )
  | CondNot cond ->
      (* NOT condition *)
      let inner = transform_condition ctx cond in
      let result = fresh_var "not_result" in
      TLet
        ( result,
          inner,
          TIf (TVar result, mk_value (VBool false), mk_value (VBool true)) )
  | CondAnd (c1, c2) ->
      (* AND condition - short-circuit evaluation *)
      let left = transform_condition ctx c1 in
      let right = transform_condition ctx c2 in
      let left_result = fresh_var "and_left" in
      TLet
        ( left_result,
          left,
          TIf (TVar left_result, right, mk_value (VBool false)) )
  | CondOr (c1, c2) ->
      (* OR condition - short-circuit evaluation *)
      let left = transform_condition ctx c1 in
      let right = transform_condition ctx c2 in
      let left_result = fresh_var "or_left" in
      TLet
        (left_result, left, TIf (TVar left_result, mk_value (VBool true), right))
  | CondTrue ->
      (* TRUE literal *)
      mk_value (VBool true)
  | CondFalse ->
      (* FALSE literal *)
      mk_value (VBool false)
  | CondFunction (fname, args) ->
      (* Function call returning boolean *)
      transform_operand ctx (OpFunctionCall (fname, args))
  | CondQualified (cond_name, field, record) ->
      (* Check qualified condition: cond-name OF field OF record *)
      let field_term = TSelect (transform_identifier ctx record, field) in
      TApp
        ( mk_value (VBuiltin "hasCondition"),
          [ field_term; mk_value (VString cond_name) ] )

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
      (* MOVE statement creates a new binding that shadows the old one *)
      TLet (dest, src_term, mk_value VUnit)
  | AddStmt (src, dest) ->
      let k = fresh_cont "add" in
      let result = fresh_var "add_result" in
      TLetCont
        ( k,
          [ result ],
          TLet (dest, TVar result, mk_value VUnit),
          TPrimApp
            ( PAdd,
              [ transform_identifier ctx dest; transform_operand ctx src.node ],
              k ) )
  | SubtractStmt (src, dest) ->
      let k = fresh_cont "sub" in
      let result = fresh_var "sub_result" in
      TLetCont
        ( k,
          [ result ],
          TLet (dest, TVar result, mk_value VUnit),
          TPrimApp
            ( PSub,
              [ transform_identifier ctx dest; transform_operand ctx src.node ],
              k ) )
  | ComputeStmt (dest, expr) ->
      (* COMPUTE statement creates a new binding *)
      TLet (dest, transform_arith_expr ctx expr, mk_value VUnit)
  | ValidateStmt vtype -> transform_validate ctx vtype
  | AssertStmt atype -> transform_assert ctx atype
  | RejectStmt reason ->
      let msg =
        match reason with Some r -> r | None -> "Transaction rejected"
      in
      TError msg
  | EvaluateStmt { expr; when_clauses; when_other } ->
      transform_evaluate ctx expr when_clauses when_other
  | PerformStmt { varying; from; by; until; body } ->
      transform_perform ctx varying from by until body
  | InspectStmt { target; tallying; for_what } ->
      transform_inspect ctx target tallying for_what
  | GobackStmt ret -> (
      (* GOBACK RETURNING value - this should halt execution with the return value *)
      match ret with
      | Some op -> THalt (transform_operand ctx op)
      | None -> failwith "GOBACK must have RETURNING clause")
  | AcceptStmt ->
      (* ACCEPT TRANSACTION - returns unit and halts *)
      THalt (mk_value VUnit)
  | DisplayStmt op ->
      (* DISPLAY for debugging - use trace and continue *)
      let value = transform_operand ctx op in
      let k = fresh_cont "display" in
      let result = fresh_var "trace_result" in
      TLetCont
        ( k,
          [ result ],
          mk_value VUnit,
          (* Continue with unit after trace *)
          TPrimApp (PTrace, [ value ], k) )

(** Transform multiple statements *)
and transform_stmts ctx stmts =
  match stmts with
  | [] -> mk_value VUnit
  | [ stmt ] -> transform_stmt ctx stmt
  | stmt :: rest -> (
      let first = transform_stmt ctx stmt in
      let rest_term = transform_stmts ctx rest in
      (* Sequential composition *)
      match first with
      | TLet (x, e1, _) -> TLet (x, e1, rest_term)
      | TError _ -> first (* Error short-circuits *)
      | _ -> TLet (fresh_var "ignore", first, rest_term))

(** Transform VALIDATE statement *)
and transform_validate ctx = function
  | ValidateSignature id ->
      let k = fresh_cont "validate_sig" in
      TPrimApp (PValidateSignature, [ transform_identifier ctx id ], k)
  | ValidateTimeAfter id ->
      (* Time validation: check if tx valid range starts after given timestamp *)
      let deadline_timestamp = transform_identifier ctx id in

      (* Access the script context parameter *)
      let context_param =
        Option.value ctx.context_param_name ~default:"scriptContext"
      in

      (* In Plutus Data encoding, ScriptContext is typically:
         Constr 0 [txInfo, purpose]
         where txInfo contains the valid range
         
         For simplicity, we'll assume the CABOL program defines the structure
         in LINKAGE SECTION with the fields we need to access.
      *)

      (* Check if we have direct access to range fields *)
      let range_start_term =
        (* Look for RANGE-START or SCR-RANGE-START in context fields *)
        if
          List.exists (fun (name, _) -> name = "RANGE-START") ctx.context_fields
        then TSelect (mk_var context_param, "RANGE-START")
        else if
          List.exists
            (fun (name, _) -> name = "SCR-RANGE-START")
            ctx.context_fields
        then TSelect (mk_var context_param, "SCR-RANGE-START")
        else
          (* Default to RANGE-START *)
          TSelect (mk_var context_param, "RANGE-START")
      in

      (* Compare: range_start > deadline *)
      let k = fresh_cont "validate_time" in
      let cond_var = fresh_var "time_valid" in
      TLet
        ( cond_var,
          TPrimApp (PLt, [ deadline_timestamp; range_start_term ], k),
          TIf
            ( TVar cond_var,
              mk_value VUnit,
              (* Success - continue *)
              TError "Transaction not valid yet" ) )
  | ValidateTimeBefore id ->
      (* Time validation: check if tx valid range ends before given timestamp *)
      let expiry_timestamp = transform_identifier ctx id in

      (* Access the script context parameter *)
      let context_param =
        Option.value ctx.context_param_name ~default:"scriptContext"
      in

      (* Look for range end field *)
      let range_end_term =
        if List.exists (fun (name, _) -> name = "RANGE-END") ctx.context_fields
        then TSelect (mk_var context_param, "RANGE-END")
        else if
          List.exists
            (fun (name, _) -> name = "SCR-RANGE-END")
            ctx.context_fields
        then TSelect (mk_var context_param, "SCR-RANGE-END")
        else
          (* Default to RANGE-END *)
          TSelect (mk_var context_param, "RANGE-END")
      in

      (* Compare: range_end < expiry *)
      let k = fresh_cont "validate_time" in
      let cond_var = fresh_var "time_valid" in
      TLet
        ( cond_var,
          TPrimApp (PLt, [ range_end_term; expiry_timestamp ], k),
          TIf
            ( TVar cond_var,
              mk_value VUnit,
              (* Success - continue *)
              TError "Transaction expired" ) )

(** Transform ASSERT statement *)
and transform_assert ctx = function
  | AssertOutputHasValue (n, id) ->
      let k = fresh_cont "assert" in
      TPrimApp
        ( PAssertOutputHasValue,
          [ mk_value (VInt n); mk_var (lookup_var ctx id) ],
          k )
  | AssertOutputHasDatum (n, id) ->
      let k = fresh_cont "assert" in
      TPrimApp
        ( PAssertOutputHasDatum,
          [ mk_value (VInt n); mk_var (lookup_var ctx id) ],
          k )
  | AssertOutputMatches (n, id) ->
      let k = fresh_cont "assert" in
      TPrimApp
        ( PAssertOutputMatches,
          [ mk_value (VInt n); mk_var (lookup_var ctx id) ],
          k )
  | AssertMintedValue id ->
      let k = fresh_cont "assert" in
      TPrimApp (PAssertMintedValue, [ mk_var (lookup_var ctx id) ], k)

(** Transform EVALUATE statement *)
and transform_evaluate ctx expr when_clauses when_other =
  (* Special handling for EVALUATE TRUE *)
  if expr = "TRUE" then
    (* EVALUATE TRUE means we evaluate conditions in order *)
    let rec build_if_chain clauses =
      match clauses with
      | [] -> (
          (* No more clauses - use WHEN OTHER or unit *)
          match when_other with
          | Some stmts -> transform_stmts ctx stmts
          | None -> mk_value VUnit)
      | (value_or_cond, stmts) :: rest -> (
          match value_or_cond.node with
          | Condition cond ->
              (* This is a condition - evaluate it *)
              TIf
                ( transform_condition ctx cond,
                  transform_stmts ctx stmts,
                  build_if_chain rest )
          | ValueCond _ ->
              (* Value in EVALUATE TRUE doesn't make sense *)
              failwith "Cannot use literal values with EVALUATE TRUE")
    in
    build_if_chain when_clauses
  else
    (* Normal EVALUATE on a variable *)
    let expr_var = lookup_var ctx expr in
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
                | OpArrayAccess _ ->
                    failwith "Array access not supported in EVALUATE patterns"
                | OpQualified _ ->
                    failwith
                      "Qualified references not supported in EVALUATE patterns"
                | OpQualifiedMulti _ ->
                    failwith
                      "Multi-level qualified references not supported in \
                       EVALUATE patterns"
                | OpQualifiedArray _ ->
                    failwith
                      "Qualified array access not supported in EVALUATE \
                       patterns"
                | OpFunctionCall _ ->
                    failwith "Function calls not supported in EVALUATE patterns"
              in
              (pattern, transform_stmts ctx stmts)
          | Condition cond ->
              (* For conditions in normal EVALUATE, we need to transform differently *)
              ( PWildcard,
                TIf
                  ( transform_condition ctx cond,
                    transform_stmts ctx stmts,
                    mk_value VUnit ) ))
        when_clauses
    in
    let default = Option.map (transform_stmts ctx) when_other in
    TCase (TVar expr_var, cases, default)

(** Transform PERFORM statement (loop) *)
and transform_perform ctx varying from by until body =
  (* Transform to recursive function *)
  let loop_var = fresh_var "loop" in
  let counter_var = lookup_var ctx varying in
  let from_term = transform_operand ctx from.node in
  let by_term = transform_operand ctx by.node in
  let until_cond = transform_condition ctx until in
  let body_term = transform_stmts ctx body in

  (* Create recursive loop *)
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

(** Transform INSPECT statement *)
and transform_inspect ctx target tallying for_what =
  let target_var = lookup_var ctx target in
  let tally_var = lookup_var ctx tallying in
  match for_what with
  | InspectIdentifier id ->
      (* Count occurrences of id in target - implement as recursive count *)
      let item_var = lookup_var ctx id in
      let count_fn = fresh_var "count_items" in
      let lst_param = fresh_var "lst" in
      let acc_param = fresh_var "acc" in
      let k_null = fresh_cont "null_check" in
      let k_head = fresh_cont "head_check" in
      let k_eq = fresh_cont "eq_check" in
      let k_tail = fresh_cont "tail_check" in
      let k_inc = fresh_cont "inc_count" in
      let is_null = fresh_var "is_null" in
      let head_val = fresh_var "head" in
      let is_eq = fresh_var "is_eq" in
      let tail_val = fresh_var "tail" in
      let new_acc = fresh_var "new_acc" in

      (* The recursive function body *)
      let count_body =
        TLet
          ( is_null,
            TPrimApp (PListLength, [ TVar lst_param ], k_null),
            TIf
              ( (* Check if length is 0 *)
                TLet
                  ( "zero",
                    mk_value (VInt 0),
                    TPrimApp (PEq, [ TVar is_null; TVar "zero" ], k_null) ),
                (* Empty list - return accumulator *)
                TVar acc_param,
                (* Non-empty - check head and recurse *)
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
                                (* Match - increment and recurse *)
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
                                (* No match - just recurse *)
                                TApp
                                  ( TApp (TVar count_fn, [ TVar tail_val ]),
                                    [ TVar acc_param ] ) ),
                            TPrimApp (PTailList, [ TVar lst_param ], k_tail) ),
                        TPrimApp (PEq, [ TVar head_val; mk_var item_var ], k_eq)
                      ),
                    TPrimApp (PHeadList, [ TVar lst_param ], k_head) ) ) )
      in

      (* Create the fixed point and apply it, then assign result to tally var *)
      TLet
        ( count_fn,
          TApp
            ( mk_value (VBuiltin "fix"),
              [
                TApp
                  ( mk_value (VBuiltin "lambda"),
                    [
                      TVar "self";
                      TApp
                        ( mk_value (VBuiltin "lambda"),
                          [
                            TVar lst_param;
                            TApp
                              ( mk_value (VBuiltin "lambda"),
                                [
                                  TVar acc_param;
                                  TLet (count_fn, TVar "self", count_body);
                                ] );
                          ] );
                    ] );
              ] ),
          TLet
            ( tally_var,
              TApp
                ( TApp (TVar count_fn, [ mk_var target_var ]),
                  [ mk_value (VInt 0) ] ),
              mk_value VUnit ) )
  | InspectAnyAsset _id ->
      (* For ANY ASSET, we just count non-zero entries or similar *)
      (* This is a simplified implementation - in reality would need to check asset types *)
      (* For now, just set tally to 1 if the policy ID matches current context *)
      TLet (tally_var, mk_value (VInt 1), mk_value VUnit)

(** Transform data division to context and initialization *)
let transform_data_division data_div =
  let process_entries_with_positions entries =
    let rec assign_positions pos entries =
      match entries with
      | [] -> []
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
              (* Map field name to its position *)
              (desc.name, pos) :: assign_positions (pos + 1) rest
          | ConditionName _ ->
              (* Skip condition names - they don't take up a position *)
              assign_positions pos rest)
    in
    assign_positions 0 entries
  in
  let tx_fields =
    process_entries_with_positions data_div.node.transaction_section
  in

  (* Process working storage entries to get variable names and initial values *)
  let ws_vars =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let initial_value =
              match desc.usage with
              | Some Binary -> mk_value (VString "") (* Empty bytestring *)
              | _ -> (
                  (* Check for VALUE clause *)
                  match desc.value with
                  | Some (OpInteger n) -> mk_value (VInt n)
                  | Some (OpLiteral s) -> mk_value (VString s)
                  | Some _ ->
                      mk_value (VInt 0) (* Other operand types default to 0 *)
                  | None -> (
                      (* Default based on picture *)
                      match desc.picture with
                      | Some pic when String.contains pic '9' ->
                          mk_value (VInt 0) (* Numeric *)
                      | _ -> mk_value (VString "")))
              (* Alphanumeric *)
            in
            (desc.name, initial_value) :: acc
        | ConditionName _ -> acc)
      [] data_div.node.working_storage
  in

  let ctx =
    {
      empty_context with
      datum_fields = process_entries_with_positions data_div.node.datum_record;
      redeemer_fields =
        process_entries_with_positions data_div.node.redeemer_record;
      (* Merge script context and transaction fields *)
      context_fields =
        process_entries_with_positions data_div.node.script_context_record
        @ tx_fields;
      (* Set parameter names based on linkage record names *)
      datum_param_name =
        (match data_div.node.linkage_record_names with
        | name :: _ -> Some name
        | [] -> None);
      redeemer_param_name =
        (match data_div.node.linkage_record_names with
        | _ :: name :: _ -> Some name
        | _ -> None);
      context_param_name =
        (match data_div.node.linkage_record_names with
        | _ :: _ :: name :: _ -> Some name
        | _ -> None);
    }
  in

  (ctx, ws_vars)

(** Transform procedure division *)
let transform_procedure ctx proc_div =
  let paragraphs = proc_div.node.paragraphs in
  (* For now, just transform all paragraphs sequentially *)
  let all_stmts =
    List.concat_map (fun para -> List.concat para.node.sentences) paragraphs
  in
  transform_stmts ctx all_stmts

(** Main transformation function *)
let transform_program (prog : Cabol_common.Ast.program) : Cps_ast.program =
  (* Reset fresh name generation *)
  reset_fresh_vars ();
  reset_fresh_conts ();

  (* Build initial context from data division and get working storage vars *)
  let ctx, ws_vars = transform_data_division prog.data in

  (* Transform procedure division *)
  let body = transform_procedure ctx prog.procedure in

  (* Wrap body with working storage variable initialization *)
  let body_with_ws =
    List.fold_left
      (fun acc_body (var_name, init_val) -> TLet (var_name, init_val, acc_body))
      body ws_vars
  in

  (* Use the actual LINKAGE SECTION record names *)
  let determine_linkage_params data_div =
    (* Get the names stored by the parser *)
    let names = data_div.node.linkage_record_names in

    (* Filter out names for sections that don't have entries *)
    let has_entries entries = List.length entries > 0 in

    match names with
    | [] -> []
    | [ name1 ] ->
        if has_entries data_div.node.datum_record then [ name1 ] else []
    | [ name1; name2 ] ->
        let params =
          if has_entries data_div.node.datum_record then [ name1 ] else []
        in
        if has_entries data_div.node.redeemer_record then params @ [ name2 ]
        else params
    | name1 :: name2 :: name3 :: _ ->
        let params =
          if has_entries data_div.node.datum_record then [ name1 ] else []
        in
        let params =
          if has_entries data_div.node.redeemer_record then params @ [ name2 ]
          else params
        in
        if has_entries data_div.node.script_context_record then
          params @ [ name3 ]
        else params
  in

  let param_names = determine_linkage_params prog.data in

  (* Parameters are passed directly as lambda arguments - no extraction needed *)
  let wrapped_body = body_with_ws in

  {
    name = prog.identification.node.contract_id;
    params = param_names;
    body = wrapped_body;
  }
