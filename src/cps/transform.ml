(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC. *)

open Cabol_common.Ast
open Cps_ast
module Error = Transform_error
module Utils = Transform_utils
(* Transform_utils functions used via Utils module prefix *)
module ListUpdate = Transform_utils.ListUpdate

(* Import commonly used functions *)
let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

type context = {
  (* Variable mappings *)
  vars : (identifier * var) list;
  (* Current continuation *)
  cont : cont option;
  (* Linkage record field mappings: record name -> (field name -> position) *)
  linkage_fields : (string * (identifier * int) list) list;
  (* Actual parameter names from LINKAGE SECTION in order *)
  linkage_param_names : string list;
  (* Full linkage records for hierarchical field resolution *)
  linkage_records : (string * loc * data_entry node list) list;
  (* Condition name mappings: variable -> condition name -> value *)
  condition_values : (string * (string * string) list) list;
  (* REDEFINES mappings: redefining field -> (base field, extraction info) *)
  redefines : (string * (string * Redefines_types.redefines_info)) list;
}

(** Transformation context *)

let empty_context =
  {
    vars = [];
    cont = None;
    linkage_fields = [];
    linkage_param_names = [];
    linkage_records = [];
    condition_values = [];
    redefines = [];
  }

(** {2 LINKAGE parameter role classification}

    LINKAGE SECTION parameters are classified by suffix convention:
    names ending with DATUM, REDEEMER, or CONTEXT map to the corresponding
    V3 ScriptContext components. *)

type linkage_role = LDatum | LRedeemer | LContext

let classify_linkage_param name =
  let upper = String.uppercase_ascii name in
  if String.ends_with ~suffix:"DATUM" upper then Some LDatum
  else if String.ends_with ~suffix:"REDEEMER" upper then Some LRedeemer
  else if String.ends_with ~suffix:"CONTEXT" upper then Some LContext
  else None

(** Bind a primop result to a variable via a fresh continuation.
    Generates: letcont k(result_var) = body in primop(args) -> k *)
let bind_primop op args result_var body =
  let k = fresh_cont "v3" in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))

(** Generate CPS code to access the nth element of a Data field list.
    Uses HeadList for index 0, chained TailList for deeper indices. *)
let rec access_field_at list_var idx result_var body =
  if idx = 0 then
    bind_primop PHeadList [TVar list_var] result_var body
  else
    let tail_var = fresh_var "tl" in
    bind_primop PTailList [TVar list_var] tail_var
      (access_field_at tail_var (idx - 1) result_var body)

(** Find the LINKAGE parameter bound to txInfo Data by the V3 preamble.
    Falls back to "v3txInfo" (the preamble's default binding name). *)
let find_txinfo_var linkage_param_names =
  match List.find_opt (fun name ->
    classify_linkage_param name = Some LContext
  ) linkage_param_names with
  | Some name -> name
  | None -> "v3txInfo"

(** Generate CPS to extract a field list from a Data value via unConstrData + sndPair.
    Binds the fields list to [result_var] and continues with [body]. *)
let unpack_constr_fields data_var result_var body =
  let pair_var = fresh_var "pair" in
  bind_primop PUnConstrData [TVar data_var] pair_var
    (bind_primop PSndPair [TVar pair_var] result_var body)

(** Generate CPS to extract a specific field from txInfo by index.
    Unpacks txInfo via unConstrData, then navigates to field at [idx]. *)
let extract_txinfo_field txinfo_var idx result_var body =
  let fields_var = fresh_var "txfields" in
  unpack_constr_fields txinfo_var fields_var
    (access_field_at fields_var idx result_var body)

(** Look up a variable in context *)
let lookup_var ctx id =
  try List.assoc id ctx.vars
  with Not_found -> id (* Use original name if not mapped *)

(** Generate extraction function for numeric REDEFINES *)
let rec generate_numeric_extraction base_term offset length =
  (* For numeric fields, we extract digits *)
  (* Since we don't have modulo, we'll use: n - (n/d)*d *)
  (* Example: to extract MONTH from YYYYMMDD (20241229), we do:
     - offset=2 (skip DD), length=2 (MM)
     - First divide by 100 to get 202412
     - Then get last 2 digits: 202412 - (202412/100)*100 = 12 *)
  
  if offset = 0 && length >= 8 then
    (* Simple case - just use the whole number *)
    base_term
  else if offset = 0 then
    (* Extract from the end: simulate n % (10^length) *)
    let modulus = int_of_float (10.0 ** float_of_int length) in
    let k_div = fresh_cont "div_cont" in
    let k_mul = fresh_cont "mul_cont" in
    let k_sub = fresh_cont "sub_cont" in
    let div_result = fresh_var "div_res" in
    let mul_result = fresh_var "mul_res" in
    
    (* n - (n/modulus)*modulus *)
    TLetCont (
      k_div,
      [div_result],
      TLetCont (
        k_mul,
        [mul_result],
        TLetCont (
          k_sub,
          [fresh_var "mod_result"],
          TVar (fresh_var "mod_result"),
          TPrimApp (PSub, [base_term; TVar mul_result], k_sub)
        ),
        TPrimApp (PMul, [TVar div_result; mk_value (VInt modulus)], k_mul)
      ),
      TPrimApp (PDiv, [base_term; mk_value (VInt modulus)], k_div)
    )
  else
    (* Extract from middle: first shift right, then extract *)
    let shift_divisor = int_of_float (10.0 ** float_of_int offset) in
    let k_shift = fresh_cont "shift_cont" in
    let shifted = fresh_var "shifted" in
    
    TLetCont (
      k_shift,
      [shifted],
      generate_numeric_extraction (TVar shifted) 0 length,
      TPrimApp (PDiv, [base_term; mk_value (VInt shift_divisor)], k_shift)
    )

(** Transform an identifier that might be a field access or REDEFINES *)
let rec transform_identifier ctx id =
  (* First check if this is a REDEFINES field *)
  match List.assoc_opt id ctx.redefines with
  | Some (_base_field, redef_info) ->
      (* Generate extraction code *)
      let base_term = transform_identifier ctx redef_info.base_field in
      generate_numeric_extraction base_term redef_info.offset redef_info.length
  | None ->
      (* Check if this is a field access in any linkage record using hierarchical resolution *)
      match Field_resolver.find_field_hierarchical ctx.linkage_records ctx.linkage_param_names id with
      | Some result -> Field_resolver.build_field_access_from_result result
      | None -> mk_var (lookup_var ctx id)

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
  | OpQualified (field, _record) ->
      (* Transform qualified field access: field OF record *)
      (* Use hierarchical resolution for LINKAGE fields *)
      (match Field_resolver.resolve_qualified_field ctx.linkage_records ctx.linkage_param_names field [_record] with
       | Some result -> Field_resolver.build_field_access_from_result result
       | None ->
           (* Not in linkage — WORKING-STORAGE qualified access.
              The qualifiers are for disambiguation only; resolve the
              leaf field name as a simple variable. *)
           transform_identifier ctx field)
  | OpQualifiedMulti (field, records) -> (
      (* Transform nested qualified field access: field OF group OF record *)
      (* For VALID-FROM OF TX-VALID-RANGE OF TX-INFO OF SCRIPT-CTX:
         - field = "VALID-FROM"
         - records = ["TX-VALID-RANGE"; "TX-INFO"; "SCRIPT-CTX"] *)
      match Field_resolver.resolve_qualified_field ctx.linkage_records ctx.linkage_param_names field records with
      | Some result -> Field_resolver.build_field_access_from_result result
      | None ->
          (* Not in linkage — WORKING-STORAGE qualified access.
             The qualifiers are for disambiguation only; resolve the
             leaf field name as a simple variable. *)
          transform_identifier ctx field)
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

(** Check if an arithmetic expression leaf is a LINKAGE datum field.
    LINKAGE fields are Data values in V3 — arithmetic builtins need native
    integers, so we must apply UnIData before using them in COMPUTE/IF. *)
let is_linkage_field_expr ctx expr =
  match expr.node with
  | AEOperand (OpIdentifier id) ->
      Field_resolver.find_field_hierarchical
        ctx.linkage_records ctx.linkage_param_names id <> None
  | AEOperand (OpQualified (field, record)) ->
      Field_resolver.resolve_qualified_field
        ctx.linkage_records ctx.linkage_param_names field [record] <> None
  | _ -> false

(** Optionally wrap a variable with UnIData if it holds a Data value.
    [needs_unwrap] determines whether the unwrap is needed. *)
let maybe_unwrap_int needs_unwrap var_name body =
  if needs_unwrap then
    let unwrapped = fresh_var (var_name ^ "_int") in
    bind_primop PUnIData [TVar var_name] unwrapped (body unwrapped)
  else
    body var_name

(** Transform arithmetic expression.
    LINKAGE datum fields are Data in V3 — automatically applies UnIData
    when a leaf operand resolves to a LINKAGE field. *)
let rec transform_arith_expr ctx expr =
  match expr.node with
  | AEOperand op -> transform_operand ctx op
  | AEBinary (left, op, right) ->
      let k = fresh_cont "arith" in
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let result_var = fresh_var "result" in
      let left_is_data = is_linkage_field_expr ctx left in
      let right_is_data = is_linkage_field_expr ctx right in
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
                  maybe_unwrap_int left_is_data x (fun x_ref ->
                    maybe_unwrap_int right_is_data y (fun y_ref ->
                      TPrimApp (transform_arith_op op,
                        [ TVar x_ref; TVar y_ref ], k))) ) ) )

