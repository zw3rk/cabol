(** Pretty-printer for CABOL AST *)

open Ast

(** Helper to show location *)
let _show_loc loc =
  Printf.sprintf "%s:%d:%d-%d:%d" loc.filename loc.line_start loc.col_start
    loc.line_end loc.col_end

(** Show level number *)
let show_level_number = function
  | Level77 -> "77"
  | Level01 -> "01"
  | Level05 -> "05"
  | Level10 -> "10"
  | Level15 -> "15"
  | Level20 -> "20"
  | Level25 -> "25"
  | Level88 -> "88"

(** Show blockchain usage type *)
let show_blockchain_usage = function
  | PKH -> "PKH"
  | PolicyId -> "POLICY-ID"
  | TxHash -> "TX-HASH"
  | ScriptHash -> "SCRIPT-HASH"
  | AssetName -> "ASSET-NAME"
  | DatumHash -> "DATUM-HASH"
  | Lovelace -> "LOVELACE"
  | TokenAmount -> "TOKEN-AMOUNT"
  | Timestamp -> "TIMESTAMP"
  | Slot -> "SLOT"
  | Epoch -> "EPOCH"
  | StakeCredential -> "STAKE-CREDENTIAL"
  | RewardAddress -> "REWARD-ADDRESS"

(** Show usage type *)
let show_usage = function
  | Display -> "DISPLAY"
  | Comp5 -> "COMP-5"
  | Binary -> "BINARY"
  | Blockchain bu -> show_blockchain_usage bu

(** Show arithmetic operator *)
let show_arithmetic_op = function
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> "/"

(** Show comparison operator *)
let show_comparison_op = function
  | Equal -> "="
  | NotEqual -> "NOT ="
  | LessThan -> "<"
  | NotLessThan -> "NOT <"
  | GreaterThan -> ">"
  | NotGreaterThan -> "NOT >"

(** Show operand *)
let rec show_operand = function
  | OpIdentifier id -> id
  | OpQualified (field, record) -> Printf.sprintf "%s OF %s" field record
  | OpQualifiedMulti (field, records) ->
      Printf.sprintf "%s OF %s" field (String.concat " OF " records)
  | OpLiteral lit -> Printf.sprintf "\"%s\"" lit
  | OpInteger n -> string_of_int n
  | OpArrayAccess (arr, indices) ->
      Printf.sprintf "%s(%s)" arr
        (String.concat ", " (List.map show_operand indices))
  | OpQualifiedArray (field, record, indices) ->
      Printf.sprintf "%s OF %s(%s)" field record
        (String.concat ", " (List.map show_operand indices))
  | OpFunctionCall (fname, args) ->
      Printf.sprintf "FUNCTION %s(%s)" fname
        (String.concat ", " (List.map show_operand args))

(** Show arithmetic expression *)
let rec show_arithmetic_expr = function
  | AEOperand op -> show_operand op
  | AEBinary (left, op, right) ->
      Printf.sprintf "(%s %s %s)"
        (show_arithmetic_expr left.node)
        (show_arithmetic_op op)
        (show_arithmetic_expr right.node)

(** Show condition *)
let rec show_condition = function
  | CondCompare (left, op, right) ->
      Printf.sprintf "%s %s %s"
        (show_arithmetic_expr left.node)
        (show_comparison_op op)
        (show_arithmetic_expr right.node)
  | CondIdentifier (id, cond_name) -> Printf.sprintf "%s (%s)" id cond_name
  | CondQualified (cond_name, field, record) ->
      Printf.sprintf "%s OF %s OF %s" cond_name field record
  | CondContains (field, value) -> Printf.sprintf "%s CONTAINS %s" field value
  | CondContainsOp (field, op) ->
      Printf.sprintf "%s CONTAINS %s" field (show_operand op)
  | CondIn (op, arr) -> Printf.sprintf "%s IN %s" (show_operand op) arr
  | CondNot c -> Printf.sprintf "NOT %s" (show_condition c.node)
  | CondAnd (c1, c2) ->
      Printf.sprintf "(%s AND %s)" (show_condition c1.node)
        (show_condition c2.node)
  | CondOr (c1, c2) ->
      Printf.sprintf "(%s OR %s)" (show_condition c1.node)
        (show_condition c2.node)
  | CondTrue -> "TRUE"
  | CondFalse -> "FALSE"

(** Show value or condition *)
let show_value_or_condition = function
  | ValueCond op -> show_operand op
  | Condition cond -> show_condition cond.node
  | RangeCond (low, high) ->
      Printf.sprintf "%s THRU %s" (show_operand low) (show_operand high)

(** Show inspect for clause *)
let show_inspect_for = function
  | InspectIdentifier id -> id
  | InspectAnyAsset id -> Printf.sprintf "ANY-ASSET IN %s" id
  | InspectAll id -> Printf.sprintf "ALL %s" id

