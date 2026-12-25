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
  | Bps -> "BPS"
  | StakeCredential -> "STAKE-CREDENTIAL"
  | RewardAddress -> "REWARD-ADDRESS"

(** Show usage type *)
let show_usage = function
  | Display -> "DISPLAY"
  | Comp5 -> "COMP-5"
  | Binary -> "BINARY"
  | Data -> "DATA"
  | OctetVector -> "OCTET-VECTOR"
  | ComputationalX -> "COMPUTATIONAL-X"
  | Blockchain bu -> show_blockchain_usage bu

(** Show arithmetic operator *)
let show_arithmetic_op = function
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> "/"

(** Show comparison operator — must match parser's comparison_op rules *)
let show_comparison_op = function
  | Equal -> "="
  | NotEqual -> "IS NOT EQUAL TO"
  | LessThan -> "<"
  | NotLessThan -> ">="
  | GreaterThan -> ">"
  | NotGreaterThan -> "<="

let show_theorem_comparison_op = function
  | Equal -> "IS EQUAL TO"
  | NotEqual -> "IS NOT EQUAL TO"
  | LessThan -> "IS LESS THAN"
  | NotLessThan -> "IS NOT LESS THAN"
  | GreaterThan -> "IS GREATER THAN"
  | NotGreaterThan -> "IS NOT GREATER THAN"

(* Render a string literal in a form the lexer can re-parse. ASCII-safe
   strings keep their double-quoted form; anything containing non-printable
   bytes, embedded quotes, or backslashes is emitted as a hex bytestring
   literal (`x"..."`). This preserves round-trip correctness for binary
   payloads parsed from `x"..."` source. *)
let pp_string_literal s =
  let is_safe c =
    let n = Char.code c in
    n >= 0x20 && n <= 0x7E && c <> '"' && c <> '\\'
  in
  if String.for_all is_safe s then
    Printf.sprintf "\"%s\"" s
  else begin
    let buf = Buffer.create (String.length s * 2 + 3) in
    Buffer.add_string buf "x\"";
    String.iter
      (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      s;
    Buffer.add_char buf '"';
    Buffer.contents buf
  end

(** Render a decimal literal back to source text: the scaled value with
    the point [s] digits from the right ([(15, 1)] is ["1.5"]).

    R2 Shared: computed in [Z] so arbitrary-precision scaled values
    (>63-bit) and large scales format without host-[int] overflow
    ([abs]/power wraparound). The [int] entry point delegates via
    [Z.of_int], preserving every existing caller. *)
let decimal_literal_text_z v s =
  let scale = max 0 s in
  let neg = Z.lt v Z.zero in
  let mag = Z.abs v in
  let p = Z.pow (Z.of_int 10) scale in
  let int_part = Z.div mag p in
  let frac_part = Z.rem mag p in
  let frac =
    let raw = Z.to_string frac_part in
    let pad = scale - String.length raw in
    if pad > 0 then String.make pad '0' ^ raw else raw
  in
  Printf.sprintf "%s%s.%s" (if neg then "-" else "") (Z.to_string int_part)
    frac

let decimal_literal_text v s = decimal_literal_text_z (Z.of_int v) s

(** Show operand *)
let rec show_operand = function
  | OpIdentifier id -> id
  | OpQualified (field, record) -> Printf.sprintf "%s OF %s" field record
  | OpQualifiedMulti (field, records) ->
      Printf.sprintf "%s OF %s" field (String.concat " OF " records)
  | OpLiteral lit -> pp_string_literal lit
  | OpInteger n -> string_of_int n
  | OpDecimal (v, s) -> decimal_literal_text v s
  | OpBool b -> if b then "TRUE" else "FALSE"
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
  | AELengthOf id -> Printf.sprintf "LENGTH-OF %s" id

(** Show condition *)
let rec show_condition = function
  | CondCompare (left, op, right) ->
      Printf.sprintf "%s %s %s"
        (show_arithmetic_expr left.node)
        (show_comparison_op op)
        (show_arithmetic_expr right.node)
  | CondIdentifier (id, cond_name) ->
      (* AST shape: [CondIdentifier (cond_name_ref, var_name)]. When
         the 88-level condition is referenced without an explicit
         qualifier (the usual case in [WHEN <88-name>] or
         [IF <88-name>]), [var_name] is the empty string and the
         CABOL surface is just the bare name. The old "%s (%s)"
         template emitted "SWAP-A-TO-B ()" which doesn't reparse. *)
      if cond_name = "" then id
      else Printf.sprintf "%s OF %s" id cond_name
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

(** Show inspect for clause — must match parser's inspect_for rules *)
let show_inspect_for = function
  | InspectIdentifier id -> id
  | InspectAnyAsset id -> Printf.sprintf "ANY ASSET OF %s" id
  | InspectAll id -> Printf.sprintf "ALL %s" id

(** Show validate type *)
let show_validate_type = function
  | ValidateSignature id -> Printf.sprintf "SIGNATURE OF %s" id
  | ValidateSignatureThreshold { threshold_signers; threshold_present_flags; threshold_at_least } ->
      let where =
        match threshold_present_flags with
        | None -> ""
        | Some flags -> Printf.sprintf " WHERE %s" (String.concat ", " flags)
      in
      Printf.sprintf "SIGNATURES OF %s%s AT LEAST %s"
        (String.concat ", " threshold_signers)
        where
        (show_operand threshold_at_least)
  | ValidateTimeAfter id -> Printf.sprintf "TIME-RANGE IS AFTER %s" id
  | ValidateTimeBefore id -> Printf.sprintf "TIME-RANGE IS BEFORE %s" id
  | ValidateRangeEndAfter id ->
      Printf.sprintf "VALIDITY-RANGE END IS AFTER %s" id

(** Show datum replacement clause *)
let show_datum_replacement r =
  Printf.sprintf "%s BY %s" r.replace_field (show_operand r.replace_value)

let show_count_expectation = function
  | BlasterCountExactly expected -> show_operand expected
  | BlasterCountAtLeast expected ->
      Printf.sprintf "AT LEAST %s" (show_operand expected)

(** Show continuing output assertion clause *)
let show_continuing_assert_clause = function
  | ContinuingCount expected ->
      Printf.sprintf "COUNT %s" (show_operand expected)
  | ContinuingDatumConstr (tag, []) ->
      Printf.sprintf "INTERNAL-DATUM-CONSTR %d" tag
  | ContinuingDatumConstr (tag, ops) ->
      Printf.sprintf "INTERNAL-DATUM-CONSTR %d WITH %s" tag
        (String.concat ", " (List.map show_operand ops))
  | ContinuingDatumFrom (source, []) ->
      Printf.sprintf "HAS-DATUM FROM %s" source
  | ContinuingDatumFrom (source, replacements) ->
      Printf.sprintf "HAS-DATUM FROM %s REPLACING %s"
        source
        (String.concat " "
           (List.map show_datum_replacement replacements))
  | ContinuingValue (policy, name, expected) ->
      Printf.sprintf "HAS-VALUE %s %s IS %s"
        (show_operand policy)
        (show_operand name)
        (show_operand expected)

(** Show assert type *)
let rec show_assert_type = function
  | AssertWithReason (atype, reason) ->
      Printf.sprintf "%s BECAUSE \"%s\"" (show_assert_type atype) reason
  | AssertContinuingOutput (n, id, clauses) ->
      let clause_text =
        match clauses with
        | [] -> ""
        | _ ->
            " "
            ^ String.concat " "
                (List.map show_continuing_assert_clause clauses)
      in
      Printf.sprintf "CONTINUING OUTPUT %d AT SCRIPT-HASH %s%s"
        n id clause_text
  | AssertOutputHasValue (n, id) -> Printf.sprintf "OUTPUT %d HAS-VALUE %s" n id
  | AssertOutputHasDatum (n, id) -> Printf.sprintf "OUTPUT %d HAS-DATUM %s" n id
  | AssertOutputDatumFrom (n, source, replacements) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | _ ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement replacements)
      in
      Printf.sprintf "OUTPUT %d HAS-DATUM FROM %s%s"
        n source replacement_text
  | AssertOutputMatches (n, id) -> Printf.sprintf "OUTPUT %d MATCHES %s" n id
  | AssertOutputAtScriptHash (n, id) ->
      Printf.sprintf "OUTPUT %d AT SCRIPT-HASH %s" n id
  | AssertOutputDatumConstr (n, tag, []) ->
      Printf.sprintf "OUTPUT %d INTERNAL-DATUM-CONSTR %d" n tag
  | AssertOutputDatumConstr (n, tag, ops) ->
      Printf.sprintf "OUTPUT %d INTERNAL-DATUM-CONSTR %d WITH %s" n tag
        (String.concat ", " (List.map show_operand ops))
  | AssertMintedValue id -> Printf.sprintf "MINTED-VALUE IS %s" id
  | AssertTxInputAtScriptHash id ->
      Printf.sprintf "TX-INPUT AT SCRIPT-HASH %s" id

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
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      let arm_strs = List.map (fun arm ->
        Printf.sprintf "    WHEN CONSTR %d (%s)\n        %s"
          arm.arm_tag
          (String.concat ", " arm.arm_binds)
          (String.concat "\n        "
             (List.map (fun s -> show_statement s.node) arm.arm_stmts))
      ) arms in
      let other_str =
        match when_other with
        | None -> ""
        | Some stmts ->
            Printf.sprintf "\n    WHEN OTHER\n        %s"
              (String.concat "\n        "
                 (List.map (fun s -> show_statement s.node) stmts))
      in
      Printf.sprintf "EVALUATE MATCHING %s\n%s%s\nEND-EVALUATE"
        scrutinee
        (String.concat "\n" arm_strs)
        other_str
  | PerformStmt perform -> show_perform_stmt perform
  | MoveStmt (from, to_var) ->
      Printf.sprintf "MOVE %s TO %s" (show_operand from.node) (show_operand to_var)
  | MoveDisclosureStmt (from, to_var) ->
      Printf.sprintf "MOVE %s TO %s WITH DISCLOSURE"
        (show_operand from.node) (show_operand to_var)
  | MoveCorresponding (src, dest, disclosure) ->
      Printf.sprintf "MOVE CORRESPONDING %s TO %s%s" src dest
        (if disclosure then " WITH DISCLOSURE" else "")
  | AddStmt { source; dest; disclosure; rounded; _ } ->
      Printf.sprintf "ADD %s TO %s%s%s" (show_operand source.node)
        (show_operand dest)
        (if rounded then " ROUNDED" else "")
        (if disclosure then " WITH DISCLOSURE" else "")
  | SubtractStmt { source; dest; disclosure; rounded; _ } ->
      Printf.sprintf "SUBTRACT %s FROM %s%s%s" (show_operand source.node)
        (show_operand dest)
        (if rounded then " ROUNDED" else "")
        (if disclosure then " WITH DISCLOSURE" else "")
  | ComputeStmt { dest; dest_rounded; extra_dests; extra_rounded; expr; _ } ->
      let rec spell ds rs =
        match ds, rs with
        | [], _ -> []
        | d :: ds', r :: rs' -> (if r then d ^ " ROUNDED" else d) :: spell ds' rs'
        | d :: ds', [] -> d :: spell ds' []
      in
      let dests =
        String.concat " " (spell (dest :: extra_dests) (dest_rounded :: extra_rounded))
      in
      Printf.sprintf "COMPUTE %s = %s" dests (show_arithmetic_expr expr.node)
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
        | Some m -> Printf.sprintf " BECAUSE \"%s\"" m
      in
      Printf.sprintf "REJECT%s" msg_part
  | RejectTransactionStmt { reject_reason; reject_code } ->
      let reason_part =
        match reject_reason with
        | None -> ""
        | Some m -> Printf.sprintf "\n    BECAUSE \"%s\"" m
      in
      Printf.sprintf "REJECT-TRANSACTION%s\n    CODE \"%s\""
        reason_part reject_code
  | GobackStmt ret ->
      let ret_part =
        match ret with
        | None -> ""
        | Some op -> Printf.sprintf " RETURNING %s" (show_operand op)
      in
      Printf.sprintf "GO-BACK%s" ret_part
  | AcceptStmt -> "ACCEPT"
  | DisplayStmt op -> Printf.sprintf "DISPLAY %s" (show_operand op)
  | StringStmt s -> show_string_stmt s
  | UnstringStmt u -> show_unstring_stmt u
  | SetStmt s -> show_set_stmt s
  | SearchStmt s -> show_search_stmt s
  | CallStmt c -> show_call_stmt c
  | ExitCircuitStmt -> "EXIT-CIRCUIT"
  | ExitPerformStmt -> "EXIT PERFORM"
  | ExitPerformCycleStmt -> "EXIT PERFORM CYCLE"
  | ContinueStmt -> "CONTINUE"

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
  let pointer_part =
    match u.unstring_pointer with
    | None -> ""
    | Some pointer -> Printf.sprintf " WITH POINTER %s" pointer
  in
  let tallying_part =
    match u.tallying with
    | None -> ""
    | Some counter -> Printf.sprintf " TALLYING %s" counter
  in
  Printf.sprintf "UNSTRING %s DELIMITED BY %s INTO %s%s%s END-UNSTRING"
    (show_operand u.source)
    (String.concat " OR " (List.map show_operand u.delimiters))
    (String.concat " " u.targets)
    pointer_part tallying_part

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
    | CallLiteral lit -> pp_string_literal lit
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
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      Printf.sprintf
        "PERFORM VARYING %s, %s IN %s\n        %s\n    END-PERFORM"
        key_var value_var map_name
        (String.concat "\n        "
           (List.map (fun s -> show_statement s.node) body))
  | PerformTimes { count; body } ->
      Printf.sprintf "PERFORM %s TIMES\n        %s\n    END-PERFORM"
        (show_operand count.node)
        (String.concat "\n        "
           (List.map (fun s -> show_statement s.node) body))
  | PerformTestAfter inner ->
      Printf.sprintf "PERFORM WITH TEST AFTER %s" (show_perform_stmt inner)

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
    | Some (hi, indexed_by) ->
        let indexed_part =
          match indexed_by with
          | None -> ""
          | Some idx -> Printf.sprintf " INDEXED BY %s" idx
        in
        (match dd.occurs_depending with
         | None -> Printf.sprintf " OCCURS %d TIMES%s" hi indexed_part
         | Some (lo, cnt) ->
             Printf.sprintf " OCCURS %d TO %d TIMES DEPENDING ON %s%s"
               lo hi cnt indexed_part)
  in
  let field_index_part =
    match dd.field_index with
    | None -> ""
    | Some idx -> Printf.sprintf " FIELD-INDEX %d" idx
  in
  let tag_part =
    match dd.tag with
    | None -> ""
    | Some (TagNumber n, _) -> Printf.sprintf " TAG %d" n
    | Some (TagPurpose purpose, _) ->
        Printf.sprintf " TAG %s" (Purpose.word purpose)
  in
  let optional_part = if dd.optional_item then " OPTIONAL" else "" in
  let value_part =
    match dd.value with
    | None -> ""
    | Some v -> Printf.sprintf " VALUE %s" (show_operand v)
  in
  let main_line = Printf.sprintf "%s %s%s%s%s%s%s%s%s%s."
    (show_level_number dd.level)
    dd.name redefines_part field_index_part pic_part usage_part
    tag_part optional_part occurs_part value_part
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

(** Show sentence — a sequence of statements terminated by a period *)
let show_sentence stmts =
  String.concat "\n    " (List.map (fun s -> show_statement s.node) stmts)
  ^ "."

(** Show paragraph *)
let show_paragraph para =
  match para.sentences with
  | [] -> Printf.sprintf "%s." para.name
  | sents ->
      Printf.sprintf "%s.\n    %s" para.name
        (String.concat "\n    " (List.map show_sentence sents))

(** Show select statement for reference scripts *)
let show_select_script (name, hash) =
  Printf.sprintf "SELECT %s ASSIGN TO SCRIPT-HASH \"%s\"." name hash

(** Show select statement for key hashes *)
let show_select_key_hash (name, hash) =
  Printf.sprintf "SELECT %s ASSIGN TO KEY-HASH \"%s\"." name hash

(** Show selected byte constant kind *)
let show_select_bytes_kind = function
  | SelectPolicyId -> "POLICY-ID"
  | SelectAssetName -> "ASSET-NAME"
  | SelectDatumHash -> "DATUM-HASH"

(** Show selected byte constants *)
let show_select_bytes (name, kind, value) =
  Printf.sprintf "SELECT %s ASSIGN TO %s \"%s\"."
    name
    (show_select_bytes_kind kind)
    value

(** Show selected Data constants *)
let show_select_data (name, value) =
  Printf.sprintf "SELECT %s ASSIGN TO DATUM \"%s\"." name value

let show_select_address_kind = function
  | SelectScriptAddress -> "SCRIPT-HASH"
  | SelectKeyAddress -> "KEY-HASH"

let show_select_address (name, kind, hash) =
  Printf.sprintf "SELECT %s ASSIGN TO ADDRESS AT %s \"%s\"."
    name
    (show_select_address_kind kind)
    hash

(** Show select statement for reference inputs *)
let show_select_utxo (name, ref_id) =
  Printf.sprintf "SELECT %s ASSIGN TO UTXO-REFERENCE \"%s\"." name ref_id

(** Show SELECT name ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH "hash". *)
let show_reference_input_filter = function
  | ReferenceInputContainingAsset (policy, name) ->
      Printf.sprintf " CONTAINING ASSET %s %s"
        (show_operand policy) (show_operand name)
  | ReferenceInputDatumFieldEquals (idx, expected) ->
      Printf.sprintf " WITH DATUM-FIELD %d EQUAL TO %s"
        idx (show_operand expected)
  | ReferenceInputDatumFieldCompare (idx, op, expected) ->
      Printf.sprintf " WITH DATUM-FIELD %d %s %s"
        idx (show_theorem_comparison_op op) (show_operand expected)
  | ReferenceInputDatumFieldConstrTagIs (idx, expected) ->
      Printf.sprintf " WITH DATUM-FIELD %d CONSTR-TAG IS %s"
        idx (show_operand expected)

let show_script_hash_target = function
  | ScriptHashLiteral hash -> Printf.sprintf "\"%s\"" hash
  | ScriptHashBinding id -> id

let show_select_reference_input (name, hash, filters) =
  Printf.sprintf
    "SELECT %s ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH %s%s."
    name (show_script_hash_target hash)
    (String.concat "" (List.map show_reference_input_filter filters))

(** Expand a select_stmt into the right helper *)
let show_select_stmt = function
  | SelectScript (name, hash) -> show_select_script (name, hash)
  | SelectKeyHash (name, hash) -> show_select_key_hash (name, hash)
  | SelectBytes (name, kind, value) -> show_select_bytes (name, kind, value)
  | SelectData (name, value) -> show_select_data (name, value)
  | SelectAddress (name, kind, hash) -> show_select_address (name, kind, hash)
  | SelectUtxo (name, ref_id) -> show_select_utxo (name, ref_id)
  | SelectReferenceInput (name, hash, filters) ->
      show_select_reference_input (name, hash, filters)

(** Show environment division *)
let show_environment_division ed =
  let buf = Buffer.create 128 in
  Buffer.add_string buf "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n";
  Buffer.add_string buf
    (Printf.sprintf "COMPILER-TARGET. %s.\n"
       (string_of_compiler_target ed.compiler_target));
  (match (ed.reference_scripts, ed.reference_inputs) with
   | [], [] -> ()
   | scripts, utxos ->
       Buffer.add_string buf "ON-CHAIN-IO SECTION.\n";
       if scripts <> [] then begin
         Buffer.add_string buf "REFERENCE-SCRIPT-CONTROL.\n";
         List.iter (fun s ->
           Buffer.add_string buf (show_select_stmt s);
           Buffer.add_char buf '\n'
         ) scripts
       end;
       if utxos <> [] then begin
         Buffer.add_string buf "REFERENCE-INPUT-CONTROL.\n";
         List.iter (fun u ->
           Buffer.add_string buf (show_select_stmt u);
           Buffer.add_char buf '\n'
         ) utxos
       end);
  Buffer.contents buf

(** Show a linkage record: 01 NAME. followed by its sub-entries *)
let show_linkage_record (name, _loc, entries) =
  let header = Printf.sprintf "01 %s." name in
  match entries with
  | [] -> header
  | _ ->
      let sub_lines = List.map (fun e ->
        match e.node with
        | DataDescription dd -> "   " ^ show_data_description dd
        | ConditionName cn -> "   " ^ show_condition_name cn
      ) entries in
      header ^ "\n" ^ String.concat "\n" sub_lines

(** Show data division *)
let show_data_division dd =
  let buf = Buffer.create 256 in
  Buffer.add_string buf "DATA DIVISION.\n";
  let show_storage_section heading entries =
    match entries with
    | [] -> ()
    | entries ->
        Buffer.add_string buf heading;
        Buffer.add_string buf " SECTION.\n";
        List.iter (fun e ->
          Buffer.add_string buf (show_data_entry e.node);
          Buffer.add_char buf '\n'
        ) entries
  in
  show_storage_section "WORKING-STORAGE" dd.working_storage;
  show_storage_section "LEDGER-STORAGE" dd.ledger_storage;
  show_storage_section "WITNESS-STORAGE" dd.witness_storage;
  (* Linkage section *)
  (match dd.linkage_records with
   | [] -> ()
   | records ->
       Buffer.add_string buf "LINKAGE SECTION.\n";
       List.iter (fun record ->
         Buffer.add_string buf (show_linkage_record record);
         Buffer.add_char buf '\n'
       ) records);
  Buffer.contents buf

let show_script_purpose = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let show_program_purpose = function
  | No_context -> ""
  | Any_purpose -> "ANY"
  | Named purpose -> show_script_purpose purpose

let show_blaster_predicate = function
  | BlasterFunctionBoolIs (operand, expected) ->
      Printf.sprintf "%s IS %s"
        (show_operand operand)
        (if expected then "TRUE" else "FALSE")
  | BlasterTransactionSignedBy operand ->
      Printf.sprintf "TRANSACTION SIGNED BY %s" (show_operand operand)
  | BlasterTransactionSignedByAtLeast (signers, threshold) ->
      Printf.sprintf "TRANSACTION SIGNED BY %s AT LEAST %s"
        (String.concat ", " (List.map show_operand signers))
        (show_operand threshold)
  | BlasterTransactionFeeIs expected ->
      Printf.sprintf "TRANSACTION FEE IS %s" (show_operand expected)
  | BlasterTransactionFeeCompare (op, expected) ->
      Printf.sprintf "TRANSACTION FEE %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterValidityRangeStartAfter operand ->
      Printf.sprintf "VALIDITY-RANGE START IS AFTER %s" (show_operand operand)
  | BlasterValidityRangeStartBefore operand ->
      Printf.sprintf "VALIDITY-RANGE START IS BEFORE %s" (show_operand operand)
  | BlasterValidityRangeEndAfter operand ->
      Printf.sprintf "VALIDITY-RANGE END IS AFTER %s" (show_operand operand)
  | BlasterValidityRangeEndBefore operand ->
      Printf.sprintf "VALIDITY-RANGE END IS BEFORE %s" (show_operand operand)
  | BlasterInputsContainCount (target, expected) ->
      Printf.sprintf "INPUTS CONTAIN %s COUNT %s"
        (show_operand target) (show_count_expectation expected)
  | BlasterReferenceInputsContainCount (target, expected) ->
      Printf.sprintf "REFERENCE-INPUTS CONTAIN %s COUNT %s"
        (show_operand target) (show_count_expectation expected)
  | BlasterInputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "INPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterReferenceInputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "REFERENCE-INPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement rs)
      in
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement rs)
      in
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "OUTPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterInputAtScriptHash (index, script_hash) ->
      Printf.sprintf "INPUT %d AT SCRIPT-HASH %s"
        index
        (show_operand script_hash)
  | BlasterInputAtScriptHashDatumFieldEquals
      (input_index, script_hash, field_index, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s"
        input_index
        (show_operand script_hash)
        field_index
        (show_operand expected)
  | BlasterInputAtScriptHashLovelaceTotalQuantity
      (input_index, script_hash, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        input_index
        (show_operand script_hash)
        (show_operand expected)
  | BlasterInputAtScriptHashAssetTotalQuantity
      (input_index, script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        input_index
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputAtScriptHash (index, script_hash) ->
      Printf.sprintf "OUTPUT %d AT SCRIPT-HASH %s"
        index
        (show_operand script_hash)
  | BlasterOutputAtScriptHashDatumFieldEquals
      (output_index, script_hash, field_index, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s"
        output_index
        (show_operand script_hash)
        field_index
        (show_operand expected)
  | BlasterOutputAtScriptHashLovelaceTotalQuantity
      (output_index, script_hash, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        output_index
        (show_operand script_hash)
        (show_operand expected)
  | BlasterOutputAtScriptHashAssetTotalQuantity
      (output_index, script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        output_index
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputAtAddress (index, address) ->
      Printf.sprintf "OUTPUT %d AT ADDRESS %s"
        index
        (show_operand address)
  | BlasterOutputAtAddressLovelaceAtLeast
      (output_index, address, minimum) ->
      Printf.sprintf
        "OUTPUT %d AT ADDRESS %s WITH LOVELACE AT LEAST %s"
        output_index
        (show_operand address)
        (show_operand minimum)
  | BlasterOutputAtAddressAssetTotalQuantity
      (output_index, address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUT %d AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        output_index
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterReferenceInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterOutputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement rs)
      in
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterInputsAtAddressLovelaceTotalQuantity (address, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterReferenceInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterReferenceInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement rs)
      in
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement rs)
      in
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumHashCount (address, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtAddressLovelaceTotalQuantity (address, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterOutputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterOutputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map show_datum_replacement rs)
      in
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumHashCount (address, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressCount (address, expected) ->
      Printf.sprintf "INPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterReferenceInputsAtAddressCount (address, expected) ->
      Printf.sprintf "REFERENCE-INPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterOutputsAtAddressCount (address, expected) ->
      Printf.sprintf "OUTPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterCurrentDatumIs expected ->
      Printf.sprintf "CURRENT-DATUM IS %s"
        (show_operand expected)
  | BlasterCurrentDatumConstrTagIs expected ->
      Printf.sprintf "CURRENT-DATUM CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentDatumDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentDatumDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentDatumDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentRedeemerIs expected ->
      Printf.sprintf "CURRENT-REDEEMER IS %s"
        (show_operand expected)
  | BlasterCurrentRedeemerConstrTagIs expected ->
      Printf.sprintf "CURRENT-REDEEMER CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentPolicyIdIs expected ->
      Printf.sprintf "CURRENT-POLICY-ID IS %s"
        (show_operand expected)
  | BlasterCurrentSpendingUtxoIs expected ->
      Printf.sprintf "CURRENT-SPENDING-UTXO IS %s"
        (show_operand expected)
  | BlasterCurrentSpendingUtxoIsInput index ->
      Printf.sprintf "CURRENT-SPENDING-UTXO IS INPUT %d" index
  | BlasterCurrentCertificateIs expected ->
      Printf.sprintf "CURRENT-CERTIFICATE IS %s"
        (show_operand expected)
  | BlasterCurrentCertificateConstrTagIs expected ->
      Printf.sprintf "CURRENT-CERTIFICATE CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentCertIndexIs expected ->
      Printf.sprintf "CURRENT-CERT-INDEX IS %s"
        (show_operand expected)
  | BlasterCurrentCertIndexCompare (op, expected) ->
      Printf.sprintf "CURRENT-CERT-INDEX %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalActionIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL-ACTION IS %s"
        (show_operand expected)
  | BlasterCurrentProposalActionConstrTagIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "CURRENT-PROPOSAL ACTION DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL IS %s"
        (show_operand expected)
  | BlasterCurrentProposalConstrTagIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentProposalDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalIndexIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL-INDEX IS %s"
        (show_operand expected)
  | BlasterCurrentProposalIndexCompare (op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL-INDEX %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentStakeCredentialIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialConstrTagIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialKeyHashIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialScriptHashIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterIs expected ->
      Printf.sprintf "CURRENT-VOTER IS %s"
        (show_operand expected)
  | BlasterCurrentVoterConstrTagIs expected ->
      Printf.sprintf "CURRENT-VOTER CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentVoterDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterCommitteeKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER COMMITTEE KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterCommitteeScriptHashIs expected ->
      Printf.sprintf "CURRENT-VOTER COMMITTEE SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDRepKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER DREP KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDRepScriptHashIs expected ->
      Printf.sprintf "CURRENT-VOTER DREP SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterStakePoolKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER STAKE-POOL KEY-HASH IS %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyAssetCount expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT %s"
        (show_count_expectation expected)
  | BlasterMintPolicyAssetCount (policy_id, expected) ->
      Printf.sprintf "MINT CONTAINS %s ASSET-COUNT %s"
        (show_operand policy_id)
        (show_count_expectation expected)
  | BlasterMintCurrentPolicyTotalQuantity expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyAssetTotalQuantity (asset_name, expected) ->
      Printf.sprintf
        "MINT CONTAINING ASSET CURRENT-POLICY-ID %s TOTAL-QUANTITY %s"
        (show_operand asset_name)
        (show_operand expected)
  | BlasterMintAssetTotalQuantity (policy_id, asset_name, expected) ->
      Printf.sprintf
        "MINT CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)

let show_blaster_conclusion = function
  | BlasterAcceptsImplies [] ->
      "IF SCRIPT ACCEPTS\n       THEN TRUE."
  | BlasterAcceptsImplies predicates ->
      Printf.sprintf "IF SCRIPT ACCEPTS\n       THEN %s."
        (String.concat "\n        AND "
           (List.map show_blaster_predicate predicates))
  | BlasterPredicatesImplyAccepts predicates ->
      Printf.sprintf "IF %s\n       THEN SCRIPT ACCEPTS."
        (String.concat "\n        AND "
           (List.map show_blaster_predicate predicates))

let show_blaster_parameter_kind = function
  | BlasterParameterPubKeyHash -> "PUBKEY-HASH"
  | BlasterParameterBytes -> "BYTESTRING"
  | BlasterParameterTokenName -> "TOKEN-NAME"
  | BlasterParameterInteger -> "INTEGER"
  | BlasterParameterData -> "DATA"
  | BlasterParameterAddress -> "ADDRESS"
  | BlasterParameterScriptHash -> "SCRIPT-HASH"
  | BlasterParameterDatumHash -> "DATUM-HASH"
  | BlasterParameterTxOutRef -> "UTXO-REFERENCE"

let show_blaster_theorem theorem =
  let purpose =
    match theorem.theorem_purpose with
    | None -> ""
    | Some purpose ->
        Printf.sprintf "   FOR %s.\n" (show_script_purpose purpose)
  in
  let assume =
    if theorem.assume_valid_context then
      "   ASSUME VALID LEDGER CONTEXT.\n"
    else
      ""
  in
  let parameters =
    theorem.theorem_parameters
    |> List.map (fun parameter ->
         Printf.sprintf "   PARAMETER %s USAGE %s."
           parameter.blaster_parameter_name
           (show_blaster_parameter_kind
              parameter.blaster_parameter_kind))
    |> String.concat "\n"
  in
  let parameters =
    if parameters = "" then "" else parameters ^ "\n"
  in
  Printf.sprintf "THEOREM %s.\n%s%s%s   %s\nEND-THEOREM."
    theorem.theorem_name
    purpose
    assume
    parameters
    (show_blaster_conclusion theorem.conclusion)

let show_verification_division vd =
  match vd.blaster_theorems with
  | [] -> ""
  | theorems ->
      Printf.sprintf "VERIFICATION DIVISION.\nBLASTER SECTION.\n%s\n"
        (String.concat "\n"
           (List.map (fun t -> show_blaster_theorem t.node) theorems))

(** Show procedure division *)
let show_entry_point ep =
  let using_part =
    match ep.entry_using with
    | [] -> ""
    | args -> " USING " ^ String.concat " " args
  in
  match ep.entry_sentences with
  | [] -> Printf.sprintf "ENTRY-POINT %s%s." ep.entry_name using_part
  | sents ->
      Printf.sprintf "ENTRY-POINT %s%s.\n    %s"
        ep.entry_name using_part
        (String.concat "\n    " (List.map show_sentence sents))

let show_procedure_division pd =
  let paragraphs = List.map (fun p -> show_paragraph p.node) pd.paragraphs in
  let entry_points = List.map (fun e -> show_entry_point e.node) pd.entry_points in
  let using_part =
    match pd.procedure_using with
    | None -> ""
    | Some record -> " USING " ^ record
  in
  Printf.sprintf "PROCEDURE DIVISION%s.\n%s"
    using_part
    (String.concat "\n\n" (paragraphs @ entry_points))

(** Show identification division.
    Values that the parser expects as STRING_LITERAL are quoted. *)
let show_identification_division id =
  let sections = [ Printf.sprintf "CONTRACT-ID. %s." id.contract_id ] in
  let sections =
    match id.author with
    | None -> sections
    | Some a -> Printf.sprintf "AUTHOR. \"%s\"." a :: sections
  in
  let sections =
    match id.date_written with
    | None -> sections
    | Some d -> Printf.sprintf "DATE-WRITTEN. \"%s\"." d :: sections
  in
  let sections =
    match id.contract_hash with
    | None -> sections
    | Some h -> Printf.sprintf "CONTRACT-HASH IS \"%s\"." h :: sections
  in
  let sections =
    match id.version with
    | None -> sections
    | Some v -> Printf.sprintf "VERSION. \"%s\"." v :: sections
  in
  let sections =
    match id.minting_policy with
    | None -> sections
    | Some p -> Printf.sprintf "MINTING-POLICY-OF \"%s\"." p :: sections
  in
  (* Print the paragraph exactly when it was written in source. There
     is no default purpose to preserve or omit. *)
  let sections =
    match id.script_purpose with
    | No_context -> sections
    | purpose ->
        Printf.sprintf "SCRIPT-PURPOSE. %s." (show_program_purpose purpose)
        :: sections
  in
  Printf.sprintf "IDENTIFICATION DIVISION.\n%s"
    (String.concat "\n" (List.rev sections))

(** Show program *)
let show_program prog =
  let id_div = show_identification_division prog.identification.node in
  let env_div = show_environment_division prog.environment.node in
  let data_div = show_data_division prog.data.node in
  let verification_div = show_verification_division prog.verification.node in
  let proc_div = show_procedure_division prog.procedure.node in
  let end_contract = Printf.sprintf "\nEND CONTRACT %s." prog.end_contract_name in
  let verification_part =
    if verification_div = "" then "" else verification_div ^ "\n"
  in
  Printf.sprintf "%s\n\n%s\n%s\n%s%s%s"
    id_div env_div data_div verification_part proc_div end_contract

(** Main entry point - show contract (which is just a program) *)
let show_contract = show_program