(** Transform condition.
    Like transform_arith_expr, automatically applies UnIData to LINKAGE
    datum field operands used in integer comparisons. *)
let rec transform_condition ctx cond =
  match cond.node with
  | CondCompare (left, op, right) ->
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let k = fresh_cont "cmp" in
      let left_is_data = is_linkage_field_expr ctx left in
      let right_is_data = is_linkage_field_expr ctx right in
      TLet
        ( x,
          transform_arith_expr ctx left,
          TLet
            ( y,
              transform_arith_expr ctx right,
              (* Unwrap LINKAGE fields from Data to integer, then compare *)
              maybe_unwrap_int left_is_data x (fun x_ref ->
                maybe_unwrap_int right_is_data y (fun y_ref ->
                  let xv = TVar x_ref and yv = TVar y_ref in
                  match op with
                  | Equal -> TPrimApp (PEq, [ xv; yv ], k)
                  | NotEqual ->
                      let eq_result = fresh_var "eq_result" in
                      TLet
                        ( eq_result,
                          TPrimApp (PEq, [ xv; yv ], k),
                          TIf
                            ( TVar eq_result,
                              mk_value (VBool false),
                              mk_value (VBool true) ) )
                  | LessThan -> TPrimApp (PLt, [ xv; yv ], k)
                  | NotLessThan ->
                      let lt_result = fresh_var "lt_result" in
                      TLet
                        ( lt_result,
                          TPrimApp (PLt, [ xv; yv ], k),
                          TIf
                            ( TVar lt_result,
                              mk_value (VBool false),
                              mk_value (VBool true) ) )
                  | GreaterThan ->
                      TPrimApp (PLt, [ yv; xv ], k)
                  | NotGreaterThan ->
                      let gt_result = fresh_var "gt_result" in
                      TLet
                        ( gt_result,
                          TPrimApp (PLt, [ yv; xv ], k),
                          TIf
                            ( TVar gt_result,
                              mk_value (VBool false),
                              mk_value (VBool true) ) ) )) ) )
  | CondIdentifier (cond_name, var_name) ->
      (* Check if var_name has condition-name cond_name *)
      (* Note: parser gives us (condition_name, variable_name) *)
      (* For simple case, var_name is the variable, for qualified we need to resolve it *)
      let resolved_var_term = 
        if var_name = "" then
          (* Single identifier condition - need to find which variable it belongs to *)
          (try
             let var, _ = List.find (fun (_v, conds) ->
               List.exists (fun (c, _) -> c = cond_name) conds
             ) ctx.condition_values in
             (* Transform the variable name to get the actual term *)
             transform_identifier ctx var
           with Not_found ->
             Error.raise (UndefinedCondition ("<unknown>", cond_name)))
        else
          (* Transform the identifier to get the proper term (might be TSelect) *)
          transform_identifier ctx var_name
      in
      (* Now we need to find the actual variable name for looking up conditions *)
      let var_for_conditions =
        if var_name = "" then
          (* Find which variable has this condition *)
          (try
             let var, _ = List.find (fun (_v, conds) ->
               List.exists (fun (c, _) -> c = cond_name) conds
             ) ctx.condition_values in
             var
           with Not_found -> 
             Error.raise (UndefinedCondition ("<unknown>", cond_name)))
        else
          var_name
      in
      (try
         let conditions = List.assoc var_for_conditions ctx.condition_values in
         let cond_value = List.assoc cond_name conditions in
         (* Transform to equality check: var == value *)
         (* Try to parse as integer first, fall back to string *)
         let value_term = 
           try mk_value (VInt (int_of_string cond_value))
           with Failure _ -> mk_value (VString cond_value)
         in
         let k = fresh_cont "cond_check" in
         TPrimApp (PEq, [ resolved_var_term; value_term ], k)
       with Not_found ->
         (* Condition not found - this is an error *)
         Error.raise (UndefinedCondition (var_for_conditions, cond_name)))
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
  | CondQualified (cond_name, field, record) ->
      (* Check qualified condition: cond-name OF field OF record *)
      let field_term = TSelect (transform_identifier ctx record, field) in
      TApp
        ( mk_value (VBuiltin "hasCondition"),
          [ field_term; mk_value (VString cond_name) ] )

(** Wrap arithmetic result with ON SIZE ERROR / NOT ON SIZE ERROR handlers.
    UPLC has unbounded integers, so overflow cannot occur natively. We always
    execute the main body followed by NOT ON SIZE ERROR (if present). The
    ON SIZE ERROR branch is compiled but never reached — it exists for forward
    compatibility with application-level range checking. *)
and wrap_size_error_handlers ctx body not_on_size_error _on_size_error =
  match not_on_size_error with
  | Some stmts ->
      (* Sequence: execute main body, then NOT ON SIZE ERROR handler *)
      let handler_body = transform_stmts ctx stmts in
      Utils.CpsPatterns.sequence [body; handler_body]
  | None -> body