(** Show validate type *)
let show_validate_type = function
  | ValidateSignature id -> Printf.sprintf "SIGNATURE IN %s" id
  | ValidateTimeAfter id -> Printf.sprintf "TIME-AFTER %s" id
  | ValidateTimeBefore id -> Printf.sprintf "TIME-BEFORE %s" id

(** Show assert type *)
let show_assert_type = function
  | AssertOutputHasValue (n, id) -> Printf.sprintf "OUTPUT %d HAS VALUE %s" n id
  | AssertOutputHasDatum (n, id) -> Printf.sprintf "OUTPUT %d HAS DATUM %s" n id
  | AssertOutputMatches (n, id) -> Printf.sprintf "OUTPUT %d MATCHES %s" n id
  | AssertMintedValue id -> Printf.sprintf "MINTED VALUE %s" id

(** Show statement *)
let rec show_statement = function
  | IfStmt { condition; then_stmts; else_stmts } ->
      let else_part =
        match else_stmts with
        | None -> ""
        | Some stmts ->
            Printf.sprintf "\n    ELSE\n        %s"
              (String.concat "\n        "
                 (List.map (fun s -> show_statement s.node) stmts))
      in
      Printf.sprintf "IF %s\n        %s%s\n    END-IF"
        (show_condition condition.node)
        (String.concat "\n        "
           (List.map (fun s -> show_statement s.node) then_stmts))
        else_part
  | EvaluateStmt { expr; when_clauses; when_other } ->
      let when_strs =
        List.map
          (fun (cond, stmts) ->
            Printf.sprintf "    WHEN %s\n        %s"
              (show_value_or_condition cond.node)
              (String.concat "\n        "
                 (List.map (fun s -> show_statement s.node) stmts)))
          when_clauses
      in
      let other_str =
        match when_other with
        | None -> ""
        | Some stmts ->
            Printf.sprintf "\n    WHEN OTHER\n        %s"
              (String.concat "\n        "
                 (List.map (fun s -> show_statement s.node) stmts))
      in
      Printf.sprintf "EVALUATE %s\n%s%s\nEND-EVALUATE" expr
        (String.concat "\n" when_strs)
        other_str
  | PerformStmt perform -> show_perform_stmt perform
  | MoveStmt (from, to_var) ->
      Printf.sprintf "MOVE %s TO %s" (show_operand from.node) (show_operand to_var)
  | MoveCorresponding (src, dest) ->
      Printf.sprintf "MOVE CORRESPONDING %s TO %s" src dest
  | AddStmt { source; dest; _ } ->
      Printf.sprintf "ADD %s TO %s" (show_operand source.node) (show_operand dest)
  | SubtractStmt { source; dest; _ } ->
      Printf.sprintf "SUBTRACT %s FROM %s" (show_operand source.node) (show_operand dest)
  | ComputeStmt { dest; expr; _ } ->
      Printf.sprintf "COMPUTE %s = %s" dest (show_arithmetic_expr expr.node)
  | InspectStmt { target; tallying; for_what } ->
      Printf.sprintf "INSPECT %s TALLYING %s FOR %s" target tallying
        (show_inspect_for for_what)
  | InspectReplacingStmt { target; replacing; search; replacement } ->
      let mode = match replacing with
        | ReplacingAll -> "ALL"
        | ReplacingFirst -> "FIRST"
        | ReplacingLeading -> "LEADING"
      in
      Printf.sprintf "INSPECT %s REPLACING %s %s BY %s" target mode
        (show_operand search) (show_operand replacement)
  | ValidateStmt vtype ->
      Printf.sprintf "VALIDATE %s" (show_validate_type vtype)
  | AssertStmt atype -> Printf.sprintf "ASSERT %s" (show_assert_type atype)
  | RejectStmt msg ->
      let msg_part =
        match msg with
        | None -> ""
        | Some m -> Printf.sprintf " WITH MESSAGE \"%s\"" m
      in
      Printf.sprintf "REJECT%s" msg_part
  | GobackStmt ret ->
      let ret_part =
        match ret with
        | None -> ""
        | Some op -> Printf.sprintf " RETURNING %s" (show_operand op)
      in
      Printf.sprintf "GOBACK%s" ret_part
  | AcceptStmt -> "ACCEPT TRANSACTION"
  | DisplayStmt op -> Printf.sprintf "DISPLAY %s" (show_operand op)
  | StringStmt s -> show_string_stmt s
  | UnstringStmt u -> show_unstring_stmt u
  | SetStmt s -> show_set_stmt s
  | SearchStmt s -> show_search_stmt s
  | CallStmt c -> show_call_stmt c

