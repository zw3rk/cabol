(** Contract validation framework for CABOL *)

open Cabol_common.Ast

type validation_error = {
  location : loc;
  severity : severity;
  code : string;
  message : string;
}

and severity = Error | Warning | Info

type validation_result = 
  | Valid
  | Invalid of validation_error list

module ErrorCollector = struct
  let create () = ref []
  
  let add_error collector loc code message =
    collector := { location = loc; severity = Error; code; message } :: !collector
    
  let add_warning collector loc code message =
    collector := { location = loc; severity = Warning; code; message } :: !collector
    
  let add_info collector loc code message =
    collector := { location = loc; severity = Info; code; message } :: !collector
    
  let get_errors collector = List.rev !collector
end

(** Check if an identifier follows naming conventions *)
let check_identifier_naming id loc collector =
  (* COBOL-style identifiers should use hyphens, not underscores *)
  if String.contains id '_' then
    ErrorCollector.add_warning collector loc "NAMING001" 
      (Printf.sprintf "Identifier '%s' uses underscores; COBOL style prefers hyphens" id);
  
  (* Check for reserved words used as identifiers *)
  let reserved = ["MOVE"; "ADD"; "COMPUTE"; "IF"; "ELSE"; "PERFORM"; "CONTRACT"] in
  let upper_id = String.uppercase_ascii id in
  if List.mem upper_id reserved then
    ErrorCollector.add_error collector loc "NAMING002"
      (Printf.sprintf "Cannot use reserved word '%s' as identifier" id)
  else
    (* Check if identifier contains reserved words *)
    List.iter (fun reserved_word ->
      if String.length upper_id >= String.length reserved_word &&
         (try let _ = Str.search_forward (Str.regexp reserved_word) upper_id 0 in true 
          with Not_found -> false) then
        ErrorCollector.add_warning collector loc "NAMING003"
          (Printf.sprintf "Identifier '%s' contains reserved word '%s'" id reserved_word)
    ) reserved

(** Validate data division entries *)
let validate_data_entry collector entry =
  match entry.node with
  | DataDescription desc ->
      check_identifier_naming desc.name entry.loc collector;
      
      (* Check level numbers *)
      (match desc.level with
       | Level77 when desc.occurs <> None ->
           ErrorCollector.add_error collector entry.loc "DATA001"
             "Level 77 items cannot have OCCURS clause"
       | Level88 ->
           ErrorCollector.add_error collector entry.loc "DATA002"
             "Level 88 cannot be used for data descriptions"
       | _ -> ());
      
      (* Check PIC clause *)
      (match desc.picture with
       | Some pic ->
           if String.length pic = 0 then
             ErrorCollector.add_error collector entry.loc "DATA003"
               "Empty PICTURE clause"
           else if not (Str.string_match (Str.regexp "[9XSV()0-9]+") pic 0) then
             ErrorCollector.add_warning collector entry.loc "DATA004"
               (Printf.sprintf "Unusual PICTURE clause: %s" pic)
       | None when desc.usage = Some Data -> ()
       | None when desc.level <> Level01 && desc.redefines = None ->
           (* Group items (no PIC) are ok at level 01 or with REDEFINES *)
           ErrorCollector.add_warning collector entry.loc "DATA005"
             "Elementary item missing PICTURE clause"
       | _ -> ());
      
      (* Check REDEFINES *)
      (match desc.redefines with
       | Some base when base = desc.name ->
           ErrorCollector.add_error collector entry.loc "DATA006"
             "Field cannot REDEFINE itself"
       | _ -> ());

      (* Check FIELD-INDEX range *)
      (match desc.field_index with
       | Some idx when idx < 0 || idx > 15 ->
           ErrorCollector.add_error collector entry.loc "DATA008"
             (Printf.sprintf "FIELD-INDEX %d out of range (valid: 0-15)" idx)
       | _ -> ())
      
  | ConditionName cond ->
      check_identifier_naming cond.cn_name entry.loc collector;
      
      (* Check condition value *)
      if String.length cond.cn_value = 0 then
        ErrorCollector.add_error collector entry.loc "DATA007"
          "Condition name must have a non-empty value"