(** Transform statement *)
and transform_stmt ctx stmt =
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
      (* Handle different destination types *)
      (match dest with
       | OpIdentifier id ->
           (* Simple variable assignment *)
           TLet (id, src_term, mk_value VUnit)
       | OpArrayAccess (arr, indices) ->
           (* Array element assignment - update the array and rebind it *)
           (match indices with
            | [idx] ->
                (* Single dimension array update *)
                let arr_term = transform_identifier ctx arr in
                let idx_term = transform_operand ctx idx in
                let updated_list = 
                  match idx with
                  | OpInteger n ->
                      (* Constant index - use optimized version *)
                      ListUpdate.update_at_index arr_term n src_term
                  | _ ->
                      (* Dynamic index *)
                      ListUpdate.update_at_dynamic_index arr_term idx_term src_term
                in
                (* Rebind the array variable with the updated list *)
                TLet (arr, updated_list, mk_value VUnit)
            | _ ->
                (* Multi-dimensional arrays not yet supported *)
                Error.raise (UnsupportedPattern "Multi-dimensional array assignment not yet implemented"))
       | OpQualified (field, record) ->
           (* Check if this is really a field OF array(idx) pattern *)
           if String.contains record '(' then
             (* This is parsed as OpQualified but should be field access on array element *)
             Error.raise (UnsupportedPattern 
               (Printf.sprintf "Field access on array elements (like %s OF %s) is not yet supported. Consider using a temporary variable." field record))
           else
             (* Regular field assignment - needs special handling *)
             Error.raise (UnsupportedPattern "Qualified field assignment in MOVE not yet implemented")
       | OpQualifiedArray (_field, _arr, _indices) ->
           (* Qualified array element assignment: field OF array(idx) *)
           (* This is like array assignment but we need to update a field within the array element *)
           Error.raise (UnsupportedPattern "Qualified array field assignment in MOVE not yet implemented")
       | _ ->
           Error.raise (UnsupportedPattern "Invalid destination in MOVE statement"))
  | AddStmt { source = src; dest; on_size_error; not_on_size_error } ->
      let add_body =
        match dest with
        | OpIdentifier id ->
            Utils.CpsPatterns.binary_op_assign PAdd
              (transform_identifier ctx id)
              (transform_operand ctx src.node)
              id "add"
        | OpArrayAccess (arr, indices) ->
            (match indices with
             | [idx] ->
                 (* Single dimension array update with addition *)
                 let arr_term = transform_identifier ctx arr in
                 let current_val = transform_operand ctx (OpArrayAccess (arr, indices)) in
                 let k_add = fresh_cont "add_arr" in
                 let sum = fresh_var "sum" in
                 let src_val = transform_operand ctx src.node in
                 let cont_body =
                   let idx_term = transform_operand ctx idx in
                   let updated_list =
                     match idx with
                     | OpInteger n ->
                         ListUpdate.update_at_index arr_term n (TVar sum)
                     | _ ->
                         ListUpdate.update_at_dynamic_index arr_term idx_term (TVar sum)
                   in
                   TLet (arr, updated_list, mk_value VUnit)
                 in
                 TLetCont (k_add, [sum], cont_body,
                   TPrimApp (PAdd, [current_val; src_val], k_add))
             | _ ->
                 Error.raise (UnsupportedPattern "Multi-dimensional array arithmetic not yet implemented"))
        | _ ->
            Error.raise (UnsupportedPattern "Complex destination in ADD not yet implemented")
      in
      (* UPLC has unbounded integers — ON SIZE ERROR can never trigger natively.
         We compile the normal path and the NOT ON SIZE ERROR handler. *)
      wrap_size_error_handlers ctx add_body not_on_size_error on_size_error
  | SubtractStmt { source = src; dest; on_size_error; not_on_size_error } ->
      let sub_body =
        match dest with
        | OpIdentifier id ->
            Utils.CpsPatterns.binary_op_assign PSub
              (transform_identifier ctx id)
              (transform_operand ctx src.node)
              id "sub"
        | OpArrayAccess (arr, indices) ->
            (match indices with
             | [idx] ->
                 (* Single dimension array update with subtraction *)
                 let arr_term = transform_identifier ctx arr in
                 let current_val = transform_operand ctx (OpArrayAccess (arr, indices)) in
                 let k_sub = fresh_cont "sub_arr" in
                 let diff = fresh_var "diff" in
                 let src_val = transform_operand ctx src.node in
                 let cont_body =
                   let idx_term = transform_operand ctx idx in
                   let updated_list =
                     match idx with
                     | OpInteger n ->
                         ListUpdate.update_at_index arr_term n (TVar diff)
                     | _ ->
                         ListUpdate.update_at_dynamic_index arr_term idx_term (TVar diff)
                   in
                   TLet (arr, updated_list, mk_value VUnit)
                 in
                 TLetCont (k_sub, [diff], cont_body,
                   TPrimApp (PSub, [current_val; src_val], k_sub))
             | _ ->
                 Error.raise (UnsupportedPattern "Multi-dimensional array arithmetic not yet implemented"))
        | _ ->
            Error.raise (UnsupportedPattern "Complex destination in SUBTRACT not yet implemented")
      in
      wrap_size_error_handlers ctx sub_body not_on_size_error on_size_error
  | ComputeStmt { dest; expr; on_size_error; not_on_size_error } ->
      let compute_body =
        TLet (dest, transform_arith_expr ctx expr, mk_value VUnit)
      in
      wrap_size_error_handlers ctx compute_body not_on_size_error on_size_error
  | ValidateStmt vtype -> transform_validate ctx vtype
  | AssertStmt atype -> transform_assert ctx atype
  | RejectStmt reason ->
      let msg =
        match reason with Some r -> r | None -> "Transaction rejected"
      in
      TError msg
  | EvaluateStmt { expr; when_clauses; when_other } ->
      transform_evaluate ctx expr when_clauses when_other
  | PerformStmt perform ->
      transform_perform_stmt ctx perform
  | InspectStmt { target; tallying; for_what } ->
      transform_inspect ctx target tallying for_what
  | GobackStmt ret -> (
      (* GOBACK RETURNING value - this should halt execution with the return value *)
      match ret with
      | Some op -> THalt (transform_operand ctx op)
      | None -> THalt (mk_value VUnit)  (* GO-BACK without RETURNING acts like ACCEPT *))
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
  | StringStmt s ->
      (* STRING concatenates sources into target *)
      transform_string_stmt ctx s
  | UnstringStmt u ->
      (* UNSTRING splits source into targets *)
      transform_unstring_stmt ctx u
  | SetStmt s ->
      (* SET statement for index variables and condition names *)
      transform_set_stmt ctx s
  | SearchStmt s ->
      (* SEARCH statement for table lookups *)
      transform_search_stmt ctx s
  | CallStmt c ->
      (* CALL statement - map to function application or builtin *)
      transform_call_stmt ctx c