and show_string_stmt s =
  let show_source (op, delim) =
    let delim_part = match delim with
      | None -> ""
      | Some DelimitedSize -> " DELIMITED BY SIZE"
      | Some (DelimitedBy d) -> Printf.sprintf " DELIMITED BY %s" (show_operand d)
    in
    Printf.sprintf "%s%s" (show_operand op) delim_part
  in
  Printf.sprintf "STRING %s INTO %s END-STRING"
    (String.concat " " (List.map show_source s.sources))
    s.target

and show_unstring_stmt u =
  Printf.sprintf "UNSTRING %s DELIMITED BY %s INTO %s END-UNSTRING"
    (show_operand u.source)
    (String.concat " OR " (List.map show_operand u.delimiters))
    (String.concat " " u.targets)

and show_set_stmt = function
  | SetIndex (id, value) -> Printf.sprintf "SET %s TO %s" id (show_operand value)
  | SetCondition (id, true) -> Printf.sprintf "SET %s TO TRUE" id
  | SetCondition (id, false) -> Printf.sprintf "SET %s TO FALSE" id

and show_search_stmt = function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      let varying_part = match varying with
        | Some v -> Printf.sprintf " VARYING %s" v
        | None -> ""
      in
      let at_end_part = if at_end = [] then "" else
        Printf.sprintf "\n    AT END\n        %s" 
          (String.concat "\n        " (List.map (fun s -> show_statement s.node) at_end))
      in
      let when_parts = List.map (fun (cond, stmts) ->
        Printf.sprintf "    WHEN %s\n        %s"
          (show_condition cond.node)
          (String.concat "\n        " (List.map (fun s -> show_statement s.node) stmts))
      ) when_clauses in
      Printf.sprintf "SEARCH %s%s%s\n%s\nEND-SEARCH"
        table_name varying_part at_end_part (String.concat "\n" when_parts)
  | SearchAll { table_name; at_end; when_clause } ->
      let at_end_part = if at_end = [] then "" else
        Printf.sprintf "\n    AT END\n        %s" 
          (String.concat "\n        " (List.map (fun s -> show_statement s.node) at_end))
      in
      let (cond, stmts) = when_clause in
      Printf.sprintf "SEARCH ALL %s%s\n    WHEN %s\n        %s\nEND-SEARCH"
        table_name at_end_part
        (show_condition cond.node)
        (String.concat "\n        " (List.map (fun s -> show_statement s.node) stmts))

and show_call_stmt c =
  let target_str = match c.call_target with
    | CallLiteral lit -> Printf.sprintf "\"%s\"" lit
    | CallIdentifier id -> id
  in
  let using_part = 
    if c.using_params = [] then ""
    else Printf.sprintf " USING %s" (String.concat " " (List.map show_operand c.using_params))
  in
  let returning_part = match c.returning with
    | None -> ""
    | Some id -> Printf.sprintf " RETURNING %s" id
  in
  Printf.sprintf "CALL %s%s%s" target_str using_part returning_part

and show_perform_stmt = function
  | PerformParagraph para -> Printf.sprintf "PERFORM %s" para
  | PerformThru { from_para; to_para } ->
      Printf.sprintf "PERFORM %s THRU %s" from_para to_para
  | PerformVarying { varying; from; by; until; body } ->
      Printf.sprintf
        "PERFORM VARYING %s FROM %s BY %s UNTIL %s\n        %s\n    END-PERFORM"
        varying (show_operand from.node) (show_operand by.node)
        (show_condition until.node)
        (String.concat "\n        "
           (List.map (fun s -> show_statement s.node) body))
  | PerformUntil { until; body } ->
      Printf.sprintf
        "PERFORM UNTIL %s\n        %s\n    END-PERFORM"
        (show_condition until.node)
        (String.concat "\n        "
           (List.map (fun s -> show_statement s.node) body))

(** Show data description *)
let rec show_data_description dd =
  let redefines_part =
    match dd.redefines with
    | None -> ""
    | Some r -> Printf.sprintf " REDEFINES %s" r
  in
  let pic_part =
    match dd.picture with None -> "" | Some p -> Printf.sprintf " PIC %s" p
  in
  let usage_part =
    match dd.usage with
    | None -> ""
    | Some u -> Printf.sprintf " USAGE %s" (show_usage u)
  in
  let occurs_part =
    match dd.occurs with
    | None -> ""
    | Some (n, dep) ->
        let dep_part =
          match dep with
          | None -> ""
          | Some d -> Printf.sprintf " DEPENDING ON %s" d
        in
        Printf.sprintf " OCCURS %d TIMES%s" n dep_part
  in
  let value_part =
    match dd.value with
    | None -> ""
    | Some v -> Printf.sprintf " VALUE %s" (show_operand v)
  in
  let main_line = Printf.sprintf "%s %s%s%s%s%s%s."
    (show_level_number dd.level)
    dd.name redefines_part pic_part usage_part occurs_part value_part
  in
  (* Handle subordinates *)
  match dd.subordinates with
  | [] -> main_line
  | subs ->
      let sub_lines = List.map (fun e -> 
        match e.node with
        | DataDescription sub_dd -> show_data_description sub_dd
        | ConditionName cn -> show_condition_name cn
      ) subs in
      main_line ^ "\n        " ^ String.concat "\n        " sub_lines