(** Validate statement *)
let rec validate_statement collector stmt =
  match stmt.node with
  | MoveCorresponding _ ->
      (* MOVE CORRESPONDING is validated during CPS transform *)
      ()
  | MoveStmt (_src, dest) ->
      (* Check that we're not moving to a literal *)
      (match dest with
       | OpLiteral _ ->
           ErrorCollector.add_error collector stmt.loc "STMT001"
             "Cannot MOVE to a literal value"
       | _ -> ())

  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      (* Check for division by zero literals *)
      Option.iter (List.iter (validate_statement collector)) on_size_error;
      Option.iter (List.iter (validate_statement collector)) not_on_size_error;
      let rec check_div_zero = function
        | AEBinary (_, Divide, right) ->
            (match right.node with
             | AEOperand (OpInteger 0) ->
                 ErrorCollector.add_error collector stmt.loc "STMT002"
                   "Division by zero"
             | _ -> ())
        | AEBinary (left, _, right) ->
            check_div_zero left.node;
            check_div_zero right.node
        | _ -> ()
      in
      check_div_zero expr.node
      
  | IfStmt { then_stmts; else_stmts; _ } ->
      List.iter (validate_statement collector) then_stmts;
      Option.iter (List.iter (validate_statement collector)) else_stmts
      
  | PerformStmt (PerformThru _) ->
      (* PERFORM THRU has no body to recurse into *)
      ()
  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ }) ->
      List.iter (validate_statement collector) body
      
  | ValidateStmt _ ->
      (* Blockchain-specific validations are always ok *)
      ()
      
  | GobackStmt goback ->
      (match goback with
       | Some _ ->
           ErrorCollector.add_info collector stmt.loc "STMT003"
             "GOBACK RETURNING is used - ensure return value is needed"
       | None -> ())
      
  | _ -> ()

(** Validate procedure division *)
let validate_procedure collector proc_div =
  let proc = proc_div.node in
  
  (* Must have at least one paragraph *)
  if List.length proc.paragraphs = 0 then
    ErrorCollector.add_error collector proc_div.loc "PROC001"
      "PROCEDURE DIVISION must contain at least one paragraph";
  
  (* Check each paragraph *)
  List.iter (fun para ->
    let p = para.node in
    check_identifier_naming p.name para.loc collector;
    
    (* Check for empty paragraphs *)
    if List.length p.sentences = 0 then
      ErrorCollector.add_warning collector para.loc "PROC002"
        (Printf.sprintf "Paragraph '%s' is empty" p.name);
    
    (* Validate statements *)
    List.iter (List.iter (validate_statement collector)) p.sentences
  ) proc.paragraphs

(** Validate linkage section *)
let validate_linkage collector linkage_records =
  (* For blockchain contracts, we expect specific linkage patterns *)
  match linkage_records with
  | [] ->
      ErrorCollector.add_info collector dummy_loc "LINK001"
        "No LINKAGE SECTION - contract has no parameters"
  | [_]
  | [_; _]
  | [_; _; _] ->
      (* Standard Plutus contract shapes. The context record is
         optional: the V3 preamble destructures ScriptContext
         internally and binds CURRENT-* names directly. *)
      ()
  | _ ->
      ErrorCollector.add_warning collector dummy_loc "LINK002"
        (Printf.sprintf "Unusual number of linkage parameters: %d" (List.length linkage_records))

(** Main validation function *)
let validate_program program =
  let collector = ErrorCollector.create () in
  
  (* Validate identification *)
  let id_div = program.identification.node in
  check_identifier_naming id_div.contract_id program.identification.loc collector;
  
  (* Check END CONTRACT name matches *)
  if id_div.contract_id <> program.end_contract_name then
    ErrorCollector.add_error collector program.identification.loc "ID001"
      (Printf.sprintf "Contract ID '%s' does not match END CONTRACT '%s'"
         id_div.contract_id program.end_contract_name);
  
  (* Validate data division *)
  let data_div = program.data.node in
  List.iter (validate_data_entry collector) data_div.working_storage;
  validate_linkage collector data_div.linkage_records;
  
  (* Validate procedure division *)
  validate_procedure collector program.procedure;
  
  (* Return result *)
  (* Only consider actual errors, not warnings or info *)
  let all_issues = ErrorCollector.get_errors collector in
  let actual_errors = List.filter (fun e -> e.severity = Error) all_issues in
  match actual_errors with
  | [] when all_issues = [] -> Valid
  | [] -> Valid  (* Only warnings/info - still valid *)
  | _ -> Invalid all_issues  (* Has errors - return all issues *)

(** Format validation error for display *)
let format_validation_error err =
  let severity_str = match err.severity with
    | Error -> "ERROR"
    | Warning -> "WARN"
    | Info -> "INFO"
  in
  let loc = err.location in
  Printf.sprintf "%s:%d:%d: %s[%s]: %s"
    loc.filename loc.line_start loc.col_start
    severity_str err.code err.message

(** Print validation results *)
let print_validation_result = function
  | Valid -> 
      Printf.printf "Validation passed.\n"
  | Invalid errors ->
      Printf.printf "Validation found %d issue(s):\n" (List.length errors);
      List.iter (fun err -> Printf.printf "%s\n" (format_validation_error err)) errors;
      
      let error_count = List.filter (fun e -> e.severity = Error) errors |> List.length in
      let warning_count = List.filter (fun e -> e.severity = Warning) errors |> List.length in
      let info_count = List.filter (fun e -> e.severity = Info) errors |> List.length in
      
      Printf.printf "\nSummary: %d error(s), %d warning(s), %d info message(s)\n"
        error_count warning_count info_count