(** Transform STRING statement *)
and transform_string_stmt ctx s =
  (* STRING concatenates sources into the target variable *)
  (* For simplicity, we'll concatenate all sources *)
  let concat_sources sources =
    match sources with
    | [] -> mk_value (VString "")
    | [(op, _delim)] ->
        (* Single source, just use it *)
        transform_operand ctx op
    | (first_op, _) :: rest ->
        (* Multiple sources - concatenate them *)
        List.fold_left (fun acc_term (op, _delim) ->
          let k = fresh_cont "concat_k" in
          let result = fresh_var "concat_result" in
          TLetCont (
            k,
            [result],
            TVar result,
            TPrimApp (PConcat, [acc_term; transform_operand ctx op], k)
          )
        ) (transform_operand ctx first_op) rest
  in
  
  (* Store result in target variable *)
  let result_term = concat_sources s.sources in
  TLet (s.target, result_term, mk_value VUnit)

(** Transform UNSTRING statement.

    Splits a source ByteString by the first delimiter and assigns substrings to
    target variables in order. Uses a recursive delimiter-search function
    (via fix combinator) that scans byte-by-byte with SliceByteString/EqualsByteString.

    Generated code structure (for N targets, 1 delimiter):
      let src = <source>
      let delim = <first delimiter>
      let src_len = lengthOfByteString(src)
      let delim_len = lengthOfByteString(delim)
      let find_delim = fix(λself. λpos.
          if pos + delim_len > src_len then -1
          else if equalsByteString(sliceByteString(pos, delim_len, src), delim) then pos
          else self(pos + 1))
      let pos0 = 0
      -- for each target:
      let dp = find_delim(pos_i)
      let target_i = if dp < 0 then sliceByteString(pos_i, src_len - pos_i, src)
                     else sliceByteString(pos_i, dp - pos_i, src)
      let pos_{i+1} = dp + delim_len
      ... *)
and transform_unstring_stmt ctx u =
  match u.targets with
  | [] -> mk_value VUnit
  | _ ->
      let source_term = transform_operand ctx u.source in
      (* Use the first delimiter (OR-list delimiters not yet supported for multi) *)
      let delim_term = match u.delimiters with
        | d :: _ -> transform_operand ctx d
        | [] -> mk_value (VString ",")  (* default delimiter *)
      in

      let src_var = fresh_var "unsrc" in
      let delim_var = fresh_var "undelim" in

      (* Build: let src = source, let delim = delimiter, then split logic *)
      TLet (src_var, source_term,
        TLet (delim_var, delim_term,
          (* Get lengths *)
          bind_primop PLengthOfByteString [TVar src_var] "unsrc_len" (
            bind_primop PLengthOfByteString [TVar delim_var] "undelim_len" (

              (* Build the recursive find-delimiter function:
                 fix(λself. λpos.
                   let end_pos = pos + delim_len in
                   if end_pos > src_len then -1
                   else let substr = sliceByteString(pos, delim_len, src) in
                        if equalsByteString(substr, delim) then pos
                        else self(pos + 1)) *)
              let find_fn = fresh_var "find_delim" in
              let self_name = "self" in
              let pos_param = fresh_var "pos" in

              let find_body =
                let end_pos = fresh_var "end_pos" in
                let k_add = fresh_cont "fadd" in
                let past_end = fresh_var "past_end" in
                let k_gt = fresh_cont "fgt" in
                let substr = fresh_var "substr" in
                let k_slice = fresh_cont "fslice" in
                let matches = fresh_var "matches" in
                let k_eq = fresh_cont "feq" in
                let next_pos = fresh_var "next_pos" in
                let k_inc = fresh_cont "finc" in

                (* end_pos = pos + delim_len *)
                TLetCont (k_add, [end_pos],
                  (* past_end = end_pos > src_len (i.e., src_len < end_pos) *)
                  TLetCont (k_gt, [past_end],
                    TIf (TVar past_end,
                      (* Past end of string — delimiter not found, return -1 *)
                      mk_value (VInt (-1)),
                      (* Check substring at pos *)
                      TLetCont (k_slice, [substr],
                        TLetCont (k_eq, [matches],
                          TIf (TVar matches,
                            (* Found delimiter at pos *)
                            TVar pos_param,
                            (* Not found — try next position *)
                            TLetCont (k_inc, [next_pos],
                              TApp (TVar self_name, [TVar next_pos]),
                              TPrimApp (PAdd, [TVar pos_param; mk_value (VInt 1)], k_inc))),
                          TPrimApp (PEqualsByteString, [TVar substr; TVar delim_var], k_eq)),
                        TPrimApp (PSliceByteString,
                          [TVar pos_param; TVar "undelim_len"; TVar src_var], k_slice))),
                    TPrimApp (PLt, [TVar "unsrc_len"; TVar end_pos], k_gt)),
                  TPrimApp (PAdd, [TVar pos_param; TVar "undelim_len"], k_add))
              in

              (* Wrap find function in fix combinator *)
              let find_defn =
                TApp (mk_value (VBuiltin "fix"), [
                  TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
                    TApp (mk_value (VBuiltin "lambda"), [mk_var pos_param;
                      find_body])])])
              in

              (* Now generate split logic for each target.
                 For each target, find delimiter position, extract substring. *)
              let rec gen_splits pos_var targets =
                match targets with
                | [] -> mk_value VUnit
                | [last_target] ->
                    (* Last target: assign rest of string *)
                    let rest_len = fresh_var "rest_len" in
                    let k_sub = fresh_cont "rsub" in
                    let rest_str = fresh_var "rest_str" in
                    let k_rslice = fresh_cont "rslice" in
                    TLetCont (k_sub, [rest_len],
                      TLetCont (k_rslice, [rest_str],
                        TLet (last_target, TVar rest_str, mk_value VUnit),
                        TPrimApp (PSliceByteString,
                          [TVar pos_var; TVar rest_len; TVar src_var], k_rslice)),
                      TPrimApp (PSub, [TVar "unsrc_len"; TVar pos_var], k_sub))
                | target :: rest ->
                    let dp = fresh_var "dp" in
                    let dp_neg = fresh_var "dp_neg" in
                    let k_dp = fresh_cont "fdp" in
                    let k_neg = fresh_cont "fneg" in
                    let part_len = fresh_var "plen" in
                    let k_plen = fresh_cont "fplen" in
                    let part_str = fresh_var "pstr" in
                    let k_pslice = fresh_cont "fpslice" in
                    let next_pos = fresh_var "npos" in
                    let k_npos = fresh_cont "fnpos" in

                    (* dp = find_delim(pos) *)
                    TLet (dp, TApp (TVar find_fn, [TVar pos_var]),
                      (* dp_neg = dp < 0 *)
                      TLetCont (k_neg, [dp_neg],
                        TIf (TVar dp_neg,
                          (* No more delimiters — assign rest to this target *)
                          gen_splits pos_var [target],
                          (* Found delimiter — extract substring and continue *)
                          TLetCont (k_plen, [part_len],
                            TLetCont (k_pslice, [part_str],
                              TLet (target, TVar part_str,
                                TLetCont (k_npos, [next_pos],
                                  gen_splits next_pos rest,
                                  TPrimApp (PAdd, [TVar dp; TVar "undelim_len"], k_npos))),
                              TPrimApp (PSliceByteString,
                                [TVar pos_var; TVar part_len; TVar src_var], k_pslice)),
                            TPrimApp (PSub, [TVar dp; TVar pos_var], k_plen))),
                        TLetCont (k_dp, [dp_neg],
                          TVar dp_neg,
                          TPrimApp (PLt, [TVar dp; mk_value (VInt 0)], k_dp))))
              in

              let pos0 = fresh_var "pos0" in
              TLet (find_fn, find_defn,
                TLet (pos0, mk_value (VInt 0),
                  gen_splits pos0 u.targets))))))