(** Show condition name *)
and show_condition_name (cn : condition_name) =
  Printf.sprintf "88 %s VALUE \"%s\"." cn.cn_name cn.cn_value

(** Show data entry *)
let show_data_entry = function
  | DataDescription dd -> show_data_description dd
  | ConditionName cn -> show_condition_name cn

(** Show sentence *)
let show_sentence stmts =
  String.concat ".\n        " (List.map (fun s -> show_statement s.node) stmts)
  ^ "."

(** Show paragraph *)
let show_paragraph para =
  Printf.sprintf "    %s.\n        %s" para.name
    (String.concat "\n        " (List.map show_sentence para.sentences))

(** Show storage section *)
let show_storage_section name entries =
  Printf.sprintf "    %s SECTION.\n        %s" name
    (String.concat "\n        " (List.map show_data_entry entries))

(** Show select statement *)
let show_select_stmt = function
  | SelectScript (name, hash) ->
      Printf.sprintf "    SELECT %s ASSIGN TO REFERENCE-SCRIPT \"%s\"." name
        hash
  | SelectUtxo (name, ref) ->
      Printf.sprintf "    SELECT %s ASSIGN TO UTXO \"%s\"." name ref

(** Show environment division *)
let show_environment_division ed =
  match (ed.reference_scripts, ed.reference_inputs) with
  | [], [] -> ""
  | scripts, utxos ->
      let stmts =
        List.map show_select_stmt scripts @ List.map show_select_stmt utxos
      in
      Printf.sprintf
        "ENVIRONMENT DIVISION.\nINPUT-OUTPUT SECTION.\nFILE-CONTROL.\n%s\n"
        (String.concat "\n" stmts)

(** Show data division *)
let show_data_division dd =
  let sections = [] in
  let sections =
    match dd.working_storage with
    | [] -> sections
    | entries ->
        show_storage_section "WORKING-STORAGE"
          (List.map (fun e -> e.node) entries)
        :: sections
  in
  (* Add LINKAGE SECTION if there are any linkage records *)
  let sections =
    match dd.linkage_records with
    | [] -> sections
    | records ->
        let linkage_sections = List.map (fun (name, _, entries) ->
          if entries = [] then
            Printf.sprintf "        01 %s." name
          else
            show_storage_section name (List.map (fun e -> e.node) entries)
        ) records in
        let linkage_header = "    LINKAGE SECTION." in
        linkage_header :: (List.rev linkage_sections) @ sections
  in
  match sections with
  | [] -> ""
  | _ ->
      Printf.sprintf "DATA DIVISION.\n%s\n"
        (String.concat "\n" (List.rev sections))

(** Show procedure division *)
let show_procedure_division pd =
  Printf.sprintf "PROCEDURE DIVISION.\n%s"
    (String.concat "\n\n"
       (List.map (fun p -> show_paragraph p.node) pd.paragraphs))

(** Show identification division *)
let show_identification_division id =
  let sections = [ Printf.sprintf "CONTRACT-ID. %s." id.contract_id ] in
  let sections =
    match id.author with
    | None -> sections
    | Some a -> Printf.sprintf "AUTHOR. %s." a :: sections
  in
  let sections =
    match id.date_written with
    | None -> sections
    | Some d -> Printf.sprintf "DATE-WRITTEN. %s." d :: sections
  in
  let sections =
    match id.contract_hash with
    | None -> sections
    | Some h -> Printf.sprintf "CONTRACT-HASH. %s." h :: sections
  in
  let sections =
    match id.version with
    | None -> sections
    | Some v -> Printf.sprintf "VERSION. %s." v :: sections
  in
  let sections =
    match id.minting_policy with
    | None -> sections
    | Some p -> Printf.sprintf "MINTING-POLICY. %s." p :: sections
  in
  Printf.sprintf "IDENTIFICATION DIVISION.\n%s"
    (String.concat "\n" (List.rev sections))

(** Show program *)
let show_program prog =
  let id_div = show_identification_division prog.identification.node in
  let env_div = show_environment_division prog.environment.node in
  let data_div = show_data_division prog.data.node in
  let proc_div = show_procedure_division prog.procedure.node in
  Printf.sprintf "%s\n\n%s%s\n%s" id_div env_div data_div proc_div

(** Main entry point - show contract (which is just a program) *)
let show_contract = show_program