(** Transform SET statement *)
and transform_set_stmt ctx = function
  | SetIndex (id, value) ->
      (* SET index TO value - simple assignment *)
      let value_term = transform_operand ctx value in
      TLet (id, value_term, mk_value VUnit)
  | SetCondition (id, bool_val) ->
      (* SET condition-name TO TRUE/FALSE *)
      (* Look up the condition value and set the associated variable *)
      (* First find which variable this condition belongs to *)
      let rec find_condition = function
        | [] -> None
        | (var_name, conditions) :: rest ->
            match List.assoc_opt id conditions with
            | Some true_val -> Some (var_name, true_val)
            | None -> find_condition rest
      in
      match find_condition ctx.condition_values with
      | Some (var_name, true_val) ->
          (* For condition names, we set the variable to the value that makes the condition true *)
          if bool_val then
            (* SET TO TRUE - set to the condition's value *)
            TLet (var_name, mk_value (VString true_val), mk_value VUnit)
          else
            (* SET TO FALSE - set to something else (e.g., empty string) *)
            TLet (var_name, mk_value (VString ""), mk_value VUnit)
      | None ->
          (* Not a condition name - treat as a boolean variable *)
          let bool_term = if bool_val then mk_value (VBool true) else mk_value (VBool false) in
          TLet (id, bool_term, mk_value VUnit)

(** Transform SEARCH statement *)
and transform_search_stmt ctx = function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      (* SEARCH performs a linear search through a table *)
      (* We'll implement this as a loop that checks each element *)
      (* For now, we'll generate a simplified version *)
      let index_var = match varying with
        | Some v -> v
        | None -> table_name ^ "_idx"  (* Default index name *)
      in
      (* Initialize index to 1 *)
      let init_index = TLet (index_var, mk_value (VInt 1), 
        (* For each WHEN clause, check condition and execute statements *)
        let rec build_search_loop clauses =
          match clauses with
          | [] ->
              (* No more WHEN clauses - execute AT END *)
              transform_stmts ctx at_end
          | (cond, stmts) :: rest ->
              (* Check this condition *)
              let cond_term = transform_condition ctx cond in
              let then_branch = transform_stmts ctx stmts in
              let else_branch = build_search_loop rest in
              TIf (cond_term, then_branch, else_branch)
        in
        build_search_loop when_clauses
      ) in
      init_index
  | SearchAll { table_name; at_end; when_clause } ->
      (* SEARCH ALL: iterate through the table list testing each element
         against the WHEN condition. In UPLC, tables are lists so we use
         a linear scan (binary search requires random access which lists
         don't support). Uses NullList/HeadList/TailList with fix combinator. *)
      let (cond, stmts) = when_clause in
      let table_term = transform_identifier ctx table_name in
      let cond_term = transform_condition ctx cond in
      let found_branch = transform_stmts ctx stmts in
      let not_found_branch = transform_stmts ctx at_end in

      let search_fn = fresh_var "search" in
      let list_param = fresh_var "lst" in
      let is_empty = fresh_var "empty" in
      let k_null = fresh_cont "snull" in
      let _elem = fresh_var "elem" in
      let rest = fresh_var "rest" in

      (* Build recursive search: fix(λself. λlst.
           if nullList(lst) then at_end
           else if cond then found_body  -- condition tests current head
           else self(tailList(lst))) *)
      let search_body =
        TLetCont (k_null, [is_empty],
          TIf (TVar is_empty,
            not_found_branch,
            TIf (cond_term,
              found_branch,
              bind_primop PTailList [TVar list_param] rest
                (TApp (TVar "self", [TVar rest])))),
          TPrimApp (PNullList, [TVar list_param], k_null))
      in

      TLet (search_fn,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [mk_var "self";
            TApp (mk_value (VBuiltin "lambda"), [mk_var list_param;
              search_body])])]),
        TApp (TVar search_fn, [table_term]))

(** Transform CALL statement *)
and transform_call_stmt ctx call =
  (* Map CALL targets to UPLC operations *)
  let target_term = match call.call_target with
    | CallLiteral name ->
        (* Map known builtin function names to UPLC primitives *)
        (match String.lowercase_ascii name with
         | "sha256" -> 
             (* SHA256 hash function *)
             let k = fresh_cont "sha256_cont" in
             (match call.using_params, call.returning with
              | [input], Some result ->
                  (* CALL "sha256" USING input RETURNING result *)
                  let input_term = transform_operand ctx input in
                  let hash_result = fresh_var "hash_result" in
                  TLetCont (
                    k,
                    [hash_result],
                    TLet (result, TVar hash_result, mk_value VUnit),
                    TPrimApp (PSha256, [input_term], k)
                  )
              | _ ->
                  Error.raise (InvalidCallUsage "sha256 requires one input and a return variable"))
         | "blake2b" ->
             (* Blake2b hash function *)
             let k = fresh_cont "blake2b_cont" in
             (match call.using_params, call.returning with
              | [input], Some result ->
                  let input_term = transform_operand ctx input in
                  let hash_result = fresh_var "hash_result" in
                  TLetCont (
                    k,
                    [hash_result],
                    TLet (result, TVar hash_result, mk_value VUnit),
                    TPrimApp (PBlake2b_256, [input_term], k)
                  )
              | _ ->
                  Error.raise (InvalidCallUsage "blake2b requires one input and a return variable"))
         | "get-current-time" ->
             (* Get current block time *)
             (match call.using_params, call.returning with
              | [], Some result ->
                  (* Look for current time in script context *)
                  let time_term = 
                    match Utils.FieldResolver.find_field_in_linkage 
                      ctx.linkage_fields ctx.linkage_param_names 
                      ["CURRENT-TIME"; "SCR-CURRENT-TIME"] with
                    | Some field_info -> 
                        TSelect (mk_var field_info.param_name, field_info.field_name)
                    | None ->
                        Error.raise (FieldNotFound "CURRENT-TIME")
                  in
                  TLet (result, time_term, mk_value VUnit)
              | [], None ->
                  (* No return value - just unit *)
                  mk_value VUnit
              | _ ->
                  Error.raise (InvalidCallUsage "get-current-time takes no parameters"))
         | _ ->
             (* Unknown function - generate error *)
             TError (Printf.sprintf "Unknown function: %s" name))
    | CallIdentifier id ->
        (* Identifier-based call - could be a stored function name or contract reference *)
        (* For now, generate an error as we don't support dynamic calls yet *)
        TError (Printf.sprintf "Dynamic CALL not yet implemented: %s" id)
  in
  target_term

(** Transform multiple statements *)
and transform_stmts ctx stmts =
  Utils.CpsPatterns.sequence (List.map (transform_stmt ctx) stmts)

(** Transform VALIDATE statement *)
and transform_validate ctx = function
  | ValidateSignature id ->
      (* VALIDATE SIGNATURE: check if the given PKH is in transaction signatories.
         In Plutus V3, signatories are at txInfo field 8 (a list of PubKeyHash Data).
         We extract the list via unConstrData + unListData, then iterate with
         NullList/HeadList/TailList using a recursive function via fix combinator. *)
      let pkh_to_check = transform_identifier ctx id in

      let context_param = find_txinfo_var ctx.linkage_param_names
      in

      (* Build the recursive signatory check function:
         let check_sig = fix(λself. λsigs. λpkh.
           if nullList(sigs) then error("Signature not found")
           else if equalsData(headList(sigs), pkh) then unit
           else self(tailList(sigs), pkh)) *)
      let self_name = "self" in
      let sigs_param = fresh_var "sigs" in
      let pkh_param = fresh_var "pkh" in
      let check_fn = fresh_var "check_sig" in

      let check_body =
        let k_null = fresh_cont "null" in
        let is_empty = fresh_var "empty" in
        let k_head = fresh_cont "head" in
        let current_sig = fresh_var "sig" in
        let k_cmp = fresh_cont "cmp" in
        let is_match = fresh_var "match" in
        let k_tail = fresh_cont "tail" in
        let rest_sigs = fresh_var "rest" in

        TLetCont (k_null, [is_empty],
          TIf (TVar is_empty,
            TError "Signature not found",
            TLetCont (k_head, [current_sig],
              TLetCont (k_cmp, [is_match],
                TIf (TVar is_match,
                  mk_value VUnit,  (* Signature found — success *)
                  TLetCont (k_tail, [rest_sigs],
                    TApp (TVar self_name, [TVar rest_sigs; TVar pkh_param]),
                    TPrimApp (PTailList, [TVar sigs_param], k_tail))),
                TPrimApp (PEqualsData, [TVar current_sig; TVar pkh_param], k_cmp)),
              TPrimApp (PHeadList, [TVar sigs_param], k_head))),
          TPrimApp (PNullList, [TVar sigs_param], k_null))
      in

      (* Extract signatories from txInfo (V3 field 8), then build the recursive
         check function and call it. The extraction chain uses bind_primop (TLetCont)
         as the outermost structure so CpsPatterns.sequence doesn't discard the
         function call — sequence replaces the body of TLet but wraps TLetCont. *)
      let sig_idx = Cabol_common.Plutus_v3.TxInfo.signatories in
      extract_txinfo_field context_param sig_idx "sig_data" (
        bind_primop PUnListData [TVar "sig_data"] "sig_list" (
          TLet (check_fn,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
                TApp (mk_value (VBuiltin "lambda"), [mk_var sigs_param;
                  TApp (mk_value (VBuiltin "lambda"), [mk_var pkh_param;
                    check_body])])])]),
            TApp (mk_var check_fn, [TVar "sig_list"; pkh_to_check]))))
  | ValidateTimeAfter id ->
      (* VALIDATE TIME-RANGE IS AFTER: check if tx valid range starts after timestamp.
         In Plutus V3, validRange is at txInfo field 7. The POSIXTimeRange is:
           Interval = Constr 0 [LowerBound, UpperBound]
           LowerBound = Constr 0 [Extended, Closure]
           Extended = NegInf (Constr 0 []) | Finite (Constr 1 [time]) | PosInf (Constr 2 [])
         We extract the lower bound's Finite time and compare. *)
      let deadline_timestamp = transform_identifier ctx id in

      (* Find context LINKAGE param (bound to txInfo Data by V3 preamble).
         Falls back to the preamble's default "v3txInfo" binding. *)
      let context_param = find_txinfo_var ctx.linkage_param_names in

      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      (* Extract validRange from txInfo, then lower bound's time value:
         unConstrData(context) → field 7 → unConstrData(interval) →
         field 0 (lowerBound) → unConstrData(lowerBound) →
         field 0 (extended) → unConstrData(extended) →
         field 0 (finite value) → unIData → integer *)
      bind_primop PUnConstrData [TVar context_param] "time_ctx_pair" (
        bind_primop PSndPair [TVar "time_ctx_pair"] "time_ctx_fields" (
          access_field_at "time_ctx_fields" vr_idx "time_vr_data" (
            bind_primop PUnConstrData [TVar "time_vr_data"] "time_vr_pair" (
              bind_primop PSndPair [TVar "time_vr_pair"] "time_vr_fields" (
                (* Field 0 of Interval: LowerBound *)
                bind_primop PHeadList [TVar "time_vr_fields"] "time_lb_data" (
                  bind_primop PUnConstrData [TVar "time_lb_data"] "time_lb_pair" (
                    bind_primop PSndPair [TVar "time_lb_pair"] "time_lb_fields" (
                      (* Field 0 of LowerBound: Extended *)
                      bind_primop PHeadList [TVar "time_lb_fields"] "time_ext_data" (
                        bind_primop PUnConstrData [TVar "time_ext_data"] "time_ext_pair" (
                          bind_primop PSndPair [TVar "time_ext_pair"] "time_ext_fields" (
                            (* Field 0 of Finite (Constr 1): the time value *)
                            bind_primop PHeadList [TVar "time_ext_fields"] "time_val_data" (
                              bind_primop PUnIData [TVar "time_val_data"] "time_range_start" (
                                (* Bind the deadline value. Apply UnIData only if it's a LINKAGE
                                   datum field (Data); COMPUTE results are already native int. *)
                                let dl_var = fresh_var "deadline" in
                                let dl_is_data = Field_resolver.find_field_hierarchical
                                  ctx.linkage_records ctx.linkage_param_names id <> None in
                                TLet (dl_var, deadline_timestamp,
                                  maybe_unwrap_int dl_is_data dl_var (fun dl_ref ->
                                    (* Compare: range_start > deadline (i.e., deadline < range_start) *)
                                    let k = fresh_cont "validate_time" in
                                    let cond_var = fresh_var "time_valid" in
                                    TLetCont (k, [cond_var],
                                      TIf (TVar cond_var,
                                        mk_value VUnit,
                                        TError "Transaction not valid yet"),
                                      TPrimApp (PLt, [TVar dl_ref; TVar "time_range_start"], k)))))))))))))))))
  | ValidateTimeBefore id ->
      (* VALIDATE TIME-RANGE IS BEFORE: check if tx valid range ends before timestamp.
         Extract the upper bound's Finite time and compare. *)
      let expiry_timestamp = transform_identifier ctx id in

      let context_param = find_txinfo_var ctx.linkage_param_names in

      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      (* Extract upper bound time from validRange:
         unConstrData(context) → field 7 → unConstrData(interval) →
         field 1 (upperBound) → unConstrData(upperBound) →
         field 0 (extended) → unConstrData(extended) →
         field 0 (finite value) → unIData → integer *)
      bind_primop PUnConstrData [TVar context_param] "time_ctx_pair" (
        bind_primop PSndPair [TVar "time_ctx_pair"] "time_ctx_fields" (
          access_field_at "time_ctx_fields" vr_idx "time_vr_data" (
            bind_primop PUnConstrData [TVar "time_vr_data"] "time_vr_pair" (
              bind_primop PSndPair [TVar "time_vr_pair"] "time_vr_fields" (
                (* Field 1 of Interval: UpperBound *)
                bind_primop PTailList [TVar "time_vr_fields"] "time_ub_tail" (
                  bind_primop PHeadList [TVar "time_ub_tail"] "time_ub_data" (
                    bind_primop PUnConstrData [TVar "time_ub_data"] "time_ub_pair" (
                      bind_primop PSndPair [TVar "time_ub_pair"] "time_ub_fields" (
                        (* Field 0 of UpperBound: Extended *)
                        bind_primop PHeadList [TVar "time_ub_fields"] "time_ext_data" (
                          bind_primop PUnConstrData [TVar "time_ext_data"] "time_ext_pair" (
                            bind_primop PSndPair [TVar "time_ext_pair"] "time_ext_fields" (
                              (* Field 0 of Finite (Constr 1): the time value *)
                              bind_primop PHeadList [TVar "time_ext_fields"] "time_val_data" (
                                bind_primop PUnIData [TVar "time_val_data"] "time_range_end" (
                                  (* Bind the expiry value. Apply UnIData only if it's a LINKAGE
                                     datum field (Data); COMPUTE results are already native int. *)
                                  let exp_var = fresh_var "expiry" in
                                  let exp_is_data = Field_resolver.find_field_hierarchical
                                    ctx.linkage_records ctx.linkage_param_names id <> None in
                                  TLet (exp_var, expiry_timestamp,
                                    maybe_unwrap_int exp_is_data exp_var (fun exp_ref ->
                                      (* Compare: range_end < expiry *)
                                      let k = fresh_cont "validate_time" in
                                      let cond_var = fresh_var "time_valid" in
                                      TLetCont (k, [cond_var],
                                        TIf (TVar cond_var,
                                          mk_value VUnit,
                                          TError "Transaction expired"),
                                        TPrimApp (PLt, [TVar "time_range_end"; TVar exp_ref], k))))))))))))))))))


(** Transform ASSERT statement.

    Assertions are expanded into CPS code that destructures V3 ScriptContext
    to validate transaction properties. Each assertion extracts the relevant
    field from txInfo and compares using EqualsData.

    V3 TxInfo fields used:
    - outputs (field 2): List of TxOut for output assertions
    - mint (field 4): Value map for minted value assertions

    V3 TxOut = Constr 0 [address, value, datum, referenceScript] *)
and transform_assert ctx = function
  | AssertOutputHasValue (n, id) ->
      (* ASSERT OUTPUT n HAS VALUE x:
         Extract txInfo.outputs[n].value and compare with x using EqualsData.
         Error if not equal. *)
      let expected_val = mk_var (lookup_var ctx id) in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let outputs_var = fresh_var "outputs" in
      let output_data = fresh_var "txout" in
      let out_fields = fresh_var "outfields" in
      let out_value = fresh_var "outvalue" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in

      (* Extract outputs list from txInfo field 2 *)
      extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_var
        (* Get the nth output from the list *)
        (access_field_at outputs_var n output_data
          (* Unpack TxOut to get field list *)
          (unpack_constr_fields output_data out_fields
            (* Get value field (index 1) *)
            (access_field_at out_fields Cabol_common.Plutus_v3.TxOut.value out_value
              (* Compare output value with expected using EqualsData *)
              (TLetCont (k_eq, [cmp_result],
                TIf (TVar cmp_result,
                  mk_value VUnit,
                  TError (Printf.sprintf "ASSERT OUTPUT %d HAS VALUE %s failed" n id)),
                TPrimApp (PEqualsData, [TVar out_value; expected_val], k_eq))))))

  | AssertOutputHasDatum (n, id) ->
      (* ASSERT OUTPUT n HAS DATUM x:
         Extract txInfo.outputs[n].datum and compare with x using EqualsData.
         OutputDatum can be NoOutputDatum (0), OutputDatumHash (1), or
         OutputDatum (2) — we handle OutputDatum (inline datum, tag 2). *)
      let expected_datum = mk_var (lookup_var ctx id) in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let outputs_var = fresh_var "outputs" in
      let output_data = fresh_var "txout" in
      let out_fields = fresh_var "outfields" in
      let out_datum_field = fresh_var "outdatum" in
      let datum_pair = fresh_var "dpair" in
      let datum_fields = fresh_var "dfields" in
      let actual_datum = fresh_var "adatum" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in

      (* Extract outputs list, get nth output, get datum field (index 2) *)
      extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_var
        (access_field_at outputs_var n output_data
          (unpack_constr_fields output_data out_fields
            (access_field_at out_fields Cabol_common.Plutus_v3.TxOut.datum out_datum_field
              (* Unpack OutputDatum to extract the actual datum value *)
              (bind_primop PUnConstrData [TVar out_datum_field] datum_pair
                (bind_primop PSndPair [TVar datum_pair] datum_fields
                  (bind_primop PHeadList [TVar datum_fields] actual_datum
                    (TLetCont (k_eq, [cmp_result],
                      TIf (TVar cmp_result,
                        mk_value VUnit,
                        TError (Printf.sprintf
                          "ASSERT OUTPUT %d HAS DATUM %s failed" n id)),
                      TPrimApp (PEqualsData,
                        [TVar actual_datum; expected_datum], k_eq)))))))))

  | AssertOutputMatches (n, id) ->
      (* ASSERT OUTPUT n MATCHES x:
         Extract txInfo.outputs[n] as Data and compare the entire TxOut
         with x using EqualsData. *)
      let expected_output = mk_var (lookup_var ctx id) in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let outputs_var = fresh_var "outputs" in
      let output_data = fresh_var "txout" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in

      extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_var
        (access_field_at outputs_var n output_data
          (TLetCont (k_eq, [cmp_result],
            TIf (TVar cmp_result,
              mk_value VUnit,
              TError (Printf.sprintf "ASSERT OUTPUT %d MATCHES %s failed" n id)),
            TPrimApp (PEqualsData,
              [TVar output_data; expected_output], k_eq))))

  | AssertMintedValue id ->
      (* ASSERT MINTED VALUE IS x:
         Extract txInfo.mint (field 4) and compare with x using EqualsData. *)
      let expected_mint = mk_var (lookup_var ctx id) in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let mint_data = fresh_var "mint" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in

      extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.mint mint_data
        (TLetCont (k_eq, [cmp_result],
          TIf (TVar cmp_result,
            mk_value VUnit,
            TError (Printf.sprintf "ASSERT MINTED VALUE %s failed" id)),
          TPrimApp (PEqualsData, [TVar mint_data; expected_mint], k_eq)))

(** Transform EVALUATE statement *)
and transform_evaluate ctx expr when_clauses when_other =
  (* Special handling for EVALUATE TRUE *)
  if expr = "TRUE" then
    (* EVALUATE TRUE means we evaluate conditions in order *)
    let default = match when_other with
      | Some stmts -> transform_stmts ctx stmts
      | None -> mk_value VUnit
    in
    let extract_cond vc = match vc.node with
      | Condition cond -> cond
      | ValueCond _ -> Error.raise InvalidEvaluateTrueValue
      | RangeCond _ -> Error.raise InvalidEvaluateTrueValue
    in
    let rec build_chain = function
      | [] -> default
      | (vc, stmts) :: rest ->
          TIf (
            transform_condition ctx (extract_cond vc),
            transform_stmts ctx stmts,
            build_chain rest
          )
    in
    build_chain when_clauses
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
                    Error.raise (UnsupportedPattern "Array access")
                | OpQualified _ ->
                    Error.raise (UnsupportedPattern "Qualified references")
                | OpQualifiedMulti _ ->
                    Error.raise (UnsupportedPattern "Multi-level qualified references")
                | OpQualifiedArray _ ->
                    Error.raise (UnsupportedPattern "Qualified array access")
                | OpFunctionCall _ ->
                    Error.raise (UnsupportedPattern "Function calls")
              in
              (pattern, transform_stmts ctx stmts)
          | Condition cond ->
              (* For conditions in normal EVALUATE, we need to transform differently *)
              ( PWildcard,
                TIf
                  ( transform_condition ctx cond,
                    transform_stmts ctx stmts,
                    mk_value VUnit ) )
          | RangeCond (low, high) ->
              (* WHEN low THRU high → low <= expr AND expr <= high *)
              let expr_term = mk_var expr_var in
              let low_term = transform_operand ctx low in
              let high_term = transform_operand ctx high in
              let low_var = fresh_var "range_lo" in
              let high_var = fresh_var "range_hi" in
              let ge_var = fresh_var "ge_lo" in
              let le_var = fresh_var "le_hi" in
              let k_ge = fresh_cont "range_ge" in
              let k_le = fresh_cont "range_le" in
              ( PWildcard,
                TLet (low_var, low_term,
                  TLet (high_var, high_term,
                    TLetCont (k_ge, [ge_var],
                      TLetCont (k_le, [le_var],
                        TIf (TVar ge_var,
                          TIf (TVar le_var,
                            transform_stmts ctx stmts,
                            mk_value VUnit),
                          mk_value VUnit),
                        TPrimApp (PLte, [expr_term; TVar high_var], k_le)),
                      TPrimApp (PLte, [TVar low_var; expr_term], k_ge)))) ))
        when_clauses
    in
    let default = Option.map (transform_stmts ctx) when_other in
    TCase (TVar expr_var, cases, default)

(** Transform PERFORM statement *)
and transform_perform_stmt ctx = function
  | PerformParagraph para ->
      (* For simple PERFORM paragraph, we need to call the paragraph *)
      (* In CABOL, paragraphs are transformed to functions, so we just call it *)
      TApp (mk_var para, [])
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying ctx varying from by until body
  | PerformUntil { until; body } ->
      transform_perform_until ctx until body

and transform_perform_varying ctx varying from by until body =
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

(** Transform PERFORM UNTIL: condition-based loop (no counter).
    Generates a recursive function via fix combinator that checks the condition
    each iteration and executes the body until the condition becomes true. *)
and transform_perform_until ctx until body =
  let loop_var = fresh_var "loop" in
  let until_cond = transform_condition ctx until in
  let body_term = transform_stmts ctx body in

  (* Build: let loop = fix(λself. λ_.
       if until_cond then unit
       else let _ = body in self(unit)) in
     loop(unit) *)
  let unit_var = fresh_var "u" in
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
                        mk_var unit_var;
                        TIf
                          ( until_cond,
                            mk_value VUnit,
                            TLet
                              ( fresh_var "body_result",
                                body_term,
                                TApp (mk_var "self", [ mk_value VUnit ]) ) );
                      ] );
                ] );
          ] ),
      TApp (mk_var loop_var, [ mk_value VUnit ]) )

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
  | InspectAnyAsset id ->
      (* INSPECT target TALLYING counter FOR ANY ASSET OF policy_id:
         Extract the mint Value from txInfo (field 4), convert to a map via
         unMapData, iterate entries comparing fstPair against the given policy ID
         using EqualsData. For each matching policy, count the number of tokens
         in the inner map (each inner entry = one distinct asset). *)
      let policy_id_var = lookup_var ctx id in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let mint_data = fresh_var "mint" in
      let mint_entries = fresh_var "mentries" in
      let count_fn = fresh_var "count_assets" in

      let self_name = "self" in
      let entries_param = fresh_var "entries" in
      let acc_param = fresh_var "acc" in

      (* Recursive body: iterate mint map entries, counting matching policies *)
      let count_body =
        let is_empty = fresh_var "empty" in
        let k_null = fresh_cont "null" in
        let entry = fresh_var "entry" in
        let k_head = fresh_cont "head" in
        let entry_policy = fresh_var "epol" in
        let k_fst = fresh_cont "fst" in
        let rest_entries = fresh_var "rest" in
        let k_tail = fresh_cont "tail" in
        let is_match = fresh_var "match" in
        let k_eq = fresh_cont "eq" in
        (* Count tokens in inner map for matched policy entry *)
        let inner_map = fresh_var "imap" in
        let k_snd = fresh_cont "snd" in
        let inner_entries = fresh_var "ientries" in
        let k_umap = fresh_cont "umap" in
        let inner_count_fn = fresh_var "count_inner" in
        let inner_self = "inner_self" in
        let inner_list = fresh_var "ilist" in
        let inner_acc = fresh_var "iacc" in
        let inner_empty = fresh_var "iempty" in
        let k_inull = fresh_cont "inull" in
        let inner_tail = fresh_var "itail" in
        let k_itail = fresh_cont "itail" in
        let k_iadd = fresh_cont "iadd" in
        let new_iacc = fresh_var "niacc" in
        let new_acc = fresh_var "nacc" in

        (* Inner count: count elements in inner map list *)
        let inner_count_body =
          TLetCont (k_inull, [inner_empty],
            TIf (TVar inner_empty,
              (* Empty inner list — return accumulated count *)
              TVar inner_acc,
              (* Non-empty — increment and recurse on tail *)
              TLetCont (k_itail, [inner_tail],
                TLetCont (k_iadd, [new_iacc],
                  TApp (TApp (TVar inner_count_fn, [TVar inner_tail]),
                    [TVar new_iacc]),
                  TPrimApp (PAdd, [TVar inner_acc; mk_value (VInt 1)], k_iadd)),
                TPrimApp (PTailList, [TVar inner_list], k_itail))),
            TPrimApp (PNullList, [TVar inner_list], k_inull))
        in

        (* Check if entry's policy matches *)
        TLetCont (k_null, [is_empty],
          TIf (TVar is_empty,
            (* Empty — return accumulated count *)
            TVar acc_param,
            (* Non-empty — check this entry *)
            TLetCont (k_head, [entry],
              TLetCont (k_fst, [entry_policy],
                TLetCont (k_tail, [rest_entries],
                  TLetCont (k_eq, [is_match],
                    TIf (TVar is_match,
                      (* Policy matches — count inner map entries and add *)
                      TLetCont (k_snd, [inner_map],
                        TLetCont (k_umap, [inner_entries],
                          TLet (inner_count_fn,
                            TApp (mk_value (VBuiltin "fix"), [
                              TApp (mk_value (VBuiltin "lambda"), [
                                TVar inner_self;
                                TApp (mk_value (VBuiltin "lambda"), [
                                  TVar inner_list;
                                  TApp (mk_value (VBuiltin "lambda"), [
                                    TVar inner_acc;
                                    TLet (inner_count_fn, TVar inner_self,
                                      inner_count_body)])])])]),
                            TLet (new_acc,
                              TApp (TApp (TVar inner_count_fn,
                                [TVar inner_entries]), [TVar acc_param]),
                              TApp (TApp (TVar count_fn, [TVar rest_entries]),
                                [TVar new_acc]))),
                          TPrimApp (PUnMapData, [TVar inner_map], k_umap)),
                        TPrimApp (PSndPair, [TVar entry], k_snd)),
                      (* No match — recurse on rest *)
                      TApp (TApp (TVar count_fn, [TVar rest_entries]),
                        [TVar acc_param])),
                    TPrimApp (PEqualsData,
                      [TVar entry_policy; mk_var policy_id_var], k_eq)),
                  TPrimApp (PTailList, [TVar entries_param], k_tail)),
                TPrimApp (PFstPair, [TVar entry], k_fst)),
              TPrimApp (PHeadList, [TVar entries_param], k_head))),
          TPrimApp (PNullList, [TVar entries_param], k_null))
      in

      (* Extract mint from txInfo and iterate *)
      extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.mint mint_data
        (bind_primop PUnMapData [TVar mint_data] mint_entries
          (TLet (count_fn,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                TVar self_name;
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar entries_param;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar acc_param;
                    TLet (count_fn, TVar self_name, count_body)])])])]),
            TLet (tally_var,
              TApp (TApp (TVar count_fn, [TVar mint_entries]),
                [mk_value (VInt 0)]),
              mk_value VUnit))))
  | InspectAll id ->
      (* INSPECT ALL: count all occurrences of id in target list.
         Identical to InspectIdentifier — iterates through the list with
         a recursive fix combinator, comparing each element with EqualsData
         and accumulating matches. *)
      let item_var = lookup_var ctx id in
      let count_fn = fresh_var "count_all" in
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

      (* Recursive body: if empty return acc, else compare head, recurse on tail *)
      let count_body =
        TLetCont (k_null, [is_null],
          TIf (TVar is_null,
            TVar acc_param,
            TLetCont (k_head, [head_val],
              TLetCont (k_eq, [is_eq],
                TLetCont (k_tail, [tail_val],
                  TIf (TVar is_eq,
                    TLetCont (k_inc, [new_acc],
                      TApp (TVar "self", [TVar tail_val; TVar new_acc]),
                      TPrimApp (PAdd, [TVar acc_param; mk_value (VInt 1)], k_inc)),
                    TApp (TVar "self", [TVar tail_val; TVar acc_param])),
                  TPrimApp (PTailList, [TVar lst_param], k_tail)),
                TPrimApp (PEqualsData, [TVar head_val; mk_var item_var], k_eq)),
              TPrimApp (PHeadList, [TVar lst_param], k_head))),
          TPrimApp (PNullList, [TVar lst_param], k_null))
      in

      TLet (count_fn,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [mk_var "self";
            TApp (mk_value (VBuiltin "lambda"), [mk_var lst_param;
              TApp (mk_value (VBuiltin "lambda"), [mk_var acc_param;
                count_body])])])]),
        TLet (tally_var,
          TApp (TApp (TVar count_fn, [mk_var target_var]),
            [mk_value (VInt 0)]),
          mk_value VUnit))

(** Transform data division to context and initialization *)
let transform_data_division data_div =
  let process_entries_with_positions entries =
    Transform_perf.assign_field_positions entries
  in
  
  (* Process condition names from entries *)
  let collect_condition_names entries =
    Utils.ConditionNames.collect_from_entries "" [] entries
  in
  
  (* Build REDEFINES mappings using the utility module *)
  let build_redefines_for_entries entries =
    let field_map = Redefines_utils.build_field_map entries in
    Redefines_utils.build_redefines_map field_map
  in

  (* Process working storage entries to get variable names and initial values *)
  let ws_vars = Transform_perf.build_var_init_list data_div.node.working_storage in

  (* Process linkage records *)
  let linkage_fields =
    List.map
      (fun (name, _loc, entries) ->
        (name, process_entries_with_positions entries))
      data_div.node.linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) data_div.node.linkage_records in
  
  (* Collect condition names from both working storage and linkage sections *)
  let ws_conditions = collect_condition_names data_div.node.working_storage in
  let linkage_conditions = 
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        let record_conditions = collect_condition_names entries in
        record_conditions @ acc
      )
      []
      data_div.node.linkage_records
  in
  
  (* Merge condition lists efficiently *)
  let condition_values = Transform_perf.merge_condition_lists (ws_conditions @ linkage_conditions) in
  
  (* Collect REDEFINES mappings *)
  let ws_redefines = build_redefines_for_entries data_div.node.working_storage in
  let linkage_redefines = 
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        build_redefines_for_entries entries @ acc
      )
      []
      data_div.node.linkage_records
  in
  let redefines = ws_redefines @ linkage_redefines in
  
  let ctx =
    {
      empty_context with
      linkage_fields;
      linkage_param_names;
      linkage_records = data_div.node.linkage_records;
      condition_values;
      redefines;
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

(** {2 Plutus V3 ScriptContext destructuring}

    Plutus V3 validators receive a single ScriptContext argument (as Data).
    The preamble destructures it into the LINKAGE parameter bindings that
    the contract body expects: datum (spending only), redeemer, and txInfo. *)

(** Generate V3 preamble that destructures the single ScriptContext Data
    parameter into LINKAGE bindings for the contract body.

    ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
    SpendingScript = Constr 1 [TxOutRef, Maybe Datum]
    MintingScript  = Constr 0 [CurrencySymbol]

    LINKAGE names are bound directly at extraction points (not via aliases)
    so that field_info lookups in codegen resolve correctly even after
    CPS optimization passes. *)
let generate_v3_preamble (purpose : script_purpose) linkage_param_names body =
  let find_by_role role =
    List.find_opt (fun name ->
      classify_linkage_param name = Some role
    ) linkage_param_names
  in
  (* Use LINKAGE names directly as binding targets; fall back to internal
     names when the contract doesn't declare that role. Names must not start
     with underscore since UPLC doesn't allow leading underscores. *)
  let ctx_var = Option.value (find_by_role LContext) ~default:"v3txInfo" in
  let rdr_var = Option.value (find_by_role LRedeemer) ~default:"v3redeemer" in
  let datum_var = Option.value (find_by_role LDatum) ~default:"v3datum" in

  (* Step 2: ScriptInfo destructuring (purpose-specific) *)
  let with_scriptinfo body =
    match purpose with
    | Spending ->
      (* SpendingScript = Constr 1 [TxOutRef(0), MaybeDatum(1)] *)
      bind_primop PUnConstrData [TVar "v3_scriptInfo"] "v3_si_pair" (
        bind_primop PSndPair [TVar "v3_si_pair"] "v3_si_fields" (
          (* Skip TxOutRef (idx 0), get MaybeDatum (idx 1) *)
          bind_primop PTailList [TVar "v3_si_fields"] "v3_si_tail" (
            bind_primop PHeadList [TVar "v3_si_tail"] "v3_maybeDatum" (
              (* Unwrap Maybe Just = Constr 0 [datum_value] *)
              bind_primop PUnConstrData [TVar "v3_maybeDatum"] "v3_md_pair" (
                bind_primop PSndPair [TVar "v3_md_pair"] "v3_md_fields" (
                  (* Bind datum directly to LINKAGE name *)
                  bind_primop PHeadList [TVar "v3_md_fields"] datum_var
                    body
                )
              )
            )
          )
        )
      )
    | Minting ->
      (* MintingScript = Constr 0 [CurrencySymbol] — no datum extraction *)
      body
  in

  (* Step 1: Destructure ScriptContext = Constr 0 [TxInfo(0), Redeemer(1), ScriptInfo(2)] *)
  bind_primop PUnConstrData [TVar "ctx"] "v3_ctx_pair" (
    bind_primop PSndPair [TVar "v3_ctx_pair"] "v3_ctx_fields" (
      (* Field 0: TxInfo — bind directly to LINKAGE context name *)
      bind_primop PHeadList [TVar "v3_ctx_fields"] ctx_var (
        bind_primop PTailList [TVar "v3_ctx_fields"] "v3_ctx_tail1" (
          (* Field 1: Redeemer — bind directly to LINKAGE redeemer name *)
          bind_primop PHeadList [TVar "v3_ctx_tail1"] rdr_var (
            bind_primop PTailList [TVar "v3_ctx_tail1"] "v3_ctx_tail2" (
              (* Field 2: ScriptInfo *)
              bind_primop PHeadList [TVar "v3_ctx_tail2"] "v3_scriptInfo" (
                with_scriptinfo body
              )
            )
          )
        )
      )
    )
  )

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

  (* Plutus V3: single "ctx" parameter with ScriptContext destructuring preamble *)
  let purpose = prog.identification.node.script_purpose in
  let v3_body = generate_v3_preamble purpose ctx.linkage_param_names body_with_ws in

  {
    name = prog.identification.node.contract_id;
    params = ["ctx"];
    body = v3_body;
  }
